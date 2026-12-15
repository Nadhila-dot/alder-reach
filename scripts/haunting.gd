extends Node3D

const Radio=preload("res://scripts/radio.gd")
const Missing=preload("res://scripts/missing.gd")
const Fright=preload("res://scripts/fright.gd")
const Visitor=preload("res://scripts/visitor.gd")
const Land=preload("res://scripts/land.gd")
const Site=preload("res://scripts/haunt_site.gd")
enum Phase { HIDDEN, WATCHING, PURSUIT, SILENCE, LUNGE, STALKING, PERIMETER }

@export_range(0.,1.) var nightfall:=0.
@export_range(0.,120.) var stalking_distance:=0.
var last_position:Vector2
var trail_left:=0.
var cooldown:=0.
var unseen:=0.
var fire_watch:=14.
var veiled:=0.
@onready var whisper:=AudioStreamPlayer3D.new()

var game
var sites:Array[Site]=[]
var missing:Missing
var radio:Radio
var active:Site
var strength:=0.
@onready var visitor:=Visitor.new()
@onready var beam:=SpotLight3D.new()
@onready var steps:=AudioStreamPlayer3D.new()
@onready var fright:=Fright.new()
@onready var sting:=AudioStreamPlayer.new()
var rng:=RandomNumberGenerator.new()
var phase:=Phase.HIDDEN
var time_left:=0.
var footfall:=1.25
var clock:=0.
var side:=1.
var blocked:=0.

func setup(world):
	game=world
	radio=Radio.new()
	add_child(radio)
	if game.session:radio.callsign=game.session.player_name
	for child in get_children():
		if child is Missing:missing=child
		if child is Site:
			child.setup(game.land)
			sites.append(child)
			if child.relic:child.relic.answered.connect(radio.fourth_knock)
	rng.randomize()
	last_position=game.here if game.driving else game.walker
	trail_left=stalking_distance
	strength=_darkness()
	game.sky.haunt(strength)
	whisper.stream=preload("res://assets/sound/haunts/inward.wav")
	whisper.max_distance=24.
	whisper.unit_size=5.
	whisper.max_db=-8.
	add_child(whisper)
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
	add_child(fright)
	add_child(sting)

func _darkness()->float:
	return nightfall*game.survival.darkness if game.survival else nightfall

func reset_at_dawn():
	_vanish()
	sting.stop()
	whisper.stop()
	radio.reset()
	if missing:missing.reset()
	for site in sites:
		site.armed=true
		site.away=0.
		site.bed.stop()
		if site.toll:site.toll.stop()
		if site.relic:site.relic.reset()
	clock=0.
	fire_watch=14.
	veiled=0.
	last_position=game.here
	strength=_darkness()
	game.sky.haunt(strength)
	_light()
	mute(false)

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
	# A single sag and recovery, never a strobe.
	if veiled>0.:beam.light_energy*=1.-.94*sin(PI*veiled)

func mute(value:bool):
	whisper.stream_paused=value
	radio.mute(value)
	steps.stream_paused=value
	sting.stream_paused=value
	if missing:missing.murmur.stream_paused=value
	for site in sites:site.mute(value)
	if phase==Phase.SILENCE:active.bed.stream_paused=true

func _exit_tree():
	whisper.stop()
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
	for i in 32:
		var angle:=rng.randf_range(.18,.64)*(1. if i%2 else -1.)
		var p:=actor+facing.rotated(angle)*rng.randf_range(8.,16.)
		if not _safe(p) or (active and p.distance_to(active.center)>active.radius):continue
		var road:float=game.land.road(p)
		if road<3.2 or Land.BRIDGE.has_point(p):continue
		if game.survival and game.survival.protected:
			var camp=game.survival.nearest(game.survival.camps,game.survival.WARM_RADIUS)
			if camp and p.distance_to(camp.center)<7.:continue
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
		if not active:return
		var door:=active.to_global(Vector3(0,0,2.98))
		spot=Vector2(door.x,door.z)
		if not _safe(spot):return
	visitor.position=game.land.at(spot)
	visitor.visible=true
	phase=Phase.WATCHING
	time_left=1.45 if active and active.encounter=="Hunt" else 5.
	blocked=0.
	side=-side

