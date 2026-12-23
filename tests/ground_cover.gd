extends SceneTree
# Independent visibility oracle for the Rust compactor, including a UV2 root
# entering range before its clump, mode changes, fast travel and prefetch.
var failed:=0
var kept:=0
var total:=0

func _initialize():
	call_deferred("run")

func check(condition:bool,message:String):
	if condition:return
	if failed<8:push_error(message)
	failed+=1

func run():
	var game=load("res://sandbox.tscn").instantiate()
	game.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(game)
	var forest=game.forest
	var native=forest.ground_cover
	if not native:
		push_error("Build the native extension first")
		quit(1)
		return
	var items:=[Transform3D(Basis(Vector3.UP,.62).scaled_local(Vector3(2,1,2)),Vector3(20.,17.,0.)),Color(.4,.5,.6,1.)]
	var src:PackedFloat32Array=native.pack_items(items)
	check(src.size()==16 and src[3]==20 and src[7]==17 and src[12]==float(Color(.4,.5,.6).r),"3D row and colour layout")
	var probe=ClassDB.instantiate(&"AlderGroundCover")
	check(probe.attach(1,src,true,Vector2(19,10),AABB(Vector3.ZERO,Vector3.ONE)),"attach meadow")
	check(probe.scan(Vector3.ZERO,false,0.,false)==PackedInt32Array([1,1]),"outermost blade must survive")
	check(probe.scan(Vector3.ZERO,true,0.,false)==PackedInt32Array([1,0]),"switch to driving")
	check(probe.scan(Vector3.ZERO,true,0.,false).is_empty(),"stationary view re-uploaded")
	check(not probe.attach(2,PackedFloat32Array([0.]),false,Vector2.ZERO,AABB()),"malformed instance accepted")
	probe.detach(1)
	check(probe.scan(Vector3.ZERO,false,0.,false).is_empty(),"freed tile still active")
	for i in 28:
		var point:=Vector2(-65.,83.6)+Vector2(.56,-.69)*i if i<16 else Vector2(-29.,177.)+Vector2(-1.1,-.4)*(i-16)
		var eye:Vector3=game.land.at(point)+Vector3.UP*1.7
		forest.configure((i%7)<4,i%6==1)
		forest.stream(eye)
		for center in forest.active:
			for patch in forest.districts[center]:
				if not patch.node or patch.fade_end.x<=0.:continue
				var n:int=patch.node.multimesh.visible_instance_count
				var source:PackedFloat32Array=patch.buffer
				var data:PackedFloat32Array=native.packed(patch.slot)
				var radius:float=patch.fade_end.y if forest.lean_profile else patch.fade_end.x
				var index:=0
				for j in range(0,source.size(),16):
					var root_pos:=Vector3(source[j+3],source[j+7],source[j+11])
					var visible:=root_pos.distance_to(eye)<radius
					if patch.kind=="meadow":
						var delta:=Vector2(root_pos.x-eye.x,root_pos.z-eye.z)
						var a:=Vector2(source[j],source[j+8])
						var b:=Vector2(source[j+2],source[j+10])
						var r:=maxf((a+b).length(),(a-b).length())*.61
						visible=delta.length()<radius+r
					var k:=index*16
					if index<n and root_pos==Vector3(data[k+3],data[k+7],data[k+11]):
						index+=1
					elif visible:check(false,"Lost "+patch.kind+" at "+str(eye))
				check(index==n,"Order or visible count changed for "+patch.kind)
				total+=source.size()/16
				kept+=n
		await process_frame
	check(kept>0 and kept<total,"No compaction")
	check(forest.clip_cover,"Rebuild the native renderer to test view clipping")
	if forest.clip_cover:
		check_view(game)
		check_terrain(game.land)
	print("Resident instances over 28 poses ",total,", submitted ",kept,", failures ",failed)
	game.queue_free()
	await process_frame
	quit(int(failed>0))

