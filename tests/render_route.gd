extends SceneTree

# Keep capture, diagnostic switches and normal gameplay samples in separate runs.
# For the live route use --windowed --resolution 1920x1080 --disable-vsync,
# without --fixed-fps or --headless. With --disable-render-loop the harness
# explicitly draws and swaps the window once per sample.
var args:=OS.get_cmdline_user_args()
var game
var view:Viewport
var presented:="--present" in args
var capture:="--capture" in args
var diagnose:="--diagnose" in args or "--compare-cover" in args or "--compare-view" in args
var count:=60
var seconds:=0.
var preset:=3
var output:=OS.get_environment("ALDER_TEST_DIR")
var misses:=0

func _initialize():
	root.unfocusable=true
	call_deferred("run")

func frame():
	await process_frame
	if not RenderingServer.is_render_loop_enabled():RenderingServer.force_draw(presented)

func run():
	for arg in args:
		if arg.begins_with("--quality="):preset=int(arg.get_slice("=",1))
		if arg.begins_with("--frames="):count=int(arg.get_slice("=",1))
		if arg.begins_with("--seconds="):seconds=float(arg.get_slice("=",1))
	if not output.is_absolute_path() or DisplayServer.get_name()=="headless" or count<1 or (presented and (diagnose or capture or "--vegetation" in args)):
		push_error("Use ALDER_TEST_DIR and a graphical renderer. Present gameplay separately.")
		quit(1)
		return
	if ("--circuit" in args and not presented) or ("--enforce" in args and (capture or diagnose or "--vegetation" in args)):
		push_error("Use --present for the circuit. Only enforce timed routes.")
		quit(1)
		return
	var state=root.get_node("GameState")
	if preset<0 or preset>=state.QUALITY.size() or seconds<0. or state.directory!=output or not DirAccess.get_files_at(output).is_empty():
		push_error("Use a valid quality index and a fresh editor test directory")
		quit(1)
		return
	state.quality=preset
	if presented:
		if not state.create_new_game("Renderer test",0):
			push_error("Use a fresh ALDER_TEST_DIR for the presented route")
			quit(1)
			return
		# On macOS the project may still be entering fullscreen at startup.
		await create_timer(1.).timeout
		if root.mode!=Window.MODE_WINDOWED:
			root.mode=Window.MODE_WINDOWED
			await create_timer(.85).timeout
		root.size=Vector2i(1920,1080)
		await process_frame
		view=root
	else:
		var surface:=SubViewport.new()
		surface.size=Vector2i(1920,1080)
		surface.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(surface)
		view=surface
	var start:=Time.get_ticks_usec()
	game=load("res://sandbox.tscn").instantiate()
	if "--baked" in args and ResourceLoader.exists("res://baked/scenery.res"):
		game.loaded_scenery=ResourceLoader.load("res://baked/scenery.res","",ResourceLoader.CACHE_MODE_IGNORE)
	game.report_loading=func(_percent,_stage):pass
	game.process_mode=Node.PROCESS_MODE_DISABLED
	view.add_child(game)
	while game.report_loading.is_valid():await frame()
	game.set_process_unhandled_input(false)
	game.process_mode=Node.PROCESS_MODE_INHERIT
	if presented:game.inspecting=false
	print("ROUTE ",state.QUALITY[preset]," presented=",presented," size=",view.size," scale=",view.scaling_3d_scale," AA=",view.use_taa,"/",view.screen_space_aa," method=",view.scaling_3d_mode," load_ms=",(Time.get_ticks_usec()-start)/1000," automatic=",RenderingServer.is_render_loop_enabled()," hybrid=",game.sky.hybrid)
	if view.size!=Vector2i(1920,1080):
		push_error("Expected 1920x1080")
		quit(1)
		return
	for i in 12:await frame()
	if capture and "--rail-views" in args:
		await rail_views()
	elif "--circuit" in args:
		var train=game.sandbox.train
		game.driving=false
		train.board()
		train.set_view(false)
		train.look=.28
		train.pitch=-.14
		for i in 24:await frame()
		await sample("circuit",seconds if seconds>0. else train.route.length/train.CRUISE_SPEED)
	elif "--compare-view" in args:
		await compare_view()
	elif "--compare-cover" in args:
		await compare_cover()
	elif "--vegetation" in args:
		await vegetation()
	elif diagnose:
		await diagnostic()
	else:
		var sites:=["quay","forest","crossing","rail","coast"]
		if "--reverse" in args:sites.reverse()
		for site in sites:
			pose(site)
			for i in 24:await frame()
			if capture:
				var path:=output.path_join(site+".png")
				if view.get_texture().get_image().save_png(path)!=OK:quit(1);return
			else:
				await sample(site,seconds/sites.size())
	game.inspecting=true
	game.queue_free()
	await process_frame
	if view!=root:view.queue_free()
	await create_timer(.2).timeout
	if not capture:print("Route misses ",misses)
	quit(2 if "--enforce" in args and misses else 0)

