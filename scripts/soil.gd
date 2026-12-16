extends RefCounted
# Match the terrain's inner grid. Paint once after scattering, including
# when the transforms came from a baked world.
const Land=preload("res://scripts/land.gd")
const SUBDIV=3
const SIDE=Land.HALF*2*SUBDIV
const SCALE=SUBDIV/Land.STEP
const MID=Vector2(SIDE*.5,SIDE*.5)
const STONES=["rock_moss_set_011","rock_moss_set_012","rock_moss_set_010","rock_moss_set_013","rock_moss_set_014","rock_moss_set_015"]
var crags:={}
var min_rock_height:=1.18
var mask:=Image.create(SIDE,SIDE,false,Image.FORMAT_R8)

func build(land:Land,groups:Dictionary,models:Dictionary):
	mask.fill(Color.WHITE)
	var h:=land.heights
	var beach:=Rect2((Land.SHINGLE.position/Land.STEP)+Vector2.ONE*Land.HALF,Land.SHINGLE.size/Land.STEP)
	for z in 2*Land.HALF:
		var i:=(z+Land.RINGS)*Land.N+Land.RINGS
		var on_bank:=z>=beach.position.y and z<beach.end.y
		for x in 2*Land.HALF:
			var dx:=maxf(absf(h[i+1]-h[i]),absf(h[i+Land.N+1]-h[i+Land.N]))
			var dz:=maxf(absf(h[i+Land.N]-h[i]),absf(h[i+Land.N+1]-h[i+1]))
			# Leave room for a bent blade or the edge of a wind-blown tuft.
			var shingle:=on_bank and x>=beach.position.x and x<beach.end.x
			if dx*dx+dz*dz>.55 or h[i]<(.53 if shingle else .08):
				mask.fill_rect(Rect2i(x*SUBDIV,z*SUBDIV,SUBDIV,SUBDIV).grow(2),Color.BLACK)
			i+=1
	for kind in STONES:
		var mesh:Mesh=models[kind]
		var box:=mesh.get_aabb()
		var surface:=mesh.generate_triangle_mesh()
		for batch:Array in groups.get(kind,{}).values():
			for j in range(0,batch.size(),2):
				var pose:Transform3D=batch[j]
				footprint(pose,box,true)
				add_crag(pose,box,surface)
	var bridge:=Rect2i(Vector2i(MID+Land.BRIDGE.position*SCALE),Vector2i(Land.BRIDGE.size*SCALE))
	mask.fill_rect(bridge.grow(2),Color.BLACK)

func add_crag(pose:Transform3D,box:AABB,surface:TriangleMesh):
	var bounds:=pose*box
	if bounds.size.y<min_rock_height:return
	var lo:=Vector2i((Vector2(bounds.position.x,bounds.position.z)/8.).floor())
	var hi:=Vector2i((Vector2(bounds.end.x,bounds.end.z)/8.).floor())
	var rock:=[pose.affine_inverse(),surface,bounds]
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			var bucket:Array=crags.get_or_add(Vector2i(x,z),[])
			bucket.append(rock)

func footprint(pose:Transform3D,box:AABB,rounded:=false):
	var size:=box.size*pose.basis.get_scale()
	if size.y<.21:return
	var world:=pose*box.get_center()
	var center:=MID+Vector2(world.x,world.z)*SCALE
	var half:=Vector2(size.x,size.z)*(.5*SCALE)
	# Include bend, wind and half the diagonal of a texel. Avoid bare
	# rectangular corners around the rounded shoulders of boulders.
	var axis:=Vector2(pose.basis.x.x,pose.basis.x.z).normalized()
	var margin:=.28*SCALE
	if rounded:
		var corner:=minf(half.x,half.y)*.69
		half-=Vector2.ONE*corner
		margin+=corner
	var extent:=axis.abs()*half.x+axis.orthogonal().abs()*half.y
	var lo:=(center-extent-Vector2.ONE*margin).floor().max(Vector2.ZERO)
	var hi:=(center+extent+Vector2.ONE*margin).ceil().min(Vector2.ONE*SIDE)
	for y in range(int(lo.y),int(hi.y)):
		var start:=-1
		for x in range(int(lo.x),int(hi.x)):
			var p:=Vector2(x+.5,y+.5)-center
			var gap:=(Vector2(axis.dot(p),axis.cross(p)).abs()-half).max(Vector2.ZERO)
			if gap.length_squared()<=margin*margin:
				if start<0:start=x
			elif start>=0:
				mask.fill_rect(Rect2i(start,y,x-start,1),Color.BLACK)
				start=-1
				break
		if start>=0:mask.fill_rect(Rect2i(start,y,int(hi.x)-start,1),Color.BLACK)

# Keep the walking camera out of gaps in the coarse obstacle cylinders.
# Use the original mesh in its local space, with one shared BVH per asset.
func intersects(a:Vector3,b:Vector3)->bool:
	var lo:=Vector2i((Vector2(minf(a.x,b.x),minf(a.z,b.z))/8.).floor())
	var hi:=Vector2i((Vector2(maxf(a.x,b.x),maxf(a.z,b.z))/8.).floor())
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			var bucket=crags.get(Vector2i(x,z))
			if bucket==null:continue
			for rock:Array in bucket:
				var box:AABB=rock[2]
				if box.intersects_segment(a,b)==null:continue
				var inv:Transform3D=rock[0]
				var surface:TriangleMesh=rock[1]
				if not surface.intersect_segment(inv*a,inv*b).is_empty():return true
	return false

func allows(p:Vector3)->bool:
	var at:=Vector2i(MID+Vector2(p.x,p.z)*SCALE)
	return at.x>=0 and at.y>=0 and at.x<SIDE and at.y<SIDE and mask.get_pixelv(at).r>.5

func plants(items:Array)->Array:
	var result:=[]
	for i in range(0,items.size(),2):
		if allows(items[i].origin):
			result.append(items[i])
			result.append(items[i+1])
	return result

# Downward casts use the same spatial buckets and meshes as camera occlusion.
func surface_at(p:Vector2,base:float)->float:
	var bucket=crags.get(Vector2i((p/8.).floor()))
	if bucket==null:return base
	for rock:Array in bucket:
		var bounds:AABB=rock[2]
		if bounds.end.y<=base or p.x<bounds.position.x or p.x>bounds.end.x or p.y<bounds.position.z or p.y>bounds.end.z:continue
		var inv:Transform3D=rock[0]
		var surface:TriangleMesh=rock[1]
		var a:=Vector3(p.x,bounds.end.y+.01,p.y)
		var hit:=surface.intersect_segment(inv*a,inv*Vector3(p.x,base,p.y))
		if not hit.is_empty():base=maxf(base,(inv.affine_inverse()*Vector3(hit.position)).y)
	return base
