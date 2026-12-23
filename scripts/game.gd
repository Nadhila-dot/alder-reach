extends Node3D
const Graphics=preload("res://scripts/game_state.gd").Graphics
const Land=preload("res://scripts/land.gd")
const Forest=preload("res://scripts/forest.gd")
const Atmosphere=preload("res://scripts/atmosphere.gd")
const Crossing=preload("res://scripts/crossing.gd")
const Wagon=preload("res://scripts/wagon.gd")
const Haunting=preload("res://scripts/haunting.gd")
const Survival=preload("res://scripts/survival.gd")
const Hud=preload("res://scripts/hud.gd")
const SPAWN=Vector2(-61,95)
const JUMP_SPEED:=6.7
const GRAVITY:=20.
const MAX_CLIMB:=2.3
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
var low_range:=0.
var view_yaw:=-.2137
var pitch:=-.213
var orbit_delay:=0.
var stride:=0.
var walk_velocity:=Vector2.ZERO
var walking_speed:=0.
var jumping:=false
var jump_y:=0.
var jump_speed:=0.
var jump_takeoff:=false
var jump_direction:=Vector2.ZERO
var sneaking:=false
var climb_left:=0.
var step_offset:=0.
var zoom:=8.48
var canopy_reach:=11.
var paused:=false
var inspecting:=false
signal world_ready
var report_loading:Callable
var loaded_land:Resource
var loaded_scenery:Resource
const Scenery=preload("res://scripts/scenery_cache.gd")
var session
var adaptive:="--adaptive" in OS.get_cmdline_user_args()
var low_spec:="--low-spec" in OS.get_cmdline_user_args()
var native_resolution:="--native-3d" in OS.get_cmdline_user_args()
var pressure:=0.
var headroom:=0.
var resolution_step:=2
const HEIGHTS:=[612,720,810,900,1080]
var autosave:=0.
const Roaming=preload("res://scripts/roaming.gd")
var roaming:Roaming
var base_cells:Dictionary
var clues:=0
var haunting:Haunting
var sandbox
var sandbox_data:={}
var survival:Survival
var survival_data:={}
var mercy_data:={}
const Mercy=preload("res://scripts/mercy.gd")
const Island=preload("res://scripts/bellwether.gd")
var mercy:Mercy
var island:Island