func pose(site:String):
	game.driving=site=="crossing"
	game.here=Vector2(6.,-114.) if game.driving else Vector2(-19.,142.)
	game.yaw=-PI/2. if game.driving else PI/2.
	game.walker=Vector2(-19.,191.)
	game.view_yaw=0.
	game.pitch=-.115
	match site:
		"forest":
			game.walker=Vector2(-65.,83.6)
			game.view_yaw=1.42
			game.pitch=-.27
		"crossing":game.view_yaw=-1.49
		"rail","coast":
			game.walker=Vector2(-29.,177.)
			game.view_yaw=.94 if site=="rail" else -2.23
	game.align_car(1.)
	game.update_camera(1.)

func rail_views():
	# Keep the chase camera clear of the parked wagons. Use the same lens,
	# shoulder offset, character pose and weather as normal gameplay.
	game.sandbox.intro=0.
	game.driving=false
	var foot=game.sandbox.foot_view
	var route=game.land.railway
	var point:Vector3=route.point(-27.)
	game.walker=Vector2(point.x,point.z)
	var front:Vector3=route.frame(-27.).basis.z
	var along:=atan2(-front.x,-front.z)
	for label in ["inland","seaward","portrait"]:
		game.view_yaw=along+PI if label=="seaward" else along
		foot.facing=along if label=="inland" else along+PI
		game.pitch=-.108
		game.update_camera(1.)
		for i in 32:await frame()
		if not foot.actor.is_visible_in_tree() or view.get_texture().get_image().save_png(output.path_join(label+".png"))!=OK:
			push_error("Unable to capture the survivor at "+label)
			quit(1)
			return

func sample(site:String,duration:=0.):
	var costs:=PackedFloat64Array()
	var scales:={}
	var drawn:=Engine.get_frames_drawn()
	var valid_size:=true
	var yaw:float=game.view_yaw
	var start:=Time.get_ticks_usec()
	var last:=start
	var elapsed:=0.
	var pipelines:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
	while (elapsed<duration if duration>0. else costs.size()<count):
		if site=="circuit":
			# Drive camera position by elapsed distance so repeat visits reach
			# the same bends even when the simulation has dropped physics ticks.
			var train=game.sandbox.train
			train.distance=train.route.length*elapsed/duration
			train.speed=minf(train.TOP_SPEED,train.route.length/duration)
			train.look=.28+.72*sin(elapsed*.26)
		elif duration>0.:
			game.view_yaw=yaw+sin(elapsed*.84)*1.35
			if site=="rail":
				var point:Vector3=game.land.railway.point(-30.-8.*sin(elapsed*.32))
				game.walker=Vector2(point.x,point.z)
		else:game.view_yaw=yaw+.24*costs.size()/count
		await frame()
		var now:=Time.get_ticks_usec()
		costs.append((now-last)*.001)
		last=now
		elapsed=(now-start)*.000001
		var height:=roundi(view.scaling_3d_scale*1080.)
		scales[height]=scales.get(height,0)+1
		valid_size=valid_size and view.size==Vector2i(1920,1080)
	if not valid_size or Engine.get_frames_drawn()-drawn<costs.size():
		push_error("Window size changed or frames skipped during "+site)
		quit(1)
		return
	var fps:=costs.size()/elapsed
	costs.sort()
	var ok:=costs.bsearch(16.67)
	var passed:=fps>=60. and ok*100>=costs.size()*99
	if not passed:misses+=1
	var draws:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)-pipelines
	print("RESULT %s n=%d fps=%.2f p95=%.2f p99=%.2f max=%.2f under=%.3f%% pass=%s draws_compiled=%d heights="%[site,costs.size(),fps,costs[ceili(.95*costs.size())-1],costs[ceili(.99*costs.size())-1],costs[-1],100.*ok/costs.size(),passed,draws],scales)
	game.view_yaw=yaw

