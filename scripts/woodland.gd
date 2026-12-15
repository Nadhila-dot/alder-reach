extends RefCounted
# Baked after grading and obstacle seating. Keep the existing trails, clearings,
# vistas and creek walk open. Shade and wetness govern which plants colonise.
const Land=preload("res://scripts/land.gd")
const HERBS={
	"sorrel":["shrub_sorrel_01",1,13.],
	"clover":["shrub_sorrel_01",4,13.],
	"nettle":["nettle_plant",0,17.],
	"tuft":["grass_medium_02",0,26.],
	"rush":["grass_medium_02",2,26.]
}
var random:=RandomNumberGenerator.new()
var map:Land
var place:Callable

func plant(forest):
	map=forest.land
	place=forest.place
	random.seed=53443
	forest.rng.seed=10704
	# Break up the broad bare slope at the junction. The canopy opens
	# across the road and at the top of the saddle.
	for i in 103:
		var center:=Vector2(random.randf_range(-130.,-70.),random.randf_range(14.,67.))
		for j in random.randi_range(2,5):
			var p:=center+Vector2.from_angle(random.randf()*TAU)*random.randf_range(.3,5.4)
			var h:=map.height(p)
			if map.road(p)<4.8 or map.steep(p,.52) or not map.clear(p,2.85,h):continue
			if map.noise.get_noise_2d(p.x*.048,p.y*.048)<-.24:continue
			if j==0 and i%3==0:
				forest._aspen(p,0,random.randf_range(.69,1.18))
			else:
				var young:bool=j>1 and i%2==0
				forest._tree(p,0 if young else 2,random.randf_range(.21,.43) if young else random.randf_range(.86,1.38))
	# Recolonise cut banks with mixed-aged firs in broken bands following
	# the contour. Keep sight lines to the lake and the northern pass.
	# Leave some bright gaps between the shaded slopes.
	for i in 1680:
		var p:=Vector2(random.randf_range(-145.,-69.),random.randf_range(-48.,84.))
		var gradient:=map.height(p+Vector2.RIGHT)-map.height(p-Vector2.RIGHT)
		var scar:=absf(gradient)+absf(map.height(p+Vector2.DOWN)-map.height(p-Vector2.DOWN))
		if scar<.59 or map.steep(p,.67) or map.road(p)<5.15:continue
		var h:=map.height(p)
		if h<.6 or not map.clear(p,2.44,h):continue
		if map.noise.get_noise_2d(p.x*.071,p.y*.091)<-.18:continue
		if i%4==0:forest._aspen(p,0,random.randf_range(.51,.83))
		else:forest._tree(p,2 if i%3 else 1,random.randf_range(.69,1.31))
	# Look for moist bands above the cut where flatter patches collect
	# wash from the exposed rock. Form fringing scrub rather than a line.
	for i in 4200:
		var p:=Vector2(random.randf_range(-132.,-64.),random.randf_range(8.,78.))
		var d:=map.road(p)
		if d<2.66 or d>16. or map.steep(p,.71):continue
		var wet:=map.noise.get_noise_2d(p.x*.137,p.y*.15)
		if wet<-.19:continue
		var theta:=random.randf()*TAU
		var width:=random.randf_range(.86,1.44)
		var shade:=Color(.68,.97,.79).lerp(Color(1.1,1.05,.72),wet+.31)
		place.call("grass",p,Vector3(1.28,width,1.28),theta,-.03,shade)
		if i%2==0:place.call("meadow",p,Vector3(1.,width,1.),theta,0.,shade)
		if wet>.12 and i%5==0 and d>3.7:
			place.call("shrub_021",p,Vector3.ONE*width*.69,theta,-.061)
		elif i%3==0:
			place.call("fern_022",p,Vector3.ONE*width*1.67,theta,-.047)
	# Project each tree onto the soil. The material uses the same footprint
	# as the colonies, even on top of the old 'clearing' noise mask.
	var colonies:=[]
	for kind in ["pine0","pine1","pine2","aspen0","aspen1","aspen2","dead_tree_trunk0"]:
		for items:Array in forest.groups.get(kind,{}).values():
			for i in range(0,items.size(),2):
				var tree:Transform3D=items[i]
				var base:=Vector2(tree.origin.x,tree.origin.z)
				if absf(base.x)>202. or absf(base.y)>202.:continue
				var size:=clampf(tree.basis.x.length(),.39,1.65)
				_mulch(base,size)
				if map.road(base)>40. and random.randf()<.72:continue
				if size<.47 or random.randf()<.23:continue
				var azimuth:=random.randf()*TAU
				for j in (2 if size>.81 else 1):
					var p:=base+Vector2.from_angle(azimuth+2.62*j)*random.randf_range(.99,2.72)
					colonies.append(p)
	for point:Vector2 in colonies:
		_patch(point,true)
	# A clonal front of fern crowns spreads around obstacles and through
	# the litter. Patches remain separated by lighter grass or open duff.
	for point:Vector2 in colonies:
		if map.road(point)>38. or random.randf()>.51:continue
		var front:=Vector2.from_angle(random.randf()*TAU)
		for j in random.randi_range(3,7):
			var q:=point+front*random.randf_range(-1.6,1.6)+front.orthogonal()*random.randf_range(-.58,.58)
			if map.road(q)<2.86 or map.height(q)<.27 or map.steep(q,.68):continue
			var s:=random.randf_range(.68,1.59)
			var tint:=Color(.83,1.02,1.07).lerp(Color(1.24,1.08,.7),random.randf())
			place.call("sword" if j%3 else "lady",q,Vector3.ONE*s,random.randf()*TAU,-.032*s,tint)
	for trail in map.trails:
		for i in trail.size()-1:
			var p:Vector3=trail[i]
			var line:Vector3=trail[i+1]-p
			var across:=Vector2(line.z,-line.x).normalized()
			for side:float in [-1.,1.]:
				var root:=Vector2(p.x,p.z)+across*side*random.randf_range(2.62,4.23)
				if random.randf()>.24:_patch(root,false)

