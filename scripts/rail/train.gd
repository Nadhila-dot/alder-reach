extends Node3D
const EngineModel=preload("res://scripts/rail/engine.gd")
const Track=preload("res://scripts/rail/permanent_way.gd")
const SCALE=EngineModel.Route.SCALE
const STROKE=TAU*EngineModel.DRIVER_RADIUS*SCALE/4.
const COAL_CAPACITY=12
const BASE_FIRE=.18
const RELEASE=.70
const SHOVEL_TIME=1.65
const TOP_SPEED=50./3.6
const CRUISE_SPEED=35./3.6
const MAX_ROLL=.338
const SLIP_TIME=1.08
var launch_left:=0.
var slip:=0.
var on_ladder:=false
var descending:=false
var climb:=0.
var foot:=Vector2(.12,4.21)
var stride:=0.
var cab_velocity:=Vector2.ZERO
var cab_facing:=0.
# The lever stays put when the driver steps away. Never restore power from a save.
var lever:=0
var walking:=false
var hatch_open:=false
var handbrake:=false
var turbo:=false
var roll:=0.
var roll_rate:=0.
var coal:=COAL_CAPACITY
var heat:=BASE_FIRE
var stoking:=0.
var wheel_travel:=0.
var wheel_speed:=0.
var skid:=0.
var locked:=false
var engine:=EngineModel.new()
var track:=Track.new()
var island
var route
var distance:=0.
var speed:=0.
var pressure:=116.
var water:=91.
var throttle:=0.
var braking:=false
var riding:=false
var cab:=true
var lean:=0.
var look:=0.
var pitch:=-.232
var orbit_distance:=8.45
var controls:=0.
var sounds:=preload("res://scripts/rail/sound.gd").new()

func setup(world,data:Dictionary):
	island=world
	route=island.game.land.railway
	# Old distances belonged to a different circuit. Park those saves at the quay.
	distance=data.get("distance",0.) if data.get("line",0)==1 else 0.
	wheel_travel=distance
	coal=clampi(data.get("coal",COAL_CAPACITY),0,COAL_CAPACITY)
	heat=clampf(data.get("heat",BASE_FIRE),BASE_FIRE,1.)
	stoking=clampf(data.get("stoking",0.),0.,SHOVEL_TIME)
	pressure=data.get("pressure",116.)
	water=data.get("water",91.)
	riding=data.get("aboard",false)
	cab=data.get("cab",true)
	walking=riding and data.get("walking",false)
	if riding and not walking:
		foot=Vector2(.45,4.12)
		cab_facing=.31
	add_child(track)
	track.build(route,island.game.land)
	add_child(engine)
	track.install_valve(engine.cab.parts.TowerValve)
	sounds.setup(self)
	pose(0.)
	if riding:set_view(cab)

func snapshot()->Dictionary:
	return {"walking":walking,"coal":coal,"heat":heat,"stoking":stoking,"line":1,"distance":distance,"pressure":pressure,"water":water,"aboard":riding,"cab":cab}

func position_2d()->Vector2:
	return Vector2(engine.position.x,engine.position.z)

# Top of the oak planks in art/cab.py. Intersect a vertical line with
# the actual deck plane so a parked wagon on a grade still supports boots.
func deck_height(p:Vector2,margin:=0.)->float:
	if engine.carts.is_empty():return -INF
	var frame:=engine.carts[0].global_transform
	var delta:=Vector3(p.x-frame.origin.x,0.,p.y-frame.origin.z)
	if delta.length_squared()>(2.+margin)*(2.+margin):return -INF
	var up:=frame.basis.y
	delta.y=(.7245-up.dot(delta))/up.y
	var local:=frame.basis.transposed()*delta
	if absf(local.x)>.824+margin or absf(local.z)>1.363+margin:return -INF
	return frame.origin.y+delta.y

