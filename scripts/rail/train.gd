extends Node3D
const EngineModel=preload("res://scripts/rail/engine.gd")
const Track=preload("res://scripts/rail/permanent_way.gd")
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
var controls:=0.
var beat:=AudioStreamPlayer3D.new()
var whistle:=AudioStreamPlayer3D.new()
var bell:=AudioStreamPlayer3D.new()
var fire:=AudioStreamPlayer3D.new()
var voices:=[beat,whistle,bell,fire]
var audio:=DisplayServer.get_name()!="headless"

func setup(world,data:Dictionary):
	island=world
	route=island.game.land.railway
	# Old distances belonged to a different circuit. Park those saves at the quay.
	distance=data.get("distance",0.) if data.get("line",0)==1 else 0.
	pressure=data.get("pressure",116.)
	water=data.get("water",91.)
	riding=data.get("aboard",false)
	cab=data.get("cab",true)
	add_child(track)
	track.build(route,island.game.land)
	add_child(engine)
	for i in voices.size():
		var voice:AudioStreamPlayer3D=voices[i]
		engine.add_child(voice)
		voice.position=Vector3(0,1.8,0)
		voice.stream=load("res://assets/rail/"+["beat","whistle","bell","fire"][i]+".wav")
		voice.unit_size=6.
		voice.max_distance=92.
		voice.volume_db=[-16.,-10.,-13.,-9.][i]
	fire.finished.connect(fire.play.bind(0.))
	if audio:fire.play()
	pose(0.)
	if riding:set_view(cab)

func snapshot()->Dictionary:
	return {"line":1,"distance":distance,"pressure":pressure,"water":water,"aboard":riding,"cab":cab}

func position_2d()->Vector2:
	return Vector2(engine.position.x,engine.position.z)

func occupies(p:Vector2,margin:float)->bool:
	if not is_inside_tree():return false
	if track.blocks(p,margin):return true
	if riding or p.distance_squared_to(position_2d())>145.:return false
	var at:Vector3=island.game.land.at(p)
	var local:=engine.to_local(at)
	var rear:=engine.tender.to_local(at)
	return (absf(local.y)<2. and absf(local.x)<1.3+margin and local.z> -5.2-margin and local.z<3.65+margin) or (absf(rear.y)<2. and absf(rear.x)<1.08+margin and absf(rear.z)<2.75+margin)

func can_board()->bool:
	if riding or island.game.driving:return false
	var p:Vector2=island.game.walker
	var local:=engine.to_local(island.game.land.at(p))
	return absf(local.y)<2.3 and absf(local.x)<3.6 and absf(local.z-2.78)<2.85

func set_view(inside:bool):
	cab=inside
	lean=0.
	look=-.04 if cab else 2.29
	pitch=-.22 if cab else -.29
	controls=6.

func board():
	riding=true
	island.intro=0.
	island.game.hud.visible=true
	island.game.step_offset=0.
	island.game.walking_speed=0.
	island.game.speed=0.
	set_view(true)
	island.save()

func leave():
	var game=island.game
	if absf(speed)>.12:
		game.hud.notice("Hold Space to stop before leaving")
		return
	for z in [3.38,2.66,1.18,-1.2,-3.5]:
		for x in [1.94,-1.94,2.64,-2.64]:
			var q:=engine.to_global(Vector3(x,0,z))
			var p:=Vector2(q.x,q.z)
			if not game.can_walk(p) or absf(game.ground_at(p)-q.y)>1.24:continue
			var rear:=engine.tender.to_local(q)
			if absf(rear.x)<1.35 and absf(rear.z)<3.:continue
			riding=false
			speed=0.
			throttle=0.
			game.walker=p
			game.view_yaw=atan2(p.x-engine.position.x,p.y-engine.position.z)
			game.pitch=-.075
			game.update_camera(0.)
			island.save()
			return
	game.hud.notice("Move onto solid ground to step off")

func handle(event:InputEvent,key:int)->bool:
	if not riding:
		if key==KEY_F and can_board():
			board()
			return true
		return false
	if event is InputEventMouseMotion:
		look-=event.relative.x*.003
		if cab:look=clampf(look,-1.48,1.48)
		pitch=clampf(pitch-event.relative.y*.003,-.92,.58 if cab else -.05)
	match key:
		KEY_F:leave()
		KEY_C:set_view(not cab)
		KEY_H:
			engine.pull=1.
			if audio:whistle.play()
			pressure=maxf(0.,pressure-2.5)
		KEY_G:
			if audio:bell.play()
		KEY_T:
			pressure=minf(150.,pressure+21.)
			island.game.hud.notice("Coal on the fire   ·   %d psi"%pressure)
		KEY_V:
			if absf(speed)<.12:
				water=100.
				if at_tower():
					track.filling=2.7
					island.game.hud.notice("Bellwether Quay    /    Tender full")
				else:island.game.hud.notice("Water tanks full")
			else:island.game.hud.notice("Stop to fill the water tanks")
		KEY_ESCAPE,KEY_F2,KEY_F3,KEY_B:return false
	return true

