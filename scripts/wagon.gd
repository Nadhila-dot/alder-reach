extends Node3D
const Fabrication=preload("res://scripts/fabrication.gd")
const AXLE=1.24
const TRACK=.89
const RADIUS=.436
const STEER_LOCK=.42
const STEP_HEIGHT=.62
const HALF_WIDTH=1.
const MAX_GRADE=4.5 # rise / run, about 77 degrees
const CRAWL_SPEED=2.4 # metres per second along the slope
const X_AXIS=Vector3(0,0,PI/2)
const Z_AXIS=Vector3(PI/2,0,0)
var kit:=Fabrication.new()
var tires:Array[Node3D]=[]
var body:=Node3D.new()
var red:=coating("992813",.34,.19,0)
var edging:=coating("711e11",.43,.24,0)
var ivory:=coating("cec5a9",.38,.12,0)
var trim:=coating("28282b",.5,.46,1)
var rubber:=coating("232224",.82,0.,2)
var chrome:=coating("938f84",.32,.83,4)
var glass:=ShaderMaterial.new()
var canvas:=coating("806742",.91,0.,3)
var leather:=coating("49372c",.73,0.,3)

func coating(color:String,rough:float,metal:float,kind:int)->ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=preload("res://shaders/coach.gdshader")
	material.set_shader_parameter("tint",Color(color))
	material.set_shader_parameter("kind",kind)
	material.set_shader_parameter("finish",Vector2(rough,metal))
	material.set_shader_parameter("dirt",preload("res://assets/surface/stony_dirt_path_Diffuse.jpg"))
	material.set_shader_parameter("grit",preload("res://assets/surface/rocky_trail_nor_gl.jpg"))
	return material

var rear:=kit.paint("db1206",.21,.17,.65)
var brass:=kit.paint("e89532",.34,.51)
var head:=kit.paint("ffe4b2",.19,.21,1.5)
var dust:Array[CPUParticles3D]=[]

func _ready():
	glass.shader=preload("res://shaders/glazing.gdshader")
	glass.set_shader_parameter("deposits",preload("res://assets/surface/rocky_trail_Diffuse.jpg"))
	add_child(body)
	_chassis()
	_lights()
	_rack()
	kit.finish(body,"Coachwork")
	_plate()
	_wheels()
	_trail()
	for item:GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		item.gi_mode=GeometryInstance3D.GI_MODE_DYNAMIC

