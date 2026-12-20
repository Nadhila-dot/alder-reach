extends SceneTree
# Matched, fixed-step sandbox camera. Timings use a separate warm-up per run.
const Returnee=preload("res://scripts/characters/returnee.gd")
const DT:=1./60.
const N:=120
const BLOCK:=15
const PREROLL:=24

class Take:
	var label:String
	var first:int
	var count:int
	var hair:bool
	var cpu:Array[int]=[]
	var gpu:Array[float]=[]
	var tris:=0
	var draws:=0
	var wall_us:=0

	func _init(name_:String,index:int,n:int,enable:bool):
		label=name_
		first=index
		count=n
		hair=enable

	func median()->float:
		var ordered:=gpu.duplicate()
		ordered.sort()
		return (ordered[N/2-1]+ordered[N/2])*.5

	func report():
		cpu.sort()
		print(label," actors ",count," hair ",hair," P95 pose us ",cpu[ceili(.95*N)-1],
			" GPU median ms ",str(median()) if median()>0. else "unavailable",
			" primitives ",tris/float(N)," draws ",draws/float(N),
			" wall ms ",wall_us/(1000.*N)," fps ",1e6*N/maxi(1,wall_us))

var view:=SubViewport.new()
var actors:Array[Returnee]=[]
var game
var camera:Camera3D
var anchor:Vector3
var placements:=[Vector3.ZERO,Vector3(-.94,0,-.42),Vector3(.92,0,-.52),Vector3(1.53,0,-1.2)]
var folder:=OS.get_environment("ALDER_TEST_DIR")

func _initialize():
	root.unfocusable=true
	call_deferred("run")