func _ready():
	var start:=Time.get_ticks_msec()
	inspecting=OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("--quit-after")
	var cache:Resource=loaded_land
	if report_loading.is_valid():
		session=get_node("/root/GameState")
		session.restore(self)
		_select_graphics(session.quality)
	elif graphics_locked():
		_select_graphics(Graphics.LOW_SPEC)
	if adaptive:resolution_step=1
	economy=low_spec or economy or "--economy" in OS.get_cmdline_user_args()
	sky.low_spec=low_spec
	forest.low_spec=low_spec
	_update_graphics_budget()
	if DisplayServer.get_name()!="headless":
		get_viewport().size_changed.connect(_scale_scene)
		_scale_scene()
	const BAKED="res://baked/bellwether.res"
	if not cache and (not OS.has_feature("editor") or "--baked" in OS.get_cmdline_user_args()) and ResourceLoader.exists(BAKED):
		cache=ResourceLoader.load(BAKED)
	if cache and not session and Scenery.available():
		# Direct previews skip the threaded loading scene.
		loaded_scenery=ResourceLoader.load(Scenery.PATH,"",ResourceLoader.CACHE_MODE_IGNORE)
	if Scenery.valid(loaded_scenery):
		sky.scenery=loaded_scenery
		forest.trees=loaded_scenery.get_meta("trees")
	loaded_scenery=null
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
	if land.railway and DisplayServer.get_name()!="headless":sky.partition_water(land)
	if DisplayServer.get_name()!="headless" and "--no-occlusion" not in OS.get_cmdline_user_args():
		get_viewport().use_occlusion_culling=true
		add_child(land.occluder())
	loaded_land=null
	sandbox=get_node_or_null("Sandbox")
	add_child(car)
	add_child(sound)
	camera.far=1490
	camera.near=.074
	camera.fov=62.
	camera.attributes=lens
	add_child(camera)
	if sandbox:
		var layer:=CanvasLayer.new()
		layer.name="FieldInterface"
		layer.layer=0
		add_child(layer)
		layer.add_child(hud)
	else:add_child(hud)
	hud.setup(self,cache)
	align_car(1.)
	if session:
		report_loading.call(94, "Preparing the 4×4")
		await RenderingServer.frame_post_draw
	update_camera(1.)
	if session:
		sky.weather(session.weather)
	survival=get_node_or_null("Survival")
	if survival:survival.setup(self)
	haunting=get_node_or_null("Haunts")
	if haunting:haunting.setup(self)
	elif sandbox:sandbox.setup(self,sandbox_data)
	elif not survival and session and session.horror:set_horror(session.horror)
	island=get_node_or_null("Bellwether")
	mercy=get_node_or_null("Mercy")
	if island and mercy:
		island.setup(self,mercy_data.get("island",{}))
		mercy.setup(self,island,mercy_data)
	if survival and survival.dead:
		sound.mute(true)
		if haunting:haunting.mute(true)
	if session:
		var warmup:Node
		if DisplayServer.get_name()!="headless" and not sky.compatibility and "--skip-warmup" not in OS.get_cmdline_user_args():
			report_loading.call(98,"Preparing shaders")
			warmup=preload("res://scripts/render_warmup.gd").new()
			add_child(warmup)
			warmup.prepare(forest,sandbox.display if sandbox else null)
		if sandbox and sky.forward_plus and "--hybrid-light" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
			var probes:=preload("res://scripts/light_cache.gd").read(land,sandbox.SITES)
			if probes:sky.prepare_light(probes)
			else:push_warning("Missing or stale rail lighting. Keeping SDFGI.")
		await RenderingServer.frame_post_draw
		if sky.probe_light:sky.activate_light(camera)
		if warmup:warmup.queue_free()
		report_loading=Callable()
		world_ready.emit()
	if not inspecting and DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	print("Alder Reach ready in ",Time.get_ticks_msec()-start," ms")

func graphics_locked()->bool:
	return "--low-spec" in OS.get_cmdline_user_args() or (sky.compatibility and DisplayServer.get_name()!="headless")

func graphics_preset()->int:
	if low_spec:return Graphics.LOW_SPEC
	if economy:return Graphics.PERFORMANCE
	if sky.indirect:return Graphics.CINEMATIC
	return Graphics.ADAPTIVE if adaptive else Graphics.FULL

func _select_graphics(preset:int):
	low_spec=graphics_locked() or preset==Graphics.LOW_SPEC
	adaptive=preset==Graphics.ADAPTIVE and not low_spec
	economy=low_spec or preset==Graphics.PERFORMANCE
	sky.indirect=preset==Graphics.CINEMATIC and not low_spec

func _update_graphics_budget():
	RenderingServer.global_shader_parameter_set("low_spec",low_spec)
	if DisplayServer.get_name()!="headless":
		RenderingServer.directional_shadow_atlas_set_size(1024 if low_spec else 2048,true)

func apply_graphics(preset:int):
	var was_low:=low_spec
	_select_graphics(preset)
	pressure=0.
	headroom=0.
	resolution_step=1 if adaptive else 2
	if was_low!=low_spec:
		_update_graphics_budget()
		sky.set_low_spec(low_spec)
		forest.set_low_spec(low_spec)
		var material:=land.ground_material(low_spec)
		for tile:MeshInstance3D in $Moraine.get_children():
			tile.material_override=material
	# Full and Cinematic share a camera mode but use different lighting and AA.
	sky.current_mode=-1
	_scale_scene()
	update_camera(0.)

# Scale 3D alone. The map, menus and text always use the output resolution.
func _scale_scene():
	var viewport:=get_viewport()
	var pixels:Vector2i=viewport.size
	var step:=resolution_step
	if low_spec:step=0
	elif economy:step=1
	elif sky.indirect:step=4
	var budget:float=HEIGHTS[step]*HEIGHTS[step]*16./9.
	var scale_3d:=1. if native_resolution else minf(1.,sqrt(budget/maxi(1,pixels.x*pixels.y)))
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