func _chassis():
	kit.box(rubber,Vector3(0,.505,0),Vector3(1.58,.32,3.74),.05)
	kit.box(red,Vector3(0,.935,0),Vector3(1.87,.753,3.97),.112)
	kit.box(red,Vector3(0,1.245,-1.39),Vector3(1.81,.193,1.25),.058)
	kit.box(edging,Vector3(0,1.059,0),Vector3(1.893,.141,3.96),.057)
	kit.box(ivory,Vector3(0,1.088,0),Vector3(1.9,.052,3.967),.021)
	_cabin()
	kit.box(ivory,Vector3(0,2.04,.54),Vector3(1.914,.132,2.91),.06)
	kit.box(chrome,Vector3(0,1.99,.54),Vector3(1.93,.024,2.925),.01)
	for side in [-1.,1.]:
		for z in [-AXLE,AXLE]:
			kit.box(rubber,Vector3(side*.922,.724,z),Vector3(.13,.405,.974),.109)
			kit.box(red,Vector3(side*.945,.943,z),Vector3(.173,.107,1.046),.047)
			for s in [-1.,1.]:
				kit.box(red,Vector3(side*.941,.77,z+s*.475),Vector3(.172,.365,.105),.037,Vector3(s*.236,0,0))
		kit.box(trim,Vector3(side*.874,.504,0),Vector3(.287,.084,1.45),.025)
		for j in 2:
			var z:=.539+(j-.5)*1.271
			kit.box(glass,Vector3(side*.894,1.636,z),Vector3(.012,.602,1.177))
			for sign_z in [-1.,1.]:
				kit.box(trim,Vector3(side*.898,1.636,z+sign_z*.59),Vector3(.044,.639,.038),.012)
				kit.box(trim,Vector3(side*.898,1.636+sign_z*.298,z),Vector3(.047,.04,1.19),.012)
			kit.box(trim,Vector3(side*.896,1.636,z-.315),Vector3(.031,.59,.023))
			kit.box(trim,Vector3(side*.939,1.201,z+.395),Vector3(.018,.079,.211),.008)
			kit.box(chrome,Vector3(side*.974,1.214,z+.398),Vector3(.021,.022,.158),.01)
			kit.box(trim,Vector3(side*.939,.963,z-.635),Vector3(.02,.62,.012))
			for y in [.799,1.19]:
				kit.box(edging,Vector3(.955*side,y,z-.591),Vector3(.042,.061,.13),.008)
				kit.cylinder(chrome,Vector3(.979*side,y,z-.636),.015,.069,Vector3.ZERO,10)
			kit.box(trim,Vector3(side*.942,1.205,z+.399),Vector3(.05,.06,.192),.014)
		kit.box(edging,Vector3(side*.94,.939,.545),Vector3(.011,.686,.013))
		kit.box(trim,Vector3(side*1.029,1.438,-.58),Vector3(.253,.04,.041),.014)
		kit.box(trim,Vector3(side*1.146,1.515,-.598),Vector3(.158,.209,.113),.042)
		kit.box(chrome,Vector3(side*1.147,1.519,-.535),Vector3(.128,.178,.008))
		kit.box(rubber,Vector3(side*.86,.401,1.721),Vector3(.33,.457,.041),.008)
	for side in [1.,-1.]:
		var z:float=.535+1.407*side
		kit.box(glass,Vector3(0,1.644,z),Vector3(1.557,.562,.012))
		for s in [-1.,1.]:
			kit.box(trim,Vector3(.777*s,1.644,z),Vector3(.049,.574,.05),.014)
			kit.box(trim,Vector3(0,1.644+.276*s,z),Vector3(1.582,.046,.051),.013)
			kit.box(trim,Vector3(.687*s,.983,1.988),Vector3(.014,.643,.016))
			kit.box(trim,Vector3(.389*s,1.442,-.912),Vector3(.602,.018,.014),0.,Vector3(0,0,.11))
			kit.box(trim,Vector3(.264*s,1.416,-.918),Vector3(.337,.018,.014),0.,Vector3(0,0,.227))
			kit.box(chrome,Vector3(s*.68,.524,2.133*side),Vector3(.18,.046,.078),.016)
	kit.box(trim,Vector3(0,1.648,-.748),Vector3(.026,.639,.022))
	kit.box(edging,Vector3(0,1.28,1.973),Vector3(1.391,.071,.051),.021)
	for y in [.79,1.196]:
		kit.box(trim,Vector3(.67,y,2.006),Vector3(.13,.063,.041),.013)
		kit.cylinder(chrome,Vector3(.69,y,2.029),.017,.086,Vector3.ZERO,12)
		for x in [.624,.713]:
			kit.cylinder(chrome,Vector3(x,y,2.032),.009,.014,Z_AXIS,8)
	for x in [-.68,-.292]:
		kit.cylinder(trim,Vector3(x,.88,2.034),.009,.008,Z_AXIS,8)
	kit.box(trim,Vector3(0,.407,2.059),Vector3(.149,.126,.256),.018)
	kit.box(chrome,Vector3(0,.416,2.186),Vector3(.122,.088,.062),.023)
	kit.box(trim,Vector3(0,.416,2.218),Vector3(.081,.055,.009))
	for side in [-1.,1.]:
		kit.box(trim,Vector3(0,.566,2.015*side),Vector3(1.974,.21,.203),.057)
		kit.box(chrome,Vector3(0,.625,2.092*side),Vector3(1.893,.074,.082),.036)
		for x in [-.59,.59]:
			kit.box(trim,Vector3(x,.58,2.106*side),Vector3(.108,.27,.12),.029)
	kit.box(trim,Vector3(0,1.417,1.987),Vector3(.875,.019,.016),.005,Vector3(0,0,.055))
	kit.box(trim,Vector3(-.59,1.037,1.986),Vector3(.247,.066,.078),.024)
	kit.cylinder(trim,Vector3(.612,.38,1.814),.071,.545,Z_AXIS)
	kit.ring(chrome,Vector3(.612,.38,2.087),.058,.012,Z_AXIS)
	kit.cylinder(rubber,Vector3(.613,.38,2.092),.052,.01,Z_AXIS)
	kit.cylinder(trim,Vector3(-.851,2.401,1.71),.009,1.02,Vector3(.15,0,.085),8)

