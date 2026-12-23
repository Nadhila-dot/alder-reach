extends Node3D
const Survivor=preload("res://scripts/sandbox/survivor.gd")
const Cache=preload("res://scripts/sandbox/cache.gd")
const Landmark=preload("res://scripts/landmark.gd")
const Site=preload("res://scripts/haunt_site.gd")
const CYCLE=600.
const DUSK=360.
const BEACH=Vector2(-19,191)
const SITES=[
	["Chapel",-70,70,1.571],["Circle",-91,46,1.95],["Cabin",-52,-33,-.66],
	["Gate",3,-108,2.97],["Belfry",45,-109,2.85]]
const SPOTS=[
	Vector2(-19,188.55),Vector2(-21,168),Vector2(-46,125),Vector2(-66,87),
	Vector2(-50,41),Vector2(-55,13),Vector2(-82,37),Vector2(-133,41),
	Vector2(-149,-51),Vector2(-10,-118),Vector2(69,-104),Vector2(102,-53),
	Vector2(102,63),Vector2(57,128),Vector2(1,137),Vector2(-41,-109)]
const LOOSE=[Vector2(-18,179),Vector2(-22,148),Vector2(-65,73),Vector2(74,114)]
const NAMES={"Tide":"Tide locket","Ember":"Ember seal","Pearl":"Pearl star","Ration":"Ration","Shiv":"Shiv","Bow":"Bow"}
var game
var player:=Survivor.new()
var director:=preload("res://scripts/sandbox/director.gd").new()
var display=preload("res://scripts/sandbox/field/field.tscn").instantiate()
var foot_view:=preload("res://scripts/characters/foot_view.gd").new()
var hand:=preload("res://scripts/sandbox/reach.gd").new()
var cases:Array[Cache]=[]
var drops:Array[Cache]=[]
var focus:Cache
var grabbing:Cache
var opening:=false
var committed:=false
var day:=1
var clock:=0.
var night:bool:
	get:return clock>=DUSK
var weather:=0
var sky_at_dawn:=false
var intro:=0.
var pack:=false
var chill:=0.
var impact:=0.
var torch:=SpotLight3D.new()
var effects:=AudioStreamPlayer.new()
var quiet:=false
var next_song:=0.
var chime:=AudioStreamPlayer.new()
var train:=preload("res://scripts/rail/train.gd").new()
var ready_to_play:=false

func setup(world,data:Dictionary):
	game=world
	display.island=self
	game.hud.add_child(display)
	var rng:=RandomNumberGenerator.new()
	rng.randomize()
	director.rng.randomize()
	add_child(director)
	add_child(effects)
	add_child(chime)
	foot_view.setup(self)
	game.camera.add_child(torch)
	torch.light_color=Color("ffeac7")
	torch.spot_range=26.
	torch.spot_angle=34.
	torch.light_energy=3.3
	torch.visible=false
	for info in SITES:
		var site:=Site.new()
		site.landmark=info[0]
		site.position=game.land.at(Vector2(info[1],info[2]))
		site.rotation.y=info[3]
		add_child(site)
		Landmark.new().build(site,game.land)
	day=data.get("day",1)
	clock=fposmod(data.get("clock",0.),CYCLE)
	weather=data.get("weather",game.session.weather if game.session else 0)
	sky_at_dawn=data.get("sky_at_dawn",false)
	player.restore(data.get("player",{}))
	var loot:Array=data.get("loot",[])
	var states:Array=data.get("states",[])
	if loot.is_empty():
		player.memory=rng.randi_range(0,Survivor.MEMORIES.size()-1)
		loot=["Tide","Pearl","Ember","Ember","Pearl","Tide"]
		while loot.size()<SPOTS.size()-1:loot.append("Ration")
		loot.shuffle()
		loot.push_front("Tide")
		loot.append_array(["Shiv","Bow","Shiv","Bow"])
		landfall()
		intro=10.
	for i in SPOTS.size()+LOOSE.size():
		var p:Vector2=SPOTS[i] if i<SPOTS.size() else LOOSE[i-SPOTS.size()]
		var c:=Cache.new()
		add_child(c)
		var angle:=0. if i==0 else sin(i*67.2)*PI
		c.setup(game.land,_clear_ground(p),i,loot[i],angle,states[i] if i<states.size() else 0)
		cases.append(c)
	# Appended cases preserve the original indices and loot in existing saves.
	for j in 2:
		var i:=cases.size()
		var c:=Cache.new()
		add_child(c)
		var p:Vector2=[Vector2(-157,24),Vector2(104,19)][j]
		c.setup(game.land,_clear_ground(p),i,["Ember","Pearl"][j],j*PI,states[i] if i<states.size() else 0)
		cases.append(c)
	for row in data.get("drops",[]):spawn_drop(row[0],row[1])
	add_child(train)
	train.setup(self,data.get("train",{}))
	light_cycle()
	focus=nearest()
	foot_view.facing=game.view_yaw
	ready_to_play=true
	game.update_camera(0.)

