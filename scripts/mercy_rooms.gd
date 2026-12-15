extends Node3D
# A second pair of rooms occupies the same remembered floor plan.
const Cast=preload("res://scripts/procession.gd")
var fittings:=preload("res://scripts/mercy_fittings.gd").new()
var slid:=0.
var presence:=false
var seal_tags:Array[Node3D]=[]
const Kit=preload("res://scripts/fabrication.gd")
const Echo=preload("res://scripts/echo.gd")
enum Floor { OUTSIDE, KITCHEN, WARD, UNKEPT, WEST }
const ORIGIN=Vector3(0,640,0)
const DOOR=Vector2(0,5.5)
const STAIRS=Vector2(0,-5.5)
const LEFT=Vector2(-4.72,-1.7)
const RIGHT=Vector2(4.72,-1.7)
const TABLE=Rect2(-1.88,-1.13,3.76,2.26)
var kit:=Kit.new()
var oak:=kit.paint("92715b",.81)
var black:=kit.paint("221c1c",.71)
var stripe:=kit.paint("ac8561",.68)
var plaster:=ShaderMaterial.new()
var bone:=kit.paint("e7d3a9",.54,0.,.09)
var brass:=kit.paint("cc9253",.4,.64)
var linen:=kit.paint("ddd2bb",.96)
var cord:=kit.paint("a52724",.94,0.,.5)
var glow:=kit.paint("ffdb91",.35,0.,2.1)
var ice:=kit.paint("8bd3cd",.43,0.,.86)
var zone:int
var figure:Echo
var witness:Echo
var plate:MeshInstance3D
var chair:MeshInstance3D
var eyes:MeshInstance3D
var bulb:=OmniLight3D.new()
var thread:MeshInstance3D
var env:=Environment.new()
var blockers:Array[Rect2]=[]

func build(which:int):
	zone=which
	position=ORIGIN
	hide()
	var spirit:=zone>=Floor.UNKEPT
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("0a1216")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("86adba" if spirit else "afa496")
	env.ambient_light_energy=.28 if spirit else .31
	env.fog_enabled=true
	env.fog_density=.039 if spirit else .012
	env.fog_light_color=Color("273f46" if spirit else "5b4030")
	plaster.shader=preload("res://shaders/tidewall.gdshader")
	plaster.set_shader_parameter("grain",preload("res://assets/surface/rough_wood_Diffuse.jpg"))
	plaster.set_shader_parameter("drowned",spirit)
	for item:StandardMaterial3D in [oak,linen,stripe,black]:
		item.albedo_texture=preload("res://assets/surface/rough_wood_Diffuse.jpg")
		item.uv1_triplanar=true
		item.uv1_scale=Vector3.ONE*(1.71 if item==linen else .58)
		item.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	linen.albedo_color=Color("cabb9c")
	oak.albedo_color=Color("b88564")
	stripe.albedo_color=Color("694634")
	if spirit:
		stripe.albedo_color=Color("566a65")
		glow=ice
	_shell()
	fittings.furnish(self,spirit,zone in [Floor.WARD,Floor.UNKEPT])
	_door(1.,["","FRONT DOOR","KITCHEN","LAUNDRY PASSAGE","INFIRMARY"][zone])
	_door(-1.,["","UPSTAIRS","WEST WING   /   SEALED","WEST WING","FERRY   /   02.16"][zone])
	kit.finish(self,"Bellwether joinery")
	if zone==Floor.KITCHEN:
		for i in 13:
			var a:=PI*(i+1.)/14.
			var pin:=Vector3(.98*cos(a),2.22+.54*sin(a),-5.448)
			var tag:=Cast.mount(self,"Peal",pin)
			tag.scale=Vector3.ONE*.42
			seal_tags.append(tag)
	if zone in [Floor.KITCHEN,Floor.WEST]:
		_table()
		_dresser(-1.,true)
		_dresser(1.,false)
		figure=_person(true,Vector3(1.42,.48,0),PI/2.)
		figure.visible=false
		if spirit:
			witness=_person(false,Vector3(3.71,0,-2.15),.71)
			# The old dining room runs through the school corridor.
			for i in 5:
				for s:float in [-1.,1.]:
					var x:=s*(2.6+i*.38)
					kit.box(black,Vector3(x,2.1,-5.+i*.27),Vector3(.12,4.2,.12))
					kit.box(oak,Vector3(x,3.8,-5.+i*.27),Vector3(1.32,.16,.24))
	else:
		_bed(-1.)
		_bed(1.)
		witness=_person(false,Vector3(-4.67,1.041,-1.7),0.)
		witness.rotation=Vector3(PI/2.,PI,0.)
		figure=_person(true,Vector3(4.67,1.041,-1.7),0.)
		figure.visible=spirit
		if spirit:
			kit.finish(self,"Cots")
			kit.box(cord,Vector3(0,0,-.5),Vector3(.018,.018,1.))
			thread=kit.finish(self,"Tether")
			# The thread transforms independently of the furniture.
			thread.hide()
	_word(["","FOR WHEN YOU COME HOME","WARD   02","WHO IS WATCHING YOU?","WE REMEMBER YOU"][zone],Vector3(0,3.01,-5.73),0.,.0045)
	if not kit.surfaces.is_empty():kit.finish(self,"Fittings")
	add_child(bulb)
	bulb.position=Vector3(.23,2.71,.05)
	bulb.light_color=Color("6dabbb" if spirit else "ffbe79")
	bulb.omni_range=8.7
	bulb.omni_attenuation=1.15
	bulb.light_energy=3.6
	bulb.shadow_enabled=true
	var side:=OmniLight3D.new()
	add_child(side)
	side.position=Vector3(-3.8,2.1,-1.8)
	side.light_color=Color("ed4c2f" if spirit else "96b6c7")
	side.omni_range=6.
	side.light_energy=1.45