func _cabin():
	# The roof rests on real pillars. Both rows are visible through the glass.
	kit.box(trim,Vector3(0,1.31,.536),Vector3(1.726,.045,2.67))
	kit.box(trim,Vector3(0,1.983,.536),Vector3(1.724,.026,2.753))
	for x in [-1.,1.]:
		for z in [-.779,.54,1.844]:
			kit.box(ivory,Vector3(x*.831,1.644,z),Vector3(.157,.719,.202 if z!=.54 else .103),.028)
		kit.box(ivory,Vector3(x*.862,1.642,.537),Vector3(.093,.735,.095),.024)
		for y in [1.302,1.966]:
			kit.box(ivory,Vector3(.854*x,y,.535),Vector3(.114,.097,2.789),.031)
			kit.box(ivory,Vector3(0,y+.003,.535+1.357*x),Vector3(1.696,.119,.104),.025)
		for z in [.06,1.034]:
			kit.box(leather,Vector3(.411*x,1.403,z),Vector3(.617,.547,.15),.067,Vector3(.127,0,0))
			kit.box(leather,Vector3(.411*x,1.783,z+.05),Vector3(.333,.191,.164),.062)
			for post in [-.089,.089]:
				kit.cylinder(chrome,Vector3(.411*x+post,1.669,z+.034),.012,.101,Vector3.ZERO,8)
		kit.box(trim,Vector3(x*.796,1.578,.558),Vector3(.041,.515,.033),0.,Vector3(.31,0,0))
	kit.box(trim,Vector3(0,1.393,-.657),Vector3(1.724,.183,.29),.047)
	kit.ring(trim,Vector3(-.423,1.498,-.411),.18,.019,Vector3(1.114,0,0))
	kit.cylinder(trim,Vector3(-.423,1.474,-.48),.065,.211,Vector3(1.114,0,0))
	kit.box(trim,Vector3(-.423,1.49,-.41),Vector3(.34,.031,.023))
	kit.box(trim,Vector3(0,1.869,-.672),Vector3(.238,.078,.047),.019)

func _lights():
	kit.box(trim,Vector3(0,1.,-1.982),Vector3(1.756,.435,.077),.035)
	for j in 8:
		kit.box(chrome,Vector3(0,.85+.04*j,-2.036),Vector3(.947,.016,.02))
	for s in [-1.,1.]:
		kit.cylinder(chrome,Vector3(.678*s,1.,-2.032),.171,.067,Z_AXIS)
		kit.cylinder(head,Vector3(.678*s,1.,-2.071),.14,.024,Z_AXIS)
		kit.box(trim,Vector3(.812*s,.918,1.986),Vector3(.192,.427,.099),.041)
		for j in 3:
			var lens:Material=[ivory,rear,brass][j]
			kit.box(lens,Vector3(.812*s,.805+.127*j,2.018),Vector3(.154,.115,.077),.028)
			for k in 3:
				kit.box(lens,Vector3(.812*s,.779+.127*j+k*.027,2.058),Vector3(.136,.013,.008))
		kit.box(red,Vector3(s*.79,1.893,1.935),Vector3(.133,.137,.061),.023)
		kit.box(rear,Vector3(s*.79,1.893,1.966),Vector3(.094,.053,.04),.017)
	kit.box(trim,Vector3(-.486,.84,1.995),Vector3(.474,.187,.04),.019)
	kit.box(kit.paint("e8b550",.36,.14,.27),Vector3(-.486,.84,2.018),Vector3(.449,.164,.026),.011)

