extends "res://tests/sandbox.gd"

func run():
	var state=root.get_node("GameState")
	var folder:=OS.get_environment("ALDER_TEST_DIR")
	if not OS.has_feature("editor") or not folder.is_absolute_path() or state.directory!=folder or not DirAccess.get_files_at(folder).is_empty():
		push_error("Run with an empty ALDER_TEST_DIR")
		quit(1)
		return
	check(state.create_new_game("Puffin",0),"Sandbox slot")
	var scene=load("res://sandbox.tscn")
	var world=scene.instantiate()
	root.add_child(world)
	world.set_process(false)
	world.set_physics_process(false)
	world.session=state
	var s=world.sandbox
	var t=s.train
	check(t.route.length>1000. and t.route.area.encloses(Rect2(-150,-150,285,315)),"Island circuit")
	check(t.engine.drivers.size()==6 and t.engine.small_wheels.size()==10,"All wheel sets")
	check(t.engine.bars.size()==2 and t.engine.rods.size()==2 and t.engine.slides.size()==2,"Both sides of the valve gear")
	check(t.route.point(t.route.length).is_equal_approx(t.route.point(0.)),"Seamless circuit")
	for p in t.route.samples:
		check(world.land.height(Vector2(p.x,p.z))<p.y-.08,"Rail clearance at "+str(p))
	check(not t.can_board(),"Cannot board from spawn")
	for z in range(189,179,-1):
		check(world.can_walk(Vector2(-17,z)),"Walk to the cab at z="+str(z))
	world.walker=Vector2(-17,180)
	press(s,KEY_F)
	check(t.riding and t.cab and s.blocked(),"Board from the beach side")
	press(s,KEY_H)
	check(t.engine.pull>0. and t.pressure<116.,"Whistle draws steam")
	press(s,KEY_T)
	check(t.pressure>116.,"Stoke")
	press(s,KEY_V)
	t.pose(.1)
	check(t.water==100. and t.track.stream.visible,"Fill from quay tower")
	var outlet:Vector3=t.track.stream.global_position
	var hatch:Vector3=t.engine.tender.to_global(Vector3(0,2.31,1.55))
	check(Vector2(outlet.x,outlet.z).distance_to(Vector2(hatch.x,hatch.z))<.24,"Spout over hatch")
	for i in 7200:
		t.drive(1./30.,1.,false)
		t.pose(1./30.)
		if i%30==0:
			check(t.engine.tender.global_position.distance_to(t.route.point(t.distance-t.engine.DRAWBAR))<.01,"Tender follows the line")
		if t.distance>t.route.length:break
	check(not t.track.stream.visible,"Tower shuts off after leaving")
	check(t.distance>t.route.length and t.water<91. and t.speed>0.,"Full lap under steam")
	press(s,KEY_F)
	check(t.riding,"No jumping off at speed")
	press(s,KEY_C)
	world.update_camera(0.)
	check(not t.cab and world.camera.global_transform.is_finite(),"Exterior view")
	s.save()
	check(state.load_slot(0),"Load the rolling save")
	var saved:Dictionary=state.save.get_value("trip","sandbox_data")
	check(saved.train==t.snapshot(),"Save engine and seat")
	world.session=null
	world.free()
	world=scene.instantiate()
	world.sandbox_data=saved
	root.add_child(world)
	world.set_process(false)
	world.set_physics_process(false)
	s=world.sandbox
	t=s.train
	check(t.snapshot()==saved.train and t.speed==0.,"Reload aboard, parked")
	t.drive(.2,-1.,false)
	check(t.speed<0.,"Reverse")
	t.drive(.2,0.,true)
	check(t.speed==0.,"Brake")
	press(s,KEY_V)
	check(t.water==100.,"Refill")
	t.pose(.1)
	press(s,KEY_F)
	check(not t.riding and world.can_walk(world.walker),"Safe dismount")
	var line:=preload("res://scripts/rail/route.gd").new()
	line.configure([Vector3.ZERO,Vector3.RIGHT*10.,Vector3.RIGHT*20.],false)
	check(line.point(-1.).is_zero_approx() and line.point(23.).is_equal_approx(Vector3.RIGHT*20.),"Open line endpoints")
	world.queue_free()
	await create_timer(.3).timeout
	print("Rail failures ",failures)
	quit(1 if failures else 0)
