extends RefCounted
# Framing shared by the orthographic baker and the runtime MultiMesh.
# Transform the original root, not the centre of the crown, when turning.
const VIEWS=8
const ROWS=18
const TILE=Vector2i(208,320)

static func frame(mesh:Mesh,row:int)->Color:
	var box:=mesh.get_aabb()
	var extent:=0.
	for i in mesh.get_surface_count():
		var vertices:PackedVector3Array=mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		for p in vertices:extent=maxf(extent,p.x*p.x+p.z*p.z)
	return Color(row,2.12*sqrt(extent),box.size.y*1.05,box.position.y-.025*box.size.y)

static func install(forest:Node3D,tiles:Dictionary):
	var material:=ShaderMaterial.new()
	material.shader=preload("res://shaders/crown.gdshader")
	material.set_shader_parameter("pigment",load("res://assets/flora/crown_color.res"))
	material.set_shader_parameter("vectors",load("res://assets/flora/crown_vectors.res"))
	var screen:=QuadMesh.new()
	screen.material=material
	for items:Array in tiles.values():
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_colors=true
		batch.use_custom_data=true
		batch.mesh=screen
		batch.instance_count=items.size()/3
		var bounds:=AABB()
		for i in batch.instance_count:
			var pose:Transform3D=items[3*i]
			var data:Color=items[3*i+2]
			batch.set_instance_transform(i,pose)
			batch.set_instance_color(i,items[3*i+1])
			batch.set_instance_custom_data(i,data)
			var width:=pose.basis.x.length()*data.g
			var height:=pose.basis.y.length()
			var offset:=Vector3(-.5*width,data.a*height,-.5*width)
			var box:=AABB(pose.origin+offset,Vector3(width,data.b*height,width))
			bounds=box if i==0 else bounds.merge(box)
		var node:=MultiMeshInstance3D.new()
		node.multimesh=batch
		node.custom_aabb=bounds.grow(.4)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		forest.add_child(node)
