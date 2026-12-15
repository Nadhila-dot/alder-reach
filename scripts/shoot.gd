extends RefCounted
# One terminal shoot, instanced along the actual branch skeleton. Its local
# Y axis follows the branch. Each leaf bends independently around its base.
const UP=Vector3.UP
var rng:=RandomNumberGenerator.new()
var pos:=PackedVector3Array()
var normal:=PackedVector3Array()
var uv:=PackedVector2Array()
var tint:=PackedColorArray()
var pivot:=PackedFloat32Array()
var indices:=PackedInt32Array()

func r(a:float,b:float)->float:
	return rng.randf_range(a,b)

var level:int

func make(broad:bool,variant:int,lod:int)->ArrayMesh:
	level=lod
	rng.seed=4813+variant*323
	var stem:=Vector3.ZERO
	for j in 4:
		var goal:=Vector3(.022*sin(j*2.4),(j+1)*.242,.036*sin(j*1.3))
		stick(stem,goal,.009-.0018*j,.007-.0018*j)
		stem=goal
	if broad:cottonwood()
	else:fir()
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_NORMAL]=normal
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_COLOR]=tint
	arrays[Mesh.ARRAY_CUSTOM0]=pivot
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/shoot.gdshader")
	mat.set_shader_parameter("broad",broad)
	if broad:
		mat.set_shader_parameter("blade_color",preload("res://assets/surface/Leaf001_Color.jpg"))
		mat.set_shader_parameter("blade_mask",preload("res://assets/surface/Leaf001_Opacity.jpg"))
		mat.set_shader_parameter("blade_normal",preload("res://assets/surface/Leaf001_NormalGL.jpg"))
	mesh.surface_set_material(0,mat)
	return mesh

func vertex(p:Vector3,n:Vector3,t:Vector2,c:Color,anchor:Vector3,seed_value:float):
	pos.append(p)
	normal.append(n)
	uv.append(t)
	tint.append(c)
	pivot.append_array(PackedFloat32Array([anchor.x,anchor.y,anchor.z,seed_value]))

func stick(a:Vector3,b:Vector3,base:float,tip:float):
	var axis:=a.direction_to(b)
	var side:=axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else UP).normalized()
	# At a few metres the petiole is narrower than one pixel. Keep the
	# connection to each leaf with a double-sided strip at the last LOD.
	if level==2 and base<.002:
		var k:=pos.size()
		for end in [a,b]:
			var width:=base if end==a else tip
			for sign_x in [-1.,1.]:
				vertex(end+side*width*sign_x,side,Vector2(-1.,0.),Color.WHITE,end,0.)
		indices.append_array(PackedInt32Array([k,k+1,k+2,k+2,k+1,k+3]))
		return
	for j in 4:
		var n:=side.rotated(axis,j*TAU/3.)
		var k:=pos.size()
		vertex(a+n*base,n,Vector2(-1.,0.),Color.WHITE,a,0.)
		vertex(b+n*tip,n,Vector2(-1.,1.),Color.WHITE,b,0.)
		if j:indices.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))

func on_stem(t:float)->Vector3:
	var f:=clampf(t/.242,0.,3.999)
	var i:=int(f)
	var a:=Vector3(.022*sin((i-1)*2.4),i*.242,.036*sin((i-1)*1.3)) if i else Vector3.ZERO
	return a.lerp(Vector3(.022*sin(i*2.4),(i+1)*.242,.036*sin(i*1.3)),f-i)

