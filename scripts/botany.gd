extends RefCounted

# Shared vertex buffers for the ground cover and tree geometry.
class Surface:
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var roots := PackedVector2Array()
	var norm := PackedVector3Array()
	var tint := PackedColorArray()
	var tangents := PackedFloat32Array()
	var idx := PackedInt32Array()

	func strip(a:Vector3,b:Vector3,n:Vector3,u:float,w:float,v:float,c:Color,start:bool):
		var k := pos.size()
		pos.append(a)
		pos.append(b)
		norm.append(n)
		norm.append(n)
		uv.append(Vector2(u,v))
		uv.append(Vector2(w,v))
		tint.append(c)
		tint.append(c)
		if not start:
			idx.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))

	func pole(a:Vector3,b:Vector3,r:float,s:float,steps:int,shade:float):
		var axis := (b-a).normalized()
		var side := axis.cross(Vector3.FORWARD if absf(axis.z)<.98 else Vector3.RIGHT).normalized()
		for j in steps+1:
			var f := j/float(steps)
			var d := side.rotated(axis,f*TAU)
			var k := pos.size()
			pos.append(a+d*r)
			pos.append(b+d*s)
			norm.append(d)
			norm.append(d)
			uv.append(Vector2(f,a.y*.42))
			uv.append(Vector2(f,a.y*.42+(b-a).length()*.42))
			var tangent:=axis.cross(d)
			for i in 2:tangents.append_array(PackedFloat32Array([tangent.x,tangent.y,tangent.z,-1.]))
			for m in 2: tint.append(Color(shade,shade,shade))
			if j: idx.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))

	func add_to(mesh:ArrayMesh,mat:Material,lods:Dictionary={}):
		if pos.is_empty(): return
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=pos
		a[Mesh.ARRAY_NORMAL]=norm
		if not roots.is_empty():a[Mesh.ARRAY_TEX_UV2]=roots
		a[Mesh.ARRAY_TEX_UV]=uv
		a[Mesh.ARRAY_COLOR]=tint
		a[Mesh.ARRAY_INDEX]=idx
		if tangents.size()==pos.size()*4:a[Mesh.ARRAY_TANGENT]=tangents
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lods)
		mesh.surface_set_material(mesh.get_surface_count()-1,mat)

var rng := RandomNumberGenerator.new()
var grass_mat := foliage("tufts",.076,.405)

