extends Node3D
const Land = preload("res://scripts/land.gd")
const Habitat=preload("res://scripts/habitat.gd")
const Woodland=preload("res://scripts/woodland.gd")
const Botany = preload("res://scripts/botany.gd")
const CrownAtlas=preload("res://scripts/crown_atlas.gd")
const Margins=preload("res://scripts/margins.gd")
const Arbor = preload("res://scripts/arbor.gd")
const LeafSolver = preload("res://scripts/leaf_solver.gd")
const Scenery=preload("res://scripts/scenery_cache.gd")
var trees := {}
var foliage_detail:Node3D
var climbers:Node3D
var walking_detail:=false
var lean_profile:=false
var low_spec:=false
var configured:=false
var quality_ranges:Dictionary={}
var leaf_solver:LeafSolver
var land: Land
var rng := RandomNumberGenerator.new()
var models := {}
var groups := {}
var colony_details:={}
var botany := Botany.new()
var soil:=preload("res://scripts/soil.gd").new()
var stone_materials:={}

func scatter(map:Land):
	land=map
	rng.seed=3251
	_trees()
	_ground_cover()
	_boulders()
	_groves()
	_creek()
	_understory()
	_flowers()
	_accents()
	_seat_on_slopes()
	_bench_groves()
	_talus()
	Woodland.new().plant(self)
	Margins.new().prepare(self)
	preload("res://scripts/coast.gd").shape(land,groups)

# Conform planted objects and their collision tops together. Keep the
# standing-wave stones at water level when the channel bed moves.
func _seat_on_slopes():
	var previous:=land.heights.duplicate()
	land.settle()
	var removed:={}
	for kind:String in groups:
		var size:=9. if kind=="meadow" else 26.
		if kind=="horizon":continue
		var stone:=kind.begins_with("rock_moss")
		var tree:=kind.begins_with("pine") or kind.begins_with("aspen")
		for tile:Vector2i in groups[kind].keys():
			var bounds:=Rect2(Vector2(tile)*size,Vector2.ONE*size)
			if not stone and not bounds.intersects(Land.WEST) and not bounds.intersects(Land.NORTH):continue
			var items:Array=groups[kind][tile]
			var kept:=[]
			for j in range(0,items.size(),2):
				var pose:Transform3D=items[j]
				var p:=Vector2(pose.origin.x,pose.origin.z)
				# A centre sample alone misses the exposed underside of a
				# boulder on the edge of a cut. Test the downhill rim as well.
				if stone and not _supported(p,pose.basis):
					removed[p]=true
					continue
				if (Land.WEST.has_point(p) or Land.NORTH.has_point(p)) and not Land.BRIDGE.has_point(p):
					var old:=land.sample(previous,p)
					var y:=land.height(p)
					if not (stone and old<0.):
						pose.origin.y+=y-old
					if stone and old>0.:
						pose.origin.y-=.12*pose.basis.y.length()
					var washed_out:=tree and (y<.22 or (Land.SHINGLE.has_point(p) and y<.87))
					if washed_out or (tree and land.steep(p,.68)):
						removed[p]=true
						continue
					if not stone and y<.08:continue
				kept.append(pose)
				kept.append(items[j+1])
			if kept.is_empty():groups[kind].erase(tile)
			else:groups[kind][tile]=kept
	for bucket:Array in land.cells.values():
		for i in range(bucket.size()-1,-1,-1):
			var o:Vector4=bucket[i]
			var p:=Vector2(o.x,o.y)
			if removed.has(p):bucket.remove_at(i)
			elif not Land.BRIDGE.has_point(p):
				o.w+=land.height(p)-land.sample(previous,p)
				bucket[i]=o

func _supported(p:Vector2,basis:Basis)->bool:
	var h:=land.height(p)
	if h<0.:return true
	if land.steep(p,.67):return false
	if basis.x.length()<.32:return true
	var floor_y:=h-.56*basis.y.length()
	for axis:Vector3 in [basis.x,basis.z]:
		var offset:=Vector2(axis.x,axis.z)*.88
		if minf(land.height(p+offset),land.height(p-offset))<floor_y:return false
	return true

# Broken stands on the sheltered side of the saddle. Keep a view east
# between the groups, and leave the scree faces clear of upright trunks.
func _bench_groves():
	rng.seed=1775
	for p in [Vector2(-92.3,-43.7),Vector2(-101.,-41.),Vector2(-94.,-33.),
			Vector2(-104.,-31.),Vector2(-88.,-29.),Vector2(-100.,-24.),
			Vector2(33.8,-121.),Vector2(36.5,-132.5)]:
		if not land.steep(p,.48) and land.clear(p,1.6,land.height(p)):
			_aspen(p,0 if p.y< -40. else 2,rng.randf_range(.83,1.07))
		for j in 21:
			var q:Vector2=p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(1.1,4.4)
			var h:=land.height(q)
			if land.steep(q,.54) or h<.32 or not land.clear(q,.35,h) or land.road(q)<4.4:continue
			if j<3 and p.x<0. and land.clear(q,1.9,h):
				_tree(q,j,rng.randf_range(.52,1.2))
			elif j<6 and land.shelf_distance(q)>1.75:
				var s:=rng.randf_range(.35,.83)
				place("rock_moss_set_012",q,Vector3.ONE*s,rng.randf()*TAU,-.21*s)
				if s>.46:land.obstacle(q,s*.89,h+s*.49)
			else:
				place("fern_020" if j%3 else "spikes",q,Vector3.ONE*rng.randf_range(.76,1.63),rng.randf()*TAU)

# Clusters of fallen blocks at the foot of the outcrop and finer gravel
# along the waterline. Use compact boulders with complete undersides.
func _talus():
	rng.seed=9317
	for i in 138:
		var west:=i<98
		var z:=rng.randf_range(-55.,34.) if west else rng.randf_range(-143.,-119.)
		var x:=-79.+2.8*sin(.111*z)+rng.randf_range(-4.,3.) if west else rng.randf_range(30.,50.)
		var origin:=Vector2(x,z)
		for j in 6:
			var p:=origin+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.0,2.35)
			var s:=rng.randf_range(.46,1.34) if j==0 else rng.randf_range(.065,.42)
			# Leave a walking line down from the end of the bridge. Stones
			# carried into the channel here should be small enough to step on.
			if not west:
				var access:=Geometry2D.get_closest_point_to_segment(p,Vector2(40.,-117.),Vector2(38.5,-125.))
				if p.distance_to(access)<s+1.:s=minf(s,.16)
			var h:=land.height(p)
			if h<-.35 or land.road(p)<4.+s or land.shelf_distance(p)<1.4+s:continue
			if not _supported(p,Basis.from_scale(Vector3(s,s*.88,s))) or not land.clear(p,s+.35,h):continue
			place("rock_moss_set_012",p,Vector3(s,s*.88,s),rng.randf()*TAU,-s*.19)
			if s>.46:land.obstacle(p,.92*s,h+.53*s)
	# Leave gaps between the larger pebbles along each line of wrack.
	var wash:={}
	for i in 64:
		var origin:=Vector2(rng.randf_range(29.,43.),rng.randf_range(-125.,-121.))
		for j in 11:
			var p:=origin+Vector2(rng.randf_range(-.81,.81),rng.randf_range(-.32,.32))
			var h:=land.height(p)
			if h<-.08 or h>1.15 or land.steep(p,.56):continue
			var s:=.021+.079*pow(rng.randf(),2.)
			var cell:=Vector2i((p/.16).floor())
			if wash.has(cell):continue
			wash[cell]=true
			var tone:=Color(.060,.057,.049).lerp(Color(.26,.24,.225),rng.randf())
			place("scree",p,Vector3(s,rng.randf_range(.54,.93)*s,1.14*s),rng.randf()*TAU,-s*.11,tone)
	# The river washes away seedlings on the low gravel. Clumps above it
	# are still subject to the same slope and stone exclusions as the rest.
	for center in [Vector2(34.,-121.),Vector2(36.,-119.8),Vector2(37.8,-121.),
			Vector2(40.7,-120.1),Vector2(42.4,-121.),Vector2(32.,-122.3)]:
		for j in 28:
			var p:Vector2=center+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.21,1.21)
			if land.height(p)<.67 or land.road(p)<4.:continue
			var yaw:=rng.randf()*TAU
			if j<6:
				place("fern_022" if j%2 else "fern_020",p,Vector3.ONE*rng.randf_range(.82,1.51),yaw,-.04)
			elif j<9:
				place("spikes",p,Vector3.ONE*rng.randf_range(.71,1.12),yaw)
			else:
				place("grass",p,Vector3.ONE*rng.randf_range(.55,.96),yaw,-.025)

