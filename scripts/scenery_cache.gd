extends RefCounted

# Only archetypes are shared. Each world binds its own height map after grading.
const Arbor=preload("res://scripts/arbor.gd")
const LeafSolver=preload("res://scripts/leaf_solver.gd")
const CrownAtlas=preload("res://scripts/crown_atlas.gd")
const PATH="res://baked/scenery.res"
const VERSION=1

static func available()->bool:
	return "--live-scenery" not in OS.get_cmdline_user_args() and ResourceLoader.exists(PATH)

static func fingerprint()->String:
	var stamp:=""
	for file in ["arbor","botany","crown_atlas","leaf_solver","scenery_cache"]:
		stamp+=FileAccess.get_md5("res://scripts/"+file+".gd")
	return stamp

static func valid(cache:Resource)->bool:
	if not cache:return false
	if cache.get_meta("version",0)!=VERSION:return false
	if OS.has_feature("editor") and cache.get_meta("sources","")!=fingerprint():
		push_warning("Scenery changed. Rebuild baked/scenery.res with tools/bake_scenery.gd.")
		return false
	return true

static func grow()->Dictionary:
	var trees:={}
	for species in ["pine","aspen"]:
		for i in (4 if species=="pine" else 3):
			var forms:=[]
			for j in Arbor.FORMS:
				var tree:=Arbor.new().make(species=="aspen",i,j)
				if i<3:tree.frame=CrownAtlas.frame(tree.body,(9 if tree.broad else 0)+i*Arbor.FORMS+j)
				LeafSolver.prepare_tree(tree)
				forms.append(tree)
			trees[species+str(i)]=forms
	return trees

# A continuous sheet, with the mesh concentrated in the turbulent stretch
# beneath the crossing. The open lake needs far fewer vertices.
static func river_grid(coast:bool) -> ArrayMesh:
	var sheet:=PlaneMesh.new()
	sheet.size=Vector2(240,336)
	sheet.subdivide_width=156
	sheet.subdivide_depth=182
	var data:=sheet.get_mesh_arrays()
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var p:=points[i]
		var u:=p.x/240.+.5
		var v:=p.z/336.+.5
		p.x=remap(u,.13,.90,-12.,42.)
		if u<.13:p.x=remap(u,0.,.13,-120.,-12.)
		if u>.90:p.x=remap(u,.9,1.,42.,120.)
		p.z=remap(v,.034,.806,-145.,-74.)
		if v<.034:p.z=remap(v,0.,.034,-168.,-145.)
		if v>.806:p.z=remap(v,.806,1.,-74.,168.)
		# Stretch only the outermost strip to the horizon.
		if absf(p.x)>119.:p.x=signf(p.x)*170.-12. if coast else signf(p.x)*1620.
		if absf(p.z)>167.:p.z=signf(p.z)*170.+10. if coast else signf(p.z)*1620.
		points[i]=p
	data[Mesh.ARRAY_VERTEX]=points
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return result

# Reuse the original vertex positions and PlaneMesh diagonals. Separate the
# long horizon strip so the near waves can be culled against the coastline.
static func surf_tiles(low_spec:bool)->Array[ArrayMesh]:
	var grid:=PlaneMesh.new()
	grid.subdivide_width=271 if low_spec else 431
	grid.subdivide_depth=67 if low_spec else 103
	var data:=grid.get_mesh_arrays()
	var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		var p:=vertices[i]
		var v:=(p.z+1.)*.5
		var r:=170.+83.*v+1400.*pow(maxf(0.,(v-.78)/.22),4.)
		vertices[i]=Vector3(p.x*r,0,r)
	var width:=grid.subdivide_width+1
	var depth:=grid.subdivide_depth+1
	var span:=width/8
	var result:Array[ArrayMesh]=[]
	for rows in [Vector2i(0,depth/4),Vector2i(depth/4,depth)]:
		var tile:=PlaneMesh.new()
		tile.subdivide_width=span-1
		tile.subdivide_depth=rows.y-rows.x-1
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_INDEX]=tile.get_mesh_arrays()[Mesh.ARRAY_INDEX]
		for column in range(0,width,span):
			var points:=PackedVector3Array()
			for row in range(rows.x,rows.y+1):
				var first:int=row*(width+1)+column
				points.append_array(vertices.slice(first,first+span+1))
			arrays[Mesh.ARRAY_VERTEX]=points
			var mesh:=ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			result.append(mesh)
	return result

static func bake()->Error:
	var data:=Resource.new()
	data.set_meta("version",VERSION)
	data.set_meta("sources",fingerprint())
	data.set_meta("trees",grow())
	data.set_meta("lake",river_grid(false))
	data.set_meta("inlet",river_grid(true))
	data.set_meta("surf",surf_tiles(false))
	data.set_meta("surf_low",surf_tiles(true))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://baked"))
	return ResourceSaver.save(data,PATH,ResourceSaver.FLAG_COMPRESS)