func _clear_ground(p:Vector2)->Vector2:
	for i in 120:
		var test:=p+Vector2.from_angle(i*2.4)*sqrt(i)*.47
		if game.land.railway.clear_radius(test.x,test.y)<2.5:continue
		if game.ground_at(test)>game.land.height(test)+.1:continue
		if not game.can_walk(test) or game.land.steep(test,.39):continue
		if not game.land.clear(test,.71,game.land.height(test)):continue
		for side in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
			if game.can_walk(test+side*1.45):return test
	return p

# Surface queries are separate from the ground used by wheels and pickups.
func platform_at(p:Vector2)->float:
	var deck:=train.deck_height(p)
	if is_finite(deck):return deck
	for c in cases:
		if c.loose or c.opened or c.point.distance_squared_to(p)>.5:continue
		var local:=(p-c.point).rotated(c.rotation.y)
		if absf(local.x)<=.55 and absf(local.y)<=.347:return c.position.y+.606
	return -INF

func landfall():
	game.reset_foot_motion()
	game.driving=false
	game.here=Vector2(-19,142)
	game.walker=BEACH
	game.yaw=PI/2.
	game.view_yaw=0.
	foot_view.facing=game.view_yaw
	game.pitch=-.115
	game.speed=0.
	game.align_car(1.)

func snapshot()->Dictionary:
	var states:=[]
	var loot:=[]
	for c in cases:
		states.append(2 if c.taken else (1 if c.opened else 0))
		loot.append(c.kind)
	var dropped:=[]
	for c in drops:dropped.append([c.kind,c.point])
	var data:={"train":train.snapshot(),"drops":dropped,"day":day,"clock":clock,"player":player.snapshot(),"loot":loot,
		"states":states,"weather":weather}
	if sky_at_dawn:data["sky_at_dawn"]=true
	return data

func spawn_drop(id:String,p:Vector2):
	var c:=Cache.new()
	add_child(c)
	c.setup(game.land,p,-1,id,0.,1)
	c.position.y=game.ground_at(p)
	drops.append(c)

func discard(id:String)->String:
	if player.count(id)<=0:return "No loose items of this kind"
	if game.driving or train.riding or train.on_ladder:return "Step out to drop items"
	for angle in [0.,.42,-.42,.81,-.81]:
		var p:Vector2=actor()+game.forward(game.view_yaw+angle)*1.3
		if not game.can_walk(p) or absf(game.ground_at(p)-game.ground_at(actor()))>1.2:continue
		var crowded:=false
		for drop in drops:
			if drop.point.distance_to(p)<.29:crowded=true
		if crowded:continue
		if not player.take_one(id):break
		spawn_drop(id,p)
		save()
		return "Dropped "+NAMES[id]
	return "Find clear ground to drop this"

func actor()->Vector2:
	if train.riding:return train.position_2d()
	return game.here if game.driving else game.walker

func nearest()->Cache:
	if game.driving or train.riding or train.on_ladder:return null
	var best:Cache
	var distance:=2.85
	for c in cases+drops:
		if c.taken:continue
		var delta:=c.point-actor()
		var d:=delta.length()
		if d>=distance or (d>.7 and delta.normalized().dot(game.forward(game.view_yaw))<.55):continue
		if absf(game.ground_at(actor())-c.position.y)>1.6:continue
		best=c
		distance=d
	return best

func menu_open()->bool:
	return pack or game.hud.large or display.settings

func blocked()->bool:
	return train.riding or train.on_ladder or player.health<=0. or hand.visible or menu_open()

func handle(event:InputEvent)->bool:
	var key:=0
	if event is InputEventKey and event.pressed and not event.echo:key=event.physical_keycode
	if game.paused:return key not in [KEY_ESCAPE,KEY_BACKSPACE,KEY_Q,KEY_F2] and not event is InputEventMouseButton
	if player.health<=0.:
		if key in [KEY_ENTER,KEY_KP_ENTER]:
			player.health=100.
			player.hunger=75.
			player.food=1
			dawn()
			landfall()
			game.sound.mute(false)
			save()
		return key!=KEY_ESCAPE
	if hand.visible:return key!=KEY_ESCAPE
	key=display.command(event,key)
	if key<0:return true
	if game.jumping and key in [KEY_F,KEY_E]:return true
	if not game.hud.large and train.handle(event,key):return true
	if not game.driving and not game.hud.large and foot_view.handle(event,key):return true
	if key==KEY_B:
		game.hud.notice("Ate a ration" if player.eat() else ("Already full" if player.food else "No rations"))
		return true
	if menu_open():return true
	if key==KEY_SPACE and not game.driving:
		game.jump()
		return true
	if key==KEY_E:
		focus=nearest()
		if focus:
			if not focus.opened and is_finite(platform_at(game.walker)):
				game.hud.notice("Step off the lid to open the case")
				return true
			grabbing=focus
			opening=not focus.opened
			committed=false
			var point:Vector3=focus.global_position+Vector3.UP*(.08 if focus.loose else .42)
			var local:Vector3=game.camera.to_local(point)
			var aim:=local*(.46/maxf(.1,-local.z))
			hand.begin(Vector3(clampf(aim.x,-.22,.24)+.079,clampf(aim.y,-.18,.14)+.044,-.36))
			intro=0.
		return true
	if key==KEY_F3:
		const Skies=preload("res://scripts/game_state.gd").WEATHER
		set_day_sky((weather+1)%Skies.size())
		game.hud.notice(("Next dawn" if sky_at_dawn else "Sky")+"   ·   "+Skies[weather])
		return true
	return key in [KEY_N,KEY_J,KEY_G]

