extends "res://scripts/fabrication.gd"
# The ground follows the terrain. +Z faces the approach and the door stays open.
var site:Marker3D
var land
var timber:=paint("ae9982",.94)
var tar:=paint("594a45",.96)
var iron:=paint("312d2b",.61,.66)
var brass:=paint("927251",.44,.6)
var bone:=paint("ccbd98",.86,0.,.1)
var cord:=paint("a21a16",.89,0.,.56)
var ember:=paint("ff5725",.5,0.,2.8)

func build(marker,terrain):
	site=marker
	land=terrain
	for mat in [timber,tar]:
		mat.albedo_texture=preload("res://assets/surface/rough_wood_Diffuse.jpg")
		mat.uv1_triplanar=true
		mat.uv1_scale=Vector3(.74,.74,.74)
		mat.normal_enabled=true
		mat.normal_texture=preload("res://assets/surface/rough_wood_nor_gl.jpg")
	match marker.landmark:
		"Chapel","Cabin":_house(marker.landmark=="Chapel")
		"Circle":_circle()
		"Gate":_gate()
		"Belfry":_belfry(0.,0.,1.5)
	finish(site,marker.landmark).visibility_range_end=135.

func _ground(x:float,z:float)->Vector2:
	var p:=site.to_global(Vector3(x,0,z))
	return Vector2(p.x,p.z)

func _post(x:float,z:float,h:float,width:=.22):
	var p:=_ground(x,z)
	var bottom:float=land.height(p)-site.global_position.y-.25
	box(timber,Vector3(x,(bottom+h)*.5,z),Vector3(width,h-bottom,width),.014)
	land.obstacle(p,width*.64,site.global_position.y+h)

func _wall(a:Vector2,b:Vector2):
	var count:=ceili(a.distance_to(b)/.32)
	for i in count+1:
		var p:=a.lerp(b,float(i)/count)
		land.obstacle(_ground(p.x,p.y),.2,site.global_position.y+3.1)

func _house(chapel:bool):
	for side:float in [-1.,1.]:
		for z:float in [-2.25,2.25]:_post(2.*side,z,3.38)
		_wall(Vector2(side*2.,-2.25),Vector2(side*2.,2.25))
		_wall(Vector2(side*2.,2.25),Vector2(side*.93,2.25))
		# Split siding with narrow slits of firelight between the planks.
		for i in 18:
			var z:=-2.125+.25*i
			var window:=i%9 in [3,4,5]
			box(tar if i%3==0 else timber,Vector3(side*2.,1.06,z),Vector3(.13,4.32,.244),0.,Vector3(.007*sin(i),0,0))
			if window:
				box(ember,Vector3(side*2.075,1.95,z),Vector3(.028,1.21,.189))
				box(tar,Vector3(side*2.1,1.82,z),Vector3(.057,.22,.29),0.,Vector3(.12,0.,0.))
		for i in 4:
			box(timber,Vector3(side*(1.07+i*.25),1.05,2.25),Vector3(.242,4.3,.15))
		_post(side*.9,2.25,3.25)
		box(ember,Vector3(1.43*side,1.89,2.34),Vector3(.66,1.05,.039))
		for i in 4:
			box(tar,Vector3(1.43*side,1.49+i*.245,2.4+.028*i),Vector3(.96,.19,.074),.009,Vector3(0,0,side*(.28 if i==2 else -.12)))
		# A steep gable with missing shingles above the rear wall.
		for i in 17:
			if i in [2,3] and side<0.:continue
			box(tar,Vector3(side*1.15,3.86,-2.56+i*.32),Vector3(2.87,.133,.33),0.,Vector3(0.,0.,-side*(.614+.008*sin(i))))
		box(timber,Vector3(side*1.12,3.82,2.73),Vector3(2.93,.22,.18),.012,Vector3(0.,0.,-side*.614))
	_wall(Vector2(-2.,-2.25),Vector2(2.,-2.25))
	for i in 16:
		var x:=-1.875+i*.25
		var top:=4.63-.71*absf(x)
		for z:float in [-2.25,2.25]:
			var bottom:=2.75 if z>0. else -1.1
			box(timber,Vector3(x,(bottom+top)*.5,z),Vector3(.245,top-bottom,.16))
	box(tar,Vector3(0,2.79,2.38),Vector3(4.41,.22,.27))
	if chapel:
		# A rusted sunburst above the nave, echoed by the bell's rim.
		var center:=Vector3(0,3.62,2.36)
		cylinder(ember,center,.48,.046,Vector3(PI/2.,0,0))
		ring(iron,center,.49,.061,Vector3(PI/2.,0,0))
		for i in 6:box(iron,center+Vector3.BACK*.045,Vector3(.051,1.,.07),0.,Vector3(0,0,i*PI/6.))
		_belfry(4.27,1.03,.73)
		# An old search notice under the eaves. The clock still reads this time.
		box(tar,Vector3(0,2.78,2.54),Vector3(2.56,.465,.08),.015)
		var notice:=Label3D.new()
		notice.text="BELLWETHER    /    FERRY MEMORIAL\nSUNK AT THE CROSSING     02:16"
		notice.font_size=40
		notice.pixel_size=.00291
		notice.modulate=Color("e0c8a6")
		notice.outline_size=0
		notice.position=Vector3(0,2.78,2.59)
		box(cord,Vector3(.55,2.856,2.6),Vector3(1.18,.009,.009),0.,Vector3(0,0,.036))
		for x:float in [.09,1.06]:
			cylinder(iron,Vector3(x,2.866,2.603),.019,.021,Vector3(PI/2.,0,0))
		notice.visibility_range_end=32.
		site.add_child(notice)
	else:
		for i in 3:
			box(tar,Vector3(.18,3.25+i*.21,2.39),Vector3(1.85,.16,.13),0.,Vector3(0,0,.08*i-.15))
		var plaque:=Label3D.new()
		plaque.text="M E R C Y    H O U S E"
		plaque.position=Vector3(0,2.79,2.53)
		plaque.pixel_size=.0036
		plaque.modulate=Color("ffe5be")
		site.add_child(plaque)
		# A figure just inside, facing out through the doorway.
		_mask(Vector3(0,1.88,-2.02),0.)
		for i in 7:
			box(tar,Vector3((i-3)*.102,.71,-2.06),Vector3(.094,1.86,.13),0.,Vector3(0,0,(i-3)*.046))

