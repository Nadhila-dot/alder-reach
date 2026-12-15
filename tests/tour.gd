extends SceneTree
# Run with --fixed-fps 24 and ALDER_MOVIE set to an empty output directory.
# Use input and the regular chase and walking controllers for motion captures.
const DT=1./24.
var game
var view:=SubViewport.new()
var index:=0
var directory:=OS.get_environment("ALDER_MOVIE")
var forest_tour:="--forest" in OS.get_cmdline_user_args()
var manual:="--manual" in OS.get_cmdline_user_args()

func _initialize():
	root.unfocusable=true
	call_deferred("run")

func key(code:Key,pressed:bool):
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func run():
	if directory.is_empty() or not DirAccess.dir_exists_absolute(directory):
		push_error("Set ALDER_MOVIE to the output directory")
		quit(1)
		return
	view.size=Vector2i(1920,1080) if forest_tour else Vector2i(1280,720)
	view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	game=load("res://valley.tscn").instantiate()
	view.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.set_process_unhandled_input(false)
	if forest_tour:
		await forest_route()
		print("Captured ",index," frames")
		view.queue_free()
		await process_frame
		quit()
		return
	# Orbit out of the low crown and ease into the usual driving angle.
	game.view_yaw=-.98
	game.pitch=-.47
	game.update_camera(1.)
	for j in 18:await process_frame
	for i in 60:
		var t:=smoothstep(.08,1.,i/59.)
		game.view_yaw=lerpf(-.98,-.2137,t)
		game.pitch=lerpf(-.47,-.213,t)
		game.update_camera(DT)
		await save_frame()
	for i in 76:
		if i==12:key(KEY_W,true)
		game._physics_process(DT)
		game.update_camera(DT)
		await save_frame()
	key(KEY_W,false)
	print("Driving endpoint ",game.here," speed ",game.speed)
	game.speed=0.
	game.switch_mode()
	if game.driving:
		push_error("Driver could not get out")
		quit(1)
		return
	game.hud.visible=false
	await shot(Vector2(-55.3,43),.05,-.48,-.087,66,18)
	await shot(Vector2(-60.8,15.9),.60,.93,.19,72,20,.586)
	await shot(Vector2(-66.5,71),.88,.542,.009,64,0)
	await shot(Vector2(-147.,-4.),.295,.25,-.024,58,58)
	await shot(Vector2(-64.,94.),1.054,.555,.48,66,22,.71)
	await shot(Vector2(14.,-114.),-PI/2,-PI/2,-.079,83,83)
	await shot(game.land.SHELF_END,2.94,3.26,.048,72,0)
	print("Captured ",index," frames")
	view.queue_free()
	await create_timer(.35).timeout
	await process_frame
	quit()

func shot(start:Vector2,left:float,right:float,pitch:float,count:int,steps:int,look_up:=0.):
	game.walker=start
	game.pitch=pitch
	game.view_yaw=left
	game.walking_speed=0.
	game.update_camera(DT)
	for j in 14:await draw_frame()
	if steps:key(KEY_W,true)
	for i in count:
		if i<steps and not Input.is_physical_key_pressed(KEY_W):key(KEY_W,true)
		if i==steps:key(KEY_W,false)
		var t:=smoothstep(-.04,1.06,i/float(count))
		game.view_yaw=lerpf(left,right,t)
		if look_up!=0.:game.pitch=lerpf(pitch,look_up,t)
		game._physics_process(DT)
		game.update_camera(DT)
		await save_frame()
	key(KEY_W,false)
	print("Walking ",start," → ",game.walker)

func forest_route():
	# The same three locations as the comparison gallery. Leave the regular
	# camera, physics, streaming and wind in control between cuts.
	game.sky.weather(1)
	for i in 24:await draw_frame()
	for i in 72:
		key(KEY_W,true)
		game._physics_process(DT)
		game.update_camera(DT)
		await save_frame()
	key(KEY_W,false)
	print("Lakeside drive ",game.here)
	game.speed=0.
	game.driving=false
	game.hud.visible=false
	game.sky.weather(0)
	await shot(Vector2(-15.,-113.15),-1.432,-1.545,.097,132,122)
	game.driving=true
	game.here=Vector2(-18.,-114.)
	game.hud.visible=true
	game.yaw=-PI*.5
	game.view_yaw=-1.49
	game.pitch=-.165
	game.align_car(1.)
	game.update_camera(1.)
	for i in 24:await draw_frame()
	for i in 96:
		key(KEY_W,i<78)
		game._physics_process(DT)
		game.update_camera(DT)
		await save_frame()
	print("Bridge drive ",game.here)

func draw_frame():
	await process_frame
	if manual:RenderingServer.force_draw(false,DT)
	else:await RenderingServer.frame_post_draw

func save_frame():
	await draw_frame()
	var err:=view.get_texture().get_image().save_jpg(directory.path_join("shot%04d.jpg"%index),.954)
	if err!=OK:
		push_error(error_string(err))
		quit(1)
	index+=1
