extends "res://tests/character_lighting.gd"
# Compare the same rig at rest, with the upper body alone, and with both
# legs solved. The game orbit is used untouched for the railway plates.
var joints:FileAccess
const VIEWS={"front":0., "rear":PI, "left":-PI*.5, "right":PI*.5, "quarter":-.62}

func log_pose(label:String):
	var r:=actor.rig
	r.force_update_all_bone_transforms()
	for i in r.get_bone_count():
		var b:=r.get_bone_name(i)
		var p:=r.get_bone_global_pose(i)
		var v:=cam.unproject_position(actor.global_transform*p.origin)
		var t:=p*r.get_bone_global_rest(i).affine_inverse()
		joints.store_csv_line([label,b,p.origin.x,p.origin.y,p.origin.z,v.x,v.y,
			t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x,t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y,
			t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z])

func plate(label:String,yaw:float):
	var center:=actor.global_position+Vector3.UP*.87
	cam.global_position=center+Vector3.FORWARD.rotated(Vector3.UP,yaw)*5.7
	cam.look_at(center)
	log_pose(label)
	await record(label)

func body_step(speed:float,angle:=0.,reach:=0.):
	actor.animate(DT,Vector3.FORWARD.rotated(Vector3.UP,angle)*speed,angle,Vector2(angle,-.09),false,reach)

func reset(speed:=0.):
	actor.suspend()
	actor.phase=0.
	actor.clock=0.
	actor.blink_in=4.
	for i in 90:body_step(speed)

func run():
	if "--contact" in options:
		if not folder.is_absolute_path() or not DirAccess.get_files_at(folder).is_empty() or root.get_node("GameState").directory!=folder:
			quit(1)
			return
		game=load("res://sandbox.tscn").instantiate()
		root.add_child(game)
		game.set_process(false)
		game.set_physics_process(false)
		game.sandbox.intro=0.
		game.driving=false
		var foot=game.sandbox.foot_view
		actor=foot.actor
		await traverse(game.land.railway,foot)
		game.queue_free()
		for i in 4:await process_frame
		quit(int(failed))
		return
	if "--rail" in options:
		await super.run()
		return
	root.unfocusable=true
	if not folder.is_absolute_path() or not DirAccess.get_files_at(folder).is_empty() or root.get_node("GameState").directory!=folder:
		quit(1)
		return
	RenderingServer.render_loop_enabled=false
	view=studio()
	view.size=Vector2i(480,910)
	view.msaa_3d=Viewport.MSAA_2X
	cam=view.get_camera_3d()
	cam.size=1.91
	who="finch"
	actor=Returnee.new()
	view.add_child(actor)
	manifest=FileAccess.open(folder.path_join("lenses.csv"),FileAccess.WRITE)
	joints=FileAccess.open(folder.path_join("joints.csv"),FileAccess.WRITE)
	joints.store_csv_line(["pose","bone","x","y","z","u","v","xx","xy","xz","tx","yx","yy","yz","ty","zx","zy","zz","tz"])
	actor.rig.reset_bone_poses()
	await plate("rest",0.)
	await plate("rest-rear",PI)
	reset()
	for limb in actor.limbs:
		for id in [limb.hip,limb.knee,limb.foot,limb.hem]:actor.rig.reset_bone_pose(id)
	await plate("no-ik",0.)
	reset()
	await plate("no-terrain",0.)
	actor.floor_sample=func(_p:Vector2):return 0.
	reset()
	for k in VIEWS:await plate(k,VIEWS[k])
	for i in 300:
		body_step(0.)
		if i%10==0:log_pose("idle%d"%i)
	for speed:float in [1.65,5.25]:
		reset(speed)
		# Pose the exact phase before recording the first frame.
		actor.phase=0.
		body_step(speed)
		var mode:="walk" if speed<2. else "run"
		await plate(mode,-.52)
		await plate(mode+"-side",-PI*.5)
		await plate(mode+"-rear",PI)
		if "--cycles" in options:
			view.size=Vector2i(672,720)
			var center:=Vector3.UP*.87
			cam.global_position=center+Vector3.FORWARD.rotated(Vector3.UP,-1.15)*5.7
			cam.look_at(center)
			var frame:=0
			while frame<100:
				await process_frame
				RenderingServer.force_draw(false,DT)
				var file:=folder.path_join("%s-%03d.jpg"%[mode,frame])
				if view.get_texture().get_image().save_jpg(file,.95)!=OK:failed=true
				var last_phase:=actor.phase
				body_step(speed)
				frame+=1
				if actor.phase<last_phase:break
			print(mode," frames ",frame," at 60 Hz")
			view.size=Vector2i(480,910)
	reset(1.65)
	for i in 12:body_step(1.65,.085*i)
	await plate("turn",.53)
	for i in 45:body_step(0.,.935)
	await plate("stop",.935)
	reset()
	for i in 30:body_step(0.,0.,float(i+1)/30.)
	await plate("reach",-.69)
	actor.floor_sample=func(p:Vector2):return p.x*.32-p.y*.13
	reset()
	await plate("slope",0.)
	joints.close()
	manifest.close()
	view.queue_free()
	RenderingServer.render_loop_enabled=true
	for i in 5:await process_frame
	quit(int(failed))

