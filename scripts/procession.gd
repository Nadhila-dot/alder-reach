extends RefCounted
# One imported library. Instances share mesh data, paint and LODs.
static var parts:Dictionary={}

static func prepare():
	var source:=preload("res://assets/mercy/procession.glb").instantiate()
	for part:MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		var paint:=ShaderMaterial.new()
		paint.shader=preload("res://shaders/procession.gdshader")
		paint.set_shader_parameter("fibre",preload("res://assets/surface/rough_wood_Diffuse.jpg"))
		paint.set_shader_parameter("relic",String(part.name) in ["Locket","Recorder","Chandelier","Votive","Camera","Print"])
		paint.set_shader_parameter("timber",String(part.name) in ["Locket","Votive"])
		part.mesh.surface_set_material(0,paint)
		parts[String(part.name)]=part.mesh
	source.free()

static func mount(parent:Node3D,id:String,at:=Vector3.ZERO,yaw:=0.)->MeshInstance3D:
	if parts.is_empty():prepare()
	var piece:=MeshInstance3D.new()
	piece.mesh=parts[id]
	piece.name=id
	piece.position=at
	piece.rotation.y=yaw
	parent.add_child(piece)
	return piece
