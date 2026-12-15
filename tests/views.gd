extends SceneTree
# Exercise the native renderer in a dedicated viewport so verification is independent of window size.
func _initialize():
	root.unfocusable=true
	call_deferred("capture")

func capture():
	var view:=SubViewport.new()
	view.size=Vector2i(1920,1080)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	root.add_child(view)
	var game=load("res://valley.tscn").instantiate()
	view.add_child(game)
	game.set_process(false)
	game.set_process_unhandled_input(false)
	game.set_physics_process(false)
	# This silent capture runs faster than wall time on some machines.
	# Give the audio mixer the whole capture to release its looping voices.
	for voice in game.sound.get_children():voice.stop()
	var frames=[
		[Vector2(-61,102),0.,-.17],
		[Vector2(-55.3,43),-.227,-.098],
		[Vector2(-147,-4),.292,-.024],
		[Vector2(14.,-96.),-.32,-.047],
		[Vector2(-63.4,88),-.297,-.124],
		[Vector2(16,-114),-PI/2,-.059],
		[Vector2(-66.5,71),.588,.018],
		[Vector2(-59.44,62.86),.679,-.082],
		[Vector2(22.33,-126.95),3.106,.027],
		[Vector2(-60.8,15.9),.411,-.092],
		[Vector2(29.26,-102.47),.35,-.1],
		[Vector2(14.,-96.),-.50,-.04]]
	var trees:="--trees" in OS.get_cmdline_user_args()
	if trees:
		frames=[
			[Vector2(-60.8,15.9),.845,.46],
			[Vector2(-55.3,43),-.43,.41],
			[Vector2(-64,94),.81,.63],
			[Vector2(-147,-4),-.498,.415],
			[Vector2(-61,91),-.855,.32],
			[Vector2(14.,-96.),-.11,.26],
			[Vector2(-61.8,91),1.168,.04],
			[Vector2(-63.4,88),-.97,.32]]
	var prefix:="grove" if trees else "scene"
	var leaves:="--leaves" in OS.get_cmdline_user_args()
	if leaves:
		prefix="leaf"
		frames=[
			[Vector2(-61,95),-.98,-.47,true],
			[Vector2(-61,95),.62,-.33,true],
			[Vector2(-61,68),-.1,-.24,true],
			[Vector2(-57,24),.035,-.224,true],
			[Vector2(-65.6,95.8),2.15,.963,false],
			[Vector2(14.,-96.),-1.47,.75,false],
			[Vector2(-64.5,94.1),.91,.766,false],
			[Vector2(-63.4,88),-1.06,.49,false]]
	if "--broadleaf" in OS.get_cmdline_user_args():
		prefix="broad"
		leaves=true
		frames=[
			[Vector2(-61,95),1.30,-.324,true],
			[Vector2(-61,95),1.78,-.395,true],
			[Vector2(-61,95),1.44,-.19,true],
			[Vector2(-61,67),-.16,-.22,true],
			[Vector2(-60.8,15.9),.712,.33,false],
			[Vector2(-55.3,43),-.56,.12,false],
			[Vector2(-64,94),1.32,.44,false],
			[Vector2(-64.5,94.1),.91,.766,false]]
	if "--oak" in OS.get_cmdline_user_args():
		prefix="oak"
		leaves=true
		frames=[
			[Vector2(-64,94),2.39,.97,false],
			[Vector2(-65.6,95.8),2.15,.42,false],
			[Vector2(-64.5,94.1),.91,.766,false],
			[Vector2(-64,94),1.56,.71,false],
			[Vector2(-65.6,95.8),2.15,-.21,false],
			[Vector2(14.,-96.),-.32,-.63,false],
			[Vector2(14.,-96.),-1.47,-.26,false],
			[Vector2(-61,91),1.96,.27,false]]
	if "--bend" in OS.get_cmdline_user_args():
		prefix="turn"
		leaves=true
		frames=[
			[Vector2(-61,68),.69,-.31,true],
			[Vector2(-61,68),2.04,-.12,true],
			[Vector2(-61,68),1.57,-.23,true],
			[Vector2(-61,95),-.2137,-.213,true],
			[Vector2(-63.4,88),-.297,-.124,false],
			[Vector2(-61,68),1.04,.14,false]]
	if "--sunlit" in OS.get_cmdline_user_args():
		# Walk back uphill from the parked car into the branches of the first oak.
		prefix="sunlit"
		leaves=true
		game.here=Vector2(-61.7,83.)
		game.align_car(1.)
		frames=[
			[Vector2(-64.1,97.5),-.104,.023,false],
			[Vector2(-64.3,95.),-.19,.26,false],
			[Vector2(-64.2,95.5),-.085,.093,false],
			[Vector2(-64.1,94.75),-.091,.183,false],
			[Vector2(-64.16,95.04),-.146,.139,false],
			[Vector2(-65.2,94.2),-.038,.047,false],
			[Vector2(-65.85,95.15),-.23,.39,false],
			[Vector2(-66.24,97.7),-.32,.26,false]]
	if "--terrain" in OS.get_cmdline_user_args():
		prefix="terrain"
		leaves=true
		frames=[
			[Vector2(38.5,-124.6),2.76,-.36,false],
			[Vector2(-95.9,-47.55),PI,0.,false],
			[Vector2(38.5,-124.6),2.45,-.08,false],
			[Vector2(-95.9,-47.55),-1.58,-.2,false],
			[Vector2(41.,-115.),.41,-.05,false],
			[Vector2(-96.,-50.),3.1,-.07,false],
			[Vector2(35.,-120.55),-.2,-.15,false],
			[Vector2(-93.,-42.),2.96,.01,false]]
	if "--detail" in OS.get_cmdline_user_args():
		prefix="detail_"+prefix
	var folder:=OS.get_environment("ALDER_VIEWS")
	if folder=="":folder="user://"
	for i in frames.size():
		var v:Array=frames[i]
		if leaves and v[3]:
			game.driving=true
			game.here=v[0]
			game.view_yaw=v[1]
			game.pitch=v[2]
			game.align_car(1.)
			game.update_camera(1.)
		elif i>0 or trees or leaves:
			game.hud.visible=false
			if not game.can_walk(v[0]):
				push_error("View %d is outside the walkable area" % i)
				quit(1)
				return
			game.driving=false
			game.walker=v[0]
			game.view_yaw=v[1]
			game.pitch=v[2]
			game.update_camera(1.)
		var solver=game.forest.leaf_solver
		print("Shoot triangles ",solver.triangles,"  Selection ",solver.refresh_usec," us")
		for j in 14:await process_frame
		RenderingServer.force_draw(false)
		var image:=view.get_texture().get_image()
		image.save_jpg(folder.path_join("%s%d.jpg"%[prefix,i]),.96)
		print("Frame ",i,"  Draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"  Primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	view.queue_free()
	await create_timer(.2).timeout
	quit()