func _plate():
	var plate:=Label3D.new()
	plate.text="AR  704"
	plate.font_size=48
	plate.outline_size=0
	plate.modulate=Color("191b21")
	plate.pixel_size=.00224
	plate.position=Vector3(-.486,.834,2.034)
	body.add_child(plate)

func _rack():
	for side in [-1.,1.]:
		for z in [-.46,.556,1.62]:
			kit.box(trim,Vector3(side*.806,2.149,z),Vector3(.067,.172,.106),.014)
		for y in [2.188,2.333]:
			kit.box(trim,Vector3(side*.812,y,.58),Vector3(.04,.038,2.41),.014)
			kit.box(trim,Vector3(0,y,.58+side*1.19),Vector3(1.63,.04,.044),.016)
		for z in [-.6,.11,.64,1.2,1.75]:
			kit.box(trim,Vector3(side*.812,2.26,z),Vector3(.031,.14,.041))
	for i in 9:
		kit.box(trim,Vector3(0,2.179,-.54+i*.282),Vector3(1.59,.037,.102))
	kit.box(canvas,Vector3(-.28,2.409,.631),Vector3(.947,.407,1.619),.119)
	for z in [.045,1.132]:
		kit.box(trim,Vector3(-.28,2.41,z),Vector3(.957,.418,.051),.022)
	for x in [-.557,.005]:
		kit.box(leather,Vector3(x,2.406,.631),Vector3(.051,.438,1.649),.024)
		kit.box(chrome,Vector3(x,2.424,1.461),Vector3(.079,.081,.013),.005)
		kit.box(leather,Vector3(x,2.424,1.471),Vector3(.048,.055,.009))
	for z in [.045,1.132]:
		kit.box(chrome,Vector3(-.763,2.405,z),Vector3(.019,.095,.078),.007)
		kit.box(trim,Vector3(-.776,2.405,z),Vector3(.009,.068,.048))
	for y in [2.292,2.502]:
		kit.box(leather,Vector3(-.271,y,1.437),Vector3(.747,.018,.014))
	for z in [.423,.567,.711,.855,.999,1.143]:
		kit.box(trim,Vector3(.49,2.599,z),Vector3(.409,.019,.053),.008)
	kit.box(coating("40473a",.65,.26,1),Vector3(.49,2.4,.832),Vector3(.483,.401,1.374),.056)
	for z in [.247,1.396]:
		kit.box(trim,Vector3(.49,2.41,z),Vector3(.496,.412,.041),.019)
	# A rolled tarp secured behind the main bags with brass keepers.
	var tarp:=coating("706449",.9,0.,3)
	var roll:=Vector3(-.14,2.331,1.598)
	kit.cylinder(tarp,roll,.129,1.14,X_AXIS,32)
	for s in [-1.,1.]:
		for r in [.037,.071,.108,.125]:
			kit.ring(tarp,roll+Vector3(s*.57,0.,0.),r,.006,X_AXIS)
		var tie:=roll+Vector3(s*.415,0.,0.)
		kit.cylinder(leather,tie,.138,.044,X_AXIS)
		kit.box(brass,tie+Vector3(0,.099,.098),Vector3(.055,.038,.017),.004,Vector3(-.78,0.,0.))
		kit.box(leather,tie+Vector3(.0,-.035,.13),Vector3(.034,.129,.012),0.,Vector3(.12,0.,0.))
	for x in [-.626,-.223,.223,.626]:
		kit.cylinder(trim,Vector3(x,2.30,-.631),.121,.139,Z_AXIS)
		kit.cylinder(head,Vector3(x,2.30,-.701),.097,.015,Z_AXIS)

