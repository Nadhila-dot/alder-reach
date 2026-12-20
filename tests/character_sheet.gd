extends SceneTree
# Render the actual runtime rig and material, including the moving coat.
# Pass -- res://assets/characters/other.glb to check another survivor.
const Returnee=preload("res://scripts/characters/returnee.gd")
const OUTPUT="res://previews/characters/"

func _initialize():
	call_deferred("run")

func run():
	var args:=OS.get_cmdline_user_args()
	var model:PackedScene=load(args[0]) if not args.is_empty() else Returnee.BASE
	if model==null:
		quit(1)
		return
	var view:=studio()
	for i in 3:
		var actor:=Returnee.new()
		actor.model=model
		view.add_child(actor)
		actor.position.x=(1.-i)*1.11
		var yaw:float=[.34,-1.43,-2.77][i]
		var look:=Vector2(yaw-.62 if i==0 else yaw,-.18)
		var velocity:=Vector3.RIGHT*6.1 if i==1 else Vector3.ZERO
		for frame in 60:
			actor.animate(1./60.,velocity,yaw,look,false,0.)
	for frame in 4:await process_frame
	RenderingServer.force_draw(false)
	var folder:=ProjectSettings.globalize_path(OUTPUT)
	DirAccess.make_dir_recursive_absolute(folder)
	var target:=folder+model.resource_path.get_file().get_basename()+"-sheet.png"
	var error:=view.get_texture().get_image().save_png(target)
	if error==OK:print(target)
	else:push_error(error_string(error))
	view.queue_free()
	await process_frame
	quit(error)

func studio()->SubViewport:
	var view:=SubViewport.new()
	view.size=Vector2i(2160,1200)
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var cam:=Camera3D.new()
	view.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=2.01
	cam.position=Vector3(0.,1.16,-5.7)
	cam.look_at(Vector3.UP*.9)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("1b1c21")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d4def0")
	env.ambient_light_energy=.35
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	cam.environment=env
	var floor_mesh:=MeshInstance3D.new()
	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.mesh.size=Vector2(96.,96.)
	var matte:=StandardMaterial3D.new()
	matte.albedo_color=Color("25262a")
	matte.roughness=1.
	matte.metallic_specular=0.
	floor_mesh.material_override=matte
	view.add_child(floor_mesh)
	var key:=DirectionalLight3D.new()
	view.add_child(key)
	key.look_at(Vector3(-.78,-.83,1.26))
	key.light_color=Color("ffecda")
	key.light_energy=1.02
	key.shadow_enabled=true
	key.directional_shadow_max_distance=14.
	key.shadow_blur=1.6
	key.light_angular_distance=3.25
	env.ssao_enabled=true
	env.ssao_radius=.18
	env.ssao_intensity=2.3
	env.ssao_detail=1.
	env.ssao_light_affect=.36
	env.ssao_ao_channel_affect=.42
	var rim:=DirectionalLight3D.new()
	view.add_child(rim)
	rim.look_at(Vector3(.42,-.38,-1.))
	rim.light_color=Color("b3daff")
	rim.light_energy=.94
	var glow:=OmniLight3D.new()
	view.add_child(glow)
	glow.position=Vector3(0.,1.6,1.6)
	glow.light_color=Color("ffb074")
	glow.light_energy=.78
	glow.omni_range=6.
	return view
