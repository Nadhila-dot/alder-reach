extends "res://scripts/fabrication.gd"
# The ground follows the terrain. +Z faces the approach and the door stays open.
const Cast=preload("res://scripts/procession.gd")
var glass:=paint("ffb054",.51,0.,1.36)
var night_glass:=paint("46626b",.41,.19,.12)
var ash:=paint("19171a",.79)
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
		"Belfry":
			_belfry(0.,0.,1.5)
			_chimes(3.1,1.52,1.17)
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
		for i in (17 if chapel else 0):
			if i in [2,3] and side<0.:continue
			box(tar,Vector3(side*1.15,3.86,-2.56+i*.32),Vector3(2.87,.133,.33),0.,Vector3(0.,0.,-side*(.614+.008*sin(i))))
		if chapel:box(timber,Vector3(side*1.12,3.82,2.73),Vector3(2.93,.22,.18),.012,Vector3(0.,0.,-side*.614))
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
		for i in 13:
			var angle:=TAU*i/13.
			var offset:=Vector3(sin(angle),cos(angle),0)
			ring(brass,center+offset*.59+Vector3.BACK*.07,.117,.017,Vector3(PI/2.,0,0))
		for s:float in [-1.,1.]:
			for h in 5:
				box(tar,Vector3(s*(2.29-.063*h),.29+h*.44,2.21),Vector3(.44-h*.047,.447,.68))
			_spire(2.01*s,3.1,2.24,.215,1.41)
			_lancet(s*1.435,1.96,2.49,.7,true)
		_chimes(2.62,1.95,2.73)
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
		_orphanage()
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
	var idol:=Cast.mount(site,"WardenHead",p,yaw+PI)
	idol.scale=Vector3(.85,.94,.86)
	idol.visibility_range_end=40.
	var dir:=Basis(Vector3.UP,yaw)
	ring(brass,p+dir*Vector3(0,.045,-.041),.406,.024,Vector3(PI/2.,yaw,0))

func _chimes(y:float,span:float,z:float):
	for i in 15:
		var x:=(i-7)*span/7.
		if absf(x)<.87:continue
		var h:=.24+.32*absf(sin(8.9*x))
		cylinder(cord,Vector3(x,y-h*.5,z),.008,h,Vector3.ZERO,6)
		cylinder(brass,Vector3(x,y-h-.065,z),.038,.14,Vector3.ZERO,8)
		cylinder(bone,Vector3(x,y-h-.177,z),.009,.089,Vector3.ZERO,6)

func _spire(x:float,y:float,z:float,w:float,h:float):
	var roof:=CylinderMesh.new()
	roof.radial_segments=8
	roof.rings=0
	roof.top_radius=.008
	roof.bottom_radius=w
	roof.height=h
	add(roof,ash,Vector3(x,y+h*.5,z),Vector3.ZERO)
	cylinder(brass,Vector3(x,y+h,z),.024,.49,Vector3.ZERO,8)
	ring(brass,Vector3(x,y+h+.13,z),.071,.012,Vector3(PI/2.,0,0))

func _lancet(x:float,y:float,z:float,w:float,lit:bool):
	var p:=Vector3(x,y,z)
	box(ash,p,Vector3(w+.14,1.71,.105))
	box(glass if lit else night_glass,p+Vector3.BACK*.066,Vector3(w,1.51,.041))
	for k in 3:
		box(tar,p+Vector3(0,-.37+.39*k,.113),Vector3(w,.051,.073))
	for s:float in [-1.,1.]:
		box(tar,p+Vector3(w*s*.163,0,.101),Vector3(.052,1.52,.064))
		box(iron,p+Vector3(w*s*.475,.64,.121),Vector3(.17,.77,.065),0.,Vector3(0,0,s*.59))
		box(timber,p+Vector3(w*s*.29,.925,.14),Vector3(.083,.873,.09),0.,Vector3(0,0,s*.82))
		box(iron,p+Vector3(w*s*.57,.01,.092),Vector3(.104,1.78,.14))
	box(timber,p+Vector3(0,-.846,.145),Vector3(w+.32,.124,.26))
	if not lit:
		for j in 2:
			box(tar,p+Vector3(0,.27*j-.3,.19+j*.066),Vector3(w+.24,.207,.055),0.,Vector3(0,0,.15-.51*j))