func build(map:Land,cache:Resource=null):
	land=map
	if not cache:scatter(map)
	if trees.is_empty():trees=Scenery.grow()
	models["grass"]=botany.grass_cards()
	models["heath"]=models["grass"].duplicate()
	var heath:=botany.grass_mat.duplicate() as ShaderMaterial
	heath.set_shader_parameter("fade_start",61.)
	heath.set_shader_parameter("fade_end",86.)
	models["heath"].surface_set_material(0,heath)
	models["meadow"]=botany.meadow()
	models["coppice"]=Margins.new().shrub()
	if land.shelter.is_empty():land.shelter.resize(Margins.SIDE*Margins.SIDE)
	var cover:=Image.create_from_data(Margins.SIDE,Margins.SIDE,false,Image.FORMAT_R8,land.shelter)
	cover.generate_mipmaps()
	land.shade_map=ImageTexture.create_from_image(cover)
	# Conform individual blades and the bases of wide clumps to the terrain.
	var ground:=Image.create_from_data(Land.N,Land.N,false,Image.FORMAT_RF,map.heights.to_byte_array())
	var relief:=ImageTexture.create_from_image(ground)
	for forms:Array in trees.values():
		for tree:Dictionary in forms:
			tree.body.surface_get_material(0).set_shader_parameter("terrain",relief)
			tree.body.surface_get_material(0).set_shader_parameter("terrain_width",Land.STEP*Land.N)
	for key in ["meadow","grass","heath"]:
		var mat:ShaderMaterial=models[key].surface_get_material(0)
		mat.set_shader_parameter("relief",relief)
		mat.set_shader_parameter("shelter",land.shade_map)
		mat.set_shader_parameter("field_width",float(Land.N)*Land.STEP)
	models["spikes"]=botany.flower_spikes()
	models["scree"]=botany.scree()
	models["yarrow"]=botany.yarrow()
	for asset in ["pine_roots","dead_tree_trunk","shrub_03","fern_02","shrub_02","rock_moss_set_01","tree_stump_01","flower_ursinia"]:
		var scene:Node=load("res://assets/flora/"+asset+".gltf").instantiate()
		var i:=0
		for part: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
			models[asset+str(i)]=part.mesh
			i+=1
		scene.free()
	Woodland.new().install(models,low_spec)
	models["sword"]=botany.sword_fern(6234)
	models["lady"]=botany.sword_fern(289)
	if cache:
		groups=cache.get_meta("groups").duplicate()
		# The cache survives returning to the main menu. Detach only the
		# per-cell arrays that get additional dressing at runtime.
		for kind in ["fern_020","fern_022","spikes","dead_tree_trunk0"]+Array(soil.STONES):
			if groups.has(kind):groups[kind]=groups[kind].duplicate(true)
		land.cells=cache.get_meta("cells").duplicate(true)
	if get_parent() and get_parent().has_node("Sandbox"):
		var route:=preload("res://scripts/rail/route.gd").new()
		route.configure(route.COAST,true)
		land.railway=route
		if cache:land.heights=land.heights.duplicate()
		route.grade(land)
		route.clear_verge(groups)
		# Grass roots sample the cut embankment, including in cached worlds.
		relief.update(Image.create_from_data(Land.N,Land.N,false,Image.FORMAT_RF,land.heights.to_byte_array()))
	_gorge()
	_road_cut()
	_abutments()
	if get_parent() and get_parent().has_node("Sandbox"):soil.min_rock_height=.45
	soil.build(land,groups,models)
	Habitat.new().plant(self)
	if get_parent() and get_parent().has_node("Sandbox"):
		preload("res://scripts/sandbox/shore.gd").plant(self)
	var texture:=ImageTexture.create_from_image(soil.mask)
	for key in ["meadow","grass","heath"]:
		models[key].surface_get_material(0).set_shader_parameter("soil",texture)
	models["windfall"]=botany.windfall(relief,texture,Land.STEP*Land.N)
	_floor_litter()
	for kind in soil.STONES:
		var original:StandardMaterial3D=models[kind].surface_get_material(0)
		var stone:=ShaderMaterial.new()
		stone.shader=preload("res://shaders/stone.gdshader")
		stone.set_shader_parameter("rock",original.albedo_texture)
		stone.set_shader_parameter("grain_tex",preload("res://assets/surface/rock_face_03_Diffuse.jpg"))
		stone.set_shader_parameter("fracture",preload("res://assets/surface/rock_face_03_nor_gl.jpg"))
		stone.set_shader_parameter("face",original.normal_texture)
		stone.set_shader_parameter("moss",preload("res://assets/surface/Moss001_Color.jpg"))
		stone.set_shader_parameter("fiber",preload("res://assets/surface/Moss001_NormalGL.jpg"))
		stone_materials[kind]=stone
	leaf_solver=LeafSolver.new()
	foliage_detail=Node3D.new()
	climbers=Node3D.new()
	add_child(leaf_solver)
	add_child(foliage_detail)
	add_child(climbers)
	_batch()
	if land.railway:preload("res://scripts/rail/verge.gd").plant(self,land.railway)
	_drift()
	_index_forest()

# The west approach cuts through a seam dipping towards the river. The
# long axes follow the contour. Bury the backs, then lay smaller fragments
# at the toe. Soil and camera collision both use the placed scan.
func _road_cut():
	var stones:=[
		[5,-8.6,-124.6,1.08,1.73,1.36,76.],
		[3,-7.4,-122.8,.96,1.32,1.2,132.],
		[0,-5.46,-123.1,1.07,1.98,1.15,101.],
		[4,-4.7,-121.9,.83,1.1,1.11,115.],
		[2,-3.26,-121.55,.71,.99,.76,94.],
		[1,-6.42,-120.88,.52,.91,.8,63.],
		[2,-4.4,-120.47,.36,.48,.4,133.],
		[3,-6.35,-119.9,.22,.21,.32,81.]]
	for row in stones:
		var p:=Vector2(row[1],row[2])
		var s:=Vector3(row[3],row[4],row[5])
		var kind:="rock_moss_set_01"+str(row[0])
		var mesh:Mesh=models[kind]
		var pos:=land.at(p)-Vector3.UP*s.y*.29
		var basis:=Basis(Vector3.RIGHT,.43).rotated(Vector3.BACK,-.14)*Basis(Vector3.UP,deg_to_rad(row[6]))
		var t:=Transform3D(basis.scaled_local(s),pos)
		var batch:Array=groups[kind].get_or_add(Vector2i((p/26.).floor()),[])
		batch.append(t)
		batch.append(Color.WHITE)
		if s.x>.33:land.obstacle(p,s.x*.86,(t*mesh.get_aabb()).end.y)
	var random:=RandomNumberGenerator.new()
	random.seed=478
	for i in 41:
		var p:=Vector2(random.randf_range(-8.9,-2.1),random.randf_range(-120.1,-118.72))
		if land.steep(p,.8):continue
		place("fern_022" if i%3 else "fern_020",p,Vector3.ONE*random.randf_range(1.04,2.04),random.randf()*TAU,-.046)

# Flood wrack catches on the banks below the two bridge approaches.
func _abutments():
	var random:=RandomNumberGenerator.new()
	random.seed=94432
	for base in [Vector2(2.7,-118.62),Vector2(5.82,-109.87),Vector2(40.2,-109.76),Vector2(41.5,-118.8)]:
		if base.x<4.:
			place("dead_tree_trunk0",base,Vector3.ONE*1.19,-.18,-.12)
		for j in 26:
			var p:Vector2=base+Vector2.from_angle(random.randf()*TAU)*random.randf_range(.48,2.18)
			var h:=land.height(p)
			if land.road(p)<3.16 or h<.24 or land.steep(p,.49) or not land.clear(p,.19,h):continue
			var big:=j%3==0
			var kind:String="spikes" if j%4==0 else ("fern_022" if big else "fern_020")
			place(kind,p,Vector3.ONE*random.randf_range(.81,1.75),random.randf()*TAU,-.051)

func _floor_litter():
	var random:=RandomNumberGenerator.new()
	random.seed=2507
	for species in trees:
		for entries:Array in groups.get(species,{}).values():
			for i in range(0,entries.size(),2):
				var base:Vector3=entries[i].origin
				var count:=5 if species.begins_with("aspen") else 1
				for j in count:
					var drift:=Vector2.from_angle(random.randf()*TAU)*random.randf_range(.74,3.3)
					var p:=Vector2(base.x,base.z)+drift
					if land.road(p)<1.76 or not soil.allows(land.at(p)):continue
					var s:=random.randf_range(.67,1.39)
					place("windfall",p,Vector3(s,1.,s),random.randf()*TAU)

