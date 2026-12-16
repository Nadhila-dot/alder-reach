extends RefCounted
static var meshes:={}
static func mount(parent:Node3D,id:String,p:=Vector3.ZERO)->MeshInstance3D:
	if meshes.is_empty():
		var library=preload("res://assets/mercy/landfall.glb").instantiate()
		for part in library.find_children("*","MeshInstance3D",true,false):
			meshes[String(part.name)]=part.mesh
			for i in part.mesh.get_surface_count():
				var mat:StandardMaterial3D=part.mesh.surface_get_material(i)
				if mat.resource_name in ["Oak","Pine","Enamel","Leather","Oilskin","Iron"]:
					mat.uv1_triplanar=true
					mat.uv1_scale=Vector3.ONE*1.6
					mat.albedo_texture=preload("res://assets/surface/rough_wood_Diffuse.jpg")
					mat.albedo_color=mat.albedo_color.lightened(.17)
					mat.normal_enabled=true
					mat.normal_scale=.43 if mat.resource_name in ["Oak","Pine"] else .12
					mat.normal_texture=preload("res://assets/surface/rough_wood_nor_gl.jpg")
				elif mat.resource_name in ["Glass","Carmine","Ivory","Gilt"]:
					mat.emission_enabled=true
					mat.emission=mat.albedo_color
					mat.emission_energy_multiplier=.24
		library.free()
	var obj:=MeshInstance3D.new()
	obj.mesh=meshes[id]
	obj.name=id
	obj.position=p
	obj.visibility_range_end=85.
	parent.add_child(obj)
	return obj
