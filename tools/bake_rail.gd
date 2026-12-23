extends SceneTree
# Bake from the same rail cut and shelter grid the game will use.
func _initialize():
	call_deferred("run")

func run():
	var world=load("res://sandbox.tscn").instantiate()
	world.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(world)
	var start:=Time.get_ticks_usec()
	var track=world.sandbox.train.track
	var rail_error:Error=track.bake(world.land.railway,world.land)
	print("Static railway ",error_string(rail_error)," ",(Time.get_ticks_usec()-start)/1000," ms")
	if not ClassDB.class_exists(&"AlderLightBake"):
		print("Native lighting baker unavailable, skipping optional lighting")
		world.free()
		quit(int(rail_error!=OK))
		return
	start=Time.get_ticks_usec()
	var cache=preload("res://scripts/light_cache.gd")
	var error:=cache.bake(world.land,world.sandbox.SITES)
	print("Rail lighting ",error_string(error)," ",(Time.get_ticks_usec()-start)/1000," ms")
	if error==OK and not cache.read(world.land,world.sandbox.SITES):error=ERR_INVALID_DATA
	world.free()
	quit(int(error!=OK or rail_error!=OK))
