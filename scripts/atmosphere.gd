extends Node3D

var sun := DirectionalLight3D.new()
var env := Environment.new()
const Land=preload("res://scripts/land.gd")
const Scenery=preload("res://scripts/scenery_cache.gd")
var scenery:Resource
var lake:=MeshInstance3D.new()
var sky_mat := ShaderMaterial.new()
const SUN = Vector3(.471,.292,-.882)
var correction:=ShaderMaterial.new()
var canopy_lights:Array[SpotLight3D]=[]
var finish:=ColorRect.new()
var compatibility:=RenderingServer.get_current_rendering_method()=="gl_compatibility"
var forward_plus:=RenderingServer.get_current_rendering_method()=="forward_plus"

var low_spec:=false
var probe_light:CompositorEffect
var hybrid:=false
var cinematic_lighting:=false
var indirect:="--gi" in OS.get_cmdline_user_args()
var hour:=0
var eerie:=0.
var water:=ShaderMaterial.new()
var sea:=ShaderMaterial.new()
var direction:=SUN.normalized()
const DIRECTIONS=[SUN,Vector3(.45,1.,-.23),Vector3(.45,1.,-.23),Vector3(.76,.135,-.62)]

# Limit sky radiance updates while crossing a site boundary.
func haunt(strength:float):
	var level:=snappedf(strength,1./32.)
	if level==eerie:return
	eerie=level
	weather(hour)

func weather(mode:int):
	hour=mode
	direction=DIRECTIONS[mode].normalized()
	var cloudy:=mode==2
	sun.look_at(-direction,Vector3.UP)
	sun.light_color=Color(["ffe1b9","fff6e8","e8f0ff","ffc196"][mode])
	sun.light_energy=[2.77,2.91,.59,2.19][mode]*(.51 if compatibility else 1.)
	sun.shadow_enabled=not cloudy
	sky_mat.set_shader_parameter("sun",direction)
	sky_mat.set_shader_parameter("cover",1. if cloudy else 0.)
	RenderingServer.global_shader_parameter_set("daylight",Vector4(direction.x,direction.y,direction.z,0. if cloudy else lerpf(1.,.045,eerie)))
	env.fog_light_color=Color(["b1bfd0","bacfe3","a5b4c1","dab6a0"][mode])
	env.ambient_light_energy=[1.03,.88,1.01,.81][mode]*(.76 if cinematic_lighting else 1.)
	env.tonemap_exposure=[.96,.86,.97,.97][mode]
	env.volumetric_fog_albedo=Color(["ffe4c8","eff6ff","c3d2de","ffd3b5"][mode])
	for light in canopy_lights:light.visible=mode==0 and current_mode==0 and cinematic_lighting
	correction.set_shader_parameter("shafts",not cloudy and eerie<.25)
	# Recompute both variants when leaving the car, changing quality or cycling skies.
	var close_up:=indirect and current_mode==0
	env.fog_density=.00091 if close_up else .00153
	env.fog_sky_affect=.085 if current_mode in [1,3] else .06
	env.fog_sun_scatter=.035
	env.fog_light_energy=.59
	sky_mat.set_shader_parameter("eerie",eerie)
	water.set_shader_parameter("eerie",eerie)
	sea.set_shader_parameter("eerie",eerie)
	if eerie>0.:
		sun.light_energy*=lerpf(1.,.052,eerie)
		sun.light_color=sun.light_color.lerp(Color("afc9e8"),eerie)
		env.ambient_light_energy*=lerpf(1.,.43,eerie)
		env.fog_light_color=env.fog_light_color.lerp(Color("516a84"),eerie)
		env.fog_light_energy=lerpf(env.fog_light_energy,.23,eerie)
		env.fog_density=lerpf(env.fog_density,.052 if cloudy else .043,pow(eerie,7.))
		env.fog_sky_affect=lerpf(env.fog_sky_affect,.66,eerie)
		env.fog_sun_scatter*=1.-eerie
		env.volumetric_fog_albedo=env.volumetric_fog_albedo.lerp(Color("668498"),eerie)
		if eerie>.25:
			for light in canopy_lights:light.visible=false

	if hybrid:probe_light.set_sky(direction,sun.light_energy*.25,env.ambient_light_energy)

func prepare_light(probes:Image):
	probe_light=preload("res://scripts/rail_light.gd").new()
	probe_light.install(probes)

