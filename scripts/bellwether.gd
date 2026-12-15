extends Node3D
# The coast, the expedition supplies and a repeatable spirit hunt.
const Kit=preload("res://scripts/fabrication.gd")
const Stag=preload("res://scripts/stag.gd")
const Coast=preload("res://scripts/coast.gd")
const SHORE=Coast.BEACH
var game
var life
var wrecked:=false
var glass:=0
var bow:=false
var wards:=0
var hunt_step:=0
var hunt_day:=1
var trails:Array[Vector2]=[]
var spoor:=Node3D.new()
var hart:=Stag.new()
var boat:=Node3D.new()
var beacon:=OmniLight3D.new()
var tide:=0.
var house:Vector2
var chapel:Vector2

func setup(world,data:Dictionary):
	game=world
	life=game.survival
	house=_entrance(game.get_node("Haunts/KnockingHouse"))
	chapel=_entrance(game.get_node("Haunts/WidowsChapel"))
	for mark in get_children():
		if mark is Marker3D:trails.append(Vector2(mark.position.x,mark.position.z))
	wrecked=data.get("wrecked",false)
	glass=maxi(0,data.get("glass",0))
	bow=data.get("bow",false)
	wards=maxi(0,data.get("wards",0))
	hunt_day=data.get("hunt_day",life.day)
	hunt_step=clampi(data.get("hunt_step",0),0,trails.size())
	_wreck()
	_prints()
	_place_hunt()

func _entrance(site:Node3D)->Vector2:
	var q:=site.to_global(Vector3(0,0,2.4))
	return Vector2(q.x,q.z)

func snapshot()->Dictionary:
	return {"glass":glass,"bow":bow,"wards":wards,"hunt_day":hunt_day,
		"hunt_step":hunt_step,"wrecked":wrecked}

func landfall():
	game.driving=false
	game.here=Vector2(-19,142)
	game.walker=SHORE-Vector2(0,2.4)
	game.yaw=PI/2.
	game.view_yaw=PI
	game.pitch=-.245
	game.speed=0.
	game.align_car(1.)
	game.update_camera(0.)
	game.hud.timer=0.

