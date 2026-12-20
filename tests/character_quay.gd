extends "res://tests/character_lighting.gd"
# Short, repeatable check of the view across Bellwether Quay. Keep the
# production camera for walking views. Only change lenses for inspection.
const BANK:=Vector2(-20.7,183.3)

func location(label:String):
	if who!="finch":return
	if "--portrait" in options:
		if label=="day":await portrait()
		return
	if label in ["day","shade","cloud"]:
		await super.location(label)
	if label!="day":return
	var foot=game.sandbox.foot_view
	game.walker=BANK
	for i in 2:
		var yaw:float=[-.123,.019][i]
		game.view_yaw=yaw
		game.pitch=-.055
		foot.facing=-.024
		foot.last=Vector3.INF
		foot.reach=foot.zoom
		actor.suspend()
		actor.blink_in=3.
		actor.phase=0.
		actor.clock=0.
		for j in 65:game.update_camera(DT)
		await record("bank%d"%i)
	# Orbit an idle survivor to check the part, eyelids and shoulder contact.
	var pivot:=actor.global_position+Vector3(.0,1.566,-.092)
	cam.fov=23.
	for i in 5:
		var yaw:float=[0.,.675,-1.46,PI,2.38][i]
		cam.global_position=pivot+Vector3.FORWARD.rotated(Vector3.UP,yaw)*1.03+Vector3.UP*.018
		cam.look_at(pivot)
		await record("arc%d"%i)
	cam.global_position=pivot+Vector3(-.233,.04,-.98)
	cam.look_at(pivot)
	for i in 4:
		actor.blink_in=[.043,0.,-.06,1.][i]+DT
		actor.animate(DT,Vector3.ZERO,foot.facing,Vector2(.46,-.03),false,.0)
		# The shadow must follow this actor’s eyelid during both halves
		# of a blink, even when the eye is aimed away from the head.
		var pose:Variant=actor.eye_surface.get_instance_shader_parameter(&"eye_pose")
		if not (pose is Vector3) or absf(pose.z-actor.previous_lid)>.0011 or Vector2(pose.x,pose.y).distance_to(actor.gaze)>.0011:
			push_error("Eye shadow out of sync on blink frame %d"%i)
			failed=true
		await record("lid%d"%i)

func together():
	pass

# Fixed-speed inspection orbit and reaction. Only the existing camera
# and the same expression channels used by the bell study are animated.
func portrait():
	var foot=game.sandbox.foot_view
	var s=game.sandbox
	game.walker=BANK
	s.weather=1
	s.clock=0.
	s.light_cycle()
	game.pitch=-.055
	game.view_yaw=-.123
	foot.facing=-.024
	foot.last=Vector3.INF
	foot.reach=foot.zoom
	actor.suspend()
	actor.clock=0.
	actor.blink_in=3.
	actor.phase=0.
	for i in 65:game.update_camera(DT)
	var yaw:float=foot.facing
	var eye:=actor.global_position+Vector3(.01,1.555,-.067)
	for frame in 240:
		var t:=frame/30.
		var spin:=smoothstep(.15,6.52,t)
		var angle:=lerpf(3.72,-.60,spin)
		var attention:=smoothstep(3.36,3.63,t)-smoothstep(5.35,6.27,t)
		var glance:=smoothstep(3.5,4.26,t)-smoothstep(5.32,6.22,t)
		actor.reactions=Vector4(.53,.29,.085,-.18)*attention
		actor.gaze_offset=Vector2(.16,.02)*(attention-glance)
		actor.animate(1./30.,Vector3.ZERO,yaw,Vector2(yaw+.95*glance,.056*glance-.055),false,0.)
		var focus:=eye.lerp(actor.global_position+Vector3(.021,1.304,-.015),1.-spin)
		cam.fov=lerpf(31.,22.,spin)
		cam.global_position=focus+Vector3.FORWARD.rotated(Vector3.UP,angle)*lerpf(1.84,1.10,spin)
		cam.global_position.y+=.086*cos(t*.58)
		cam.look_at(focus)
		for i in (4 if not frame else 1):
			await process_frame
			RenderingServer.force_draw(false,1./30.)
		var key:="finch-%04d"%frame
		if view.get_texture().get_image().save_jpg(folder.path_join(key+".jpg"),.972)!=OK:
			push_error(key)
			failed=true
			return
		log_frame(key)
