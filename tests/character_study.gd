extends "res://tests/character_sheet.gd"
# Muted acting study, bell cue at 0.45 s. Run with a fresh ALDER_TEST_DIR.
func run():
	var folder:=OS.get_environment("ALDER_TEST_DIR")
	if not folder.is_absolute_path() or not DirAccess.dir_exists_absolute(folder) or not DirAccess.get_files_at(folder).is_empty():
		push_error("Use a fresh absolute ALDER_TEST_DIR for the frame sequence")
		quit(1)
		return
	RenderingServer.render_loop_enabled=false
	var view:=studio()
	var full:="--full-length" in OS.get_cmdline_user_args()
	view.size=Vector2i(1440,810)
	var cam:=view.get_camera_3d()
	if full:
		cam.size=2.04
	else:
		cam.size=.488
		cam.position=Vector3(0.,1.62,-6.)
		cam.look_at(Vector3.UP*1.564)
	var actors:Array[Returnee]=[]
	for i in 2:
		var actor:=Returnee.new()
		actor.model=Returnee.ROWAN if i else Returnee.BASE
		view.add_child(actor)
		actor.position=Vector3(.79-1.58*i,0.,0.) if full else Vector3(.216-i*.432,-.087*i,0.)
		actor.blink_in=2.55+i*.59
		actors.append(actor)
	await process_frame
	RenderingServer.force_draw(false,1./30.)
	for frame in (330 if full else 225):
		var t:=frame/30.
		for i in 2:
			var actor:=actors[i]
			if full:
				# Pair both actors at the same scale. Turn through each
				# elevation, then compare foot placement and cloth in stride.
				var facing:=TAU*smoothstep(.32,5.27,t)-1.32*smoothstep(5.5,7.3,t)
				var speed:=(1.85*smoothstep(5.53,6.21,t)+4.25*smoothstep(7.52,8.39,t))*(1.-smoothstep(9.75,10.4,t))
				var velocity:=Vector3.FORWARD.rotated(Vector3.UP,facing)*speed
				actor.animate(1./30.,velocity,facing,Vector2(facing,-.11),false,0.)
				continue
			var cue:=t-(1.21 if i else .45)
			var release:=1.-smoothstep(2.16,2.75,t)
			var notice:=smoothstep(0.,.09,cue)*release
			var glance:=smoothstep(.73,.86,t)*(1.-smoothstep(1.13,1.29,t)) if i else 0.
			var turn:=smoothstep(.14,.51,cue)*release
			var yaw:=(-.14 if i else .1)+TAU*smoothstep(2.9,7.45,t)
			actor.gaze_offset=Vector2(.24*notice-.31*glance-.15*turn,.084*notice)
			actor.breath_scale=1.-notice
			actor.reactions=Vector4(notice*.96,notice*(.13 if i else .81-.47*smoothstep(.68,1.04,cue)),.38*glance,-.63*notice)
			actor.animate(1./30.,Vector3.ZERO,yaw,Vector2(yaw+1.24*turn-.41*glance,.18*turn-.08),false,0.)
		await process_frame
		RenderingServer.force_draw(false,1./30.)
		var error:=view.get_texture().get_image().save_jpg(folder.path_join("%04d.jpg"%frame),.97)
		if error!=OK:
			quit(error)
			return
	RenderingServer.render_loop_enabled=true
	view.queue_free()
	await process_frame
	quit()
