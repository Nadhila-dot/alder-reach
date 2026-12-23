extends SceneTree
var failures:=0
func _initialize():call_deferred("run")

func check(ok:bool,description:String):
	if not ok:
		failures+=1
		push_error(description)

func press(s,key:Key):
	var e:=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=key
	s.handle(e)

# Move the root over a flat plane and inspect the resulting skeleton.
# Neither the ankle nor the hand is a reliable proxy on its own.
func verify_stride(model:PackedScene):
	var actor:=preload("res://scripts/characters/returnee.gd").new()
	actor.model=model
	root.add_child(actor)
	var rig:=actor.rig
	var side:="R" if actor.bag_side<0. else "L"
	var wrist:=rig.find_bone("Hand"+side)
	var knuckle:=rig.find_bone("Mid1"+side)
	var worst_drift:=0.
	var worst_gap:=0.
	var closest:=INF
	var dt:=1./120.
	for speed:float in [0.,1.875,3.35,6.1]:
		actor.suspend()
		actor.position=Vector3.ZERO
		var lock:=[Vector3.INF,Vector3.INF]
		var contacts:=0
		for frame in 395:
			actor.position.z-=speed*dt
			actor.animate(dt,Vector3.FORWARD*speed,0.,Vector2.ZERO,false,0.)
			if frame<120:continue
			var bag:=rig.get_bone_global_pose(actor.joint.Bag).affine_inverse()
			for id in [wrist,knuckle]:
				var point:=bag*rig.get_bone_global_pose(id).origin-actor.bag_centre
				closest=minf(closest,point.distance_to(point.clamp(-actor.bag_extent,actor.bag_extent)))
			if speed==0.:continue
			for i in 2:
				var t:=fposmod(actor.phase+.5*i,1.)/actor.ground_fraction
				if t>1.:
					lock[i]=Vector3.INF
					continue
				# The heel and toe share a stationary interval mid-step.
				# Compare the same tread across frames on each side of it.
				var foot:=actor.global_transform*rig.get_bone_global_pose(actor.limbs[i].foot)
				var heel:=foot*Vector3(0.,-actor.ankle,actor.heel_z)
				var toe:=foot*Vector3(0.,-actor.ankle,actor.toe_z)
				worst_gap=maxf(worst_gap,absf(minf(heel.y,toe.y)))
				if lock[i]==Vector3.INF:
					contacts+=1
					lock[i]=heel if t<.5 else toe
				if t<.5:worst_drift=maxf(worst_drift,heel.distance_to(lock[i]))
				elif t<.64:lock[i]=toe
				else:worst_drift=maxf(worst_drift,toe.distance_to(lock[i]))
		if speed>0.:check(contacts>=4,"Full walk and sprint cycles")
	print(model.resource_path," flat ground max drift mm ",worst_drift*1000.,
		" gap mm ",worst_gap*1000.," bag clearance mm ",closest*1000.)
	check(worst_drift<.004 and worst_gap<.004,"Hold boot contact while the hips turn")
	check(closest>.033,"Clear the pouch or satchel with wrist and knuckles")
	# Exercise blended gait and the loop seam as well as steady contact.
	actor.suspend()
	actor.phase=.97
	var previous:=Quaternion.IDENTITY
	for frame in 300:
		var t:=frame*dt
		var speed:=6.1*smoothstep(.15,1.1,t)*(1.-smoothstep(1.26,1.93,t))
		actor.position.z-=speed*dt
		actor.animate(dt,Vector3.FORWARD*speed,0.,Vector2.ZERO,false,0.)
		var arm:=rig.get_bone_pose_rotation(actor.joint.ArmL)
		check(arm.is_finite() and (frame==0 or previous.angle_to(arm)<.19),"Continuous shoulder through stride changes")
		previous=arm
	check(actor.effort<.01 and absf(actor.momentum)<.01,"Settle after a sprint")
	verify_terrain(actor)
	actor.free()