func occupies(p:Vector2,margin:float,feet_y:float=-INF,from_p:=Vector2.INF)->bool:
	if not is_inside_tree() or not route:return false
	if track.blocks(p,margin) or route.fence(p,minf(margin,1.)):return true
	if p.distance_squared_to(position_2d())>256.:return false
	var at:=Vector3(p.x,island.game.road_height(p),p.y)
	var local:=engine.to_local(at)*SCALE
	var rear:=engine.tender.to_local(at)
	if absf(local.y)<2. and absf(local.x)<1.02+margin and local.z> -3.23-margin and local.z<3.59+margin:return true
	if absf(rear.y)<2. and absf(rear.x)<.86+margin and absf(rear.z)<1.67+margin:return true
	for cart in engine.carts:
		var pos:=cart.to_local(at)
		if absf(pos.y)>=1.6 or absf(pos.x)>=.88+margin or absf(pos.z)>=1.4+margin:continue
		if cart==engine.carts[0]:
			var deck:=deck_height(p,.07+margin)
			if is_finite(deck) and feet_y>=deck-.015:continue
			# A short drop can end inside the side clearance. Always let
			# the walker move out of that buffer, including at sneak speed.
			if from_p.is_finite():
				var before:=cart.to_local(Vector3(from_p.x,at.y,from_p.y))
				if absf(pos.x)>.824 and absf(pos.x)>absf(before.x):continue
				if absf(pos.z)>1.363 and absf(pos.z)>absf(before.z):continue
		return true
	return false

func can_board()->bool:
	if riding or on_ladder or island.game.driving:return false
	var p:Vector2=island.game.walker
	var local:=engine.to_local(Vector3(p.x,island.game.ground_at(p),p.y))*SCALE
	return absf(local.y)<1.5 and absf(local.x)<2.56 and absf(local.z-2.93)<2.15

func near_ladder()->bool:
	return not riding and not island.game.driving and island.game.walker.distance_to(track.ladder)<1.25

func ladder_height()->float:
	return lerpf(island.game.ground_at(track.ladder),track.tower_frame.origin.y+3.795,climb)

func climb_step(dt:float,input:float):
	climb=clampf(climb+dt*.34*input,0.,1.)
	if climb==0. and input<0.:
		on_ladder=false
		descending=false
		island.game.view_yaw=look
		island.game.pitch=-.08

func set_view(inside:bool):
	cab=inside
	lean=1. if inside and not walking else 0.
	look=.068 if cab else 1.51
	pitch=(-.742 if walking else -.61) if cab else .005
	controls=6.

func board():
	riding=true
	lever=0
	cab_facing=0.
	cab_velocity=Vector2.ZERO
	island.intro=0.
	island.game.hud.visible=true
	island.game.step_offset=0.
	island.game.walking_speed=0.
	island.game.speed=0.
	walking=true
	foot=Vector2(.12,4.21)
	set_view(true)
	island.save()

func walk_cab(dt:float,move:Vector2):
	var v:=move.limit_length(1.).rotated(-look)
	var old:=foot
	foot=(foot+v*dt*1.47).clamp(Vector2(-.60,3.37),Vector2(.60,4.23))
	cab_velocity=(foot-old)*EngineModel.CAB_SCALE/maxf(dt,.0001)
	if cab_velocity.length_squared()>.001:
		cab_facing=atan2(-cab_velocity.x,-cab_velocity.y)
	stride+=foot.distance_to(old)*6.12

func leave():
	var game=island.game
	if absf(speed)>.12:
		game.hud.notice("Hold Space to stop before leaving")
		return
	var side:=1. if foot.x>=0. else -1.
	for z in [3.,2.6,1.85,.46,-2.1]:
		for x in [side*1.323,-side*1.323,side*1.97,-side*1.97]:
			var q:=engine.global_transform.orthonormalized()*Vector3(x,0,z)
			var p:=Vector2(q.x,q.z)
			if not game.can_walk(p) or absf(game.ground_at(p)-q.y)>1.24:continue
			park()
			game.walker=p
			game.view_yaw=atan2(p.x-engine.position.x,p.y-engine.position.z)
			game.pitch=-.075
			game.update_camera(0.)
			island.save()
			return
	game.hud.notice("Move onto solid ground to step off")