func _belfry(base:float,z:float,span:float):
	var top:=base+2.45*span
	for s:float in [-1.,1.]:
		for t:float in [-1.,1.]:
			var depth:=z+t*span*.69
			if base==0.:_post(s*span,depth,top,.31)
			else:box(timber,Vector3(s*span,(top+base)*.5-.32,depth),Vector3(.17,top-base+.71,.17))
			box(tar,Vector3(s*span*.72,top-.62,depth),Vector3(.14,1.37,.17),0.,Vector3(0.,0.,-s*.67))
		box(timber,Vector3(0,top,z+s*span*.69),Vector3(span*2.5,.23,.32))
		box(tar,Vector3(s*span*.61,top+span*.56,z),Vector3(span*1.89,.18,span*2.13),0.,Vector3(0.,0.,-s*.82))
	box(tar,Vector3(0,top+.07,z),Vector3(.25,.21,span*2.))
	box(iron,Vector3(0,top+span*1.41,z),Vector3(.08,1.4,.08),0.,Vector3(0,0,-.16))
	box(iron,Vector3(.04,top+span*1.59,z),Vector3(.75,.071,.071),0.,Vector3(0,0,-.16))
	var bell:=preload("res://scripts/fabrication.gd").new()
	bell.cylinder(iron,Vector3(0,-.23,0),.044,.55)
	for i in 8:
		bell.cylinder(brass,Vector3(0,-.42-i*.083,0),.24+.0048*i*i,.095)
	bell.ring(brass,Vector3(0,-1.061,0),.49,.042,Vector3.ZERO)
	bell.cylinder(iron,Vector3(0,-1.18,0),.076,.25)
	var pivot:=bell.finish(site,"Bell")
	pivot.scale=Vector3.ONE*minf(span,1.32)
	pivot.position=Vector3(0,top,z)

func _mask(p:Vector3,yaw:float):
	var dir:=Basis(Vector3.UP,yaw)
	box(bone,p,Vector3(.37,.55,.16),.069,Vector3(0,yaw,0))
	for s:float in [-1.,1.]:
		box(iron,p+dir*Vector3(s*.09,.045,.073),Vector3(.12,.082,.048),.016,Vector3(0,yaw,.25*s))
		box(ember,p+dir*Vector3(s*.09,.045,.104),Vector3(.047,.025,.018),0.,Vector3(0,yaw,0))
		box(bone,p+dir*Vector3(s*.18,.37,0),Vector3(.066,.41,.076),.01,Vector3(0,yaw,-.44*s))
	box(iron,p+dir*Vector3(0,-.13,.083),Vector3(.089,.18,.031),.012,Vector3(0,yaw,0))

func _circle():
	# The missing post faces the road. Each face looks inward over a hide drum.
	for i in range(1,10):
		var a:=i*TAU/10.
		var x:=2.68*sin(a)
		var z:=2.68*cos(a)
		var h:=2.45+.51*cos(a*3.)
		_post(x,z,h)
		box(tar,Vector3(x,h-.68,z),Vector3(1.17,.105,.14),0.,Vector3(0,a,.14*cos(i)))
		var face:=Vector3(x,h-.19,z)-Vector3(sin(a),0,cos(a))*.16
		_mask(face,a+PI)
		for turn:float in [-.08,.08]:
			var tie:=face+Basis(Vector3.UP,a+PI)*Vector3(0,.045,.124)
			box(cord,tie,Vector3(.44,.018,.012),0.,Vector3(0.,a+PI,turn))
		if i%2:continue
		var p:=Vector3(.68*x,0,.68*z)
		p.y=land.height(_ground(p.x,p.z))-site.global_position.y
		cylinder(timber,p+Vector3.UP*.28,.28,.69)
		cylinder(bone,p+Vector3.UP*.64,.297,.037)
		for y:float in [.11,.56]:ring(brass,p+Vector3.UP*y,.285,.026,Vector3.ZERO)
		land.obstacle(_ground(p.x,p.z),.3,site.global_position.y+p.y+.67)

func _gate():
	for s:float in [-1.,1.]:
		_post(s*1.96,0,4.64,.33)
		box(tar,Vector3(s*1.46,3.1,0),Vector3(.24,1.55,.23),0.,Vector3(0,0,-s*.76))
	for y:float in [3.68,4.31]:
		box(timber,Vector3(0,y,0),Vector3(5.2,.25,.34),.015,Vector3(0,0,.041))
	for i in 5:
		var x:=(i-2)*.61
		var drop:=.49+.36*sin(i*1.77)
		cylinder(iron,Vector3(x,3.64-drop*.5,0),.018,drop+.17,Vector3.ZERO,8)
		_mask(Vector3(x,3.53-drop,0.),.14*sin(i))