# Evaluate the solved bones, independent of the terrain sampling cache.
# A transverse step and an asymmetric stone deliberately load just one boot.
func verify_terrain(actor):
	var floor_types:=[Vector2(.43,-.18),Vector2(-.31,.33),Vector2.ZERO,Vector2.ZERO]
	for fixture in floor_types.size():
		var slope:Vector2=floor_types[fixture]
		actor.suspend()
		actor.position=Vector3.ZERO
		actor.floor_sample=func(p:Vector2)->float:
			if fixture==2:return .144 if p.x>=.025 else 0.
			if fixture==3:return .116*exp(-p.distance_squared_to(Vector2(-.12,-.01))*36.)
			return p.dot(slope)
		for low in [false,true]:
			actor.crouching=low
			for i in 60:actor.animate(1./60.,Vector3.ZERO,0.,Vector2.ZERO,false,0.)
			if low:check(actor.rig.get_bone_pose_position(actor.joint.Hips).y<actor.stance-.2,"Lower the pelvis when crouching")
			for limb in actor.limbs:
				var foot:Transform3D=actor.rig.get_bone_global_pose(limb.foot)
				var closest:=INF
				for at in [Vector3.ZERO,Vector3.RIGHT*.048,Vector3.LEFT*.048,Vector3.BACK*actor.heel_z,Vector3.BACK*actor.toe_z]:
					var p:Vector3=foot*(Vector3.DOWN*actor.ankle+at)
					var gap:float=p.y-actor.floor_sample.call(Vector2(p.x,p.z))
					closest=minf(closest,gap)
				if fixture!=3:
					check(foot.basis.y.dot(Vector3(-slope.x,1.,-slope.y).normalized())>.999,"Align both boots on slope or tread")
				check(absf(closest)<(.036 if fixture==3 else .003),"Sole contact on fixture %d, gap %.4f m"%[fixture,closest])
				var hip:Vector3=actor.rig.get_bone_global_pose(limb.hip).origin
				check(foot.origin.distance_to(hip)<actor.thigh_length+actor.shin_length-.002,"Keep knees flexed")
	actor.crouching=false

