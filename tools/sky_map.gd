extends SceneTree
# Godot --headless --script tools/sky_map.gd -- /path/to/kloofendal_38d_partly_cloudy_puresky_4k.hdr
# Keep cloud opacity and local brightness. The sun and the colour of the
# air are evaluated separately so the four lighting presets stay aligned.
func _initialize():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		quit(1)
		return
	var src:=Image.load_from_file(args[0])
	if not src or src.get_size()!=Vector2i(4096,2048):
		quit(1)
		return
	src.convert(Image.FORMAT_RGBAF)
	var vault:=Image.create(4096,1024,false,Image.FORMAT_RG8)
	var altitude:=(1024.-592.)*TAU/4096.
	var ring:=PackedFloat32Array()
	for x in 4096:ring.append(cos((x-2456.)*TAU/4096.)*cos(altitude))
	for y in 1024:
		var theta:=(1024.-y)*TAU/4096.
		var lat:=sin(theta)
		var horiz:=cos(theta)
		var base:=.088+.21*pow(1.-lat,3.)
		for x in 4096:
			var c:=src.get_pixel(x,y)
			var separation:=1.-(lat*sin(altitude)+horiz*ring[x])
			var halo:=.022/(.018+separation)
			var blue:=.354+.23*pow(1.-lat,3.)+.29*halo/(halo+.21)
			var density:=smoothstep(blue,.999,c.r/maxf(.001,c.b))
			var value:=log(maxf(.01,c.g)/(base+halo))*.307+.28
			vault.set_pixel(x,y,Color(density,clampf(value,.0,1.),0.))
	vault.generate_mipmaps()
	var result:=ResourceSaver.save(ImageTexture.create_from_image(vault),"res://assets/surface/day_sky.res",ResourceSaver.FLAG_COMPRESS)
	quit(result)