func set_horror(mode:int):
	if survival or sandbox:return
	if roaming:
		if roaming.mode==Roaming.Mode.SITES:
			land.cells=base_cells
			base_cells={}
		roaming.free()
		roaming=null
	var night:=mode!=Roaming.Mode.OFF and mode!=Roaming.Mode.SITES
	sky.haunt(1. if night else 0.)
	sound.thrush.volume_db=-80. if night else -30.
	if mode:
		# Landmark walls only collide while their scene is active.
		if mode==Roaming.Mode.SITES:
			base_cells=land.cells
			land.cells=base_cells.duplicate(true)
		roaming=preload("res://haunts.tscn").instantiate()
		add_child(roaming)
		roaming.setup(self,mode)
		roaming.mute(paused)

func _unhandled_input(event:InputEvent):
	if inspecting:return
	var code:=0
	if event is InputEventKey and event.pressed and not event.echo:code=event.physical_keycode
	if sandbox and paused:
		code=sandbox.display.pause_command(event,code)
		if code not in [KEY_ESCAPE,KEY_Q,KEY_BACKSPACE,KEY_F2]:return
	elif sandbox and sandbox.handle(event):return
	if roaming and roaming.reading:
		if event is InputEventKey and event.pressed and not event.echo:
			roaming.journal_key(event.physical_keycode)
		return
	if survival and survival.dead:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.physical_keycode in [KEY_ENTER,KEY_KP_ENTER]:survival.retry()
			elif event.physical_keycode==KEY_ESCAPE and session:
				if session.checkpoint(self):
					session=null
					get_tree().call_deferred("change_scene_to_file","res://main_menu.tscn")
				else:hud.notice("Save failed")
		return
	if mercy and not paused and mercy.input(event):return
	if code:
		match code:
			KEY_N:
				if survival or sandbox:return
				var mode:int=roaming.mode if roaming else 0
				mode=wrapi(mode+(-1 if event.shift_pressed else 1),0,Roaming.MODES.size())
				set_horror(mode)
				if session:
					session.horror=mode
					session.save_settings()
				hud.visible=true
				hud.notice(Roaming.MODES[mode]+"    ·    "+Roaming.HINTS[mode])
			KEY_J:
				if roaming and not paused:roaming.interact(true)
			KEY_E,KEY_G,KEY_B:
				if roaming and not paused and event.physical_keycode==KEY_E:roaming.interact(false)
				if survival and not paused:survival.interact(event.physical_keycode)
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
	if not code and event is InputEventMouseButton and event.pressed:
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
	sound.mute(value or (mercy and mercy.indoor))
	if mercy:mercy.sound.stream_paused=value
	if sandbox:sandbox.mute(value)
	if roaming:roaming.mute(value)
	if haunting:haunting.mute(value)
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
				if can_walk(p) and absf(ground_at(p)-car.position.y)<1.1:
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
		reset_foot_motion()
		driving=true
		view_yaw=yaw
		pitch=-.213
	else:
		hud.notice("Move closer to the 4×4")

func recover():
	reset_foot_motion()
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
	low_range=0.
	steer=0.
	view_yaw=yaw
	pitch=-.213
	orbit_delay=0.
	align_car(1.)
	update_camera(1.)

func _physics_process(dt:float):
	if paused or (sandbox and sandbox.blocked()) or (roaming and roaming.reading) or (survival and survival.dead) or (mercy and mercy.locked):return
	if mercy and mercy.indoor:
		mercy.walk(dt)
		return
	if driving:
		_drive(dt)
		align_car(dt)
	else:_walk(dt)