func log_frame(label:String):
	if game:
		super.log_frame(label)
	else:
		manifest.store_csv_line([label,str(cam.global_transform),cam.size,str(view.size)])

# Exercise the production camera and controller against the open wagon.
func flatbed(foot):
	var frame:Transform3D=game.sandbox.train.engine.carts[0].global_transform
	var start:=frame*Vector3(2.15,0.,0.)
	game.walker=Vector2(start.x,start.z)
	game.view_yaw=atan2(frame.basis.x.x,frame.basis.x.z)
	game.pitch=-.28
	foot.facing=game.view_yaw
	game.sandbox.clock=138.
	game.sandbox.weather=0
	game.sandbox.light_cycle()
	for i in 45:game.update_camera(DT)
	for tick in 114:
		if tick==21:game.jump()
		var pos:=frame.affine_inverse()*Vector3(game.walker.x,frame.origin.y,game.walker.y)
		game.move_on_foot(DT,Vector2.UP if pos.x>.43 else Vector2.ZERO,false,false)
		game.update_camera(DT)
		if "--movie" in options:
			await process_frame
			RenderingServer.force_draw(false,DT)
			if view.get_texture().get_image().save_jpg(folder.path_join("deck-%03d.jpg"%tick),.93)!=OK:failed=true
		if tick in [0,18,38,62,108]:await record("flatbed-%03d"%tick)
	if not actor.visible or game.jumping or not is_finite(game.sandbox.train.deck_height(game.walker)):
		push_error("Failed to settle on the flatbed")
		failed=true

