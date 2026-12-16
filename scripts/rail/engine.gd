extends Node3D
const Dial=preload("res://scripts/rail/dial.gd")
var drivers:Array[MeshInstance3D]=[]
var links:Array[MeshInstance3D]=[]
var pistons:Array[MeshInstance3D]=[]
var needles:Array[Node3D]=[]
var regulator:=Node3D.new()
var brake:=Node3D.new()
var glass:MeshInstance3D
var cord:MeshInstance3D
var pull:=0.
var smoke:=GPUParticles3D.new()
var lamp:=SpotLight3D.new()
var fire:=OmniLight3D.new()
var materials:={}
var bright:StandardMaterial3D
var timer:=0.

func paint(hex:String,metal:=.3,glow:=0.)->StandardMaterial3D:
	if materials.has(hex):return materials[hex]
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(hex)
	mat.metallic=metal
	mat.roughness=.38
	if glow>0:
		mat.emission_enabled=true
		mat.emission=Color(hex)
		mat.emission_energy_multiplier=glow
	materials[hex]=mat
	return mat

func block(parent:Node3D,pos:Vector3,size:Vector3,material:Material)->MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	mesh.material=material
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	parent.add_child(part)
	part.position=pos
	return part

func plate(words:String,p:Vector3,yaw:float,scale_m:float):
	var label:=Label3D.new()
	label.text=words
	label.outline_size=0
	label.font_size=64
	label.pixel_size=scale_m
	label.modulate=Color("ffe7af")
	label.position=p
	label.rotation.y=yaw
	label.visibility_range_end=38.
	add_child(label)

func _ready():
	var library=preload("res://assets/rail/puffin.glb").instantiate()
	var wheel:Mesh
	for obj:MeshInstance3D in library.find_children("*","MeshInstance3D",true,false):
		for i in obj.mesh.get_surface_count():
			var mat:StandardMaterial3D=obj.mesh.surface_get_material(i)
			if mat.resource_name in ["Lens","Flame"]:
				mat.emission_enabled=true
				mat.emission=mat.albedo_color
				mat.emission_energy_multiplier=3.
				if mat.resource_name=="Flame":bright=mat
			# The GLB shares finishes across surfaces and save reloads.
			if not mat.albedo_texture and mat.resource_name in ["Cast","Graphite","Brunswick","Vermilion"]:
				mat.albedo_color=mat.albedo_color.lightened(.05)
				mat.albedo_texture=preload("res://assets/surface/rock_face_03_Diffuse.jpg")
				mat.albedo_color*=Color(2.4,2.4,2.4,1.)
			if mat.resource_name in ["Oak","Cast","Graphite","Brunswick","Vermilion"]:
				mat.uv1_triplanar=true
				mat.uv1_scale=Vector3.ONE*.67
				mat.normal_enabled=true
				mat.normal_texture=preload("res://assets/surface/rough_wood_nor_gl.jpg")
				mat.normal_scale=.38 if mat.resource_name=="Oak" else .046
		if obj.name=="Drivers":
			wheel=obj.mesh
		else:
			var copy:=MeshInstance3D.new()
			copy.mesh=obj.mesh
			add_child(copy)
			if obj.name=="Backhead":copy.visibility_range_end=32.
	library.free()
	var steel:=paint("b1b2ae",.68)
	var gold:=paint("d6a14e",.54)
	for z in [-1.13,0.,1.13]:
		var axle:=MeshInstance3D.new()
		axle.mesh=wheel
		axle.position=Vector3(0,.47,z)
		add_child(axle)
		drivers.append(axle)
	for s in [-1.,1.]:
		var bar:=block(self,Vector3(s*.64,0,0),Vector3(.067,.081,2.398),steel)
		links.append(bar)
		for z in [-1.13,0.,1.13]:
			block(bar,Vector3(s*.041,0,z),Vector3(.061,.128,.143),gold)
		pistons.append(block(self,Vector3(s*.724,0,0),Vector3(.055,.062,1.),steel))
		plate("PUFFIN",Vector3(s*1.075,3.008,1.95),s*PI/2.,.00189)
		plate("B   •   R",Vector3(s*.925,1.39,-.18),s*PI/2.,.0048)
	plate("7",Vector3(0,1.65,-2.698),PI,.0042)
	plate("BELLWETHER   •   No. 7",Vector3(0,3.064,1.149),0,.00161)
	cord=block(self,Vector3(-.764,2.886,1.425),Vector3(.012,.83,.012),paint("ceac79"))
	block(cord,Vector3(0,-.417,0),Vector3(.163,.045,.049),paint("9e4a27"))
	plate("H   WHISTLE",Vector3(-.75,3.065,1.15),0,.00072)
	dial(Vector3(-.344,2.088,1.505),.145,"SPEED","KM/H",40)
	dial(Vector3(0,2.178,1.505),.177,"BOILER","PSI",160)
	dial(Vector3(.344,2.088,1.505),.145,"WATER","%",100)
	glass=block(self,Vector3(-.519,1.73,1.49),Vector3(.051,.32,.036),paint("64cee2",.15,.55))
	for lever in [regulator,brake]:
		var main:bool=lever==regulator
		add_child(lever)
		lever.position=Vector3(-.135 if main else .545,1.779,1.528)
		block(lever,Vector3(0,.095,0),Vector3(.035,.226,.037),gold)
		block(lever,Vector3(0,.198,.064),Vector3(.053,.057,.151),paint("962915" if main else "252023"))
		block(lever,Vector3(0,0,0),Vector3(.086,.078,.068),steel)
		plate("STEAM" if main else "BRAKE",lever.position+Vector3(0,-.092,.018),0,.00071)
	add_child(lamp)
	lamp.position=Vector3(0,2.54,-2.75)
	lamp.light_color=Color("ffe1a5")
	lamp.light_energy=6.
	lamp.spot_angle=29.
	lamp.spot_range=42.
	lamp.rotation.x=-.122
	add_child(fire)
	fire.position=Vector3(0,1.44,1.87)
	fire.omni_range=1.74
	fire.light_color=Color("ff892e")
	make_steam()