# Hold the scene and camera fixed for paired render timings. The control
# keeps the old distance filter and tree-body masks. Both use the same
# materials, shadow casters and resolution. Uploads are outside the timer.
func compare_view():
	var forest=game.forest
	var camera:Camera3D=game.camera
	var terrain:OccluderInstance3D
	for node in game.get_children():
		if node is OccluderInstance3D:terrain=node
	if not forest.clip_cover or not terrain or game.sky.lake or "--legacy-occluder" in args:
		push_error("Use the native renderer with default visibility settings")
		quit(1)
		return
	var coarse=game.land.coarse_occluder()
	coarse.visible=false
	game.add_child(coarse)
	var sheets:=[]
	for node in game.sky.get_children():
		if node is MeshInstance3D and node.material_override==game.sky.water:sheets.append(node)
	var whole:=MeshInstance3D.new()
	whole.mesh=preload("res://scripts/scenery_cache.gd").river_grid(true)
	whole.material_override=game.sky.water
	whole.position=Vector3(12,0,-10)
	whole.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	whole.visible=false
	game.sky.add_child(whole)
	for site in ["forest","rail","quay"]:
		pose(site)
		for i in 24:await frame()
		var eye:=camera.global_position
		game.process_mode=Node.PROCESS_MODE_DISABLED
		forest.stream_dirty=true
		forest.stream(eye,camera)
		while not forest.pending.is_empty():forest.stream(eye,camera)
		var planes:=camera.get_frustum()
		var empty:Array[Plane]=[]
		var detail:=[]
		for batch in forest.tree_batches:
			# Ivy, fine tips, snags and pebbles have one fixed fade end.
			if batch.exit.x==batch.exit.y and batch.mask>=0:detail.append(batch)
		for clip in [true,false,false,true]:
			terrain.visible=clip
			coarse.visible=not clip
			whole.visible=not clip
			for sheet in sheets:sheet.visible=clip
			for batch in detail:
				if clip:forest._submit_trees(batch,batch.mask)
				else:
					batch.mesh.buffer=forest.ground_cover.pack_items(batch.items)
					batch.mesh.visible_instance_count=-1
			forest.ground_cover.set_view(eye,planes if clip else empty,forest.TREE_STEP)
			forest.cover_dirty=true
			forest.stream(eye,camera)
			for i in 8:await frame()
			var submitted:=0
			for patch in forest.indexed_patches:
				if patch.node:submitted+=patch.node.multimesh.visible_instance_count
			var start:=Time.get_ticks_usec()
			for i in count:await frame()
			var cost:float=float(Time.get_ticks_usec()-start)/1000./count
			print("VIEW %s clip=%s n=%d ms=%.3f instances=%d primitives=%d"%[site,clip,count,cost,submitted,
				view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
		forest.stream_dirty=true
		game.process_mode=Node.PROCESS_MODE_INHERIT

func compare_cover():
	var forest=game.forest
	var native=forest.ground_cover
	if not native:
		push_error("Native ground cover required for comparison")
		quit(1)
		return
	# Use one scene, the same resident patches and the same camera sweep.
	# Alternate order to expose drift in clock speed between runs.
	for site in ["forest","rail"]:
		pose(site)
		for i in 24:await frame()
		while not forest.pending.is_empty():await frame()
		for compact in [true,false,false,true]:
			var live:=[]
			for patch in forest.indexed_patches:
				if patch.node and (forest.clip_cover or patch.fade_end.x>0.):
					live.append(patch)
					forest._retire(patch)
			forest.ground_cover=native if compact else null
			for patch in live:forest._show_patch(patch)
			forest.stream(game.camera.global_position,game.camera)
			for i in 12:await frame()
			await sample(site+("_compact" if compact else "_whole"))
			print("3D primitives ",view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))

func diagnostic():
	pose("forest")
	for i in 32:await frame()
	# Do not call weather() when toggling SDFGI. The ambient multiplier and
	# existing canopy lights must remain identical in the paired samples.
	var sky=game.sky
	var env:Environment=sky.env
	var switches:=[ [env,"sdfgi_enabled"],[env,"ssr_enabled"],[env,"ssao_enabled"],
		[env,"volumetric_fog_enabled"],[env,"glow_enabled"],[sky.sun,"shadow_enabled"],[sky.finish,"visible"],[game.forest,"visible"] ]
	switches.append([game.get_node("Moraine"),"visible"])
	switches.append([game.sandbox.train.track,"visible"])
	switches.append([game.sandbox,"visible"])
	switches.append([game.hud,"visible"])
	for entry in switches:
		if not entry[0].get(entry[1]):continue
		for enabled in [true,false]:
			entry[0].set(entry[1],enabled)
			for i in 16:await frame()
			var label:String=entry[1] if entry[1]!="visible" else str(entry[0].get_path())
			await sample(label+("_on" if enabled else "_off"))
		entry[0].set(entry[1],true)

func vegetation():
	pose("forest")
	for i in 30:await frame()
	var sets:={}
	var forest=game.forest
	for patch in forest.indexed_patches:
		if patch.node:
			var key:String=patch.kind if patch.kind in ["grass","meadow","scree","heath"] else "understory"
			sets.get_or_add(key,[]).append(patch.node)
	var trees:={}
	for batch in forest.tree_batches:trees[batch.mesh]=true
	for node in forest.get_children():
		if node is MultiMeshInstance3D:
			if trees.has(node.multimesh):
				sets.get_or_add("near_trees",[]).append(node)
			elif node.multimesh.use_custom_data:
				sets.get_or_add("crowns",[]).append(node)
	sets.leaves=[forest.leaf_solver,forest.foliage_detail,forest.climbers]
	for key in sets:
		for enabled in [true,false]:
			for node in sets[key]:
				if is_instance_valid(node):node.visible=enabled
			for i in 8:await frame()
			await sample(key+("_on" if enabled else "_off"))
		for node in sets[key]:
			if is_instance_valid(node):node.visible=true
