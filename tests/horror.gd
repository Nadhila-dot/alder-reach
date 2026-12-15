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
	state.save_settings()
	var prefs:=ConfigFile.new()
	check(prefs.load(folder.path_join("preferences.cfg"))==OK and prefs.get_value("play","horror")==Haunt.Mode.OFF,"Horror starts off")
	game=load("res://valley.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.inspecting=false
	game.set_horror(Haunt.Mode.SITES)
	night=game.haunting
	night.rng.seed=71
	check(night.sites.size()==5 and night.journal.pages.size()==4,"Map sites and pages")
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
	var base_fog:float=game.sky.env.fog_density
	tick(400)
	check(night.active==null and not night.beam.visible and night.strength==0.,"Safe spawn even after waiting")
	travel(Vector2(-62,77))
	check(night.phase==Phase.WATCHING and night.active.name=="WidowsChapel","First approach reveals watcher")
	check(night.beam.visible and night.beam.position.distance_to(game.car.position)<3.,"Headlights")
	var frozen:=night.time_left
	press(KEY_ESCAPE)
	await process_frame
	game._process(.1)
	press(KEY_ESCAPE)
	check(night.time_left==frozen,"Pause suspends encounter")
	tick(12)
	check(game.sky.env.fog_density>base_fog*6.,"Local fog")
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
	var distance:=night.visitor.position.distance_to(game.camera.position)
	tick(3)
	check(night.visitor.position.distance_to(game.camera.position)<distance,"Visitor follows the player")
	travel(Vector2(-135,44),false)
	tick(16)
	check(night.phase==Phase.HIDDEN and game.sky.eerie==0. and game.sky.hour==2,"Leaving ends the chase and restores weather")
	travel(Vector2(-56,-26))
	check(night.phase==Phase.SILENCE and night.active.name=="KnockingHouse","Cabin ambush starts with silence")
	tick(8)
	check(night.phase==Phase.LUNGE and night.visitor.visible,"Mask in camera")
	tick(60)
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
	check(state.create_new_game("Night Driver",0),"Create test trip")
	game.session=state
	state.restore(game)
	check(game.clues==0,"Existing trip with no clues")
	press(KEY_E)
	check(game.clues==0,"Cannot read at a distance")
	for i in 4:
		var site:=night.target()
		check(game.land.height(site)>.2 and game.land.road(site)>2.2,"Lamp on dry shoulder")
		check(game.land.clear(site,.1,game.land.height(site)+.5),"Lamp clear of obstacles")
		travel(site)
		game.speed=4.
		press(KEY_E)
		check(not night.reading,"Brake before reading")
		game.speed=0.
		press(KEY_E)
		check(night.reading and game.clues==i+1,"Found clue %d"%(i+1))
		var before:=night.clock
		game._process(.1)
		check(night.clock==before,"Safe while reading")
		await process_frame
		press(KEY_E)
		check(not night.reading,"Resume after reading")
		check(state.load_slot(0),"Reload trip")
		game.clues=0
		state.restore(game)
		check(game.clues==i+1,"Journal restored")
	check(not night.has_target() and not night.journal.lamp.visible,"Complete mystery")
	press(KEY_J)
	press(KEY_A)
	check(night.journal.page==2,"Browse journal")
	press(KEY_ESCAPE)
	press(KEY_M)
	await process_frame
	game.session=null
	game.queue_free()
	await create_timer(.15).timeout
	print("Horror failures ",failures)
	quit(1 if failures else 0)