func location(label:String):
	if who!="finch" or label!="day":return
	var rail=game.land.railway
	var foot=game.sandbox.foot_view
	actor.floor_sample=foot.boot_height.bind(game)
	if "--flatbed" in options:
		await flatbed(foot)
		return
	var s=game.sandbox
	s.weather=0
	view.size=Vector2i(1440,904)
	for i in 2:
		var d:=-21.08 if i==0 else -30.68
		var offset_x:=1.036 if i==0 else .973
		s.clock=132. if i==0 else 141.
		s.light_cycle()
		var frame:Transform3D=rail.frame(d)
		var p:=frame*Vector3(offset_x,0.,0.)
		game.walker=Vector2(p.x,p.z)
		game.view_yaw=deg_to_rad(70.7 if i==0 else -117.3)
		game.pitch=-.315 if i==0 else -.19
		foot.facing=deg_to_rad(65.)
		foot.last=Vector3.INF
		foot.reach=foot.zoom
		foot.fov=53.
		actor.suspend()
		actor.phase=0.
		actor.clock=0.
		for j in 75:game.update_camera(DT)
		await record("track%d"%i)
	if "--traverse" in options:await traverse(rail,foot)
	game.walk_velocity=Vector2.ZERO
	# Keep the same scale. Look slightly down to see the sole against
	# the sleeper rather than cutting the higher rail with the near plane.
	var sleeper:Vector3=rail.frame(-33.*rail.spacing)*Vector3(1.,0.,0.)
	game.walker=Vector2(sleeper.x,sleeper.z)
	foot.facing=deg_to_rad(65.)
	game.view_yaw=foot.facing
	game.pitch=-.09
	actor.suspend()
	actor.phase=0.
	actor.clock=0.
	for j in 90:game.update_camera(DT)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=1.91
	cam.near=.05
	view.size=Vector2i(480,910)
	var center:=actor.global_position+Vector3.UP*.87
	for k in VIEWS:
		cam.global_position=center+Vector3.FORWARD.rotated(Vector3.UP,foot.facing+VIEWS[k])*1.65+Vector3.UP*.396
		cam.look_at(center)
		await record("field-"+k)

func together():
	pass

# Script the walker's path, leaving animation, camera and rail queries live.
func traverse(rail,foot):
	if view:view.size=Vector2i(960,600)
	var log_file:=FileAccess.open(folder.path_join("steps.csv"),FileAccess.WRITE)
	log_file.store_line("frame,speed,grade,hip_y,drop,clearance_r,clearance_l")
	for route in 2:
		var previous_y:=INF
		var direction:=1.-2.*route
		var d:=-20.6 if route==0 else -31.
		actor.suspend()
		actor.clock=0.
		actor.phase=0.
		foot.last=Vector3.INF
		for j in range(-24,210):
			var speed:float=smoothstep(0.,18.,j)*(1.65+3.6*smoothstep(61.,93.,j))*(1.-smoothstep(148.,183.,j))
			d-=direction*speed*DT
			var frame:Transform3D=rail.frame(d)
			var p:=frame*Vector3(.94,0.,0.)
			var here:=Vector2(p.x,p.z)
			var heading:=frame.basis.z*direction
			game.walk_velocity=(here-game.walker)/DT if j>=0 else Vector2.ZERO
			game.walker=here
			game.view_yaw=atan2(-heading.x,-heading.z)
			game.pitch=-.285
			if j<0:foot.facing=game.view_yaw
			game.update_camera(DT)
			if j<0:continue
			var r:=actor.rig
			var row:=[route*210+j,speed,heading.y,r.get_bone_pose_position(actor.joint.Hips).y,actor.terrain_drop]
			for side in actor.limbs:
				var t:=actor.global_transform*r.get_bone_global_pose(side.foot)
				var gap:=INF
				for at in [Vector3.BACK*actor.heel_z,Vector3.ZERO,Vector3.BACK*actor.toe_z,Vector3.RIGHT*.048,Vector3.LEFT*.048]:
					var sole:Vector3=t*(Vector3.DOWN*actor.ankle+at)
					var y:float=actor.floor_sample.call(Vector2(sole.x,sole.z))
					gap=minf(gap,sole.y-y)
				row.append(gap)
			log_file.store_csv_line(row)
			var hip_y:float=row[3]
			var lowest:float=minf(row[5],row[6])
			var snap:=is_finite(previous_y) and absf(hip_y-previous_y)>.035
			if snap or lowest<-.012 or (speed<=1.65 and lowest>.015):
				push_error("Rail contact or hip discontinuity at "+str(row))
				failed=true
			previous_y=hip_y
			if view and j%3==0:
				await process_frame
				RenderingServer.force_draw(false,DT)
				if view.get_texture().get_image().save_jpg(folder.path_join("trail-%03d.jpg"%[route*70+j/3]),.91)!=OK:failed=true
	log_file.close()
