extends SceneTree

# Exercise the copied menu controllers with a separate temporary profile.
var folder:=OS.get_environment("ALDER_TEST_DIR")
var failures:=0
func _initialize():
	root.unfocusable=true
	call_deferred("run")

func check(ok:bool,reason:String):
	if not ok:
		failures+=1
		push_error(reason)

func shot(name:String):
	for i in 6:await process_frame
	print(name," ",current_scene)
	root.get_texture().get_image().save_jpg(folder.path_join(name+".jpg"),.96)

func wait_for_game(prefix: String = "")->bool:
	var previous := 0.0
	var saw_camp := false
	var deadline := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if current_scene and current_scene.name=="MercyHouse":
			check(saw_camp, "Campsite shown before entering world")
			check(previous == 100.0, "Loading reached 100%")
			return true
		if current_scene and current_scene.name=="Loading":
			var value: float = current_scene.bar.value
			check(value >= previous, "Progress went backwards")
			if previous < 55 and value >= 55:
				root.get_texture().get_image().save_jpg(folder.path_join(prefix + "terrain.jpg"), .96)
			if value == 100 and not saw_camp and current_scene.get_node("UI/Controller/Background").ink.get_shader_parameter("dissolve") == 1.0:
				saw_camp = true
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(folder.path_join(prefix + "camp.jpg"), .96)
			previous = value
	push_error("Loading timed out")
	quit(1)
	return false

func run():
	var state=root.get_node("GameState")
	if not OS.has_feature("editor") or not folder.is_absolute_path() or state.directory!=folder or not DirAccess.get_files_at(folder).is_empty():
		push_error("Set ALDER_TEST_DIR to a new, empty absolute directory")
		quit(1)
		return
	change_scene_to_file("res://main_menu.tscn")
	await scene_changed
	# A returning player can already have the pointer over the menu before
	# the first layout frame. Exercise the same signal as an early hover.
	var menu=current_scene.find_child("MenuArea",true,false)
	menu.buttons[2].mouse_entered.emit()
	check(menu.selected_index==2,"Early Settings hover")
	menu.buttons[0].mouse_entered.emit()
	await shot("home")
	check(menu.tree_rest_positions.size()==menu.trees.size(),"Menu tree positions ready")
	current_scene.find_child("Settings",true,false).pressed.emit()
	await shot("settings")
	current_scene._on_button_pressed(2)
	current_scene._on_button_pressed(3)
	check(state.quality==1 and state.weather==1,"Preset selection")
	check(state.survivor=="finch","Default survivor")
	current_scene._on_button_pressed(5)
	check(state.survivor=="rowan","Switch to Rowan")
	current_scene._cycle(-1)
	check(state.survivor=="finch","Cycle back to Finch")
	current_scene._cycle(1)
	current_scene._go_back()
	var prefs:=ConfigFile.new()
	check(prefs.load(folder.path_join("preferences.cfg"))==OK and prefs.get_value("play","survivor")=="rowan","Local preference")
	for i in 4:await process_frame
	current_scene.find_child("Start",true,false).pressed.emit()
	await shot("start")
	current_scene.name_field.text="Road Trip"
	current_scene._confirm()
	await shot("load")
	if not await wait_for_game():return
	await shot("arrival")
	check(current_scene.sandbox.foot_view.actor.model==preload("res://assets/characters/rowan.glb"),"Start as Rowan")
	check(current_scene.sandbox!=null and not current_scene.driving and current_scene.sandbox.intro>0.,"Sandbox opening")
	current_scene.inspecting=false
	var start_event:=InputEventKey.new()
	start_event.pressed=true
	start_event.physical_keycode=KEY_E
	current_scene._unhandled_input(start_event)
	await create_timer(.85).timeout
	check(current_scene.sandbox.cases[0].opened,"Opening case")
	await shot("beach")
	current_scene.driving=true
	check(state.slot==0 and current_scene.sky.hour==1,"New game and sky")
	current_scene.here=Vector2(6.,-114.)
	current_scene.yaw=-PI*.5
	current_scene.view_yaw=-1.49
	current_scene.align_car(1.)
	current_scene.update_camera(1.)
	await shot("bridge")
	current_scene.inspecting=false
	current_scene._pause(true)
	var event:=InputEventKey.new()
	event.pressed=true
	event.physical_keycode=KEY_BACKSPACE
	current_scene._unhandled_input(event)
	for i in 5:await process_frame
	current_scene.find_child("Load",true,false).pressed.emit()
	await shot("slots")
	check(current_scene.name_labels[0].text=="Road Trip","Save name")
	current_scene._request_delete(0)
	await shot("confirm")
	current_scene._close_delete_confirm()
	check(state.slot_exists(0),"Cancel deletion")
	state.survivor="finch"
	current_scene._activate(0)
	if not await wait_for_game("restore-"):return
	check(current_scene.sandbox.foot_view.actor.model==preload("res://assets/characters/finch.glb"),"Load same slot as Finch")
	print("Restored ",current_scene.here)
	check(current_scene.here==Vector2(6.,-114.) and is_equal_approx(current_scene.yaw,-PI*.5),"Restore pose")
	current_scene.queue_free()
	await create_timer(.4).timeout
	print("Menu failures ",failures)
	quit(0 if failures==0 else 1)