func verify_character(world,s):
	var view=s.foot_view
	var actor=view.actor
	var rig:Skeleton3D=actor.rig
	check(actor.visible and not view.first_person and not view.glove.visible,"Spawn in third person")
	var other:=preload("res://scripts/characters/returnee.gd").new()
	other.model=other.ROWAN
	s.add_child(other)
	for who in [actor,other]:
		verify_stride(who.model)
		for joint in who.JOINTS:
			check(who.rig.find_bone(joint)>=0,"Returnee joint "+joint)
		check(who.hair.size()==3 and who.fingers.size()==30,"Groom and hands")
		for piece:MeshInstance3D in who.hair:
			var arrays:=piece.mesh.surface_get_arrays(0)
			var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
			# Blender V is inverted during glTF export. Outer wisps must
			# retain a smaller stored V than the coverage layer.
			var range_v:=Vector2(1.,0.)
			for p in uv:
				range_v.x=minf(range_v.x,p.y)
				range_v.y=maxf(range_v.y,p.y)
			var material:=piece.get_surface_override_material(0) as ShaderMaterial
			if piece.name=="GroomBase":
				check(range_v.x>.8,"Dense fibre code")
				var dye:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
				var light:=Vector2(1.,0.)
				for c in dye:
					light.x=minf(light.x,c.a)
					light.y=maxf(light.y,c.a)
				check(light.y-light.x>.08,"Occlusion must survive the GLB import")
				check(material.shader==preload("res://shaders/returnee_hair.gdshader"),"Opaque groom core")
			if piece.name=="GroomWisp":
				check(range_v.y<.2 and range_v.x<.05,"Loose fibres and isolated strands")
				check(material.shader==preload("res://shaders/returnee_wisp.gdshader"),"Blended ends")
				check(piece.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"No solid wisp shadows")
		for piece in who.meshes:
			check(piece.skin!=null and piece.get_node(piece.skeleton)==who.rig,"Single skeleton for "+str(piece.name))
		for level in [0,1,2]:
			who.animate(.1,Vector3.ZERO,0.,Vector2.ZERO,false,0.,false,[2.,15.,28.][level])
			check(who.hair.filter(func(piece):return piece.visible).size()==3-level,"Hair LOD")
		who.animate(.1,Vector3.ZERO,0.,Vector2.ZERO,false,0.,false,56.)
		check(who.cold,"Suspend distant poses")
		who.animate(.1,Vector3.ZERO,0.,Vector2.ZERO,false,0.)
	check(other.thigh_length>actor.thigh_length and other.shin_length>actor.shin_length,"Legs measured from rest pose")
	check(other.guides.is_empty() and actor.guides.size()==6,"Different hair rigs")
	other.reactions=Vector4.ONE
	other.animate(.05,Vector3.ZERO,0.,Vector2.ZERO,false,0.)
	check(other.rig.get_bone_pose_rotation(other.joint.Jaw).angle_to(rig.get_bone_pose_rotation(actor.joint.Jaw))>.1,"Independent jaw")
	other.free()
	var index:int=rig.find_bone("Index1R")
	var lid:int=rig.find_bone("LidL")
	var rest:=rig.get_bone_pose_position(lid)
	var relaxed:=rig.get_bone_pose_rotation(index)
	actor.blink_in=1./60.
	actor.animate(1./60.,Vector3.ZERO,0.,Vector2.ZERO,false,1.)
	check(rest.y-rig.get_bone_pose_position(lid).y>.009,"Close upper lid")
	check(relaxed.angle_to(rig.get_bone_pose_rotation(index))>.24,"Grip on reach")
	var wheel:=InputEventMouseButton.new()
	wheel.pressed=true
	wheel.button_index=MOUSE_BUTTON_WHEEL_UP
	var initial:float=view.zoom
	check(s.handle(wheel) and view.zoom<initial,"On-foot zoom")
	wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
	s.handle(wheel)
	press(s,KEY_C)
	world.update_camera(1./60.)
	check(view.first_person and not actor.visible and actor.cold and view.glove.visible,"First person suspends body")
	press(s,KEY_C)
	world.update_camera(1./60.)
	check(actor.visible and not actor.cold,"Switch back")
	var start:=Time.get_ticks_usec()
	for i in 900:
		actor.animate(1./60.,Vector3(0.,0.,-6.1),sin(i*.048),Vector2.ZERO,false,0.)
	print("Mean pose CPU including terrain queries (us) ",(Time.get_ticks_usec()-start)/900.)
	check(actor.guides[2].lead.angle.length()>.09 and actor.train.angle.length()>.1,"Hair and rear hem trail behind")
	actor.animate(.28,Vector3(0.,0.,-1.),-PI,Vector2.ZERO,true,0.)
	check(actor.climb>.5,"Scramble pose")
	for spring in actor.springs:
		check(spring.angle.is_finite() and spring.angle.length()<=spring.limit+.001,"Bounded after long frame")
	for i in 120:actor.animate(1./60.,Vector3.ZERO,0.,Vector2.ZERO,false,0.)
	for spring in actor.springs:
		check(spring.angle.length()<.095,"Settle after stopping")
	var clock:float=actor.clock
	actor.animate(.01,Vector3.ZERO,0.,Vector2.ZERO,false,0.,true)
	check(actor.clock==clock,"Economy defers pose")
	actor.animate(.03,Vector3.ZERO,0.,Vector2.ZERO,false,0.,true)
	check(actor.clock>clock,"Economy advances pose")
	world.driving=true
	world.update_camera(1./60.)
	check(not actor.visible and actor.cold,"4x4 hides body")
	world.driving=false
	world.view_yaw=view.facing
	world.update_camera(1./60.)

func hold(key:Key,down:bool):
	var e:=InputEventKey.new()
	e.pressed=down
	e.keycode=key
	e.physical_keycode=key
	Input.parse_input_event(e)
	Input.flush_buffered_events()