func _process(dt:float):
	if paused or (roaming and roaming.reading) or (mercy and mercy.panel!=""):return
	if survival:
		if survival.dead:return
		survival.advance(dt)
		if survival.dead:return
	if mercy:
		mercy.advance(dt)
		if survival.dead:return
	if session:
		autosave+=dt
		if autosave>=60.:
			autosave=0.
			if not session.checkpoint(self):hud.notice("Save failed")
	if not inspecting and not native_resolution and not economy and not sky.indirect:
		_track_frame_time(dt)
	if mercy and mercy.indoor:
		mercy.camera()
		return
	if sandbox and sandbox.ready_to_play and sandbox.player.health>0.:sandbox.train.advance(dt)
	sound.update(self,dt)
	update_camera(dt)
	if sandbox:sandbox.advance(dt)
	if roaming:roaming.advance(dt)
	if haunting:haunting.advance(dt)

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
	# Look to both axles before moving. Shift down at the foot of the
	# climb, even in reverse or when starting from rest on the face.
	var axle:=forward(yaw)*Wagon.AXLE
	var center:=ground_at(here)
	var rise:=maxf(absf(ground_at(here+axle)-center),absf(ground_at(here-axle)-center))
	var grade:=rise/Wagon.AXLE
	low_range=smoothstep(.35,1.7,grade)
	var high:=lerpf(25.,12.,offroad) if power>=0 else 7.
	var limit:=lerpf(high,Wagon.CRAWL_SPEED,low_range)
	steer=move_toward(steer,turn,dt*(4.8 if turn==0 else 3.4))
	var traction:=16. if stopping else 7.65
	if power==0:traction=lerpf(3.44,6.04,offroad)
	if brake:
		speed=move_toward(speed,0.,dt*19.)
	else:
		speed=move_toward(speed,power*limit,dt*traction)
	# Limit momentum on entry, then project surface speed onto the map.
	var cap:=lerpf(25.,Wagon.CRAWL_SPEED,low_range)
	var edge:=Land.edge_distance(here)
	if edge<6. and Land.edge_distance(here+forward(yaw)*signf(speed))<edge:
		cap=minf(cap,lerpf(Wagon.CRAWL_SPEED,12.,smoothstep(0.,6.,edge)))
	speed=clampf(speed,-cap,cap)
	var travel:=speed/sqrt(1.+grade*grade)
	var max_turn:=lerpf(1.42,2.05,offroad)
	var turn_rate:=clampf(speed*lerpf(.29,.38,offroad),-max_turn,max_turn)
	var next_yaw:=yaw-steer*dt*turn_rate*(1.0-.017*absf(speed))
	var dest:=here+forward(next_yaw)*travel*dt
	if Land.edge_distance(dest)<0.:
		# Keep motion along the edge. A head-on stop otherwise zeroes
		# speed every tick and leaves the driver unable to steer away.
		var step:=dest.distance_to(here)
		dest=dest.clampf(-Land.LIMIT,Land.LIMIT)
		if power!=0. and turn!=0. and not brake:
			next_yaw=yaw-steer*dt*signf(speed)*1.1
		speed*=dest.distance_to(here)/maxf(.00001,step)
	if can_drive(dest,next_yaw):
		here=dest
		yaw=next_yaw
	elif next_yaw!=yaw and can_drive(dest,yaw):
		here=dest
	else:
		speed=0.
	car.animate(speed,steer,brake or stopping,not Land.BRIDGE.has_point(here),dt)

func can_drive(p:Vector2,angle:float) -> bool:
	if sandbox and sandbox.train.occupies(p,1.35):return false
	if Land.edge_distance(p)<0.:return false
	var center:=road_height(p)
	if sandbox and absf(center-road_height(here))>1.2 and p.distance_to(here)<.9:return false
	if center<.14:return false
	var nose:=forward(angle)
	var side:=nose.orthogonal()*Wagon.TRACK
	for sign_z:float in [-1.,1.]:
		var q:=p+nose*sign_z*Wagon.AXLE
		var h:=road_height(q)
		if sandbox:
			if sandbox.train.occupies(q,Wagon.HALF_WIDTH):return false
			for offset in [Vector2.ZERO,side,-side]:
				var wheel:Vector2=q+offset
				if ground_at(wheel)-road_height(wheel)>1.65:return false
		# Judge the terrain in metres, independent of speed and tick rate.
		var grade:=absf(h-center)/Wagon.AXLE
		if h<.12 or grade>Wagon.MAX_GRADE:return false
		var bank:=absf(road_height(q+side)-road_height(q-side))/(2.*Wagon.TRACK)
		if bank>1.7*sqrt(1.+grade*grade):return false
	# Keep the full length of the vehicle clear of trunks and boulders.
	for o in land.drive_obstacles(p,Wagon.AXLE+Wagon.HALF_WIDTH):
		if rollable(o):continue
		var delta:=Vector2(o.x,o.y)-p
		var closest:=nose*clampf(delta.dot(nose),-Wagon.AXLE,Wagon.AXLE)
		var gap:=o.z+Wagon.HALF_WIDTH
		if delta.distance_squared_to(closest)<gap*gap:return false
	return true

