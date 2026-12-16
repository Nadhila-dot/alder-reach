extends Node3D

# Loft through a set of elliptical sections. Each section specifies its centre
# (forward, up, right), depth in the plane of the spine, and transverse radius.
var surface:=SurfaceTool.new()
var head:=MeshInstance3D.new()
var fur:=ShaderMaterial.new()
var phase:=0.
const COAT=Color(.24,.131,.064)
const MANE=Color(.064,.031,.019)
const DARK=Color(.024,.012,.008)
const ANTLER=Color(.224,.137,.074)
const CREAM=Color(.52,.369,.225)
const LOCATION=Vector2(-75.55,66.21)
const FACING=.88

func build(land,solid:=true):
	position=land.at(LOCATION)
	rotation.y=FACING
	for offset in ([-.58,0.,.65,1.07] if solid else []):
		land.obstacle(LOCATION+Vector2.RIGHT.rotated(-FACING)*offset,.33,position.y+2.)
	fur.shader=preload("res://shaders/coat.gdshader")
	fur.set_shader_parameter("fine",preload("res://assets/surface/pine_bark_Diffuse.jpg"))
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft([[-.94,1.27,0,.03,.02],[-.89,1.26,0,.185,.14],[-.74,1.21,0,.284,.226],
		[-.54,1.19,0,.303,.243],[-.33,1.18,0,.292,.227],[-.03,1.158,0,.336,.243],
		[.24,1.175,0,.356,.254],[.48,1.194,0,.365,.241],[.645,1.226,0,.311,.207],
		[.761,1.244,0,.164,.128],[.78,1.23,0,.022,.03]],COAT,18,true)
	_loft([[-.82,1.36,0,.064,.069],[-.952,1.24,0,.086,.076],[-.96,1.13,0,.029,.034]],CREAM)
	for sign_z in [-1.,1.]:
		var z:float=sign_z*.155
		var shift:float=.122*sign_z
		var hoof:float=-.763+shift
		var y:float=_ground(land,hoof,z)
		_loft([[-.59,1.44,z,.09,.059],[-.614,1.247,z,.224,.134],[-.61,1.025,z,.212,.113],
			[-.57+shift*.39,.844,z,.129,.086],[-.679+shift*.45,.69,z,.096,.058],
			[-.815+shift,.518,z,.051,.042],[-.829+shift,.467,z,.052,.044],
			[hoof-.023,.281+y*.5,z,.032,.03],[hoof,y+.143,z,.043,.036],[hoof+.028,y+.064,z,.039,.038]],COAT*.66)
		_hoof(hoof+.037,y,z)
		hoof=.48-shift
		y=_ground(land,hoof,z)
		_loft([[.43,1.435,z,.119,.079],[.464,1.191,z,.167,.115],[.45,1.,z,.126,.093],
			[.39,.843,z,.083,.069],[.447-shift*.62,.575,z,.045,.042],[.46-shift*.65,.518,z,.055,.045],
			[.464-shift*.73,.43,z,.039,.032],[hoof-.026,y+.155,z,.029,.032],
			[hoof-.023,y+.115,z,.043,.043],[hoof+.008,y+.061,z,.032,.037]],MANE*1.39)
		_hoof(hoof+.016,y,z)
	_loft([[.366,1.284,0,.239,.21],[.599,1.309,0,.316,.244],[.782,1.459,0,.251,.185],
		[.898,1.664,0,.173,.136],[1.014,1.82,0,.124,.11],[1.078,1.897,0,.075,.074]],MANE,16)
	var body:=MeshInstance3D.new()
	_finish(body)
	head.position=Vector3(1.045,1.843,0)
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loft([[-.105,.054,0,.058,.072],[-.048,.073,0,.128,.134],[.067,.063,0,.156,.134],
		[.156,.031,0,.132,.116],[.249,-.025,0,.079,.088],[.362,-.085,0,.071,.067],
		[.389,-.091,0,.047,.053]],COAT*.54,14)
	_loft([[.337,-.075,0,.034,.064],[.386,-.073,0,.058,.071],[.422,-.099,0,.031,.05]],DARK)
	for s in [-1.,1.]:
		_loft([[.115,.08,.114*s,.021,.025],[.139,.079,.126*s,.023,.021],[.161,.074,.117*s,.016,.022]],DARK)
		_loft([[-.025,.116,.076*s,.024,.033],[-.082,.17,.173*s,.058,.044],
			[-.112,.21,.24*s,.046,.025],[-.125,.242,.298*s,.002,.002]],COAT*.75)
		_antlers(s)
	_finish(head)

