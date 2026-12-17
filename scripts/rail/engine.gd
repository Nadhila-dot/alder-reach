extends Node3D
const Route=preload("res://scripts/rail/route.gd")
const DRIVER_RADIUS=.622
const DRIVER_AXLES=[-1.58,0.,1.58,3.16]
const TRUCK_PIVOT=.915
const DRAWBAR=Route.DRAWBAR
const CAB_SCALE=.797
const CAB_ORIGIN=Vector3(0,-.375,-.205)
const HEADLAMP=Vector3(0,1.542,-2.683)
var links:Array[MeshInstance3D]=[]
var carts:Array[Node3D]=[]
var axles:Array[MeshInstance3D]=[]
var reflected:=OmniLight3D.new()
var drivers:Array[MeshInstance3D]=[]
var small_wheels:Array[MeshInstance3D]=[]
var bars:Array[MeshInstance3D]=[]
var rods:Array[MeshInstance3D]=[]
var slides:Array[MeshInstance3D]=[]
var tender:=Node3D.new()
var trucks:Array[Node3D]=[Node3D.new(),Node3D.new()]
var pilot:=Node3D.new()
var cab:=preload("res://scripts/rail/cab.gd").new()
var smoke:=GPUParticles3D.new()
var lamp:=SpotLight3D.new()
var sparks:=MeshInstance3D.new()
var shower:=ShaderMaterial.new()
var spark_time:=0.

func plate(words:String,p:Vector3,yaw:float,scale_m:float)->Label3D:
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
	return label

func _ready():
	var library=preload("res://assets/rail/puffin.glb").instantiate()
	add_child(cab)
	cab.scale=Vector3.ONE*CAB_SCALE/Route.SCALE
	cab.position=CAB_ORIGIN/Route.SCALE
	# Tank and smokebox dimensions are authored in metres on the chassis axes.
	cab.parts.Boiler.transform=cab.transform.affine_inverse().scaled_local(Vector3.ONE/Route.SCALE)
	add_child(tender)
	add_child(pilot)
	fit_running_gear(library)
	library.free()
	make_carts()
	attach_links()
	make_sparks()
	for data in [["B O O S T",0.,2.481],["BRAKE",.621,2.068],["FEED",-.692,2.018]]:
		plate(data[0],cab.transform*Vector3(data[1],data[2],2.493),0,.00056)
	plate("B  •  R     1 9 2 8",Vector3(0,1.873,1.46)/Route.SCALE,0,.00054)
	plate("28",Vector3(0,1.876,-2.476)/Route.SCALE,PI,.00237)
	for side in [-1.,1.]:
		plate("28",cab.transform*Vector3(side*1.047,1.927,2.848),side*PI*.5,.0069)
		plate("B E L L W E T H E R",Vector3(side*.819,1.362,.162)/Route.SCALE,side*PI*.5,.00152)
	plate("BELLWETHER   •   No. 28",cab.transform*Vector3(0,3.465,2.103),0,.00143)
	add_child(lamp)
	lamp.position=HEADLAMP/Route.SCALE
	lamp.light_color=Color("ffe1a5")
	lamp.light_energy=9.
	lamp.spot_angle=24.
	lamp.spot_range=42.
	lamp.rotation.x=-.087
	if DisplayServer.get_name()!="headless":
		var glass:=MeshInstance3D.new()
		var quad:=QuadMesh.new()
		quad.size=Vector2.ONE*1.76/Route.SCALE
		var halo:=ShaderMaterial.new()
		halo.shader=preload("res://shaders/headlamp.gdshader")
		quad.material=halo
		glass.mesh=quad
		glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glass.position=lamp.position
		glass.rotation.y=PI
		add_child(glass)
	make_steam()