# Scanned blocks keyed into the surveyed lip, footwall and exposed
# stream bed. Each row is scan, centre, local scale and strike in degrees.
# Keep the upstream trail and shelf entrance unobstructed.
func _gorge():
	var shelves:=[
		[3,47.6,3.6,-121.0,2.5,3.15,2.31,32],
		[4,48.7,8.9,-120.9,1.82,3.45,1.44,157],
		[5,49.14,12.84,-121.16,1.58,2.32,1.27,16],
		[0,49.67,6.36,-125.25,1.73,2.96,1.84,9],
		[4,49.27,9.35,-127.98,1.89,2.26,1.28,3],
		[3,50.3,11.75,-127.2,1.74,2.19,1.34,126],
		[0,47.85,2.2,-127.3,2.37,2.31,1.16,163],
		[5,47.52,2.3,-131.54,2.96,3.26,1.91,197],
		[3,47.4,6.2,-132.88,2.47,3.41,2.28,62],
		[4,49.03,10.6,-132.11,2.91,3.46,1.82,172],
		[0,49.26,14.29,-132.88,2.43,2.31,1.43,189],
		[5,44.35,4.87,-133.62,1.66,1.77,2.12,76],
		[0,42.19,1.48,-131.76,2.31,2.52,1.08,85],
		[4,44.62,.92,-121.14,1.67,1.96,1.08,157],
		[3,44.28,-.03,-127.25,.84,1.73,1.17,24],
		[5,42.22,.12,-122.64,.91,1.12,1.02,138],
		[3,42.24,1.96,-119.56,1.01,.84,1.57,51],
		[0,39.26,.21,-129.9,1.18,1.09,.74,147],
		[4,38.8,.16,-122.8,.67,.96,.82,102]]
	# Anchor the lower courses to the exposed stone rather than the skyline.
	for bank in [[4,50.8,-135.1,1.87,2.7,2.11,33],[5,53.25,-131.8,1.93,2.7,1.7,68],
		[0,54.8,-129.2,1.56,1.82,1.75,35]]:
		var point:=Vector2(bank[1],bank[2])
		place("rock_moss_set_01"+str(bank[0]),point,Vector3(bank[3],bank[4],bank[5]),deg_to_rad(bank[6]),-1.82)
	for row in shelves:
		var p:=Vector2(row[1],row[3])
		place("rock_moss_set_01"+str(row[0]),p,Vector3(row[4],row[5],row[6]),deg_to_rad(row[7]),row[2]-land.height(p))

func place(kind:String,p:Vector2,s:Vector3,angle:float,y_adjust:=0.0,shade:=Color.WHITE,detail:=false):
	if land.railway and land.railway.clear_radius(p.x,p.y)<3.35:return
	var tile_size:=48.0 if kind=="horizon" else 26.0
	if Woodland.HERBS.has(kind) or kind in ["lady","sword"]:tile_size=12.
	if kind=="meadow":tile_size=9.
	if Habitat.REACH.has(kind):tile_size=Habitat.WIDTH
	var tile:=Vector2i((p/tile_size).floor())
	var batch: Dictionary = groups.get_or_add(kind,{})
	var items: Array=batch.get_or_add(tile,[])
	if detail:items=colony_details.get_or_add(kind,{}).get_or_add(tile,[])
	var pos:=land.at(p)+Vector3.UP*y_adjust
	var orientation:=Basis(Vector3.UP,angle)
	if kind.begins_with("pine_roots") or kind=="dead_tree_trunk0":
		var run:=orientation.x*s.x*(1.43 if kind=="dead_tree_trunk0" else .7)
		var horizontal:=Vector2(run.x,run.z)
		var rise:=land.height(p+horizontal)-land.height(p-horizontal)
		orientation=orientation.rotated(orientation.z,atan2(rise,2.*horizontal.length()))
	items.append(Transform3D(orientation.scaled_local(s),pos))
	items.append(shade)

func _trees():
	for i in 7500:
		var p:=Vector2(rng.randf_range(-229,229),rng.randf_range(-229,229))
		var thick:=land.sample(land.canopy,p)
		var d:=land.road(p)
		if d<4.9 or land.height(p)<.72 or rng.randf()>thick*thick*1.72+.068: continue
		if absf(p.x-22.)<21. and absf(p.y+114.)<6: continue
		if not land.clear(p,1.54,land.height(p)):continue
		var kind:=rng.randi_range(0,2) if rng.randf()>.055 else 3
		var scale_y:=rng.randf_range(.57,1.42)
		if rng.randf()<.2: scale_y*=.46
		_tree(p,kind,scale_y)
	# A few deliberately placed trees frame the road into the valley.
	for point in [Vector2(-68,86),Vector2(-74,80),Vector2(-76,77),Vector2(-55,76),Vector2(-47,55),Vector2(-63,48),Vector2(-78,55),Vector2(-63,34),Vector2(-47,26),Vector2(-51,4),Vector2(-55,99),Vector2(-71,104)]:
		_tree(point,rng.randi_range(0,2),rng.randf_range(.8,1.33))
	for i in 8400:
		var p:=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(210,576)
		if maxf(absf(p.x),absf(p.y))<218. or land.height(p)>171: continue
		var s:=rng.randf_range(.54,1.6)
		var angle:=rng.randf()*TAU
		if land.height(p)<77.:
			place("horizon",p,Vector3.ONE*s,angle,-1.)

func _tree(p:Vector2,kind:int,sy:float):
	# Leave the ridge visible along the high road, with large pines on the flanks.
	var center:=-147.+(p.y+4.)*.27
	if p.y< -11. and p.y> -62. and absf(p.x-center)<8.:
		sy*=.47
	if p==Vector2(-47,26):sy=.41
	if p.x>31. and p.x<40. and p.y< -118. and p.y> -127.:sy*=.16
	var sx:=sy*rng.randf_range(.67,1.25)
	var angle:=rng.randf()*TAU
	var tint:=Color(rng.randf_range(.73,1.19),rng.randf_range(.74,1.1),rng.randf_range(.72,1.17))
	place("pine"+str(kind),p,Vector3(sx,sy,sx),angle,0,tint)
	land.obstacle(p,.275*sx,land.height(p)+sy*15.)

func _ground_cover():
	for j in 270000:
		var p:=Vector2(rng.randf_range(-207,207),rng.randf_range(-207,207))
		var h:=land.height(p)
		if Land.BRIDGE.grow(1.2).has_point(p):continue
		if h<.25:continue
		var d:=land.road(p)
		if d<2.24 or (d>32 and rng.randf()<.42): continue
		var under:=land.sample(land.canopy,p)
		var patch:=land.noise.get_noise_2d(p.x*.137,p.y*.137)
		if rng.randf()<.04+under*.32-patch*.51:continue
		var amount:=rng.randf_range(.85,1.74)*smoothstep(2.05,3.39,d)
		var shade:=lerpf(.64,1.21,clampf(.61+patch*.85-under*.45,0,1))
		var tint:=Color(.85+patch*.55,1.06+patch*.25,.82-patch*.18)*shade
		var angle:=rng.randf()*TAU
		var size:=Vector3(1.2,amount*(.83+patch*.72),1.2)
		place("grass",p,size,angle,-.022,tint)
		if d<33. or (absf(p.y+120.)<49. and absf(p.x-22.)<40.) or j%3==0:
			place("meadow",p,Vector3(1.,size.y*.94,1.),angle,0.,tint)
		if d>3.23 and j%14==0:
			var style:=rng.randf()
			if style<.45+under*.42:
				place("fern_02"+str(rng.randi_range(0,1)*2),p,Vector3.ONE*rng.randf_range(.87,2.05),rng.randf()*TAU)
			elif style<.78:
				place("shrub_021",p,Vector3.ONE*rng.randf_range(.34,1.21),rng.randf()*TAU)
			elif d<16:
				for k in 4:
					var flower:=p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.1,.89)
					place("flower_ursinia3",flower,Vector3.ONE*rng.randf_range(1.97,3.27),rng.randf()*TAU)
	# Continuous, denser grass along the verges and occasional growth on the median.
	for trail in land.trails:
		for k in trail.size()-1:
			for j in 22:
				var v:=trail[k].lerp(trail[k+1],rng.randf())
				var p:=Vector2(v.x,v.z)
				var t:=trail[k+1]-trail[k]
				var side:=Vector2(t.z,-t.x).normalized()
				p+=side*rng.randf_range(2.23,5.69)*(-1 if j%2 else 1)
				if j<2: p=Vector2(v.x,v.z)+side*rng.randf_range(-.29,.29)
				if Land.BRIDGE.grow(1.).has_point(p) or land.height(p)<.4: continue
				var s:=rng.randf_range(.38,1.13) if j>1 else rng.randf_range(.14,.34)
				var yaw:=rng.randf()*TAU
				place("grass",p,Vector3(s,s*.84,s),yaw,-.014)
				place("meadow",p,Vector3(s,s*.92,s),yaw,0)

