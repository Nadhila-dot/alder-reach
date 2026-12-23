extends SceneTree

const LightCache=preload("res://scripts/light_cache.gd")
const Way=preload("res://scripts/rail/permanent_way.gd")
var failures:=0

func _initialize():
	call_deferred("run")

func check(ok:bool,detail:String):
	if ok:return
	if failures<6:push_error(detail)
	failures+=1

func run():
	var world=load("res://sandbox.tscn").instantiate()
	world.process_mode=Node.PROCESS_MODE_DISABLED
	root.add_child(world)
	var land=world.land
	var route=land.railway
	var track=world.sandbox.train.track
	if not track.cached:
		push_error("Run tools/bake_rail.gd with --baked first")
		world.free()
		quit(1)
		return
	var chunks:Array=load(Way.CACHE).get_meta("chunks")
	var fresh:Array=track.build_chunks(route,land,true)
	var count:=0
	check(fresh.size()==chunks.size(),"Number of rail chunks")
	for i in mini(fresh.size(),chunks.size()):
		if fresh[i] is ArrayMesh:
			check(chunks[i] is ArrayMesh and chunks[i].surface_get_arrays(0)==fresh[i].surface_get_arrays(0),"Ballast "+str(i))
		else:
			check(chunks[i]==fresh[i],"Chunk poses "+str(i))
			for kind in fresh[i]:count+=fresh[i][kind].size()/12
	var copy:=Way.new()
	copy.profiles=track.profiles
	copy.materials=track.materials
	var started:=Time.get_ticks_usec()
	check(copy.restore_track(route,land),"Valid track rejected")
	var elapsed:=Time.get_ticks_usec()-started
	var live:=Way.new()
	live.profiles=track.profiles
	live.materials=track.materials
	started=Time.get_ticks_usec()
	live.build_chunks(route,land,false)
	print("Static track ",count," instances, live ",Time.get_ticks_usec()-started," us, cached ",elapsed," us")
	check(copy.get_child_count()==live.get_child_count(),"Chunk count")
	for i in mini(copy.get_child_count(),live.get_child_count()):
		var a=copy.get_child(i)
		var b=live.get_child(i)
		check(a.get_class()==b.get_class() and a.visibility_range_end==b.visibility_range_end and a.cast_shadow==b.cast_shadow,"Chunk flags")
		if a is MultiMeshInstance3D:
			check(a.multimesh.instance_count==b.multimesh.instance_count,"Instance count")
			if DisplayServer.get_name()!="headless":
				check(a.multimesh.buffer==b.multimesh.buffer,"GPU buffer "+str(i))
	var sites:Array=world.sandbox.SITES
	var grid:=LightCache.read(land,sites)
	check(grid!=null,"Missing or stale lighting cache")
	if grid:
		check(grid.get_pixel(288,288).g>=0. and grid.get_pixel(288,288).g<=1.,"Sky visibility")
		check(LightCache.read(land,sites+[Vector2.ZERO])==null,"Changed sites must invalidate light cache")
	var old:float=land.heights[0]
	land.heights[0]=old+1.
	check(not copy.restore_track(route,land),"Changed terrain must invalidate railway")
	check(LightCache.read(land,sites)==null,"Changed terrain must invalidate lighting")
	land.heights[0]=old
	if ClassDB.class_exists(&"AlderLightBake"):
		var baker=ClassDB.instantiate(&"AlderLightBake")
		var flat:=PackedFloat32Array()
		flat.resize(75*75)
		var mask:=PackedByteArray()
		mask.resize(16)
		check(baker.transport(flat,mask,74,3,1.).is_empty(),"Insufficient horizon margin")
		var probes:PackedFloat32Array=baker.transport(flat,mask,75,3,1.)
		check(probes.size()==36 and probes.slice(16,20)==PackedFloat32Array([0.,1.,0.,0.]),"Open ground")
		flat[37*75+38]=4.
		probes=baker.transport(flat,mask,75,3,1.)
		check(probes[17]<1. and probes[18]>0. and is_zero_approx(probes[19]),"East horizon")
	live.free()
	copy.free()
	world.free()
	print("Rail cache failures ",failures)
	quit(int(failures>0))