func _shell():
	kit.box(black,Vector3(0,-.11,0),Vector3(11.4,.19,12.))
	for i in 32:
		kit.box(oak,Vector3(-5.425+i*.35,-.046,0),Vector3(.341,.09,11.8))
	kit.box(plaster,Vector3(0,4.14,0),Vector3(11.4,.22,12.))
	for s:float in [-1.,1.]:
		kit.box(plaster,Vector3(s*5.61,2.,0),Vector3(.18,4.1,12.))
		kit.box(plaster,Vector3(0,2.,s*5.96),Vector3(11.4,4.1,.18))
		for y:float in [.14,1.1,3.94]:
			kit.box(oak,Vector3(s*5.45,y,0),Vector3(.18,.14,11.8))
			kit.box(oak,Vector3(0,y,s*5.8),Vector3(11.,.14,.18))
		for i in 27:
			kit.box(stripe,Vector3(-5.24+i*.403,.58,s*5.812),Vector3(.38,1.,.09))
			kit.box(oak,Vector3(s*5.49,.58,-5.62+.43*i),Vector3(.09,1.,.387))
		# Rain behind a sash window, with the curtain drawn to one side.
		kit.box(black,Vector3(s*5.38,2.19,2.64),Vector3(.12,2.28,2.26))
		for row in 3:
			for col in 3:
				kit.box(kit.paint("456376",.43,0.,.4),Vector3(s*5.29,1.52+row*.67,1.99+col*.65),Vector3(.03,.6,.59))
		for i in 9:
			kit.box(linen,Vector3(s*(5.18+.055*(i%2)),2.03,1.5+.087*i),Vector3(.14,2.85,.1))
	for z in [-4.,-2.,0.,2.,4.]:kit.box(oak,Vector3(0,3.91,z),Vector3(11.2,.21,.19))
	kit.cylinder(black,Vector3(0,3.68,0),.018,.68)
	kit.cylinder(brass,Vector3(0,3.33,0),.19,.12)
	kit.cylinder(glow,Vector3(0,3.23,0),.117,.12)
	# Do not batch the congregation with the wallpaper.
	kit.finish(self,"House")
	kit.box(black,Vector3(0,1.58,5.68),Vector3(10.68,.116,.08))
	for i in 17:
		for dx:float in [-.064,.064]:
			var x:float=-4.88+.61*i+dx
			kit.cylinder(bone,Vector3(x,1.58,5.62),.046,.033,Vector3(PI/2.,0,0),12)
			kit.cylinder(black,Vector3(x,1.58,5.598),.021,.02,Vector3(PI/2.,0,0),12)
	eyes=kit.finish(self,"The congregation")
	eyes.hide()

func _door(s:float,title:String):
	kit.box(black,Vector3(0,1.39,s*5.77),Vector3(2.06,2.78,.16))
	for i in 6:
		kit.box(oak,Vector3(-.74+i*.296,1.32,s*5.65),Vector3(.28,2.61,.15))
	kit.box(brass,Vector3(.62,1.15,s*5.51),Vector3(.21,.1,.13),.025)
	kit.box(black,Vector3(0,2.,s*5.53),Vector3(1.78,.37,.064))
	_word(title,Vector3(0,2.,s*5.475),PI if s>0 else 0.,.0025)