func fill():
	if absf(speed)>.12:
		island.game.hud.notice("Stop to fill the water tanks")
	elif at_tower():
		track.filling=3.2
		coal=COAL_CAPACITY
		water=100.
		island.game.hud.notice("Bellwether Quay    /    Water and coal full")
	elif on_ladder:
		island.game.hud.notice("Line up the tender under the spout")
	else:
		water=maxf(water,20.)
		island.game.hud.notice("Reserve water    /    Return to the quay for a full tank")

func stoke():
	if coal<=0:
		island.game.hud.notice("Coal bunker empty    /    Refill at Bellwether Quay")
	elif stoking==0.:
		coal-=1
		hatch_open=false
		stoking=.001
		sounds.play(sounds.scoop)

# Pick physical controls in the moving cab's own coordinate system.
func aimed_control()->String:
	if not cab or lean>.1 or stoking>0.:return ""
	var cam:Camera3D=island.game.camera
	var origin:=engine.cab.to_local(cam.global_position)
	var forward:Vector3=engine.cab.global_basis.inverse()*-cam.global_basis.z
	if forward.z>-.08:return ""
	# The enamel grip projects beyond the faceplate, especially at a steep
	# viewing angle. Pick its actual length before testing the panel behind it.
	var grip:Node3D=engine.cab.parts.Regulator
	var start:=grip.transform*Vector3(0,.208,.048)
	var tip:=grip.transform*Vector3(0,.208,.207)
	var pair:=Geometry3D.get_closest_points_between_segments(origin,origin+forward*4.,start,tip)
	if pair[0].distance_to(pair[1])<.055:return "Regulator"
	var p:=origin+forward*((2.52-origin.z)/forward.z)
	var xy:=Vector2(p.x,p.y)
	if absf(p.x)<.33 and absf(p.y-1.739)<.17:return "Fire doors"
	if xy.distance_to(Vector2(.625,1.845))<.2:return "Brake"
	if xy.distance_to(Vector2(-.799,2.594))<.19:return "Whistle"
	if xy.distance_to(Vector2(0,2.349))<.096:return "Turbo"
	if xy.distance_to(Vector2(0,2.081))<.264:return "Regulator"
	return ""

func set_lever(setting:int):
	lever=clampi(setting,-1,1)
	if throttle*lever<=0.:throttle=0.
	handbrake=false

func handle(event:InputEvent,key:int)->bool:
	if on_ladder:
		if key==KEY_F:descending=true
		if climb>=1. and (key in [KEY_E,KEY_V] or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed)):fill()
		if event is InputEventMouseMotion:
			look-=event.relative.x*.003
			pitch=clampf(pitch-event.relative.y*.003,-1.38,1.26)
		return key not in [KEY_ESCAPE,KEY_F2,KEY_F3,KEY_B]
	if not riding:
		if key==KEY_F and near_ladder():
			island.game.walker=track.ladder
			island.game.step_offset=0.
			island.game.walking_speed=0.
			on_ladder=true
			descending=false
			climb=0.
			look=track.tower_frame.basis.get_euler().y
			pitch=.39
			return true
		if key==KEY_F and can_board():
			board()
			return true
		return false
	if event is InputEventMouseMotion:
		look-=event.relative.x*.003
		pitch=clampf(pitch-event.relative.y*.003,-1.4,1.16 if cab else .1)
	if not cab and event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:orbit_distance=maxf(5.,orbit_distance-.55)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:orbit_distance=minf(14.,orbit_distance+.55)
	if cab and event is InputEventMouseButton and event.pressed:
		var target:=aimed_control()
		if target=="Regulator":
			match event.button_index:
				MOUSE_BUTTON_LEFT:set_lever(0 if lever==1 else 1)
				MOUSE_BUTTON_RIGHT:set_lever(0 if lever==-1 else -1)
				MOUSE_BUTTON_MIDDLE:set_lever(0)
			return true
		if event.button_index!=MOUSE_BUTTON_LEFT:return true
		match target:
			"Fire doors":key=KEY_X
			"Whistle":key=KEY_H
			"Brake":
				lever=0
				handbrake=not handbrake
			"Turbo":key=KEY_R
	match key:
		KEY_F:leave()
		KEY_1:set_lever(-1)
		KEY_2:set_lever(0)
		KEY_3:set_lever(1)
		KEY_C:set_view(not cab)
		KEY_E:
			walking=not walking
			cab_velocity=Vector2.ZERO
			cab_facing=.31
			foot=Vector2(.45,4.12)
			set_view(true)
		KEY_H:
			engine.cab.pull=1.
			sounds.play(sounds.whistle)
			pressure=maxf(0.,pressure-2.5)
		KEY_G:
			sounds.play(sounds.bell)
		KEY_T:stoke()
		KEY_X:
			if stoking==0.:hatch_open=not hatch_open
		KEY_R:turbo=not turbo
		KEY_SPACE:set_lever(0)
		KEY_V:fill()
		KEY_ESCAPE,KEY_F2,KEY_F3,KEY_B:return false
	return true

