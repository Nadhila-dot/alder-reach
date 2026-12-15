extends Node3D
const Land=preload("res://scripts/land.gd")
const Forest=preload("res://scripts/forest.gd")
const Atmosphere=preload("res://scripts/atmosphere.gd")
const Crossing=preload("res://scripts/crossing.gd")
const Wagon=preload("res://scripts/wagon.gd")
const Hud=preload("res://scripts/hud.gd")
const SPAWN=Vector2(-61,95)
var sound:=preload("res://scripts/soundscape.gd").new()
var sky:=Atmosphere.new()
var economy:=false
var land:Land
var forest:=Forest.new()
var camera:=Camera3D.new()
var lens:=CameraAttributesPractical.new()
var car:=Wagon.new()
var hud:=Hud.new()
var driving:=true
var here:=SPAWN
var walker:=Vector2.ZERO
var yaw:=0.
var speed:=0.
var steer:=0.
var view_yaw:=-.2137
var pitch:=-.213
var orbit_delay:=0.
var stride:=0.
var walking_speed:=0.
var zoom:=8.48
var canopy_reach:=11.
var paused:=false
var inspecting:=false
signal world_ready
var report_loading:Callable
var loaded_land:Resource
var session
var adaptive:="--adaptive" in OS.get_cmdline_user_args()
var low_spec:="--low-spec" in OS.get_cmdline_user_args()
var pressure:=0.
var headroom:=0.
var resolution_step:=2
const HEIGHTS:=[612,720,810,900,1080]
var autosave:=0.

func _ready():
	var start:=Time.get_ticks_msec()
	inspecting=OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("--quit-after")
	var cache:Resource=loaded_land
	if report_loading.is_valid():
		session=get_node("/root/GameState")
		session.restore(self)
		adaptive=session.quality==0
		low_spec=low_spec or session.quality==session.LOW_SPEC
		sky.indirect=session.quality==3 and not low_spec
	if sky.compatibility and DisplayServer.get_name()!="headless":
		low_spec=true
		adaptive=false
	if adaptive:resolution_step=1
	economy=low_spec or "--economy" in OS.get_cmdline_user_args() or (session!=null and session.quality==2)
	sky.low_spec=low_spec
	forest.low_spec=low_spec
	RenderingServer.global_shader_parameter_set("low_spec",low_spec)
	if DisplayServer.get_name()!="headless":
		RenderingServer.directional_shadow_atlas_set_size(1024 if low_spec else 2048,true)
		get_viewport().size_changed.connect(_scale_scene)
		_scale_scene()
	const BAKED="res://baked/valley.res"
	if not cache and (not OS.has_feature("editor") or "--baked" in OS.get_cmdline_user_args()) and ResourceLoader.exists(BAKED):
		cache=ResourceLoader.load(BAKED)
	land=Land.new(cache)
	add_child(sky)
	var crossing:=Crossing.new()
	add_child(crossing)
	crossing.build(land)
	if report_loading.is_valid():
		report_loading.call(55, "Growing the forest")
		await RenderingServer.frame_post_draw
	add_child(forest)
	forest.build(land,cache)
	if report_loading.is_valid():
		report_loading.call(78, "Laying the trail")
		await RenderingServer.frame_post_draw
	add_child(land.make_ground(cache,low_spec))
	if DisplayServer.get_name()!="headless" and "--no-occlusion" not in OS.get_cmdline_user_args():
		get_viewport().use_occlusion_culling=true
		add_child(land.occluder())
	loaded_land=null
	var bull:=preload("res://scripts/stag.gd").new()
	add_child(bull)
	bull.build(land)
	add_child(car)
	add_child(sound)
	camera.far=1490
	camera.near=.074
	camera.fov=62.
	camera.attributes=lens
	add_child(camera)
	add_child(hud)
	hud.setup(self,cache)
	align_car(1.)
	if session:
		report_loading.call(94, "Preparing the 4×4")
		await RenderingServer.frame_post_draw
	update_camera(1.)
	if session:
		sky.weather(session.weather)
		await RenderingServer.frame_post_draw
		report_loading=Callable()
		world_ready.emit()
	if not inspecting and DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	print("Alder Reach ready in ",Time.get_ticks_msec()-start," ms")

