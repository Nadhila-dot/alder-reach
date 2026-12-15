extends SceneTree
# Exercise every authored objective, night rule and puzzle. Fast-travel only
# between test fixtures. The game still handles the same inputs as a player.
var failures:=0
var state
var game
var s
var v

func check(ok:bool,msg:String):
	if not ok:
		failures+=1
		push_error(msg)

func _initialize():
	call_deferred("run")

func press(key:Key):
	var event:=InputEventKey.new()
	event.physical_keycode=key
	event.pressed=true
	game._unhandled_input(event)

func load_game():
	change_scene_to_file("res://loading.tscn")
	await scene_changed
	if current_scene.intro:
		var intro=current_scene.intro
		check(intro.choose_route,"Campaign choice at first landfall")
		var choose:=InputEventKey.new()
		choose.pressed=true
		choose.physical_keycode=KEY_E
		intro._input(choose)
	for i in 3000:
		if current_scene and current_scene.name=="AlderReach":break
		await process_frame
		if DisplayServer.get_name()=="headless":RenderingServer.frame_post_draw.emit()
	game=current_scene
	game.set_process(false)
	game.set_physics_process(false)
	game.inspecting=false
	s=game.mercy
	v=s.vigils

func room(pos:Vector2):
	s.pos=pos
	press(KEY_E)

func place(p:Vector2,stop:String):
	game.driving=false
	game.walking_speed=0.
	var found:=false
	for r:float in [2.,2.45,1.65,1.44,3.21,4.46]:
		for i in 36:
			var dest:=p+Vector2.from_angle(TAU*i/36.)*r
			if not game.can_walk(dest):continue
			game.walker=dest
			found=true
			break
		if found:break
	check(found,"Walkable approach for "+stop)
	game.update_camera(1.)
	game.camera.look_at(game.land.at(p)+Vector3.UP*1.35)

func expose(frames:Array):
	var film=s.negatives
	var roll=film.roll
	var progress:Dictionary=v.snapshot()
	check(roll.spots.size()==8,"All eight portrait sites found on this map")
	for n in frames:
		if n not in roll.spots:continue
		var p:Vector3=roll.spots[n]
		place(Vector2(p.x,p.z),"Lost roll "+str(n))
		s.advance(.1)
		check(roll.index==n,"Portrait nearby "+str(n))
		press(KEY_V)
		game.walking_speed=1.
		for t in 5:s.advance(.1)
		check(roll.progress==0.,"Moving breaks exposure")
		game.walking_speed=0.
		for t in 9:s.advance(.1)
		var figures:=0
		for person in roll.cast:
			if person.visible:figures+=1
		check(figures==2,"A second witness appears in the lens")
		for t in 9:s.advance(.1)
		check(n in roll.frames and not film.raised and roll.index==0,"Develop frame "+str(n))
		s.advance(.1)
		check(roll.index==0,"The same frame cannot pay twice")
	press(KEY_N)
	press(KEY_V)
	check(s.panel=="roll","Read the lost roll through the archive")
	press(KEY_N)
	check(s.panel=="archive","Return to the archive")
	press(KEY_J)
	check(v.snapshot()==progress,"Side route leaves the investigation intact")

func pass_day():
	var camp=game.survival.camps[0]
	place(camp.center,"Watch fire")
	camp.fuel=130.
	press(KEY_U)
	check(s.panel=="vigil_sleep","Fire lets the player sleep")
	press(KEY_1)
	check(not s.life.night and s.life.day>v.last_night and camp.fuel<=10.1,"Fire pays for dawn")

func act_break(i:int):
	game.walker=s.island.house
	press(KEY_E)
	check(s.zone==1,"Return to kitchen")
	room(Vector2(0,-4.4))
	check(s.zone==2,"Infirmary after first seal")
	if i==4:
		room(Vector2(-3.38,-1.7))
		press(KEY_E)
		room(Vector2(3.38,-1.7))
		press(KEY_E)
		check(s.confession and s.prepared and v.active,"Second act unlocked")
		room(Vector2(3.38,-1.7))
		check(s.zone==2,"Projection gated until ninth vigil")
	else:
		room(Vector2(3.38,-1.7))
		room(Vector2(0,-4.4))
		check(s.zone==4,"Reach West Wing")
		room(Vector2(-3.38,-1.7))
		press(KEY_2)
		for t in 26:s.advance(.1)
		press(KEY_E)
		room(Vector2(3.38,-1.7))
		press(KEY_1)
		for t in 26:s.advance(.1)
		press(KEY_E)
		room(Vector2(0,1.55))
		press(KEY_E)
		check(s.carrying and s.record,"Find Mara")
		room(Vector2(0,4.4))
		room(Vector2(3.38,-1.7))
		press(KEY_E)
		check(s.rescued and s.full_rite and v.active,"Last act unlocked")
	room(Vector2(0,4.4))
	room(Vector2(0,1.52))
	check(s.panel=="sealed","Register cannot skip a vigil")
	press(KEY_E)
	room(Vector2(0,4.4))
	check(not s.indoor,"Leave for next set of vigils")