func park():
	lever=0
	cab_velocity=Vector2.ZERO
	riding=false
	walking=false
	handbrake=false
	turbo=false
	hatch_open=false
	roll=0.
	roll_rate=0.
	speed=0.
	throttle=0.
	skid=0.
	launch_left=0.
	slip=0.
	wheel_speed=0.
	locked=false
	braking=false
	sounds.park()

func tend_fire(dt:float):
	heat=move_toward(heat,BASE_FIRE,dt*(.013+.012*absf(throttle)))
	if stoking>0.:
		var previous:=stoking
		stoking+=dt
		if previous<RELEASE and stoking>=RELEASE:
			heat=minf(1.,heat+.53)
		if stoking>=SHOVEL_TIME:stoking=0.
	# A banked fire keeps the train mobile. Added coal raises steam gradually.
	var draft:=7.5+14.*(heat-BASE_FIRE)+(1.1 if hatch_open else 0.)
	var supply:=draft*(1.-smoothstep(124.+22.*heat,132.+22.*heat,pressure))
	var draw:=absf(throttle)*(8. if turbo else 4.6)+absf(speed)*.17
	pressure=clampf(pressure+dt*(supply-draw),0.,155.)

# The 4×4 stays parked while driving the train. Test the leading end of the
# consist against its wheelbase in either direction, including long frames.
func crossing_blocked(start:float,travel:float)->bool:
	var game=island.game
	if travel==0. or route.clear_radius(game.here.x,game.here.y)>4.:return false
	var end_offset:=3.18 if travel>0. else -engine.cart_distance(1)-1.36
	var count:=maxi(1,ceili(absf(travel)/.55))
	for i in count:
		var p:Vector3=route.point(start+end_offset+travel*(i+1)/count)
		var rel:Vector2=(Vector2(p.x,p.z)-game.here).rotated(game.yaw)
		rel.y-=clampf(rel.y,-game.Wagon.AXLE,game.Wagon.AXLE)
		if rel.length_squared()<3.8 and absf(p.y-game.car.position.y)<2.2:return true
	return false

# Break adhesion once when pulling away. Opening the regulator again while
# rolling must not restart the burst, even on a slow climb.
func launch(dt:float,power:float,stop:bool):
	if stop or water<=0. or power==0. or throttle*power<=0. or speed*power<0.:
		launch_left=0.
		slip=0.
		return
	if is_zero_approx(speed) and launch_left==0.:
		launch_left=SLIP_TIME
	launch_left=maxf(0.,launch_left-dt)
	var envelope:=smoothstep(0.,.16,SLIP_TIME-launch_left)*smoothstep(0.,.59,launch_left)
	slip=envelope*absf(power)*minf(1.,water/6.)*clampf(pressure/110.,.15,1.)

