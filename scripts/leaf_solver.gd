extends Node3D

# The CPU integrates wind response and selects branch groups. The GPU bends
# each leaf around its petiole. There are no physics bodies or nodes per leaf.
const Shoot=preload("res://scripts/shoot.gd")
const FULL_RANGE:=5.8
const ECONOMY_RANGE:=4.55
const STEP:=.38
const TURN:=.996 # about five degrees
const BROAD_LEVELS:=3
const FIR_BATCH:=2*BROAD_LEVELS # two variants per level, then two needle shapes
const CHUNK:=20
var cells:={}
var meshes:Array[MultiMesh]=[]
var active:Array=[]
var native_shoots:RefCounted
var last:=Vector3.INF
var direction:=Vector3.ZERO
var radius:=0.
var elapsed:=0.
var response:=Vector4.ZERO
var velocity:=Vector4.ZERO
var triangles:=0
var refresh_usec:=0
var last_size:=Vector2.ZERO
var last_fov:=0.
var near_foliage:=false
var arm_start:=Vector3.INF
var arm_end:=Vector3.INF
var arm_stop:=0.

class Branches:
	var pose:Transform3D
	var batch:Dictionary
	var group:int
	var tint:Color
	var reach:float
	var scale:float

func _ready():
	for i in FIR_BATCH+2:
		var pool:=MultiMesh.new()
		pool.transform_format=MultiMesh.TRANSFORM_3D
		pool.use_colors=true
		pool.use_custom_data=true
		var broad:=i<FIR_BATCH
		var level:=i/2 if broad else 0
		pool.mesh=Shoot.new().make(broad,i%2,level)
		var instance:=MultiMeshInstance3D.new()
		instance.multimesh=pool
		instance.extra_cull_margin=2.
		# Stable crown shadows continue outside the camera's viewing cone.
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)
		meshes.append(pool)
		active.append([])

func _process(dt:float):
	# Four damped oscillators, from the slow stem to the lighter leaf tips.
	# Substeps bound the integration error during frame hitches.
	var left:=minf(.1,dt)
	var omega:=Vector4(3.7,5.1,9.6,13.1)
	while left>.000001:
		var h:=minf(left,1./90.)
		left-=h
		elapsed+=h
		var t:=elapsed
		var gust:=sin(t*1.31)+.39*sin(t*2.11)
		var force:=Vector4(gust,cos(t*1.69),sin(t*5.8)+.43*gust,cos(t*8.17)+sin(t*3.1)*.36)
		velocity+=h*omega*((force-response)*omega-velocity*Vector4(1.55,1.32,.92,.74))
		response+=velocity*h
	RenderingServer.global_shader_parameter_set("leaf_motion",response)

static func prepare_tree(tree:Dictionary):
	# One compact bounding sphere per run of adjacent shoots, shared across
	# all instances of this shape. Never scan every leaf while driving.
	if not tree.has("clusters"):
		var bounds:=[]
		for j in range(0,tree.origins.size(),CHUNK):
			var end:=mini(j+CHUNK,tree.origins.size())
			var box:=AABB(tree.origins[j],Vector3.ZERO)
			var widest:=0.
			for i in range(j,end):
				var spec:Array=tree.shoots[i]
				var length:float=spec[0].basis.y.length()*.86+spec[1].length()
				widest=maxf(widest,length)
				box=box.expand(tree.origins[i])
				spec.append(length)
			bounds.append([box.get_center(),box.size.length()*.5+widest,j,end])
		tree.clusters=bounds

func index_forms(trees:Dictionary):
	const BUFFER=&"AlderShootBuffer"
	if not ClassDB.class_exists(BUFFER):return
	var buffer=ClassDB.instantiate(BUFFER)
	for forms:Array in trees.values():
		for tree:Dictionary in forms:
			if tree.shoots.is_empty():continue
			tree.slot=buffer.add_form(tree.origins,tree.shoots,tree.clusters)
			if tree.slot<0:return
	native_shoots=buffer

