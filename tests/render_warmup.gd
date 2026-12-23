extends SceneTree
# Run without --fixed-fps, with --disable-render-loop and --disable-vsync.
# Repeat with --skip-warmup to isolate the first journal draw.
var args:=OS.get_cmdline_user_args()

func _initialize():
	root.unfocusable=true
	call_deferred("run")

func frame():
	await process_frame
	RenderingServer.force_draw(false)

func counters()->Vector3i:
	return Vector3i(
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE))

func run():
	if DisplayServer.get_name()=="headless" or not OS.has_environment("ALDER_TEST_DIR"):
		push_error("Use a graphical renderer and a temporary ALDER_TEST_DIR")
		quit(1)
		return
	var state=root.get_node("GameState")
	state.quality=1
	for arg in args:
		if arg.begins_with("--quality="):state.quality=int(arg.get_slice("=",1))
	var view:=SubViewport.new()
	view.size=Vector2i(2940,1846) if "--retina" in args else Vector2i(1920,1080)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var rid:=view.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var game=load("res://sandbox.tscn").instantiate()
	if ("--baked" in args and "--live-scenery" not in args
			and ResourceLoader.exists("res://baked/scenery.res")):
		game.loaded_scenery=ResourceLoader.load("res://baked/scenery.res","",ResourceLoader.CACHE_MODE_IGNORE)
	game.report_loading=func(_percent,_stage):pass
	game.process_mode=Node.PROCESS_MODE_DISABLED
	view.add_child(game)
	while game.report_loading.is_valid():await frame()
	game.process_mode=Node.PROCESS_MODE_INHERIT
	game.set_process_unhandled_input(false)
	for i in 8:await frame()
	print(state.QUALITY[state.quality]," viewport ",view.size," scale ",view.scaling_3d_scale," native ",game.forest.get("planner")!=null)
	var previous:=counters()
	print("Canvas, draw, surface pipelines at load ",previous)
	game.sandbox.pack=true
	game.sandbox.display.category=3
	for i in 6:await frame()
	var opened:=counters()
	print("First ward page ",opened-previous)
	var failed:bool=not game.sandbox.display.get_node("Journal/Wash/Plate").is_visible_in_tree()
	if not game.sky.compatibility and "--skip-warmup" not in args and opened.x>previous.x:
		push_error("The ward page compiled canvas pipelines after loading")
		failed=true
	game.sandbox.pack=false
	game.hud.large=true
	for i in 4:await frame()
	print("First map ",counters()-opened)
	game.hud.large=false
	if "--route" in args:
		for place in ["quay","forest","crossing"]:
			game.driving=place=="crossing"
			game.here=Vector2(6.,-114.) if game.driving else Vector2(-19.,142.)
			game.yaw=-PI/2. if game.driving else PI/2.
			game.walker=Vector2(-65.,83.6) if place=="forest" else Vector2(-19.,191.)
			game.view_yaw=1.42 if place=="forest" else (-1.49 if game.driving else 0.)
			game.pitch=-.27 if place=="forest" else -.115
			game.align_car(1.)
			game.update_camera(1.)
			for i in 16:await frame()
			previous=counters()
			var costs:=PackedFloat64Array()
			var gpu:=0.
			var cpu:=0.
			var start:=Time.get_ticks_usec()
			var last:=start
			for i in 60:
				game.view_yaw+=.004
				await frame()
				var now:=Time.get_ticks_usec()
				costs.append((now-last)*.001)
				last=now
				gpu+=RenderingServer.viewport_get_measured_render_time_gpu(rid)
				cpu+=RenderingServer.viewport_get_measured_render_time_cpu(rid)
			costs.sort()
			print("%s %.1f FPS / %.2f ms p95, new pipelines "%[place,60.e6/(last-start),costs[56]],counters()-previous)
			print("Viewport mean render CPU %.2f ms, GPU "%[cpu/60.],("%.2f ms"%[gpu/60.]) if gpu>0. else "unavailable")
	view.queue_free()
	await create_timer(.25).timeout
	quit(int(failed))