# Scale 3D alone. The map, menus and text always use the output resolution.
func _scale_scene():
	var viewport:=get_viewport()
	var pixels:Vector2i=viewport.size
	var step:=resolution_step
	if low_spec:step=0
	elif economy:step=1
	elif sky.indirect:step=4
	var budget:float=HEIGHTS[step]*HEIGHTS[step]*16./9.
	var scale_3d:=minf(1.,sqrt(budget/maxi(1,pixels.x*pixels.y)))
	if not is_equal_approx(viewport.scaling_3d_scale,scale_3d):
		viewport.scaling_3d_scale=scale_3d
	if sky.forward_plus:
		viewport.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR if scale_3d<.89 and not low_spec else Viewport.SCALING_3D_MODE_BILINEAR
		viewport.fsr_sharpness=.61

func _exit_tree():
	if is_inside_tree() and DisplayServer.get_name()!="headless":
		if get_viewport().size_changed.is_connected(_scale_scene):get_viewport().size_changed.disconnect(_scale_scene)
		get_viewport().scaling_3d_scale=1.
		if sky.forward_plus:get_viewport().scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
	if session and not report_loading.is_valid() and not inspecting:session.checkpoint(self)

func forward(angle:float) -> Vector2:
	return Vector2(-sin(angle),-cos(angle))

func _unhandled_input(event:InputEvent):
	if inspecting:return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				_pause(not paused)
			KEY_H:
				hud.visible=not hud.visible
			KEY_M:
				hud.visible=true
				hud.large=not hud.large
			KEY_F:
				if not paused: switch_mode()
			KEY_R:
				if not paused: recover()
			KEY_BACKSPACE:
				if paused and session:
					if session.checkpoint(self):
						session=null
						get_tree().call_deferred("change_scene_to_file","res://main_menu.tscn")
					else:hud.notice("Save failed")
			KEY_F3:
				if session:
					session.weather=(session.weather+1)%4
					sky.weather(session.weather)
					hud.notice(session.WEATHER[session.weather])
					session.save_settings()
			KEY_F2:
				adaptive=false
				resolution_step=2
				pressure=0.
				headroom=0.
				set_economy(not economy)
				if low_spec:hud.notice("Low spec" if economy else "Low spec + effects")
				else:hud.notice("Performance" if economy else ("Cinematic" if sky.indirect else "Full detail"))
			KEY_Q:
				if paused:
					if session:session.quit_game()
					else:get_tree().quit()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT:_pause(false)
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=maxf(5.6,zoom-.48)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(10.,zoom+.48)
	if paused:return
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		view_yaw-=event.relative.x*.0032
		pitch=clampf(pitch-event.relative.y*.0027,-1.15,.37 if driving else 1.36)
		orbit_delay=1.25

func set_economy(value:bool):
	economy=value
	_scale_scene()
	update_camera(0.)

func _pause(value:bool):
	if session and value and not paused:
		var photo:=get_viewport().get_texture().get_image()
		photo.resize(640,360,Image.INTERPOLATE_BILINEAR)
		photo.save_jpg(session.path(session.slot)+".jpg",.88)
	paused=value
	sound.mute(value)
	if paused:hud.visible=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED

func switch_mode():
	if driving:
		if absf(speed)>1.8:
			hud.notice("Stop to step out")
			return
		var dir:=forward(yaw)
		for side in [-1.,1.,0.]:
			for along in [0.,-1.,1.,-2.94,2.94]:
				if side==0 and absf(along)<2.5:continue
				var p:Vector2=here+dir.orthogonal()*side*1.78+dir*along
				if can_walk(p) and absf(land.height(p)-car.position.y)<1.1:
					walker=p
					driving=false
					speed=0.
					steer=0.
					car.animate(0.,0.,false,false,.1)
					pitch=-.095
					view_yaw=yaw
					return
		hud.notice("Move to level ground")
	elif walker.distance_to(here)<3.9:
		driving=true
		view_yaw=yaw
		pitch=-.213
	else:
		hud.notice("Move closer to the 4×4")

func recover():
	var nearest:=INF
	var actor:=here if driving else walker
	for trail in land.trails:
		for i in trail.size()-1:
			var p:=Vector2(trail[i].x,trail[i].z)
			var d:=p.distance_squared_to(actor)
			if d<nearest:
				nearest=d
				here=p
				var direction:=trail[i+1]-trail[i]
				yaw=atan2(-direction.x,-direction.z)
	driving=true
	speed=0.
	steer=0.
	view_yaw=yaw
	pitch=-.213
	orbit_delay=0.
	align_car(1.)
	update_camera(1.)

func _physics_process(dt:float):
	if paused:return
	if driving:
		_drive(dt)
		align_car(dt)
	else:_walk(dt)

func _process(dt:float):
	if paused:return
	if session:
		autosave+=dt
		if autosave>=60.:
			autosave=0.
			if not session.checkpoint(self):hud.notice("Save failed")
	if not inspecting and not economy and not sky.indirect:
		_track_frame_time(dt)
	sound.update(self,dt)
	update_camera(dt)

