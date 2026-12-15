extends SceneTree
# Run without --windowed or --fullscreen, so the check sees the project's default.
func _initialize():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless":
		push_error("Requires a graphical display")
		quit(1)
		return
	var state:=root.get_node("GameState")
	await create_timer(.85).timeout
	var started:=root.mode
	print("Startup mode ",started," quality ",state.QUALITY[state.quality])
	var event:=InputEventKey.new()
	event.keycode=KEY_F11
	event.physical_keycode=KEY_F11
	event.pressed=true
	Input.parse_input_event(event)
	await create_timer(.95).timeout
	print("After F11 ",root.mode)
	var ok:=started==Window.MODE_FULLSCREEN and root.mode==Window.MODE_WINDOWED
	if "--low-spec" in OS.get_cmdline_user_args():ok=ok and state.quality==state.LOW_SPEC
	quit(0 if ok else 1)
