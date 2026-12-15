extends Node3D

const Visitor=preload("res://scripts/visitor.gd")
const Journal=preload("res://scripts/keeper.gd")
const Land=preload("res://scripts/land.gd")
enum Mode { OFF, EERIE, HUNTED, MYSTERY, ALL }
const MODES=["Off","Eerie","Hunted","Mystery","All"]
const HINTS=[
	"Explore the valley as usual.",
	"Fog, footsteps and a distant figure.",
	"A creature follows you. Includes jump scares.",
	"Follow four lamps to uncover the keeper’s story.",
	"Follow the lamps while being hunted. Includes jump scares."
]
enum Phase { HIDDEN, WATCHING, PURSUIT, LUNGE }

var game
var mode:int
var journal:Journal
var reading:bool:
	get:return journal!=null and journal.page>=0
var visitor:=Visitor.new()
var beam:=SpotLight3D.new()
var steps:=AudioStreamPlayer3D.new()
var sting:AudioStreamPlayer
var rng:=RandomNumberGenerator.new()
var phase:=Phase.HIDDEN
var time_left:=3.2
var footfall:=1.25
var clock:=0.
var side:=1.
var blocked:=0.
var pursuing:bool:
	get:return mode==Mode.HUNTED or mode==Mode.ALL

func setup(world,profile:int):
	game=world
	mode=profile
	rng.randomize()
	visitor.visible=false
	add_child(visitor)
	beam.light_color=Color("ffe2af")
	beam.spot_attenuation=1.1
	beam.spot_angle_attenuation=1.8
	beam.shadow_enabled=false
	add_child(beam)
	_light()
	steps.stream=preload("res://assets/sound/step.wav")
	steps.max_distance=38.
	steps.unit_size=8.
	steps.max_db=-7.
	add_child(steps)
	if pursuing:
		sting=AudioStreamPlayer.new()
		sting.stream=_sting()
		add_child(sting)
	if mode==Mode.MYSTERY or mode==Mode.ALL:
		journal=Journal.new()
		add_child(journal)
		journal.setup(game)

func _light():
	if game.driving:
		beam.transform=game.car.transform*Transform3D(Basis(Vector3.RIGHT,-.1),Vector3(0,1.04,-2.22))
		beam.spot_range=36.
		beam.spot_angle=33.
		beam.light_energy=7.8
	else:
		beam.transform=game.camera.transform.translated_local(Vector3(.15,-.14,-.12))
		beam.spot_range=22.
		beam.spot_angle=28.
		beam.light_energy=5.4

func mute(value:bool):
	steps.stream_paused=value
	if sting:sting.stream_paused=value

func _exit_tree():
	steps.stop()
	if sting:sting.stop()

func _volume()->float:
	return game.session.volume if game.session else .55

# A short falling bowed tone with a frayed attack, generated only for the hunt.
static func _sting()->AudioStreamWAV:
	var wav:=AudioStreamWAV.new()
	wav.mix_rate=22050
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	var bytes:=PackedByteArray()
	bytes.resize(wav.mix_rate*2)
	var random:=RandomNumberGenerator.new()
	random.seed=715
	for i in wav.mix_rate:
		var t:=float(i)/wav.mix_rate
		var angle:=TAU*(69.*t+7.8*(1.-exp(-t*14.)))
		var sound:=sin(angle)+.63*sin(angle*2.04)+.29*sin(angle*5.37)
		sound+=random.randf_range(-.77,.77)*exp(-t*17.)
		var envelope:=smoothstep(0.,.012,t)*exp(-4.*t)*(1.-smoothstep(.85,1.,t))
		bytes.encode_s16(2*i,roundi(11000.*sound*envelope))
	wav.data=bytes
	return wav

func _safe(p:Vector2)->bool:
	if Land.edge_distance(p)<.7:return false
	var h:float=game.land.height(p)
	return h>.2 and not game.land.steep(p,1.15) and game.land.clear(p,.29,h+.2)

# Prefer a visible gap by the roadside. Never stand in the driving lane.
func _appear(actor:Vector2)->bool:
	var facing:Vector2=game.forward(game.view_yaw)
	var eye:Vector3=game.camera.position
	var best:=INF
	var spot:=Vector2.ZERO
	for i in 40:
		var angle:=rng.randf_range(.18,.64)*(1. if i%2 else -1.)
		var p:=actor+facing.rotated(angle)*rng.randf_range(12.,22.)
		if not _safe(p):continue
		var road:float=game.land.road(p)
		if road<3.2 or Land.BRIDGE.has_point(p):continue
		var face:Vector3=game.land.at(p)+Vector3.UP*1.9
		var score:=absf(road-5.)*.11+absf(angle-.32*side)
		if score>=best or game.forest.soil.intersects(eye,face):continue
		var clear:=true
		for j in range(1,24):
			var q:=eye.lerp(face,j/24.)
			var xz:=Vector2(q.x,q.z)
			if q.y<game.land.height(xz)+.26 or not game.land.clear(xz,.1,q.y):
				clear=false
				break
		if clear:
			best=score
			spot=p
	if best==INF:return false
	visitor.position=game.land.at(spot)
	visitor.visible=true
	phase=Phase.WATCHING
	time_left=3.8 if pursuing else 7.
	blocked=0.
	side=-side
	return true