# Use real controller ticks from the side of the parked wagon, including
# the collision margin at its edge. Repeat at a shorter, narrower case.
func verify_platforms(world,s):
	var dt:=1./60.
	var start:Vector2=world.walker
	var facing:float=world.view_yaw
	var flat:Transform3D=s.train.engine.carts[0].global_transform
	var rear:Vector3=s.train.engine.carts[1].global_position
	check(s.train.occupies(Vector2(rear.x,rear.z),.19,rear.y+1.),"Dropsides stay solid")
	var crate=s.cases[0]
	for i in 2:
		var center:=Vector2(flat.origin.x,flat.origin.z) if i==0 else Vector2(crate.point)
		var approach:=Vector2(flat.basis.x.x,flat.basis.x.z) if i==0 else Vector2.DOWN
		var height:float=flat.origin.y+.7245 if i==0 else crate.position.y+.606
		world.walker=center+approach*(1.52 if i==0 else 1.05)
		world.view_yaw=atan2(approach.x,approach.y)
		world.reset_foot_motion()
		hold(KEY_W,true)
		for j in 14:world._physics_process(dt)
		check(not is_finite(s.platform_at(world.walker)),"Cannot walk through platform %d"%i)
		press(s,KEY_SPACE)
		for j in 60:
			if (world.walker-center).dot(approach)<(.46 if i==0 else .21):hold(KEY_W,false)
			world._physics_process(dt)
			if j==7:
				world.update_camera(dt)
				check(absf(angle_difference(s.foot_view.facing,world.view_yaw))<.03,"Hold jump heading at the lip")
		hold(KEY_W,false)
		world.update_camera(dt)
		var y:float=world.walk_height(world.walker)
		check(s.foot_view.actor.visible and absf(s.foot_view.actor.position.y-y)<.005,"Camera and actor remain above platform %d"%i)
		print("Jump target ",i," offset ",world.walker-center," height ",y," expected ",height)
		check(not world.jumping and absf(y-height)<.025,"Land on platform %d"%i)
		check(absf(s.foot_view.actor.floor_sample.call(world.walker)-height)<.025,"Boot support %d"%i)
		if i==0:check(s.train.occupies(center,1.35),"Vehicles still blocked by flatbed")
		hold(KEY_SHIFT,true)
		hold(KEY_S,true)
		var falling:=false
		for j in 55:
			world._physics_process(dt)
			falling=falling or world.jumping
		hold(KEY_S,false)
		hold(KEY_SHIFT,false)
		check(world.walker.distance_to(center)>1.12,"Clear the collision margin at sneak speed %d"%i)
		check(falling and not world.jumping and not is_finite(s.platform_at(world.walker)),"Walk off platform %d"%i)
	world.reset_foot_motion()
	world.walker=start
	world.view_yaw=facing
	world.update_camera(dt)

