extends SceneTree
# Use a fresh ALDER_TEST_DIR. Go through the actual menu, key routing, and slot
# serialization. Position jumps keep the timing checks independent of frame rate.
const Mission=preload("res://scripts/mission.gd")
var failures:=0
var game
var story
var island
var state

func check(ok:bool,message:String):
	if not ok:
		push_error(message)
		failures+=1

func _initialize():
	call_deferred("run")

func press(key:Key):
	var e:=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=key
	game._unhandled_input(e)

func ticks(count:int):
	for i in count:game._process(.1)

func visit(where:Vector2):
	story.pos=where
	check(story.rooms[story.zone].walkable(where),"Room point reachable "+str(where))
	game._process(.05)
	press(KEY_E)

func load_world(fresh:=false):
	change_scene_to_file("res://loading.tscn")
	await scene_changed
	check((current_scene.intro!=null)==fresh,"Only a new trip needs the opening story")
	if current_scene.intro:
		await process_frame
		var intro=current_scene.intro
		check(not state.loading_world,"The prologue appears before world loading")
		for line in intro.TEXT:
			check(intro.font.get_string_size(line,0,-1,21).x<755.,"Prologue line fits")
		check(intro.HAND.get_string_size("The last children of Mercy House",0,-1,60).x<755.,"Prologue title fits")
		var action:=InputEventKey.new()
		action.pressed=true
		action.physical_keycode=KEY_K # Exercise the original short route.
		intro._input(action)
	var end:=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<end and (not current_scene or current_scene.name!="AlderReach"):
		await process_frame
		if DisplayServer.get_name()=="headless":RenderingServer.frame_post_draw.emit()
	game=current_scene
	game.set_process(false)
	game.set_physics_process(false)
	game.inspecting=false
	story=game.mercy
	island=game.island

