extends Node3D
const EngineModel=preload("res://scripts/rail/engine.gd")
const Track=preload("res://scripts/rail/permanent_way.gd")
const SCALE=EngineModel.Route.SCALE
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
var joint_axles:=PackedFloat32Array()
var on_ladder:=false
var descending:=false
var climb:=0.
var foot:=Vector2(.12,4.21)
var stride:=0.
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
var beat:=AudioStreamPlayer3D.new()
var whistle:=AudioStreamPlayer3D.new()
var bell:=AudioStreamPlayer3D.new()
var fire:=AudioStreamPlayer3D.new()
var joint:=AudioStreamPlayer3D.new()
var slide:=AudioStreamPlayer3D.new()
var scoop:=AudioStreamPlayer3D.new()
var drain:=AudioStreamPlayer3D.new()
var rolling:=AudioStreamPlayer3D.new()
var voices:=[beat,whistle,bell,fire,joint,slide,scoop,drain,rolling]
var audio:=DisplayServer.get_name()!="headless"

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
	walking=riding and cab and data.get("walking",false)
	add_child(track)
	track.build(route,island.game.land)
	add_child(engine)
	track.install_valve(engine.cab.parts.TowerValve)
	for axle in EngineModel.DRIVER_AXLES:joint_axles.append(-axle*SCALE)
	for side in [-1.,1.]:
		for axle in [-.336,.336]:
			joint_axles.append(-EngineModel.DRAWBAR+side*EngineModel.TRUCK_PIVOT+axle)
	for i in voices.size():
		var voice:AudioStreamPlayer3D=voices[i]
		engine.add_child(voice)
		voice.position=Vector3(0,1.8,0)
		voice.stream=load("res://assets/rail/"+["beat","whistle","bell","fire","joint","slide","stoke","drain","rolling"][i]+".wav")
		voice.unit_size=4.8
		voice.max_db=-8.
		voice.max_distance=92.
		voice.volume_db=[-9.,-10.,-12.,-14.,-9.,-20.,-8.,-60.,-60.][i]
	beat.position=engine.smoke.STACK/SCALE
	drain.position=Vector3(0,.35,-1.68)/SCALE
	rolling.position=Vector3(0,.25,2.04)/SCALE
	joint.max_polyphony=4
	beat.max_polyphony=3
	fire.finished.connect(fire.play.bind(0.))
	if audio:fire.play()
	pose(0.)
	if riding:set_view(cab)

func snapshot()->Dictionary:
	return {"walking":walking,"coal":coal,"heat":heat,"stoking":stoking,"line":1,"distance":distance,"pressure":pressure,"water":water,"aboard":riding,"cab":cab}

func position_2d()->Vector2:
	return Vector2(engine.position.x,engine.position.z)

func occupies(p:Vector2,margin:float)->bool:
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
		if absf(pos.y)<1.6 and absf(pos.x)<.88+margin and absf(pos.z)<1.4+margin:return true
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
	look=.01 if cab else .55
	pitch=(-.388 if walking else -.298) if cab else -.105
	controls=6.

func board():
	riding=true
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
	foot=(foot+v*dt*1.47).clamp(Vector2(-.674,2.94),Vector2(.674,4.274))
	stride+=v.length()*dt*9.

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
		if audio:scoop.play()