func run():
	state=root.get_node("GameState")
	var folder:=OS.get_environment("ALDER_TEST_DIR")
	if not OS.has_feature("editor") or not folder.is_absolute_path() or state.directory!=folder or not DirAccess.get_files_at(folder).is_empty():
		push_error("Use an empty temporary ALDER_TEST_DIR")
		quit(1)
		return
	check(state.create_new_game("Eden",0),"Temporary slot")
	await load_game()
	check(v.enabled and not v.active,"Long route starts with the original arrival")
	press(KEY_E)
	press(KEY_E)
	game.walker=s.island.chapel
	press(KEY_E)
	press(KEY_E)
	game.walker=s.island.house
	press(KEY_E)
	room(Vector2(0,1.7))
	press(KEY_E)
	room(Vector2(-3.38,-1.7))
	press(KEY_E)
	room(Vector2(3.38,-1.7))
	press(KEY_E)
	check(v.active and s.Mission.current(s).spot==0,"Evidence leads outside")
	room(Vector2(0,-4.4))
	check(s.zone==1,"First seal")
	room(Vector2(0,4.4))
	for i in 13:
		if i==4 or i==9:act_break(i)
		if i>0:pass_day()
		if i==6:
			expose([8,3,2,5])
			check(s.negatives.bound,"A pair of photos ties a knot")
			var saved:Dictionary=s.snapshot()
			check(state.checkpoint(game) and state.load_slot(0),"Save mid-campaign")
			await load_game()
			check(s.snapshot()==saved,"Vigil progress and evidence restore")
			expose([4,6,7,1])
			check(s.negatives.roll.complete,"All eight portraits developed")
		print("Vigil ",i+1," ",v.LIST[i][0])
		if not v.active or v.chapter!=i:
			check(false,"Active chapter "+str(i))
			break
		for j in v.LIST[i][1].size()-1:
			var row:Array=v.current
			check(v.step==j and s.Mission.current(s).point==v.destination(),"Route to "+row[0])
			place(v.destination(),row[0])
			match row[1]:
				"fuel":
					s.life.wood+=1
					press(KEY_E)
				"pantry":
					s.life.meals+=1
					press(KEY_G)
				"hunt":
					s.island.bow=true
					for mark in s.island.trails:
						game.walker=mark
						press(KEY_E)
				"plate1","plate2","plate3":
					press(KEY_V)
					for t in 17:s.advance(.1)
					check(s.panel=="album","Actual photo "+row[1])
					press(KEY_E)
				_:press(KEY_Z)
			s.advance(.1)
			check(v.step==j+1 and s.panel=="evidence","Recorded step "+row[0])
			press(KEY_E)
			if v.step!=j+1:break
		if not v.final_stop:break
		place(v.destination(),v.current[0])
		s.life.meals+=1
		press(KEY_Z)
		check(s.panel=="vigil_rest","Offer dusk")
		press(KEY_2)
		check(not s.life.night,"Decline dusk")
		press(KEY_Z)
		press(KEY_1)
		check(s.life.night,"Begin night")
		var task:String=v.current[1]
		press(KEY_Z)
		match task:
			"music","reverse":
				check(s.panel=="memorial","Open music box")
				await process_frame
				for t in 65:v.box._process(.1)
				var notes:Array=v.LIST[i][3].duplicate()
				if task=="reverse":notes.reverse()
				press(KEY_1+int(notes[0])%3)
				check(v.box.turn==0 and v.box.mask.visible,"Wrong note has a consequence")
				for note in notes:press(KEY_1+int(note)-1)
			"stare","back":
				if task=="back":game.camera.rotate_y(PI)
				for t in 61:s.advance(.1)
			"test":press(KEY_1+int(v.LIST[i][4])-1)
		check(v.chapter==i+1 and s.panel=="vigil_done","Complete vigil "+str(i+1))
		press(KEY_E)
		press(KEY_N)
		press(KEY_A)
		check(s.panel=="archive" and v.page<=i,"Archive pages")
		press(KEY_J)
		if v.chapter!=i+1:break
	check(v.complete,"Thirteen unique nights")
	if v.complete:
		game.walker=s.island.house
		press(KEY_E)
		room(Vector2(0,1.65))
		check(s.panel=="mark","Final knot opens the register")
		press(KEY_1)
		press(KEY_3)
		press(KEY_1)
		check(s.panel=="depart" and s.departing,"Last walk opens before the door")
		press(KEY_E)
		room(Vector2(0,4.4))
		check(s.ending==3,"Carry everyone home")
		check(s.negatives.roll.CODA[3] in s.lines,"A completed roll changes the epilogue")
	game.session=null
	game.queue_free()
	await process_frame
	print("Vigil failures ",failures)
	quit(1 if failures else 0)