func _orphanage():
	# One surviving dormitory, a burned-out ward, and the clock above the porch.
	# The side walls end at the old approach, keeping the path to the door open.
	for side:float in [-1.,1.]:
		var x:=side*3.57
		var ridge:=5.12 if side<0. else 5.73
		var front:=1.61 if side<0. else 1.9
		var half:=1.54
		_wall(Vector2(side*2.,front),Vector2(side*5.12,front))
		_wall(Vector2(side*5.12,front),Vector2(side*5.12,-2.08))
		_wall(Vector2(side*5.12,-2.08),Vector2(side*2.,-2.08))
		box(tar,Vector3(x,(ridge-2.4)/2.,(front-2.1)*.5),Vector3(3.076,ridge+2.38,front+2.1))
		for j in 18:
			var dx:=(j-8.5)*.17
			var h:=ridge+(half-absf(dx))*1.11
			box(timber if j%4 else tar,Vector3(x+dx,(h-1.54)*.5,front),Vector3(.165,h+1.54,.088))
		for j in 14:
			var z:=-2.09+j*.319
			for s:float in [-1.,1.]:
				if side<0. and j in [4,5,7] and s<0.:continue
				box(tar if j%3 else ash,Vector3(x+s*.811,ridge+.8,z),Vector3(2.55,.125,.336),0.,Vector3(.006*sin(j),0,-s*.839))
		for s:float in [-1.,1.]:
			box(iron,Vector3(x+s*.811,ridge+.8,front+.42),Vector3(2.61,.165,.135),0.,Vector3(0,0,-s*.839))
			box(tar,Vector3(x+s*1.45,ridge*.5,front+.1),Vector3(.133,ridge,.14))
			_lancet(x+s*.678,1.6,front+.147,.876,s==side)
			_lancet(x+s*.678,ridge-1.32,front+.147,.876,side>0.)
			_spire(x+s*1.5,ridge,front+.24,.147,.66)
		for y:float in [.46,2.74,ridge]:
			box(iron,Vector3(x,y,front+.144),Vector3(3.25,.139,.21))
		var attic:=Vector3(x,ridge+.57,front+.125)
		cylinder(ash,attic,.33,.19,Vector3(PI/2.,0,0))
		ring(brass,attic+Vector3.BACK*.11,.286,.024,Vector3(PI/2.,0,0))
		box(tar,Vector3(x+side*.64,5.,-1.),Vector3(.61,4.91,.62))
		for j in 3:box(timber,Vector3(x+side*.64,7.24+.074*j,-1.),Vector3(.73,.026,.73))
	# Existing clock remains in its scripted socket. A steep central tower surrounds it.
	box(tar,Vector3(0,4.71,0),Vector3(4.14,3.06,4.52))
	for i in 23:
		var x:=(i-11)*.179
		var h:=6.19-absf(x)*.14
		box(timber if i%4 else tar,Vector3(x,(h+3.)*.5,2.31),Vector3(.173,h-3.,.088))
	for s:float in [-1.,1.]:
		_lancet(1.289*s,4.55,2.405,.81,s>0.)
		box(tar,Vector3(.679*s,4.49,2.411),Vector3(.146,2.93,.144))
		_spire(s*1.914,6.19,2.275,.318,1.49)
	for i in 3:
		box(iron if i%2 else timber,Vector3(0,5.95+i*.149,.02),Vector3(4.38+i*.074,.142,4.82))
	_spire(0.,6.34,0.,3.12,3.07)
	_chimes(2.7,2.,2.63)

func _circle():
	for i in 5:
		ring(cord,Vector3(0,2.52+i*.114,0),2.68,.013,Vector3(.09*cos(i),0,.081*sin(i)))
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
	_chimes(4.17,2.51,.39)
	for side:float in [-1.,1.]:
		_spire(side*1.96,4.56,0.,.43,1.12)
		for j in 6:
			ring(brass,Vector3(side*1.96,1.13+j*.25,0.),.26,.02,Vector3(0.,0.,.17*sin(j)))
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
