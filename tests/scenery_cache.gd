extends SceneTree

const Scenery=preload("res://scripts/scenery_cache.gd")
var failures:=0

func check(ok:bool,reason:String):
	if not ok:
		push_error(reason)
		failures+=1

func check_mesh(a:ArrayMesh,b:ArrayMesh,description:String):
	check(a.get_surface_count()==b.get_surface_count(),description+" surfaces")
	for i in mini(a.get_surface_count(),b.get_surface_count()):
		var src:=a.surface_get_arrays(i)
		var dst:=b.surface_get_arrays(i)
		check(src==dst,description+" mesh data")
		var material:=a.surface_get_material(i) as ShaderMaterial
		if material:
			var copy:=b.surface_get_material(i) as ShaderMaterial
			check(copy!=null and copy.shader==material.shader,description+" shader")
			for uniform in material.shader.get_shader_uniform_list():
				var key:StringName=uniform.name
				check(material.get_shader_parameter(key)==copy.get_shader_parameter(key),description+" "+key)

func _initialize():
	if not Scenery.available():
		push_error("Run tools/bake_scenery.gd before testing its output")
		quit(1)
		return
	var cache:=ResourceLoader.load(Scenery.PATH,"",ResourceLoader.CACHE_MODE_IGNORE)
	if not Scenery.valid(cache):
		quit(1)
		return
	var live:=Scenery.grow()
	var baked:Dictionary=cache.get_meta("trees")
	var forms:=0
	for species:String in live:
		for i in live[species].size():
			var src:Dictionary=live[species][i]
			var dst:Dictionary=baked[species][i]
			for field in ["body","caster","climber","tips"]:
				check_mesh(src[field],dst[field],species+" "+field)
			for field in ["origins","limbs","shoots","clusters","broad","frame"]:
				check(src.get(field)==dst.get(field),species+" "+field)
			forms+=1
	check_mesh(Scenery.river_grid(true),cache.get_meta("inlet"),"inlet")
	check_mesh(Scenery.river_grid(false),cache.get_meta("lake"),"lake")
	for low in [false,true]:
		var strips:Array=cache.get_meta("surf_low" if low else "surf")
		var original:=Scenery.surf_tiles(low)
		var indices:=0
		for i in original.size():
			check_mesh(original[i],strips[i],"ocean tile "+str(i))
			indices+=strips[i].surface_get_array_index_len(0)
		check(indices==6*(272*68 if low else 432*104),"Ocean grid lost triangles")
	var second:=ResourceLoader.load(Scenery.PATH,"",ResourceLoader.CACHE_MODE_IGNORE)
	var another:Dictionary=second.get_meta("trees")
	check(baked.pine0[0].body.surface_get_material(0)!=another.pine0[0].body.surface_get_material(0),"Terrain binding shared between scenes")
	print(forms," forms, both shore grids and both lake grids, failures ",failures)
	quit(int(failures>0))
