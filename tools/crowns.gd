extends SceneTree
# Regenerate after editing Arbor. Render the same high-detail mesh in eight
# directions. One row per species and growth form, without sky, fog or sun.
const Atlas=preload("res://scripts/crown_atlas.gd")
const Arbor=preload("res://scripts/arbor.gd")
func _initialize():
	root.unfocusable=true
	call_deferred("bake")

func material(broad:bool,wood:bool)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://tools/crowns.gdshader")
	mat.set_shader_parameter("branches",preload("res://assets/flora/fir_sprays.res"))
	mat.set_shader_parameter("leaves",preload("res://assets/flora/cottonwood.png"))
	mat.set_shader_parameter("lighting",preload("res://assets/flora/leaf_light.res"))
	mat.set_shader_parameter("timber",wood)
	mat.set_shader_parameter("broad",broad)
	return mat

func bake():
	if DisplayServer.get_name()=="headless":
		push_error("A rendering device is required")
		quit(1)
		return
	var view:=SubViewport.new()
	var strip:=Vector2i(Atlas.TILE.x*Atlas.VIEWS,Atlas.TILE.y)
	view.size=strip*2
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.mesh_lod_threshold=.001
	root.add_child(view)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=24.
	camera.position=Vector3(0.,12.,24.)
	view.add_child(camera)
	var maps:Array[Image]=[]
	for i in 2:maps.append(Image.create(strip.x,strip.y*Atlas.ROWS,false,Image.FORMAT_RGBA8))
	for row in Atlas.ROWS:
		var broad:=row>=9
		var tree:=Arbor.new().make(broad,(row/3)%3,row%3)
		var mesh:Mesh=tree.body
		var frame:=Atlas.frame(mesh,row)
		var wood:=material(broad,true)
		var leaf:=material(broad,false)
		var band:=Node3D.new()
		view.add_child(band)
		var pitch:=camera.size*Atlas.TILE.x/Atlas.TILE.y
		for k in Atlas.VIEWS:
			var item:=MeshInstance3D.new()
			item.mesh=mesh
			item.set_surface_override_material(0,wood)
			item.set_surface_override_material(1,leaf)
			var basis:=Basis(Vector3.UP,-TAU*k/Atlas.VIEWS).scaled(Vector3(pitch/frame.g,camera.size/frame.b,1.))
			item.transform=Transform3D(basis,Vector3(pitch*(k+.5-Atlas.VIEWS*.5),-frame.a*camera.size/frame.b,0.))
			band.add_child(item)
		for index in 2:
			wood.set_shader_parameter("orientation",index==1)
			leaf.set_shader_parameter("orientation",index==1)
			await process_frame
			RenderingServer.force_draw(false,0.)
			var img:=view.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			if img.get_used_rect().size.x<strip.x:
				push_error("Incomplete crown strip")
				quit(1)
				return
			img.fix_alpha_edges()
			img.shrink_x2()
			maps[index].blit_rect(img,Rect2i(Vector2i.ZERO,strip),Vector2i(0,row*strip.y))
		band.free()
		print("Row ",row," ",frame)
	for i in 2:
		var img:=maps[i]
		img.fix_alpha_edges()
		# No screen-space depth displacement. Two channels suffice for the
		# normal. Reinvest the saved space in a taller silhouette.
		if i:img.convert(Image.FORMAT_RG8)
		img.generate_mipmaps()
		var path:="res://assets/flora/"+("crown_vectors" if i else "crown_color")+".res"
		var err:=ResourceSaver.save(ImageTexture.create_from_image(img),path,ResourceSaver.FLAG_COMPRESS)
		if err!=OK:
			quit(err)
			return
	view.queue_free()
	await process_frame
	quit()
