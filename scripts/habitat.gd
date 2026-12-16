extends RefCounted
# Original Blender collection. Distances are the end of each plant's own
# fade on foot / in the car. A district stays alive beyond its last root.
const Land=preload("res://scripts/land.gd")
const REACH:={
	"Ladyfern":Vector2(29,22),"Crozier":Vector2(23,17),
	"Mahonia":Vector2(42,31),"Holly":Vector2(32,22),
	"Fireweed":Vector2(36,28),"Blueflag":Vector2(31,24),"Reedmace":Vector2(43,34),
	"Windthrow":Vector2(99,99),"Cedar":Vector2(117,117)
}
const ROCKS=["Shale","Schist"]
const TIMBER=["Windthrow","Cedar"]
const WIDTH:=16.
var random:=RandomNumberGenerator.new()
var land:Land
var forest
var colonies:={}
var grove:=FastNoiseLite.new()

func plant(world):
	forest=world
	land=world.land
	random.seed=74745
	grove.seed=81125
	grove.frequency=.066
	var study:=preload("res://assets/habitat/woodland.glb").instantiate()
	for part:MeshInstance3D in study.find_children("*","MeshInstance3D",true,false):
		var kind:=String(part.name)
		var mat:=ShaderMaterial.new()
		if kind in ROCKS:
			mat.shader=preload("res://shaders/ledge.gdshader")
			mat.set_shader_parameter("stone",preload("res://assets/surface/rock_face_03_Diffuse.jpg"))
			mat.set_shader_parameter("fractures",preload("res://assets/surface/rock_face_03_nor_gl.jpg"))
			part.mesh.surface_set_material(0,mat)
			forest.models[kind]=part.mesh
			continue
		mat.shader=preload("res://shaders/habitat.gdshader")
		mat.set_shader_parameter("reach",REACH[kind])
		mat.set_shader_parameter("timber",kind in TIMBER)
		mat.set_shader_parameter("fallen",kind=="Windthrow")
		if kind in TIMBER:
			mat.set_shader_parameter("bark",preload("res://assets/surface/pine_bark_Diffuse.jpg"))
			mat.set_shader_parameter("relief",preload("res://assets/surface/pine_bark_nor_gl.jpg"))
		var mesh:Mesh=part.mesh
		mesh.surface_set_material(0,mat)
		forest.models[kind]=mesh
	study.free()
	# Fallen cedar and the broken snags are sparse landmarks. Select only
	# supported sites off the road. Their lee side shelters new fronds.
	for i in 1230:
		var p:=Vector2(random.randf_range(-181.,174.),random.randf_range(-163.,154.))
		if land.road(p)>28. or land.sample(land.canopy,p)<.36:continue
		if grove.get_noise_2dv(p)<.03 or land.height(p)<.66:continue
		_deadwood(p,i%3!=0)
	# Moisture travels up the ravine, while large trees create pockets of
	# deep shade outside it. Keep bare ground between the colonies.
	for kind:String in forest.trees:
		for group:Array in forest.groups.get(kind,{}).values():
			for i in range(0,group.size(),2):
				var t:Transform3D=group[i]
				var p:=Vector2(t.origin.x,t.origin.z)
				if t.basis.y.length()<.65 or land.road(p)>40.:continue
				var wet:=1.-smoothstep(.8,6.,t.origin.y)
				var cover:=grove.get_noise_2dv(p)
				if cover+wet*.37<-.19 or random.randf()>.6:continue
				var dir:=Vector2.from_angle(random.randf()*TAU)
				var center:=p+dir*random.randf_range(.63,1.63)
				if cover>.12:_colony(center,"Mahonia","Holly",random.randi_range(2,4),.93)
				else:_colony(center,"Ladyfern","Crozier",random.randi_range(2,5),1.38)
	for i in 8100:
		var p:=Vector2(random.randf_range(-179.,149.),random.randf_range(-154.,155.))
		var h:=land.height(p)
		if h<.08:continue
		var cover:=grove.get_noise_2dv(p)
		var edge:=land.road(p)
		if h<.94 and cover>-.24:
			_colony(p,"Reedmace","Blueflag",5,1.17)
		elif edge>3.1 and edge<9.2 and cover>.15 and land.sample(land.canopy,p)<.56:
			_colony(p,"Fireweed","Fireweed",random.randi_range(3,6),1.03)
		elif edge>3.6 and edge<24. and cover<-.23:
			_colony(p,"Holly","Ladyfern",3,1.12)
	_outcrops()
	forest=null