func activate_light(camera:Camera3D):
	if not probe_light.available() or camera.compositor:
		probe_light=null
		push_warning("Rail lighting unavailable. Keeping SDFGI.")
		return
	var compositor:=Compositor.new()
	compositor.compositor_effects=[probe_light]
	probe_light.set_sky(direction,sun.light_energy*.25,env.ambient_light_energy)
	camera.compositor=compositor
	hybrid=true
	probe_light.enabled=cinematic_lighting
	env.sdfgi_enabled=false
	print("Rail lighting active")

var current_mode:=-1
func mode_changed(economy:bool,car:bool)->bool:
	return current_mode!=int(economy)+2*int(car)

func _build_canopy_lighting():
	# Warm bounce from the open banks into the shadow of the gorge.
	_bounce(Vector3(33.,15.,-118.),Vector3(21.,1.,-113.),1.56,36.,36.)
	_bounce(Vector3(15.,8.,-109.),Vector3(12.,1.,-98.),1.83,29.,47.)
	_bounce(Vector3(40.,10.,-121.),Vector3(52.,6.,-125.),.92,33.,58.)
	_bounce(Vector3(42.,17.,-120.),Vector3(32.,6.,-127.),2.5,27.,36.)
	_bounce(Vector3(-56.,13.,55.),Vector3(-65.,10.,60.),2.48,24.,33.)
	_bounce(Vector3(-62.,14.,90.),Vector3(-68.,15.,97.),2.13,19.,39.)
	_bounce(Vector3(-53.,14.,12.),Vector3(-65.,8.,5.),2.4,26.,34.)
	_haze(Vector3(20.,3.1,-110.),Vector3(49.,11.,32.),.022)
	_haze(Vector3(44.,2.4,-125.),Vector3(28.,9.,24.),.074)
	_haze(Vector3(-59.,10.,60.),Vector3(75.,8.,28.),.026)
	_haze(Vector3(-25.,3.,27.),Vector3(66.,9.,49.),.016)
	_haze(Vector3(-57.,13.2,82.),Vector3(22.,16.,18.),.019)
	_haze(Vector3(-145.,26.,-46.),Vector3(55.,6.,28.),.017)
	# Cool skylight in the shade between trunks separates the near canopy
	# from the opposite slope. The sun still colours the lit edges.
	_haze(Vector3(-49.,10.,92.),Vector3(51.,15.,38.),.039,true)
	_haze(Vector3(-91.,16.,52.),Vector3(72.,22.,69.),.022,true)
	_haze(Vector3(-135.,23.,8.),Vector3(51.,15.,49.),.022,true)
	_haze(Vector3(-44.,6.,29.),Vector3(47.,11.,43.),.016,true)
	_bounce(Vector3(-66.,17.,60.),Vector3(-76.,10.,66.),.79,24.,26.)
	# Leaf breaks casting narrow beams on the trail, plus a cooler pool at the creek.
	_sunbreak(Vector3(-49.,19.,60.),Vector3(-61.,8.,82.),12.,3.26)
	_sunbreak(Vector3(-58.,22.,43.),Vector3(-69.,9.,64.),13.,3.15)
	_sunbreak(Vector3(32.,15.,-105.),Vector3(15.,2.,-110.),15.,2.45)

func configure(economy:bool,car:bool):
	current_mode=int(economy)+2*int(car)
	var cruise:=not indirect
	var close_up:=indirect and not car and not economy
	env.volumetric_fog_enabled=forward_plus and close_up
	env.ssao_enabled=forward_plus and indirect and not economy
	env.ssao_light_affect=.43
	env.ssil_enabled=false
	# Only Cinematic allocates the GI cascades.
	env.sdfgi_cascades=4
	env.sdfgi_min_cell_size=.42
	env.sdfgi_use_occlusion=true
	env.sdfgi_read_sky_light=true
	env.sdfgi_bounce_feedback=.36
	env.sdfgi_energy=.82
	cinematic_lighting=indirect and forward_plus and not economy
	if cinematic_lighting and canopy_lights.is_empty():_build_canopy_lighting()
	env.sdfgi_enabled=cinematic_lighting and not hybrid
	if hybrid:probe_light.enabled=cinematic_lighting
	env.ssr_enabled=forward_plus and indirect and not economy
	env.ssr_max_steps=32
	env.ssr_fade_in=.2
	env.ssr_fade_out=2.2
	env.ssr_depth_tolerance=.16
	if forward_plus:
		get_viewport().use_taa=indirect and not economy
		get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED if indirect and not economy else Viewport.SCREEN_SPACE_AA_FXAA
	env.glow_enabled=close_up
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL if economy or cruise else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=25. if low_spec else (30. if economy else (34. if cruise else 41.))
	sun.directional_shadow_blend_splits=indirect and not economy
	sun.shadow_opacity=.89 if economy else .93
	sun.shadow_blur=1.03
	weather(hour)
	finish.visible=indirect and not economy
	correction.set_shader_parameter("driving",car)

