extends SceneTree
# Use a fresh ALDER_TEST_DIR so this test never touches real saves.
const Haunt=preload("res://scripts/haunting.gd")
const Phase=Haunt.Phase
var failures:=0
var game
var night:Haunt

func check(ok:bool,message:String):
	if not ok:
		failures+=1
		push_error(message)

func _initialize():
	call_deferred("run")

func press(key:Key):
	var event:=InputEventKey.new()
	event.pressed=true
	event.physical_keycode=key
	game._unhandled_input(event)

func travel(point:Vector2,driving:=true):
	game.driving=driving
	if driving:
		game.here=point
		game.align_car(1.)
	else:game.walker=point
	game.update_camera(1.)
	night.advance(.1)

func tick(count:int):
	for i in count:night.advance(.1)

func run():
	var state=root.get_node("GameState")
	var folder:=OS.get_environment("ALDER_TEST_DIR")
	if not OS.has_feature("editor") or not folder.is_absolute_path() or state.directory!=folder or not DirAccess.get_files_at(folder).is_empty():
		push_error("Use a fresh, empty ALDER_TEST_DIR")
		quit(1)
		return
	const Roam=preload("res://scripts/roaming.gd")
	state.horror=Roam.Mode.HUNTED
	state.save_settings()
	var prefs:=ConfigFile.new()
	check(prefs.load(folder.path_join("preferences.cfg"))==OK and prefs.get_value("play","horror")==Roam.Mode.HUNTED,"Free roam preference persisted")
	game=load("res://valley.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.inspecting=false
	night=game.haunting
	night.rng.seed=71
	check(night.sites.size()==5,"Map sites")
	for site in night.sites:
		check(site.bed.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,"Looping source at "+site.name)
		check(site.bed.stream.get_length()>7.,"Full ambience at "+site.name)
		check(site.get_node(site.landmark).mesh.get_surface_count()>1,"Structure at "+site.name)
		for i in 6:
			var p:Vector3=site.to_global(Vector3(0,0,i*.5))
			check(game.can_walk(Vector2(p.x,p.z)),"Walk through "+site.name+" at "+str(i))
		if site.landmark in ["Chapel","Cabin"]:
			var wall:Vector3=site.to_global(Vector3(2.,0.,0.))
			check(not game.can_walk(Vector2(wall.x,wall.z)),"Solid wall at "+site.name)
	game.survival.elapsed=game.survival.day_seconds+21.
	tick(22)
	var base_fog:float=game.sky.env.fog_density
	press(KEY_N)
	tick(400)
	check(night.phase==Phase.HIDDEN and night.beam.visible and night.strength>=.8,"Headlights at night, no attacks while parked")
	travel(Vector2(-62,77))
	check(night.phase==Phase.WATCHING and night.active.name=="WidowsChapel","First approach reveals watcher")
	check(night.beam.visible and night.beam.position.distance_to(game.car.position)<3.,"Headlights")
	check(night.missing.pair[0].visible and night.missing.pair[1].visible,"Missing friends in chapel")
	check(night.radio.line.begins_with("MARA|"),"First broken transmission")
	check(night.radio.water.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD and night.radio.drums.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,"Looping score")
	check(is_equal_approx(night.radio.water.stream.get_length(),2.*night.radio.drums.stream.get_length()),"Paired music lengths")
	var frozen:=night.time_left
	var air_time:=night.radio.remaining
	press(KEY_ESCAPE)
	await process_frame
	game._process(.1)
	press(KEY_ESCAPE)
	check(night.time_left==frozen and air_time==night.radio.remaining,"Pause suspends encounter and voice")
	tick(12)
	check(game.sky.env.fog_density>base_fog*1.35,"Local fog")
	check(night.active.bell.rotation.z!=0.,"Bell swings")
	game.sky.weather(2)
	game.set_economy(true)
	check(game.sky.env.fog_density>.016,"Keep fog on sky and quality changes")
	tick(60)
	check(night.active==null and not night.visitor.visible,"Watcher disappears")
	travel(Vector2(-83,41),false)
	tick(15)
	check(night.phase==Phase.PURSUIT and night.active.name=="HollowGrove","Walking into the grove triggers a hunt")
	check(night.beam.position.distance_to(game.camera.position)<.5,"Hand torch")
	check(night.radio.pressure>.36,"Score swells in pursuit")
	var distance:=night.visitor.position.distance_to(game.camera.position)
	tick(3)
	check(night.visitor.position.distance_to(game.camera.position)<distance,"Visitor follows the player")
	travel(Vector2(-135,44),false)
	tick(16)
	check(night.phase==Phase.HIDDEN and game.sky.eerie<1. and game.sky.hour==2,"Leaving ends the chase and restores local night light")
	travel(Vector2(-56,-26))
	check(night.phase==Phase.SILENCE and night.active.name=="KnockingHouse","Cabin ambush starts with silence")
	tick(8)
	check(night.phase==Phase.LUNGE and night.fright.visible and night.fright.last==night.fright.Kind.GRIP,"Cabin hands reach into view")
	var clock=night.get_node("KnockingHouse").relic
	tick(10)
	check(clock.riding and clock.beat==3,"Third knock brings clock")
	check(clock.casing.global_position.distance_to(game.car.global_position)<3.,"Clock on tailgate")
	tick(47)
	check(night.radio.silence>.96,"Music drops out before the fourth knock")
	tick(9)
	check(clock.beat==4 and not clock.riding and clock.casing.transform==Transform3D.IDENTITY,"Case returns on the fourth knock")
	check(night.missing.in_car>0. and night.missing.pair[0].visible,"Uninvited passenger")
	check(night.radio.line.begins_with("{driver}|"),"False broadcast in the driver's name")
	tick(56)
	check(night.missing.in_car==0. and not night.missing.pair[0].visible,"No lingering passengers")
	check(night.phase==Phase.HIDDEN and night.active==null,"No repeated ambush while camping")
	travel(game.SPAWN)
	tick(45)
	travel(Vector2(-56,-26))
	check(night.phase==Phase.SILENCE,"Returning after leaving rearms the house")
	travel(Vector2(0,-114))
	tick(16)
	check(night.phase==Phase.PURSUIT and night.active.name=="TollGate","Hunt at the west rail")
	night.visitor.position=game.car.position+Vector3(0,0,-2.9)
	tick(1)
	check(night.phase==Phase.LUNGE,"Hunt catches the driver")
	check(night.missing.pair[0].visible and not night.missing.crossed[0],"Figures on the crossing")
	travel(Vector2(43,-115))
	check(night.phase==Phase.SILENCE and night.active.name=="LastBell","Ambush across the bridge")
	travel(game.SPAWN)
	tick(20)
	game.sky.weather(0)
	game.set_economy(false)
	check(is_equal_approx(game.sky.env.fog_density,base_fog),"Restore base fog")
	# Changing a marker changes the actual encounter, independent of the map position.
	var cabin=night.get_node("KnockingHouse")
	cabin.encounter="Watch"
	cabin.trigger=4.
	travel(Vector2(-56,-26))
	check(night.active==null,"Custom trigger radius")
	travel(Vector2(-54,-30))
	check(night.phase==Phase.WATCHING,"Custom encounter")
	travel(game.SPAWN)
	# A figure can stalk between sites and moves when outside the view.
	travel(Vector2(-58,11),false)
	night.cooldown=0.
	night.trail_left=.05
	game.view_yaw=0.
	travel(Vector2(-58,10.5),false)
	check(night.phase==Phase.STALKING and night.active==null,"Distance-driven encounter away from buildings")
	night.visitor.position=game.land.at(Vector2(-58,6.5))
	var still:=night.visitor.position
	tick(5)
	check(night.visitor.position==still,"Watching it freezes it")
	game.view_yaw=PI
	game.update_camera(1.)
	tick(6)
	check(night.visitor.position.distance_to(still)>.4,"Looking away lets it close in")
	tick(8)
	check(night.phase==Phase.LUNGE,"Unseen visitor attacks")
	tick(17)
	check(night.phase==Phase.HIDDEN,"Unseen visitor recedes")
	night.radio.update(.1,1.,false,.6,true)
	check(night.radio.drums.volume_db<=-79. and night.radio.water.volume_db<=-79.,"Music toggle covers both layers")
	check(state.create_new_game("Night Driver",0),"Create test trip")
	state.save.set_value("trip","clues",3)
	game.session=state
	state.restore(game)
	press(KEY_E)
	press(KEY_J)
	press(KEY_N)
	game.set_horror(Roam.Mode.ALL)
	check(not game.paused and game.roaming==null and game.haunting==night,"Campaign keeps its own encounters")
	check(state.horror==Roam.Mode.HUNTED,"Campaign controls leave free roam preferences alone")
	check(state.checkpoint(game) and state.load_slot(0),"Old trips remain playable")
	press(KEY_M)
	await process_frame
	game.session=null
	game.queue_free()
	await create_timer(.15).timeout
	print("Horror failures ",failures)
	quit(1 if failures else 0)