func _wreck():
	add_child(boat)
	boat.position=game.land.at(SHORE+Vector2(0,3.1))
	boat.rotation=Vector3(.14,.13,-.16)
	var kit:=Kit.new()
	var teak:=kit.paint("643d30",.89)
	var enamel:=kit.paint("b8b593",.75)
	var tar:=kit.paint("263335",.9)
	var rust:=kit.paint("b83722",.75)
	var glass_mat:=kit.paint("ff642d",.4,0.,2.1)
	for mat:StandardMaterial3D in [teak,tar,enamel,rust]:
		mat.albedo_texture=preload("res://assets/surface/rough_wood_Diffuse.jpg")
		mat.uv1_triplanar=true
		mat.uv1_scale=Vector3.ONE*.63
	enamel.albedo_color=Color("ffedc9")
	rust.albedo_color=Color("ff462e")
	var salt:=kit.paint("95734d",.47,.59)
	var rope:=kit.paint("7e6042",.96)
	for i in range(-5,6):
		var x:=i*.59
		var width:=1.19-.036*i*i
		var rise:=.022*i*i
		kit.box(teak,Vector3(x,.04+rise,0),Vector3(.58,.14,width*2.))
		for s:float in [-1.,1.]:
			var angle:=Vector3(.19*s,.115*i*s,.07*i)
			kit.box(tar,Vector3(x,.26+rise,s*width),Vector3(.72,.6,.11),.02,angle)
			for bolt in 4:
				kit.cylinder(salt,Vector3(x+(bolt-1.5)*.128,.361+rise,s*(width+.091)),.016,.052,Vector3(PI/2.,0.,0.),8)
			if i==-2 or (i==1 and s<0.):
				for j in 7:
					kit.box(teak,Vector3(x+.074*(j-3),.52+rise,s*width),Vector3(.061,.29+.135*sin(j*4.),.067),0.,Vector3(.21*s,0,-.23))
				continue
			kit.box(enamel,Vector3(x,.61+rise,s*(width+.065)),Vector3(.71,.31,.12),.02,angle)
			kit.box(rust,Vector3(x,.81+rise,s*(width+.12)),Vector3(.7,.076,.13),.02,angle)
		if i%3==0:kit.box(teak,Vector3(x,.49+rise,0),Vector3(.44,.11,width*2.))
		var center:=boat.to_global(Vector3(x,0,0))
		game.land.obstacle(Vector2(center.x,center.z),width,center.y+1.1)
	for x:float in [-1.36,.48]:
		kit.box(teak,Vector3(x,1.,.47),Vector3(.14,2.,.15),0.,Vector3(.13,0,.22))
	kit.box(enamel,Vector3(-.69,1.96,.64),Vector3(2.28,.13,1.32),.03,Vector3(.04,.04,-.13))
	kit.box(tar,Vector3(-1.7,2.52,.5),Vector3(.062,1.5,.063),0.,Vector3(0,0,.38))
	kit.cylinder(glass_mat,Vector3(-.59,2.15,.41),.105,.22)
	kit.ring(rust,Vector3(.94,.78,-1.25),.36,.08,Vector3(PI/2.,0,0))
	for i in 16:
		kit.ring(rope,Vector3(1.78+i*.008,.689+i*.017,-.722),.231+.034*sin(i*5.),.025,Vector3(0.,0.,.09))
	for s:float in [-1.,1.]:
		for i in 6:
			kit.box(teak,Vector3(-1.04+.191*i,1.37,-.021),Vector3(.055,.99,.065),0.,Vector3(.13,0,.18))
		kit.box(tar,Vector3(-.672,1.359+s*.308,0),Vector3(1.942,.084,.071),0.,Vector3(.06,0,-.13))
		kit.box(salt,Vector3(.94+.34*s,.78,-1.25),Vector3(.2,.061,.196))
	kit.finish(boat,"Homebound")
	var nameplate:=Label3D.new()
	boat.add_child(nameplate)
	nameplate.text="M.  V E N N     /     0 2 1 6"
	nameplate.rotation=Vector3(.06,PI,.14)
	nameplate.position=Vector3(-.59,1.877,-.158)
	nameplate.pixel_size=.00176
	nameplate.font_size=44
	nameplate.modulate=Color("fce4ac")
	nameplate.visibility_range_end=17.
	boat.add_child(beacon)
	beacon.position=Vector3(-.59,2.31,.41)
	beacon.light_color=Color("ff6039")
	beacon.omni_range=7.
	# A watertight strongbox at the high tide line.
	var case_node:=Node3D.new()
	add_child(case_node)
	case_node.position=game.land.at(SHORE)
	kit.box(tar,Vector3(0,.22,0),Vector3(.85,.49,.53),.05)
	kit.box(rust,Vector3(0,.45,0),Vector3(.87,.11,.55),.02)
	for s:float in [-1.,1.]:
		kit.box(enamel,Vector3(.28*s,.27,0),Vector3(.063,.5,.56),.014)
	for s:float in [-1.,1.]:
		kit.box(salt,Vector3(s*.28,.35,-.297),Vector3(.108,.116,.046),.008)
		kit.box(tar,Vector3(s*.28,.35,-.322),Vector3(.028,.055,.012))
		kit.box(rope,Vector3(s*.145,.536,0),Vector3(.031,.084,.062))
	kit.box(rope,Vector3(0,.577,0),Vector3(.31,.036,.068),.009)
	kit.finish(case_node,"Salvage")
	game.land.obstacle(SHORE,.38,case_node.position.y+.5)

func _prints():
	add_child(spoor)
	var kit:=Kit.new()
	var glow:=kit.paint("a5fbf0",.7,0.,1.28)
	for i in 6:
		for s:float in [-1.,1.]:
			var pos:=Vector3(.16*(1 if i%2 else -1)+s*.04,0.,i*.31-.7)
			kit.box(glow,pos,Vector3(.058,.028,.15),.012,Vector3(0,s*.18,0))
			kit.box(glow,pos+Vector3.UP*(.09+.081*i),Vector3.ONE*.026,.009)
	kit.finish(spoor,"Salt hoofprints")
	add_child(hart)
	hart.build(game.land,false)
	var mist:=ShaderMaterial.new()
	mist.shader=preload("res://shaders/white_hart.gdshader")
	mist.set_shader_parameter("grain",preload("res://assets/surface/pine_bark_Diffuse.jpg"))
	for part in hart.get_children():
		if part is MeshInstance3D:part.material_override=mist