func verify_movement(world,s,rock:Vector2):
	var dt:=1./60.
	var view=s.foot_view
	var start:Vector2=world.walker
	var floor_y:float=world.ground_at(start)
	press(s,KEY_M)
	press(s,KEY_SPACE)
	check(not world.jumping,"Map blocks jumping")
	press(s,KEY_M)
	press(s,KEY_SPACE)
	for i in 20:world._physics_process(dt)
	world.update_camera(dt)
	check(world.jumping and absf(world.jump_y-floor_y-1.12225)<.005,"Jump apex")
	check(view.actor.jumping and view.actor.tuck>.95 and absf(view.actor.position.y-world.jump_y)<.001,"Airborne character follows feet")
	for limb in view.actor.limbs:
		check(limb.loaded==0. and not limb.plant.is_finite(),"Both feet released")
	press(s,KEY_SPACE)
	press(s,KEY_C)
	world.update_camera(dt)
	check(absf(world.camera.position.y-world.jump_y-1.655)<.01,"First person follows jump")
	for i in 22:world._physics_process(dt)
	world.update_camera(dt)
	check(not world.jumping and absf(world.camera.position.y-floor_y-1.655)<.01,"Land once with no midair second jump")
	press(s,KEY_C)
	world.view_yaw=0.
	hold(KEY_W,true)
	hold(KEY_SHIFT,true)
	world._physics_process(dt)
	check(world.walking_speed>0. and world.walking_speed<1.55,"Ease into movement")
	for j in 5:world._physics_process(dt)
	world.update_camera(dt)
	check(world.sneaking and view.actor.crouching and absf(world.walking_speed-1.55)<.01,"Shift sneaks")
	hold(KEY_SHIFT,false)
	hold(KEY_CTRL,true)
	for j in 15:world._physics_process(dt)
	check(not world.sneaking and absf(world.walking_speed-6.1)<.01,"Ctrl sprints")
	hold(KEY_CTRL,false)
	for j in 6:world._physics_process(dt)
	check(absf(world.walking_speed-3.35)<.01,"Release to normal pace")
	hold(KEY_W,false)
	var takeoff:Vector2=world.walker
	press(s,KEY_SPACE)
	world._physics_process(dt)
	check(world.jumping and world.walker.y<takeoff.y-.04,"Carry momentum after releasing W")
	for i in 50:world._physics_process(dt)
	check(not world.jumping and world.walking_speed==0.,"Settle after a moving jump")
	hold(KEY_W,true)
	# Find a ledge on the actual crag, then walk straight across its lip.
	var climbed:=false
	for direction:Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT]:
		for j in 60:
			var p:=rock+direction*j*.05
			var dest:=p-direction*3.35*dt
			var rise:float=world.ground_at(dest)-world.ground_at(p)
			if rise<=.38 or rise>world.MAX_CLIMB or not world.can_walk(p) or not world.can_walk(dest,true):continue
			world.walker=p
			world.view_yaw=atan2(direction.x,direction.y)
			world.walk_velocity=-direction*3.35
			world._physics_process(dt)
			climbed=world.climb_left>0. and not world.jumping and world.walker.distance_to(dest)<.001
			if climbed:break
		if climbed:break
	hold(KEY_W,false)
	check(climbed,"Walk up a crag without Space")
	world.reset_foot_motion()
	world.walker=start
	world.view_yaw=0.