# Pick physical controls in the moving cab's own coordinate system.
func aimed_control()->String:
	if not cab or lean>.1:return ""
	var cam:Camera3D=island.game.camera
	var origin:=engine.cab.to_local(cam.global_position)
	var forward:Vector3=engine.cab.global_basis.inverse()*-cam.global_basis.z
	if forward.z>-.2:return ""
	var p:=origin+forward*((2.52-origin.z)/forward.z)
	var xy:=Vector2(p.x,p.y)
	if absf(p.x)<.33 and absf(p.y-1.739)<.17:return "Fire doors"
	if xy.distance_to(Vector2(.625,1.845))<.2:return "Brake"
	if xy.distance_to(Vector2(-.799,2.594))<.19:return "Whistle"
	if xy.distance_to(Vector2(0,2.349))<.096:return "Turbo"
	if xy.distance_to(Vector2(0,2.081))<.245:return "Regulator"
	return ""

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
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		match aimed_control():
			"Fire doors":key=KEY_X
			"Whistle":key=KEY_H
			"Brake":handbrake=not handbrake
			"Regulator":key=KEY_E
			"Turbo":key=KEY_R
	match key:
		KEY_F:leave()
		KEY_C:
			if walking:walking=false
			set_view(not cab)
		KEY_E:
			walking=not walking
			if walking:foot=Vector2(.45,3.96)
			set_view(true)
		KEY_H:
			engine.cab.pull=1.
			if audio:whistle.play()
			pressure=maxf(0.,pressure-2.5)
		KEY_G:
			if audio:bell.play()
		KEY_T:stoke()
		KEY_X:
			if stoking==0.:hatch_open=not hatch_open
		KEY_R:turbo=not turbo
		KEY_SPACE:handbrake=false
		KEY_V:fill()
		KEY_ESCAPE,KEY_F2,KEY_F3,KEY_B:return false
	return true

func park():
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
	slide.stop()
	drain.stop()
	rolling.stop()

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
	fire.volume_db=-16.+heat*6.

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
	if audio:
		var stroke:=TAU*EngineModel.DRIVER_RADIUS*SCALE/4.
		if absf(throttle)>.04 and not stop and floori(wheel_travel/stroke)!=floori(before/stroke):
			beat.pitch_scale=.84+.027*absf(wheel_speed)
			beat.volume_db=-15.+4.*absf(throttle)-smoothstep(7.,22.,absf(speed))*2.5
			beat.play()
		# A closed line has an integer number of rail lengths, even at the seam.
		var spacing:float=route.joint_spacing()
		for i in joint_axles.size():
			var offset:float=joint_axles[i]
			if floori((old+offset)/spacing)==floori((distance+offset)/spacing):continue
			joint.volume_db=-19.+minf(absf(speed),8.)-(4. if i>=EngineModel.DRIVER_AXLES.size() else 0.)
			joint.pitch_scale=.86+.068*(i%3)+absf(speed)*.015
			joint.play()
		if slip>.015 or skid>.015:
			slide.volume_db=-21.+maxf(10.*skid,7.*slip)
			slide.pitch_scale=1.14+.036*absf(wheel_speed) if slip>0. else .71+absf(speed)*.047
			if not slide.playing:slide.play()
		elif slide.playing:slide.stop()
		var steam:=drain_strength()
		if steam>.025:
			drain.volume_db=-16.+linear_to_db(steam)
			drain.pitch_scale=.87+.21*heat+.12*slip
			if not drain.playing:drain.play()
		elif drain.playing:drain.stop()
		var pace:=absf(speed)/TOP_SPEED
		if pace>.018:
			rolling.volume_db=-13.+linear_to_db(sqrt(pace))
			rolling.pitch_scale=.66+.63*pace
			if not rolling.playing:rolling.play()
		elif rolling.playing:rolling.stop()

