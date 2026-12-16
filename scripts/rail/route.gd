extends RefCounted
# Rail-head centreline in world metres. Points run in the direction of forward travel.
const Land=preload("res://scripts/land.gd")
const GAUGE=.9144
const COAST=[
	Vector3(-15,4.69,178),Vector3(-6,4.53,179),Vector3(7,4.05,189),
	Vector3(23,3.54,199),Vector3(46,3.48,200),Vector3(62,4.07,188),
	Vector3(61,5.41,168),Vector3(48,6.54,146),Vector3(48,5.08,131),
	Vector3(56,5.41,115),Vector3(55,6.44,100),Vector3(43,7.15,92),
	Vector3(20,6.52,91),Vector3(1,6.31,89),Vector3(-17,7.24,93),
	Vector3(-41,8.9,98),Vector3(-62,11.43,106),Vector3(-75,12.42,120),
	Vector3(-76,10.45,141),Vector3(-66,8.66,156),Vector3(-44,7.61,170),
	Vector3(-26,5.52,177)]
var curve:=Curve3D.new()
var length:=0.
var closed:=true
var corridor:={}
var samples:=PackedVector3Array()
var area:=Rect2()

func configure(points:Array,loop:bool):
	assert(points.size()>=2)
	area=Rect2(Vector2(points[0].x,points[0].z),Vector2.ZERO)
	closed=loop
	curve.clear_points()
	curve.bake_interval=.28
	var n:=points.size()
	for i in n+int(loop):
		var p:Vector3=points[i%n]
		var prev:Vector3=points[posmod(i-1,n)] if loop or i>0 else p
		var next:Vector3=points[(i+1)%n] if loop or i<n-1 else p
		var tangent:=prev.direction_to(next)/3.
		curve.add_point(p,-tangent*p.distance_to(prev),tangent*p.distance_to(next))
	length=curve.get_baked_length()
	samples.clear()
	corridor.clear()
	for i in ceili(length)+1:
		var p:=point(i)
		samples.append(p)
		area=area.expand(Vector2(p.x,p.z))
		for x in range(roundi(p.x)-9,roundi(p.x)+10):
			for z in range(roundi(p.z)-9,roundi(p.z)+10):
				var tile:=Vector2i(x,z)
				var d:=Vector2(x,z).distance_to(Vector2(p.x,p.z))
				if d<corridor.get(tile,Vector2(INF,0)).x:corridor[tile]=Vector2(d,p.y)

func point(d:float)->Vector3:
	return curve.sample_baked(fposmod(d,length) if closed else clampf(d,0.,length),true)

func frame(d:float,span:=.35)->Transform3D:
	var f:=point(d-span).direction_to(point(d+span))
	return Transform3D(Basis.looking_at(f,Vector3.UP),point(d))

func grade(land):
	for tile:Vector2i in corridor:
		var x:=roundi(tile.x/Land.STEP)
		var z:=roundi(tile.y/Land.STEP)
		for j in range(z-1,z+2):
			for i in range(x-1,x+2):
				var v:=Vector2(i,j)*Land.STEP
				if Vector2i(v.round())!=tile:continue
				if abs(i)>=Land.CENTRE-1 or abs(j)>=Land.CENTRE-1:continue
				var k:=(j+Land.CENTRE)*Land.N+i+Land.CENTRE
				var h:float=land.heights[k]
				var offset:Vector2=corridor[tile]
				var bed:=offset.y-.28
				if h<bed-2.:continue # span low ground on timber bents
				var weight:=maxf(smoothstep(2.35,8.,offset.x),smoothstep(.72,2.,bed-h))
				land.heights[k]=lerpf(bed,h,weight)
	for bucket:Array in land.cells.values():
		for j in range(bucket.size()-1,-1,-1):
			var o:Vector4=bucket[j]
			if clear_radius(o.x,o.y)<4.+minf(o.z,2.):bucket.remove_at(j)

func clear_radius(x:float,z:float)->float:
	return corridor.get(Vector2i(roundi(x),roundi(z)),Vector2(INF,0)).x

func clear_verge(groups:Dictionary):
	var bounds:=area.grow(6.)
	for kind:String in groups:
		var batch:Dictionary=groups[kind].duplicate()
		groups[kind]=batch
		var width:=4.8 if kind.begins_with("pine") or kind.begins_with("aspen") or kind.begins_with("rock") else 3.35
		for tile in batch.keys():
			var items=batch[tile]
			var packed:=items is PackedFloat32Array
			var stride:=16 if packed else 2
			var cut:=0
			var kept
			for j in range(0,items.size(),stride):
				var x:float=items[j+3] if packed else items[j].origin.x
				var z:float=items[j+11] if packed else items[j].origin.z
				if not bounds.has_point(Vector2(x,z)):continue
				if clear_radius(x,z)>=width:continue
				if cut==0:kept=items.slice(0,j)
				else:kept.append_array(items.slice(cut,j))
				cut=j+stride
			if cut==0:continue
			kept.append_array(items.slice(cut))
			if kept.is_empty():batch.erase(tile)
			else:batch[tile]=kept

# Cached terrain vertices are shared by legacy saves. Patch a local copy only.
func update_mesh(data:Array,land)->Array:
	var vertices:PackedVector3Array=data[0].duplicate()
	var normals:PackedVector3Array=data[1].duplicate()
	for tile:Vector2i in corridor:
		var x:=roundi(tile.x/Land.STEP)
		var z:=roundi(tile.y/Land.STEP)
		for j in range(z-1,z+2):
			for i in range(x-1,x+2):
				if abs(i)>=Land.CENTRE-1 or abs(j)>=Land.CENTRE-1:continue
				var k:=(j+Land.CENTRE)*Land.N+i+Land.CENTRE
				vertices[k].y=land.heights[k]
				normals[k]=Vector3(land.heights[k-1]-land.heights[k+1],2.*Land.STEP,land.heights[k-Land.N]-land.heights[k+Land.N]).normalized()
	return [vertices,normals,data[2]]
