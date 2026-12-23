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
	var lamp:Vector3=t.engine.lamp.position*t.SCALE
	check(lamp.x==0. and is_equal_approx(lamp.y,1.542) and lamp.z< -2.66,"Beam clears the centre reflector")
	s.clock=s.DUSK
	t.pose(0.)
	check(t.engine.lamp.visible,"Automatic headlamp after dusk")
	s.clock=0.
	t.pose(0.)
	check(not t.engine.lamp.visible,"Daylight saves the spotlight pass")
	check(t.route.length>1000. and t.route.area.encloses(Rect2(-150,-150,285,315)),"Island circuit")
	var joints:=0
	var ties:=0
	var rails:=0
	for batch in t.track.get_children():
		if not batch is MultiMeshInstance3D:continue
		var mesh:Mesh=batch.multimesh.mesh
		var count:int=batch.multimesh.instance_count
		if mesh==t.track.profiles.joint:joints+=count
		if mesh==t.track.profiles.sleeper:ties+=count
		if mesh==t.track.profiles.rail:rails+=count
	check(ties==t.route.trestle.size() and rails==2*ties,"Track meshes cover the circuit")
	check(joints>0 and is_equal_approx(joints*t.route.joint_spacing(),t.route.length),"Rail joints line up with the sound")
	var sounds=t.sounds
	check(sounds.beats.size()==4 and sounds.joints.size()==8,"Four exhaust strokes and eight engine/tender axle voices")
	for i in sounds.joints.size():
		var v=sounds.joints[i]
		var offset:float=-v.position.z*t.SCALE if v.get_parent()==t.engine else -t.EngineModel.DRAWBAR-v.position.z
		check(is_equal_approx(sounds.offsets[i],offset),"Joint strike comes from its axle")
	for i in sounds.running.size():
		var clip:AudioStreamWAV=sounds.running[i].stream
		check(absf(clip.get_length()*sounds.RATES[i]-sounds.CYCLE)<.001,"Running take follows driver rotation")
	for v in sounds.running+[sounds.rolling,sounds.drain,sounds.slide,sounds.fire,sounds.idle]:
		check(v.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD and v.stream.loop_end>0,"Continuous rail audio loops in the mixer")
	check(is_zero_approx(t.track.profiles.rail.get_aabb().end.y),"Rail head and tyre contact heights agree")
	check(t.engine.drivers.size()==8 and t.engine.small_wheels.size()==10,"All wheel sets")
	for z in t.EngineModel.DRIVER_AXLES:
		var pair:=0
		var spread:=0.
		for wheel in t.engine.drivers:
			if absf(wheel.position.z-z)<.001:
				pair+=1
				spread+=wheel.position.x
		check(pair==2 and absf(spread)<.02,"Paired drivers at "+str(z))
	check(t.engine.bars.size()==2 and t.engine.rods.size()==2 and t.engine.slides.size()==2,"Both sides of the valve gear")
	check(t.route.point(t.route.length).is_equal_approx(t.route.point(0.)),"Seamless circuit")
	for p in t.route.samples:
		check(world.land.height(Vector2(p.x,p.z))<p.y-.08,"Rail clearance at "+str(p))
	var parking:Vector2=world.here
	var parking_yaw:float=world.yaw
	var crossing:Transform3D=t.route.frame(12.)
	world.here=Vector2(crossing.origin.x,crossing.origin.z)
	world.yaw=crossing.basis.get_euler().y+PI*.5
	world.align_car(1.)
	check(t.crossing_blocked(7.,4.) and t.crossing_blocked(27.,-4.),"Parked truck blocks both ends")
	world.yaw=parking_yaw
	world.here=parking
	world.align_car(1.)
	check(t.engine.carts.size()==2 and t.engine.axles.size()==4,"Two freight wagons")
	# Sample at the centreline, on both rail heads and across the full bridge
	# where the original terrain is well below the track.
	var spans:=0
	var crossed:=false
	for i in range(0,t.route.trestle.size(),4):
		var frame:Transform3D=t.route.frame(i*t.route.spacing)
		var q:=Vector2(frame.origin.x,frame.origin.z)
		if q.distance_to(t.position_2d())<18.:continue
		for side in [1.,-1.]:
			var crown:=frame*Vector3(side*(t.route.GAUGE+.06)*.5,0,0)
			var top:=Vector2(crown.x,crown.z)
			check(world.road_height(top)>crown.y-.025,"Rail supports tyre at "+str(q))
		if t.route.trestle[i] and frame.origin.y-world.land.height(q)>2.:
			spans+=1
			check(world.can_walk(q),"Walk the trestle at "+str(q))
			var edge:=frame*Vector3(1.71,0,0)
			check(not world.can_walk(Vector2(edge.x,edge.z)),"Trestle railing")
			var yaw:=frame.basis.get_euler().y
			check(world.can_drive(q,yaw),"Drive the trestle at "+str(q))
			if not crossed:
				var old:Vector2=world.here
				var old_yaw:float=world.yaw
				world.here=q
				world.yaw=yaw
				world.align_car(1.)
				check(absf(world.car.position.y-frame.origin.y)<.2,"Suspension sits on the deck")
				world.here=old
				world.yaw=old_yaw
				world.align_car(1.)
				crossed=true
	check(spans>0 and crossed,"Route includes driveable spans")
	check(not t.can_board(),"Cannot board from spawn")
	world.walker=t.track.ladder
	check(world.can_walk(world.walker),"Reach water tower")
	press(s,KEY_F)
	check(t.on_ladder and s.blocked(),"Grab ladder")
	var foot:float=t.ladder_height()
	t.climb_step(3.2,1.)
	check(t.ladder_height()>foot+3. and t.climb==1.,"Climb to platform")
	t.coal=4
	press(s,KEY_E)
	check(t.coal==t.COAL_CAPACITY and t.track.filling>0.,"Tower valve fills tender from platform")
	press(s,KEY_F)
	t.advance(3.1)
	check(not s.blocked() and not t.on_ladder,"Descend to shore")
	for z in range(189,179,-1):
		check(world.can_walk(Vector2(-17,z)),"Walk to the cab at z="+str(z))
	world.walker=Vector2(-17,180)
	press(s,KEY_F)
	check(t.riding and t.cab and s.blocked() and t.walking,"Board from the beach side")
	var coach:MeshInstance3D=t.engine.cab.parts.Coachwork
	var barrel:MeshInstance3D=t.engine.cab.parts.Boiler
	var roof:float=(t.engine.cab.transform * coach.transform * coach.get_aabb()).end.y
	var stack:float=(t.engine.cab.transform * barrel.transform * barrel.get_aabb()).end.y
	check(roof<stack,"Cab canopy stays below the smokestack")
	var old_foot:Vector2=t.foot
	t.walk_cab(1.,Vector2.UP)
	check(old_foot.distance_to(t.foot)>.8 and is_equal_approx(t.foot.y,3.37),"Walk inside cab, stop before raised firebox apron")
	press(s,KEY_E)
	check(not t.walking and t.lean==1.,"Take controls at the window")
	var hand:Vector3=t.engine.cab.to_global(Vector3(.625,1.845,2.602))
	t.lean=0.
	world.update_camera(0.)
	world.camera.look_at(hand)
	check(t.aimed_control()=="Brake","Target the brake wheel")
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	s.handle(click)
	check(t.handbrake,"Latch the brake")
	press(s,KEY_SPACE)
	check(not t.handbrake,"Release the brake")
	press(s,KEY_H)
	check(t.engine.cab.pull>0. and t.pressure<116.,"Whistle draws steam")
	press(s,KEY_X)
	t.pose(.1)
	var door:float=t.engine.cab.parts.LeftDoor.position.x
	check(door<0. and door>-.19,"Fire doors slide instead of snapping")
	t.pose(.16)
	check(t.engine.cab.parts.LeftDoor.position.x<-.19,"Inspect fire")
	var boiler:float=t.pressure
	press(s,KEY_T)
	press(s,KEY_T)
	check(t.pressure==boiler and t.coal==11,"One scoop per firing cycle")
	for i in 16:t.drive(1./30.,0.,false)
	t.pose(.1)
	check(t.engine.cab.parts.Shovelful.visible and t.heat==t.BASE_FIRE,"Coal is still on shovel")
	for i in 42:t.drive(1./30.,0.,false)
	t.pose(.1)
	check(t.heat>.5 and t.pressure>boiler and t.stoking==0. and not t.engine.cab.parts.Shovel.visible,"Fuel burns and pressure rises")
	press(s,KEY_V)
	t.pose(.1)
	check(not t.track.stream.visible and t.engine.cab.parts.Filler.rotation.x>0.,"Lid opens before flow")
	t.pose(.28)
	check(t.water==100. and t.coal==12 and t.track.stream.visible,"Fill from quay tower")
	var outlet:Vector3=t.track.stream.global_position
	var hatch:Vector3=t.engine.tender.to_global(Vector3(0,1.708,t.route.FILLER))
	check(Vector2(outlet.x,outlet.z).distance_to(Vector2(hatch.x,hatch.z))<.24,"Spout over hatch")
	var spun:=false
	var peak:=0.
	var tip:=0.
	var exhaust=t.engine.smoke
	var peak_clouds:=0
	var vented:=false
	var trailing:=false
	var idle_soot:float=exhaust.live.back().soot
	press(s,KEY_R)
	for i in 3600:
		if i==180 or i==580:press(s,KEY_T)
		t.drive(1./30.,1.,false)
		t.pose(1./30.)
		peak=maxf(peak,t.speed*3.6)
		tip=maxf(tip,absf(t.roll))
		if t.wheel_speed>t.speed+.3:spun=true
		peak_clouds=maxi(peak_clouds,exhaust.live.size())
		if i==19:
			for puff in exhaust.live:
				if puff.drain and puff.strength>.14:vented=true
		if i==147:
			for puff in exhaust.live:
				if puff.soot>idle_soot+.2 and puff.source.distance_to(t.engine.position)>10.:trailing=true
		if i%30==0:
			check(t.engine.tender.global_position.distance_to(t.route.point(t.distance-t.engine.DRAWBAR))<.01,"Tender follows the line")
			for j in 2:
				check(t.engine.carts[j].global_position.distance_to(t.route.point(t.distance-t.engine.cart_distance(j)))<.01,"Cart follows track")
			check(t.engine.position.distance_to(t.route.point(t.distance))<.171,"Remains on the rails")
		if t.distance>t.route.length:break
	check(t.engine.cab.parts.BunkerLoad.position.y<-.06 and is_zero_approx(t.engine.cab.parts.Filler.rotation.x),"Coal pile drops and lid closes")
	check(spun and t.coal==10,"Wheel slip and firing while moving")
	check(vented and trailing,"Cylinder drains on launch and a darker wake under load")
	check(peak_clouds>0 and peak_clouds<exhaust.LIMIT,"Puffs fit the fixed pool")
	check(peak>=49.99 and peak<=50.01 and tip>.26 and tip<=t.MAX_ROLL,"Boost and bounded corner lift")
	check(t.engine.cab.parts.Boiler.global_basis.get_scale().is_equal_approx(Vector3.ONE),"Boiler at authored scale")
	print("Bridge probes ",spans,"  Peak km/h ",peak,"  Lean degrees ",rad_to_deg(tip))
	check(not t.track.stream.visible,"Tower shuts off after leaving")
	check(t.distance>t.route.length and t.water<91. and t.speed>0.,"Full lap under steam")
	press(s,KEY_F)
	check(t.riding,"No jumping off at speed")
	for i in 11:
		t.drive(1./30.,0.,true)
		t.pose(1./30.)
	check(t.locked and is_zero_approx(t.wheel_speed) and t.speed>0. and t.engine.sparks.visible,"Braking locks drivers while sliding")
	press(s,KEY_C)
	world.update_camera(0.)
	check(not t.cab and world.camera.global_transform.is_finite(),"Exterior view")
	var wheel:=InputEventMouseButton.new()
	wheel.button_index=MOUSE_BUTTON_WHEEL_UP
	wheel.pressed=true
	var radius:float=t.orbit_distance
	s.handle(wheel)
	check(is_equal_approx(t.regulator,.1) and t.orbit_distance==radius,"Exterior wheel opens steam without zooming")
	wheel.alt_pressed=true
	s.handle(wheel)
	check(is_equal_approx(t.regulator,.1),"Zoom keeps the regulator in place")
	wheel.alt_pressed=false
	check(t.orbit_distance<radius and t.orbit_distance>=5.,"Zoom in from the tender")
	var pan:=InputEventPanGesture.new()
	pan.delta=Vector2(0,-4)
	s.handle(pan)
	check(is_equal_approx(t.regulator,.2),"Trackpad opens the regulator")
	press(s,KEY_MINUS)
	check(is_equal_approx(t.regulator,.1),"Key closes one notch")
	for i in 12:press(s,KEY_EQUAL)
	check(t.regulator==1. and t.lever==0,"Regulator stops at full steam without changing direction")
	s.save()
	check(state.load_slot(0),"Load the rolling save")
	var saved:Dictionary=state.save.get_value("trip","sandbox_data")
	var live:Dictionary=t.snapshot()
	check(saved.train.size()==live.size(),"Save all engine fields")
	for key in live:
		var value=saved.train.get(key)
		# ConfigFile writes decimal text. Allow sub-nanometre roundoff in
		# distance and similarly small errors in the other continuous values.
		if live[key] is float and value is float:
			var error:float=absf(value-live[key])
			if error>0.:print("Save roundoff ",key," ",String.num(error,17))
			check(error<1.e-9,"Save engine "+key)
		else:
			check(value==live[key],"Save engine "+key)
	world.session=null
	world.free()
	world=scene.instantiate()
	world.sandbox_data=saved
	root.add_child(world)
	world.set_process(false)
	world.set_physics_process(false)
	s=world.sandbox
	t=s.train
	check(t.snapshot()==saved.train and t.speed==0. and t.lever==0 and t.regulator==0.,"Reload aboard, parked in neutral")
	# A normal departure with the banked fire must slip even below the old
	# pressure threshold, then regain traction without another burst.
	t.pressure=91.
	t.drive(.2,-1.,false)
	t.pose(.2)
	check(t.speed<0. and t.wheel_speed<t.speed-3. and t.engine.sparks.visible,"Reverse start breaks adhesion")
	t.drive(.2,0.,true)
	t.pose(.2)
	check(t.speed==0. and t.slip==0. and not t.engine.sparks.visible,"Brake cancels slip")
	var start:float=t.distance
	var rim_start:float=t.wheel_travel
	for i in 24:t.drive(1./60.,1.,false)
	check(t.wheel_travel-rim_start>t.distance-start+1. and t.speed<.65,"Normal start spins drivers before picking up speed")
	for i in 57:t.drive(1./60.,1.,false)
	check(t.slip==0. and is_equal_approx(t.wheel_speed,t.speed),"Adhesion recovers")
	t.drive(.12,0.,false)
	t.drive(.12,1.,false)
	check(t.slip==0.,"Reopening regulator while rolling keeps grip")
	for i in 30:t.drive(1./60.,0.,true)
	# The regulator continues powering No. 28 independently of the camera and UI.
	press(s,KEY_E)
	world.update_camera(.016)
	check(t.walking and t.cab,"Return to walking")
	var reverser:Node3D=t.engine.cab.parts.Regulator
	world.camera.look_at(reverser.to_global(Vector3(0,.208,.185)))
	check(t.aimed_control()=="Reverser","Aim at the projecting grip")
	s.handle(click)
	for i in 24:t.advance(1./30.)
	check(t.lever==1 and t.speed==0. and reverser.rotation.z< -1.,"Reverser alone admits no steam")
	var grip:Node3D=t.engine.cab.steam_grip
	world.camera.look_at(grip.to_global(Vector3(0,.208,.185)))
	check(t.aimed_control()=="Steam","Aim at the independent brass regulator")
	s.handle(click)
	check(is_equal_approx(t.regulator,.1) and t.lever==1,"Brass handle opens one notch")
	for i in 5:s.handle(wheel)
	wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
	s.handle(wheel)
	check(is_equal_approx(t.regulator,.5) and t.lever==1,"Scroll meters steam in either direction")
	for i in 24:t.advance(1./30.)
	check(t.speed>0. and absf(grip.rotation.z)<.01,"Half-open regulator moves the train and grip")
	press(s,KEY_C)
	world.update_camera(.016)
	var survivor=s.foot_view.actor
	check(t.walking and not t.cab and survivor.visible and not survivor.cold,"Orbit keeps the survivor aboard")
	var old_position:Vector3=survivor.global_position
	t.walk_cab(.23,Vector2.RIGHT)
	world.update_camera(.016)
	check(survivor.global_position.distance_to(old_position)>.1,"Walk the survivor around the moving cab")
	for menu in [KEY_M,KEY_I,KEY_TAB]:
		press(s,menu)
		var entry_speed:float=t.speed
		var feet:Vector2=t.foot
		var before:Vector2=s.actor()
		press(s,KEY_1)
		s.handle(wheel)
		check(is_equal_approx(t.regulator,.5),"Menu consumes wheel input")
		for i in 30:
			t.advance(1./30.)
			world.update_camera(1./30.)
		check(t.lever==1 and t.speed>entry_speed and t.foot==feet,"Menu consumes input without cutting steam")
		check(s.actor().distance_to(before)>.4 and s.actor()==t.position_2d(),"Player marker follows the train")
		var local:Vector3=t.engine.cab.to_local(survivor.global_position)
		check(local.distance_to(Vector3(feet.x,t.engine.cab.FLOOR,feet.y))<.001 and survivor.global_basis.get_scale().is_equal_approx(Vector3.ONE),"Full-size survivor follows the cab floor")
		press(s,menu)
	press(s,KEY_C)
	world.update_camera(.016)
	press(s,KEY_TAB)
	press(s,KEY_DOWN)
	press(s,KEY_DOWN)
	press(s,KEY_RIGHT)
	press(s,KEY_TAB)
	survivor=s.foot_view.actor
	check(t.cab and t.walking and survivor.model==survivor.ROWAN and s.foot_view.cab_first_person,"Change survivor in the moving cab")
	for i in 150:t.advance(1./30.)
	check(absf(t.speed*3.6-17.5)<1.,"Half steam holds a lower cruise")
	press(s,KEY_R)
	for i in 100:t.advance(1./30.)
	check(absf(t.speed*3.6-25.)<1.,"Boost respects regulator setting")
	press(s,KEY_R)
	world.update_camera(.016)
	world.camera.look_at(reverser.to_global(Vector3(0,.208,.185)))
	click.button_index=MOUSE_BUTTON_RIGHT
	s.handle(click)
	t.advance(.02)
	check(t.lever==-1 and t.braking and t.speed>0.,"Opposite selection brakes first")
	for i in 66:t.advance(1./30.)
	check(t.speed<0. and reverser.rotation.z>1.,"Reverse latches after stopping")
	press(s,KEY_2)
	check(t.lever==0 and t.throttle==0. and is_equal_approx(t.regulator,.5),"Neutral cuts power")
	press(s,KEY_3)
	press(s,KEY_SPACE)
	check(t.lever==0 and t.regulator==0.,"Brake cancels a latched selection")
	for i in 60:t.drive(1./30.,0.,true)
	# Return to the saved dismount point for the remaining checks.
	t.distance=start
	t.pose(.1)
	press(s,KEY_V)
	check(t.water>=20. and t.coal==10,"No coal away from tower")
	t.pose(.1)
	press(s,KEY_F)
	check(not t.riding and world.can_walk(world.walker),"Safe dismount")
	check(not s.foot_view.in_cab and survivor.floor_sample.is_valid() and survivor.global_basis.y.is_equal_approx(Vector3.UP),"Dismount restores the on-foot rig")
	var line:=preload("res://scripts/rail/route.gd").new()
	line.configure([Vector3.ZERO,Vector3.RIGHT*10.,Vector3.RIGHT*20.],false)
	check(line.point(-1.).is_zero_approx() and line.point(23.).is_equal_approx(Vector3.RIGHT*20.),"Open line endpoints")
	world.queue_free()
	await create_timer(.3).timeout
	print("Rail failures ",failures)
	quit(1 if failures else 0)