func _vanish():
	visitor.visible=false
	visitor.transform=Transform3D.IDENTITY
	phase=Phase.HIDDEN
	time_left=rng.randf_range(18.,33.) if pursuing else rng.randf_range(10.,21.)
	footfall=time_left-2.1

func _step_toward(actor:Vector2,dt:float):
	var p:=Vector2(visitor.position.x,visitor.position.z)
	var bearing:=p.direction_to(actor)
	var seen:float=game.forward(game.view_yaw).dot(-bearing)
	var pace:=lerpf(5.2,1.66,smoothstep(.52,.95,seen))
	for turn:float in [0.,.61,-.61,1.18,-1.18]:
		var dest:=p+bearing.rotated(turn)*minf(.36,dt*pace)
		if not _safe(dest):continue
		var next:Vector3=game.land.at(dest)
		if absf(next.y-visitor.position.y)>.39:continue
		visitor.position=next
		blocked=0.
		return
	blocked+=dt

func _footsteps():
	if phase==Phase.HIDDEN:
		# An extra pair of footsteps keeps going after the player stops.
		var offset:=Vector3(side*rng.randf_range(2.,4.5),-1.,3.3)
		steps.position=game.camera.transform*offset
	else:
		steps.position=visitor.position+Vector3.UP*.25
	steps.pitch_scale=rng.randf_range(.53,.79)
	steps.volume_db=-4.+linear_to_db(maxf(.00001,_volume()))
	if DisplayServer.get_name()!="headless" and _volume()>0.:steps.play()
	footfall=rng.randf_range(.38,.56) if phase==Phase.PURSUIT else rng.randf_range(.71,1.13)

func advance(dt:float):
	dt=minf(dt,.12)
	clock+=dt
	_light()
	if journal:journal.flicker(clock)
	time_left-=dt
	footfall-=dt
	var actor:Vector2=game.here if game.driving else game.walker
	if footfall<=0. and phase!=Phase.LUNGE:_footsteps()
	if phase==Phase.HIDDEN:
		if time_left>0.:return
		if not _appear(actor):
			time_left=2.
			return
	var distance:=Vector2(visitor.position.x,visitor.position.z).distance_to(actor)
	if phase!=Phase.LUNGE:
		if distance>46. or blocked>2. or (not pursuing and distance<7.):
			_vanish()
			return
		var eye:Vector3=game.camera.position
		if Vector2(eye.x-visitor.position.x,eye.z-visitor.position.z).length()>.1:
			visitor.look_at(Vector3(eye.x,visitor.position.y,eye.z))
		visitor.pose(clock,phase==Phase.PURSUIT)
		if phase==Phase.WATCHING and time_left<=0.:
			if not pursuing:
				_vanish()
				return
			phase=Phase.PURSUIT
			time_left=23.
		if phase==Phase.PURSUIT:
			if time_left<=0.:
				_vanish()
				return
			if distance<(3.1 if game.driving else 1.65):
				phase=Phase.LUNGE
				time_left=.7
				sting.volume_db=-7.+linear_to_db(maxf(.00001,_volume()))
				if DisplayServer.get_name()!="headless" and _volume()>0.:sting.play()
			else:
				_step_toward(actor,dt)
	if phase==Phase.LUNGE:
		if time_left<=0.:
			_vanish()
			return
		# Bring the mask up to the lens. No flashing overlay or camera shake.
		var reach:=.74+1.65*pow(maxf(0.,(time_left-.49)/.21),2.)+.3*maxf(0.,.24-time_left)
		var turn:=Basis(Vector3.UP,PI).rotated(Vector3.BACK,.081*sin(clock*16.))
		visitor.transform=game.camera.transform*Transform3D(turn,Vector3(0.,0.,-reach)-turn*visitor.head.position)

func has_target()->bool:
	return journal!=null and journal.has_target()

func target()->Vector2:
	return journal.target()

func interact(reopen:bool):
	if journal and phase!=Phase.LUNGE and journal.open(reopen):
		game.sound.mute(true)
		mute(true)
		if phase!=Phase.HIDDEN:_vanish()

func journal_key(key:Key):
	journal.handle_key(key)
	if not reading:
		game.sound.mute(false)
		mute(false)

func draw_hud(hud,actor:Vector2):
	if journal:journal.draw_hud(hud,actor)
