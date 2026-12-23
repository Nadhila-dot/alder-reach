extends SceneTree
# Bake terrain separately from the reusable tree meshes and leaf bounds.
func _initialize():
	var land=preload("res://scripts/land.gd").new()
	var crossing=preload("res://scripts/crossing.gd").new()
	crossing.build(land)
	var forest=preload("res://scripts/forest.gd").new()
	forest.scatter(land)
	var data:=Resource.new()
	for k in ["heights","distances","canopy","trails","cells","shelter"]:
		data.set_meta(k,land.get(k))
	# Store dense cells in Godot's 3D MultiMesh buffer layout. A new cell
	# uploads in one call even on a slow frame with thousands of blades.
	for kind in ["grass","meadow","scree"]:
		for tile in forest.groups[kind]:
			forest.groups[kind][tile]=pack_cell(forest.groups[kind][tile])
	data.set_meta("groups",forest.groups)
	data.set_meta("terrain",land.mesh_data())
	data.set_meta("atlas",preload("res://scripts/hud.gd").draw_atlas(land))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://baked"))
	var error:=ResourceSaver.save(data,"res://baked/bellwether.res",ResourceSaver.FLAG_COMPRESS)
	crossing.free()
	forest.free()
	print("Landscape cache ",error_string(error))
	if error==OK:
		error=preload("res://scripts/scenery_cache.gd").bake()
		print("Scenery cache ",error_string(error))
	quit(error)

func pack_cell(items:Array)->PackedFloat32Array:
	var buffer:=PackedFloat32Array()
	for i in range(0,items.size(),2):
		var t:Transform3D=items[i]
		var c:Color=items[i+1]
		var b:=t.basis
		buffer.append_array(PackedFloat32Array([
			b.x.x,b.y.x,b.z.x,t.origin.x,
			b.x.y,b.y.y,b.z.y,t.origin.y,
			b.x.z,b.y.z,b.z.z,t.origin.z,
			c.r,c.g,c.b,c.a]))
	return buffer