func include_tree(pose:Transform3D,tree:Dictionary,tint:Color):
	if tree.shoots.is_empty():return
	if not tree.has("clusters"):prepare_tree(tree)
	var tile:=Vector2i((Vector2(pose.origin.x,pose.origin.z)/26.).floor())
	var group:Array=cells.get_or_add(tile,[])
	var b:=Branches.new()
	b.pose=pose
	b.group=0 if tree.broad else FIR_BATCH
	b.batch=tree
	b.tint=tint
	var scale:=pose.basis.get_scale()
	b.scale=maxf(scale.x,scale.y)
	b.reach=scale.x*8.7
	group.append(b)

# Only woody branches shorten the chase arm. Solve in tree-local space.
func clearance(pivot:Vector3,back:Vector3,reach:float)->float:
	var cell:=Vector2i((Vector2(pivot.x,pivot.z)/26.).floor())
	var eye:=pivot+back*reach
	if arm_start==pivot and arm_end==eye:return arm_stop
	arm_start=pivot
	arm_end=eye
	var result:=reach
	for x in range(cell.x-1,cell.x+2):
		for z in range(cell.y-1,cell.y+2):
			for b:Branches in cells.get(Vector2i(x,z),[]):
				var rel:=b.pose.origin-pivot
				var along:=clampf(rel.x*back.x+rel.z*back.z,0.,reach)
				var gap:=Vector2(rel.x-back.x*along,rel.z-back.z*along)
				if gap.length()>b.reach*.71+.9:continue
				var inv:=b.pose.affine_inverse()
				var a:=inv*pivot
				var end:=inv*eye
				var limits:PackedVector3Array=b.batch.limbs
				var band:=.59/b.scale
				for j in range(0,limits.size(),2):
					var one:=limits[j]
					var two:=limits[j+1]
					if minf(one.y,two.y)>maxf(a.y,end.y)+band:continue
					var pair:=Geometry3D.get_closest_points_between_segments(a,end,one,two)
					var separation:=pair[0].distance_to(pair[1])
					if separation>=band:continue
					var hit:=pivot.distance_to(b.pose*pair[0])
					if hit>2.4:
						var target:=maxf(2.72,hit-.81)
						result=minf(result,lerpf(target,reach,smoothstep(.57*band,band,separation)))
	arm_stop=result
	return result

func park():
	# Keep allocations across entry / exit but skip all shoot selection,
	# wind integration and drawing until the player gets back out.
	set_process(false)
	radius=0.
	last=Vector3.INF
	near_foliage=false
	triangles=0
	for pool in meshes:pool.visible_instance_count=0
	RenderingServer.global_shader_parameter_set("leaf_range",0.)

