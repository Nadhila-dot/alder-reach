extends RefCounted
# Separate cells let the existing streamer retire trackside detail without
# mutating the packed terrain cache or reopening the right of way to trees.
static func plant(forest,route):
	var rng:=RandomNumberGenerator.new()
	rng.seed=281917
	var grass:={}
	var stones:={}
	var land=forest.land
	for i in floori(route.length):
		var t:Transform3D=route.frame(i)
		if t.origin.y-land.height(Vector2(t.origin.x,t.origin.z))>.68:continue
		for side in [-1.,1.]:
			var patch:=.5+.27*sin(i*.364+side)+.23*sin(i*.91+side*3.)
			for j in int(2.+patch*10.):
				var offset:=rng.randf_range(1.59,3.32)
				var v:=t*Vector3(side*offset,0,rng.randf_range(-.67,.67))
				var p:=Vector2(v.x,v.z)
				if land.road(p)<2.5 or land.steep(p,.84) or land.height(p)<.23:continue
				var h:=rng.randf_range(.79,1.27)*(.57+.43*smoothstep(1.6,2.27,offset))
				var size:=Vector3(h,h*(.67+.49*patch),h)
				var tint:=Color(.69,.8,.74).lerp(Color(1.18,.9,.62),patch)
				add(grass,land.at(p),size,rng.randf()*TAU,tint)
			for j in 7:
				var offset:=rng.randf_range(1.24,2.07)
				var v:=t*Vector3(side*offset,0,rng.randf_range(-.54,.54))
				var base:float=land.height(Vector2(v.x,v.z))
				if v.y-base>.4:continue
				var s:=rng.randf_range(.023,.078)
				v.y=maxf(base,lerpf(v.y-.201,base-.024,smoothstep(1.21,2.15,offset)))-.15*s
				var tint:=Color("50473f").lerp(Color("938773"),rng.randf()).srgb_to_linear()
				add(stones,v,Vector3(1.,.69,.77)*s,rng.randf()*TAU,tint)
	for cell in grass:forest._register("grass",cell,grass[cell])
	for cell in stones:forest._register("scree",cell,stones[cell])

static func add(cells:Dictionary,v:Vector3,scale:Vector3,yaw:float,tint:Color):
	var tile:=Vector2i(floori(v.x/26.),floori(v.z/26.))
	var list:Array=cells.get_or_add(tile,[])
	list.append(Transform3D(Basis(Vector3.UP,yaw).scaled_local(scale),v))
	list.append(tint)