func _word(title:String,p:Vector3,yaw:float,pixels:float):
	var label:=Label3D.new()
	add_child(label)
	label.position=p
	label.rotation.y=yaw
	label.text=title
	label.font_size=36
	label.pixel_size=pixels
	label.modulate=Color("f4e1b9")
	label.outline_size=5

func _table():
	blockers.append(TABLE)
	kit.box(oak,Vector3(0,.86,0),Vector3(2.26,.12,1.5),.035)
	kit.box(linen,Vector3(0,.93,0),Vector3(2.29,.036,1.53))
	kit.box(cord,Vector3(0,.954,0),Vector3(.41,.012,1.53))
	for s:float in [-1.,1.]:
		for z:float in [-.59,.59]:
			kit.box(oak,Vector3(s*.95,.41,z),Vector3(.12,.84,.12))
		kit.box(brass,Vector3(s*.71,.974,.29),Vector3(.23,.032,.028))
		kit.cylinder(bone,Vector3(s*.53,1.047,-.4),.075,.19)
		kit.cylinder(black,Vector3(s*.53,1.145,-.4),.068,.008)
	# Brass spools, a cassette and a register still open at the binding.
	Cast.mount(self,"Recorder",Vector3(0,.967,-.15),-.12)
	for s:float in [-1.,1.]:
		kit.box(bone,Vector3(s*.122,1.,.39),Vector3(.239,.076,.34),.01,Vector3(0,0,-s*.065))
		for i in 6:kit.box(black,Vector3(s*.122,1.046,.29+i*.035),Vector3(.126,.006,.004))
	kit.finish(self,"Homecoming")
	for s:float in [-1.,1.]:
		kit.cylinder(bone,Vector3(s*.78,.967,0),.237,.022)
		kit.ring(brass,Vector3(s*.78,.988,0),.207,.009,Vector3.ZERO)
		plate=kit.finish(self,"Place" if s<0 else "ExtraPlace")
		kit.box(oak,Vector3(s*1.46,.44,0),Vector3(.65,.083,.64),.021)
		for z:float in [-.25,.25]:
			kit.box(oak,Vector3(s*1.7,.63,z),Vector3(.075,1.26,.074))
			kit.box(oak,Vector3(s*1.23,.22,z),Vector3(.075,.44,.074))
		for i in 3:kit.box(oak,Vector3(s*1.7,.81+i*.18,0),Vector3(.08,.145,.57))
		chair=kit.finish(self,"Chair" if s<0 else "ExtraChair")

func _bed(s:float):
	var x:=4.67*s
	blockers.append(Rect2(x-.85,-3.28,1.7,3.16))
	kit.box(black,Vector3(x,.46,-1.7),Vector3(1.27,.12,2.6))
	kit.box(linen,Vector3(x,.61,-1.7),Vector3(1.21,.24,2.54),.083)
	kit.box(bone,Vector3(x,.77,-2.45),Vector3(.83,.2,.56),.077)
	kit.box(stripe,Vector3(x,.78,-1.19),Vector3(1.24,.16,1.56),.067)
	for dx:float in [-.59,.59]:
		for z:float in [-2.94,-.46]:kit.cylinder(brass,Vector3(x+dx,.57,z),.034,1.14)
	for i in 6:kit.box(cord,Vector3(x,.872,-.72-i*.039),Vector3(1.24,.023,.014))
	_word("M. VENN" if s<0 else "TRAVELER",Vector3(x,1.53,-2.9),0.,.0035)
	kit.finish(self,"Infirmary")

func _dresser(s:float,camera:bool):
	var x:=s*4.86
	blockers.append(Rect2(x-.81,-3.02,1.62,2.64))
	kit.box(oak,Vector3(x,.53,-1.7),Vector3(1.08,1.06,2.16),.04)
	for i in 3:
		kit.box(stripe,Vector3(x-.55*s,.21+i*.32,-1.7),Vector3(.04,.26,2.05))
		kit.box(brass,Vector3(x-.59*s,.21+i*.32,-1.7),Vector3(.08,.05,.27))
	if camera:
		Cast.mount(self,"Camera",Vector3(x,1.07,-1.7),-PI/2.)
	else:
		for i in 6:kit.box(bone,Vector3(x,1.09+i*.019,-1.7),Vector3(.54,.018,.41),0.,Vector3(0,i*.08,0))
		kit.cylinder(brass,Vector3(x,1.2,-1.),.13,.26)
	_word(("NURSE" if camera else "FERRY") if zone==Floor.WEST else ("MOURNING CAMERA" if camera else "TRANSCRIPT"),Vector3(s*5.29,1.9,-1.7),-s*PI/2.,.0037)