func focus(camera:Camera3D,economy:bool):
	if not is_processing():set_process(true)
	var limit:=ECONOMY_RANGE if economy else FULL_RANGE
	var eye:=camera.global_position
	var facing:=-camera.global_basis.z
	var size:=camera.get_viewport().get_visible_rect().size
	if radius==limit and size==last_size and absf(camera.fov-last_fov)<.7:
		if eye.distance_squared_to(last)<STEP*STEP and facing.dot(direction)>TURN:return
	last_size=size
	last_fov=camera.fov
	near_foliage=false
	var started:=Time.get_ticks_usec()
	if radius!=limit:
		radius=limit
		RenderingServer.global_shader_parameter_set("leaf_range",radius)
	last=eye
	direction=facing
	var half_angle:=deg_to_rad(camera.fov*.5)
	# Padding covers motion until the next solve, including a scroll or orbit.
	var fy:=tan(half_angle+.106)
	var fx:=tan(atan(tan(half_angle)*size.x/maxf(1.,size.y))+.106)
	var sx:=sqrt(1.+fx*fx)
	var sy:=sqrt(1.+fy*fy)
	var view:=camera.global_basis.transposed()
	if native_shoots:native_shoots.begin_view(radius,STEP,fx,fy,economy)
	else:
		for list:Array in active:list.clear()
	var cell:=Vector2i((Vector2(eye.x,eye.z)/26.).floor())
	for x in range(cell.x-1,cell.x+2):
		for z in range(cell.y-1,cell.y+2):
			for b:Branches in cells.get(Vector2i(x,z),[]):
				var delta:=b.pose.origin-eye
				var reach:=radius+STEP+b.reach
				if delta.x*delta.x+delta.z*delta.z>reach*reach:continue
				var from_tree:=Transform3D(view*b.pose.basis,view*delta)
				if native_shoots:
					native_shoots.include_form(b.batch.slot,from_tree,b.pose,b.scale,b.tint,b.group)
					continue
				var origins:PackedVector3Array=b.batch.origins
				var forms:Array=b.batch.shoots
				for run:Array in b.batch.clusters:
					var center:Vector3=from_tree*run[0]
					var r:float=run[1]*b.scale+STEP
					if center.length_squared()>(radius+r)*(radius+r):continue
					if center.z>r or absf(center.x)+center.z*fx>sx*r or absf(center.y)+center.z*fy>sy*r:continue
					for i in range(run[2],run[3]):
						var p:=from_tree*origins[i]
						var spec:Array=forms[i]
						var extent:float=spec[3]*b.scale+STEP
						if p.length_squared()>(radius+extent)*(radius+extent):continue
						if p.z>extent or absf(p.x)+p.z*fx>sx*extent or absf(p.y)+p.z*fy>sy*extent:continue
						var d:=p.length()-extent*.69
						if d<3.8:near_foliage=true
						var level:=0 if d<1.54 else (1 if d<3.12 else 2)
						if economy:level=0 if d<1.12 else (1 if d<2.29 else 2)
						# A single, stable needle pattern fades in on the GPU.
						# Broadleaf tessellation can still reduce with distance.
						var batch:=(FIR_BATCH if b.group==FIR_BATCH else level*2)+i%2
						var dest:Array=active[batch]
						dest.append(b)
						dest.append(spec)
	triangles=0
	if native_shoots:
		near_foliage=native_shoots.near_foliage()
		_upload_buffers(native_shoots.buffers())
	else:_upload_script()
	refresh_usec=Time.get_ticks_usec()-started

func _upload_buffers(buffers:Array):
	# Keep the existing 128-instance allocation steps. Godot requires a full
	# capacity buffer, including any unused instances after the visible prefix.
	for i in meshes.size():
		var data:PackedFloat32Array=buffers[i]
		var pool:=meshes[i]
		var count:=data.size()/20
		if count==0 and pool.visible_instance_count==0:continue
		if count>pool.instance_count:pool.instance_count=ceili(count/128.)*128
		if count:
			data.resize(pool.instance_count*20)
			pool.buffer=data
		pool.visible_instance_count=count
		triangles+=count*pool.mesh.surface_get_array_index_len(0)/3

func _upload_script():
	for i in meshes.size():
		var list:Array=active[i]
		var pool:=meshes[i]
		var count:=list.size()/2
		if count==0 and pool.visible_instance_count==0:continue
		if count>pool.instance_count:pool.instance_count=ceili(count/128.)*128
		for j in count:
			var b:Branches=list[2*j]
			var spec:Array=list[2*j+1]
			var tr:Transform3D=b.pose*spec[0]
			var sag:Vector3=b.pose.basis*spec[1]
			pool.set_instance_transform(j,tr)
			pool.set_instance_color(j,spec[2]*b.tint)
			pool.set_instance_custom_data(j,Color(sag.x,sag.y,sag.z,tr.origin.y-b.pose.origin.y))
		pool.visible_instance_count=count
		triangles+=count*pool.mesh.surface_get_array_index_len(0)/3
