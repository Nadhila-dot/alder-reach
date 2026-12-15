extends SceneTree
# Give this test a fresh ALDER_TEST_DIR so it never touches a real save.
const Haunt=preload("res://scripts/haunting.gd")
const Mode=Haunt.Mode
const Phase=Haunt.Phase
var failures:=0

func check(ok:bool,message:String):
	if not ok:
		failures+=1
		push_error(message)

func _initialize():
	call_deferred("run")

func press(game,key:Key,backwards:=false):
	var event:=InputEventKey.new()
	event.pressed=true
	event.physical_keycode=key
	event.shift_pressed=backwards
	game._unhandled_input(event)

func run():
	var state=root.get_node("GameState")
	var folder:=OS.get_environment("ALDER_TEST_DIR")
	if not OS.has_feature("editor") or not folder.is_absolute_path() or state.directory!=folder or not DirAccess.get_files_at(folder).is_empty():
		push_error("Use a fresh, empty ALDER_TEST_DIR")
		quit(1)
		return
	check(state.horror==Mode.OFF,"Horror is opt-in")
	var settings=load("res://settings_menu.tscn").instantiate()
	root.add_child(settings)
	await process_frame
	await process_frame
	for i in 4:settings._on_button_pressed(4)
	check(state.horror==Mode.ALL and settings.buttons[4].text.ends_with("All"),"Mode picker")
	state.save_settings()
	var prefs:=ConfigFile.new()
	check(prefs.load(folder.path_join("preferences.cfg"))==OK and prefs.get_value("play","horror")==Mode.ALL,"Mode saved")
	settings.queue_free()
	state.music.stop()
	await process_frame
	var game=load("res://valley.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	check(game.haunting==null,"No horror nodes in the base game")
	var base_fog:float=game.sky.env.fog_density
	game.inspecting=false
	press(game,KEY_N)
	check(game.haunting.mode==Mode.EERIE,"N cycles modes")
	press(game,KEY_F)
	game._process(.1)
	check(not game.driving and game.haunting.beam.position.distance_to(game.camera.position)<.5,"Hand torch")
	press(game,KEY_F)
	game._process(.1)
	check(game.driving and game.haunting.beam.position.distance_to(game.car.position)<3.,"Headlights")
	var night=game.haunting
	night.rng.seed=71
	check(night.journal==null and not night.pursuing,"Eerie profile")
	check(game.sky.env.fog_density>base_fog*8.,"Night fog")
	game.sky.weather(2)
	game.set_economy(true)
	check(game.sky.env.fog_density>.02,"Survives sky and quality changes")
	for i in 34:game._process(.1)
	check(night.phase==Phase.WATCHING and night.visitor.visible,"First apparition")
	var frozen:float=night.time_left
	press(game,KEY_ESCAPE)
	await process_frame
	await process_frame
	game._process(.1)
	press(game,KEY_ESCAPE)
	check(night.time_left==frozen,"No encounters while paused")
	for i in 80:game._process(.1)
	check(night.phase==Phase.HIDDEN and not night.visitor.visible,"Peaceful disappearance")
	press(game,KEY_N)
	night=game.haunting
	night.rng.seed=71
	check(night.journal==null and night.pursuing,"Hunt profile")
	for i in 75:night.advance(.1)
	check(night.phase==Phase.PURSUIT,"Creature pursues")
	var initial:float=night.visitor.position.distance_to(game.car.position)
	for i in 5:night.advance(.1)
	check(night.visitor.position.distance_to(game.car.position)<initial,"Closes distance")
	night.visitor.position=game.car.position+Vector3(0,0,-2.9)
	night.advance(.05)
	check(night.phase==Phase.LUNGE,"Close encounter")
	for i in 9:night.advance(.1)
	check(night.phase==Phase.HIDDEN and night.time_left>10.,"Scare cooldown")
	press(game,KEY_N)
	check(game.haunting.journal!=null and not game.haunting.pursuing,"Mystery without the hunt")
	check(state.create_new_game("Night Driver",0),"Create test trip")
	game.session=state
	game.clues=0
	state.restore(game)
	check(game.clues==0,"Existing trip with no clues")
	press(game,KEY_N)
	night=game.haunting
	check(night.journal!=null and night.pursuing,"Combined profile")
	press(game,KEY_E)
	check(game.clues==0,"Cannot read at a distance")
	for i in 4:
		var site:Vector2=night.target()
		check(game.land.height(site)>.2,"Lamp on dry land")
		check(game.land.clear(site,.1,game.land.height(site)+.5),"Lamp clear of obstacles")
		game.here=site
		game.speed=4.
		press(game,KEY_E)
		check(not night.reading,"Brake before reading")
		game.speed=0.
		press(game,KEY_E)
		check(night.reading and game.clues==i+1,"Found clue %d"%(i+1))
		var before:float=night.clock
		game._process(.1)
		check(night.clock==before and (not night.steps.playing or night.steps.stream_paused),"Safe while reading")
		await process_frame
		press(game,KEY_E)
		check(not night.reading and not night.steps.stream_paused,"Resume after reading")
		check(state.load_slot(0),"Reload trip")
		game.clues=0
		state.restore(game)
		check(game.clues==i+1,"Journal restored")
	check(not night.has_target() and not night.journal.lamp.visible,"Complete mystery")
	press(game,KEY_J)
	press(game,KEY_A)
	check(night.journal.page==2,"Browse journal")
	press(game,KEY_ESCAPE)
	game.sky.weather(0)
	game.set_economy(false)
	press(game,KEY_N)
	check(game.haunting.mode==Mode.SITES and game.haunting.sites.size()==5,"Enter site mode")
	press(game,KEY_N)
	check(not game.sky.eerie and game.haunting==null and is_equal_approx(game.sky.env.fog_density,base_fog),"Restore regular sky")
	press(game,KEY_N,true)
	press(game,KEY_N,true)
	check(game.haunting.mode==Mode.ALL and not game.haunting.has_target(),"Keep progress when switching")
	game.session=null
	game.queue_free()
	await create_timer(.15).timeout
	print("Horror failures ",failures)
	quit(1 if failures else 0)