func _boulders():
	for i in 3100:
		var p:=Vector2(rng.randf_range(-207,207),rng.randf_range(-207,207))
		var d:=land.road(p)
		if d<3.7 or Land.BRIDGE.grow(3).has_point(p) or land.height(p)<-.48:continue
		var s:=minf(.22+pow(rng.randf(),3.)*2.4,(d-3.)*.55)
		if i%10==0:
			place("tree_stump_010",p,Vector3.ONE*rng.randf_range(.72,1.8),rng.randf()*TAU,-.04)
		else:
			var shape:=2 if i%3 else 1
			s=minf(s,maxf(.11,land.shelf_distance(p)-1.02))
			place("rock_moss_set_01"+str(shape),p,Vector3.ONE*s,rng.randf()*TAU,-.14*s)
			if s>.48:land.obstacle(p,s*.92,land.height(p)+s*.58)
	# Independent stream for verge stones. Preserve the existing seed layout.
	rng.state=5652928668452832714
	for trail in land.trails:
		for v in trail:
			for i in 3:
				var p:=Vector2(v.x,v.z)+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(2.4,8)
				if land.road(p)<2.2 or Land.BRIDGE.grow(1.).has_point(p):continue
				place("rock_moss_set_012",p,Vector3.ONE*rng.randf_range(.044,.29),rng.randf()*TAU)

# Shape the trees along the banks to keep the trail and falls in view.
# Carry the same adjustments over to the distant layer.
func _shore_form(t:Transform3D) -> Transform3D:
	var point:=Vector2(t.origin.x,t.origin.z)
	if point==Vector2(-53.5,66.) or point==Vector2(-55.,76.):
		t.basis=t.basis.scaled_local(Vector3(.73,1.,.73))
	if point==Vector2(-56.,81.):
		t.basis=t.basis.scaled_local(Vector3(.83,1.07,.83))
	if point==Vector2(-55.,99.):
		t.basis=t.basis.rotated(Vector3.UP,-1.32).scaled_local(Vector3(.91,1.,.91))
	if point==Vector2(-67.2,97.) or point.distance_to(Vector2(11.,-97.))<.1:
		t.basis=t.basis.scaled_local(Vector3(.89,1.,.89))
	return t

func _instances(mesh:Mesh,items:Array) -> MultiMesh:
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.use_colors=true
	multi.mesh=mesh
	multi.instance_count=items.size()/2
	for i in multi.instance_count:
		multi.set_instance_transform(i,items[2*i])
		multi.set_instance_color(i,items[2*i+1])
	return multi

# Walking enables the local detail layer. Changes to the batch ranges
# are needed only at a mode switch, never during ordinary camera motion.
func configure(walking:bool,economy:bool):
	var value:=economy or not walking
	if configured and walking==walking_detail and value==lean_profile:return
	configured=true
	stream_dirty=true
	walking_detail=walking
	lean_profile=value
	foliage_detail.visible=walking and not economy
	climbers.visible=walking
	leaf_solver.visible=walking
	if not walking:leaf_solver.park()
	RenderingServer.global_shader_parameter_set("driving_profile",value)
	for node:MultiMeshInstance3D in quality_ranges:
		var ranges:Vector2=quality_ranges[node]
		node.visibility_range_end=ranges.y if value else ranges.x

# Split out small trail stones so a boulder in the same tile cannot keep
# dozens of pebbles and their shadows alive to the far visibility distance.
func _split_stones(mesh:Mesh,material:ShaderMaterial,items:Array)->Array:
	var large:=[]
	var small:=[]
	for i in range(0,items.size(),2):
		var t:Transform3D=items[i]
		var batch:Array=small if t.basis.x.length()<.34 else large
		batch.append(t)
		batch.append(items[i+1])
	if not small.is_empty():
		var pebbles:=MultiMeshInstance3D.new()
		pebbles.multimesh=_instances(mesh,small)
		pebbles.material_override=material
		pebbles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pebbles.lod_bias=.23
		pebbles.visibility_range_end=27.+_padding(pebbles,small)
		_index_draw(pebbles,small,Vector2(27.,27.))
		add_child(pebbles)
	return large

# Godot culls a MultiMesh by its AABB centre. The shaders use the root of
# each tree. The largest distance between these points bounds the error in
# either direction, including on steep ground and in sparsely occupied cells.
func _padding(node:MultiMeshInstance3D,items:Array)->float:
	node.custom_aabb=node.multimesh.get_aabb().grow(.45)
	var center:=node.custom_aabb.get_center()
	var squared:=0.
	for i in range(0,items.size(),2):
		squared=maxf(squared,center.distance_squared_to(items[i].origin))
	return sqrt(squared)+.5

# Keep these bounds paired with tree_motion.gdshaderinc. Only the draw
# bounds use the padding. Each tree switches on its own world-space root.
class TreeBatch:
	var mesh:MultiMesh
	var items:Array
	var exit:Vector2
	var center:Vector3
	var reach:float
	var centers:=PackedVector3Array()
	var extents:=PackedVector3Array()
	var mask:=-1
	var slot:=-1

const TREE_STEP:=2.0
var tree_batches:Array[TreeBatch]=[]
var tree_pages:Dictionary={}
var tree_eye:=Vector3.INF
var tree_facing:=Vector3.ZERO
var tree_size:=Vector2.ZERO
var tree_fov:=0.

var tree_draws:Array[MultiMeshInstance3D]=[]
var tree_casters:Array[MultiMeshInstance3D]=[]
var colony_patches:Array[Patch]=[]

func set_low_spec(enabled:bool):
	low_spec=enabled
	if not low_spec and not models.has("sorrel"):Woodland.new().install(models)
	for node in tree_draws:node.lod_bias=.33 if low_spec else .62
	for node in tree_casters:node.visibility_range_end=45. if low_spec else 54.
	# Only the colony buffers depend on this preset. Keep the same spatial
	# index and let the next stream pass repopulate visible patches.
	for patch in colony_patches:
		_retire(patch)
		patch.buffer=PackedFloat32Array()
	stream_dirty=true

func _tree_lod(node:MultiMeshInstance3D,items:Array,broad:bool):
	var leave:=Vector2(48.,41.) if broad else Vector2(45.,39.)
	var padding:=_padding(node,items)
	quality_ranges[node]=leave+Vector2.ONE*padding
	node.lod_bias=.33 if low_spec else .62
	tree_draws.append(node)
	_index_draw(node,items,leave)

# Reuse the tree mask kernel for the short-range layers. Each of these
# shaders already collapses at its own root distance. The caster stays
# independent, and the original custom_aabb keeps the mesh LOD stable.
func _index_draw(node:MultiMeshInstance3D,items:Array,leave:Vector2):
	if items.size()>126:return # fallback to the ordinary cell bounds
	var batch:=TreeBatch.new()
	batch.mesh=node.multimesh
	batch.items=items
	batch.exit=leave
	var shape:=batch.mesh.mesh.get_aabb()
	for j in batch.mesh.instance_count:
		var bounds:AABB=items[j*2]*shape
		batch.centers.append(bounds.get_center())
		batch.extents.append(bounds.size*.5)
	# Bound roots separately from the rendered crowns. This also works
	# when running traversal checks with the dummy rendering server.
	var roots:=AABB(items[0].origin,Vector3.ZERO)
	for j in range(2,items.size(),2):roots=roots.expand(items[j].origin)
	batch.center=roots.get_center()
	batch.reach=roots.size.length()*.5+leave.x+TREE_STEP+.1
	tree_batches.append(batch)
	var center:=Vector2(batch.center.x,batch.center.z)
	var margin:=Vector2.ONE*batch.reach
	var lo:=Vector2i(((center-margin)/PAGE).floor())
	var hi:=Vector2i(((center+margin)/PAGE).floor())
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			tree_pages.get_or_add(Vector2i(x,z),[]).append(batch)

