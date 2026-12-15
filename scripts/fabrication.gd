extends RefCounted
# Combine small fabricated parts by material before submitting them to Godot.
var surfaces:Dictionary={}
var materials:Dictionary={}

func finish(parent:Node3D,title:String) -> MeshInstance3D:
	var combined:=ArrayMesh.new()
	for material in surfaces:
		var st:SurfaceTool=surfaces[material]
		st.set_material(material)
		st.commit(combined)
	var item:=MeshInstance3D.new()
	item.name=title
	item.mesh=combined
	parent.add_child(item)
	surfaces.clear()
	return item

func paint(color:String,rough:=.56,metal:=.0,energy:=0.) -> StandardMaterial3D:
	var key:=[color,rough,metal,energy]
	if materials.has(key):return materials[key]
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.roughness=rough
	m.metallic=metal
	if energy>0:
		m.emission_enabled=true
		m.emission=m.albedo_color
		m.emission_energy_multiplier=energy
	materials[key]=m
	return m

func add(mesh:Mesh,mat:Material,pos:Vector3,angles:Vector3):
	if not surfaces.has(mat):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		surfaces[mat]=st
	surfaces[mat].append_from(mesh,0,Transform3D(Basis.from_euler(angles),pos))

func box(mat:Material,pos:Vector3,size:Vector3,bevel:=0.,angles:=Vector3.ZERO):
	var mesh:=BoxMesh.new()
	mesh.size=size
	if bevel<=0.0:
		add(mesh,mat,pos,angles)
		return
	# Move the inner rows next to the edges for a short, smooth rolled lip.
	var radius:=minf(bevel,minf(size.x,minf(size.y,size.z))*.49)
	# One ring around small chamfers. Retain the second ring only on
	# visibly rounded bodywork and bags, not every bolt and deck board.
	var cuts:=2 if radius<.028 else 4
	mesh.subdivide_depth=cuts
	mesh.subdivide_width=cuts
	mesh.subdivide_height=cuts
	var arr:=mesh.get_mesh_arrays()
	var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
	var inner:=size*.5-Vector3.ONE*radius
	for i in verts.size():
		var v:=verts[i]
		var q:=v.abs()/size
		for j in 3:
			if q[j]<.4:v[j]=signf(v[j])*(inner[j]+(.59*radius if q[j]>.2 else 0.))
		var center:=v.clamp(-inner,inner)
		normals[i]=(v-center).normalized()
		verts[i]=center+normals[i]*radius
	arr[Mesh.ARRAY_VERTEX]=verts
	arr[Mesh.ARRAY_NORMAL]=normals
	var rounded:=ArrayMesh.new()
	rounded.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	add(rounded,mat,pos,angles)

func cylinder(mat:Material,pos:Vector3,radius:float,height:float,angle:=Vector3.ZERO,segments:=24):
	var mesh:=CylinderMesh.new()
	mesh.radial_segments=segments
	mesh.rings=0
	mesh.top_radius=radius
	mesh.bottom_radius=radius
	mesh.height=height
	add(mesh,mat,pos,angle)

func ring(mat:Material,pos:Vector3,radius:float,span:float,angle:Vector3):
	var mesh:=TorusMesh.new()
	mesh.inner_radius=radius-span
	mesh.outer_radius=radius+span
	mesh.rings=40 if radius>.2 else 24
	mesh.ring_segments=10 if span>.05 else 6
	add(mesh,mat,pos,angle)
