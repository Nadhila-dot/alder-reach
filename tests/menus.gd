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
			# Only inject the scripted keys. Real pointer motion can move the
			# highlighted row between rendering a menu and pressing an arrow.
			current_scene.set_process_unhandled_input(false)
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

func press(key:Key):
	var event:=InputEventKey.new()
	event.pressed=true
	event.physical_keycode=key
	current_scene._unhandled_input(event)

func check_game_settings(state):
	var game=current_scene
	var s=game.sandbox
	var ui=s.display
	var player=s.player
	var position:Vector2=game.walker
	press(KEY_TAB)
	check(ui.settings and ui.section==ui.Section.GAME,"Tab opens game settings")
	await create_timer(.32).timeout
	await shot("game-settings")
	check(ui.prefs.focus==0,"Initial focus stays on Graphics")
	if not game.graphics_locked():
		var tile=game.get_node("Moraine").get_child(0)
		var original_material:WeakRef=weakref(tile.material_override)
		for preset in [2,3,4,0,1]:
			press(KEY_RIGHT)
			await process_frame
			check(state.quality==preset and game.graphics_preset()==preset,"Apply "+state.QUALITY[preset])
			check(game.sky.finish.visible==(preset==3),"Cinematic post-processing")
			if game.sky.forward_plus:
				check(root.use_taa==(preset==3) and game.sky.cinematic_lighting==(preset==3),"Cinematic lighting and TAA")
			check(tile.material_override.shader.resource_path.ends_with("ground_lite.gdshader")==(preset==4),"Terrain material")
			if preset!=4:check(tile.material_override==original_material.get_ref(),"Reuse the loaded terrain maps")
			check(game.forest.low_spec==(preset==4) and game.sky.low_spec==(preset==4),"Forest and sea budgets")
		# These two share the same economy flag. Lighting still needs a refresh.
		var light_count:int=game.sky.canopy_lights.size()
		game.apply_graphics(3)
		check(game.sky.finish.visible and game.sky.canopy_lights.size()==light_count,"Reuse Cinematic lights")
		game.apply_graphics(1)
		check(not game.sky.finish.visible and not game.sky.cinematic_lighting,"Full restores lighting")
	press(KEY_DOWN)
	press(KEY_RIGHT)
	check(s.weather==2 and game.sky.hour==2 and state.weather==2,"Live sky")
	press(KEY_DOWN)
	press(KEY_RIGHT)
	check(s.foot_view.actor.model==s.foot_view.actor.BASE and state.survivor=="finch","Live survivor")
	check(s.player==player and game.walker==position and s.cases[0].opened,"Preserve journey")
	press(KEY_DOWN)
	press(KEY_LEFT)
	press(KEY_DOWN)
	press(KEY_ENTER)
	press(KEY_DOWN)
	press(KEY_RIGHT)
	check(state.music_muted and is_equal_approx(state.volume,.45),"Title music preferences")
	check(state.horror==1 and not game.roaming,"Legacy horror stays out of sandbox")
	var file:=ConfigFile.new()
	check(file.load(folder.path_join("preferences.cfg"))==OK,"Persist game settings")
	check(file.get_value("video","quality")==state.quality and file.get_value("video","weather")==2,"Persist graphics and sky")
	check(file.get_value("play","survivor")=="finch" and file.get_value("play","horror")==1,"Persist survivor and horror")
	check(file.get_value("audio","muted") and is_equal_approx(file.get_value("audio","volume"),.45),"Persist music")
	press(KEY_DOWN)
	check(ui.prefs.focus==0,"Wrap back to Graphics")
	press(KEY_DOWN)
	press(KEY_LEFT)
	press(KEY_TAB)
	check(not s.menu_open() and game.sky.hour==1,"Resume with restored sky")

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
	await check_game_settings(state)
	current_scene.driving=true
	check(state.slot==0 and current_scene.sky.hour==1,"New game and sky")
	current_scene.here=Vector2(6.,-114.)
	current_scene.yaw=-PI*.5
	current_scene.view_yaw=-1.49
	current_scene.align_car(1.)
	current_scene.update_camera(1.)
	await shot("bridge")
	current_scene.inspecting=false
	if not current_scene.graphics_locked():
		press(KEY_TAB)
		press(KEY_UP)
		press(KEY_LEFT)
		press(KEY_LEFT)
		press(KEY_TAB)
		check(state.quality==state.LOW_SPEC and current_scene.low_spec,"Select Low spec while driving")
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
	check(state.survivor=="finch","Title retains survivor chosen in the field")
	current_scene._activate(0)
	if not await wait_for_game("restore-"):return
	check(current_scene.sandbox.foot_view.actor.model==preload("res://assets/characters/finch.glb"),"Load same slot as Finch")
	print("Restored ",current_scene.here)
	check(current_scene.here==Vector2(6.,-114.) and is_equal_approx(current_scene.yaw,-PI*.5),"Restore pose")
	if not current_scene.graphics_locked():
		check(current_scene.low_spec and not current_scene.forest.models.has("sorrel"),"Load in Low spec")
		current_scene.inspecting=false
		press(KEY_TAB)
		press(KEY_RIGHT)
		press(KEY_TAB)
		check(current_scene.adaptive and current_scene.forest.models.has("sorrel"),"Restore deferred foliage when leaving Low spec")
	current_scene.queue_free()
	await create_timer(.4).timeout
	print("Menu failures ",failures)
	quit(0 if failures==0 else 1)