# A cell can straddle the end of the mesh-to-atlas transition. Pack only
# the trees that can still contribute pixels before the next rescan. Keep
# the cell bounds fixed so the engine's wood LOD and culling stay stable.
func _trim_trees(eye:Vector3,planes:Array[Plane]):
	tree_eye=eye
	if planner:
		var changes:PackedInt64Array=planner.tree_changes(eye,planes,lean_profile)
		for i in range(0,changes.size(),2):
			_submit_trees(tree_batches[changes[i]],changes[i+1])
		return
	var axes:=PackedVector3Array()
	for plane in planes:axes.append(plane.normal.abs())
	var key:=Vector2i((Vector2(eye.x,eye.z)/PAGE).floor())
	for batch:TreeBatch in tree_pages.get(key,[]):
		if eye.distance_squared_to(batch.center)>batch.reach*batch.reach:continue
		var end:float=(batch.exit.y if lean_profile else batch.exit.x)+TREE_STEP+.05
		var mask:=0
		for j in batch.mesh.instance_count:
			var pose:Transform3D=batch.items[j*2]
			if eye.distance_squared_to(pose.origin)>=end*end:continue
			# Keep the whole box, including its upper branches, until it is
			# clear of the camera's next two metres and five degrees of turn.
			# The independent tree shadow proxies remain in the light pass.
			var center:=batch.centers[j]
			var half_size:=batch.extents[j]
			var margin:=TREE_STEP+.35+.116*(eye.distance_to(center)+half_size.length())
			var visible_tree:=true
			for i in planes.size():
				if planes[i].distance_to(center)>axes[i].dot(half_size)+margin:
					visible_tree=false
					break
			if visible_tree:mask|=1<<j
		if mask==batch.mask:continue
		_submit_trees(batch,mask)

func _submit_trees(batch:TreeBatch,mask:int):
	batch.mask=mask
	var count:=0
	if planner and batch.slot>=0:
		if mask:
			batch.mesh.buffer=planner.draw_rows(batch.slot)
			while mask:
				mask&=mask-1
				count+=1
		batch.mesh.visible_instance_count=count
		return
	for j in batch.mesh.instance_count:
		if not (mask & (1<<j)):continue
		batch.mesh.set_instance_transform(count,batch.items[j*2])
		batch.mesh.set_instance_color(count,batch.items[j*2+1])
		count+=1
	batch.mesh.visible_instance_count=count

func _batch():
	var skyline_tiles:={}
	for kind:String in groups:
		if kind.begins_with("far"):continue # Legacy duplicate pine transforms.
		var pine:=kind.begins_with("pine") and kind.length()==5
		var habitat:=Habitat.REACH.has(kind) and kind not in Habitat.TIMBER
		var streamed:=habitat or Woodland.HERBS.has(kind) or STREAMED.has(kind) or kind.begins_with("flower") or kind.begins_with("fern")
		var horizon:=kind=="horizon"
		for key in groups[kind]:
			var cell=groups[kind][key]
			if cell is PackedFloat32Array:
				_register(kind,key,[],cell)
				continue
			var items:Array=cell
			if Woodland.HERBS.has(kind) or kind in ["spikes","yarrow","sword","lady","coppice"] or kind.begins_with("flower") or kind.begins_with("shrub") or kind.begins_with("fern"):
				items=soil.plants(items)
				if items.is_empty():continue
			if streamed:
				_register(kind,key,items)
				continue
			var species:String=kind
			var mesh:Mesh
			var form_data:Color
			if trees.has(species):
				items=items.duplicate()
				for j in range(0,items.size(),2):
					items[j]=_shore_form(items[j])
				var variant:=posmod(hash(key)^hash(species),Arbor.FORMS)
				var tree:Dictionary=trees[species][variant]
				mesh=tree.body
				if tree.has("frame"):form_data=tree.frame
				var shadow:=MultiMeshInstance3D.new()
				shadow.multimesh=_instances(tree.caster,items)
				shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				shadow.visibility_range_end=45. if low_spec else 54.
				tree_casters.append(shadow)
				add_child(shadow)
				for j in range(0,items.size(),2):
					leaf_solver.include_tree(items[j],tree,items[j+1])
				if tree.climber.get_surface_count()>0:
					var vine:=MultiMeshInstance3D.new()
					vine.multimesh=_instances(tree.climber,items)
					vine.visibility_range_end=11.+_padding(vine,items)
					vine.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					_index_draw(vine,items,Vector2(11.,11.))
					climbers.add_child(vine)
				if tree.tips.get_surface_count()>0:
					var extra:=MultiMeshInstance3D.new()
					extra.multimesh=_instances(tree.tips,items)
					extra.visibility_range_end=14.+_padding(extra,items)
					extra.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					_index_draw(extra,items,Vector2(14.,14.))
					foliage_detail.add_child(extra)
			else:
				if not horizon:mesh=models[kind]
			if horizon or (trees.has(kind) and kind!="pine3"):
				for j in range(0,items.size(),2):
					var pose:Transform3D=items[j]
					var p:=Vector2(pose.origin.x,pose.origin.z)
					var tile:=Vector2i((p/96.).floor())
					var batch:Array=skyline_tiles.get_or_add(tile,[])
					var tint:Color=items[j+1]
					tint.a=1. if horizon else .5
					if horizon:
						var seed_value:=posmod(hash(p),997)
						var type:=0 if seed_value%5<2 else (1 if seed_value%5<4 else 2)
						form_data=trees["pine"+str(type)][seed_value%Arbor.FORMS].frame
						var cool:=smoothstep(28.,78.,pose.origin.y)
						tint=Color(.81,.89,.83).lerp(Color(.57,.71,.78),cool)
						tint*=.83+.29*(seed_value/997.)
						tint.a=1.
					batch.append(pose)
					batch.append(tint)
					batch.append(form_data)
				if horizon:continue
			if kind.begins_with("rock_moss"):
				items=_split_stones(mesh,stone_materials[kind],items)
				if items.is_empty():continue
			var multi:=_instances(mesh,items)
			var node:=MultiMeshInstance3D.new()
			node.multimesh=multi
			if stone_materials.has(kind):node.material_override=stone_materials[kind]
			if kind.begins_with("shrub"):
				node.lod_bias=.36
			elif kind.begins_with("pine_roots") or kind in ["tree_stump_010","dead_tree_trunk0"]:
				node.lod_bias=.33
			elif kind.begins_with("rock_moss"):
				node.lod_bias=.52
			# The shader finishes each plant's fade before the bounding box
			# of the 26 m cell (9 m for blades) can leave the active range.
			if kind in Habitat.ROCKS:
				node.visibility_range_end=159.+_padding(node,items)
				node.lod_bias=.52
			elif kind in Habitat.TIMBER:
				node.visibility_range_end=Habitat.REACH[kind].x+_padding(node,items)
				node.lod_bias=.46
			elif kind=="pine3":
				node.visibility_range_end=120.+_padding(node,items)
				_index_draw(node,items,Vector2(120.,120.))
			elif pine or kind.begins_with("aspen"):
				_tree_lod(node,items,kind.begins_with("aspen"))
			elif kind.begins_with("pine_roots"):node.visibility_range_end=36.
			elif kind.begins_with("dead_tree"):node.visibility_range_end=63.
			elif kind.begins_with("shrub_03"):node.visibility_range_end=49.
			elif kind.begins_with("shrub_02"):quality_ranges[node]=Vector2(63.,47.)
			elif kind.begins_with("rock_moss"):
				var largest:=0.
				for j in range(0,items.size(),2):
					largest=maxf(largest,items[j].basis.x.length())
				node.visibility_range_end=lerpf(70.,161.,smoothstep(.65,1.75,largest))+_padding(node,items)
			elif kind.begins_with("tree_stump"):quality_ranges[node]=Vector2(68.,50.)
			if trees.has(species) or kind=="dead_tree_trunk0" or kind.begins_with("shrub") or kind.begins_with("fern") or kind.begins_with("pine_roots"):
				node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
	CrownAtlas.install(self,skyline_tiles)
	groups={}
	colony_details.clear()

func _aspen(p:Vector2,kind:int,s:float):
	if p.x< -134. and p.y< -4. and p.y> -56.:s*=.35
	if p.x>29. and p.x<44. and p.y< -118. and p.y> -127.:s*=.27
	if p==Vector2(-67.2,97) or p==Vector2(-68,94):kind=0
	if p.distance_to(Vector2(14.5,-99.3))<.85:s*=1.37
	if land.road(p)<3.75 or land.height(p)<.23 or Land.BRIDGE.grow(3.).has_point(p):return
	place("aspen"+str(kind),p,Vector3(s,s*rng.randf_range(.93,1.35),s),rng.randf()*TAU,-.08)
	land.obstacle(p,.27*s,land.height(p)+s*9.)