func _vanish():
	fright.hide()
	visitor.visible=false
	visitor.transform=Transform3D.IDENTITY
	phase=Phase.HIDDEN
	steps.stop()
	if active:active.bed.stream_paused=false
	active=null
	cooldown=rng.randf_range(7.,14.)
	trail_left=stalking_distance*rng.randf_range(.65,1.25)
	unseen=0.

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
	if game.survival:
		game.survival.struck()
		if game.survival.dead:
			_vanish()
			return
	phase=Phase.LUNGE
	time_left=fright.begin(active.landmark if active else "Forest",rng)
	sting.stream=fright.SOUNDS[fright.last]
	sting.pitch_scale=rng.randf_range(.89,1.06)
	steps.stop()
	sting.volume_db=-5.+linear_to_db(maxf(.00001,_volume()))
	if DisplayServer.get_name()!="headless" and _volume()>0.:sting.play()

# One encounter at a time. Nearby sound sources remain independent.
func _region(actor:Vector2,dt:float)->float:
	var force:=0.
	var next:Site
	var nearest:=INF
	for site in sites:
		if site.relic:site.relic.advance(game,dt,_volume())
		force=maxf(force,site.influence(actor,clock,dt,_volume()))
		var distance:=actor.distance_to(site.center)
		if site.armed and distance<=site.trigger and distance<site.radius and distance<nearest:
			next=site
			nearest=distance
	var canopy:float=game.land.sample(game.land.canopy,actor)
	var isolation:float=smoothstep(2.,14.,game.land.road(actor))
	var dark:=_darkness()
	var woods:=dark*(.45*canopy+.55*isolation)
	var depth:=maxf(woods,force)
	if phase in [Phase.PURSUIT,Phase.STALKING,Phase.LUNGE]:depth=1.
	var safe:bool=game.survival!=null and game.survival.protected
	if safe:
		next=null
		if phase!=Phase.HIDDEN and phase!=Phase.PERIMETER:_vanish()
		whisper.stop()
		depth=0.
		fire_watch-=dt
		if fire_watch<=0. and phase==Phase.HIDDEN:
			_appear(actor)
			if visitor.visible:
				phase=Phase.PERIMETER
				time_left=6.8
				footfall=.1
				fire_watch=rng.randf_range(24.,39.)
			else:fire_watch=4.
	elif phase==Phase.PERIMETER:
		_vanish()
	strength=move_toward(strength,lerpf(dark,1.,depth),dt*.62)
	game.sky.haunt(strength)
	game.sound.thrush.volume_db=-30.-50.*strength
	_light()
	if force==0. and active and sting.playing:sting.stop()
	if active and actor.distance_to(active.center)>=active.radius:_vanish()
	if not active and next:
		if phase!=Phase.HIDDEN:_vanish()
		whisper.stop()
		active=next
		radio.visit(active)
		active.strike(_volume())
		if active.encounter=="Ambush":
			# The room goes quiet just before the mask breaks through.
			phase=Phase.SILENCE
			time_left=rng.randf_range(.49,1.05) if not active.relic else .78
			active.bed.stream_paused=true
			steps.stop()
		else:
			_appear(actor)
			if phase==Phase.HIDDEN:_vanish()
	return force

# The route, cover and distance travelled decide when a figure can cross your path.
# In daylight, stopping to look around does not draw another stalker.
func _trail(actor:Vector2,travel:float):
	if stalking_distance<=0. or cooldown>0. or (game.survival and game.survival.protected):return
	var cover:float=game.land.sample(game.land.canopy,actor)
	var away:float=smoothstep(2.,12.,game.land.road(actor))
	# A remembered gait is easier to follow. Sharing never bypasses shelter.
	var scent:float=1.+.22*mini(3,game.mercy.shares) if game.mercy else 1.
	trail_left-=travel*scent*(1.+cover+away)*(1. if game.driving else 2.4)*lerpf(.27,1.3,_darkness())
	if trail_left>0.:return
	_appear(actor)
	if not visitor.visible:
		trail_left=4.
		return
	phase=Phase.STALKING
	time_left=5. if game.driving else 14.
	veiled=1.
	footfall=.22
	whisper.position=game.camera.transform*Vector3(side*1.25,0.,.92)
	whisper.volume_db=linear_to_db(maxf(.00001,_volume()))-7.
	whisper.pitch_scale=rng.randf_range(.71,1.04)
	if _volume()>0. and DisplayServer.get_name()!="headless":whisper.play()

