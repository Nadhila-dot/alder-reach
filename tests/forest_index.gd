extends SceneTree

# Compare actual resident patches, tree masks and uploaded shoot data against
# the GDScript path. No graphics device is required to check the packed data.
var failures:=0
var shoots:=0
var rows_checked:=0
var poses:=0

func _initialize():
	call_deferred("run")

func check(ok:bool,message:String):
	if ok:return
	if failures<8:push_error(message)
	failures+=1

func check_shoots(solver:Node3D,cam:Camera3D,economy:bool):
	var backend:RefCounted=solver.native_shoots
	solver.last=Vector3.INF
	solver.focus(cam,economy)
	var buffers:Array=backend.buffers()
	var near:bool=solver.near_foliage
	var triangles:int=solver.triangles
	solver.native_shoots=null
	solver.last=Vector3.INF
	solver.focus(cam,economy)
	solver.native_shoots=backend
	check(near==solver.near_foliage and triangles==solver.triangles,"Leaf detail at "+str(cam.position))
	for i in buffers.size():
		var data:PackedFloat32Array=buffers[i]
		var entries:Array=solver.active[i]
		check(data.size()==entries.size()*10,"Shoot count at "+str(cam.position))
		if data.size()!=entries.size()*10:continue
		for j in range(0,entries.size(),2):
			var b=entries[j]
			var spec:Array=entries[j+1]
			var pose:Transform3D=b.pose*spec[0]
			var sag:Vector3=b.pose.basis*spec[1]
			var color:Color=spec[2]*b.tint
			var basis:=pose.basis
			var expected:=[basis.x.x,basis.y.x,basis.z.x,pose.origin.x,
				basis.x.y,basis.y.y,basis.z.y,pose.origin.y,
				basis.x.z,basis.y.z,basis.z.z,pose.origin.z,
				color.r,color.g,color.b,color.a,sag.x,sag.y,sag.z,pose.origin.y-b.pose.origin.y]
			for k in 20:
				if not is_equal_approx(data[j*10+k],expected[k]):
					check(false,"Packed shoot field %d at %s"%[k,cam.position])
					break
			shoots+=1

func check_draw_rows(planner:RefCounted,batch):
	if batch.slot<0:
		check(false,"Tree batch did not bind its source rows")
		return
	var buffer:PackedFloat32Array=planner.draw_rows(batch.slot)
	if batch.mask==0:
		check(buffer.is_empty(),"Uploaded an empty tree batch")
		return
	check(buffer.size()==batch.mesh.instance_count*16,"Changed GPU allocation")
	var dst:=0
	for j in batch.mesh.instance_count:
		if (batch.mask & (1<<j))==0:continue
		var pose:Transform3D=batch.items[2*j]
		var color:Color=batch.items[2*j+1]
		var b:=pose.basis
		var expected:=PackedFloat32Array([b.x.x,b.y.x,b.z.x,pose.origin.x,
			b.x.y,b.y.y,b.z.y,pose.origin.y,b.x.z,b.y.z,b.z.z,pose.origin.z,
			color.r,color.g,color.b,color.a])
		check(buffer.slice(dst,dst+16)==expected,"Incorrect packed transform or colour")
		rows_checked+=1
		dst+=16
	check(dst==16*batch.mesh.visible_instance_count,"Tree draw count")

func run():
	var game=load("res://sandbox.tscn").instantiate()
	game.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(game)
	var forest=game.forest
	var cam:Camera3D=game.camera
	if not forest.planner or not forest.leaf_solver.native_shoots:
		push_error("Build the native extension with bun tools/build_native.ts before this test")
		game.free()
		quit(1)
		return
	var route:=[]
	for start in [Vector2(-65.6,95.8),Vector2(-37.55,-102.95),Vector2(-19.,191.),Vector2(41.,-115.)]:
		for i in 24:
			var point:Vector2=start+Vector2(.71,-1.24)*i
			route.append(Transform3D(Basis.from_euler(Vector3(.55*sin(i*.5),i*.38-2.47,0)),game.land.at(point)+Vector3.UP*1.655))
	var reference:=[]
	for native in [true,false]:
		if not native:
			forest.planner=null
			for patch in forest.indexed_patches:forest._retire(patch)
			forest.pending.clear()
			forest.active.clear()
			forest.page=Vector2i.MAX
			forest.previous=Vector2.INF
			forest.stream_dirty=true
			for batch in forest.tree_batches:batch.mask=-1
		# Flush the spawn area and its hysteresis before both traversals.
		forest.stream(Vector3(5000.,100.,5000.))
		for i in route.size():
			cam.global_transform=route[i]
			cam.fov=50. if i%5==0 else 62.
			forest.configure(i%11<8,i%17<5)
			forest.stream(cam.position,cam)
			while not forest.pending.is_empty():forest.stream(cam.position,cam)
			var visible:=PackedInt64Array()
			for batch in forest.tree_batches:
				if cam.position.distance_squared_to(batch.center)<=batch.reach*batch.reach:
					visible.append(batch.mask)
					if native:check_draw_rows(forest.planner,batch)
			var live:=PackedByteArray()
			for patch in forest.indexed_patches:live.append(int(patch.node!=null))
			if native:
				check(live==forest.resident,"Native residency mirror at pose "+str(i))
				reference.append([visible,live,forest.active.duplicate()])
				for economy in [true,false]:check_shoots(forest.leaf_solver,cam,economy)
				poses+=1
			else:
				check(visible==reference[i][0],"Tree masks at pose "+str(i))
				check(live==reference[i][1],"Patch residency at pose "+str(i))
				check(forest.active==reference[i][2],"Active districts at pose "+str(i))
			await process_frame
	check(rows_checked>0,"No native rows checked")
	print("Checked ",rows_checked," packed draw transforms and colours")
	check(shoots>0,"Route missed all close leaves")
	print("Compared ",poses," poses and ",shoots," shoot instances, failures ",failures)
	game.queue_free()
	await process_frame
	quit(int(failures>0))