func _groves():
	# Offset the crowns on opposite sides of each opening, keeping sightlines to the water.
	for point in [Vector3(-67.2,1.07,97),Vector3(-68,.84,94),Vector3(-56.4,1.26,89.7),Vector3(-53,.62,87),Vector3(-67,.7,74),Vector3(-53.5,.94,66),Vector3(-73,1.1,62),Vector3(-49,1.15,47),Vector3(-65,.74,36),Vector3(-50,.79,23)]:
		_aspen(Vector2(point.x,point.z),rng.randi_range(0,2),point.y)
	for i in 124:
		var origin:=Vector2(rng.randf_range(-164,155),rng.randf_range(-144,159))
		if land.road(origin)>33. and land.height(origin)>5.:continue
		var species:=rng.randi_range(0,2)
		for j in rng.randi_range(3,8):
			var p:=origin+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(1.,10.)
			if land.clear(p,1.25,land.height(p)):
				_aspen(p,species if j>1 else 0,rng.randf_range(.36,1.08))

func _creek():
	rng.state=-7439153328836162000
	# Narrow stream north of the lake. The same bend function carves the banks in Land.
	for side in [-1.,1.]:
		for i in 165:
			var z:=rng.randf_range(-161,-86)
			if absf(z+114.)<5.:continue
			var p:=Vector2(land.channel(z)+side*rng.randf_range(3.6,11.7),z)
			if land.road(p)<5.:continue
			var rock:=minf(rng.randf_range(.28,1.81),maxf(.13,land.shelf_distance(p)-.87))
			place("rock_moss_set_012",p,Vector3(rock,rock*rng.randf_range(.75,1.45),rock),rng.randf()*TAU,-rock*.07)
			if rock>.58:land.obstacle(p,rock*.87,land.height(p)+rock*.71)
			if i%13==0:
				_aspen(p+Vector2(4.*side,0),rng.randi_range(0,2),rng.randf_range(.44,.92))
	for p in [Vector2(20,-98),Vector2(26,-130),Vector2(14,-146),Vector2(20,-102)]:
		place("dead_tree_trunk0",p,Vector3.ONE*1.83,rng.randf_range(-.71,.71),-.09)

func _understory():
	rng.state=2706637825113991515
	for trail in land.trails:
		for j in trail.size()-1:
			var p:=Vector2(trail[j].x,trail[j].z)
			var tangent:=trail[j+1]-trail[j]
			var side:=Vector2(-tangent.z,tangent.x).normalized()
			var theta:=atan2(-side.y,side.x)
			var q:=p+side*rng.randf_range(3.1,6.1)*(1 if j%2 else -1)
			if land.height(q)<.19 or Land.BRIDGE.grow(4.).has_point(q) or land.road(q)<2.71:continue
			if j%6==0:
				place("pine_roots"+str((j/6)%2),q,Vector3.ONE*rng.randf_range(1.08,1.93),theta,-.058)
			if j%11==0:
				place("dead_tree_trunk0",q,Vector3.ONE*rng.randf_range(1.,1.67),theta+1.41,-.085)
			var hue:=rng.randf()
			for i in 7:
				var pos:=q+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.1,1.32)
				var size:=rng.randf_range(.91,1.79)
				if hue<.31:
					place("flower_ursinia3",pos,Vector3.ONE*size*2.5,rng.randf()*TAU)
				elif hue<.77:
					place("shrub_030",pos,Vector3.ONE*size,rng.randf()*TAU)
				else:
					place("fern_022",pos,Vector3.ONE*size*1.5,rng.randf()*TAU)

func _flowers():
	for trail in land.trails:
		for j in trail.size()-1:
			var at:=trail[j]
			var v:=trail[j+1]-at
			var normal:=Vector2(v.z,-v.x).normalized()
			var p:=Vector2(at.x,at.z)+normal*rng.randf_range(2.71,4.85)*(-1. if j%3==0 else 1.)
			if land.height(p)<.47 or Land.BRIDGE.grow(2.).has_point(p):continue
			if j%4==0:
				for k in 8:
					var pos:=p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.21,1.32)
					if land.road(pos)>2.12:
						place("spikes",pos,Vector3.ONE*rng.randf_range(.62,1.14),rng.randf()*TAU)
			if j%6==1:
				for k in 4:
					var pos:=p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.09,1.22)
					if land.road(pos)>2.25:
						place("rock_moss_set_012",pos,Vector3.ONE*rng.randf_range(.26,.84),rng.randf()*TAU,-.09)
			if j%3==2:
				place("shrub_021",p,Vector3.ONE*rng.randf_range(.6,1.23),rng.randf()*TAU)

func _accents():
	rng.seed=419
	for trail in land.trails:
		for j in trail.size()-1:
			var t:=trail[j+1]-trail[j]
			var side:=Vector2(-t.z,t.x).normalized()
			for i in 33:
				var v:=trail[j]+t*rng.randf()
				var along:=Vector2(v.x,v.z)
				var offset:=rng.randf_range(-2.86,2.86)
				var p:=along+side*offset
				if Land.BRIDGE.grow(.45).has_point(p):continue
				var r:=rng.randf_range(.022,.096)
				if absf(offset)>1.73:r*=rng.randf_range(.88,2.12)
				elif absf(absf(offset)-.96)<.18:r*=.54
				var tone:=Color(.063,.042,.029).lerp(Color(.36,.31,.25),rng.randf()*.73)
				place("scree",p,Vector3(r,r*rng.randf_range(.39,1.),r*1.34),rng.randf()*TAU,-.006,tone)
				if i%6==0:
					for n in 6:
						var q:=p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.04,.37)
						place("scree",q,Vector3.ONE*r*rng.randf_range(.18,.66),rng.randf()*TAU,-.004,tone)
			# Torn turf and low plants growing into the edges of the gravel.
			for i in 19:
				var v:=trail[j]+t*rng.randf()
				var p:=Vector2(v.x,v.z)+side*rng.randf_range(1.63,3.56)*(-1. if i%2 else 1.)
				if Land.BRIDGE.grow(.6).has_point(p) or land.road(p)<1.54:continue
				var s:=rng.randf_range(.42,.92)*smoothstep(1.44,2.77,land.road(p))
				place("grass",p,Vector3(.75,s,.75),rng.randf()*TAU,-.024,Color(.85,.75,.56))
	# Deliberately staggered trunks, stones and groups of lupines on the low shore.
	for o in [Vector3(-49.2,.97,32),Vector3(-64.9,.92,29),Vector3(-52.4,1.24,6.8),
			Vector3(-54.3,.72,54),Vector3(-68.4,.71,77),Vector3(-59.7,1.,6.),Vector3(42.,1.22,-108.4),
			Vector3(16.,1.08,-104.6),Vector3(-56.,1.12,81),Vector3(-67.,.87,53)]:
		var p:=Vector2(o.x,o.z)
		_aspen(p,1 if o.z in [32.,6.8,-108.4] else 0,o.y)
	for o in [Vector2(-56.3,84),Vector2(-51.7,39),Vector2(-65.8,83),Vector2(-63.5,61.),
			Vector2(-55.6,9),Vector2(-50.4,35),Vector2(-57.6,91),Vector2(-60.,47),Vector2(-76.,67.)]:
		for i in 18:
			var p:Vector2=o+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.15,1.43)
			if land.road(p)<2.31:continue
			if i==0 or i==5:
				var r:=minf(rng.randf_range(.55,1.27),(land.road(p)-1.91)*.7)
				place("rock_moss_set_011",p,Vector3.ONE*r,rng.randf()*TAU,-.26*r)
				land.obstacle(p,.93*r,land.height(p)+.44*r)
			else:
				place("spikes" if i%3 else "fern_020",p,Vector3.ONE*rng.randf_range(.72,1.39),rng.randf()*TAU)
	# Stones project just through the standing waves in the channel.
	for i in 87:
		var z:=rng.randf_range(-144.,-91.)
		var x:=land.channel(z)+rng.randf_range(-5.,5.)
		var p:=Vector2(x,z)
		if absf(z+114.)<2.85 or land.height(p)>.01:continue
		var s:=minf(rng.randf_range(.31,1.04),maxf(.12,land.shelf_distance(p)-.53))
		place("rock_moss_set_012",p,Vector3(s,s*1.09,s*.85),rng.randf()*TAU,-land.height(p)-s*.26)
	rng.state=-1039692182285676311
	# Younger autumn trees flank both approaches.
	for pt in [Vector3(36.,1.19,-130.),Vector3(30.,1.12,-129.6),Vector3(32.,1.04,-126.8),Vector3(45.,.43,-118.9),
			Vector3(42.,.78,-107.8),Vector3(-64.5,1.24,7.),Vector3(-66.,.82,.6),
			Vector3(-56.,1.02,3.6),Vector3(-70.,.81,59.5),Vector3(-77.,1.01,53.4)]:
		_aspen(Vector2(pt.x,pt.z),1,pt.y)
	for pt in [Vector2(-53.,93.7),Vector2(-49.,75.),Vector2(-47.,65.),Vector2(-49.1,84.3),
			Vector2(-51.6,97.),Vector2(-66.7,51.),Vector2(-73.,41.),Vector2(33.4,-101.)]:
		if land.road(pt)>4.1:
			_tree(pt,0,rng.randf_range(.53,1.16))
	for point in [Vector2(-78.,70.),Vector2(-66.,59.2),Vector2(-63.,54.),Vector2(-67.,64.),
			Vector2(-58.,87.),Vector2(-57.,49.),Vector2(-65.,9.),Vector2(-54.,2.),Vector2(-67.,0.),
			Vector2(-57.,7.),Vector2(-64.,6.),Vector2(-51.5,44.),Vector2(-65.8,88.),Vector2(-69.,81.)]:
		for j in 38:
			var p:Vector2=point+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.12,3.12)
			if land.road(p)<2.16:continue
			if j<2:
				var r:=minf(rng.randf_range(.45,1.51),(land.road(p)-1.97)*.71)
				place("rock_moss_set_012",p,Vector3.ONE*r,rng.randf()*TAU,-.15*r)
				if r>.52:land.obstacle(p,.85*r,land.height(p)+.53*r)
			elif j%4==1:
				place("fern_020",p,Vector3.ONE*rng.randf_range(.86,1.55),rng.randf()*TAU)
			else:
				place("flower_ursinia3",p,Vector3.ONE*rng.randf_range(2.15,4.1),rng.randf()*TAU)
	# Patches of low vegetation fill the pockets between the large grass clumps.
	for path in land.trails:
		for j in path.size()-1:
			var tangent:=path[j+1]-path[j]
			var side:=Vector2(tangent.z,-tangent.x).normalized()
			for i in 3:
				var at:=path[j]+rng.randf()*tangent
				var p:=Vector2(at.x,at.z)+side*rng.randf_range(2.71,8.74)*(-1 if i%2 else 1)
				var color:=Color(.98,.71,.24) if j%3 else Color(.94,.93,.92)
				if Land.BRIDGE.grow(1.8).has_point(p) or land.height(p)<.39:continue
				for k in 9:
					var q:=p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.1,1.59)
					if land.road(q)<2.17:continue
					if k<4:place("yarrow",q,Vector3.ONE*rng.randf_range(.6,1.3),rng.randf()*TAU,0.,color)
					place("grass",q,Vector3(1.,rng.randf_range(.81,1.52),1.),rng.randf()*TAU,-.035,Color(.91,.79,.58))

