extends SceneTree
# Import the prefiltered light and coverage channels without regenerating mips.
func _initialize():
	var path:=OS.get_cmdline_user_args()[0]
	var data:=FileAccess.get_file_as_bytes(path)
	var fir:="--fir" in OS.get_cmdline_user_args()
	var image:=Image.create_from_data(1536 if fir else 768,768 if fir else 512,true,Image.FORMAT_RGBA8,data)
	if not image or image.is_empty():
		quit(1)
		return
	var file:="fir_sprays.res" if fir else "leaf_light.res"
	var result:=ResourceSaver.save(ImageTexture.create_from_image(image),"res://assets/flora/"+file,ResourceSaver.FLAG_COMPRESS)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(0 if result==OK else 1)