func drain_strength()->float:
	var steam:=absf(throttle) if not braking and water>0. else 0.
	return maxf(steam*(1.-smoothstep(1.,5.2,absf(speed))),skid*.34)

func drive(dt:float,power:float,stop:bool):
	braking=stop
	throttle=move_toward(throttle,0. if stop else power,dt*2.)
	var old:=distance
	tend_fire(dt)
	launch(dt,power,stop)
	var limit:=TOP_SPEED if turbo else CRUISE_SPEED
	var target:=throttle*limit*clampf(pressure/95.,.15,1.)*minf(1.,water/6.)
	if stop or water<=0.:
		speed=move_toward(speed,0.,dt*6.4)
	else:
		var slope:float=engine.basis.z.normalized().y
		var acceleration:float=(3.75 if turbo else 2.46) if power!=0. else .63
		speed=move_toward(speed,target,dt*acceleration*(1.-.76*slip))
		speed+=slope*dt*minf(3.,absf(speed))
	speed=clampf(speed,-TOP_SPEED,TOP_SPEED)
	if crossing_blocked(old,speed*dt):
		speed=0.
		throttle=0.
		handbrake=true
		lever=0
		island.game.hud.notice("4×4 on the line    /    Move the truck")
	distance+=speed*dt
	if not route.closed:
		distance=clampf(distance,0.,route.length)
		if distance==0. or distance==route.length:speed=0.
	if speed==0.:
		slip=0.
		launch_left=0.
		wheel_speed=0.
	water=maxf(0.,water-absf(distance-old)*.038)
	# Only the coupled drivers lock. The pilot and tender remain free rolling.
	locked=stop and absf(speed)>(.65 if locked else 3.8)
	skid=move_toward(skid,clampf(absf(speed)/6.,.25,1.) if locked else 0.,dt*7.)
	var rim:=speed
	if locked:rim=0.
	elif slip>0.:
		rim+=signf(power)*slip*(7.9 if turbo else 5.9)
	wheel_speed=move_toward(wheel_speed,rim,dt*(56. if locked else 24.))
	var before:=wheel_travel
	wheel_travel+=wheel_speed*dt
	sounds.drive(self,dt,old,before)

func advance(dt:float):
	var game=island.game
	var menus:bool=island.pack or game.hud.large
	if on_ladder and not menus:
		climb_step(dt,-1. if descending else game.key(KEY_W,KEY_UP)-game.key(KEY_S,KEY_DOWN))
	if riding:
		controls=maxf(0.,controls-dt)
		var controls_view:=Input.is_physical_key_pressed(KEY_SHIFT) or stoking>0.
		lean=move_toward(lean,1. if cab and not walking and not controls_view else 0.,dt*3.8)
		cab_velocity=Vector2.ZERO
		if walking and not menus:
			walk_cab(dt,Vector2(game.key(KEY_D,KEY_RIGHT)-game.key(KEY_A,KEY_LEFT),
				game.key(KEY_S,KEY_DOWN)-game.key(KEY_W,KEY_UP)))
		var stop:=handbrake or (not menus and Input.is_physical_key_pressed(KEY_SPACE))
		if stop:
			lever=0
			throttle=0.
		# A direct reversal brakes to a standstill before admitting steam.
		drive(dt,lever,stop or speed*lever<0.)
	elif stoking>0. or heat>BASE_FIRE:tend_fire(dt)
	pose(dt)

func at_tower()->bool:
	return absf(wrapf(distance,-route.length*.5,route.length*.5))<.49

