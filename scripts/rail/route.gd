extends RefCounted
# Rail-head centreline in world metres. Points run in the direction of forward travel.
const Land=preload("res://scripts/land.gd")
const SCALE=.62
const DRAWBAR=5.43
const FILLER=.998
const HATCH=DRAWBAR+FILLER
const GAUGE=1.59*SCALE
const RAIL_CENTRE=(GAUGE+.06)*.5
const COAST=[
	# Bellwether Quay and the southern sea bridge
	Vector3(-15,4.69,178),Vector3(-5,4.55,179),Vector3(8,4.05,190),
	Vector3(23,5.85,199),Vector3(37,7.9,195),Vector3(41,10.73,175),
	Vector3(51,9.36,155),Vector3(78,10.8,140),Vector3(104,15.4,117),
	# East ridge
	Vector3(130,15.7,99),Vector3(144,16.9,73),Vector3(141,16.55,44),
	Vector3(149,14.8,16),Vector3(145,15.5,-12),Vector3(132,15.4,-37),
	Vector3(126,16.3,-68),Vector3(118,16.4,-95),Vector3(98,14.3,-124),
	# Northern pass across the headwaters
	Vector3(83,13.5,-152),Vector3(62,17.4,-164),Vector3(33,19.,-164),
	Vector3(0,18.9,-158),Vector3(-29,14.4,-150),Vector3(-60,9.25,-151),
	Vector3(-86,9.55,-138),Vector3(-107,14.8,-119),Vector3(-136,21.85,-100),
	# West coast and the wooded descent into the quay
	Vector3(-164,22.86,-89),Vector3(-177,22.4,-66),Vector3(-174,22.86,-36),
	Vector3(-176,22.75,-6),Vector3(-170,22.35,21),Vector3(-161,22.41,44),
	Vector3(-142,24.,67),Vector3(-117,24.95,83),Vector3(-100,21.75,106),
	Vector3(-90,16.58,132),Vector3(-74,11.6,153),Vector3(-49,8.,169),
	Vector3(-29,5.6,177)]
var curve:=Curve3D.new()
var length:=0.
var closed:=true
var corridor:={}
var samples:=PackedVector3Array()
var area:=Rect2()

# The game uses height queries for tyres and footsteps. Cache the exact chords
# used to build the rails and the trestle flags once, after terrain grading.
var ties:=PackedVector3Array()
var trestle:=PackedByteArray()
var spacing:=0.
func joint_spacing()->float:
	return length/maxi(1,roundi(length/11.8))

func prepare_track(land):
	var count:=ceili(length/.64)
	spacing=length/count
	ties.resize(count+1)
	trestle.resize(count)
	for i in count+1:
		var p:=point(i*spacing)
		ties[i]=p
		if i<count:trestle[i]=int(p.y-land.height(Vector2(p.x,p.z))>.68)

# Horizontal distance to centre, rail head height, bridge flag.
func section(p:Vector2,boot:=false)->Vector3:
	var cell:Vector2=corridor.get(Vector2i(p.round()),Vector2(INF,0))
	if cell.x>3.6 or ties.is_empty():return Vector3(INF,-INF,0)
	var nearest:=roundi(cell.y/spacing)
	var best:=Vector3(INF,-INF,0)
	var tie:=0
	for j in range(nearest-3,nearest+3):
		if not closed and (j<0 or j>=trestle.size()):continue
		var i:=posmod(j,trestle.size())
		var a:=ties[i]
		var b:=ties[i+1]
		var axis:=Vector2(b.x-a.x,b.z-a.z)
		var delta:=p-Vector2(a.x,a.z)
		var f:=clampf(delta.dot(axis)/axis.length_squared(),0.,1.)
		var gap:=(delta-axis*f).length()
		if gap<best.x:
			best=Vector3(gap,lerpf(a.y,b.y,f),trestle[i])
			if boot:tie=i+int(f>.5)
	if boot and best.x<=1.74 and best.z==0.:
		best.y+=tread_offset(p,best.x,tie)
	return best

