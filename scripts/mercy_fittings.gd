extends "res://scripts/fabrication.gd"
# Original fittings, fixed to the old floor plan so existing saves stay walkable.
const Cast=preload("res://scripts/procession.gd")
var iron:=paint("30262a",.68,.47)
var gold:=paint("aa7141",.51,.53)
var rag:=paint("715041",.99)
var red:=paint("a51b15",.6,0.,.26)
var soot:=paint("1d1919",.95)
var lamp:=paint("ff9e46",.62,0.,3.)
var heads:Array[MeshInstance3D]=[]
var frames:Array[MeshInstance3D]=[]
var chandelier:MeshInstance3D
var rng:=RandomNumberGenerator.new()
var ash:MultiMeshInstance3D
var wax:=paint("b9a382",.77)
var pale:=paint("eedaba",.87,0.,.07)

func beam(mat:Material,a:Vector3,b:Vector3,r:float):
	var mesh:=CylinderMesh.new()
	mesh.radial_segments=6
	mesh.rings=0
	mesh.top_radius=r
	mesh.bottom_radius=r
	mesh.height=a.distance_to(b)
	add(mesh,mat,(a+b)*.5,Basis(Quaternion(Vector3.UP,a.direction_to(b))).get_euler())

func furnish(room,spirit:bool,ward:bool):
	rng.seed=216+room.zone
	chandelier=Cast.mount(room,"Chandelier",Vector3(0,3.04,0))
	for s:float in [-1.,1.]:
		for j in 4:
			var x:=s*(1.67+j*.99)
			var frame:=Cast.mount(room,"Locket",Vector3(x,2.1+.09*sin(j*8.+s),-5.76))
			frame.rotation.z=rng.randf_range(-.102,.102)+(s*.37 if j==2 and spirit else 0.)
			frame.scale=Vector3.ONE*.91
			frames.append(frame)
			var face:=Cast.mount(frame,"GuestHead" if spirit and j%2==0 else "MaraHead",Vector3(0,.064,.096),PI)
			face.scale=Vector3(1.77,1.91,.42)
			heads.append(face)
			if j%2==0:
				for k in 3:
					var touch:=Cast.mount(room,"Print",Vector3(x+.5*s,1.13+k*.295,-5.61))
					touch.rotation.z=s*rng.randf_range(-.82,.82)
					touch.scale=Vector3.ONE*rng.randf_range(.7,1.27)
		# Curved iron brackets, mouldings, cable runs and a salt line.
		for i in 5:
			var z:=-4.+2.*i
			for j in 9:
				var angle:=PI*.5*j/9.
				var next:=angle+PI/18.
				beam(iron,Vector3(s*(4.47+cos(angle)),2.79+sin(angle),z),Vector3(s*(4.47+cos(next)),2.79+sin(next),z),.041)
			box(iron,Vector3(s*5.384,2.46,z),Vector3(.08,2.47,.086))
			for y:float in [1.25,2.66,3.55]:box(gold,Vector3(s*5.35,y,z),Vector3(.125,.072,.164))
		for j in 4:
			box(iron,Vector3(s*5.357,3.48+.087*j,0),Vector3(.09,.059,11.67))
		for j in 8:
			var p:=Vector3(s*rng.randf_range(1.26,5.1),3.88,-5.856)
			for k in 9:
				var b:=p+Vector3(rng.randf_range(-.15,.15),-rng.randf_range(.064,.22),0.)
				beam(soot,p,b,.009)
				p=b
		# Suspended paper slips and brass tags mark each child that went missing.
		for i in 23:
			var x:=s*rng.randf_range(1.32,5.)
			var z:=rng.randf_range(-4.64,4.61)
			var y:=rng.randf_range(2.25 if spirit else 3.12,3.74)
			beam(red if i%3 else soot,Vector3(x,3.99,z),Vector3(x,y,z),.004)
			box(gold if i%3==0 else rag,Vector3(x,y-.063,z),Vector3(.057,.136,.006),0.,Vector3(.13,i*3.71,cos(i)*.19))
			if spirit:
				var p:=Vector3(x,.008,z)
				box(soot,p,Vector3(.145,.008,.23),0.,Vector3(0,i,.0))
		if ward:
			_screen(s)
		else:
			_candles(s)
	# Debris underfoot, most of it washed into the corners.
	for j in 62:
		var x:=rng.randf_range(-5.33,5.33)
		var z:=rng.randf_range(-5.64,5.64)
		if absf(x)<1.62 or absf(z)<1.2:continue
		var sheet:=Vector3(x,.005+.0002*j,z)
		box(rag if j%3==1 else room.linen,sheet,Vector3(.14,.002,.218),0.,Vector3(0.,x*7.,.012))
	if spirit:
		# A waterline running across the ceiling reflects the impossible upper floor.
		for j in 28:
			var a:=rng.randf_range(-4.8,4.8)
			var b:=rng.randf_range(-5.55,5.55)
			beam(red,Vector3(a,3.86,b),Vector3(a*.61,2.8+.48*sin(j),b*.78),.006)
			beam(red,Vector3(a*.61,2.8+.48*sin(j),b*.78),Vector3(-a*.8,3.78,b-.4),.006)
	_seal(room,spirit,ward)
	finish(room,"Salt and brass")
	_dust(room)
	for s:float in [-1.,1.]:
		var light:=OmniLight3D.new()
		room.add_child(light)
		light.position=Vector3(4.33*s,2.43,2.63)
		light.light_color=Color("488ca7" if spirit else "8fb9c9")
		light.omni_range=5.9
		light.light_energy=2.43
	var rim:=OmniLight3D.new()
	room.add_child(rim)
	rim.position=Vector3(.95,2.4,-4.43)
	rim.omni_range=5.
	rim.light_color=Color("b12414" if spirit else "e26132")
	rim.light_energy=1.93

