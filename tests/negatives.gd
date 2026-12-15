extends SceneTree
# Run against a fresh temporary save directory. No renderer or player data needed.
var failures:=0
var game
var story
var state

func check(valid:bool,reason:String):
	if valid:return
	failures+=1
	push_error(reason)

func key(code:Key):
	var event:=InputEventKey.new()
	event.pressed=true
	event.physical_keycode=code
	game._unhandled_input(event)

func _initialize():
	call_deferred("run")

func open_world(saved:bool):
	game=load("res://valley.tscn").instantiate()
	if saved:state.restore(game)
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.inspecting=false
	story=game.mercy

func run():
	state=root.get_node("GameState")
	var folder:=OS.get_environment("ALDER_TEST_DIR")
	if not OS.has_feature("editor") or not folder.is_absolute_path() or state.directory!=folder or not DirAccess.get_files_at(folder).is_empty():
		push_error("Use an empty temporary ALDER_TEST_DIR")
		quit(1)
		return
	check(state.create_new_game("Rue",0),"New test slot")
	open_world(false)
	var film=story.negatives
	check(film.sites.size()==3 and film.seen.is_empty() and not film.bound,"Empty evidence in legacy saves")
	game.island.landfall()
	key(KEY_V)
	check(not film.raised,"Must collect the camera")
	story._change(1,Vector2(0,2.1))
	key(KEY_E)
	key(KEY_E)
	var room=story.rooms[1]
	game.view_yaw=0.
	for i in 15:story.advance(.1)
	check(room.plate.position.z>.35 and not room.presence,"The second plate moves before the guest arrives")
	game.view_yaw=PI
	story.advance(.1)
	check(room.presence and room.figure.visible,"The guest moves in behind you")
	story.pos=Vector2(-3.38,-1.7)
	key(KEY_E)
	key(KEY_E)
	check(story.camera_found,"Camera in hand")
	story._change(0)
	key(KEY_J)
	key(KEY_V)
	check(story.panel=="album","Album opens through the journal")
	key(KEY_E)
	for id in [3,1,2]:
		var node:Node3D=film.sites[id]
		var aim:=node.global_position+Vector3.UP*1.22
		var found:=false
		for i in 15:
			var eye:=aim+node.global_basis.z.rotated(Vector3.UP,.08*(i-7))*4.4
			var spot:=Vector2(eye.x,eye.z)
			if not game.can_walk(spot):continue
			game.walker=spot
			game.update_camera(1.)
			game.camera.look_at(aim)
			found=true
			break
		check(found,"Walkable approach to shrine %d"%id)
		key(KEY_V)
		game.walking_speed=1.
		for i in 20:story.advance(.1)
		check(film.progress==0. and not film.image.visible,"Moving cannot expose the plate")
		game.walking_speed=0.
		for i in 7:story.advance(.1)
		check(film.progress>.5 and film.image.visible,"Figure appears in the viewfinder")
		await process_frame
		key(KEY_V)
		check(film.progress==0. and not film.image.visible,"Lowering resets an unfinished exposure")
		key(KEY_V)
		var glass:int=game.island.glass
		for i in 17:story.advance(.1)
		check(film.seen.has(id) and story.panel=="album" and game.island.glass==glass+1,"Develop a unique plate")
		key(KEY_E)
		key(KEY_V)
		for i in 19:story.advance(.1)
		check(film.raised and game.island.glass==glass+1,"No repeat rewards")
		key(KEY_M)
		check(not film.raised and game.hud.large,"Map lowers the camera")
		await process_frame
		key(KEY_M)
	check(film.seen==[1,2,3],"All sites in any order")
	key(KEY_C)
	key(KEY_4)
	key(KEY_4)
	key(KEY_C)
	check(film.bound and game.island.glass==1,"Only spend two glass for one knot")
	check(state.checkpoint(game) and state.load_slot(0),"Save the new evidence")
	game.queue_free()
	await process_frame
	open_world(true)
	film=story.negatives
	check(film.seen==[1,2,3] and film.bound and not film.raised,"Restore permanent evidence but never a camera in use")
	var life=game.survival
	life.protected=true
	life.struck()
	check(film.bound,"Fire protects the knot")
	life.protected=false
	life.struck()
	check(life.health==100. and not film.bound,"First strike consumes the knot")
	life.struck()
	check(life.health==87.,"Next strike damages normally")
	story._change(3)
	for i in 10:story.advance(.1)
	check(absf(story.possession-.77/58.)<.0001,"Full album slows possession")
	for i in 3:
		story._startle()
		story.advance(.25)
		story.camera()
		check(story.apparition==i and story.double.visible and story.double.global_transform.is_finite(),"Valid close-up pose")
		for j in 10:story.advance(.1)
		story.camera()
		check(not story.double.visible,"No stuck face")
	game.queue_free()
	await process_frame
	print("Negative failures ",failures)
	quit(1 if failures else 0)