func _person(second:bool,where:Vector3,yaw:float)->Echo:
	var actor:=Echo.new()
	add_child(actor)
	actor.build(second,second and zone in [Floor.WARD,Floor.UNKEPT])
	actor.position=where
	actor.rotation.y=yaw
	actor.pose(false,false,0.,0.)
	return actor

func walkable(p:Vector2)->bool:
	if absf(p.x)>5.01 or absf(p.y)>5.13:return false
	for block in blockers:
		if block.has_point(p):return false
	return true

func animate(story,dt:float):
	var t:float=story.time
	var alert:bool=story.possession>=.58
	var spirit:=zone>=Floor.UNKEPT
	fittings.animate(story,t)
	for i in seal_tags.size():
		var tag:=seal_tags[i]
		tag.visible=story.vigils.enabled and i>=story.vigils.chapter
		if tag.visible:tag.rotation.z=.11*sin(t*1.3+i)
	bulb.light_energy=(2.32 if spirit else 2.66)+(.4 if spirit else .12)*sin(t*3.1)
	bulb.light_energy*=1.-.86*sin(PI*story.startle/.9)
	eyes.visible=spirit and (alert or story.carrying)
	if plate:
		# The tape panel pauses time. Start the slide when the panel closes.
		slid=move_toward(slid,1. if story.tape else 0.,dt*.79)
		plate.position.z=.39*smoothstep(0.,1.,slid)
		plate.position.x=-.12*slid
		if not spirit and story.tape and slid>=1.:
			var to_chair:Vector2=Vector2(1.42,0)-story.pos
			var gaze:=Vector2(-sin(story.game.view_yaw),-cos(story.game.view_yaw))
			if not presence and gaze.dot(to_chair.normalized())<-.35:
				presence=true
				story._cue(preload("res://assets/sound/haunts/knuckle.wav"),.64)
		chair.position.x=-minf(.27,.066*story.shares)
		figure.visible=(presence or story.confession or story.shares>0 or spirit) and story.ending!=3 and not story.departing
		figure.position.x=1.42+chair.position.x
		figure.pose(true,alert or story.shares>0,t,dt)
		# The torso stays at the place setting. Only the neck follows you.
		var focus:float=atan2(1.42-story.pos.x,-story.pos.y)-PI/2.
		figure.head.rotation.y=lerp_angle(figure.head.rotation.y,focus,.96)
		figure.head.rotation.z=.13+.29*sin(t*.58) if alert else -.09
		if story.departing:bulb.light_energy=6.2
		figure.torso.scale.y=1.+(.62 if alert else .04)*smoothstep(.4,1.,sin(t*2.))
		if witness:
			witness.visible=not story.carrying and not story.rescued
			witness.pose(false,false,t,dt)
			witness.rotation.y=atan2(3.71-story.pos.x,-2.15-story.pos.y)
	else:
		witness.pose(false,false,t,dt)
		witness.torso.position.y=0.
		witness.pack.hide()
		witness.head.rotation.y=.3*sin(t*.34) if story.confession else .08
		witness.visible=not story.rescued
		# Both halves of the ward show the same unattended bed.
		figure.visible=story.spirit
		if not thread:return
		var awake:=smoothstep(.55,.61,story.possession)
		figure.pose(false,false,t,dt)
		# Rotate only the upper body around the hips. The legs stay on the bed.
		figure.torso.rotation.x=PI/2.*(1.-awake)
		figure.torso.position.y=0.
		figure.pack.hide()
		figure.rotation.y=PI
		for leg in figure.legs:leg.rotation.x=PI/2.*awake
		figure.head.rotation.y=-1.53 if alert else .1
		thread.show()
		thread.position=figure.position+Vector3.UP*.28
		var hand:=Vector3(story.pos.x,1.16,story.pos.y)
		thread.look_at(ORIGIN+hand)
		thread.scale.z=thread.position.distance_to(hand)