func fit_running_gear(library:Node3D):
	for id in ["BarL","BarR"]:
		var bar:MeshInstance3D=cab.parts[id]
		bar.reparent(self,false)
		bars.append(bar)
	for id in ["Cistern","Filler","BunkerLoad"]:
		cab.parts[id].reparent(tender,false)
	for side in [-1.,1.]:
		var nameplate:=plate("B E L L W E T H E R",Vector3(side*.796,1.075,0),side*PI*.5,.00211)
		nameplate.reparent(tender,false)
		nameplate.modulate=Color("d6ba84")
	for truck in trucks:
		add_child(truck)
		truck.add_child(cab.parts.TruckFrame.duplicate())
	cab.parts.TruckFrame.visible=false
	for obj:MeshInstance3D in library.find_children("*","MeshInstance3D",true,false):
		for i in obj.mesh.get_surface_count():
			var mat:StandardMaterial3D=obj.mesh.surface_get_material(i)
			mat.metallic=.42
			mat.roughness=.82
			mat.albedo_color=Color(1.16,1.13,1.09)
		var copy:=MeshInstance3D.new()
		copy.mesh=obj.mesh
		copy.transform=obj.transform
		var part:=String(obj.name)
		if part.begins_with("Pilot"):
			pilot.add_child(copy)
			copy.position.z=0.
			small_wheels.append(copy)
		elif part.begins_with("Truck"):
			var rear:=copy.position.z>0.
			trucks[int(rear)].add_child(copy)
			copy.position.z=signf(copy.position.z)*(absf(copy.position.z)-1.26)
			copy.scale=Vector3.ONE*Route.SCALE
			copy.position*=Route.SCALE
			small_wheels.append(copy)
		else:
			add_child(copy)
			if part.begins_with("Driver"):drivers.append(copy)
			elif part.begins_with("Main"):rods.append(copy)
			elif part.begins_with("Slide"):slides.append(copy)

# Reuse the meshes and materials. The lead wagon is an open flat, the rear
# has removable timber dropsides. Cargo can attach to each deck's Cargo node.
func make_carts():
	for i in 2:
		var cart:=Node3D.new()
		cart.name="GoodsWagon%d"%(i+1)
		carts.append(cart)
		add_child(cart)
		cart.add_child(cab.parts.GoodsFrame.duplicate())
		if i==1:cart.add_child(cab.parts.DropSides.duplicate())
		for z in [-.879,.879]:
			var axle:MeshInstance3D=cab.parts.GoodsAxle.duplicate()
			axle.position=Vector3(0,.263,z)
			cart.add_child(axle)
			axles.append(axle)
		var cargo:=Marker3D.new()
		cargo.name="Cargo"
		cargo.position.y=.73
		cart.add_child(cargo)
	for id in ["GoodsFrame","GoodsAxle","DropSides"]:
		cab.parts[id].visible=false

func cart_distance(i:int)->float:
	return DRAWBAR+3.29+i*3.07

func attach_links():
	var pin:=CylinderMesh.new()
	pin.top_radius=.043
	pin.bottom_radius=.043
	pin.radial_segments=12
	pin.height=1.
	var steel:=StandardMaterial3D.new()
	steel.albedo_color=Color("53443a")
	steel.roughness=.58
	steel.metallic=.79
	pin.material=steel
	for i in carts.size()+1:
		var bar:=MeshInstance3D.new()
		bar.mesh=pin
		add_child(bar)
		links.append(bar)
		bar.visibility_range_end=65.

func link(i:int,a:Vector3,b:Vector3):
	var up:=a.direction_to(b)
	var x:=up.cross(Vector3.UP).normalized()
	var jaw:=Basis(x,up,x.cross(up)).scaled_local(Vector3(1,a.distance_to(b),1))
	links[i].global_transform=Transform3D(jaw,(a+b)*.5)

