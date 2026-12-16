extends Node3D
# Chunked, instanced track. All parts share the route's distance and gauge.
var groups:={}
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

func flush():
	for id in groups:
		var mesh:=BoxMesh.new()
		mesh.material=materials[id]
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=mesh
		batch.instance_count=groups[id].size()
		for i in batch.instance_count:batch.set_instance_transform(i,groups[id][i])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=batch
		node.visibility_range_end=145. if id!="steel" else 108.
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if id in ["steel","rust"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(node)
	groups.clear()

func build(route,land):
	material("oak","b48a63",preload("res://assets/surface/rough_wood_Diffuse.jpg"))
	material("gravel","a7a39e",preload("res://assets/surface/rocky_trail_Diffuse.jpg"))
	material("steel","a3a29b")
	material("rust","513628")
	material("paint","16483e")
	var count:=ceili(route.length/.64)
	var step:float=route.length/count
	for i in count:
		var t:Transform3D=route.frame(i*step)
		var h:float=t.origin.y-land.height(Vector2(t.origin.x,t.origin.z))
		var bridge:=h>.68
		piece("oak",t,Vector3(0,-.179,0),Vector3(1.86,.135,.214))
		if not bridge:
			piece("gravel",t,Vector3(0,-.564,0),Vector3(2.31,.674,step+.12))
		for s in [-1.,1.]:
			var x:float=s*(route.GAUGE+.06)*.5
			piece("rust",t,Vector3(x,-.115,0),Vector3(.204,.035,.245))
			var rail:Transform3D=route.frame((i+.5)*step)
			piece("rust",rail,Vector3(x,-.069,0),Vector3(.046,.087,step+.035))
			piece("steel",rail,Vector3(x,-.018,0),Vector3(.068,.038,step+.045))
			if not bridge:continue
			piece("oak",rail,Vector3(x,-.43,0),Vector3(.24,.38,step+.13))
			piece("oak",rail,Vector3(s*1.09,-.19,0),Vector3(.54,.133,step+.07))
			piece("oak",rail,Vector3(s*1.33,.83,0),Vector3(.088,.094,step+.1))
			if i%4==0:
				piece("oak",t,Vector3(s*1.33,.265,0),Vector3(.12,1.32,.13))
				var top:=t*Vector3(s*.77,-.58,0)
				var bottom:=Vector3(top.x,land.height(Vector2(top.x,top.z))-.42,top.z)
				beam(top,bottom,.24)
				beam(top,Vector3(bottom.x-s*t.basis.x.x*1.54,bottom.y,bottom.z-s*t.basis.x.z*1.54),.127)
				if s>0:piece("oak",t,Vector3(0,-.62,0),Vector3(2.76,.23,.24))
		if i%56==55:flush()
	flush()
	# Timber station board on the inland side of the beach crossing.
	var stop:Transform3D=route.frame(-5.)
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
