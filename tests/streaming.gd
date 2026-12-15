extends SceneTree
# Traverse both roads at 25 m/s with just ten opportunities to stream per second.
# Count patches that have entered their display range without a resident MultiMesh.
func _initialize():
	call_deferred("run")

func run():
	var game=load("res://valley.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var forest=game.forest
	var missed:=0
	var queue:=0
	var peak:=0
	var costs:=[]
	var worst_lag:=0.
	var behind:=0
	var missing_trees:=0
	# The dummy renderer stores counts but returns an identity for all poses.
	var has_renderer:=DisplayServer.get_name()!="headless"
	for road:PackedVector3Array in game.land.trails:
		var carry:=0.
		for i in road.size()-1:
			var a:=road[i]
			var b:=road[i+1]
			var length:=a.distance_to(b)
			while carry<length:
				var eye:=a.move_toward(b,carry)+Vector3.UP*3.
				carry+=2.5
				var start:=Time.get_ticks_usec()
				forest.stream(eye)
				costs.append(Time.get_ticks_usec()-start)
				# A tree already fading into the atlas must remain in the
				# submitted batch until the last pixel of its mesh has gone.
				for batch in forest.tree_batches:
					var radius:float=batch.exit.y
					if eye.distance_to(batch.center)>batch.reach:continue
					var count_submitted:=0
					for j in batch.mesh.instance_count:
						var t:Transform3D=batch.items[2*j]
						if batch.mask & (1<<j):
							if has_renderer and not batch.mesh.get_instance_transform(count_submitted).is_equal_approx(t):missing_trees+=1
							count_submitted+=1
						elif t.origin.distance_to(eye)<radius:missing_trees+=1
					if count_submitted!=batch.mesh.visible_instance_count:missing_trees+=1
				queue=maxi(queue,forest.pending.size())
				var p:=Vector2(eye.x,eye.z)
				var count:=0
				var late:=0
				for center:Vector2 in forest.districts:
					var d:=p.distance_to(center)
					if d>170.:continue
					for patch in forest.districts[center]:
						if patch.node:count+=1
						elif d<patch.ranges.y:
							worst_lag=maxf(worst_lag,patch.ranges.y-d)
							late+=1
				peak=maxi(peak,count)
				missed+=late
				if late:behind+=1
				await process_frame
			carry-=length
	# Turn in small steps through a full circle, moving less than the tree
	# rescan interval. Check visible points independently of the batch test.
	var camera:Camera3D=game.camera
	var culled:=0
	var holes:=0
	var visible_samples:=0
	for step in 180:
		var p:=Vector2(-46.056313,-96.32825)+Vector2(.021,-.053)*step
		camera.position=game.land.at(p)+Vector3.UP*1.655
		camera.rotation=Vector3(.23+.29*sin(.074*step),-.466-step*TAU/180.,0.)
		var eye:=camera.global_position
		forest.stream(eye,camera)
		for batch in forest.tree_batches:
			if eye.distance_to(batch.center)>batch.reach:continue
			for j in batch.mesh.instance_count:
				var t:Transform3D=batch.items[j*2]
				if t.origin.distance_to(eye)>=batch.exit.y:continue
				var submitted:bool=bool(batch.mask & (1<<j))
				if not submitted:culled+=1
				var center:Vector3=batch.centers[j]
				var box:Vector3=batch.extents[j]
				for offset in [Vector3.ZERO,Vector3.UP,Vector3.DOWN,Vector3.RIGHT,
						Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
					if camera.is_position_in_frustum(center+box*offset):
						visible_samples+=1
						if not submitted:holes+=1
						break
	print("Turn sweep visible ",visible_samples," culled ",culled," missing ",holes)
	costs.sort()
	print("Frames ",costs.size()," late frames ",behind," absent patch-frames ",missed," deepest lag %.1f m"%worst_lag)
	print("Missing or misplaced near trees ",missing_trees)
	print("Peak resident ",peak," queued ",queue," stream CPU us median ",costs[costs.size()/2]," p95 ",costs[int(.95*costs.size())]," p99 ",costs[int(.99*costs.size())]," max ",costs.back())
	game.queue_free()
	await process_frame
	quit(1 if missed or missing_trees or holes or not visible_samples or not culled else 0)