func dial(at:Vector3,r:float,title:String,units:String,maximum:int):
	if DisplayServer.get_name()!="headless":
		var vp:=SubViewport.new()
		vp.size=Vector2i(384,384)
		vp.transparent_bg=true
		vp.disable_3d=true
		vp.render_target_update_mode=SubViewport.UPDATE_ONCE
		add_child(vp)
		var artwork:=Dial.new()
		artwork.title=title
		artwork.units=units
		artwork.maximum=maximum
		vp.add_child(artwork)
		var face:=MeshInstance3D.new()
		var mesh:=QuadMesh.new()
		mesh.size=Vector2.ONE*r*2.
		var m:=StandardMaterial3D.new()
		m.albedo_texture=vp.get_texture()
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material=m
		face.mesh=mesh
		face.position=at
		face.visibility_range_end=14.
		add_child(face)
	var pointer:=Node3D.new()
	add_child(pointer)
	pointer.position=at+Vector3.BACK*.01
	block(pointer,Vector3(r*.31,0,0),Vector3(r*1.05,.009,.006),paint("ac2013",.1,.37))
	block(pointer,Vector3.ZERO,Vector3(.026,.026,.014),paint("202120"))
	needles.append(pointer)

func make_steam():
	add_child(smoke)
	if DisplayServer.get_name()=="headless":return
	smoke.position=Vector3(0,3.23,-2.)
	smoke.amount=55
	smoke.lifetime=2.35
	smoke.local_coords=false
	smoke.visibility_aabb=AABB(Vector3(-32,-2,-32),Vector3(64,19,64))
	var proc:=ParticleProcessMaterial.new()
	proc.direction=Vector3.UP
	proc.spread=16.
	proc.initial_velocity_min=1.7
	proc.initial_velocity_max=3.3
	proc.gravity=Vector3(.78,.42,.32)
	proc.scale_min=.99
	proc.scale_max=1.65
	var size_curve:=CurveTexture.new()
	size_curve.curve=Curve.new()
	size_curve.curve.add_point(Vector2(0,.19))
	size_curve.curve.add_point(Vector2(1,1))
	proc.scale_curve=size_curve
	var ramp:=GradientTexture1D.new()
	ramp.gradient=Gradient.new()
	ramp.gradient.colors=PackedColorArray([Color(.56,.55,.51,.42),Color(.89,.89,.86,0)])
	proc.color_ramp=ramp
	smoke.process_material=proc
	var tex:=GradientTexture2D.new()
	tex.width=64
	tex.height=64
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(1.,.5)
	tex.gradient=Gradient.new()
	tex.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE*2.5
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.albedo_texture=tex
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material=mat
	smoke.draw_pass_1=quad
	smoke.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func animate(train,dt:float):
	timer+=dt
	pull=move_toward(pull,0.,dt*1.7)
	cord.position.y=2.886-.13*pull
	var phase:float=-train.distance/.47
	for wheel in drivers:wheel.rotation.x=phase
	for i in 2:
		var pin:=Vector3(links[i].position.x,.47+.213*cos(phase),.213*sin(phase))
		links[i].position=pin
		var end:=Vector3(pistons[i].position.x,.53,-1.84)
		pistons[i].position.y=(pin.y+end.y)*.5
		pistons[i].position.z=(pin.z+end.z)*.5
		pistons[i].rotation.x=atan2(end.y-pin.y,pin.z-end.z)
		pistons[i].scale.z=Vector2(pin.y-end.y,pin.z-end.z).length()
	var values:=[absf(train.speed)*3.6/40.,train.pressure/160.,train.water/100.]
	for i in 3:needles[i].rotation.z=-deg_to_rad(137.+262.*values[i])
	regulator.rotation.z=lerpf(1.28,-1.23,absf(train.throttle))
	brake.rotation.z=-.3 if train.braking else -1.46
	glass.scale.y=maxf(.01,train.water*.01)
	glass.position.y=1.578+.16*glass.scale.y
	fire.light_energy=.65+.18*sin(timer*12.)+.15*sin(timer*18.)
	if bright:bright.emission_energy_multiplier=2.+fire.light_energy
	if smoke.is_inside_tree():smoke.amount_ratio=.11+.89*absf(train.throttle)