func check_view(game):
	var f=game.forest
	var cam:Camera3D=game.camera
	var clipped:=0
	var reference:=0
	var empty:Array[Plane]=[]
	for i in 16:
		var p:=Vector2(-65,83.6) if i<8 else Vector2(-29,177)
		cam.position=game.land.at(p)+Vector3.UP*1.65
		cam.rotation=Vector3(-.14,i*PI*.25,0.)
		f.configure(true,false)
		f.stream(cam.position,cam)
		while not f.pending.is_empty():f.stream(cam.position,cam)
		var selector=f.ground_cover
		var where:=cam.position
		# Compare the same cells with only the frustum test switched off.
		selector.set_view(where,empty,f.TREE_STEP)
		selector.scan(where,false,f.COVER_STEP,false)
		var originals:={}
		for patch in f.indexed_patches:
			if patch.node:originals[patch.slot]=selector.packed(patch.slot)
		selector.set_view(where,cam.get_frustum(),f.TREE_STEP)
		var changes:PackedInt32Array=selector.scan(where,false,f.COVER_STEP,false)
		for j in range(0,changes.size(),2):
			var id:=changes[j]
			var patch=f.indexed_patches[id]
			check(patch.kind not in ["Reedmace","sword"],"Clipped a shadow caster")
			var src:PackedFloat32Array=originals[id]
			var dst:PackedFloat32Array=selector.packed(id)
			var submitted:=0
			var count:=0
			for k in range(0,src.size(),16):
				# A compacted buffer is zero padded to keep the GPU allocation.
				if src[k]==0. and src[k+1]==0. and src[k+2]==0.:break
				var pos:=Vector3(src[k+3],src[k+7],src[k+11])
				count+=1
				var at:=submitted*16
				if submitted<changes[j+1] and pos==Vector3(dst[at+3],dst[at+7],dst[at+11]):
					submitted+=1
				else:
					check(not cam.is_position_in_frustum(pos),"Visible root lost for "+patch.kind)
			check(submitted==changes[j+1] and submitted<=count,"Changed cover order")
			clipped+=count-submitted
			reference+=count
		check(selector.scan(where,false,f.COVER_STEP,false).is_empty(),"Repeated upload on stationary frame")
		f.stream_dirty=true
	check(clipped>0,"Camera never rejected cover")
	print("Camera rejected ",clipped," of ",reference," distance survivors in changed cells")

func check_terrain(land):
	var solver=ClassDB.instantiate(&"AlderTerrainOcclusion")
	var data:Array=solver.surface(land.heights,land.N,land.HALF,land.STEP)
	var pts:PackedVector3Array=data[0]
	var faces:PackedInt32Array=data[1]
	var side:=roundi(sqrt(pts.size()))
	check(side*side==pts.size() and faces.size()==6*(side-1)*(side-1),"Occluder grid")
	var margin:=INF
	for z in side-1:
		for x in side-1:
			var i:=z*side+x
			var p:=pts[i]
			var k: int=(land.CENTRE+roundi(p.z/land.STEP))*land.N+land.CENTRE+roundi(p.x/land.STEP)
			for v in 9:
				for u in 9:
					var y:float
					if u+v<=8:y=(p.y*(8-u-v)+pts[i+1].y*u+pts[i+side].y*v)/8.
					else:y=(pts[i+side+1].y*(u+v-8)+pts[i+side].y*(8-u)+pts[i+1].y*(8-v))/8.
					margin=minf(margin,land.heights[k+v*land.N+u]-y)
	check(margin>.11,"Occluder above the graded landscape")
	print("Occlusion triangles ",faces.size()/3,", minimum clearance ",margin," m")
	var water=ClassDB.instantiate(&"AlderWaterGrid")
	var source:=preload("res://scripts/scenery_cache.gd").river_grid(true).surface_get_arrays(0)
	var vertices:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
	var indices:PackedInt32Array=source[Mesh.ARRAY_INDEX]
	var pieces:Array=water.shore(land.heights,land.N,land.STEP,vertices,indices,Vector3(12,0,-10),Vector3.ZERO)
	var remaining:=0
	for i in range(0,pieces.size(),2):
		for index in pieces[i+1]:check(index>=0 and index<pieces[i].size(),"Bad shoreline index")
		remaining+=pieces[i+1].size()
	check(remaining>0 and remaining<indices.size(),"Water did not clip to the island")
	print("Water triangles ",indices.size()/3," -> ",remaining/3," in ",pieces.size()/2," tiles")
	# A single low sample in an otherwise dry tile can form a channel.
	var flat:=PackedFloat32Array()
	flat.resize(17*17)
	flat.fill(2.)
	var tri:=PackedVector3Array([Vector3(-5,0,-5),Vector3(-1,0,-5),Vector3(-1,0,-1)])
	var face:=PackedInt32Array([0,1,2])
	check(water.shore(flat,17,1.,tri,face,Vector3.ZERO,Vector3.ZERO).is_empty(),"Buried face kept")
	flat[4*17+4]=.1
	var wet:Array=water.shore(flat,17,1.,tri,face,Vector3.ZERO,Vector3.ZERO)
	check(wet.size()==2 and wet[0]==tri and wet[1]==face,"Channel lost or rewound")