# Overlapping rocks and the chain of cylinders along a fallen log form
# a single rounded surface. Never add their heights together.
func rollable(o:Vector4)->bool:
	return o.w<=Wagon.STEP_HEIGHT or (sandbox!=null and o.z>=.48 and o.w<=1.35)

func _contact(p:Vector2,obstacles:Array[Vector4])->float:
	var lift:=0.
	for o in obstacles:
		if not rollable(o):continue
		var reach:=o.z+Wagon.RADIUS
		var dist:=p.distance_to(Vector2(o.x,o.y))
		lift=maxf(lift,o.w*(1.-smoothstep(0.,reach,dist)))
	return maxf(land.height(p)+lift,ground_at(p))

func align_car(dt:float):
	var nose:=forward(yaw)
	var right:=Vector2(-nose.y,nose.x)
	var obstacles:=land.drive_obstacles(here,Wagon.AXLE+Wagon.HALF_WIDTH)
	# The wheelbase projects to a shorter span on steep ground. Sampling
	# the flat span at a break in slope can lift the truck metres too early.
	var axle:=nose*Wagon.AXLE
	var incline:=(road_height(here+axle)-road_height(here-axle))/(2.*Wagon.AXLE)
	var run:=Wagon.AXLE/sqrt(1.+incline*incline)
	var a:=_contact(here+nose*run-right*Wagon.TRACK,obstacles)
	var b:=_contact(here+nose*run+right*Wagon.TRACK,obstacles)
	var c:=_contact(here-nose*run-right*Wagon.TRACK,obstacles)
	var d:=_contact(here-nose*run+right*Wagon.TRACK,obstacles)
	var grade:=atan((a+b-c-d)/(4*run))
	var lean:=atan((b+d-a-c)*cos(grade)/(4*Wagon.TRACK))
	var t:=1.-exp(-17.*dt)
	# Let the skid plate ride a crest between the axles. Limit spring
	# lag so a fast change in elevation can't bury or launch the truck.
	var target:=maxf((a+b+c+d)*.25,_contact(here,obstacles)-.32)
	var sprung:=clampf(lerpf(car.position.y,target,t),target-.11,target+.15)
	car.position=Vector3(here.x,sprung,here.y)
	car.rotation=Vector3(lerp_angle(car.rotation.x,grade,t),yaw,lerp_angle(car.rotation.z,lean,t))
	# Sample at the tread in the tilted car's frame, independent of the
	# previous wheel extension, so parking on a hillside stays stable.
	for tire in car.tires:
		var foot:=car.to_global(Vector3(tire.position.x,0.,tire.position.z))
		var diff:=_contact(Vector2(foot.x,foot.z),obstacles)-foot.y
		tire.position.y=clampf(Wagon.RADIUS+diff*car.basis.y.y,.208,.594)

func road_height(p:Vector2)->float:
	var h:=land.height(p)
	if sandbox and land.railway:return land.railway.surface(p,h)
	return h

func ground_at(p:Vector2)->float:
	var base:=road_height(p)
	if not sandbox:return base
	return forest.soil.surface_at(p,base)

func walk_height(p:Vector2)->float:
	var floor_y:=ground_at(p)
	return maxf(floor_y,sandbox.platform_at(p)) if sandbox else floor_y