func run():
	root.size=Vector2i(1440,810)
	state=root.get_node("GameState")
	var folder:=OS.get_environment("ALDER_TEST_DIR")
	if not OS.has_feature("editor") or not folder.is_absolute_path() or state.directory!=folder or not DirAccess.get_files_at(folder).is_empty():
		push_error("Use a new temporary ALDER_TEST_DIR")
		quit(1)
		return
	check(state.create_new_game("Quinn",0),"Create temporary slot")
	await load_world(true)
	check(story.panel=="arrival" and not game.driving,"Storm opening on foot")
	check(game.can_walk(game.walker),"Waking up on dry land")
	ticks(12)
	check(game.survival.elapsed==0.,"Reading time is safe")
	await process_frame
	press(KEY_E)
	check(Mission.current(story).point==island.SHORE,"First goal points to the wreck")
	press(KEY_J)
	press(KEY_P)
	ticks(10)
	await process_frame
	check(story.panel=="prologue" and game.survival.elapsed==0.,"Replay from the journal pauses the simulation")
	var recap=game.hud.get_node("Prologue")
	var end_recap:=InputEventKey.new()
	end_recap.pressed=true
	end_recap.physical_keycode=KEY_P
	recap._input(end_recap)
	check(story.panel=="notes","Closing the replay returns to the journal")
	press(KEY_J)
	for p in [Vector2(-235,0),Vector2(234,0),Vector2(0,232),Vector2(0,-234)]:
		check(game.land.height(p)<0.,"Open water off each coast")
	check(game.can_drive(game.here,game.yaw),"Truck is accessible")
	for i in range(1445,1916):
		check(game.can_walk(Vector2(-19,i*.1)),"Walkable beach path "+str(i))
	press(KEY_E)
	check(Mission.current(story).point==island.chapel,"Survival tasks do not hide the chapel")
	check(island.glass==3 and game.survival.wood==1,"Salvage")
	press(KEY_C)
	press(KEY_1)
	press(KEY_2)
	press(KEY_2)
	check(island.bow and island.wards==1 and island.glass==0,"Craft resources charged once")
	await process_frame
	press(KEY_ESCAPE)
	for track in island.trails:
		game.walker=track
		check(game.can_walk(track),"Hunt stop accessible")
		press(KEY_E)
	check(island.hunt_step==3 and island.glass==2 and game.survival.meals==5,"Complete the hunt")
	press(KEY_E)
	check(game.survival.meals==5,"No duplicate reward")
	game.survival.warmth=33.
	press(KEY_C)
	press(KEY_3)
	press(KEY_C)
	check(game.survival.warmth>75. and game.survival.wood==0,"Broth for warmth")
	game.survival.elapsed=299.95
	ticks(1)
	check(island.hunt_step==0 and game.survival.day==2,"Next day's hunt")
	press(KEY_M)
	await process_frame
	press(KEY_M)
	game.walker=island.chapel
	check(game.can_walk(game.walker),"Chapel door accessible")
	press(KEY_E)
	check(story.ledger,"Ferry ledger")
	check(Mission.current(story).point==island.house,"Next stop is Mercy House")
	press(KEY_E)
	game.walker=island.house
	check(game.can_walk(game.walker),"House door accessible")
	press(KEY_E)
	check(story.indoor and game.camera.far==26.,"Enter kitchen")
	await process_frame
	check(not story.rooms[1].walkable(Vector2.ZERO),"Solid dinner table")
	press(KEY_F)
	press(KEY_R)
	check(not game.driving and story.zone==1,"No recovery shortcut inside")
	visit(Vector2(0,1.65))
	check(story.tape and story.panel=="tape","Supper tape")
	press(KEY_E)
	visit(Vector2(-3.38,-1.7))
	press(KEY_E)
	visit(Vector2(3.38,-1.7))
	press(KEY_E)
	visit(Vector2(0,-4.35))
	check(story.zone==2 and story.camera_found and story.transcript,"Upstairs with camera and transcript")
	visit(Vector2(-3.38,-1.7))
	press(KEY_E)
	visit(Vector2(3.38,-1.7))
	press(KEY_E)
	ticks(2)
	check(story.confession and story.sheltered and game.survival.protected,"Shelter restored")
	press(KEY_E)
	check(story.zone==3 and story.warded and island.wards==0,"Projection consumes a ward")
	ticks(200)
	check(absf(story.possession-.2)<.01,"Ward rate")
	press(KEY_T)
	press(KEY_1)
	check(story.shares==1 and story.possession==0.,"Share a memory")
	press(KEY_E)
	ticks(585)
	check(story.borrowed and story.double.visible,"The second face appears as the tether changes")
	ticks(10)
	check(story.rooms[3].figure.torso.rotation.x<.5 and not story.double.visible,"Body stays upright after the face retreats")
	press(KEY_X)
	check(story.zone==2 and not story.warded,"Emergency recall")
	press(KEY_E)
	story.possession=.99
	var health:float=game.survival.health
	ticks(9)
	check(story.zone==2 and game.survival.health<=health-23.,"Possession ejects and hurts")
	press(KEY_E)
	visit(Vector2(0,-4.34))
	check(story.zone==4,"Unburned west wing")
	check(Mission.current(story).spot==2,"Nurse’s camera is marked")
	story.camera_found=false
	check(Mission.current(story).task.begins_with("X") and Mission.current(story).spot<0,"No marker on a locked camera")
	story.camera_found=true
	story.ledger=false
	check(Mission.current(story).task.contains("chapel"),"Missing ledger points back to chapel")
	story.ledger=true
	visit(Vector2(-3.38,-1.7))
	press(KEY_1)
	check(not story.nell and story.possession>.22,"Counterfeit rejected")
	press(KEY_E)
	press(KEY_2)
	ticks(25)
	check(story.nell and story.panel=="anchor","Living nurse authenticated")
	check(Mission.current(story).spot==3,"The ferry token is next")
	press(KEY_E)
	visit(Vector2(3.38,-1.7))
	press(KEY_1)
	ticks(25)
	check(story.kit,"Ferry victim released")
	press(KEY_E)
	# Reproduce finding both names without hearing Mara in the real ward.
	story.confession=false
	check(Mission.current(story).task.begins_with("X"),"Guide back to the confession")
	visit(Vector2(0,1.65))
	check(story.panel=="original" and not story.carrying,"The recording cannot start rescue yet")
	check(Mission.missing(story).size()==1 and story.lines.back().contains("M. VENN"),"Only the missing confession is listed")
	await process_frame
	press(KEY_E)
	press(KEY_X)
	check(Mission.current(story).spot==2 and story.nell and story.kit,"Recall preserves identities and points to Mara")
	visit(Vector2(-3.38,-1.7))
	press(KEY_E)
	visit(Vector2(3.38,-1.7))
	visit(Vector2(0,-4.34))
	check(Mission.current(story).spot==4 and story.prompt()!="Play the original recording","No replay loop after confession")
	visit(Vector2(0,1.65))
	press(KEY_E)
	check(story.record and story.carrying,"Extraction begins")
	check(Mission.current(story).spot==0,"Infirmary door first, cot second")
	press(KEY_X)
	check(story.panel=="abandon" and story.carrying,"Accidental recall does not abandon Mara")
	press(KEY_1)
	check(story.carrying and story.panel=="","Cancel recall")
	check(state.checkpoint(game) and state.load_slot(0),"Save during crossing")
	var saved:Dictionary=story.snapshot()
	game.session=null
	await load_world()
	check(story.snapshot()==saved and island.bow and story.zone==4 and story.carrying,"Crossing and backpack restore")
	visit(Vector2(0,4.38))
	check(Mission.current(story).spot==3 and Mission.current(story).task.contains("TRAVELER"),"Return to the marked cot")
	visit(Vector2(3.38,-1.7))
	check(story.rescued and story.full_rite,"Return Mara to the ward")
	press(KEY_E)
	visit(Vector2(0,4.35))
	visit(Vector2(0,1.6))
	press(KEY_1)
	check(story.mark and story.ending==0,"Taking the mark alone never signs")
	story.transcript=false
	press(KEY_3)
	check(story.panel=="notes" and story.ending==0,"No counter-rite without transcript")
	story.transcript=true
	press(KEY_ESCAPE)
	for i in 3:
		story.ending=0
		press(KEY_E)
		press([KEY_1,KEY_2,KEY_3][i])
		check(story.panel=="confirm" and story.ending==0,"Confirmation required")
		press(KEY_1)
		if i==2:
			check(story.departing and story.ending==0,"Carry the register out before escape")
			press(KEY_E)
			visit(Vector2(0,4.42))
		check(Mission.current(story).phase=="STORY COMPLETE","Stop guidance after an ending")
		check(story.ending==i+1 and story.panel=="end","Ending "+str(i+1))
		await process_frame
		press(KEY_E)
	check(not story.indoor and game.camera.far>1000. and game.sky.sun.visible,"Return outdoors")
	game.session=null
	game.queue_free()
	await process_frame
	print("Mercy failures ",failures)
	quit(1 if failures else 0)