func make_sparks():
	add_child(reflected)
	reflected.light_color=Color("ff6c1c")
	reflected.position=Vector3(0,.34,.47)
	reflected.omni_range=2.34
	reflected.visible=false
	add_child(sparks)
	sparks.visible=false
	if DisplayServer.get_name()=="headless":return
	# A single draw for all eight contact patches. The shader moves the streaks.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seed:=0
	for side in [-1.,1.]:
		for axle in DRIVER_AXLES:
			for i in 24:
				seed+=1
				for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
					st.set_uv(uv)
					st.set_uv2(Vector2(seed,0))
					st.add_vertex(Vector3(side*.876,.023,axle))
	shower.shader=preload("res://shaders/rail_sparks.gdshader")
	sparks.mesh=st.commit()
	sparks.extra_cull_margin=6.
	sparks.material_override=shower
	sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func make_steam():
	add_child(smoke)
	if DisplayServer.get_name()=="headless":return
	smoke.position=Vector3(0,2.761,-1.846)/Route.SCALE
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
	proc.scale_min=.69
	proc.scale_max=1.16
	var size_curve:=CurveTexture.new()
	size_curve.curve=Curve.new()
	size_curve.curve.add_point(Vector2(0,.19))
	size_curve.curve.add_point(Vector2(1,1))
	proc.scale_curve=size_curve
	var ramp:=GradientTexture1D.new()
	ramp.gradient=Gradient.new()
	ramp.gradient.colors=PackedColorArray([Color(.16,.145,.136,.68),Color(.58,.58,.56,0)])
	proc.color_ramp=ramp
	smoke.process_material=proc
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE*2.5
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/rail_steam.gdshader")
	mat.set_shader_parameter("turbulence",cab.GRAIN)
	quad.material=mat
	smoke.draw_pass_1=quad
	smoke.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func animate(train,dt:float):
	cab.animate(train,dt)
	# A spinning tyre scrubs the rail in the opposite direction to a locked one.
	var spray:float=maxf(train.skid if absf(train.speed)>.5 else 0.,train.slip*.44)
	sparks.visible=spray>.02
	reflected.visible=sparks.visible
	if sparks.visible:
		reflected.light_energy=spray*(2.+sin(spark_time*64.))
		spark_time+=dt
		shower.set_shader_parameter("clock",spark_time)
		shower.set_shader_parameter("strength",spray)
		shower.set_shader_parameter("travel",-.52*signf(train.wheel_speed) if train.slip>0. else signf(train.speed))
	# The tender follows its own chord through bends and changes of grade.
	var centre:float=train.distance-DRAWBAR
	tender.global_transform=train.route.frame(centre,TRUCK_PIVOT)
	for i in 2:
		trucks[i].global_transform=train.route.frame(centre+(1.-2.*i)*TRUCK_PIVOT,.336)
	var fraction:float=float(train.coal)/train.COAL_CAPACITY
	cab.parts.BunkerLoad.position.y=lerpf(-.477,0.,fraction)
	cab.parts.BunkerLoad.visible=train.coal>0
	var flow:float=train.track.filling
	cab.parts.Filler.rotation.x=1.98*smoothstep(0.,.34,flow)*(1.-smoothstep(2.92,3.2,flow))
	pilot.global_transform=train.route.frame(train.distance+3.66*Route.SCALE).scaled_local(Vector3.ONE*Route.SCALE)
	for i in carts.size():
		carts[i].global_transform=train.route.frame(train.distance-cart_distance(i),.879)
	link(0,cab.to_global(Vector3(0,1.22,4.382)),tender.to_global(Vector3(0,.528,-1.516)))
	link(1,tender.to_global(Vector3(0,.56,1.547)),carts[0].to_global(Vector3(0,.47,-1.356)))
	link(2,carts[0].to_global(Vector3(0,.47,1.35)),carts[1].to_global(Vector3(0,.47,-1.35)))
	for axle in axles:axle.rotation.x=-train.distance/.263
	var phase:float=-train.wheel_travel/(DRIVER_RADIUS*Route.SCALE)
	for wheel in drivers:wheel.rotation.x=phase
	for wheel in small_wheels:wheel.rotation.x=-train.distance/(.393*Route.SCALE)
	# The imported crank is below and just ahead of the central axle at rest.
	# Slide the crosshead along the cylinder axis, preserving connecting rod length.
	var axle:=Vector3(0,DRIVER_RADIUS,0)
	var pin:=Vector3(0,.399,-.133)
	var cross:=Vector3(0,.689,-1.625)
	var moving:=axle+(pin-axle).rotated(Vector3.RIGHT,phase)
	var end:=Vector3(0,cross.y,moving.z-sqrt(pin.distance_squared_to(cross)-pow(cross.y-moving.y,2.)))
	var angle:=(cross-pin).signed_angle_to(end-moving,Vector3.RIGHT)
	for bar in bars:bar.position=moving-pin
	for rod in rods:
		rod.rotation.x=angle
		rod.position=moving-rod.basis*pin
	for slide in slides:slide.position=end-cross
	if smoke.is_inside_tree():
		smoke.amount_ratio=minf(1.,.074+.36*train.heat+.61*absf(train.throttle))