func foliage(tex:String,wind:float,clip:float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/foliage.gdshader")
	mat.set_shader_parameter("leaves",load("res://assets/flora/"+tex+".png"))
	mat.set_shader_parameter("stiffness",wind)
	mat.set_shader_parameter("clip",clip)
	return mat

func _init():
	# Preserve the original ground-cover samples independently of the tree seeds.
	rng.seed = 12367
	rng.state = 3321161270924250918
	grass_mat.set_shader_parameter("fade_start",33.)
	grass_mat.set_shader_parameter("fade_end",52.)

func grass_cards() -> ArrayMesh:
	var cards_surface := Surface.new()
	for j in 5:
		var angle := PI*j/3.
		var side := Vector3(cos(angle),0,sin(angle))
		var centre := Vector3(rng.randf_range(-.34,.34),-.065,rng.randf_range(-.34,.34))
		var size := rng.randf_range(.36,.53)
		var height := rng.randf_range(.36,.63)
		var u := (j%3)/3.
		var n := (Vector3.UP+side.cross(Vector3.UP)*.22).normalized()
		var c := Color(1.1,1.13,.84)
		cards_surface.strip(centre-side*size,centre+side*size,n,u+.001,u+.332,.999,c*.58,true)
		centre.y+=height
		cards_surface.strip(centre-side*size,centre+side*size,n,u+.001,u+.332,.001,c*1.42,false)
		for i in 4:cards_surface.roots.append(Vector2(centre.x,centre.z))
	var mesh := ArrayMesh.new()
	var lods:={}
	lods[.031]=cards_surface.idx.slice(0,18)
	cards_surface.add_to(mesh,grass_mat,lods)
	return mesh

func meadow() -> ArrayMesh:
	var blades:=Surface.new()
	var distant:=PackedInt32Array()
	var sparse:=PackedInt32Array()
	for i in 105:
		var k:=blades.pos.size()
		var azimuth:=rng.randf()*TAU
		var lean:=Vector3(cos(azimuth),0,sin(azimuth))
		var anchor:=Vector3(rng.randf_range(-.61,.61),-.11,rng.randf_range(-.61,.61))
		var height:=rng.randf_range(.22,.57)
		var arc:=height*rng.randf_range(.16,.5)
		var span:=Vector3(lean.z,0,-lean.x)*rng.randf_range(.004,.010)
		var seedling:=rng.randf()<.05
		if seedling:height*=1.12
		var tint:=Color(.069,.198,.028).lerp(Color(.31,.332,.061),rng.randf()*.86)
		tint*=rng.randf_range(.44,1.12)
		var n:=(lean*.46+Vector3.UP).normalized()
		for j in 3:
			var t:=j*.5
			var center:=anchor+Vector3.UP*height*t+lean*arc*t*t
			var w:=span*(1.-pow(t,1.48))
			blades.strip(center-w,center+w,n,0.,1.,1.-t,tint*(.13+t*.92),j==0)
		# The last two vertices coincide at the tip. Drop the empty triangle,
		# then keep a single silhouette triangle as the blade recedes.
		blades.idx.resize(blades.idx.size()-3)
		distant.append_array(PackedInt32Array([k,k+1,k+4]))
		if i%2==1:sparse.append_array(PackedInt32Array([k,k+1,k+4]))
		if seedling:
			var start:=anchor+Vector3.UP*height+lean*arc
			var top:=start+Vector3.UP*.053+lean*.023
			blades.strip(start-span*.62,start+span*.62,n,0,1,0.,Color(.28,.27,.081),true)
			blades.strip(top-span*.21,top+span*.21,n,0,1,0.,Color(.41,.38,.16),false)
			# Oat panicles hang in alternating pairs from the fine stalk.
			if i%2:
				for ear in 5:
					var t:=.12+ear*.165
					var stem:=start.lerp(top,t)
					var husk:=stem+span*(2.1 if ear%2 else -2.1)+Vector3.UP*.016
					blades.strip(stem-span*.23,stem+span*.23,n,0,1,0.,Color(.28,.22,.075),true)
					blades.strip(husk-span*.34,husk+span*.34,n,0,1,0.,Color(.54,.39,.14),false)
		while blades.roots.size()<blades.pos.size():
			blades.roots.append(Vector2(anchor.x,anchor.z))
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/meadow.gdshader")
	var mesh:=ArrayMesh.new()
	blades.add_to(mesh,mat,{.009:distant,.022:sparse})
	return mesh

# Each corolla grows from a shared throat. The reduced index buffer keeps
# the outer silhouette and drops the folded lip when a bloom spans a few pixels.
func _bloom(s:Surface,far:PackedInt32Array,base:Vector3,axis:Vector3,scale:float,c:Color,ray:bool):
	var side:=axis.cross(Vector3.FORWARD if absf(axis.z)<.95 else Vector3.RIGHT).normalized()
	var depth:=.005 if ray else .027
	var core:=base+axis*depth*scale
	var petals:=6 if ray else 5
	var center:=s.pos.size()
	s.pos.append(core+axis*.002*scale)
	s.norm.append(axis)
	s.tint.append(Color(.85,.36,.033) if ray else Color(.99,.75,.46))
	s.uv.append(Vector2(.5,.5))
	for j in petals:
		var out:=side.rotated(axis,TAU*j/petals)
		var across:=axis.cross(out)
		var bend:=sin(2.4*j+base.y*71.)
		var span:=(.018 if ray else .015)*scale*(1.+.13*bend)
		var start:=s.pos.size()
		var n:=(out*.42+axis).normalized()
		var root:=core+out*.004*scale
		var toe:=base if not ray else root
		var throat:=c*.49 if not ray else Color(.98,.68,.23)
		s.strip(toe-across*.002*scale,toe+across*.002*scale,n,0.,1.,0.,throat,true)
		var elbow:=root+out*span*.54+axis*span*.51
		var w:=across*span*.48
		s.strip(elbow-w,elbow+w,axis,0.,1.,.5,c,false)
		var tip:=root+out*span+axis*span*(.19+bend*.27)
		s.strip(tip-w*.52,tip+w*.52,(axis+out*.61).normalized(),0.,1.,1.,c.lerp(Color.WHITE,.17),false)
		s.idx.append_array(PackedInt32Array([center,start+2,start+3]))
		var next:=center+1+6*((j+1)%petals)
		s.idx.append_array(PackedInt32Array([center,start+3,next+2]))
		if j%2==0:
			far.append_array(PackedInt32Array([start,start+4,next+5]))

func _flower_mesh(s:Surface,far:PackedInt32Array)->ArrayMesh:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/wildflower.gdshader")
	var mesh:=ArrayMesh.new()
	s.add_to(mesh,mat,{.012:far})
	return mesh

func flower_spikes() -> ArrayMesh:
	# A rosette of narrow leaves and three tapered racemes per plant.
	var spike:=Surface.new()
	var far:=PackedInt32Array()
	for i in 3:
		var offset:=Vector3(rng.randf_range(-.15,.15),-.03,rng.randf_range(-.15,.15))
		var height:=rng.randf_range(.57,.88)
		var tilt:=Vector3(rng.randf_range(-.14,.14),height,rng.randf_range(-.14,.14))
		var tip:=offset+tilt
		var first:=spike.idx.size()
		spike.pole(offset,tip,.005,.002,4,.11)
		far.append_array(spike.idx.slice(first))
		for k in 32:
			var t:=k/32.
			var a:=k*2.4+i+.23*sin(k*17.)
			var radial:=Vector3(cos(a),.31+.91*t*t,sin(a)).normalized()
			var pos:=tip-tilt*(.37*(1.-t))
			var tint:=Color(.135,.041,.35).lerp(Color(.59,.43,.84),t*.94)
			_bloom(spike,far,pos,radial,(1.35-.95*t)*(.95+.12*cos(k*2.)),tint,false)
		first=spike.idx.size()
		for k in 13:
			var radial:=Vector3(cos(k*2.4),.44,sin(k*2.4))
			var side:=radial.cross(Vector3.UP)*.022
			var pos:=offset+tilt*rng.randf_range(.05,.37)
			var end:=pos+radial*rng.randf_range(.13,.26)
			spike.strip(pos,pos,Vector3.UP,0,1,.93,Color(.047,.08,.026),true)
			var mid:=pos.lerp(end,.59)+Vector3.UP*.045
			spike.strip(mid-side,mid+side,Vector3.UP,0,1,.77,Color(.071,.21,.027),false)
			spike.strip(end,end,Vector3.UP,0,1,.75,Color(.12,.28,.04),false)
		far.append_array(spike.idx.slice(first))
	return _flower_mesh(spike,far)

func scree() -> ArrayMesh:
	# A fractured stone with a flattened crown. Vary scale, colour and yaw per instance.
	var shape:=SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim:=[Vector3(.84,.24,.3),Vector3(.38,.07,1.),Vector3(-.72,.14,.78),
		Vector3(-1.,.02,-.18),Vector3(-.28,.17,-.81),Vector3(.57,.02,-.73)]
	for i in rim.size():
		var a:Vector3=rim[i]
		var b:Vector3=rim[(i+1)%rim.size()]
		var u:=a*.56+Vector3(.12,.41,.04)
		var v:=b*.56+Vector3(.12,.41,.04)
		for pt in [a,b,u,b,v,u,u,v,Vector3(.06,.59,0.),a,a*.7-Vector3.UP*.49,b,b,a*.7-Vector3.UP*.49,b*.7-Vector3.UP*.49]:
			shape.add_vertex(pt)
	shape.generate_normals()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/grit.gdshader")
	mat.set_shader_parameter("stone",preload("res://assets/surface/rock_face_03_Diffuse.jpg"))
	shape.set_material(mat)
	return shape.commit()

func yarrow() -> ArrayMesh:
	rng.state = -6827667302069365624
	var heads:=Surface.new()
	var far:=PackedInt32Array()
	for i in 6:
		var bottom:=Vector3(rng.randf_range(-.28,.28),-.035,rng.randf_range(-.28,.28))
		var crown:=bottom+Vector3(rng.randf_range(-.14,.14),rng.randf_range(.29,.63),rng.randf_range(-.16,.16))
		var first:=heads.idx.size()
		heads.pole(bottom,crown,.004,.0025,3,.126)
		far.append_array(heads.idx.slice(first))
		for j in 6:
			var radial:=Vector3(cos(j*2.4),.38,sin(j*2.4))
			var start:=bottom.lerp(crown,.16+j*.113)
			var width:=radial.cross(Vector3.UP)*.016
			var n:=(Vector3.UP+radial*.45).normalized()
			first=heads.idx.size()
			heads.strip(start-width,start+width,n,0.,1.,.83,Color(.092,.15,.018),true)
			start+=radial*.094
			heads.strip(start,start,n,0.,1.,.62,Color(.16,.26,.028),false)
			var cap:=crown+radial*.034+Vector3.UP*rng.randf_range(-.015,.019)
			var stem:=Color(.092,.14,.023)
			heads.strip(crown-width*.09,crown+width*.09,n,0.,1.,.21,stem,true)
			heads.strip(cap-width*.05,cap+width*.05,n,0.,1.,0.,stem,false)
			far.append_array(heads.idx.slice(first))
			_bloom(heads,far,cap,n,.93+.15*sin(i+j),Color(.89,.86,.69),true)
	var mesh:=_flower_mesh(heads,far)
	mesh.surface_get_material(0).set_shader_parameter("short_stem",true)
	return mesh

# Low curled litter with two snapped forks. Project the whole mesh onto
# the same elevation data as the grasses so the leaf tips follow the slope.
func windfall(relief:Texture,soil:Texture,width:float)->ArrayMesh:
	var random:=RandomNumberGenerator.new()
	random.seed=9732
	var debris:=Surface.new()
	var mesh:=ArrayMesh.new()
	for j in 9:
		var dir:=Vector3.FORWARD.rotated(Vector3.UP,random.randf()*TAU)
		var side:=dir.cross(Vector3.UP)
		var base:=Vector3(random.randf_range(-.46,.46),.016,random.randf_range(-.36,.36))
		var length:=random.randf_range(.08,.19)
		var shade:=Color("ad732b").lerp(Color("633a1c"),random.randf())
		for row in 5:
			var t:=row*.25
			var center:=base+dir*t*length+Vector3.UP*(t-.44)*(t-.44)*.057
			var span:=side*length*.34
			debris.strip(center-span,center+span,(Vector3.UP+dir*(.3-t*.7)).normalized(),2.,3.,t,shade,row==0)
	for j in 2:
		var dir:=Vector3.FORWARD.rotated(Vector3.UP,random.randf()*TAU)
		var a:=dir*-.31+Vector3.UP*.009
		var b:=dir*.12+Vector3.UP*.022
		debris.pole(a,b,.019,.013,7,.66)
		debris.pole(b,b+dir.rotated(Vector3.UP,.22)*.29,.013,.006,6,.63)
		debris.pole(b,b+dir.rotated(Vector3.UP,-.61)*.21+Vector3.UP*.036,.007,.002,5,.74)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/windfall.gdshader")
	mat.set_shader_parameter("height_tex",relief)
	mat.set_shader_parameter("soil",soil)
	mat.set_shader_parameter("width_m",width)
	mat.set_shader_parameter("mask",preload("res://assets/surface/Leaf001_Opacity.jpg"))
	mat.set_shader_parameter("skin",preload("res://assets/surface/Leaf001_Color.jpg"))
	mat.set_shader_parameter("bark",preload("res://assets/surface/pine_bark_Diffuse.jpg"))
	debris.add_to(mesh,mat)
	return mesh

# A crown of arching sword fern fronds. Each leaflet tapers and curls
# independently around its own tilted rachis. Keep the same outer silhouette
# at mid distance by dropping alternate pinnae, then the shorter fronds.
func sword_fern(seed_value:int)->ArrayMesh:
	var fronds:=Surface.new()
	var reduced:=PackedInt32Array()
	var full:=ArrayMesh.new()
	var rand:=RandomNumberGenerator.new()
	rand.seed=seed_value
	for j in 10:
		var angle:=j*2.4+rand.randf_range(-.39,.39)
		var out:=Vector3(cos(angle),0,sin(angle))
		var side:=Vector3.UP.cross(out)
		var length:=rand.randf_range(.47,.84)
		var crown:=j/10.
		var rise:=rand.randf_range(.76,1.13)+crown*.33
		var drape:=rand.randf_range(.63,.84)-crown*.26
		var twist:=rand.randf_range(-.64,.64)
		var shade:=Color(.046,.13,.022).lerp(Color(.22,.31,.057),rand.randf_range(.05,.93))
		if j==0 and seed_value%2:shade=Color(.23,.144,.046)
		var count:=int(16.+length*7.)
		for k in count+1:
			var v:=float(k)/count
			var spine:=length*(out*(.19+.77*v)*v+Vector3.UP*(rise-drape*v)*v)
			var stem:=(out*(.19+1.54*v)+Vector3.UP*(rise-2.*drape*v)).normalized()
			var wing:=side.rotated(stem,twist*v+.16*sin(4.*v+angle))
			var n:=stem.cross(wing).normalized()
			var w:=wing*lerpf(.006,.001,v)
			var start:=fronds.idx.size()
			fronds.strip(spine-w,spine+w,n,-2.,-1.,v,shade*1.48,k==0)
			if k>0 and j<8:reduced.append_array(fronds.idx.slice(start))
		for k in range(5,count):
			var v:=float(k)/count
			var spine:=length*(out*(.19+.77*v)*v+Vector3.UP*(rise-drape*v)*v)
			var stem:=(out*(.19+1.54*v)+Vector3.UP*(rise-2.*drape*v)).normalized()
			var wing:=side.rotated(stem,twist*v+.16*sin(4.*v+angle))
			var n:=stem.cross(wing).normalized()
			var reach:=length*(.042+.123*pow(sin(PI*pow(v,.72)),.77))
			for flank:float in [-1.,1.]:
				var dir:=(wing*flank+stem*(.31+.76*v)+n*rand.randf_range(.13,.38)).normalized()
				var axis:=n.cross(dir).normalized()
				var base:=spine+stem*flank*.003
				var span:=reach*rand.randf_range(.77,1.12)
				var tint:=shade*rand.randf_range(.77,1.2)*(.41+.69*v)
				var start:=fronds.idx.size()
				for row in 4:
					var t:=row/3.
					var h:float=lerpf(.011,.005,v)*[.38,1.,.71,.034][row]
					var a:=base+span*(dir*t+.21*stem*t*t-.27*n*t*t)
					var b:=axis.rotated(dir,t*.46*flank)*h
					fronds.strip(a-b,a+b,(n+dir*.47*t).normalized(),0.,1.,t,tint*(.71+.48*t),row==0)
				if j<8 and k%2==0:reduced.append_array(fronds.idx.slice(start))
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/frond.gdshader")
	mat.set_shader_parameter("blade",preload("res://assets/surface/Leaf001_Color.jpg"))
	fronds.add_to(full,mat,{.027:reduced})
	return full