func _process(_dt:float):
	if not finish.visible:return
	var eye:=get_viewport().get_camera_3d()
	if not eye:return
	var point:=eye.global_position+direction*500.
	var center:=Vector2(-3.,-3.)
	if not eye.is_position_behind(point):
		center=eye.unproject_position(point)/get_viewport().get_visible_rect().size
	correction.set_shader_parameter("sun_uv",center)

func _ready():
	var world := WorldEnvironment.new()
	var sky := Sky.new()
	sky_mat.shader = preload("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("vault",preload("res://assets/surface/day_sky.res"))
	sky_mat.set_shader_parameter("sun",SUN.normalized())
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128 if low_spec else Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color("a9b8cd")
	env.ambient_light_sky_contribution=.71
	env.ambient_light_energy = .399
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.01
	env.tonemap_white = 5.2
	env.ssao_enabled = false
	env.ssao_radius = .86
	env.ssao_intensity = 1.05
	env.ssao_power = 1.44
	env.ssao_detail = .8
	env.glow_enabled = true
	env.glow_strength = .68
	env.glow_intensity = .24
	env.glow_hdr_threshold = 1.15
	env.adjustment_enabled = false
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = .9
	env.fog_enabled = true
	env.fog_light_color = Color("a2b2cd")
	env.fog_light_energy = .59
	env.fog_sun_scatter = .042
	env.fog_density = .00109
	env.fog_sky_affect = .06
	env.volumetric_fog_enabled = false
	env.volumetric_fog_density = .00193
	env.volumetric_fog_albedo = Color("ffe4c8")
	env.volumetric_fog_anisotropy = .37
	env.volumetric_fog_length = 85.0
	env.volumetric_fog_sky_affect = .13
	env.volumetric_fog_ambient_inject = .23
	env.volumetric_fog_temporal_reprojection_amount = .91
	world.environment = env
	add_child(world)
	add_child(sun)
	sun.light_color = Color("ffd898")
	sun.light_energy = 3.83
	sun.light_volumetric_fog_energy = .4
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = .285
	sun.shadow_bias = .037
	sun.shadow_normal_bias = 1.12
	sun.shadow_blur = 1.87
	sun.directional_shadow_max_distance = 81.0
	sun.directional_shadow_blend_splits = true
	sun.look_at(-SUN.normalized(),Vector3.UP)
	var coast:=get_parent().has_node("Sandbox")
	var surface:ArrayMesh=scenery.get_meta("inlet" if coast else "lake") if scenery else Scenery.river_grid(coast)
	water.shader = preload("res://shaders/lake.gdshader")
	water.set_shader_parameter("ripples",preload("res://assets/surface/grass_ground_nor_gl.jpg"))
	lake.mesh = surface
	lake.material_override = water
	lake.position = Vector3(12,0,-10)
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)
	if coast:_surf()
	scenery=null
	_cataract(Vector3(50.67,14.27,-124.8),4.61,6.47)
	_cataract(Vector3(50.55,13.09,-129.36),3.14,5.98)
	_cataract(Vector3(50.7,13.87,-122.87),1.14,5.94)
	_cataract(Vector3(49.22,10.66,-127.56),1.54,5.56)
	_cataract(Vector3(47.08,3.45,-129.24),2.35,3.92)
	_cataract(Vector3(48.41,6.84,-123.78),1.77,4.33)
	_impact_mist(Vector3(47.15,5.4,-124.3),.55)
	_spray(Vector3(46.13,3.56,-127.8),.46)
	_spray(Vector3(45.8,1.,-126.))
	_spray(Vector3(22.,.15,-108.),.26)
	_spray(Vector3(21.,.15,-121.),.29)
	correction.shader=preload("res://shaders/finish.gdshader")
	finish.material=correction
	finish.mouse_filter=Control.MOUSE_FILTER_IGNORE
	finish.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(finish)