# A light scattering of pollen above the verge.
func _drift():
	var cloud:=QuadMesh.new()
	var random:=RandomNumberGenerator.new()
	random.seed=34493
	var transforms:Array[Transform3D]=[]
	for path in land.trails:
		for j in path.size()-1:
			for i in 3:
				var p:=path[j].lerp(path[j+1],random.randf())
				var q:=Vector2(p.x,p.z)+Vector2.from_angle(random.randf()*TAU)*random.randf_range(0.,7.)
				var pos:=land.at(q)+Vector3.UP*random.randf_range(.49,4.31)
				var extent:=Vector3.ONE*random.randf_range(.007,.021)
				transforms.append(Transform3D(Basis.from_scale(extent),pos))
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/drift.gdshader")
	var mesh:=MultiMesh.new()
	mesh.mesh=cloud
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.instance_count=transforms.size()
	for i in transforms.size():mesh.set_instance_transform(i,transforms[i])
	var motes:=MultiMeshInstance3D.new()
	motes.multimesh=mesh
	motes.material_override=mat
	motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)

# Only store the transform lists of sleeping ground-cover cells. The
# terrain, collision, major trees and skyline stay resident for long views.
const STREAMED={
	"coppice":Vector2(106,87),"heath":Vector2(106,87),
	"lady":Vector2(47,37),"sword":Vector2(47,37),
	"grass":Vector2(73,59),"meadow":Vector2(27,18),"scree":Vector2(45,36),
	"spikes":Vector2(62,42),"yarrow":Vector2(43,38),"windfall":Vector2(34,0)
}
class Patch:
	var slot:=-1
	var kind:String
	var items:Array
	var compact_size:=-1
	var buffer:PackedFloat32Array
	var ranges:Vector2
	var node:MultiMeshInstance3D
	var priority:float
	var half_span:float
	var fade_end:=Vector2.ZERO

# Each page indexes every district that could be needed from anywhere in it.
# Only transform references live here. The GPU sees the resident subset.
const PAGE:=48.
const RESCAN:=5.
const KEEP:=12.
var pages:={}
var page:=Vector2i.MAX
var districts:={}
var active:Dictionary={}
var previous:=Vector2.INF
var pending:Array[Patch]=[]
var stream_dirty:=true

# The extension owns only numeric bounds. Keep Godot resources and the
# actual residency flags here, including changes from speculative uploads.
var planner:RefCounted
# Keep these endpoints in sync with foliage, meadow and grit vertex fades.
const COVER_ENDS:={
	"grass":Vector2(52.,52.*.77),"meadow":Vector2(19.,10.),"scree":Vector2(25.,16.),
	"heath":Vector2(86.,86.*.77),"coppice":Vector2(86.,67.),"windfall":Vector2(16.,16.),
	"spikes":Vector2(42.,23.),"yarrow":Vector2(24.,19.),
	"lady":Vector2(27.,17.),"sword":Vector2(27.,17.)
}
const COVER_STEP:=2.
var ground_cover:RefCounted
var clip_cover:=false
var tree_up:=Vector3.ZERO
var cover_eye:=Vector3.INF
var cover_dirty:=false
var new_cover:=false
var district_centers:=PackedVector2Array()
var indexed_patches:Array[Patch]=[]
var resident:=PackedByteArray()

func _index_forest():
	if "--script-forest" in OS.get_cmdline_user_args():return
	const INDEX=&"AlderForestIndex"
	if not ClassDB.class_exists(INDEX):
		# Direct --script runs can precede the editor's extension scan.
		var file:="res://native/bin/"+OS.get_name().to_lower()+"/forest.gdextension"
		if FileAccess.file_exists(file):GDExtensionManager.load_extension(file)
	if not ClassDB.class_exists(INDEX):return
	var index=ClassDB.instantiate(INDEX)
	index.configure(TREE_STEP,RESCAN,KEEP)
	var bulk:bool=index.has_method("bind_rows")
	for slot in tree_batches.size():
		var batch:=tree_batches[slot]
		var roots:=PackedVector3Array()
		for j in range(0,batch.items.size(),2):roots.append(batch.items[j].origin)
		if not index.add_batch(batch.center,batch.reach,batch.exit,roots,batch.centers,batch.extents):return
		if bulk and index.bind_rows(slot,batch.items):batch.slot=slot
	for center:Vector2 in districts:
		var ranges:=PackedVector2Array()
		var spans:=PackedFloat64Array()
		for patch:Patch in districts[center]:
			patch.slot=indexed_patches.size()
			indexed_patches.append(patch)
			ranges.append(patch.ranges)
			spans.append(patch.half_span)
		if not index.add_district(center,ranges,spans):return
		district_centers.append(center)
	resident.resize(indexed_patches.size())
	planner=index
	if ClassDB.class_exists(&"AlderGroundCover") and "--full-patches" not in OS.get_cmdline_user_args():
		var native=ClassDB.instantiate(&"AlderGroundCover")
		if native.has_method("pack_items"):
			ground_cover=native
			if native.has_method("attach_view") and "--distance-cover" not in OS.get_cmdline_user_args():
				clip_cover=native.set_relief(land.heights,Land.N,Land.STEP)
	leaf_solver.index_forms(trees)

