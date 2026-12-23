extends Node3D
const Dial=preload("res://scripts/rail/dial.gd")
const GRAIN=preload("res://assets/rail/forge.png")
# Local coordinates of the recessed crew deck and canopy in art/cab.py.
const FLOOR=1.410
const ROOF_RISE=.145
const DIALS=[
	[-.39,2.491,.117,"BOILER","PSI",160],
	[-.656,2.382,.076,"WATER","%",100],
	[.371,2.472,.104,"SPEED","KM/H",50],
	[.639,2.376,.073,"BRAKE","BAR",5]]
var steam_grip:MeshInstance3D
var parts:={}
var finishes:={}
var pointers:Array[MeshInstance3D]=[]
var hearth:=ShaderMaterial.new()
var light:=OmniLight3D.new()
var pull:=0.
var brake:=0.
var opening:=0.
var timer:=0.

func finish(source:StandardMaterial3D)->Material:
	var id:=source.resource_name
	if finishes.has(id):return finishes[id]
	if id=="Hearth":return hearth
	if id=="Lamp":
		source.emission_enabled=true
		source.emission=Color("ffb25a")
		source.emission_energy_multiplier=2.1
		return source
	if id=="Water":
		source.emission_enabled=true
		source.emission=Color("57837c")
		source.emission_energy_multiplier=.48
		return source
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/forge.gdshader")
	mat.set_shader_parameter("grain_map",GRAIN)
	mat.set_shader_parameter("boards",preload("res://assets/surface/rough_wood_Diffuse.jpg"))
	mat.set_shader_parameter("tint",source.albedo_color)
	mat.set_shader_parameter("metal",.16 if id in ["Red","Ebony","Oak","Coal","Ivory"] else .67)
	mat.set_shader_parameter("timber",id in ["Ebony","Oak"])
	mat.set_shader_parameter("enamel",id in ["Red","Livery"])
	finishes[id]=mat
	return mat

func _ready():
	hearth.shader=preload("res://shaders/firebox.gdshader")
	hearth.set_shader_parameter("grit",GRAIN)
	var model=preload("res://assets/rail/cab.glb").instantiate()
	add_child(model)
	for part:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		parts[String(part.name)]=part
		if part.name=="TowerValve":part.visible=false
		var outside:bool=part.name in ["Boiler","Cistern","BunkerLoad","Filler","BarL","BarR","TruckFrame","Coachwork","GoodsFrame","GoodsAxle","DropSides"]
		part.visibility_range_end=115. if outside else 24.
		if not outside:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in part.mesh.get_surface_count():
			part.set_surface_override_material(i,finish(part.mesh.surface_get_material(i)))
	install_regulator()
	for i in DIALS.size():
		var design:Array=DIALS[i]
		var at:=Vector3(design[0],design[1],2.44)
		var r:float=design[2]
		var pointer:MeshInstance3D=parts.Needle if i==0 else parts.Needle.duplicate()
		if i>0:add_child(pointer)
		pointer.position=at+Vector3.BACK*.004
		pointer.scale=Vector3.ONE*r
		pointers.append(pointer)
		if DisplayServer.get_name()=="headless":continue
		var vp:=SubViewport.new()
		vp.size=Vector2i(384,384)
		vp.transparent_bg=true
		vp.disable_3d=true
		vp.render_target_update_mode=SubViewport.UPDATE_ONCE
		add_child(vp)
		var artwork:=Dial.new()
		artwork.title=design[3]
		artwork.units=design[4]
		artwork.maximum=design[5]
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
		face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(face)
	add_child(light)
	light.position=Vector3(0,1.768,2.65)
	light.omni_range=1.51
	light.light_specular=.14
	light.light_color=Color("ff9339")
	var fill:=OmniLight3D.new()
	fill.light_color=Color("ffe0ad")
	fill.position=Vector3(0,3.483+ROOF_RISE,2.64)
	fill.omni_range=2.13
	fill.light_energy=.79
	add_child(fill)

# The original red handle is the reverser. Fit a smaller brass handle on
# the left of the water glass, using the same turned grip and latch.
func install_regulator():
	var spindle:=MeshInstance3D.new()
	var barrel:=CylinderMesh.new()
	barrel.top_radius=.045
	barrel.bottom_radius=.065
	barrel.height=.36
	barrel.material=finishes.Gunmetal
	spindle.mesh=barrel
	spindle.position=Vector3(-.536,2.022,2.37)
	spindle.rotation.x=PI*.5
	spindle.visibility_range_end=24.
	add_child(spindle)
	steam_grip=parts.Regulator.duplicate()
	steam_grip.name="SteamGrip"
	steam_grip.position=spindle.position+Vector3.BACK*.184
	steam_grip.scale=Vector3.ONE*.74
	for i in steam_grip.mesh.get_surface_count():
		if steam_grip.mesh.surface_get_material(i).resource_name=="Red":
			steam_grip.set_surface_override_material(i,finishes.Brass)
	add_child(steam_grip)

func animate(train,dt:float):
	timer+=dt
	pull=move_toward(pull,0.,dt*1.72)
	parts.Pull.position.y=2.667-.137*pull
	brake=move_toward(brake,1. if train.braking else 0.,dt*3.75)
	parts.Brake.rotation.z=-brake*4.81
	parts.Manifold.rotation.z=move_toward(parts.Manifold.rotation.z,2.78 if train.turbo else 0.,dt*7.)
	parts.Regulator.rotation.z=move_toward(parts.Regulator.rotation.z,-1.16*train.lever,dt*6.5)
	steam_grip.rotation.z=move_toward(steam_grip.rotation.z,lerpf(.83,-.83,train.regulator),dt*5.)
	var values:=[train.pressure/160.,train.water*.01,absf(train.speed)*.072,brake]
	for i in 4:pointers[i].rotation.z=-deg_to_rad(137.+262.*values[i])
	parts.Sight.position=Vector3(-.347,1.946,2.466)
	parts.Sight.scale.y=maxf(.001,train.water*.01)
	var t:float=train.stoking
	opening=move_toward(opening,1. if train.hatch_open else 0.,dt*4.3)
	var open:float=maxf(opening,smoothstep(.02,.25,t)*(1.-smoothstep(1.12,1.42,t)))
	parts.LeftDoor.position.x=-.209*open
	parts.RightDoor.position.x=.209*open
	var scoop:bool=t>.13 and t<1.12
	parts.Shovel.visible=scoop
	parts.Shovelful.visible=scoop and t<.714
	if scoop:
		var reach:=smoothstep(.13,.618,t)*(1.-smoothstep(.785,1.105,t))
		var tip:=smoothstep(.58,.74,t)*(1.-smoothstep(.75,.96,t))
		parts.Shovel.position=Vector3(lerpf(.29,.0,reach),1.566+.159*reach,lerpf(3.59,2.433,reach))
		parts.Shovel.rotation=Vector3(-.036-tip*.48,.19+.08*reach,-.127*tip)
		parts.Shovelful.transform=parts.Shovel.transform.translated_local(Vector3.FORWARD*tip*.164)
	hearth.set_shader_parameter("clock",timer)
	hearth.set_shader_parameter("heat",train.heat)
	var flutter:=.91+.091*sin(timer*13.)+.072*sin(timer*27.)+.03*cos(timer*37.)
	light.light_energy=(.24+open*1.45)*(.73+train.heat)*flutter