func drive(dt:float,power:float,stop:bool):
	braking=stop
	throttle=move_toward(throttle,0. if stop else power,dt*2.)
	var effort:=absf(throttle)
	var old:=distance
	# Automatic firing gives the driver a sustainable cruising pressure.
	pressure=clampf(pressure+dt*((6.5 if pressure<126. else 0.)-effort*5.3-absf(speed)*.24),0.,155.)
	var target:=throttle*9.6*clampf(pressure/120.,.15,1.08)*minf(1.,water/6.)
	if stop or water<=0.:
		speed=move_toward(speed,0.,dt*4.3)
	else:
		var slope:float=engine.basis.z.y
		speed=move_toward(speed,target,dt*(1.75 if power!=0. else .63))
		speed+=slope*dt*minf(3.,absf(speed))
	distance+=speed*dt
	if not route.closed:
		distance=clampf(distance,0.,route.length)
		if distance==0. or distance==route.length:speed=0.
	water=maxf(0.,water-absf(distance-old)*.038)
	var stroke:=TAU*EngineModel.DRIVER_RADIUS/4.
	if audio and floori(distance/stroke)!=floori(old/stroke):
		beat.pitch_scale=.85+.027*absf(speed)
		beat.play()

func advance(dt:float):
	if riding:
		controls=maxf(0.,controls-dt)
		var game=island.game
		lean=move_toward(lean,1. if cab and Input.is_physical_key_pressed(KEY_SHIFT) else 0.,dt*3.)
		var power:float=game.key(KEY_W,KEY_UP)-game.key(KEY_S,KEY_DOWN)
		drive(dt,power if not island.pack and not game.hud.large else 0.,Input.is_physical_key_pressed(KEY_SPACE) or island.pack or game.hud.large)
	pose(dt)

func at_tower()->bool:
	return absf(wrapf(distance,-route.length*.5,route.length*.5))<.45

func pose(dt:float):
	if not at_tower():track.filling=0.
	track.flow(dt)
	engine.transform=route.frame(distance,2.39)
	engine.animate(self,dt)
	engine.lamp.visible=island.night

func camera(cam:Camera3D):
	var pose:=engine.global_transform
	if cab:
		var rock:=minf(1.,absf(speed)*.17)
		var eye:=Vector3(.44,2.81,3.54).lerp(Vector3(1.53,2.855,2.69),smoothstep(0.,1.,lean))
		eye.y+=sin(distance*2.2)*.009*rock
		cam.global_transform=pose.translated_local(eye).rotated_local(Vector3.UP,look+.12*lean).rotated_local(Vector3.RIGHT,pitch+.108*lean).rotated_local(Vector3.BACK,.006*rock*sin(distance*1.45))
		cam.fov=76.-lean*12.
	else:
		var pivot:=pose*Vector3(0,1.79,1.73)
		var back:=Basis(Vector3.UP,look)*Vector3(0,-sin(pitch),cos(pitch))
		var direction:=pose.basis*back
		var eye:=pivot+direction*14.8
		# Raise the orbit above the cut if a bank lies between engine and camera.
		for i in range(4,15):
			var probe:=pivot+direction*i
			var bank:float=island.game.land.height(Vector2(probe.x,probe.z))
			eye.y=maxf(eye.y,pivot.y+(bank+.42-pivot.y)*14.8/i)
		eye.y=maxf(eye.y,island.game.ground_at(Vector2(eye.x,eye.z))+1.1)
		cam.global_position=eye
		cam.look_at(pivot)
		cam.fov=56.

func hud(ui,m:Vector2):
	var at:=Vector2(m.x,m.y*2.-56.)
	var extra:=28. if absf(speed)<.12 else 0.
	ui.h.draw_rect(Rect2(at-Vector2(342.,32.+extra),Vector2(684.,64.+extra)),Color(.019,.028,.028,.78))
	var status:="BRAKE" if braking else ("REVERSE" if speed<-.05 else "FORWARD" if speed>.05 else "STOPPED")
	var line:="W / S   Drive     Space   Brake     H   Whistle     G   Bell     C   View     F   Leave"
	if water<10.:line="Low water    ·    Stop and press V to refill"
	elif controls<=0. and absf(speed)>.12:line="H    Whistle        C    View        Space    Brake" + ("        Shift    Lean out" if cab else "")
	ui.text(line,at+Vector2(0,19),15,ui.BONE,true)
	ui.text("%s    /    %02d km/h    /    %d psi    /    %d%% water"%[status,roundi(absf(speed)*3.6),roundi(pressure),ceili(water)],at-Vector2(0,10),16,ui.GOLD,true)
	if absf(speed)<.12:
		ui.text("T   Stoke fire     V   "+("Use tower" if at_tower() else "Fill water")+("     Shift   Lean out" if cab else ""),at-Vector2(0,37),15,ui.BONE,true)

func mute(value:bool):
	for voice in voices:voice.stream_paused=value

func _exit_tree():
	for voice in voices:voice.stop()