func _register(kind:String,key:Vector2i,items:Array,buffer:=PackedFloat32Array()):
	var patch:=Patch.new()
	patch.kind=kind
	patch.fade_end=COVER_ENDS.get(kind,Habitat.REACH.get(kind,Vector2.ZERO))
	if Woodland.HERBS.has(kind):
		patch.fade_end=Vector2(1.,.68)*float(Woodland.HERBS[kind][2])
	patch.items=items
	if colony_details.has(kind) and colony_details[kind].has(key):
		patch.compact_size=items.size()
		patch.items.append_array(colony_details[kind][key])
		colony_patches.append(patch)
	patch.buffer=buffer
	patch.ranges=STREAMED.get(kind,Vector2(53,38))
	if Woodland.HERBS.has(kind):
		var radius:float=Woodland.HERBS[kind][2]
		patch.ranges=Vector2(radius+20.,radius*.68+20.)
	var span:=9. if kind=="meadow" else 26.
	if Habitat.REACH.has(kind):
		span=Habitat.WIDTH
		patch.ranges=Habitat.REACH[kind]+Vector2.ONE*(.708*span+1.)
	if Woodland.HERBS.has(kind) or kind in ["lady","sword"]:
		span=12.
		patch.ranges-=Vector2(10.,10.)
	# These small herbs sit below the chase camera's useful detail range.
	if kind in ["sorrel","clover","nettle","tuft"]:patch.ranges.y=0.
	var center:=(Vector2(key)+Vector2(.5,.5))*span
	patch.half_span=span*.708
	var bucket:Array=districts.get_or_add(center,[])
	bucket.append(patch)
	# Include the furthest possible position of a sparse batch's AABB centre.
	var reach:=Vector2.ONE*(patch.ranges.x+patch.half_span+22.+KEEP)
	var lo:=Vector2i(((center-reach)/PAGE).floor())
	var hi:=Vector2i(((center+reach)/PAGE).floor())
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var index:Dictionary=pages.get_or_add(Vector2i(x,z),{})
			index[center]=bucket

func _retire(patch:Patch):
	if patch.node:
		patch.node.queue_free()
		patch.node=null
		if planner:resident[patch.slot]=0
		if ground_cover and (clip_cover or patch.fade_end.x>0.):ground_cover.detach(patch.slot)

func _attach_cover(patch:Patch,mesh:AABB)->bool:
	if clip_cover:
		# These two species may cast into the view from behind the camera.
		var clip:=patch.kind not in ["sword","Reedmace"]
		var conform:=patch.kind in ["meadow","grass","heath","windfall"]
		return ground_cover.attach_view(patch.slot,patch.buffer,patch.kind=="meadow",patch.fade_end,mesh,clip,conform)
	return ground_cover.attach(patch.slot,patch.buffer,patch.kind=="meadow",patch.fade_end,mesh)

func _show_patch(patch:Patch):
	var node:=patch.node
	if not node:
		# Low spec defers loading small herb meshes until they are needed.
		if not models.has(patch.kind) or (low_spec and patch.compact_size==0):return
		var items:=patch.items
		if low_spec and patch.compact_size>0 and patch.buffer.is_empty():
			items=items.slice(0,patch.compact_size)
		node=MultiMeshInstance3D.new()
		var compact:bool=ground_cover!=null and planner!=null and (clip_cover or patch.fade_end.x>0.)
		if compact and patch.buffer.is_empty():
			patch.buffer=ground_cover.pack_items(items)
		if patch.buffer.is_empty():
			node.multimesh=_instances(models[patch.kind],items)
		else:
			var multi:=MultiMesh.new()
			multi.transform_format=MultiMesh.TRANSFORM_3D
			multi.use_colors=true
			multi.mesh=models[patch.kind]
			multi.instance_count=patch.buffer.size()/16
			if compact and _attach_cover(patch,multi.mesh.get_aabb()):
				# Keep the original centre for Godot's LOD and visibility tests.
				multi.custom_aabb=ground_cover.bounds(patch.slot)
				multi.visible_instance_count=0
				new_cover=true
			else:
				multi.buffer=patch.buffer
			node.multimesh=multi
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if patch.kind.begins_with("fern") or patch.kind.begins_with("flower"):node.lod_bias=.58
		if Woodland.HERBS.has(patch.kind):node.lod_bias=.37
		node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		patch.node=node
		if planner:resident[patch.slot]=1
		add_child(node)
	if Habitat.REACH.has(patch.kind):
		node.lod_bias=.18 if low_spec else .49
		if patch.kind=="Reedmace":
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if low_spec else GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	node.visibility_range_end=patch.ranges.y if lean_profile else patch.ranges.x
	if patch.kind in ["spikes","yarrow"]:node.lod_bias=.06 if lean_profile else .29
	if patch.kind=="heath":node.lod_bias=.19
	if patch.kind=="meadow":node.lod_bias=.18 if lean_profile else .55
	if patch.kind=="sword":
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if lean_profile else GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED

func stream(eye:Vector3,camera:Camera3D=null):
	var facing:=-camera.global_basis.z if camera else Vector3.ZERO
	var size:=camera.get_viewport().get_visible_rect().size if camera else Vector2.ZERO
	var fov:=camera.fov if camera else 0.
	var up:=camera.global_basis.y if camera else Vector3.ZERO
	# The trace includes roll and simultaneous pitch/yaw. Limit the
	# entire rotation to the angular margin reserved by the native test.
	var turned:=tree_facing!=Vector3.ZERO
	if camera:
		var trace:=facing.dot(tree_facing)+up.dot(tree_up)+facing.cross(up).dot(tree_facing.cross(tree_up))
		turned=trace<2.992
	if stream_dirty or turned or size!=tree_size or absf(fov-tree_fov)>.5 or eye.distance_squared_to(tree_eye)>=TREE_STEP*TREE_STEP:
		var planes:Array[Plane]=[]
		if camera:planes=camera.get_frustum()
		_trim_trees(eye,planes)
		if clip_cover and ground_cover and planner:
			ground_cover.set_view(eye,planes,TREE_STEP)
			cover_dirty=true
		tree_up=up
		tree_facing=facing
		tree_fov=fov
		tree_size=size
	var p:=Vector2(eye.x,eye.z)
	var shift:=previous.distance_squared_to(p)
	var warp:=shift>900.
	if shift>=RESCAN*RESCAN or stream_dirty:
		var heading:=Vector2.ZERO if warp else (p-previous).normalized()
		previous=p
		pending.clear()
		if planner:_plan_native(p,heading,warp)
		else:_plan_script(p,heading,warp)
		cover_dirty=true
		stream_dirty=false
	if not pending.is_empty():_prefetch()
	if not ground_cover or not planner:return
	var rescan:=cover_dirty or eye.distance_squared_to(cover_eye)>=COVER_STEP*COVER_STEP
	if rescan or new_cover:
		# Prefetches between scans use the previous centre. Otherwise a turn
		# back toward it could move twice the reserved step before a rescan.
		if rescan:cover_eye=eye
		cover_dirty=false
		new_cover=false
		var changes:PackedInt32Array=ground_cover.scan(cover_eye,lean_profile,COVER_STEP,not rescan)
		for i in range(0,changes.size(),2):
			var id:=changes[i]
			var multi:=indexed_patches[id].node.multimesh
			if changes[i+1]>0:multi.buffer=ground_cover.packed(id)
			multi.visible_instance_count=changes[i+1]

func _prefetch():
	# Bound speculative uploads by time as well as count on slower CPUs.
	var budget:=Time.get_ticks_usec()+500
	for i in mini(10,pending.size()):
		_show_patch(pending.pop_back())
		if Time.get_ticks_usec()>=budget:break

func _plan_native(p:Vector2,heading:Vector2,warp:bool):
	var changes:Dictionary=planner.plan(p,heading,resident,lean_profile,stream_dirty,warp)
	for id in changes.leave:active.erase(district_centers[id])
	for id in changes.enter:active[district_centers[id]]=true
	for id in changes.retire:_retire(indexed_patches[id])
	for id in changes.show:_show_patch(indexed_patches[id])
	for id in changes.pending:pending.append(indexed_patches[id])

func _plan_script(p:Vector2,heading:Vector2,warp:bool):
	var next:=Vector2i((p/PAGE).floor())
	var nearby:Dictionary=pages.get(next,{})
	if page!=next:
		for center:Vector2 in active.keys():
			if nearby.has(center):continue
			for patch:Patch in districts[center]:_retire(patch)
			active.erase(center)
		page=next
	# Refresh outstanding requests against the new trajectory. Cover the
	# current view and the entire next rescan interval before speculative work.
	for center:Vector2 in nearby:
		var offset:=center-p
		var d:=offset.length()
		var ahead:=clampf(heading.dot(offset)/maxf(.01,d),0.,1.)*11.
		var used:=false
		for patch:Patch in nearby[center]:
			var radius:=patch.ranges.y if lean_profile else patch.ranges.x
			var gap:=d-radius-patch.half_span
			if radius<=0. or gap>10.+ahead+(KEEP if patch.node else 0.):
				_retire(patch)
				continue
			used=true
			if patch.node:
				if stream_dirty:_show_patch(patch)
			elif warp or gap<=RESCAN+1.:
				_show_patch(patch)
			else:
				patch.priority=gap-ahead
				pending.append(patch)
		if used:active[center]=true
		else:active.erase(center)
	pending.sort_custom(func(a:Patch,b:Patch):return a.priority>b.priority)