func advance(dt:float):
	var game=island.game
	var menus:bool=island.pack or game.hud.large
	if on_ladder and not menus:
		climb_step(dt,-1. if descending else game.key(KEY_W,KEY_UP)-game.key(KEY_S,KEY_DOWN))
	if riding:
		controls=maxf(0.,controls-dt)
		var controls_view:=Input.is_physical_key_pressed(KEY_SHIFT) or stoking>0.
		lean=move_toward(lean,1. if cab and not walking and not controls_view else 0.,dt*3.8)
		var power:float=game.key(KEY_W,KEY_UP)-game.key(KEY_S,KEY_DOWN)
		if walking and not menus:
			walk_cab(dt,Vector2(game.key(KEY_D,KEY_RIGHT)-game.key(KEY_A,KEY_LEFT),-power))
		var stop:bool=Input.is_physical_key_pressed(KEY_SPACE) or menus or handbrake
		drive(dt,0. if menus or walking else power,stop)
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
		var eye:=Vector3(foot.x,3.235+.016*sin(stride),foot.y) if walking else Vector3(.551,3.19,3.89)
		# Pass through the front section of the window, clear of the lamp and mullion.
		eye.z=lerpf(eye.z,3.111,smoothstep(0.,.39,lean))
		eye=eye.lerp(Vector3(1.39,3.185,3.111),smoothstep(.32,.93,lean))
		eye.z=lerpf(eye.z,2.643,smoothstep(.84,1.,lean))
		eye.y+=sin(distance*2.2)*.009*rock
		var glance:float=smoothstep(.01,.43,stoking)*(1.-smoothstep(1.,1.58,stoking))*(1.-lean)
		var view:=engine.cab.global_transform.translated_local(eye).orthonormalized()
		cam.global_transform=view.rotated_local(Vector3.UP,look+.127*lean+.29*glance).rotated_local(Vector3.RIGHT,pitch+.186*lean-.424*glance).rotated_local(Vector3.BACK,.006*rock*sin(distance*1.45))
		cam.fov=79.-lean*13.+smoothstep(8.,13.8,absf(speed))*6.
	else:
		# Aim ahead from the tender quarter and keep the horizon independent
		# of body roll. Lift clear of the roof when looking straight down the line.
		var moving:=smoothstep(1.,13.8,absf(speed))
		var trailing:=smoothstep(.53,.93,cos(look))
		var frame:Transform3D=route.frame(distance,2.39*SCALE)
		var aim:=Vector3(0,1.49+.63*trailing,1.26-trailing*(1.46+moving*.65))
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

func hud(ui,m:Vector2):
	var at:=Vector2(m.x,m.y*2.-36.)
	if on_ladder:
		var help:="W / S   Climb     F   Descend"
		if climb>=1.:help="E   Supply tender     F   Descend" if at_tower() else "Tender away     F   Descend"
		ui.text(help,at,16,ui.BONE,true)
		return
	var status:="SLIDE" if locked else ("BRAKE" if braking else "REVERSE" if speed<-.05 else "TURBO" if turbo else "FORWARD" if speed>.05 else "STOPPED")
	if slip>.08:status="WHEELSLIP"
	var line:="W / S   Drive     Space   Brake     R   Turbo     C   View     E   Walk"
	if walking:line="WASD   Walk     E   Drive     T   Coal     X   Fire doors     F   Leave"
	elif controls<=0.:line="T   Coal      R   Turbo      H   Whistle      G   Bell      C   View      E   Walk"
	if absf(speed)<.12:
		if not walking:line="W / S   Drive     T   Coal     R   Turbo     E   Walk     C   View     F   Leave"
		if at_tower():line+="     V   Refill"
	elif not walking and cab and controls>0.:line+="     Shift   Controls"
	if water<10.:line="Low water    ·    Stop and press V for reserve water"
	elif stoking>0.:line="Firing    /    %d shovels left"%coal
	elif absf(speed)<3. and not at_tower() and absf(wrapf(distance,-route.length*.5,route.length*.5))<7.:
		var offset:=wrapf(distance,-route.length*.5,route.length*.5)
		line="Water tower    /    %s %.1f m"%["Reverse" if offset>0. else "Forward",absf(offset)]
	elif handbrake:line="Space   Release handbrake"
	elif absf(roll)>.124:line="Hold on     /     Space   Brake"
	if cab:
		var target:="" if stoking>0. else aimed_control()
		ui.h.draw_circle(m,2.,ui.GOLD if target else ui.BONE)
		if target:ui.text("Click   "+target,m+Vector2(0,28),14,ui.BONE,true)
	ui.text(line,at+Vector2(0,15),14,ui.BONE,true)
	ui.text("%s    /    %02d km/h    /    %d psi    /    %d%% water    /    %d%% fire    /    Coal ×%d"%[status,roundi(absf(speed)*3.6),roundi(pressure),ceili(water),roundi(heat*100.),coal],at-Vector2(0,8),15,ui.GOLD,true)

func mute(value:bool):
	for voice in voices:voice.stream_paused=value

func _exit_tree():
	for voice in voices:voice.stop()