# Called only for the graded sandbox, within the uniform part of the
# height grid. Keep the cached source mesh intact for legacy worlds.
func partition_water(land:Land):
	var args:=OS.get_cmdline_user_args()
	if "--script-forest" in args or "--whole-water" in args or not ClassDB.class_exists(&"AlderWaterGrid"):return
	var source:=lake.mesh.surface_get_arrays(0)
	var pivot:=lake.mesh.get_aabb().get_center()
	var solver=ClassDB.instantiate(&"AlderWaterGrid")
	var pieces:Array=solver.shore(land.heights,Land.N,Land.STEP,source[Mesh.ARRAY_VERTEX],source[Mesh.ARRAY_INDEX],lake.position,pivot)
	if pieces.is_empty():return
	for i in range(0,pieces.size(),2):
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=pieces[i]
		arrays[Mesh.ARRAY_INDEX]=pieces[i+1]
		var tile:=MeshInstance3D.new()
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		tile.mesh=mesh
		tile.material_override=water
		tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Sort every sheet from the original pivot against glass and spray.
		tile.sorting_use_aabb_center=false
		tile.position=lake.position+pivot
		tile.extra_cull_margin=.8
		add_child(tile)
	lake.free()
	lake=null

var wave_tiles:Array[MeshInstance3D]=[]
var surf_meshes:={}

func set_low_spec(enabled:bool):
	low_spec=enabled
	env.sky.radiance_size=Sky.RADIANCE_SIZE_128 if low_spec else Sky.RADIANCE_SIZE_256
	if wave_tiles.is_empty():return
	if not surf_meshes.has(low_spec):surf_meshes[low_spec]=Scenery.surf_tiles(low_spec)
	for i in wave_tiles.size():wave_tiles[i].mesh=surf_meshes[low_spec][i/4]

func _surf():
	sea.shader=preload("res://shaders/surf.gdshader")
	sea.set_shader_parameter("ripples",preload("res://assets/surface/grass_ground_nor_gl.jpg"))
	if scenery:
		surf_meshes[false]=scenery.get_meta("surf")
		surf_meshes[true]=scenery.get_meta("surf_low")
	else:surf_meshes[low_spec]=Scenery.surf_tiles(low_spec)
	for strip:ArrayMesh in surf_meshes[low_spec]:
		for side in 4:
			var waves:=MeshInstance3D.new()
			waves.mesh=strip
			waves.rotation.y=side*PI*.5
			waves.extra_cull_margin=1.
			waves.material_override=sea
			waves.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wave_tiles.append(waves)
			add_child(waves)

func _cataract(lip:Vector3,width:float,reach:float):
	var sheet:=PlaneMesh.new()
	sheet.subdivide_width=38
	sheet.subdivide_depth=64
	var data:=sheet.get_mesh_arrays()
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	for i in points.size():
		var t:=uv[i].y
		var u:=uv[i].x-.5
		# Keep every row monotonic across the stream, even on the narrow
		# spill. Folding a row back over itself leaves horizontal seams.
		# Smooth ballistics across one curtain. Fine filaments live in
		# opacity so they cannot fold triangles over each other edge-on.
		var stream:=.076*sin(u*5.7+lip.z)+.035*sin(13.*u-lip.z*2.)
		var x:=-reach*t*(1.+stream)+.103*sin(u*5.2+lip.z)+.088*sin(u*16.1+lip.z)*(1.-t)
		points[i]=Vector3(x,-(lip.y+.46)*t*t,u*width*(1.+.45*t*t)+.13*sin(t*4.+lip.z))
	data[Mesh.ARRAY_VERTEX]=points
	# Refresh the former plane normals along the ballistic fall.
	var normals:=PackedVector3Array()
	for i in uv.size():
		normals.append(Vector3(-2.*(lip.y+.46)*uv[i].y,reach,0.).normalized())
	data[Mesh.ARRAY_NORMAL]=normals
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var item:=MeshInstance3D.new()
	item.mesh=mesh
	var material:=ShaderMaterial.new()
	material.shader=preload("res://shaders/cascade.gdshader")
	material.set_shader_parameter("seed",lip.z)
	material.set_shader_parameter("flow",Vector2(width,sqrt(19.6*(lip.y+.46))))
	item.material_override=material
	item.position=lip
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)