func run():
	var state=root.get_node("GameState")
	var folder:=OS.get_environment("ALDER_TEST_DIR")
	if not OS.has_feature("editor") or not folder.is_absolute_path() or state.directory!=folder or not DirAccess.get_files_at(folder).is_empty():
		push_error("Run with an empty ALDER_TEST_DIR")
		quit(1)
		return
	check(state.create_new_game("June",0) and state.save.get_value("trip","sandbox",false),"Default to sandbox")
	var world=load("res://sandbox.tscn").instantiate()
	root.add_child(world)
	world.set_process(false)
	world.set_physics_process(false)
	var s=world.sandbox
	world.session=state
	verify_character(world,s)
	verify_platforms(world,s)
	check(world.survival==null and world.mercy==null and world.haunting==null and not world.driving,"Independent start")
	check(s.focus==s.cases[0] and not s.night,"Starting cache")
	for c in s.cases:
		var reachable:=false
		for j in 16:
			var pos:Vector2=c.point+Vector2.from_angle(j*TAU/16.)*1.45
			if world.can_walk(pos) and absf(world.land.height(pos)-c.position.y)<1.5:reachable=true
		check(reachable,"Walkable approach to "+str(c.index))
	press(s,KEY_E)
	s.advance(.8)
	check(s.cases[0].opened and not s.cases[0].taken,"Open without taking")
	press(s,KEY_E)
	s.advance(.2)
	world.update_camera(1./30.)
	var actor=s.foot_view.actor
	check(not s.hand.is_visible_in_tree() and actor.rig.get_bone_pose_position(actor.joint.Hips).y<.85,"Third person reaches for the case")
	check(s.hand.visible and s.player.curse==96.,"Wait for grasp")
	s.advance(.2)
	check(s.player.curse==84. and s.cases[0].taken,"Reduce curse at contact")
	s.advance(.4)
	press(s,KEY_E)
	check(not s.hand.visible and s.player.keepsakes.size()==1,"No duplicate loot")
	var before:float=s.player.hunger
	s.advance(12.)
	check(s.player.hunger<before and s.director.active==null,"Hunger during safe day")
	press(s,KEY_B)
	check(s.player.hunger>before and s.player.food==0,"Eat")
	s.hurt(10.)
	check(s.player.health==100.,"Daytime immunity to supernatural damage")
	s.clock=s.DUSK-.1
	s.advance(.2)
	check(s.night and s.torch.visible,"Nightfall")
	press(s,KEY_TAB)
	press(s,KEY_DOWN)
	press(s,KEY_RIGHT)
	press(s,KEY_TAB)
	var tomorrow:int=s.weather
	check(s.snapshot().get("sky_at_dawn",false) and world.sky.hour==3 and s.night,"Save the chosen sky without skipping night")
	var both:Dictionary=s.director.types.duplicate()
	for id in both:
		s.director.types={id:both[id]}
		s.director.delay=0.
		s.advance(.1)
		check(s.director.active!=null,"Spawn "+str(id))
		if s.director.active:
			s.director.active.position=world.land.at(s.actor())
			var hp:float=s.player.health
			s.advance(.1)
			check(s.player.health<hp and s.director.active==null,"Night effect "+str(id))
	s.director.types=both
	s.director.delay=0.
	s.advance(.1)
	var cache
	for c in s.cases:
		if c.kind=="Ration":cache=c;break
	cache.remove_item()
	s.clock=s.CYCLE-.05
	s.advance(.1)
	check(not s.night and not s.director.active and not s.torch.visible and s.day==2,"Dawn cleanup")
	check(s.weather==tomorrow and world.sky.hour==tomorrow and not s.sky_at_dawn,"Apply the chosen sky at dawn")
	check(not cache.taken and s.cases[0].taken,"Only food regenerates")
	s.player.hunger=0.
	s.player.health=1.
	s.advance(1.)
	check(s.player.health==0.,"Starvation")
	press(s,KEY_ENTER)
	check(s.player.health==100. and s.day==3 and s.player.curse==84.,"Recovery")
	check(state.checkpoint(world) and state.load_slot(0),"Save and reload")
	var saved:Dictionary=state.save.get_value("trip","sandbox_data",{})
	check(saved==s.snapshot(),"Preserve loot, clock, memory and inventory")
	# Mixed relics provide ordinary protection. Only matching trios amplify it.
	s.player.keepsakes.append_array(["Tide","Tide","Pearl"])
	press(s,KEY_I)
	press(s,KEY_E)
	press(s,KEY_E)
	press(s,KEY_RIGHT)
	press(s,KEY_RIGHT)
	press(s,KEY_E)
	check(not s.player.amplified and s.player.curse==48.,"Mixed circle")
	press(s,KEY_R)
	press(s,KEY_LEFT)
	press(s,KEY_LEFT)
	press(s,KEY_E)
	check(s.player.amplified and s.player.curse==24.,"Matching trio")
	press(s,KEY_X)
	check(s.drops.is_empty(),"Bound copies cannot drop")
	press(s,KEY_R)
	press(s,KEY_X)
	check(s.drops.size()==1 and s.player.curse==60.,"Release and discard")
	check(state.load_slot(0) and state.save.get_value("trip","sandbox_data")==s.snapshot(),"Persist circle and drop")
	press(s,KEY_I)
	press(s,KEY_E)
	s.advance(.85)
	check(s.drops.is_empty() and s.player.count("Tide")==1,"Recover dropped item")
	var rock:=Vector2(-6.026287,-137.0951)
	check(world.ground_at(rock)>world.land.height(rock)+.65,"Support on real crag")
	check(world.can_walk(rock,true) and world.can_drive(rock,0.),"Crag accessible on foot and by truck")
	verify_movement(world,s,rock)
	world.session=null
	world.queue_free()
	await create_timer(.3).timeout
	print("Sandbox failures ",failures)
	quit(1 if failures else 0)