func _mulch(p:Vector2,scale:float):
	var center:=p/Land.STEP+Vector2.ONE*Land.CENTRE
	var radius:=(1.26+2.46*scale)/Land.STEP
	for y in range(ceili(center.y-radius),floori(center.y+radius)+1):
		for x in range(ceili(center.x-radius),floori(center.x+radius)+1):
			var index:=x+y*Land.N
			var fraction:=center.distance_to(Vector2(x,y))/radius
			map.humus[index]=maxf(map.humus[index],1.-smoothstep(.11,1.,fraction))

func _patch(p:Vector2,sheltered:bool):
	if Land.BRIDGE.grow(2.).has_point(p):return
	var h:=map.height(p)
	if h<.31 or map.steep(p,.59):return
	var moisture:=1.-smoothstep(.2,8.,h)
	var shade:=map.sample(map.humus,p)
	var bed:=map.noise.get_noise_2d(p.x*.19+56.,p.y*.19)
	var damp:=.53*shade+.49*moisture+.46*bed+.06
	var k:=random.randf()
	var herb:="clover" if k<.5 else "sorrel"
	if damp<.28:herb="tuft" if k<.69 else "rush"
	var count:=random.randi_range(5,10)
	var dir:=Vector2.from_angle(random.randf()*TAU)
	for j in count:
		var offset:=dir*random.randf_range(-1.08,1.08)+dir.orthogonal()*random.randf_range(-.52,.52)
		var q:=p+offset
		if map.road(q)<2.32 or map.height(q)<.23 or map.steep(q,.54):continue
		var growth:=herb
		var scale:=random.randf_range(1.26,2.6)
		if j<2 and sheltered and damp>.24:
			growth="fern_020" if j==0 else "fern_022"
			scale=random.randf_range(1.05,1.98)
		elif j==2 and k>.49 and damp>.14:
			growth="nettle"
			scale=random.randf_range(1.56,2.43)
		elif j==0 and not sheltered and damp>.33:growth="fern_022"
		var tint:=Color(.91,1.,.94).lerp(Color(1.24,.93,.6),clampf(.32+bed-.29*damp,0.,1.))
		tint*=random.randf_range(.74,1.1)
		tint.a=1.
		place.call(growth,q,Vector3.ONE*scale,random.randf()*TAU,-.009*scale,tint)

func install(models:Dictionary,compact:=false):
	var sources:={}
	for kind in HERBS:
		if compact and kind!="rush":continue
		var source:String=HERBS[kind][0]
		var parts:Array=sources.get_or_add(source,[])
		if parts.is_empty():
			var scene:Node=load("res://assets/flora/"+source+".gltf").instantiate()
			for part:MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
				parts.append(part.mesh)
			scene.free()
		var mesh:Mesh=parts[HERBS[kind][1]].duplicate()
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://shaders/woodland.gdshader")
		var base:="res://assets/flora/"+source+"_"
		for channel in ["diff","alpha","nor_gl","arm"]:
			mat.set_shader_parameter(channel,load(base+channel+"_1k.jpg"))
		mat.set_shader_parameter("height",mesh.get_aabb().end.y)
		mat.set_shader_parameter("extent",HERBS[kind][2])
		mat.set_shader_parameter("blade",source=="grass_medium_02")
		mesh.surface_set_material(0,mat)
		models[kind]=mesh
