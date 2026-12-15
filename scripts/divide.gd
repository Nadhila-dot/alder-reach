extends Node3D
# Elevated mountain groups seen from the northern switchback and the narrows.
# Fold the ridges towards the floor of the valley so snow runs down the gullies.
const WIDTH=312
const ROWS=82

func _ready():
	var rock:=ShaderMaterial.new()
	rock.shader=preload("res://shaders/divide.gdshader")
	rock.set_shader_parameter("granite",preload("res://assets/surface/rock_face_03_Diffuse.jpg"))
	rock.set_shader_parameter("strata",preload("res://assets/surface/rock_face_03_nor_gl.jpg"))
	for region in [0,1,2]:
		var item:=MeshInstance3D.new()
		item.mesh=_range(region)
		item.material_override=rock
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)

func _range(region:int) -> ArrayMesh:
	var ridge:=FastNoiseLite.new()
	ridge.seed=871+region
	ridge.frequency=1.
	ridge.fractal_type=FastNoiseLite.FRACTAL_RIDGED
	ridge.fractal_octaves=4
	var outline:PackedVector2Array
	if region==0:
		outline=PackedVector2Array([Vector2(-186,142),Vector2(-112,166),Vector2(-78,139),Vector2(-34,202),
			Vector2(24,219),Vector2(72,164),Vector2(109,201),Vector2(164,143),Vector2(206,160)])
	elif region==2:
		outline=PackedVector2Array([Vector2(-223,104),Vector2(-143,157),Vector2(-96,127),
			Vector2(-47,163),Vector2(-19,194),Vector2(24,223),Vector2(58,173),Vector2(106,139),Vector2(183,161)])
	else:
		outline=PackedVector2Array([Vector2(-215,153),Vector2(-131,127),Vector2(-56,173),Vector2(-8,181),
			Vector2(41,155),Vector2(89,187),Vector2(144,156),Vector2(202,133)])
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	var points:=PackedVector3Array()
	var indices:=PackedInt32Array()
	for j in ROWS+1:
		for i in WIDTH+1:
			var u:=i*1.88-293.
			var v:=float(j)/ROWS
			var d:=v*208.
			var w:=u+d*.113+15.*sin(u*.031)*v
			var height:=0.
			for peak:Vector2 in outline:
				height=maxf(height,peak.y-absf(w-peak.x)*.94)
			var face:=ridge.get_noise_2d(w*.021+4.,d*.007)
			var seam:=ridge.get_noise_2d(w*.065+18.,d*.024)
			var y:=height-d*.96+face*17.+seam*6.+4.*ridge.get_noise_2d(w*.149,d*.071)
			var z:=(-475. if region==0 else 397.)+(1. if region==0 else -1.)*(d+face*9.+19.*sin(w*.029))
			if region==2:
				points.append(Vector3(538.-d-face*12.-22.*sin(w*.031),y-12.-v*v*38.,u-194.))
			else:
				points.append(Vector3(u+(-265. if region==0 else 18.),y,z))
			if j and i:
				var k:=points.size()-1
				var a:=k-WIDTH-2
				indices.append_array(PackedInt32Array([a,a+1,k-1,k-1,a+1,k]))
	# Average the slope over two spans. Preserve the actual ridgeline, but
	# don't let the diagonal of each grid cell determine the snow line.
	var normals:=PackedVector3Array()
	var width:=WIDTH+1
	for j in ROWS+1:
		for i in width:
			var k:=j*width+i
			var across:=points[k+mini(2,WIDTH-i)]-points[k-mini(2,i)]
			var down:=points[k+width*mini(2,ROWS-j)]-points[k-width*mini(2,j)]
			var n:=down.cross(across).normalized()
			if region==1:n=-n
			normals.append(n)
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh
