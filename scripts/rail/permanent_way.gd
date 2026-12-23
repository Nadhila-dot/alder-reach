extends Node3D
# Chunked, instanced track. All parts share the route's distance and gauge.
var tower_frame:=Transform3D.IDENTITY
var ladder:=Vector2.ZERO
var tower:=Vector2.ZERO
var valve:MeshInstance3D
var stream:MeshInstance3D
var filling:=0.
var groups:={}
var profiles:={}
var meshes:=preload("res://scripts/rail/track_mesh.gd").new()
const CHUNK=56
var materials:={}
func material(id:String,tint:String,texture:Texture2D=null):
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(tint)
	m.roughness=.86
	if texture:
		m.albedo_texture=texture
		m.uv1_triplanar=true
		m.uv1_world_triplanar=true
		m.uv1_scale=Vector3.ONE*.73
	elif id=="steel":
		m.metallic=.74
		m.roughness=.35
	materials[id]=m

func piece(id:String,t:Transform3D,p:Vector3,size:Vector3):
	var list:Array=groups.get_or_add(id,[])
	list.append(t.translated_local(p).scaled_local(size))

func beam(a:Vector3,b:Vector3,w:float):
	var dir:=a.direction_to(b)
	var up:=Vector3.RIGHT if absf(dir.y)>.97 else Vector3.UP
	piece("oak",Transform3D(Basis.looking_at(dir,up),(a+b)*.5),Vector3.ZERO,Vector3(w,w,a.distance_to(b)))

const CACHE:="res://baked/track.res"
const VERSION:=1
var cached:=false

func flush():
	for id in groups:
		place_batch(id,groups[id])
	groups.clear()

func place_batch(id:String,poses:Array,buffer:=PackedFloat32Array()):
	var mesh:Mesh=profiles.get(id)
	if not mesh:
		mesh=BoxMesh.new()
		mesh.material=materials[id]
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=mesh
	if buffer.is_empty():
		batch.instance_count=poses.size()
		for i in batch.instance_count:batch.set_instance_transform(i,poses[i])
	else:
		batch.instance_count=buffer.size()/12
		batch.buffer=buffer
	var node:=MultiMeshInstance3D.new()
	node.multimesh=batch
	node.visibility_range_end=57. if id in ["plates","joint"] else 149.
	if id in ["steel","plates","joint","rail","sleeper"]:
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func place_bed(bed:Mesh):
	var bank:=MeshInstance3D.new()
	bank.mesh=bed
	bank.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bank.visibility_range_end=149.
	add_child(bank)

func build(route,land):
	material("oak","b48a63",preload("res://assets/surface/rough_wood_Diffuse.jpg"))
	profiles.sleeper=meshes.sleeper()
	profiles.plates=meshes.fasteners(false)
	profiles.rail=meshes.rail()
	profiles.joint=meshes.fasteners(true)
	material("steel","a3a29b")
	material("paint","16483e")
	route.prepare_track(land)
	cached=restore_track(route,land)
	if not cached:build_chunks(route,land,false)
	# Timber station board on the inland side of the beach crossing.
	build_tower(route.frame(-route.HATCH),land)
	var stop:Transform3D=route.frame(3.3)
	for x in [-1.,1.]:
		piece("oak",stop,Vector3(-3.35,1.,x),Vector3(.132,3.5,.132))
	piece("oak",stop,Vector3(-3.27,2.1,0),Vector3(.16,.78,3.47))
	piece("paint",stop,Vector3(-3.17,2.1,0),Vector3(.055,.67,3.34))
	var board:=Label3D.new()
	board.text="B E L L W E T H E R   •   Q U A Y"
	board.font_size=52
	board.pixel_size=.0035
	board.outline_size=0
	board.modulate=Color("ffe7b2")
	board.transform=stop.translated_local(Vector3(-3.13,2.1,0)).rotated_local(Vector3.UP,PI/2.)
	add_child(board)
	flush()

# Keep train state, track contact queries, tower and moving parts live.
# Only the static ballast and transforms depend on the final graded terrain.
func fingerprint(route,land)->String:
	var hash_data:=HashingContext.new()
	hash_data.start(HashingContext.HASH_SHA256)
	hash_data.update(var_to_bytes([VERSION,CHUNK,route.closed,route.spacing,route.RAIL_CENTRE,
		route.joint_spacing(),route.ties,route.trestle,route.curve.get_baked_points()]))
	hash_data.update(land.heights.to_byte_array())
	return hash_data.finish().hex_encode()

func generators()->String:
	var stamp:=""
	for file in ["permanent_way","route","track_mesh"]:
		stamp+=FileAccess.get_md5("res://scripts/rail/"+file+".gd")
	return stamp

func bake(route,land)->Error:
	var data:=Resource.new()
	data.set_meta("world",fingerprint(route,land))
	data.set_meta("sources",generators())
	data.set_meta("chunks",build_chunks(route,land,true))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://baked"))
	return ResourceSaver.save(data,CACHE,ResourceSaver.FLAG_COMPRESS)

func restore_track(route,land)->bool:
	if "--live-scenery" in OS.get_cmdline_user_args() or not ResourceLoader.exists(CACHE):return false
	var data:=ResourceLoader.load(CACHE,"",ResourceLoader.CACHE_MODE_IGNORE)
	if not data or data.get_meta("world","")!=fingerprint(route,land):return false
	if OS.has_feature("editor") and data.get_meta("sources","")!=generators():return false
	var chunks:Array=data.get_meta("chunks",[])
	# Validate the entire cache before adding any nodes. A partial load
	# followed by regeneration would draw overlapping rails.
	var sleepers:=0
	for part in chunks:
		if part is ArrayMesh:continue
		if not part is Dictionary or not part.has_all(["sleeper","plates","rail"]):return false
		for id in part:
			if id not in profiles and id!="oak":return false
			if not part[id] is PackedFloat32Array or part[id].size()%12!=0:return false
		if part.sleeper.size()!=part.plates.size() or part.rail.size()!=part.sleeper.size()*2:return false
		sleepers+=part.sleeper.size()/12
	if sleepers!=route.trestle.size():return false
	for part in chunks:
		if part is ArrayMesh:place_bed(part)
		else:
			for id in part:place_batch(id,[],part[id])
	return true

func build_chunks(route,land,baking:bool)->Array:
	var chunks:=[]
	var count:int=route.trestle.size()
	var step:float=route.spacing
	var next_joint:=0.
	var spacing:float=route.joint_spacing()
	for i in count:
		if i%CHUNK==0:
			var bed:=meshes.bed(route,land,i,mini(i+CHUNK,count))
			if bed:
				if baking:chunks.append(bed)
				else:place_bed(bed)
		var t:Transform3D=route.frame(i*step)
		var bridge:bool=route.trestle[i]>0
		var tie:=t.rotated_local(Vector3.UP,PI*.5+.014*sin(i*3.5))
		piece("sleeper",tie,Vector3(0,-.179,.032*sin(i*8.1)),Vector3(1.+.077*sin(i*11.7),1.,1.+.023*cos(i*1.71)))
		piece("plates",t,Vector3.ZERO,Vector3.ONE)
		if next_joint<(i+1)*step and next_joint<route.length-.01:
			piece("joint",route.frame(next_joint),Vector3.ZERO,Vector3.ONE)
			next_joint+=spacing
		var rail:Transform3D=route.frame((i+.5)*step)
		var next:Transform3D=route.frame((i+1)*step)
		for s in [-1.,1.]:
			var x:float=s*route.RAIL_CENTRE
			# The outer rail has a longer arc than the inner one on a bend.
			var a:=t*Vector3(x,0,0)
			var b:=next*Vector3(x,0,0)
			var segment:=Transform3D(Basis.looking_at(a.direction_to(b)),(a+b)*.5)
			var reach:=a.distance_to(b)+.012
			piece("rail",segment,Vector3.ZERO,Vector3(1.,1.,reach))
			if not bridge:continue
			piece("oak",rail,Vector3(x,-.43,0),Vector3(.24,.38,step+.13))
			piece("oak",rail,Vector3(s*1.47,-.19,0),Vector3(.54,.133,step+.07))
			piece("oak",rail,Vector3(s*1.71,.83,0),Vector3(.088,.094,step+.1))
			if i%4==0:
				piece("oak",t,Vector3(s*1.71,.265,0),Vector3(.12,1.32,.13))
				var top:=t*Vector3(s*1.08,-.58,0)
				var bottom:=Vector3(top.x,land.height(Vector2(top.x,top.z))-.42,top.z)
				beam(top,bottom,.24)
				beam(top,Vector3(bottom.x-s*t.basis.x.x*2.16,bottom.y,bottom.z-s*t.basis.x.z*2.16),.127)
				if s>0:piece("oak",t,Vector3(0,-.62,0),Vector3(3.6,.23,.24))
		if i%CHUNK==CHUNK-1 or i==count-1:
			if baking:
				var buffers:={}
				for id in groups:
					var rows:=PackedFloat32Array()
					for tform:Transform3D in groups[id]:
						var basis:=tform.basis
						var p:=tform.origin
						rows.append_array(PackedFloat32Array([
							basis.x.x,basis.y.x,basis.z.x,p.x,
							basis.x.y,basis.y.y,basis.z.y,p.y,
							basis.x.z,basis.y.z,basis.z.z,p.z]))
					buffers[id]=rows
				chunks.append(buffers)
				groups.clear()
			else:flush()
	return chunks

func blocks(p:Vector2,margin:float)->bool:
	return tower.distance_squared_to(p)<pow(1.52+margin,2.)

func cylinder(parent:Node3D,at:Vector3,bottom:float,top:float,height:float,mat:Material)->MeshInstance3D:
	var shape:=CylinderMesh.new()
	shape.radial_segments=40 if bottom>.5 else 12
	shape.height=height
	shape.bottom_radius=bottom
	shape.top_radius=top
	shape.material=mat
	var part:=MeshInstance3D.new()
	part.mesh=shape
	parent.add_child(part)
	part.position=at
	part.visibility_range_end=158.
	return part

func build_tower(t:Transform3D,land):
	var base:=Node3D.new()
	add_child(base)
	base.transform=Transform3D(Basis.looking_at(Vector3(-t.basis.z.x,0,-t.basis.z.z)),t.origin)
	var frame:=base.transform.translated_local(Vector3(-4.27,0,0))
	base.transform=frame
	tower_frame=frame
	tower=Vector2(frame.origin.x,frame.origin.z)
	var rung:=frame*Vector3(0,0,2.11)
	ladder=Vector2(rung.x,rung.z)
	material("band","312f2e")
	material("tank","975336",preload("res://assets/surface/rough_wood_Diffuse.jpg"))
	material("roof","454a47")
	for side in [-1.,1.]:
		for end in [-1.,1.]:
			var foot:=frame*Vector3(side*1.04,0,end*1.04)
			foot.y=land.height(Vector2(foot.x,foot.z))-.35
			beam(foot,frame*Vector3(side*.925,3.68,end*.925),.238)
			var corner:=Vector3(side*.95,3.39,end*.95)
			if side==end:corner.x*=-1.
			else:corner.z*=-1.
			beam(foot+Vector3.UP*.5,frame*corner,.126)
		piece("oak",frame,Vector3(side*.94,3.51,0),Vector3(.31,.26,3.44))
		piece("band",frame,Vector3(side*.288,2.125,1.735),Vector3(.065,5.6,.065))
		piece("band",frame,Vector3(side*1.25,4.281,2.459),Vector3(.069,1.1,.069))
		piece("band",frame,Vector3(side*.35,4.281,2.459),Vector3(.069,1.1,.069))
		piece("band",frame,Vector3(side*.795,4.819,2.459),Vector3(.94,.058,.058))
		piece("oak",frame,Vector3(side*.841,3.716,2.076),Vector3(.988,.151,.796))
		piece("oak",frame,Vector3(side*.932,3.476,2.089),Vector3(.188,.318,.819))
	for j in range(-3,13):piece("steel",frame,Vector3(0,.07+j*.302,1.74),Vector3(.574,.034,.053))
	for j in 17:piece("oak",frame,Vector3(0,3.72,(j-8)*.2),Vector3(3.36,.15,.195))
	# Individual staves and iron hoops around the cistern.
	for j in 46:
		var around:=frame.rotated_local(Vector3.UP,j*TAU/46.)
		piece("tank",around,Vector3(0,5.24,1.451),Vector3(.198,2.92,.115))
	cylinder(base,Vector3(0,5.24,0),1.451,1.451,2.89,materials.tank)
	for h in [3.91,4.22,4.84,5.58,6.22,6.59]:
		cylinder(base,Vector3(0,h,0),1.527,1.527,.072,materials.band)
	cylinder(base,Vector3(0,7.04,0),1.727,.12,.749,materials.roof)
	cylinder(base,Vector3(0,7.51,0),.126,.126,.236,materials.band)
	# Fixed delivery pipe clears the stack. The tender hatch stops beneath it.
	for x in [1.57,1.82,3.98]:
		piece("band",frame,Vector3(x,4.78,0),Vector3(.082,.41,.414))
	var pipe:=cylinder(base,Vector3(2.8,4.78,0),.153,.153,2.98,materials.roof)
	pipe.rotation.z=PI/2.
	cylinder(base,Vector3(4.27,4.643,0),.168,.168,.526,materials.band)
	var spray:=ShaderMaterial.new()
	spray.shader=preload("res://shaders/rail_water.gdshader")
	spray.set_shader_parameter("ripples",preload("res://assets/rail/forge.png"))
	stream=cylinder(base,Vector3(4.27,3.022,0),.126,.086,2.716,spray)
	stream.visible=false
	stream.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func install_valve(model:MeshInstance3D):
	valve=model.duplicate()
	add_child(valve)
	valve.visible=true
	valve.transform=tower_frame.translated_local(Vector3(.63,4.91,1.632))
	var stem:=cylinder(self,Vector3.ZERO,.044,.044,.438,materials.band)
	stem.transform=tower_frame.translated_local(Vector3(.63,4.91,1.416)).rotated_local(Vector3.RIGHT,PI*.5)

func flow(dt:float):
	var turn:float=smoothstep(0.,.38,filling)*(1.-smoothstep(2.85,3.2,filling))
	valve.basis=tower_frame.basis.rotated(tower_frame.basis.z,turn*3.72)
	filling=maxf(0.,filling-dt)
	stream.visible=filling>.275 and filling<2.976
	if stream.visible:
		var w:=smoothstep(.275,.5,filling)*(.94+.1*sin(filling*41.))
		stream.scale=Vector3(w,1.,w)
