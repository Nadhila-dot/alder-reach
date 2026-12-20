extends RefCounted

# Four strokes per revolution. Keep slow blasts discrete, then let the audio
# clock play whole revolutions, even when the renderer misses a frame.
const RATES=[8,13,20]
const CYCLE=16
var enabled:=DisplayServer.get_name()!="headless"
var voices:Array[AudioStreamPlayer3D]=[]
var beats:Array[AudioStreamPlayer3D]=[]
var running:Array[AudioStreamPlayer3D]=[]
var joints:Array[AudioStreamPlayer3D]=[]
var offsets:=PackedFloat32Array()
var whistle:AudioStreamPlayer3D
var bell:AudioStreamPlayer3D
var fire:AudioStreamPlayer3D
var scoop:AudioStreamPlayer3D
var idle:AudioStreamPlayer3D
var drain:AudioStreamPlayer3D
var slide:AudioStreamPlayer3D
var rolling:AudioStreamPlayer3D

func voice(parent:Node3D,at:Vector3,id:String,reach:float,gain:=0.)->AudioStreamPlayer3D:
	var v:=AudioStreamPlayer3D.new()
	v.stream=load("res://assets/rail/"+id+".wav")
	v.position=at
	v.unit_size=reach
	v.max_distance=100.
	v.max_db=-5.
	v.panning_strength=.63
	v.volume_linear=gain
	parent.add_child(v)
	voices.append(v)
	return v

func setup(t):
	var engine=t.engine
	var stack:Vector3=engine.smoke.STACK/t.SCALE
	var footplate:=Vector3(0,1.74,2.52)
	whistle=voice(engine,Vector3(-.25,2.33,.74)/t.SCALE,"whistle",5.4,.37)
	bell=voice(engine,Vector3(0,2.34,-.67)/t.SCALE,"bell",4.5,.31)
	bell.max_polyphony=2
	fire=voice(engine.cab,footplate,"fire",1.65)
	scoop=voice(engine.cab,footplate,"stoke",1.85,.25)
	idle=voice(engine,Vector3(0,1.42,.51)/t.SCALE,"idle",3.2)
	drain=voice(engine,Vector3(0,.35,-1.68)/t.SCALE,"drain",4.5)
	slide=voice(engine,Vector3(0,.14,.13)/t.SCALE,"slide",4.1)
	rolling=voice(engine,Vector3(0,.25,2.04)/t.SCALE,"rolling",2.95)
	for rate in RATES:running.append(voice(engine,stack,"run_"+str(rate),5.7))
	for i in engine.DRIVER_AXLES.size():
		var z:float=engine.DRIVER_AXLES[i]
		beats.append(voice(engine,stack,"beat"+suffix(i),5.7))
		joints.append(voice(engine,Vector3(0,.15,z),"joint"+suffix(i),3.6))
		offsets.append(-z*t.SCALE)
	for truck in [-1.,1.]:
		for axle in [-.336,.336]:
			var z:float=truck*engine.TRUCK_PIVOT+axle
			var index:=posmod(-1-joints.size(),beats.size())
			joints.append(voice(engine.tender,Vector3(0,.12,z),"joint"+suffix(index),3.35))
			offsets.append(-engine.DRAWBAR-z)

func suffix(i:int)->String:
	return "" if i==0 else "_"+str(i+1)

func play(v:AudioStreamPlayer3D):
	if enabled:v.play()

# Crossfade in amplitude. Hysteresis avoids starting and stopping voices
# repeatedly around a band edge. The WAV loops have their seams baked in.
func mix(v:AudioStreamPlayer3D,gain:float,pitch:float,dt:float,start:=0.):
	var level:=lerpf(v.volume_linear,gain,1.-exp(-dt*24.))
	v.volume_linear=level
	v.pitch_scale=pitch
	if level<.0005 and gain==0.:
		if v.playing:v.stop()
	elif not v.playing and level>.001:
		v.play(start)

func boiler(t,dt:float):
	if not enabled:return
	var open:float=clampf((-t.engine.cab.parts.LeftDoor.position.x)/.209,0.,1.)
	mix(fire,(.058+.087*t.heat)*(1.+1.65*open),.89+.15*t.heat,dt)
	mix(idle,.052*clampf(t.pressure/110.,0.,1.)*(1.-smoothstep(.3,4.,absf(t.speed))),.95,dt)

func drive(t,dt:float,previous:float,previous_rim:float):
	if not enabled:return
	var pace:float=absf(t.speed)/t.TOP_SPEED
	var hz:float=absf(t.wheel_speed)/t.STROKE
	var phase:float=t.wheel_travel/t.STROKE
	var power:float=absf(t.throttle)*minf(t.water/6.,1.) if not t.braking else 0.
	var effort:=power*clampf(t.pressure/110.,.2,1.12)
	var inside:bool=t.cab and t.riding
	var stack:=effort*(.27 if inside else .43)
	var blend:=smoothstep(5.,7.8,hz)
	var step:=floori(phase)
	if stack>.003 and blend<1. and step!=floori(previous_rim/t.STROKE):
		var stroke:=posmod(step,beats.size())
		var v:=beats[stroke]
		v.pitch_scale=.9+.033*hz
		v.volume_linear=stack*(1.-blend)*[1.19,.96,1.06,.93][stroke]
		v.play()
	var middle:=smoothstep(8.,12.7,hz)
	var fast:=smoothstep(13.,19.7,hz)
	var weights:=Vector3(blend-middle,middle-fast,fast)
	for i in running.size():
		var rate:float=RATES[i]
		var start:=fposmod(phase*signf(t.wheel_speed),CYCLE)/rate
		mix(running[i],stack*sqrt(weights[i]),clampf(hz/rate,.65,1.25),dt,start)

	# Joint pairs follow axle position, even if the drivers spin or lock.
	var spacing:float=t.route.joint_spacing()
	for i in offsets.size():
		var joint:=floori((t.distance+offsets[i])/spacing)
		if joint==floori((previous+offsets[i])/spacing):continue
		var v:=joints[i]
		v.volume_linear=(.11+.25*sqrt(pace))*(.76 if i>=beats.size() else 1.)
		v.pitch_scale=.93+.08*pace+.023*posmod(i*3+joint,5)
		v.play()
	var slip:float=maxf(t.slip*.46,t.skid)
	mix(slide,(.117 if inside else .201)*slip,.78+.19*pace+.23*t.slip,dt)
	mix(drain,.165*t.drain_strength(),.88+.11*t.heat+.06*t.slip,dt)
	mix(rolling,(.19 if inside else .34)*sqrt(pace),.68+.48*pace,dt)

func park():
	for v in running+[rolling,slide,drain]:
		v.stop()
		v.volume_linear=0.

func mute(value:bool):
	for v in voices:v.stream_paused=value

func stop():
	for v in voices:v.stop()
