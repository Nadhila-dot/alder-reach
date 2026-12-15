extends SceneTree

var game
var life
var failures:=0

func check(ok:bool,message:String):
	if not ok:
		push_error(message)
		failures+=1

func _initialize():
	call_deferred("run")

func press(key:Key):
	var event:=InputEventKey.new()
	event.physical_keycode=key
	event.pressed=true
	game._unhandled_input(event)

func run():
	var state=root.get_node("GameState")
	var folder:=OS.get_environment("ALDER_TEST_DIR")
	if not OS.has_feature("editor") or not folder.is_absolute_path() or state.directory!=folder or not DirAccess.get_files_at(folder).is_empty():
		push_error("Set ALDER_TEST_DIR to an empty temporary folder")
		quit(1)
		return
	game=load("res://valley.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.inspecting=false
	life=game.survival
	check(life.camps.size()==5 and life.drops.size()==13,"Map survival points")
	check(not life.night and game.sky.eerie==0.,"Daylight at start")
	var camp=life.camps[0]
	for site in life.camps+life.drops:
		var entrance:Vector3=site.to_global(Vector3(0,0,1.18))
		check(game.can_walk(Vector2(entrance.x,entrance.z)),str(site.name)+" accessible")
		check(game.land.road(site.center)>3.,"Off the road")
	game.here=life.drops[0].center
	press(KEY_E)
	check(life.wood==0,"Only search on foot")
	game.here=game.SPAWN
	game.driving=false
	for i in 2:
		game.walker=life.drops[i].center+Vector2(0,1.)
		press(KEY_E)
		press(KEY_E)
		check(life.wood==i+1 and life.drops[i].searched and not life.drops[i].goods.visible,"No double collection")
	game.walker=camp.center+Vector2(0.,.86)
	press(KEY_E)
	press(KEY_E)
	check(camp.fuel>life.night_seconds and life.wood==0 and not camp.fire.visible,"Stock enough for tonight")
	press(KEY_G)
	check(life.meals==2 and camp.meals==1,"Share food at camp")
	life.meals=0
	life.food=27.
	press(KEY_B)
	check(life.food==75. and camp.meals==0,"Use camp pantry")
	press(KEY_ESCAPE)
	game._process(.1)
	check(life.elapsed==0.,"Pause freezes needs")
	press(KEY_ESCAPE)
	press(KEY_M)
	await process_frame
	press(KEY_M)
	life.elapsed=life.day_seconds-.125
	life.advance(.25)
	check(life.night and life.protected and camp.fire.visible and is_equal_approx(camp.fuel,129.875),"Fire starts and burns only at night")
	var health:float=life.health
	life.struck()
	check(life.health==health,"Fire wards off an attack")
	var haunt=game.haunting
	for i in 80:
		life.advance(.25)
		haunt.advance(.1)
	check(game.sky.eerie>.78 and not haunt.visitor.visible,"Night and shelter")
	haunt.fire_watch=0.
	for i in 30:
		game.view_yaw=i*.32
		game.update_camera(.1)
		haunt.fire_watch=0.
		haunt.advance(.1)
		if haunt.phase==haunt.Phase.PERIMETER:break
	check(haunt.phase==haunt.Phase.PERIMETER,"Visitor can approach firelight")
	var point:=Vector2(haunt.visitor.position.x,haunt.visitor.position.z)
	check(point.distance_to(camp.center)>=7.,"Visitor respects lit camp boundary")
	for i in 75:haunt.advance(.1)
	check(life.health==health and not haunt.visitor.visible,"Safe while the fire burns")
	check(state.create_new_game("Camper",0),"Create test slot")
	game.session=state
	check(state.checkpoint(game),"Save at camp")
	var saved=life.snapshot()
	life.restore({})
	check(state.load_slot(0),"Load camp")
	state.restore(game)
	life.restore(game.survival_data)
	check(life.snapshot()==saved and life.protected and camp.fire.visible,"Restore inventory, fire, crates and time")
	for i in 400:life.advance(.25)
	check(life.day==2 and not life.night and not life.dead and not camp.fire.visible,"Survive the night")
	check(not life.drops[0].searched and life.drops[0].goods.visible,"Resupply at dawn")
	life.elapsed=life.day_seconds
	game.walker=Vector2(-50,60)
	life.food=100.
	for i in 470:life.advance(.25)
	check(life.dead and life.cause=="The cold took you","Freezing can end the run")
	await process_frame
	press(KEY_ENTER)
	check(life.day==2 and life.health==100. and not life.night and game.driving and game.here.distance_to(game.SPAWN)<1.,"Retry from the same dawn")
	life.food=0.
	for i in 270:life.advance(.25)
	check(life.dead and life.cause=="You ran out of food","Starvation can end the run")
	press(KEY_ENTER)
	# A complete bag of scares has four different visuals and sounds.
	var previous:=-1
	var rng:=RandomNumberGenerator.new()
	rng.seed=240
	for cycle in 4:
		var clips:={}
		for i in 4:
			var length:float=haunt.fright.begin("Cabin",rng)
			var which:int=haunt.fright.last
			check(previous!=which,"No consecutive repeats")
			previous=which
			clips[haunt.fright.SOUNDS[which].resource_path]=true
			for step in 12:
				haunt.fright.stage(game.camera,haunt.visitor,length*(1.-step/12.))
				check(haunt.fright.global_transform.is_finite() and haunt.visitor.global_transform.is_finite(),"Finite scare transforms")
		check(clips.size()==4,"All four scares in rotation")
	haunt.fright.hide()
	life.struck()
	check(life.health==87.,"Day attack damage")
	life.elapsed=life.day_seconds+10.
	life.struck()
	check(life.health==61.,"Night attacks are stronger")
	game.session=null
	game.queue_free()
	await create_timer(.16).timeout
	print("Survival failures ",failures)
	quit(int(failures>0))
