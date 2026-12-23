extends SceneTree

func _initialize():
	var error:=preload("res://scripts/scenery_cache.gd").bake()
	print("Scenery cache ",error_string(error))
	quit(error)
