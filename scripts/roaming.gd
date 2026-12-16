extends Node3D

const Visitor=preload("res://scripts/visitor.gd")
const Journal=preload("res://scripts/keeper.gd")
const Land=preload("res://scripts/land.gd")
const Site=preload("res://scripts/haunt_site.gd")
const Page=preload("res://scripts/keeper_page.gd")
enum Mode { OFF, EERIE, HUNTED, MYSTERY, ALL, SITES }
const MODES=["Off","Eerie","Hunted","Mystery","All","Sites"]
const HINTS=[
	"Explore the valley as usual.",
	"Fog, footsteps and a distant figure.",
	"A creature follows you. Includes jump scares.",
	"Follow four lamps to uncover the keeper’s story.",
	"Follow the lamps while being hunted. Includes jump scares.",
	"Five haunted places with local fog, sounds and jump scares."
]
enum Phase { HIDDEN, WATCHING, PURSUIT, SILENCE, LUNGE }

var game
var mode:int
var pursuing:bool:
	get:return mode==Mode.HUNTED or mode==Mode.ALL
var sites:Array[Site]=[]
var active:Site
var strength:=0.
var journal:Journal
var reading:bool:
	get:return journal!=null and journal.page>=0
@onready var visitor:=Visitor.new()
@onready var beam:=SpotLight3D.new()
@onready var steps:=AudioStreamPlayer3D.new()
@onready var sting:=AudioStreamPlayer.new()
var rng:=RandomNumberGenerator.new()
var phase:=Phase.HIDDEN
var time_left:=0.
var footfall:=1.25
var clock:=0.
var side:=1.
var blocked:=0.

func setup(world,profile:int):
	mode=profile
	if mode!=Mode.SITES:
		strength=1.
		time_left=3.2
	game=world
	var pages:Array[Page]=[]
	for child in get_children():
		if child is Site and mode==Mode.SITES:
			child.setup(game.land)
			sites.append(child)
		elif child is Page and mode in [Mode.MYSTERY,Mode.ALL,Mode.SITES]:pages.append(child)
	if not pages.is_empty():
		journal=Journal.new()
		add_child(journal)
		journal.setup(game,pages)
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
	sting.stream=preload("res://assets/sound/haunts/breach.wav")
	add_child(sting)

func _light():
	beam.visible=strength>.01
	if not beam.visible:return
	if game.driving:
		beam.transform=game.car.transform*Transform3D(Basis(Vector3.RIGHT,-.1),Vector3(0,1.04,-2.22))
		beam.spot_range=36.
		beam.spot_angle=33.
		beam.light_energy=7.8*strength
	else:
		beam.transform=game.camera.transform.translated_local(Vector3(.15,-.14,-.12))
		beam.spot_range=22.
		beam.spot_angle=28.
		beam.light_energy=5.4*strength

func mute(value:bool):
	steps.stream_paused=value
	sting.stream_paused=value
	for site in sites:site.mute(value)
	if phase==Phase.SILENCE:active.bed.stream_paused=true

func _exit_tree():
	steps.stop()
	sting.stop()

func _volume()->float:
	return game.session.volume if game.session else .55

func _safe(p:Vector2)->bool:
	if Land.edge_distance(p)<.7:return false
	var h:float=game.land.height(p)
	return h>.2 and not game.land.steep(p,1.15) and game.land.clear(p,.29,h+.2)

# Prefer a visible gap by the roadside. Never stand in the driving lane.
func _appear(actor:Vector2):
	var facing:Vector2=game.forward(game.view_yaw)
	var eye:Vector3=game.camera.position
	var best:=INF
	var spot:=Vector2.ZERO
	for i in (32 if active else 40):
		var angle:=rng.randf_range(.18,.64)*(1. if i%2 else -1.)
		var reach:=rng.randf_range(8.,16.) if active else rng.randf_range(12.,22.)
		var p:=actor+facing.rotated(angle)*reach
		if not _safe(p) or (active and p.distance_to(active.center)>active.radius):continue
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
	# A tight bend can hide every gap. Use the entrance facing the trail.
	if best==INF:
		if not active:
			time_left=2.
			return
		var door:=active.to_global(Vector3(0,0,2.98))
		spot=Vector2(door.x,door.z)
		if not _safe(spot):return
	visitor.position=game.land.at(spot)
	visitor.visible=true
	phase=Phase.WATCHING
	if active:time_left=1.45 if active.encounter=="Hunt" else 5.
	else:time_left=3.8 if pursuing else 7.
	blocked=0.
	side=-side