func save():
	if game.session and not game.session.checkpoint(game):game.hud.notice("Save failed")

func _pickup(dt:float):
	hand.advance(dt)
	if opening and grabbing:
		grabbing.lid.rotation.x=-1.94*smoothstep(.32,.75,hand.elapsed)
	if hand.elapsed>=.36 and not committed:
		committed=true
		effects.volume_db=-14.
		effects.stream=preload("res://assets/sound/haunts/knuckle.wav") if opening else preload("res://assets/sound/haunts/shutter.wav")
		if DisplayServer.get_name()!="headless":effects.play()
		if opening:grabbing.reveal()
		else:
			var id:=grabbing.kind
			grabbing.remove_item()
			hand.carry(id)
			if id=="Ration":player.food+=1
			elif id in ["Bow","Shiv"]:player.gear.append(id)
			else:player.keepsakes.append(id)
			if grabbing.index<0:
				drops.erase(grabbing)
				grabbing.queue_free()
				grabbing=null
			game.hud.notice(NAMES[id]+("    /    Curse %d%%"%player.curse if id in Survivor.CHARMS else "    /    Packed"))
			save()
	if not hand.visible:grabbing=null

func hurt(amount:float):
	if not night:return
	impact=1.
	player.health=maxf(0.,player.health-amount*(.2+.008*player.curse))

func set_day_sky(mode:int):
	weather=mode
	# The sunset and night lighting take priority until the next dawn.
	sky_at_dawn=clock>=DUSK-60.
	light_cycle()

func light_cycle():
	var dusk:=smoothstep(DUSK-60.,DUSK,clock)
	var darkness:=dusk*(1.-smoothstep(CYCLE-45.,CYCLE,clock))
	var mode:=weather if clock<DUSK-60. else 3
	if game.sky.hour!=mode:game.sky.weather(mode)
	game.sky.haunt(darkness*.93)
	torch.visible=darkness>.32 and not train.riding
	game.sound.thrush.volume_db=-30.-50.*darkness

func dawn():
	day+=1
	clock=0.
	if not sky_at_dawn:weather=director.rng.randi_range(0,2)
	sky_at_dawn=false
	director.clear()
	chime.stop()
	quiet=false
	game.sound.mute(false)
	chill=0.
	impact=0.
	for c in cases:
		if c.kind=="Ration" and c.taken:c.refill()
	light_cycle()
	game.hud.notice("Dawn    /    Supplies replenished")

func advance(dt:float):
	if not ready_to_play or player.health<=0.:return
	intro=maxf(0.,intro-dt)
	chill=0.
	impact=maxf(0.,impact-dt*1.4)
	var was_night:=night
	clock+=dt
	if clock>=CYCLE:dawn()
	if night and not was_night:
		chime.stream=preload("res://assets/sound/haunts/bell.wav")
		chime.volume_db=-15.
		next_song=clock+director.rng.randf_range(23.,47.)
		if DisplayServer.get_name()!="headless":chime.play()
		game.hud.notice("Nightfall    /    The Relative walks")
	light_cycle()
	if night and clock>=next_song:
		chime.stream=preload("res://assets/mercy/lullaby.wav")
		chime.volume_db=-22.
		if DisplayServer.get_name()!="headless":chime.play()
		next_song=clock+director.rng.randf_range(48.,82.)
	if night and quiet!=(next_song-clock<3.):
		quiet=not quiet
		game.sound.mute(quiet)
	if hand.visible:_pickup(dt)
	focus=nearest()
	player.advance(dt,not game.driving and game.walking_speed>4.)
	director.advance(self,dt)
	if player.health<=0.:
		# A death over water must not strand the only engine on the trestle.
		train.on_ladder=false
		if train.riding:
			train.park()
			train.distance=0.
			train.pose(0.)
		chime.stop()
		if hand.visible:hand.advance(1.)
		director.clear()
		pack=false
		display.settings=false
		display.prefs.listening=false
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		game.hud.large=false
		game.hud.visible=true
		game.sound.mute(true)
		save()

func mute(value:bool):
	train.mute(value)
	effects.stream_paused=value
	chime.stream_paused=value
	if director.active:director.active.voice.stream_paused=value
	if quiet or player.health<=0.:game.sound.mute(true)

func _exit_tree():
	if is_instance_valid(chime):chime.stop()
	if is_instance_valid(effects):effects.stop()