func cottonwood():
	var variant_angle:=r(0.,TAU)
	# Alternate the twig angles and rotate each leaf about its petiole.
	for j in 9:
		var f:=(j+r(.15,.92))/9.
		var a:=on_stem(.075+.854*f)
		var angle:=j*2.4+r(-.46,.46)+variant_angle
		var arm:=Vector3(cos(angle),r(.5,1.3),sin(angle)).normalized()
		var reach:=(1.-f*.62)*r(.29,.475)
		var elbow:=a+arm*(reach*.52)+Vector3.BACK*r(-.069,.069)
		var b:=a+arm*reach
		stick(a,elbow,.0041,.0028)
		stick(elbow,b,.0028,.0008)
		var twist:=r(0.,TAU)
		for i in 6:
			var t:=(i+r(.45,1.))/6.
			var joint:=a.lerp(elbow,t*2.) if t<.5 else elbow.lerp(b,t*2.-1.)
			var away:=arm.cross(Vector3.FORWARD if absf(arm.z)<.93 else UP).normalized().rotated(arm,i*2.5+twist)
			var forward:=(arm*r(.27,1.18)+away).normalized()
			var base:=joint+forward*r(.011,.029)
			stick(joint,base,.0013,.0007)
			blade(base,forward,arm,r(.072,.128),r(.245,.356))

func blade(base:Vector3,dir:Vector3,arm:Vector3,length:float,half:float):
	var roll:=r(-1.24,1.24)
	var side:=dir.cross(arm).normalized().rotated(dir,roll)
	var n:=side.cross(dir).normalized()
	var phase:=r(.03,.99)
	var young:=r(.48,1.)
	var pigment:=Color(young,young*r(.82,1.15),young*r(.7,1.19))
	var curl:=r(-.37,.47)
	var bend:=r(-.22,.22)
	var twist:=r(-.92,.92)
	var cup:=r(.165,.46)
	# The curved surface controls cupping, the opacity map controls the
	# perimeter. Keep the full blade UV domain at every tessellation level.
	var rows:int=[11,5,2][level]
	for row in rows+1:
		var t:=float(row)/rows
		var ripple:=.073*sin(t*11.+phase*11.)+.037*sin(t*22.+phase*7.)
		var wing:=side.rotated(dir,t*twist)
		var face:=n.rotated(dir,t*twist)
		var center:=base+length*(dir*t+n*(curl*t*t)+side*(bend*t*t))
		for flank:float in [-1.,0.,1.]:
			var x:=flank*half*1.18*(1.+.064*sin(phase*44.+flank*1.73+t*13.))
			var p:=center+length*(wing*x-face*absf(x)*(cup+ripple*flank))
			var tilt:Vector3=(face+wing*flank*(cup+2.*ripple*flank)-dir*2.*curl*t).normalized()
			vertex(p,tilt,Vector2(.5+flank*.5,t),pigment,base,phase)
		if row:
			var k:=pos.size()-3
			for a in [k,k+1]:
				indices.append_array(PackedInt32Array([a-3,a,a-2,a-2,a,a+1]))

func fir():
	# Needles turn all the way around each side shoot, including its underside.
	for j in 16:
		var f:=(j+r(.08,.94))/16.
		var a:=on_stem(.053+f*.886)
		var angle:=j*2.4+r(-.29,.29)
		var d:=Vector3(cos(angle),r(.58,1.28),sin(angle)*.91).normalized()
		var tip:=a+d*r(.29,.45)*(1.-.73*f)
		stick(a,tip,.0038,.0009)
		var side:=d.cross(UP).normalized()
		for i in 23:
			var t:=(i+r(.04,.98))/23.
			var base:=a.lerp(tip,t)
			var out:=side.rotated(d,i*2.4+r(-.31,.31))
			var dir:=(out+d*r(.42,1.78)).normalized()
			var normal:=(out+d*.24).normalized()
			var w:=d.cross(out)*r(.0023,.0056)
			var l:=r(.032,.071)*(1.-t*.26)
			var color:=Color(.94,1.,.81)*r(.52,1.)
			var k:=pos.size()
			vertex(base-w,normal,Vector2(.0,.0),color,base,.1)
			vertex(base+w,normal,Vector2(1.,.0),color,base,.1)
			vertex(base+dir*l,normal,Vector2(.5,1.),color,base,.1)
			indices.append_array(PackedInt32Array([k,k+1,k+2]))