func run():
	if not folder.is_absolute_path() or not DirAccess.get_files_at(folder).is_empty() or DisplayServer.get_name()=="headless" or root.get_node("GameState").directory!=folder:
		push_error("Use a new absolute ALDER_TEST_DIR and a windowed renderer")
		quit(1)
		return
	view.size=Vector2i(1440,810)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	game=load("res://sandbox.tscn").instantiate()
	view.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.hud.hide()
	# Keep the scene silent and let the mixer release looping streams
	# during the preroll, well before the fixed-step test tears down.
	for type in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for voice in game.find_children("*",type,true,false):voice.stop()
	var island=game.sandbox
	island.intro=0.
	island.weather=1
	island.light_cycle()
	camera=game.camera
	actors.append(island.foot_view.actor)
	anchor=actors[0].global_position+Vector3.RIGHT*.97
	anchor.y=game.ground_at(Vector2(anchor.x,anchor.z))
	for i in range(1,4):
		var a:=Returnee.new()
		a.model=Returnee.ROWAN if i%2 else Returnee.BASE
		view.add_child(a)
		a.floor_sample=game.ground_at
		actors.append(a)
	view.scaling_3d_scale=1.
	print("Profile ",RenderingServer.get_video_adapter_name()," ",view.size," scale ",view.scaling_3d_scale)
	var rid:=view.get_viewport_rid()
	# An obscured test window can skip rendering for hundreds of ticks.
	# Drive one complete render per pose even if the editor covers the window.
	RenderingServer.render_loop_enabled=false
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var samples:=FileAccess.open(folder.path_join("samples.csv"),FileAccess.WRITE)
	samples.store_line("model,actors,hair,frame,pose_us,gpu_ms,primitives,draws,wall_us")
	var pose:=Take.new("isolated",0,4,true)
	for first in range(0,N,BLOCK):
		await capture(pose,first,null)
	var timings:=FileAccess.open(folder.path_join("pose.csv"),FileAccess.WRITE)
	timings.store_line("four_actors_us")
	for v in pose.cpu:timings.store_line(str(v))
	timings.close()
	pose.cpu.sort()
	print("Four actors without rendering, pose P95 us ",pose.cpu[ceili(.95*N)-1])
	var cases:Array[Take]=[Take.new("none",0,0,false),Take.new("finch",0,1,false),
		Take.new("finch",0,1,true),Take.new("rowan",1,1,false),
		Take.new("rowan",1,1,true),Take.new("both",0,4,true)]
	# Alternate AB/BA order. Match camera position, animation phase and
	# warm-up on each block so sustained-load drift affects both controls.
	var order:=cases.duplicate()
	for first in range(0,N,BLOCK):
		for run_case in order:
			await capture(run_case,first,samples)
		order.reverse()
	var valid:=true
	for run_case in cases:
		run_case.report()
		if run_case.tris==0 or (run_case.count>0 and run_case.tris<=cases[0].tris):
			push_error("No visible actor contribution on the matched route")
			valid=false
	for id in [2,4]:
		var off:=cases[id-1]
		var on:=cases[id]
		if on.tris<=off.tris:
			push_error("Hair did not render for "+on.label)
			valid=false
		if off.median()>0. and on.median()>0.:
			var delta:Array[float]=[]
			for frame in N:delta.append(on.gpu[frame]-off.gpu[frame])
			delta.sort()
			print(on.label," median paired hair delta (ms) ",.5*(delta[N/2-1]+delta[N/2]))
	samples.close()
	print("All assets loaded. Process static bytes ",OS.get_static_memory_usage(),
		" Video bytes ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
		" Texture bytes ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED))
	RenderingServer.viewport_set_measure_render_time(rid,false)
	for i in 4:
		actors[i].suspend()
		actors[i].visible=i<2
		# The last timing block ends with the hair-off control. Restore
		# the complete models and the same expression for each exposure.
		actors[i].hair_enabled=true
		actors[i].detail_level=-1
		actors[i].global_position=anchor+Vector3.RIGHT*(.32-.64*i)
	camera.fov=29.
	game.camera.current=true
	camera.global_position=anchor+Vector3(0.,1.54,-1.71)
	camera.look_at(anchor+Vector3.UP*1.45)
	for mode in ["sun","overcast","torch","night"]:
		for i in 2:
			actors[i].suspend()
			actors[i].blink_in=2.5
			actors[i].clock=0.
			actors[i].phase=0.
		island.weather=2 if mode=="overcast" else 1
		island.clock=island.DUSK+10. if mode in ["night","torch"] else 0.
		island.light_cycle()
		island.torch.visible=mode=="torch"
		for frame in 18:
			for i in 2:
				actors[i].animate(DT,Vector3.ZERO,(1.-2*i)*.32,Vector2.ZERO,false,0.)
			await process_frame
			RenderingServer.force_draw(false,DT)
		view.get_texture().get_image().save_jpg(folder.path_join(mode+".jpg"),.97)
	actors.clear()
	view.queue_free()
	await process_frame
	RenderingServer.render_loop_enabled=true
	# --fixed-fps can advance four empty frames in less than a mixer tick.
	var deadline:=Time.get_ticks_msec()+240
	while Time.get_ticks_msec()<deadline:
		OS.delay_msec(5)
		await process_frame
	print("Character profile complete, files in ",folder)
	quit(0 if valid else 1)


func capture(run_case:Take,begin:int,samples:FileAccess):
	var first:=run_case.first
	var count:=run_case.count
	var label:=run_case.label
	var rid:=view.get_viewport_rid()
	for i in actors.size():
		var a:=actors[i]
		a.suspend()
		a.visible=i>=first and i<count+first
		a.hair_enabled=run_case.hair
		a.detail_level=-1
		a.phase=fposmod((i-first)*.17+begin*DT*1.875/1.87,1.)
		a.clock=begin*DT
		a.blink_id=0
		a.blink_in=1.+(i-first)*.34-begin*DT
	for frame in range(begin-PREROLL,begin+BLOCK):
		var tick:=Time.get_ticks_usec()
		var t:=float(frame)/N
		var feet:=anchor+Vector3.FORWARD*t*N*DT*1.875
		feet.y=game.ground_at(Vector2(feet.x,feet.z))
		var centre:=feet+Vector3.UP*1.13
		camera.fov=49.
		camera.global_position=centre+Vector3(.52*sin(t*TAU),.47,2.79)
		camera.look_at(centre)
		for j in count:
			var i:int=j+first
			var p:Vector3=feet+placements[j]
			p.y=game.ground_at(Vector2(p.x,p.z))
			actors[i].global_position=p
		var start:=Time.get_ticks_usec()
		for i in count:
			actors[i+first].animate(DT,Vector3.FORWARD*1.875,0.,Vector2(.4*sin(t*TAU),0.),false,0.)
		var elapsed:=Time.get_ticks_usec()-start
		if samples==null:
			if frame>=begin:run_case.cpu.append(elapsed)
			continue
		await process_frame
		RenderingServer.force_draw(false,DT)
		if frame<begin:continue
		run_case.cpu.append(elapsed)
		var ms:=RenderingServer.viewport_get_measured_render_time_gpu(rid)
		run_case.gpu.append(ms)
		var primitives:=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		var calls:=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		run_case.tris+=primitives
		run_case.draws+=calls
		var wall:=Time.get_ticks_usec()-tick
		run_case.wall_us+=wall
		samples.store_line("%s,%d,%s,%d,%d,%.5f,%d,%d,%d"%[label,count,run_case.hair,frame,elapsed,ms,primitives,calls,wall])
		if frame==N-1:view.get_texture().get_image().save_jpg(folder.path_join("route-%s-%s.jpg"%[label,run_case.hair]),.97)
