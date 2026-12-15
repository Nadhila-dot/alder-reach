extends Marker3D
# Shared camp stores and daily supply drops belong to the valley.
const Kit=preload("res://scripts/fabrication.gd")
@export var shelter:=false
@export_range(0,8) var portrait:=0
var center:Vector2
var fuel:=0.
var meals:=0
var searched:=false
var fire:Node3D
var glow:OmniLight3D
var goods:MeshInstance3D
var logs:MeshInstance3D

func setup(land):
	center=Vector2(global_position.x,global_position.z)
	global_position=land.at(center)
	var kit:=Kit.new()
	var wood:=kit.paint("a68a68",.93)
	wood.uv1_triplanar=true
	wood.albedo_texture=preload("res://assets/surface/rough_wood_Diffuse.jpg")
	var iron:=kit.paint("3c3b37",.49,.64)
	var canvas:=kit.paint("525846",.96)
	var stripe:=kit.paint("ffad51",.72,0.,.31)
	if not shelter:
		kit.box(canvas,Vector3(0,.24,0),Vector3(1.04,.65,.67),.036)
		kit.box(wood,Vector3(0,.56,0),Vector3(1.09,.088,.7),.017)
		for s:float in [-.37,.37]:
			kit.box(iron,Vector3(s,.32,0),Vector3(.056,.59,.721),.01)
		kit.finish(self,"Supply crate")
		land.obstacle(center,.51,position.y+.61)
		kit.box(stripe,Vector3(0,.35,.348),Vector3(.39,.14,.026))
		for i in 3:
			kit.cylinder(wood,Vector3(.16,.687+.13*int(i==2),-.1+i%2*.16),.083,.61,Vector3(0,0,PI*.5),9)
		kit.cylinder(stripe,Vector3(-.323,.739,.03),.093,.26)
		goods=kit.finish(self,"Rations and wood")
		return
	# A walk-in timber lean-to with a stove ring at the entrance.
	for x:float in [-1.62,1.62]:
		for z:float in [-1.4,.82]:
			kit.cylinder(wood,Vector3(x,.98,z),.102,3.43,Vector3.ZERO,10)
			var p:=to_global(Vector3(x,0,z))
			land.obstacle(Vector2(p.x,p.z),.13,p.y+2.65)
		kit.box(wood,Vector3(x,2.45,-.25),Vector3(.14,.14,3.02),0.,Vector3(-.15,0,0))
	for i in 18:
		kit.box(wood,Vector3(-1.53+.18*i,.87,-1.42),Vector3(.176,3.02,.11))
		if i%2==0:
			var p:=to_global(Vector3(-1.53+.18*i,0,-1.42))
			land.obstacle(Vector2(p.x,p.z),.21,p.y+2.43)
	kit.box(canvas,Vector3(0,2.55,-.29),Vector3(3.82,.114,3.25),.023,Vector3(-.15,0,0))
	kit.box(stripe,Vector3(0,2.77,1.316),Vector3(3.74,.085,.059))
	kit.box(wood,Vector3(1.02,.36,-1.02),Vector3(.88,.85,.54),.024)
	kit.box(iron,Vector3(1.02,.82,-1.02),Vector3(.98,.076,.6))
	var bin:=to_global(Vector3(1.02,0,-1.02))
	land.obstacle(Vector2(bin.x,bin.z),.44,bin.y+.85)
	for i in 11:
		var a:=TAU*i/11.
		kit.box(iron,Vector3(.49*sin(a),.064,.49*cos(a)),Vector3(.28,.19,.18),.043,Vector3(0,a,0))
	kit.finish(self,"Windbreak")
	for i in 5:
		kit.cylinder(wood,Vector3(0,.149+i*.039,0),.076,.72,Vector3(0,i*1.9,PI/2.),9)
	logs=kit.finish(self,"Firewood")
	fire=Node3D.new()
	add_child(fire)
	for i in 9:
		var plume:=CylinderMesh.new()
		plume.radial_segments=7
		plume.rings=0
		plume.top_radius=.008
		plume.bottom_radius=.123
		plume.height=.54+.275*sin(i*4.5)
		var mat:=kit.paint("ffb74b" if i%2 else "fa641c",.4,0.,2.4)
		kit.add(plume,mat,Vector3(.205*sin(i*2.4),.41,.205*cos(i*2.4)),Vector3(.22*sin(i),0,.24*cos(i)))
	kit.finish(fire,"Flames")
	glow=OmniLight3D.new()
	glow.position.y=1.05
	glow.light_color=Color("ff9848")
	glow.omni_range=9.3
	fire.add_child(glow)
	refresh(false,0.)

func refresh(night:bool,clock:float):
	if not shelter:
		goods.visible=not searched
		return
	logs.visible=fuel>0.
	fire.visible=night and fuel>0.
	if fire.visible:
		fire.scale.y=1.+.12*sin(clock*9.3)+.09*sin(clock*17.)
		glow.light_energy=5.4+.57*sin(clock*7.1)+.35*cos(clock*18.6)