# Limit resolution changes to sustained misses. Leave the forest and its
# shadow volumes untouched when the load changes on a turn or at a clearing.
func _track_frame_time(dt:float):
	var sample:=minf(dt,.066)
	pressure=maxf(0.,pressure+sample*(1. if dt>1./28. else -1.5))
	headroom=maxf(0.,headroom+sample*(1. if dt<1./41. else -2.))
	if pressure<1.6 and headroom<6.:return
	var floor_step:=0 if adaptive else 1
	var next:=clampi(resolution_step+(-1 if pressure>=1.6 else 1),floor_step,4)
	pressure=0.
	headroom=0.
	if next!=resolution_step:
		resolution_step=next
		_scale_scene()

func key(a:Key,b:Key) -> float:
	return 1. if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.

func _drive(dt:float):
	var power:=key(KEY_W,KEY_UP)-key(KEY_S,KEY_DOWN)
	var turn:=key(KEY_D,KEY_RIGHT)-key(KEY_A,KEY_LEFT)
	var brake:=Input.is_physical_key_pressed(KEY_SPACE)
	var offroad:=smoothstep(2.95,5.5,land.road(here))
	var stopping:=power*speed<0
	var limit:=lerpf(25.,9.,offroad) if power>=0 else 7.
	steer=move_toward(steer,turn,dt*(4.8 if turn==0 else 3.4))
	var traction:=16. if stopping else 7.65
	if power==0:traction=lerpf(3.44,6.04,offroad)
	if brake:
		speed=move_toward(speed,0.,dt*19.)
	else:
		speed=move_toward(speed,power*limit,dt*traction)
	var next_yaw:=yaw-steer*dt*clampf(speed*.29,-1.42,1.42)*(1.0-.017*absf(speed))
	var dest:=here+forward(next_yaw)*speed*dt
	if can_drive(dest,next_yaw):
		here=dest
		yaw=next_yaw
	elif can_drive(dest,yaw):
		here=dest
	else:
		speed=0.
	car.animate(speed,steer,brake or stopping,not Land.BRIDGE.has_point(here),dt)

func can_drive(p:Vector2,angle:float) -> bool:
	if absf(p.x)>Land.LIMIT or absf(p.y)>Land.LIMIT:return false
	var center:=land.height(p)
	if center<.14 or absf(center-land.height(here))>.52:return false
	for l in [-1.22,0.,1.22]:
		var q:Vector2=p+forward(angle)*l
		var h:=land.height(q)
		if h<.12 or absf(h-center)>.86 or not land.clear(q,1.0,h+.15):return false
	return true

func align_car(dt:float):
	var nose:=forward(yaw)
	var right:=Vector2(-nose.y,nose.x)
	var a:=land.height(here+nose*Wagon.AXLE-right*Wagon.TRACK)
	var b:=land.height(here+nose*Wagon.AXLE+right*Wagon.TRACK)
	var c:=land.height(here-nose*Wagon.AXLE-right*Wagon.TRACK)
	var d:=land.height(here-nose*Wagon.AXLE+right*Wagon.TRACK)
	var grade:=atan((a+b-c-d)/(4*Wagon.AXLE))
	var lean:=atan((b+d-a-c)/(4*Wagon.TRACK))
	var t:=1.-exp(-17.*dt)
	car.position=Vector3(here.x,lerpf(car.position.y,(a+b+c+d)*.25,t),here.y)
	car.rotation=Vector3(lerp_angle(car.rotation.x,grade,t),yaw,lerp_angle(car.rotation.z,lean,t))
	# Wheel travel compensates for uneven contact beneath the sprung body.
	for tire in car.tires:
		var q:=Vector2(tire.global_position.x,tire.global_position.z)
		var diff:=land.height(q)+Wagon.RADIUS-tire.global_position.y
		tire.position.y=clampf(tire.position.y+diff,.208,.594)

func can_walk(p:Vector2) -> bool:
	if absf(p.x)>Land.LIMIT or absf(p.y)>Land.LIMIT:return false
	var h:=land.height(p)
	if h<-.22 or land.steep(p,1.05) or not land.clear(p,.31,h+.22):return false
	var foot:=Vector3(p.x,h+.14,p.y)
	var eye:=foot+Vector3.UP*1.51
	if forest.soil.intersects(foot,eye+Vector3.UP*.13):return false
	for side in [Vector3.RIGHT*.21,Vector3.BACK*.21]:
		if forest.soil.intersects(eye-side,eye+side):return false
	var delta:=(p-here).rotated(yaw)
	return absf(delta.x)>1.21 or absf(delta.y)>2.43