func can_walk(p:Vector2,climbing:=false,feet_y:float=-INF,from_p:=Vector2.INF) -> bool:
	if sandbox and sandbox.train.occupies(p,.19,feet_y,from_p):return false
	if Land.edge_distance(p)<0.:return false
	var h:=maxf(ground_at(p),feet_y)
	if h<-.22 or (h<=land.height(p) and land.steep(p,3.2 if climbing else 1.05)):return false
	if not land.clear(p,.31,h+.22):
		if not sandbox:return false
		for o in land.drive_obstacles(p,.31):
			if o.w+land.height(Vector2(o.x,o.y))<=h+.22:continue
			if o.z==.46 and o.w<.54:
				var center:=Vector2(o.x,o.y)
				if from_p.is_finite() and p.distance_squared_to(center)>from_p.distance_squared_to(center):continue
				return false
			if o.z<.4 or o.w>2.35:return false
	var foot:=Vector3(p.x,h+.14,p.y)
	var eye:=foot+Vector3.UP*1.51
	if forest.soil.intersects(foot,eye+Vector3.UP*.13):return false
	for side in [Vector3.RIGHT*.21,Vector3.BACK*.21]:
		if forest.soil.intersects(eye-side,eye+side):return false
	var delta:=(p-here).rotated(yaw)
	return absf(delta.x)>1.21 or absf(delta.y)>2.43

func reset_foot_motion():
	jumping=false
	jump_speed=0.
	sneaking=false
	climb_left=0.
	step_offset=0.
	walk_velocity=Vector2.ZERO
	walking_speed=0.

func jump():
	if not sandbox or driving or paused or sandbox.blocked() or jumping or climb_left>0.:return
	jump_y=walk_height(walker)+step_offset
	jump_speed=JUMP_SPEED
	jump_takeoff=true
	jump_direction=walk_velocity.normalized()
	step_offset=0.
	sneaking=false
	jumping=true

func _walk(dt:float):
	var move:=Vector2(key(KEY_D,KEY_RIGHT)-key(KEY_A,KEY_LEFT),key(KEY_S,KEY_DOWN)-key(KEY_W,KEY_UP))
	var shift:=Input.is_physical_key_pressed(KEY_SHIFT)
	var sprint:=Input.is_physical_key_pressed(KEY_CTRL) if sandbox else shift
	move_on_foot(dt,move,sprint,shift)

func move_on_foot(dt:float,move:Vector2,sprint:bool,sneak:bool):
	climb_left=maxf(0.,climb_left-dt)
	sneaking=sandbox!=null and sneak and not jumping and climb_left==0.
	var pace:=6.1 if sprint else 3.35
	if sneaking:pace=1.55
	elif climb_left>0.:pace=1.85
	var v:=move.normalized().rotated(-view_yaw)*pace
	# Keep the body moving through acceleration and braking instead of
	# starting a full jog in one tick while the first foot is still planted.
	if sandbox and not jumping:
		var braking:=v.dot(walk_velocity)<=0. or v.length_squared()<walk_velocity.length_squared()
		v=walk_velocity.move_toward(v,dt*(34. if braking else 21.))
	var from:=walker
	step_offset=move_toward(step_offset,0.,dt*4.5)
	# Integrate in world space so the arc stays continuous over uneven ground.
	if jumping:
		if not move.is_zero_approx():jump_direction=v.normalized()
		# Keep takeoff momentum with limited steering until touchdown.
		v=walk_velocity.move_toward(v,dt*7.5)
		jump_y+=jump_speed*dt-.5*GRAVITY*dt*dt
		jump_speed-=GRAVITY*dt
	for offset:Vector2 in [Vector2(v.x,0),Vector2(0,v.y)]:
		if offset.is_zero_approx():continue
		var dest:=walker+offset*dt
		var floor_y:=ground_at(walker)
		var h:=maxf(floor_y,sandbox.platform_at(walker)) if sandbox else floor_y
		var top:=ground_at(dest)
		var platform:float=sandbox.platform_at(dest) if sandbox else -INF
		var clearance:=maxf(jump_y,h) if jumping else h
		# A collision margin can be crossed above the lip, never from below.
		if platform>clearance+.015:continue
		top=maxf(top,platform)
		var rise:=top-h
		if rise<(-2.6 if sandbox else -.205):continue
		var scramble:=false
		if jumping:
			if top>clearance+.015 or not can_walk(dest,false,clearance,walker):continue
		elif sandbox:
			if rise>MAX_CLIMB+minf(step_offset,0.):continue
			var support:=h if h>floor_y+.01 else -INF
			scramble=rise>.38 or not can_walk(dest,false,support,walker)
			if scramble and not can_walk(dest,true,support,walker):continue
		elif absf(rise)>.205 or not can_walk(dest):continue
		var eye:=Vector3(walker.x,(jump_y if jumping else h)+1.65,walker.y)
		var next:=Vector3(dest.x,(jump_y if jumping else top)+1.65,dest.y)
		if not scramble and forest.soil.intersects(eye,next+eye.direction_to(next)*.21):
			# The eye probe reaches a high ledge before the feet. Only
			# approach it if the surface ahead is a valid climb destination.
			if not sandbox or jumping:continue
			var ahead:=dest+offset.normalized()*.21
			var ledge:=ground_at(ahead)-h
			if ledge<=.38 or ledge>MAX_CLIMB or not can_walk(ahead,true):continue
			scramble=true
		if sandbox and not jumping and rise<-.38:
			# Walk off a ledge with downward acceleration, never snap to the bed.
			jumping=true
			jump_speed=0.
			jump_takeoff=false
			jump_direction=v.normalized()
			jump_y=h+step_offset
			step_offset=0.
			sneaking=false
		if sandbox and not jumping and absf(rise)>.1:
			step_offset=clampf(step_offset-rise,-MAX_CLIMB,1.45)
		if scramble:
			climb_left=maxf(.18,-step_offset/4.5)
			sneaking=false
		walker=dest
	if jumping and jump_speed<=0. and jump_y<=walk_height(walker):
		jumping=false
		jump_speed=0.
	walk_velocity=(walker-from)/dt
	walking_speed=walk_velocity.length()
	if not jumping:stride+=walking_speed*dt*2.07