func _screen(s:float):
	# Glazed divider behind the cot. Scalloped lower hem and iron bedstead.
	for i in 18:
		var x:=s*(3.39+.106*i)
		var depth:=-3.51+.063*sin(i*2.1)
		box(rag,Vector3(x,1.667+.058*sin(i*2.),depth),Vector3(.126,2.42,.062),.012,Vector3(0,.42*cos(i),0))
		ring(gold,Vector3(x,2.96,-3.51),.064,.007,Vector3(0,0,PI/2.))
	for z:float in [-2.91,-.47]:
		for i in 9:
			cylinder(iron,Vector3(4.67*s+(i-4)*.124,.96,z),.013,.36)
		beam(gold,Vector3(4.07*s,1.14,z),Vector3(5.27*s,1.14,z),.024)
	beam(iron,Vector3(3.32*s,2.96,-3.51),Vector3(5.34*s,2.96,-3.51),.031)
	beam(iron,Vector3(3.32*s,2.96,-3.51),Vector3(3.32*s,4.,-3.51),.021)

func _candles(s:float):
	for j in 5:
		var p:=Vector3(s*(.37+.096*j),.957,-.592+.063*cos(j*4.))
		var h:=rng.randf_range(.038,.22)
		cylinder(wax,p+Vector3.UP*h*.5,.032,h,Vector3.ZERO,12)
		for n in 4:
			var drip:=h*rng.randf_range(.14,.8)
			cylinder(wax,p+Vector3(.031*sin(n*1.57),h-drip*.5,.031*cos(n*1.57)),.006,drip,Vector3.ZERO,7)
		cylinder(soot,p+Vector3.UP*(h+.012),.003,.022,Vector3.ZERO,6)
		cylinder(lamp,p+Vector3.UP*(h+.023),.008,.035,Vector3.ZERO,7)
	for i in 10:
		var x:=s*(.247+i*.082)
		var length:=.182+.095*absf(sin(i*1.73))
		box(rag,Vector3(x,.953-length*.5,.767),Vector3(.084,length,.009),0.,Vector3(.043,.08,0))

func _dust(room):
	ash=MultiMeshInstance3D.new()
	var speck:=BoxMesh.new()
	speck.size=Vector3(.004,.006,.004)
	speck.material=paint("dda965",1.,0.,.72)
	var motes:=MultiMesh.new()
	motes.transform_format=MultiMesh.TRANSFORM_3D
	motes.mesh=speck
	motes.instance_count=320
	for i in motes.instance_count:
		motes.set_instance_transform(i,Transform3D(Basis(),Vector3(rng.randf_range(-4.,4.),rng.randf_range(.48,3.6),rng.randf_range(-4.,4.))))
	ash.multimesh=motes
	ash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(ash)

func animate(story,t:float):
	chandelier.rotation.z=.036*sin(t*1.1)+.13*story.startle
	ash.position=Vector3(.22*sin(t*.31),.18*cos(t*.26),.18*sin(t*.17))
	for i in heads.size():
		var head:=heads[i]
		var awake:bool=story.spirit or story.camera_found or story.shares>0
		head.visible=not awake or i%3!=0
		if awake:
			var dx:float=story.pos.x-frames[i].position.x
			head.rotation.y=PI+clampf(atan2(dx,story.pos.y+5.76),-.68,.68)
		else:head.rotation.y=PI

func _seal(room,spirit:bool,ward:bool):
	# A brass inlay with a single broken ray towards the stair.
	var radius:=1.44 if ward else 2.15
	var pigment:=red if spirit else gold
	for gap:float in [0.,.047,.263,.291]:
		ring(pigment,Vector3.UP*.009,radius+gap,.0065,Vector3.ZERO)
	for i in range(1,48):
		var v:=Vector3(sin(i*TAU/48.),0,-cos(i*TAU/48.))
		var mark:=v*(radius+.15)+Vector3.UP*.01
		beam(pigment,mark-v*.1,mark+v*.1,.009)
		if i%3==0:ring(pigment,mark,.054,.006,Vector3.ZERO)
	if spirit:
		var flood:=MeshInstance3D.new()
		var pool:=PlaneMesh.new()
		pool.size=Vector2(10.98,11.63)
		var water:=ShaderMaterial.new()
		water.shader=preload("res://shaders/brine.gdshader")
		water.set_shader_parameter("salt",preload("res://assets/surface/rough_wood_Diffuse.jpg"))
		pool.material=water
		flood.mesh=pool
		flood.position.y=.003
		flood.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(flood)
	# Discarded register volumes on the deep sills.
	for s:float in [-1.,1.]:
		box(room.oak,Vector3(5.25*s,1.12,2.68),Vector3(.41,.11,2.38))
		for j in 13:
			var h:=rng.randf_range(.18,.39)
			var z:=3.56-j*.075
			box(soot if j%2 else rag,Vector3(5.188*s,1.18+h*.5,z),Vector3(.218,h,.068),.007,Vector3(.03,.012*j,0))
			for q in 2:
				box(gold,Vector3(5.072*s,1.229+q*.022,z),Vector3(.016,.006,.067))