func _walk(dt:float):
	var move:=Vector2(key(KEY_D,KEY_RIGHT)-key(KEY_A,KEY_LEFT),key(KEY_S,KEY_DOWN)-key(KEY_W,KEY_UP))
	var v:=move.normalized().rotated(-view_yaw)*(6.1 if Input.is_physical_key_pressed(KEY_SHIFT) else 3.35)
	var h:=land.height(walker)
	var from:=walker
	for offset in [Vector2(v.x,0),Vector2(0,v.y)]:
		var dest:Vector2=walker+offset*dt
		if can_walk(dest) and absf(land.height(dest)-h)<.205:
			var eye:=land.at(walker)+Vector3.UP*1.65
			var next:=land.at(dest)+Vector3.UP*1.65
			if not forest.soil.intersects(eye,next+eye.direction_to(next)*.21):walker=dest
	walking_speed=walker.distance_to(from)/dt
	stride+=walking_speed*dt*2.07

func update_camera(dt:float):
	var eye:Vector3
	if driving:
		orbit_delay-=dt
		if absf(speed)>.28 and orbit_delay<=0.:
			view_yaw=lerp_angle(view_yaw,yaw,1.-exp(-dt*5.5))
			pitch=lerpf(pitch,-.213,1.-exp(-dt*2.3))
		var pivot:=car.position+Vector3.UP*1.72
		var aim_pitch:=pitch+.55*car.rotation.x*cos(view_yaw-yaw)
		var back:=Basis.from_euler(Vector3(aim_pitch,view_yaw,0)).z
		var reach:=zoom+absf(speed)*.034
		var last:=pivot
		for i in range(1,25):
			var check:=pivot+back*(i/24.)*reach
			var p:=Vector2(check.x,check.z)
			if not land.clear(p,.18,check.y) or check.y<land.height(p)+.32 or forest.soil.intersects(last,check):
				reach=maxf(.25,(i-1)/24.*reach-.16)
				break
			last=check
		var stop:=forest.leaf_solver.clearance(pivot,back,reach)
		canopy_reach=lerpf(canopy_reach,stop,1.-exp(-dt*(19. if stop<canopy_reach else 6.7)))
		reach=minf(reach,minf(canopy_reach,stop+.26))
		eye=pivot+back*reach
		eye.y=maxf(eye.y,land.height(Vector2(eye.x,eye.z))+.49)
		# When a wall leaves less room than the length of the roof rack,
		# rise above the vehicle instead of backing through the hillside.
		if reach<3.35:
			var lifted:=eye
			lifted.y=lerpf(maxf(pivot.y+3.8,eye.y),eye.y,smoothstep(2.1,3.35,reach))
			if not forest.soil.intersects(eye,lifted):eye=lifted
		camera.position=eye
		camera.look_at(pivot+Vector3.UP*1.2-Basis(Vector3.UP,view_yaw).x*.26)
		camera.fov=lerpf(camera.fov,60.+absf(speed)*.32,1.-exp(-dt*4.))
	else:
		eye=land.at(walker)+Vector3.UP*(1.655+sin(stride*2.)*.025*minf(1.,walking_speed))
		camera.position=eye
		camera.rotation=Vector3(pitch,view_yaw,0)
		camera.fov=60.
	var target:=car.position+Vector3.UP*1.4
	RenderingServer.global_shader_parameter_set("axle_right",Vector2(cos(yaw),-sin(yaw)))
	RenderingServer.global_shader_parameter_set("driving_target",Vector4(target.x,target.y,target.z,1. if driving else 0.))
	if sky.mode_changed(economy,driving):
		sky.configure(economy,driving)
		get_viewport().mesh_lod_threshold=3.1 if low_spec else (2.6 if economy else (2.35 if driving else 1.85))
	# Automatic load shedding must not swap all the walking plants at once.
	forest.configure(not driving,economy)
	forest.stream(camera.global_position,camera)
	if not driving:forest.leaf_solver.focus(camera,economy)
	# Only soften foliage crossing the near plane. Keep reachable bark and leaves in focus.
	var near_blur:bool=sky.indirect and not driving and not economy and forest.leaf_solver.near_foliage
	if lens.dof_blur_near_enabled!=near_blur:lens.dof_blur_near_enabled=near_blur
	if near_blur:
		lens.dof_blur_near_distance=.21
		lens.dof_blur_near_transition=.12
		lens.dof_blur_amount=.024
