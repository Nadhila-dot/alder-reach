extends SceneTree
# Measure wall time for a scripted drive or the ridge walk. Keep the host window
# small and unfocused. Never use --fixed-fps or capture images during a run.
const SIZE:=Vector2i(1920,1080)
const N:=240

func _initialize():
	root.unfocusable=true
	call_deferred("drive")

func render_frame():
	await process_frame
	if "--manual" in OS.get_cmdline_user_args():
		RenderingServer.force_draw(false,1./80.)

func drive():
	if DisplayServer.get_name()=="headless":
		push_error("Frame timing requires a GPU renderer")
		quit(1)
		return
	var view:=SubViewport.new()
	view.size=Vector2i(2940,1846) if "--retina" in OS.get_cmdline_user_args() else SIZE
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var game=load("res://valley.tscn").instantiate()
	view.add_child(game)
	game.set_process_unhandled_input(false)
	game.set_physics_process(false)
	var ridge:="--ridge" in OS.get_cmdline_user_args()
	var start_point:=Vector2(-46.056313,-96.32825)
	if ridge:
		game.driving=false
		game.here=Vector2(-34.75683,-107.763596)
		game.yaw=-38.633494
		game.walker=start_point
		game.view_yaw=-.46605359
		game.pitch=.22245426
		game.align_car(1.)
		game.update_camera(1.)
	# Drive with deterministic input and simulation steps. Include the usual
	# controller, suspension, camera, audio, foliage selection and HUD updates.
	for i in 65:await render_frame()
	# Use the normal frame-time controller only after the warmup. Keep the
	# input, physics and camera on the same route in both tests.
	if "--live-budget" in OS.get_cmdline_user_args():game.inspecting=false
	print(RenderingServer.get_current_rendering_method()," pixels ",view.size," 3D scale ",view.scaling_3d_scale," performance preset ",game.economy," driving ",game.driving)
	var throttle:=InputEventKey.new()
	throttle.keycode=KEY_W
	throttle.physical_keycode=KEY_W
	throttle.pressed=true
	Input.parse_input_event(throttle)
	Input.flush_buffered_events()
	var timings:=PackedFloat64Array()
	var start:=Time.get_ticks_usec()
	var last:=start
	for i in N:
		# A host focus change clears held keys even in a scripted viewport.
		if not Input.is_physical_key_pressed(KEY_W):
			Input.parse_input_event(throttle)
			Input.flush_buffered_events()
		game._physics_process(1./80.)
		await render_frame()
		var now:=Time.get_ticks_usec()
		timings.append(float(now-last)*.001)
		last=now
	throttle.pressed=false
	Input.parse_input_event(throttle)
	Input.flush_buffered_events()
	var avg:=float(last-start)*.001/N
	timings.sort()
	var missed:=0
	for t in timings:
		if t>12.5:missed+=1
	var finish:Vector2=game.walker if ridge else game.here
	print("End ",finish," average %.1f fps | %.2f ms | p95 %.2f ms | p99 %.2f ms | >12.5 ms %d/%d"%[1000./avg,avg,timings[int(N*.95)],timings[int(N*.99)],missed,N])
	print("Static %.1f MiB | rendering device %.1f MiB | textures %.1f MiB" % [OS.get_static_memory_usage()/1048576., Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576., Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.])
	print("Last frame ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draws")
	print("End 3D scale ",view.scaling_3d_scale," frames above 33.33 ms ",timings.size()-timings.bsearch(1000./30.,false))
	var moved:=finish.distance_to(start_point)>1. if ridge else finish.distance_to(Vector2(-61.,60.432))<.1
	if not moved:push_error("The benchmark left the reference route")
	view.queue_free()
	await create_timer(.25).timeout
	quit(0 if moved else 1)