# Strike follows the contour of the bank, with the deepest edge buried
# uphill. Reject shelves whose ends would stick out over a drop.
func _outcrops():
	var surfaces:={}
	for kind in ROCKS:surfaces[kind]=forest.models[kind].generate_triangle_mesh()
	var seams:=[]
	random.seed=839300
	for i in 6500:
		var p:=Vector2(random.randf_range(-165.,133.),random.randf_range(-110.,147.))
		var d:=land.road(p)
		if d<6.6 or d>43. or land.height(p)<.78:continue
		var slope:=Vector2(land.height(p+Vector2.RIGHT)-land.height(p+Vector2.LEFT),land.height(p+Vector2.DOWN)-land.height(p+Vector2.UP))*.5
		var grade:=slope.length()
		if grade<.435 or grade>1.23:continue
		var strike:=slope.normalized().orthogonal()
		var s:=random.randf_range(.74,1.33)
		var kind:="Schist" if grade>.62 else "Shale"
		var supported:=true
		var base:=land.height(p)
		for j in range(-3,4):
			var q:=p+strike*(j*.79*s)
			if land.railway and land.railway.clear_radius(q.x,q.y)<3.35:
				supported=false
				break
			if absf(land.height(q)-base)>.57*s or not land.clear(q,.85,base-.4) or land.road(q)<4.3:
				supported=false
				break
		if not supported:continue
		for prev:Vector2 in seams:
			if p.distance_squared_to(prev)<44.:supported=false;break
		if not supported:continue
		seams.append(p)
		var yaw:=atan2(-slope.x,-slope.y)
		var pose:=Transform3D(Basis(Vector3.UP,yaw).scaled_local(Vector3.ONE*s),land.at(p)-Vector3.UP*.078*s)
		var box:AABB=forest.models[kind].get_aabb()
		forest.soil.add_crag(pose,box,surfaces[kind])
		forest.soil.footprint(pose,box,true)
		var batch:Array=forest.groups.get_or_add(kind,{}).get_or_add(Vector2i((p/40.).floor()),[])
		batch.append(pose)
		var value:=random.randf_range(.75,1.04)
		batch.append(Color(value,value,value,1.))
		for j in range(-2,3):
			land.obstacle(p+strike*j*s,.86*s,base+(.96 if kind=="Schist" else .57)*s)
		_colony(p-slope.normalized()*1.92*s,"Holly","Ladyfern",4,1.2)

func _deadwood(p:Vector2,fallen:bool):
	if land.road(p)<5.6 or land.steep(p,.39) or not forest.soil.allows(land.at(p)):return
	var s:=random.randf_range(.76,1.21)
	var half:=1.62*s if fallen else .48*s
	var angle:=random.randf()*TAU
	var axis:=Vector2.from_angle(-angle)
	var a:=land.height(p-axis*half)
	var b:=land.height(p+axis*half)
	if absf(b-a)>half*.42:return
	for i in 7:
		var t:=i/6.
		var q:=p+axis*half*(t*2.-1.)
		var h:=land.height(q)
		if land.railway and land.railway.clear_radius(q.x,q.y)<3.35:return
		if absf(h-lerpf(a,b,t))>.13*s or not land.clear(q,.51,h-.2) or not forest.soil.allows(land.at(q)):return
	var basis:=Basis(Vector3.UP,angle)
	if fallen:basis=basis.rotated(basis.z,atan2(b-a,half*2.))
	var pose:=Transform3D(basis.scaled_local(Vector3.ONE*s),Vector3(p.x,(a+b)*.5,p.y))
	var kind:="Windthrow" if fallen else "Cedar"
	var batch:Array=forest.groups.get_or_add(kind,{}).get_or_add(Vector2i((p/36.).floor()),[])
	batch.append(pose)
	batch.append(Color.WHITE)
	for i in range(-3,4) if fallen else [0]:
		var q:Vector2=p+axis*(float(i)/3.)*half
		land.obstacle(q,.32*s,land.height(q)+(.48 if fallen else 1.82)*s)
	forest.soil.footprint(pose,AABB(Vector3(-1.66,-.18,-.28),Vector3(3.34,.58,.56)) if fallen else AABB(Vector3(-.39,-.2,-.39),Vector3(.78,1.9,.78)),true)
	_colony(p+axis.orthogonal()*1.06,"Ladyfern","Crozier",5,1.16)

func _colony(center:Vector2,first:String,other:String,count:int,radius:float):
	var phase:=random.randf()*TAU
	var age:=random.randf_range(.77,1.23)
	for j in count:
		var p:=center+Vector2.from_angle(phase+j*2.4)*radius*sqrt(float(j)/count)
		var h:=land.height(p)
		var kind:=first if j==0 or j%3==2 else other
		if kind in ["Reedmace","Blueflag"]:
			if h<.035 or h>1.05:continue
			if h<.22:kind="Reedmace"
		elif h<.31:continue
		if land.road(p)<2.94 or land.steep(p,.6) or not forest.soil.allows(land.at(p)):continue
		var key:=Vector2i((p/.65).floor())
		if colonies.has(key):continue
		colonies[key]=true
		var s:=age*(1.12 if j==0 else random.randf_range(.58,1.))
		var yaw:=random.randf()*TAU
		var shade:=random.randf_range(.71,1.18)
		var tint:=Color(shade,shade*(1.08-.16*land.sample(land.canopy,p)),shade*.94,1.)
		# The lower budget keeps the lead plant and the same clearing shapes.
		# Consume the same random values, so switching profiles never moves logs.
		if forest.low_spec and j>1 and j%2==0:continue
		forest.place(kind,p,Vector3.ONE*s,yaw,-.014,tint)
