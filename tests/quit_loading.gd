extends SceneTree

# Issue a window close while the 3D world is waiting on render callbacks.
# Use the graphics driver and a disposable save directory, as in menus.gd.
func _initialize():
	root.unfocusable=true
	call_deferred("run")

func run():
	var state=root.get_node("GameState")
	var folder:=OS.get_environment("ALDER_TEST_DIR")
	if not OS.has_feature("editor") or not folder.is_absolute_path() or state.directory!=folder or not DirAccess.get_files_at(folder).is_empty():
		push_error("Set ALDER_TEST_DIR to a new empty absolute directory")
		quit(1)
		return
	change_scene_to_file("res://loading.tscn")
	await scene_changed
	while current_scene.bar.value<55:
		await process_frame
	print("Requesting close at ",current_scene.bar.value,"%")
	state.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	if not state.closing or not state.loading_world:
		push_error("Missed the shutdown window")
		quit(1)
		return
	while state.loading_world:await process_frame
	print("Loading finished before shutdown")