func update_camera(dt:float):
	if mercy and mercy.indoor:
		mercy.camera()
		return
	var eye:Vector3
	if sandbox and sandbox.train.riding:
		sandbox.foot_view.ride(self,sandbox.train,dt)
	elif sandbox and (driving or sandbox.train.on_ladder):
		sandbox.foot_view.hide_actor()
	if sandbox and (sandbox.train.riding or sandbox.train.on_ladder):
		sandbox.train.camera(camera)
	elif driving:
		orbit_delay-=dt
		if absf(speed)>.28 and orbit_delay<=0.:
			view_yaw=lerp_angle(view_yaw,yaw,1.-exp(-dt*5.5))
			pitch=lerpf(pitch,-.213,1.-exp(-dt*2.3))
		# On steep grades, orbit around the roof instead of a point far
		# above the hood. On descents carry the boom up the bank behind us.
		var up:=car.basis.y
		var steep:=1.-smoothstep(.34,.85,up.y)
		var pivot:=car.position+Vector3.UP.lerp(up,steep)*1.72
		var orbit:=Basis(Vector3.UP,view_yaw)
		var surface_pitch:=atan2(up.dot(orbit.z),up.y)
		var follow:=surface_pitch*(.55 if surface_pitch>0. else .95)
		var aim_pitch:=clampf(pitch+lerpf(.55*car.rotation.x*cos(view_yaw-yaw),follow,steep),-1.48,1.1)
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
		camera.look_at(pivot+Vector3.UP*lerpf(1.2,.48,steep)-orbit.x*.26)
		camera.fov=lerpf(camera.fov,60.+absf(speed)*.32,1.-exp(-dt*4.))
	else:
		var feet:=Vector3(walker.x,jump_y if jumping else walk_height(walker)+step_offset,walker.y)
		var bob:=0. if jumping else sin(stride*2.)*.025*minf(1.,walking_speed)
		eye=feet+Vector3.UP*(1.655+bob)
		camera.position=eye
		camera.rotation=Vector3(pitch,view_yaw,0)
		camera.fov=60.
		if sandbox and sandbox.ready_to_play:sandbox.foot_view.camera(self,feet,dt)
	var rail_view:bool=sandbox!=null and sandbox.train.riding and not sandbox.train.cab
	var vehicle:Transform3D=sandbox.train.engine.global_transform.orthonormalized() if rail_view else car.global_transform
	var target:=vehicle.origin+vehicle.basis.y*1.4
	RenderingServer.global_shader_parameter_set("axle_right",vehicle.basis.x)
	RenderingServer.global_shader_parameter_set("axle_back",vehicle.basis.z)
	RenderingServer.global_shader_parameter_set("driving_target",Vector4(target.x,target.y,target.z,1. if driving or rail_view else 0.))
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