func _finish(part:MeshInstance3D):
	surface.set_material(fur)
	part.mesh=surface.commit()
	part.visibility_range_end=85.
	add_child(part)

func _ground(land,x:float,z:float) -> float:
	return clampf(land.height(LOCATION+Vector2(x,z).rotated(-FACING))-position.y,-.21,.21)

func _hoof(x:float,y:float,z:float):
	for s in [-1.,1.]:
		var a:float=z+s*.022
		_loft([[x,y+.103,a,.036,.021],[x+.021,y+.045,a,.061,.028],[x+.031,y-.022,a,.068,.027]],DARK)

func _antlers(s:float):
	var rack:=[Vector3(.027,.151,.075*s),Vector3(.081,.287,.132*s),Vector3(.026,.423,.226*s),
		Vector3(-.105,.532,.321*s),Vector3(-.309,.616,.401*s),Vector3(-.485,.781,.429*s),
		Vector3(-.54,.887,.472*s)]
	for index in 5:
		var joint:Vector3=rack[index+1]
		var end:Vector3=[Vector3(.337,.483,.154*s),Vector3(.227,.712,.266*s),
			Vector3(.013,.872,.347*s),Vector3(-.231,.913,.396*s),Vector3(-.432,1.028,.423*s)][index]
		_branch([joint,joint.lerp(end,.52)+Vector3(.045,.026,.019*s),end],.018-index*.0016,ANTLER*.97)
	_branch(rack,.033,ANTLER*.81)

func _branch(points:Array,r:float,c:Color):
	var sections:=[]
	for i in points.size():
		var p:Vector3=points[i]
		var width:=r*pow(1.-i/float(points.size()-1),.52)+.001
		sections.append([p.x,p.y,p.z,width,width])
	_loft(sections,c,7)

func _loft(sections:Array,color:Color,steps:=11,body:=false):
	var rings:=[]
	for j in sections.size():
		var a:Array=sections[j]
		var b:Array=sections[maxi(0,j-1)]
		var c:Array=sections[mini(sections.size()-1,j+1)]
		var origin:=Vector3(a[0],a[1],a[2])
		var axis:=Vector3(c[0]-b[0],c[1]-b[1],c[2]-b[2]).normalized()
		var side:=Vector3.BACK.cross(axis).normalized()
		var lateral:=axis.cross(side).normalized()
		var ring:=[]
		for k in steps:
			var angle:=TAU*k/steps
			var radial:=side*cos(angle)+lateral*sin(angle)
			var p:Vector3=origin+side*(cos(angle)*a[3])+lateral*(sin(angle)*a[4])
			var tint:=color*.84
			if body:
				tint=tint.lerp(CREAM,smoothstep(.68,.925,-p.x)*.88)
				tint=tint.lerp(MANE,smoothstep(-.03,.61,p.x))
				tint*=1.-.41*smoothstep(.46,.96,radial.y)
			elif p.y<.87 and color!=ANTLER and color!=CREAM*.66 and p.y>.16 and origin.x<-.48:
				tint=tint.lerp(MANE,.42)
			tint*=.7+.3*clampf(radial.y+.79,0.,1.)
			ring.append([p,radial,tint])
		rings.append(ring)
		if j==0:continue
		for k in steps:
			var next:=(k+1)%steps
			for point in [rings[j-1][k],ring[k],rings[j-1][next],rings[j-1][next],ring[k],ring[next]]:
				surface.set_color(point[2])
				surface.set_normal(point[1])
				surface.add_vertex(point[0])

func _process(dt:float):
	phase+=dt
	head.rotation.y=.21*sin(phase*.67)-.14
	head.rotation.z=.045*sin(phase*1.32)-.057