func _spray(point:Vector3,amount:=1.):
	# Skip the visual effects on the headless navigation server.
	if DisplayServer.get_name()=="headless":return
	if forward_plus:
		var mist:=FogVolume.new()
		mist.shape=RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		mist.size=Vector3(10.,5.,12.)*sqrt(amount)
		var fog:=FogMaterial.new()
		fog.density=amount*.12
		fog.albedo=Color("cad4d6")
		fog.emission=Color(.037,.041,.044)*amount
		fog.edge_fade=1.2
		mist.material=fog
		mist.position=point
		add_child(mist)
	# A few hundred splash droplets share one mesh. Keep them on the CPU
	# to avoid a GPU particle shader lifetime issue on renderer shutdown.
	var stream:=CPUParticles3D.new()
	stream.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	stream.emission_box_extents=Vector3(1.2,.08,3.3)
	stream.direction=Vector3(-.34,1.,0.)
	stream.spread=53.
	stream.initial_velocity_min=1.4*sqrt(amount)
	stream.initial_velocity_max=6.4*sqrt(amount)
	stream.gravity=Vector3(0.,-8.75,0.)
	stream.scale_amount_min=.37
	stream.scale_amount_max=1.35
	var drop:=SphereMesh.new()
	drop.radius=.023
	drop.height=.062
	drop.radial_segments=5
	drop.rings=2
	var tint:=StandardMaterial3D.new()
	tint.albedo_color=Color("c8d6db")
	tint.emission_enabled=true
	tint.emission=Color("687581")
	drop.material=tint
	stream.mesh=drop
	stream.position=point-Vector3.UP*minf(.78,point.y-.22)
	stream.amount=int(430*amount)
	stream.lifetime=1.27*sqrt(amount)
	stream.preprocess=1.28
	stream.visibility_range_end=47.
	stream.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stream)
	if amount>.32:_impact_mist(point,amount)

func _impact_mist(point:Vector3,amount:float):
	# Soft billows mark the two impacts even when volumetrics are off.
	var mist:=CPUParticles3D.new()
	var quad:=QuadMesh.new()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/impact.gdshader")
	quad.material=mat
	mist.mesh=quad
	mist.amount=int(24*amount)
	mist.lifetime=2.28
	mist.preprocess=2.3
	mist.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents=Vector3(.44,.17,3.18)*amount
	mist.direction=Vector3(-.57,.81,.17)
	mist.gravity=Vector3(-.17,.12,.05)
	mist.initial_velocity_min=.52
	mist.initial_velocity_max=1.82
	mist.spread=34.
	mist.scale_amount_min=2.4*amount
	mist.scale_amount_max=5.1*amount
	mist.position=point-Vector3.UP*.43
	mist.visibility_range_end=104.
	mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade:=Gradient.new()
	fade.set_color(0,Color(1.,1.,1.,0.))
	fade.set_color(1,Color(1.,1.,1.,0.))
	fade.add_point(.28,Color(1.,1.,1.,.24))
	mist.color_ramp=fade
	add_child(mist)

func _bounce(origin:Vector3,target:Vector3,energy:float,reach:float,angle:float):
	var light:=SpotLight3D.new()
	light.light_color=Color("ffcd8b")
	light.spot_range=reach
	light.spot_angle=angle
	light.spot_attenuation=.28
	light.spot_angle_attenuation=1.32
	light.light_energy=energy*.19
	canopy_lights.append(light)
	light.light_volumetric_fog_energy=.65
	light.distance_fade_enabled=true
	light.distance_fade_begin=49.
	light.distance_fade_length=25.
	light.position=origin
	add_child(light)
	light.look_at(target)

func _sunbreak(origin:Vector3,target:Vector3,angle:float,energy:float):
	var beam:=SpotLight3D.new()
	beam.position=origin
	beam.spot_angle=angle
	beam.spot_angle_attenuation=1.27
	beam.spot_range=origin.distance_to(target)*1.43
	beam.spot_attenuation=.14
	beam.light_energy=energy*.42
	beam.light_color=Color("ffcf85")
	beam.light_volumetric_fog_energy=.61 if target.z< -95. else 1.6
	beam.shadow_enabled=true
	beam.shadow_bias=.053
	beam.distance_fade_enabled=true
	beam.distance_fade_begin=38.
	beam.distance_fade_shadow=42.
	beam.distance_fade_length=16.
	canopy_lights.append(beam)
	add_child(beam)
	beam.look_at(target)

func _haze(center:Vector3,extent:Vector3,density:float,cool:=false):
	if DisplayServer.get_name()=="headless" or not forward_plus:return
	var bank:=FogVolume.new()
	bank.size=extent
	bank.shape=RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	var air:=FogMaterial.new()
	air.density=density
	air.edge_fade=1.7
	air.albedo=Color("adccdf") if cool else Color("ffe6c9")
	air.emission=Color(.031,.046,.060) if cool else Color(.003,.0026,.0021)
	bank.material=air
	bank.position=center
	add_child(bank)