# Visual sole contact only. Keep continuous collision for the camera,
# vehicle and root. Trestles retain their safe continuous walkway.
func tread_offset(p:Vector2,gap:float,i:int)->float:
	if absf(gap-RAIL_CENTRE)<.034:return 0.
	if closed:i%=trestle.size()
	var a:=ties[i]
	var b:=ties[i+1] if i<trestle.size() else 2.*a-ties[i-1]
	var prev:=ties[i-1] if i>0 else (ties[trestle.size()-1] if closed else a)
	var axis:=Vector2(b.x-prev.x,b.z-prev.z).normalized()
	var delta:=p-Vector2(a.x,a.z)
	var side:=axis.cross(delta)
	var along:=delta.dot(axis)
	# Match the sleeper layout in permanent_way and the crown of the bed
	# in track_mesh. Allow the bevel under the tread, but not the tie gap.
	var skew:=.014*sin(i*3.5)
	var depth:=along*cos(skew)-side*sin(skew)
	var width:=side*cos(skew)+along*sin(skew)-.032*sin(i*8.1)
	if absf(depth)<.108*(1.+.077*sin(i*11.7)) and absf(width)<1.31*(1.+.023*cos(i*1.71)):
		return -.1015 if absf(gap-RAIL_CENTRE)<.068 else -.1115
	return -.173-.021*smoothstep(.86,1.45,gap)+.009*sin(a.x*1.79+a.z*1.23+side*5.2)-.096*smoothstep(1.5,1.74,gap)

func surface(p:Vector2,base:float,boot:=false)->float:
	var s:=section(p,boot)
	if s.x>1.74:return base
	if boot and s.z==0.:return maxf(base,s.y)
	# A continuous sleeper envelope prevents feet dropping into tie gaps.
	var bed:=-.112 if s.x<1.34 or s.z>0. else -.227
	if s.z==0.:bed=lerpf(bed,-.29,smoothstep(1.34,1.56,s.x))
	var rail:=1.-smoothstep(.06,.235,absf(s.x-RAIL_CENTRE))
	return maxf(base,s.y+lerpf(bed,.002,rail))

func fence(p:Vector2,radius:float)->bool:
	var s:=section(p)
	return s.z>0. and absf(s.x-1.71)<radius+.056

# Signed curvature from equal arc lengths keeps the body lean continuous at
# spline knots and the loop seam. The wheel and drawbar frames stay unbanked.
func curvature(d:float)->float:
	var a:=point(d-2.6)
	var b:=point(d)
	var c:=point(d+2.6)
	return Vector2(b.x-a.x,b.z-a.z).angle_to(Vector2(c.x-b.x,c.z-b.z))/2.6

func configure(points:Array,loop:bool):
	assert(points.size()>=2)
	area=Rect2(Vector2(points[0].x,points[0].z),Vector2.ZERO)
	closed=loop
	curve.clear_points()
	ties.clear()
	trestle.clear()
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
		for x in range(roundi(p.x)-6,roundi(p.x)+7):
			for z in range(roundi(p.z)-6,roundi(p.z)+7):
				var tile:=Vector2i(x,z)
				var d:=Vector2(x,z).distance_to(Vector2(p.x,p.z))
				if d<corridor.get(tile,Vector2(INF,0)).x:corridor[tile]=Vector2(d,i)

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
				# Use the nearest metre to find the chord, then project the actual
				# vertex onto it. Rounding heights to tiles leaves steps on inclines.
				var index:=int(corridor[tile].y)
				var a:=samples[index-1] if index>0 else point(-1.)
				var b:=samples[index+1] if index+1<samples.size() else point(index+1.)
				var run:=Vector2(b.x-a.x,b.z-a.z)
				var delta:=v-Vector2(a.x,a.z)
				var t:=clampf(delta.dot(run)/maxf(.0001,run.length_squared()),0.,1.)
				var lateral:=(delta-t*run).length()
				var bed:=lerpf(a.y,b.y,t)-.28
				if h<bed-2.:continue # span low ground on timber bents
				var weight:=maxf(smoothstep(2.35,5.1,lateral),smoothstep(.72,2.,bed-h))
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
