extends RefCounted
# Reusable cross-sections in metres. Local Z runs along a rail or a timber.
const HALF=preload("res://scripts/rail/route.gd").RAIL_CENTRE
var ballast:=ShaderMaterial.new()

func _init():
	ballast.shader=preload("res://shaders/ballast.gdshader")
	ballast.set_shader_parameter("chips",preload("res://assets/surface/rocky_trail_Diffuse.jpg"))
	ballast.set_shader_parameter("relief",preload("res://assets/surface/rocky_trail_nor_gl.jpg"))
	ballast.set_shader_parameter("loam",preload("res://assets/surface/stony_dirt_path_Diffuse.jpg"))
	ballast.set_shader_parameter("verge",preload("res://assets/surface/grass_ground_Diffuse.jpg"))

func extrude(st:SurfaceTool,outline:PackedVector2Array,start:float,end:float,capped:bool):
	for i in outline.size():
		var a:=outline[i]
		var b:=outline[(i+1)%outline.size()]
		var n:=Vector3(a.y-b.y,b.x-a.x,0).normalized()
		st.set_normal(n)
		for p in [Vector3(a.x,a.y,start),Vector3(b.x,b.y,start),Vector3(a.x,a.y,end),
				Vector3(a.x,a.y,end),Vector3(b.x,b.y,start),Vector3(b.x,b.y,end)]:
			st.add_vertex(p)
	if not capped:return
	for i in range(2,outline.size()):
		for side in [0,1]:
			st.set_normal(Vector3.FORWARD if side==0 else Vector3.BACK)
			for j in ([0,i,i-1] if side==0 else [0,i-1,i]):
				st.add_vertex(Vector3(outline[j].x,outline[j].y,start if side==0 else end))

func iron()->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/track_iron.gdshader")
	mat.set_shader_parameter("grit",preload("res://assets/rail/forge.png"))
	return mat

func rail()->Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(iron())
	# Rounded running head, recessed web and a rusted foot.
	extrude(st,[Vector2(-.022,0),Vector2(.022,0),Vector2(.034,-.006),Vector2(.034,-.028),
		Vector2(.011,-.038),Vector2(.011,-.077),Vector2(.062,-.088),Vector2(.062,-.098),
		Vector2(-.062,-.098),Vector2(-.062,-.088),Vector2(-.011,-.077),Vector2(-.011,-.038),
		Vector2(-.034,-.028),Vector2(-.034,-.006)],-.5,.5,false)
	st.index()
	return st.commit()

func sleeper()->Mesh:
	var wood:=ShaderMaterial.new()
	wood.shader=preload("res://shaders/sleeper.gdshader")
	wood.set_shader_parameter("oak",preload("res://assets/surface/rough_wood_Diffuse.jpg"))
	wood.set_shader_parameter("grooves",preload("res://assets/surface/rough_wood_nor_gl.jpg"))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(wood)
	extrude(st,[Vector2(-.106,.0675),Vector2(.103,.0675),Vector2(.117,.055),
		Vector2(.117,-.0675),Vector2(-.117,-.0675),Vector2(-.117,.057)],-1.31,1.31,true)
	st.index()
	return st.commit()

func rectangle(st:SurfaceTool,x:float,y:float,z:float,w:float,h:float,d:float):
	extrude(st,[Vector2(x-w,y+h),Vector2(x+w,y+h),Vector2(x+w,y-h),Vector2(x-w,y-h)],z-d,z+d,true)

func fasteners(joint:bool)->Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(iron())
	for side in [-1.,1.]:
		var x:float=HALF*side
		if joint:
			for face in [-1.,1.]:
				rectangle(st,x+face*.022,-.057,0,.012,.019,.256)
				for z in [-.195,-.075,.075,.195]:
					rectangle(st,x+face*.041,-.056,z,.009,.012,.013)
		else:
			rectangle(st,x,-.106,0,.136,.009,.088)
			for sign_x in [-1.,1.]:
				rectangle(st,x+.071*sign_x,-.086,.037*sign_x,.019,.014,.023)
	st.index()
	return st.commit()

# A connected crown between consecutive rail chords. Vertices are shared
# along each row. The shoulder feathers into the graded ground at uneven widths.
func bed(route,land,start:int,end:int)->Mesh:
	var verts:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var coords:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var last:=-1
	var profile:=[-2.13,-1.62,-1.29,-.72,0.,.72,1.29,1.62,2.13]
	for i in range(start,end+1):
		var prev:bool=i>0 and route.trestle[i-1]==0
		var next:bool=i<route.trestle.size() and route.trestle[i]==0
		if not prev and not next:continue
		var frame:Transform3D=route.frame(i*route.spacing)
		var first:=verts.size()
		var shift:=frame.origin.x*1.79+frame.origin.z*1.23
		for d:float in profile:
			var k:=absf(d)
			var taper:=smoothstep(1.21,2.15,k)
			var x:=d+taper*(.24*sin(shift+d)+.14*sin(frame.origin.z*4.7+d))
			var h:=-.173-.021*smoothstep(.86,1.45,k)+.009*sin(shift+d*5.2)
			var p:=frame*Vector3(x,h,0)
			if k>1.5:
				var ground:float=land.height(Vector2(p.x,p.z))
				p.y=lerpf(p.y,ground-.045,taper)
			if prev!=next and i!=0 and i!=route.trestle.size():
				p.y=minf(p.y,frame.origin.y-.24)
			verts.append(p)
			normals.append((frame.basis.y+frame.basis.x*signf(d)*taper*.3).normalized())
			coords.append(Vector2(x,i))
		if prev and last>=0:
			for j in profile.size()-1:
				var a:=last+j
				var b:=first+j
				indices.append_array(PackedInt32Array([a,b,a+1,a+1,b,b+1]))
		last=first
	if indices.is_empty():return null
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=coords
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,ballast)
	return mesh