func _stalk(actor:Vector2,dt:float):
	var p:=Vector2(visitor.position.x,visitor.position.z)
	var eye:Vector3=game.camera.position
	var aimed:float=-game.camera.global_basis.z.dot(eye.direction_to(visitor.position+Vector3.UP*1.8))
	if p.distance_to(actor)>30. or time_left<=0. or blocked>1.2:
		_vanish()
		return
	if Vector2(eye.x,eye.z).distance_to(p)>.1:visitor.look_at(Vector3(eye.x,visitor.position.y,eye.z))
	if game.driving:
		visitor.pose(clock,false)
		if p.distance_to(actor)<4.:_vanish()
		return
	if aimed>.7:
		visitor.pose(clock,false)
		if unseen>.5 and p.distance_to(actor)<3.5:
			_lunge()
		else:unseen=0.
	else:
		unseen+=dt
		visitor.pose(clock,true)
		if p.distance_to(actor)<1.75:
			_lunge()
		elif unseen>.24:
			_step_toward(actor,dt)
			footfall-=dt
			if footfall<=0.:_footsteps()

func advance(dt:float):
	dt=minf(dt,.12)
	clock+=dt
	var actor:Vector2=game.here if game.driving else game.walker
	veiled=maxf(0.,veiled-dt*1.35)
	cooldown=maxf(0.,cooldown-dt)
	var travel:=actor.distance_to(last_position)
	last_position=actor
	if travel>5.:travel=0. # Recovery, teleports and loading never count as movement.
	var inside:=_region(actor,dt)
	if game.survival and game.survival.night and not game.survival.protected and cooldown<=0.:
		trail_left-=dt*1.45
	if missing:missing.advance(game,actor,clock,dt,_volume())
	if phase==Phase.HIDDEN and inside<=0.:_trail(actor,travel)
	var threat:=inside*.47
	if phase==Phase.PERIMETER:threat=.54
	if phase==Phase.STALKING:threat=.71
	if phase in [Phase.PURSUIT,Phase.LUNGE]:threat=1.
	var quiet:=phase==Phase.SILENCE
	if missing and missing.relic:
		var since:float=missing.relic.elapsed
		quiet=quiet or (since>=5.55 and since<7.12)
	radio.update(dt,threat,quiet,_volume(),game.session!=null and game.session.music_muted)
	if phase==Phase.HIDDEN:
		if inside>.26 or (travel>.01 and not game.driving and _darkness()>.4):
			footfall-=dt
			if footfall<=0.:_footsteps()
		else:steps.stop()
		return
	time_left-=dt
	if phase==Phase.PERIMETER:
		# It can watch the fire but never cross the ring while it burns.
		if time_left<=0.:
			_vanish()
			return
		visitor.look_at(Vector3(actor.x,visitor.position.y,actor.y))
		visitor.pose(clock,false)
		footfall-=dt
		if footfall<=0.:_footsteps()
		return
	if phase==Phase.STALKING:
		_stalk(actor,dt)
		if phase!=Phase.LUNGE:return
	if phase==Phase.SILENCE:
		if time_left>0.:return
		_lunge()
	if phase==Phase.WATCHING or phase==Phase.PURSUIT:
		footfall-=dt
		if footfall<=0.:_footsteps()
		var distance:=Vector2(visitor.position.x,visitor.position.z).distance_to(actor)
		var hunting:=active.encounter=="Hunt"
		if time_left<=0. and phase==Phase.WATCHING and hunting:
			phase=Phase.PURSUIT
			time_left=23.
		if time_left<=0. or blocked>2. or (not hunting and distance<4.):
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
		fright.stage(game.camera,visitor,time_left)