func pose(dt:float):
	if not at_tower():track.filling=0.
	track.flow(dt)
	var frame:Transform3D=route.frame(distance,2.39*SCALE)
	# Roll around the outside rail with a damped, bounded spring. All axles
	# keep their arc-length coordinates even on the sharpest coastal turn.
	var lateral:float=route.curvature(distance)*speed*speed
	var target:=clampf(lateral*.051,-.307,.307)*smoothstep(6.8,13.3,absf(speed))
	var remaining:=minf(dt,.25)
	while remaining>0.:
		var step:=minf(remaining,.016)
		roll_rate+=((target-roll)*79.-roll_rate*9.1)*step
		roll=clampf(roll+roll_rate*step,-MAX_ROLL,MAX_ROLL)
		remaining-=step
	var pivot:=Vector3(-signf(roll)*route.GAUGE*.5,0,0)
	frame=frame.translated_local(pivot).rotated_local(Vector3.BACK,roll).translated_local(-pivot)
	engine.transform=frame.scaled_local(Vector3.ONE*SCALE)
	engine.animate(self,dt)
	sounds.boiler(self,dt)
	engine.lamp.visible=island.night

func camera(cam:Camera3D):
	if on_ladder:
		var rung:Vector3=track.tower_frame*Vector3(.77*smoothstep(.87,1.,climb),0,2.12)
		cam.global_position=Vector3(rung.x,ladder_height()+1.59+.031*sin(climb*PI*26),rung.z)
		var top:=smoothstep(.81,1.,climb)
		cam.rotation=Vector3(clampf(pitch-top*1.04,-1.41,1.3),look-top*.64,0)
		cam.fov=71.
		return
	if cab:
		var rock:=minf(1.,absf(speed)*.17)
		var eyes:=engine.cab.FLOOR+(1.982 if island.foot_view.actor.model==island.foot_view.actor.BASE else 2.098)
		var eye:=Vector3(foot.x,eyes+.016*sin(stride),foot.y)
		# Lean forward over the collar when looking down.
		var reach:=.185+.275*smoothstep(.41,1.23,-pitch)
		eye+=Vector3.FORWARD.rotated(Vector3.UP,look if walking else 0.)*reach
		eye.x=clampf(eye.x,-.82,.82)
		eye.z=clampf(eye.z,2.84,4.43)
		# Pass through the front section of the window, clear of the lamp and mullion.
		eye.z=lerpf(eye.z,3.111,smoothstep(0.,.39,lean))
		eye=eye.lerp(Vector3(1.39,3.185,3.111),smoothstep(.32,.93,lean))
		eye.z=lerpf(eye.z,2.643,smoothstep(.84,1.,lean))
		eye.y+=sin(distance*2.2)*.009*rock
		var glance:float=smoothstep(.01,.43,stoking)*(1.-smoothstep(1.,1.58,stoking))*(1.-lean)
		var view:=engine.cab.global_transform.translated_local(eye).orthonormalized()
		cam.global_transform=view.rotated_local(Vector3.UP,look+.127*lean+.29*glance).rotated_local(Vector3.RIGHT,pitch+.498*lean-.424*glance).rotated_local(Vector3.BACK,.006*rock*sin(distance*1.45))
		cam.fov=79.-lean*13.+smoothstep(8.,13.8,absf(speed))*6.
	else:
		# Aim ahead from the tender quarter and keep the horizon independent
		# of body roll. Lift clear of the roof when looking straight down the line.
		var moving:=smoothstep(1.,13.8,absf(speed))
		var trailing:=smoothstep(.53,.93,cos(look))
		var frame:Transform3D=route.frame(distance,2.39*SCALE)
		# Centre the engine at normal zoom and the crew at close quarters.
		var close:=(1.-smoothstep(5.,8.45,orbit_distance))*(1.-trailing)
		var aim:=Vector3(0,1.48+.64*trailing,1.23+.93*close-trailing*(1.43+moving*.65))
		var pivot:=frame*aim
		var lift:=smoothstep(.94,.999,cos(look))
		var angle:=lerpf(pitch,minf(pitch,-.35),lift)
		var radius:=orbit_distance+moving*.61
		var offset:=Basis(Vector3.UP,look)*Vector3(0,-sin(angle),cos(angle))*radius
		var eye:=pivot+frame.basis*offset
		# Round bends with the tender. A rigid boom sweeps through the
		# outside trees as soon as the front axle starts to turn.
		var follow:=smoothstep(.65,.85,cos(look))*(1.-smoothstep(9.25,12.,orbit_distance))
		if follow>0.:
			var aft:Transform3D=route.frame(distance-aim.z-offset.z,1.8)
			var along:=aft.origin+aft.basis.x*clampf(offset.x,-3.62,3.62)
			along.y+=aim.y+offset.y
			eye=eye.lerp(along,follow)
		var direction:=(eye-pivot)/radius
		for i in range(3,ceili(radius)+1):
			var probe:=pivot+direction*i
			var bank:float=island.game.land.height(Vector2(probe.x,probe.z))
			eye.y=maxf(eye.y,pivot.y+(bank+.42-pivot.y)*radius/i)
		eye.y=maxf(eye.y,island.game.ground_at(Vector2(eye.x,eye.z))+1.1)
		cam.global_position=eye
		cam.look_at(pivot)
		cam.fov=48.+3.*moving