func _vanish():
	visitor.visible=false
	visitor.transform=Transform3D.IDENTITY
	phase=Phase.HIDDEN
	steps.stop()
	if active:active.bed.stream_paused=false
	active=null
	if mode!=Mode.SITES:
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

func _lunge():
	phase=Phase.LUNGE
	time_left=.7
	visitor.visible=true
	steps.stop()
	sting.volume_db=-5.+linear_to_db(maxf(.00001,_volume()))
	if DisplayServer.get_name()!="headless" and _volume()>0.:sting.play()

# One encounter at a time. Nearby sound sources remain independent.
func _region(actor:Vector2,dt:float)->bool:
	var force:=0.
	var next:Site
	var nearest:=INF
	for site in sites:
		force=maxf(force,site.influence(actor,clock,dt,_volume()))
		var distance:=actor.distance_to(site.center)
		if site.armed and distance<=site.trigger and distance<site.radius and distance<nearest:
			next=site
			nearest=distance
	if force>0.:
		var canopy:float=game.land.sample(game.land.canopy,actor)
		force=clampf(force*(1.+.15*canopy),0.,1.)
	strength=move_toward(strength,force,dt*.86)
	game.sky.haunt(strength)
	game.sound.thrush.volume_db=-30.-50.*strength
	_light()
	if force==0. and sting.playing:sting.stop()
	if active and actor.distance_to(active.center)>=active.radius:_vanish()
	if not active and next:
		active=next
		active.strike(_volume())
		if active.encounter=="Ambush":
			# The room goes quiet just before the mask breaks through.
			phase=Phase.SILENCE
			time_left=.78
			active.bed.stream_paused=true
			steps.stop()
		else:
			_appear(actor)
			if phase==Phase.HIDDEN:_vanish()
	return force>0.

func advance(dt:float):
	dt=minf(dt,.12)
	clock+=dt
	if journal:journal.flicker(clock)
	var actor:Vector2=game.here if game.driving else game.walker
	var local:=mode==Mode.SITES
	var inside:=_region(actor,dt) if local else false
	if local and not active:
		if inside and strength>.3:
			footfall-=dt
			if footfall<=0.:_footsteps()
		else:steps.stop()
		return
	time_left-=dt
	if not local:
		_light()
		if phase==Phase.HIDDEN:
			footfall-=dt
			if footfall<=0.:_footsteps()
			if time_left<=0.:_appear(actor)
			if phase==Phase.HIDDEN:return
	if phase==Phase.SILENCE:
		if time_left>0.:return
		_lunge()
	if phase==Phase.WATCHING or phase==Phase.PURSUIT:
		footfall-=dt
		if footfall<=0.:_footsteps()
		var distance:=Vector2(visitor.position.x,visitor.position.z).distance_to(actor)
		var hunting:=active.encounter=="Hunt" if local else pursuing
		if time_left<=0. and phase==Phase.WATCHING and hunting:
			phase=Phase.PURSUIT
			time_left=23.
		var too_close:=distance<(4. if local else 7.)
		if time_left<=0. or blocked>2. or (not hunting and too_close) or (not local and distance>46.):
			_vanish()
			return
		var eye:Vector3=game.camera.position
		if Vector2(eye.x-visitor.position.x,eye.z-visitor.position.z).length()>.1:
			visitor.look_at(Vector3(eye.x,visitor.position.y,eye.z))
		visitor.pose(clock,phase==Phase.PURSUIT)
		if phase==Phase.PURSUIT:
			if distance<(3.1 if game.driving else 1.65):_lunge()
			else:_step_toward(actor,dt)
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

func journal_key(key:Key):
	journal.handle_key(key)
	if not reading:
		game.sound.mute(false)
		mute(false)

func draw_hud(hud,actor:Vector2):
	if journal:journal.draw_hud(hud,actor)