func next_track()->Vector2:
	return trails[hunt_step] if hunt_step<trails.size() else Vector2.INF

func _place_hunt():
	var done:=hunt_step>=trails.size()
	hart.visible=not done and hunt_step==trails.size()-1
	spoor.visible=not done and not hart.visible
	if done:return
	var p:=next_track()
	spoor.position=game.land.at(p)+Vector3.UP*.085
	spoor.rotation.x=-atan(game.land.height(p+Vector2.DOWN*.5)-game.land.height(p-Vector2.DOWN*.5))
	hart.position=game.land.at(p)
	hart.rotation.y=-.5

func advance(dt:float):
	tide+=dt
	beacon.light_energy=1.8+.9*sin(tide*3.)
	if life.day!=hunt_day:
		hunt_day=life.day
		hunt_step=0
		_place_hunt()

func target()->String:
	var pos:Vector2=life.actor()
	if pos.distance_to(house)<2.5:return "Mercy House"
	if pos.distance_to(chapel)<2.45:return "Chapel ledger"
	if not wrecked and pos.distance_to(SHORE)<3.6:return "Salvage the wreck"
	if pos.distance_to(next_track())<3.1:
		if not bow:return "Salt tracks    ·    C  Craft an Echo Bow"
		return "Finish spirit hunt" if hart.visible else "Follow the white hart"
	return ""

func salvage():
	if wrecked:return
	wrecked=true
	glass+=3
	life.meals+=1
	life.wood+=1
	game.hud.notice("+3 dreamglass   ·   +1 wood   ·   +1 ration")

func track():
	if not bow or hunt_step>=trails.size():return
	hunt_step+=1
	_place_hunt()
	if hunt_step>=trails.size():
		game.mercy.vigils.hunt_finished=true
		life.meals+=3
		glass+=2
		game.hud.notice("The hart leaves three rations and two dreamglass. It returns at dawn.")
	else:
		game.hud.notice("Salt on the road    ·    M   Follow the next blue print")

func craft(key:Key)->String:
	match key:
		KEY_1:
			if bow:return "The Echo Bow is already bound to you."
			if glass<2:return "You need two dreamglass. Search the wreck or crates."
			glass-=2
			bow=true
			return "Echo Bow bound. Look for blue tracks north of the wreck."
		KEY_2:
			if glass<1:return "Find dreamglass in a supply crate or follow the hart."
			glass-=1
			wards+=1
			return "A ward is ready. The infirmary consumes one when you cross."
		KEY_3:
			if life.meals<1 or life.wood<1:return "Broth needs a ration and one wood."
			life.meals-=1
			life.wood-=1
			life.food=minf(100.,life.food+68.)
			life.warmth=minf(100.,life.warmth+46.)
			life.health=minf(100.,life.health+19.)
			return "Hot broth restores warmth, food and health."
		KEY_4:
			if game.mercy.negatives.bound:return "You already have a salt knot."
			if glass<2:return "You need two dreamglass."
			glass-=2
			game.mercy.negatives.bound=true
			return "The knot will break in your place when the watcher strikes."
	return ""

func draw_map(hud,center:Vector2,focus:Vector2,scale_map:float,radius:float):
	if game.mercy and game.mercy.camera_found:game.mercy.negatives.draw_map(hud,center,focus,scale_map,radius)
	var goals:=[house,chapel,SHORE,next_track()]
	var labels:=["Mercy House","Chapel","Wreck","Hart"]
	for i in goals.size():
		if goals[i]==Vector2.INF:continue
		var p:Vector2=center+(goals[i]-focus)*scale_map
		if p.distance_to(center)>radius-11.:continue
		var color:=Color("78dafa") if i==3 else Color("ffc6a3")
		var shape:=PackedVector2Array([p+Vector2.UP*7,p+Vector2.RIGHT*6,p+Vector2.DOWN*7,p+Vector2.LEFT*6])
		hud.draw_circle(p,8.,hud.INK)
		hud.draw_colored_polygon(shape,color)
		if hud.large:hud.label(labels[i],p+Vector2(10,4),14,color,HORIZONTAL_ALIGNMENT_LEFT)