func lever_label()->String:
	return ["REV","N","FWD"][lever+1]

func hud(ui,m:Vector2):
	var at:=Vector2(m.x,m.y*2.-36.)
	if on_ladder:
		var help:="W / S   Climb     F   Descend"
		if climb>=1.:help="E   Supply tender     F   Descend" if at_tower() else "Tender away     F   Descend"
		ui.text(help,at,16,ui.BONE,true)
		return
	var status:="STOPPED"
	if absf(speed)>.05:status="REVERSE" if speed<0. else "FORWARD"
	if turbo and lever!=0:status="TURBO"
	if braking:status="SLIDE" if locked else "BRAKE"
	if slip>.08:status="WHEELSLIP"
	var line:="1  Reverse    2  Neutral    3  Forward    Space  Brake    C  View"
	if controls<=0.:
		line="WASD  Walk    Space  Brake    T  Coal    R  Turbo    C  View" if walking else "Space  Brake    T  Coal    R  Turbo    H  Whistle    G  Bell    C  View"
	line+="    E  Window" if walking else "    E  Walk"
	if absf(speed)<.12:
		line+="    F  Leave"
		if at_tower():line+="    V  Refill"
	elif not walking and cab and controls>0.:line+="    Shift  Controls"
	if water<10.:line="Low water    ·    Stop and press V for reserve water"
	elif stoking>0.:line="Firing    /    %d shovels left"%coal
	elif absf(speed)<3. and not at_tower() and absf(wrapf(distance,-route.length*.5,route.length*.5))<7.:
		var offset:=wrapf(distance,-route.length*.5,route.length*.5)
		line="Water tower    /    %s %.1f m"%["Reverse" if offset>0. else "Forward",absf(offset)]
	elif handbrake:line="Space   Release handbrake"
	elif absf(roll)>.124:line="Hold on     /     Space   Brake"
	if cab:
		var target:=aimed_control()
		ui.h.draw_circle(m,2.,ui.GOLD if target else ui.BONE)
		if target=="Regulator":
			var left:="Neutral" if lever==1 else "Forward"
			var right:="Neutral" if lever==-1 else "Reverse"
			ui.text("Lever     /     Left click  "+left+"     Right click  "+right,m+Vector2(0,69),14,ui.GOLD,true)
		elif target:ui.text("Click   "+target,m+Vector2(0,28),14,ui.BONE,true)
	ui.text(line,at+Vector2(0,15),14,ui.BONE,true)
	var setting:=lever_label()
	ui.text("LEVER  %s    /    %s    /    %02d km/h    /    %d psi    /    %d%% water    /    %d%% fire    /    Coal ×%d"%[setting,status,roundi(absf(speed)*3.6),roundi(pressure),ceili(water),roundi(heat*100.),coal],at-Vector2(0,8),15,ui.GOLD,true)

func mute(value:bool):
	sounds.mute(value)

func _exit_tree():
	sounds.stop()
