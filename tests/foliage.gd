extends SceneTree
# Headless CPU regression route. Full-frame GPU work is reported by views.gd.
var failures:=0

func check(ok:bool,message:String):
	if not ok:
		failures+=1
		push_error(message)

func _initialize():
	call_deferred("run")

func run():
	var game=load("res://valley.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var solver=game.forest.leaf_solver
	var cam:Camera3D=game.camera
	check(solver.radius==0. and not solver.visible and not solver.is_processing(),"Driving rebuilt walking detail")
	check(not game.forest.climbers.visible and not game.forest.foliage_detail.visible,"Driving kept vines or tip geometry")
	check(not game.forest.soil.allows(Vector3(22.,0.,-114.)),"Grass grew on the bridge")
	var forest=game.forest
	var atlas=preload("res://scripts/crown_atlas.gd")
	for channel in ["color","vectors"]:
		var map:Texture2D=load("res://assets/flora/crown_"+channel+".res")
		check(map!=null and map.get_size()==Vector2(atlas.TILE*Vector2i(atlas.VIEWS,atlas.ROWS)),"Crown atlas layout "+channel)
	check(game.land.shelter.size()==forest.Margins.SIDE*forest.Margins.SIDE,"Missing forest shelter field")
	var vault:Texture2D=game.sky.sky_mat.get_shader_parameter("vault")
	check(vault!=null and vault.get_size()==Vector2(4096,1024),"Sky hemisphere missing")
	var shrub_uv:PackedVector2Array=forest.models.coppice.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	for uv in shrub_uv:
		check(uv.y<.5 or uv.x<2./3.,"Single leaf stretched across a shrub")
	var heath:=0
	for bucket:Array in forest.districts.values():
		for patch in bucket:
			if patch.kind=="heath":heath+=patch.items.size()/2
	check(heath>0,"No grass colonies on banks")
	# A single long frame must not change the viewport. Full and Adaptive
	# have different lower bounds and share a slow recovery path.
	var initial:int=game.resolution_step
	var adaptive:bool=game.adaptive
	game.adaptive=false
	game.resolution_step=2
	game._track_frame_time(.3)
	check(game.resolution_step==2,"Long frame triggered a resolution change")
	for i in 90:game._track_frame_time(.05)
	check(game.resolution_step==1,"Full detail resolution floor")
	game.adaptive=true
	for i in 40:game._track_frame_time(.05)
	check(game.resolution_step==0,"Adaptive resolution floor")
	for i in 200:game._track_frame_time(.02)
	check(game.resolution_step==0,"Premature scale recovery")
	for i in 110:game._track_frame_time(.02)
	check(game.resolution_step==1,"Sustained headroom did not restore a resolution level")
	game.adaptive=adaptive
	game.resolution_step=initial
	game._scale_scene()
	# The exported GLB uses one surface per model. Check that plant and rock
	# placement actually reaches every Blender mesh, including on Low spec.
	var habitat=preload("res://scripts/habitat.gd")
	var counts:={}
	for kind:String in habitat.REACH.keys()+habitat.ROCKS:
		check(forest.models.has(kind) and forest.models[kind].get_surface_count()==1,"Missing habitat mesh "+kind)
		var instances:=0
		if kind in habitat.ROCKS or kind in habitat.TIMBER:
			for node in forest.get_children():
				if node is MultiMeshInstance3D and node.multimesh.mesh==forest.models[kind]:
					instances+=node.multimesh.instance_count
		else:
			for patches:Array in forest.districts.values():
				for patch in patches:
					if patch.kind==kind:instances+=patch.items.size()/2
		counts[kind]=instances
		check(instances>0,"No sites for "+kind)
	print("Habitat instances ",counts)
	for kind:String in forest.trees:
		if kind=="pine3":continue # standing snag has no crown
		for tree:Dictionary in forest.trees[kind]:
			check(tree.caster.get_surface_count()>0,"No crown shadow for "+kind)
			check(tree.has("frame") and tree.frame.g>1. and tree.frame.b>1.,"No atlas frame for "+kind)
			if not tree.broad:
				var mat:ShaderMaterial=tree.body.surface_get_material(1)
				check(mat.get_shader_parameter("needles")==load("res://assets/flora/fir_sprays.res"),"Wrong fir material")
				check(tree.body.surface_get_array_index_len(1)>=tree.origins.size()*12,"Flattened fir sprays")
	check(solver.meshes.size()==solver.FIR_BATCH+2,"Duplicated near needle levels")
	var saved_pose:Transform3D=cam.global_transform
	var seen:=0
	for i in 25:
		var p:=Vector2(-37.55,-102.95).lerp(Vector2(-35.41,-100.41),i/24.)
		cam.position=game.land.at(p)+Vector3.UP*1.655
		cam.rotation=Vector3(.536+.18*i/24.,-2.472,0.)
		solver.focus(cam,false)
		for j in range(solver.FIR_BATCH,solver.meshes.size()):
			seen=maxi(seen,solver.meshes[j].visible_instance_count)
	check(seen>0,"No needle geometry along the ledge approach")
	cam.global_transform=saved_pose
	solver.park()
	var western:Dictionary=forest.active.duplicate()
	check(not western.is_empty() and western.size()<forest.districts.size(),"Ground cover should load locally")
	forest.stream(Vector3(121.,17.,-66.))
	check(not forest.active.is_empty() and forest.pending.is_empty(),"Warp failed to load the new view")
	for key in western:check(not forest.active.has(key),"Remote patch stayed resident")
	forest.stream(cam.global_position)
	check(forest.active.size()==western.size(),"Stream changed the starting district")
	var soil=preload("res://scripts/soil.gd").new()
	soil.mask.fill(Color.WHITE)
	var rock:=Transform3D(Basis(Vector3.UP,PI*.5),Vector3(12.,0.,-4.))
	soil.footprint(rock,AABB(Vector3(-1.,0.,0.),Vector3(2.,1.,4.)))
	check(not soil.allows(Vector3(15.,0.,-4.)) and soil.allows(Vector3(12.,0.,-1.)),"Oriented rock footprint")
	# Both endpoints lie outside the rock, with the camera in the next cell.
	var slab:=BoxMesh.new()
	slab.size=Vector3(.18,2.,1.)
	var slab_pose:=Transform3D(Basis.IDENTITY,Vector3(7.6,1.,4.))
	soil.crags[Vector2i.ZERO]=[[slab_pose.affine_inverse(),slab.generate_triangle_mesh(),slab_pose*slab.get_aabb()]]
	check(soil.intersects(Vector3(7.,1.,4.),Vector3(8.3,1.,4.)),"Camera crossed a thin rock")
	check(not soil.intersects(Vector3(7.,3.,4.),Vector3(8.3,3.,4.)),"Blocked above a rock")
	# Sweep around the car through the low crown, then along the first bend.
	var views:Array[Transform3D]=[]
	for i in 120:
		game.view_yaw=-1.5+i*.025
		game.pitch=-.47
		game.update_camera(1./60.)
		views.append(cam.global_transform)
		if i==21:
			check(cam.position.distance_to(game.car.position+Vector3.UP*1.72)<game.zoom,"Arm missed a branch")
	game.view_yaw=0.
	game.pitch=-.21
	for i in 150:
		game.here=game.SPAWN-Vector2(0.,i*.185)
		game.align_car(.016)
		game.update_camera(.016)
		views.append(cam.global_transform)
	game.driving=false
	game.walker=Vector2(-65.6,95.8)
	game.view_yaw=2.15
	game.pitch=.963
	game.update_camera(1.)
	views.append(cam.global_transform)
	check(solver.visible and solver.is_processing() and solver.radius>0.,"Walking layer missing")
	var total:=0
	for economy in [false,true]:
		game.set_economy(economy)
		check(game.forest.foliage_detail.visible!=economy,"F2 detail switch")
		check(is_equal_approx(solver.radius,4.55 if economy else 5.8),"Walking detail range")
		check(not economy or not game.lens.dof_blur_near_enabled,"F2 lens switch")
		var times:=PackedInt32Array()
		var peak:=0
		var cost:=0
		var count:=0
		for pose in views:
			cam.global_transform=pose
			var last:Vector3=solver.last
			var dir:Vector3=solver.direction
			var start:=Time.get_ticks_usec()
			solver.focus(cam,economy)
			times.append(Time.get_ticks_usec()-start)
			if last!=solver.last or dir!=solver.direction:count+=1
			peak=maxi(peak,solver.triangles)
			cost+=solver.triangles
		times.sort()
		print("Performance mode ",economy," | refresh ",count,"/",views.size()," | selection median ",times[times.size()/2]," us p95 ",times[int(.95*times.size())]," us | mean ",cost/views.size()," peak ",peak," close triangles")
		check(count<views.size()/2 and peak>0,"Selection did not reuse the view or was empty")
		if economy:check(cost<total,"F2 didn't reduce geometry")
		else:total=cost
		var last_time:int=solver.refresh_usec
		solver.refresh_usec=-1
		solver.focus(cam,economy)
		check(solver.refresh_usec==-1,"Stationary view rebuilt")
		solver.refresh_usec=last_time
		# Same viewpoint in empty space must retire every detailed shoot.
		cam.position+=Vector3.UP*180.
		solver.focus(cam,economy)
		check(solver.triangles==0,"Retained individual leaves far from the canopy")
		cam.global_transform=views.back()
		solver.focus(cam,economy)
		check(solver.triangles>0,"Lost the canopy when returning to the oak")
	for dt in [.016,.033,.05,.3,.016]:
		for j in 80:solver._process(dt)
		check(solver.response.is_finite() and solver.response.length()<5.,"Leaf springs unstable")
	game.driving=true
	game.update_camera(.02)
	check(solver.triangles==0 and not solver.visible and solver.radius==0.,"Walking foliage persisted in car")
	for pool:MultiMesh in solver.meshes:
		check(pool.visible_instance_count==0,"A shoot batch was still submitted in the car")
	game.set_economy(false)
	check(not solver.is_processing() and not solver.visible,"Changing the driving preset woke the solver")
	game.driving=false
	game.update_camera(.02)
	check(solver.is_processing() and solver.triangles>0,"Stepping back out failed to resume close detail")
	game.queue_free()
	await create_timer(.2).timeout
	print("Foliage failures ",failures)
	quit(1 if failures else 0)