func _wheels():
	kit.ring(rubber,Vector3.ZERO,.31,.115,X_AXIS)
	kit.cylinder(rubber,Vector3.ZERO,.369,.278,X_AXIS,48)
	for j in 42:
		var spin:=j*TAU/42
		for s in [1.,-1.]:
			var pos:=Vector3(s*.075,.414,0).rotated(Vector3.RIGHT,spin)
			kit.box(rubber,pos,Vector3(.145,.044,.045),0.,Vector3(spin,0,s*.13))
			var lug:=Vector3(s*.139,.384,0).rotated(Vector3.RIGHT,spin+.031)
			kit.box(rubber,lug,Vector3(.038,.055,.037),0.,Vector3(spin+.031,0,0))
	kit.cylinder(trim,Vector3.ZERO,.24,.305,X_AXIS,48)
	kit.cylinder(chrome,Vector3.ZERO,.176,.316,X_AXIS,36)
	kit.cylinder(trim,Vector3.ZERO,.073,.358,X_AXIS)
	for side in [-1.,1.]:
		kit.ring(chrome,Vector3(side*.15,0,0),.224,.014,X_AXIS)
		kit.ring(rubber,Vector3(side*.139,0,0),.301,.007,X_AXIS)
		for j in 8:
			var spin:=j*TAU/8
			kit.cylinder(trim,Vector3(side*.159,.137,0).rotated(Vector3.RIGHT,spin),.032,.009,X_AXIS,10)
			kit.cylinder(chrome,Vector3(side*.179,.053,0).rotated(Vector3.RIGHT,spin),.011,.011,X_AXIS,6)
	var spare:=kit.finish(body,"Spare")
	spare.position=Vector3(.22,1.136,2.149)
	spare.rotation.y=PI*.5
	for z in [-AXLE,AXLE]:
		for x in [-TRACK,TRACK]:
			var tire:=MeshInstance3D.new()
			tire.mesh=spare.mesh
			add_child(tire)
			tire.position=Vector3(x,RADIUS,z)
			tires.append(tire)

func _trail():
	var fade:=Gradient.new()
	fade.colors=PackedColorArray([Color(1.,1.,1.,.13),Color(1.,1.,1.,0.)])
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/dust.gdshader")
	var quad:=QuadMesh.new()
	quad.material=mat
	var particles:=CPUParticles3D.new()
	particles.spread=61.
	particles.initial_velocity_min=1.3
	particles.initial_velocity_max=3.7
	particles.gravity=Vector3(.4,.68,0)
	particles.scale_amount_min=.52
	particles.scale_amount_max=1.81
	particles.color_ramp=fade
	for x in [-TRACK,TRACK]:
		var plume:CPUParticles3D=particles.duplicate()
		plume.mesh=quad
		plume.direction=Vector3(signf(x)*.86,.59,.51)
		plume.local_coords=false
		plume.amount=54
		plume.lifetime=1.18
		plume.position=Vector3(x,.21,1.58)
		plume.randomness=.61
		plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plume.emitting=false
		add_child(plume)
		dust.append(plume)
	particles.free()

func animate(speed:float,steer:float,braking:bool,gravel:bool,dt:float):
	rear.emission_energy_multiplier=3.4 if braking else .57
	for tire in tires:
		tire.rotation.y=-steer*STEER_LOCK if tire.position.z<0 else 0.
		tire.rotation.x-=speed*dt/RADIUS
	body.rotation.z=lerpf(body.rotation.z,.036*steer*speed/16,dt*7.)
	body.rotation.x=lerpf(body.rotation.x,-.044 if braking and speed>.5 else 0.,dt*6)
	for plume in dust:
		plume.emitting=gravel and absf(speed)>4.
		plume.scale_amount_max=clampf(.75+absf(speed)/15.,1.,2.19)
