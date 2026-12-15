extends RefCounted

# Each archetype shares a scaffold between its close and distant versions.
const Surface = preload("res://scripts/botany.gd").Surface
const UP = Vector3.UP
const FORMS = 3
var rng := RandomNumberGenerator.new()
var wood := Surface.new()
var sprays := Surface.new()
var detail := Surface.new()
var ivy := Surface.new()
var distant := Surface.new()
var low_wood := PackedInt32Array()
var broad:bool
var oak:bool
var form:int
var shoots:=[]
var origins:=PackedVector3Array()
var limbs:=PackedVector3Array()
var offsets:=PackedInt32Array()
var occupied:Dictionary={}
var phase:float
var bark:ShaderMaterial
var canopy:ShaderMaterial

func make(deciduous:bool,kind:int,variant:int) -> Dictionary:
	broad=deciduous
	oak=broad and kind==0
	form=variant
	rng.seed=3907+74*kind+variant*57+(1087 if broad else 0)
	phase=rand_span(0.,TAU)
	bark=ShaderMaterial.new()
	bark.shader=preload("res://shaders/bark.gdshader")
	var name:="bark_platanus" if broad else "pine_bark"
	if oak:name="jolcham_oak_bark_01"
	bark.set_shader_parameter("bark",load("res://assets/surface/"+name+"_Diffuse.jpg"))
	bark.set_shader_parameter("relief",load("res://assets/surface/"+name+"_nor_gl.jpg"))
	bark.set_shader_parameter("oak",oak)
	if oak:bark.set_shader_parameter("cavities",preload("res://assets/surface/jolcham_oak_bark_01_AO.jpg"))
	bark.set_shader_parameter("fissures",preload("res://assets/surface/pine_bark_nor_gl.jpg"))
	bark.set_shader_parameter("broad",broad)
	bark.set_shader_parameter("snag",not broad and kind==3)
	bark.set_shader_parameter("moss_tex",preload("res://assets/surface/Moss001_Color.jpg"))
	bark.set_shader_parameter("tone",Vector3(1.12,1.14,1.06) if broad else Vector3(.6,.58,.56))
	canopy=ShaderMaterial.new()
	canopy.shader=preload("res://shaders/canopy.gdshader")
	canopy.set_shader_parameter("needles",preload("res://assets/flora/fir_sprays.res"))
	canopy.set_shader_parameter("leaves",preload("res://assets/flora/cottonwood.png"))
	canopy.set_shader_parameter("deciduous",broad)
	if broad:
		canopy.set_shader_parameter("leaf_light",preload("res://assets/flora/leaf_light.res"))
		cottonwood(kind)
		bake_exposure()
	else:conifer(kind)
	var body:=ArrayMesh.new()
	wood.add_to(body,bark,{.035:low_wood})
	# Keep the branch spine in every visible mesh. The per-cell index
	# switch used to flatten all sprays together as the camera passed.
	sprays.add_to(body,canopy)
	# The skeletal crown is a static shadow proxy only. No wind, normal
	# maps or lighting pass, and no separate trunk draw for a live tree.
	var caster:=ArrayMesh.new()
	if distant.pos.is_empty():
		var trunk:=StandardMaterial3D.new()
		trunk.cull_mode=BaseMaterial3D.CULL_DISABLED
		shadow_surface(caster,wood,low_wood,trunk)
	else:
		var shadow:=ShaderMaterial.new()
		shadow.shader=preload("res://shaders/crown_shadow.gdshader")
		shadow.set_shader_parameter("coverage",preload("res://assets/flora/leaf_light.res") if broad else preload("res://assets/flora/fir_sprays.res"))
		shadow.set_shader_parameter("threshold",.395 if broad else .42)
		distant.add_to(caster,shadow)
	var tips:=ArrayMesh.new()
	var near_mat:=canopy.duplicate() as ShaderMaterial
	near_mat.set_shader_parameter("fine",true)
	detail.add_to(tips,near_mat)
	var climber:=ArrayMesh.new()
	if not ivy.pos.is_empty():
		var growth:=ShaderMaterial.new()
		growth.shader=preload("res://shaders/underleaf.gdshader")
		growth.set_shader_parameter("leaf",preload("res://assets/surface/Leaf001_Color.jpg"))
		growth.set_shader_parameter("grooves",preload("res://assets/surface/Leaf001_NormalGL.jpg"))
		ivy.add_to(climber,growth)
	return {"body":body,"caster":caster,"climber":climber,"tips":tips,"shoots":shoots,"origins":origins,"broad":broad,"limbs":limbs}

func shadow_surface(mesh:ArrayMesh,source:Surface,indices:PackedInt32Array,mat:Material):
	var surface:=Surface.new()
	var used:={}
	for old in indices:
		if not used.has(old):
			used[old]=surface.pos.size()
			surface.pos.append(source.pos[old])
			surface.norm.append(source.norm[old])
			surface.uv.append(source.uv[old])
			surface.tint.append(Color.WHITE)
		surface.idx.append(used[old])
	surface.add_to(mesh,mat)

func rand_span(a:float,b:float) -> float:
	return rng.randf_range(a,b)

func radial(angle:float) -> Vector3:
	return Vector3(cos(angle),0,sin(angle))

# Sweep one continuous tube per limb. Carry its frame through each bend
# to keep the grain facing the same way. The roots share the trunk flutes.
func limb(layer:Surface,points:Array,radii:Array,sides:int,shade:float,fluted:=false):
	if layer==wood and radii[0]>=.068:
		for j in points.size()-1:
			if radii[j]>=.049 and points[j+1].y>1.25:
				limbs.append(points[j])
				limbs.append(points[j+1])
	if fluted or (broad and sides>=7):
		# Round each elbow without moving either end of a limb.
		var path:=[]
		var widths:=[]
		for i in points.size()-1:
			var a:Vector3=points[i]
			var b:Vector3=points[i+1]
			path.append(a)
			widths.append(radii[i])
			path.append(a.cubic_interpolate(b,points[maxi(i-1,0)],points[mini(i+2,points.size()-1)],.5))
			widths.append(lerpf(radii[i],radii[i+1],.5))
		path.append(points.back())
		widths.append(radii.back())
		points=path
		radii=widths
	var first:=layer.pos.size()
	var axis:Vector3=(points[1]-points[0]).normalized()
	var side:=axis.cross(Vector3.FORWARD if absf(axis.z)<.93 else UP).normalized()
	var v:=rand_span(0.,1.)
	var reps:=2. if fluted else 1.
	var scale:=.71 if fluted else clampf(.18/float(radii[0]),.85,2.6)
	# The oak scan covers twice as much height as width. Keep an integer
	# number of repeats around each limb so the longitudinal seam meets.
	if oak and layer==wood:scale*=.55
	for j in points.size():
		var center:Vector3=points[j]
		var hi:=mini(points.size()-1,j+1)
		var lo:=maxi(0,j-1)
		var delta:Vector3=points[hi]-points[lo]
		axis=delta.normalized()
		side=(side-axis*axis.dot(side)).normalized()
		var slope:=clampf((radii[lo]-radii[hi])/delta.length(),-.32,.51)
		if j:v+=center.distance_to(points[j-1])*scale
		for i in sides+1:
			var t:=float(i)/sides
			var angle:=TAU*t
			var dir:=side.rotated(axis,angle)
			var tangent:=axis.cross(dir)
			var ripple:=sin(5.*angle+phase+.23*center.y)+.37*cos(7.*angle-.27*center.y)
			var depth:=.0
			if oak and sides>=7:depth=.047
			if fluted:
				depth=.054+.145*(1.-smoothstep(.05,1.7,center.y))
				ripple+=.21*sin(angle*9.+2.*phase+center.y*.84)
			var radius:float=radii[j]*(1.+depth*ripple)
			var grad:=depth*(5.*cos(5.*angle+phase+.23*center.y)-2.59*sin(7.*angle-.27*center.y))
			var k:=layer.pos.size()
			layer.pos.append(center+dir*radius)
			layer.norm.append((dir-tangent*grad+axis*slope).normalized())
			layer.tangents.append_array(PackedFloat32Array([tangent.x,tangent.y,tangent.z,-1.]))
			layer.uv.append(Vector2(t*reps,v) if layer!=distant else Vector2(-1.,0.))
			var gain:=shade*(.78+.22*smoothstep(-.45,1.7,center.y))*(1.+.68*depth*ripple)
			layer.tint.append(Color(gain,gain,gain,clampf(float(radii[j])*4.,0.,1.)))
			if i and j:
				var p:=k-sides-1
				layer.idx.append_array(PackedInt32Array([p-1,k-1,p,p,k-1,k]))

	# Preserve the shape and UVs of the main limbs in the lower resolution
	# index buffer. Shed the small forks, alternate rings and excess sides.
	if layer!=wood or radii[0]<(.028 if broad else .024):return
	var stride:=2 if fluted or sides>=7 or (points.size()==3 and radii[0]>.045) else 1
	var step:=2 if sides>=6 else 1
	for j in range(stride,points.size(),stride):
		for i in range(0,sides,step):
			var a:=first+j*(sides+1)+i
			var b:=a-stride*(sides+1)
			var w:=mini(step,sides-i)
			low_wood.append_array(PackedInt32Array([b,a,b+w,b+w,a,a+w]))

func buttresses(base:Vector3):
	for j in 6:
		var d:=radial(phase+j*TAU/6.+rand_span(-.26,.26))
		var reach:=rand_span(.81,1.51)*(1.33 if oak else 1.)
		var end:=d.rotated(UP,rand_span(-.43,.43))*reach
		var bend:=base+d*(.55 if oak else .32)+UP*.21
		var arch:=base+end*.65+UP*rand_span(-.12,.055)
		limb(wood,[base+UP*rand_span(.5,.94),bend,arch,base+end-UP*.57],[.242,.209,.126,.021] if oak else [.153,.145,.079,.018],8,.79)
		if j%2==0:
			limb(wood,[arch,base+end.rotated(UP,.33)-UP*.43],[.065,.01],4,.72)

# Curl and twist each spray. Side normals follow the volume of the foliage,
# rather than changing with which side of the surface faces the viewer.
func fan(layer:Surface,start:Vector3,delta:Vector3,span:Vector3,sag:Vector3,normal:Vector3,
		tone:Color,slot:int,steps:=2):
	# Main boughs have a raised spine and two hanging wings. Peripheral
	# sprays carry a smaller bend to avoid a hard fold viewed from below.
	var rib:=layer==sprays and span.length()>(.49 if broad else .47)
	var u:=(slot%3)/3.
	var v:=.5*floorf(slot/3.) if broad else 0.
	var axis:=delta.normalized()
	var side:=span.normalized()
	# Anchor the close geometry to the bend of the textured shoot.
	if layer==sprays:
		var z:=side.cross(axis).normalized()
		var x:=axis.cross(z).normalized()
		var scale:=delta.length()
		var basis:=Basis(x*span.length()*2.06,delta,z*scale*.83)
		if broad:offsets.append_array(PackedInt32Array([sprays.pos.size(),detail.pos.size()]))
		origins.append(start+delta*.52+sag)
		shoots.append([Transform3D(basis,start),sag,Color(tone.r,tone.g,tone.b)])
	var twist:=rand_span(-.43,.43)*(1. if broad else 1.55)
	for j in steps+1:
		var t:=float(j)/steps
		var center:=start+delta*t+sag*(4.*t*(1.-t))
		var across:=span.rotated(axis,twist*t)
		if not broad:across*=1.-.115*t*t
		var n:=(normal+axis*(t-.34)*.41).normalized()
		if broad:
			var spread:=Vector3(center.x,.52*(center.y-6.9),center.z).normalized()
			n=(normal*.61+spread*.67+axis*(.22+t*.17)+UP*.24).normalized()
		var gain:=.58+.56*t if broad else .52+.58*t
		var packed:=Color(tone.r*gain,tone.g*gain,tone.b*gain,1.)
		var row:=v+lerpf(.997,.003,t)*(.5 if broad else 1.)
		if rib:
			var hang:=UP*span.length()*(.1+.42*sin(PI*t))
			if broad:
				var fold:=across.normalized().cross(axis)
				hang=fold*span.length()*(.12+.24*sin(PI*t))
			for m in 3:
				var flank:=float(m-1)
				var k:=layer.pos.size()
				layer.pos.append(center+across*flank-hang*absf(flank))
				layer.tint.append(packed)
				var shaping:=side*flank*.54+UP*(.27-.51*absf(flank))
				if broad:shaping=side*flank*.34+UP*(.13-.18*absf(flank))
				layer.norm.append((n+shaping).normalized())
				layer.uv.append(Vector2(u+.1666+flank*.1655,row))
				if m and j:
					layer.idx.append_array(PackedInt32Array([k-4,k-3,k-1,k-1,k-3,k]))
		else:
			layer.strip(center-across,center+across,n,u+.001,u+.332,row,packed,j==0)
			var k:=layer.norm.size()-2
			var turn:=.32 if broad else .42
			layer.norm[k]=(n-side*turn).normalized()
			layer.norm[k+1]=(n+side*turn).normalized()

func conifer(kind:int):
	var old:=kind==2
	var h:=rand_span(18.2,21.4) if old else rand_span(15.1,16.85)
	var lean:=radial(phase)*(rand_span(.62,1.38) if old else rand_span(.22,.84))
	if kind==3:
		lean*=1.73
		h=15.4+form*.54
	var bow:=radial(phase+1.67)*rand_span(.12,.36)
	var core:=[]
	var radii:=[]
	for y:float in [-.79,.01,.38,1.,1.9,3.,4.25,5.6,7.,8.4,9.8,11.,12.4,13.6,14.65,h]:
		var t:=maxf(0.,y/h)
		core.append(lean*t+bow*sin(6.*t)+UP*y)
		var radius:=.287*pow(1.-t,.73)+.014+.20*(1.-smoothstep(-.42,.84,y))
		if old:radius*=1.24+.18*smoothstep(.21,.55,t)
		radii.append(radius)
	limb(wood,core,radii,19 if old else 14,.88,true)
	buttresses(core[1])
	var bottom:float=[.109,.242,.45+.073*form,1.][kind]+rand_span(-.025,.052)
	# Short, broken spurs below the live crown, forked on older snags.
	for j in int(8.+bottom*36.):
		var t:=rand_span(.052,minf(bottom+.057,.98))
		var a:=lean*t+bow*sin(6.*t)+UP*(h*t)
		var out:=radial(j*2.4+phase+rand_span(-.45,.45))
		var l:=rand_span(.28,1.12)*(1.41*smoothstep(.08,.42,t)+.26 if kind==3 else 1.)
		if old:
			if t<.155:continue
			l*=smoothstep(.13,.61,t)*1.7+.24
		var joint:=a+(out-UP*rand_span(.03,.48))*l*.61
		var tip:=joint+(out+UP*rand_span(-.35,.57))*l*.41
		limb(wood,[a,joint,tip],[.048,.023,.004],3,.66)
		if l>.77:
			limb(wood,[joint,joint+(out.rotated(UP,.72)-UP*.59)*l*.35],[.021,.003],3,.6)
	if kind==3:
		# Splintered remains of the leader and a strip of hanging sapwood.
		for i in 5:
			var dir:=radial(phase+2.4*i)
			var heel:Vector3=core[-2]+dir*.042
			limb(wood,[heel,core[-1]+dir*.065+UP*rand_span(-.42,.37)],[.031,.003],4,.94)
		return
	if kind==0:bottom+=.085
	limb(distant,[core[0],core[8],core.back()],[.335,.19,.015],4,.8)
	var width:float=[2.91,3.18,4.19][kind]*[1.08,.89,1.0][form]
	var count:=int((1.-bottom)*(147. if old else 110.))
	var heavy:=rand_span(.24,.50)
	for j in count:
		var f:=(j+rand_span(.03,.96))/count
		# Successive years form uneven whorls, with more light between
		# them near the foot of the tree. Keep the upper leader compact.
		var ring:=f*(14.+form)+.11*sin(9.*f+phase)
		var t:=lerpf(bottom,.994,f)+.0064*sin(TAU*ring)*(1.-f)
		var a:=lean*t+bow*sin(6.*t)+UP*(t*h)
		var theta:=phase+j*2.4+rand_span(-.48,.48)
		var out:=radial(theta)
		var side:=out.cross(UP)
		var fullness:=1.-pow(f,1.31)
		# Broken whorls on the windward side. Retain longer boughs just
		# below a gap where light reaches deeper into the crown.
		fullness*=1.+.13*cos(phase+theta*.99+f*5.)+.105*sin(23.*f+phase)
		if old:
			# Boughs left on the lee side grow out into the canopy gap.
			var light:=cos(theta-phase+.48+f*2.)
			fullness=(1.-pow(f,1.82))*(.85+.21*light+.13*cos(4.*theta+phase))
			if light<-.61 and f<.42 and rand_span(0.,1.)<.55:continue
		# Laterals reach out in tiers below a fine upright leader. Vary
		# the reach independently of the branch count and stem taper.
		var shoulder:=smoothstep(.23,.68,f)*(1.-smoothstep(.82,1.,f))
		var length:=width*(.091+fullness+.123*shoulder)*rand_span(.68,1.13)
		length*=1.+.108*cos(theta*2.+f*8.)+.13*sin(f*31.+phase)
		length*=1.+.16*shoulder
		if kind==0:
			length*=.63+.37*smoothstep(.0,.21,f)
		var drop:=lerpf(-heavy,.26,f)+rand_span(-.21,.17)-.13*shoulder
		if old:drop+=.18
		# Raise the living tips on low, ground-sweeping branches.
		drop+=.27*(1.-smoothstep(2.8,5.6,a.y))
		var delta:=(out+side*rand_span(-.18,.18)+UP*drop)*length+UP*.12
		var droop:=(side*rand_span(-.083,.083)-UP*rand_span(.054,.18))*length
		var hinge:=a+delta*.5+droop
		if length>.86:
			limb(wood,[a,hinge,a+delta*.86+droop*.48],[minf(.016*length+.013,.061),.025,.004],3,.66)
		var half:=minf(.73,length*.304+.052)
		var span:=side.rotated(out,rand_span(-.65,.65))*half
		var shade:=rand_span(.73,1.15)*(.85+f*.36)
		var tint:=Color(.685,.741,.603)*shade
		tint=tint.lerp(tint*Color(1.23,1.08,.82),smoothstep(.47,.99,f))
		var slot:=rng.randi_range(0,2)
		var normal:=(out+UP*(.36+.65*f)).normalized()
		fan(sprays,a,delta,span,droop,normal,tint,slot)
		# Echo the primary boughs on the far slope, preserving each gap.
		fan(distant,a,delta,span*1.18+UP*half*.57,droop,normal,tint*.96,slot,1)
		# Pennant-shaped laterals hanging below the woody elbow. Keep
		# them on the intermediate model as well as the live crown.
		if length>.74 and j%4!=form:
			var saved:=rng.state
			var joint:=a+delta*.61+droop*.95
			var fall:=delta*.43-UP*half*(.72+.38*cos(theta+phase))
			var wing:=side*half*.43+UP*half*(.54 if j%2 else -.54)
			fan(sprays,joint,fall,wing,-UP*.09,normal,tint*.93,(slot+1)%3,1)
			fan(distant,joint,fall,wing*1.11,-UP*.09,normal,tint*.93,(slot+1)%3,1)
			rng.state=saved
		for k in (4 if length>1.29 else 2):
			var sign_side:=1. if k%2 else -1.
			var t0:=rand_span(.23,.41)+.34*float(k/2)
			var root:=a+delta*t0+droop*(4.*t0*(1.-t0))
			var branch:=out.rotated(UP,sign_side*rand_span(.48,1.06))
			var reach:=length*rand_span(.36,.57)*(1.18-t0*.61)
			var fall:=rand_span(-.77,.24)+.38*f
			var twig:=(branch+UP*fall)*reach
			var wing:=branch.cross(UP).rotated(branch,sign_side*rand_span(.47,1.42))*reach*.39
			var axis:=(branch+UP*rand_span(.08,.92)).normalized()
			# The outer pair carries the silhouette even at driving distance.
			var layer:=sprays if k<2 or (length>1.65 and k==2) else detail
			fan(layer,root,twig,wing,-UP*reach*.115,axis,tint*rand_span(.82,1.21),k%3)
			if reach>.44:
				var point:=root+twig*.51-UP*reach*.11
				var cascade:=(branch*.44-UP*rand_span(.18,.81))*reach
				var pendant:=sprays if k==0 and j%3!=0 else detail
				fan(pendant,point,cascade,wing.rotated(branch,1.3)*.58,-UP*.024,axis,tint,k%3,1)
		if length>.74:
			# The last small sprays sit obliquely across the end of the branch.
			for sign_side:float in [-1.,1.]:
				var root:=a+delta*.78+droop*.6864
				var shoot:=delta*.235+(side*sign_side-UP*.45)*half*.32
				var saved:=rng.state
				fan(detail,root,shoot,(side*.36-UP*sign_side*.73)*shoot.length()*.52,
					-UP*.061,normal+side*.37*sign_side,tint*1.19,slot)
				if length>1.5:
					var pitch:=(out*.35+side*sign_side*.27-UP*.41)*half
					var joint:=a+delta*.59+droop*.9676
					fan(detail,joint,pitch,(out+side*sign_side*.41)*half*.31,
						-UP*.048,normal+side*.5*sign_side,tint,slot)
				rng.state=saved
	# A live terminal leader prevents the telltale bare spike above the top whorl.
	for j in 22:
		var q:=j/21.
		var axis:=radial(phase+j*2.4)
		var tip:=axis*rand_span(.23,.71)*(.69+q)+UP*rand_span(.21,.72)
		var span:=axis.cross(UP)*(.155+.16*q)
		var t:=1.-q*1.76/h
		var a:=lean*t+bow*sin(6.*t)+UP*(h*t)
		fan(sprays,a,tip,span,axis*.07,axis+UP,Color(.76,.89,.67),j%3)
		fan(distant,a,tip,span,axis*.07,axis+UP,Color(.67,.74,.61),j%3,1)

# Test in tree space once, when an archetype is built. Reserve the centre
# of each spray so adjacent branches cannot stamp masks through one another.
func reserve_spray(center:Vector3,extent:float) -> bool:
	var cell:=Vector3i((center*2.36).floor())
	for x in range(cell.x-1,cell.x+2):
		for y in range(cell.y-1,cell.y+2):
			for z in range(cell.z-1,cell.z+2):
				var key:=Vector3i(x,y,z)
				if not occupied.has(key):continue
				var other:Vector4=occupied[key]
				var gap:=extent+other.w
				if center.distance_squared_to(Vector3(other.x,other.y,other.z))<gap*gap:return false
	if occupied.has(cell):return false
	occupied[cell]=Vector4(center.x,center.y,center.z,extent)
	return true

func cottonwood(kind:int):
	var tint:Color=[Color(.191,.29,.092),Color(.366,.195,.06),Color(.302,.333,.104)][kind]
	var arc:=radial(phase)*rand_span(.57,1.26)
	var reach:float=[1.17,.94,1.27][form]
	if oak:reach*=1.21
	var core:=[]
	var radii:=[]
	for y:float in [-.7,.0,.36,.87,1.52,2.33,3.18,4.14,5.3,6.6,7.75,9.16,10.4]:
		var t:=maxf(0.,y/10.4)
		var wander:=arc.rotated(UP,2.15+sin(y*.86))*t*.64
		var bow:=arc.rotated(UP,1.38)*(.147*sin(y*1.31+phase)*smoothstep(.0,1.85,y))
		core.append(UP*y+arc*(t+.155*sin(y*1.23))+wander+bow)
		var flare:=1.-smoothstep(-.52,.87,y)
		var radius:=.246*pow(1.-t,.79)+.021+.211*flare
		if oak:
			radius=.363*pow(1.-t,1.07)+.023+.31*flare+.061*exp(-pow(absf(y-2.68),2.))
			core[-1]+=arc.rotated(UP,phase+y*.53)*smoothstep(1.6,6.4,y)*.66
		radii.append(radius)
	limb(wood,core,radii,18,.91,true)
	# Carry the same trunk and every major fork into the distant crown.
	# Keep the generator state identical for close geometry and collisions.
	var state:=rng.state
	limb(distant,[core[0],core[5],core[8],core.back()],[radii[1],radii[5],radii[8],.02],5,.91)
	rng.state=state
	buttresses(core[1])
	# The scaffold bends back toward the light. Every secondary grows
	# from an actual point along a parent segment, including the low limbs.
	var count:int=[16,18,15][form]
	for j in count:
		var u:=(j+rand_span(.1,.89))/count
		var at:=4.93+6.87*u+.29*sin(phase+j*2.4)*(1.-u)
		if oak:at=4.86+6.83*pow(u,1.26)
		var i:=int(at)
		var start:Vector3=core[i].lerp(core[i+1],at-i)
		var theta:=phase+j*2.4+rand_span(-.47,.47)
		var out:=radial(theta)
		var right:=out.cross(UP)
		# Broad lower arms, irregular sunward gaps, then steep leaders.
		var lobe:=sin(theta*2.+phase+u*2.2)
		var length:=(1.-.56*u*u)*rand_span(2.65,3.95)*reach*(1.+.166*lobe)
		var lift:=(rand_span(.29,.74)+u*.66)/reach
		var curve:=sin(phase*2.1+j*2.4)
		var drift:=sin(j*4.17+phase)
		var radius:=minf(radii[i]*.79,.138-.063*u)*rand_span(.82,1.08)
		if oak:
			radius=minf(radii[i]*.84,.174-.112*u)*rand_span(.87,1.07)
			lift+=.09+(.49 if j%4==2 else 0.)
		var elbow:=start+(out*.32+right*(rand_span(-.14,.14)+drift*.14)+UP*(.34*lift+curve*.065))*length
		var mid:=start+(out*.63+right*(rand_span(-.11,.11)+drift*.14)+UP*(.56*lift-curve*.061))*length
		var end:=start+(out+right*rand_span(-.26,.26)+UP*lift)*length
		state=rng.state
		limb(distant,[start,elbow,end],[radius*1.2,radius*.83,.014],3,.87)
		rng.state=state
		var collar:=start.lerp(elbow,.287)+UP*radius*.61
		var crown_base:=elbow
		if oak:
			# Each heavy arm turns up from a short collar, sags under its
			# weight and divides into a pair of offset, sunward leaders.
			var rise:=collar.lerp(elbow,.64)+UP*.087+right*.091*curve
			var knuckle:=elbow.lerp(mid,.43)-UP*.123+right*.11*drift
			var wrist:=mid.lerp(end,.53)+right*.18*curve-UP*.091
			limb(wood,[start-UP*.14,collar,rise,elbow,knuckle,mid,wrist,end],
				[radius*1.56,radius*1.16,radius*.95,radius*.92,radius*.78,radius*.58,radius*.33,.012],10,.89)
			var arm:=out.rotated(UP,signf(curve)*rand_span(.66,1.12))
			var fork:=knuckle+length*(arm*.27+UP*rand_span(.12,.34))
			var bud:=fork+length*(arm*.19+out*.15+UP*rand_span(.04,.42))
			limb(wood,[knuckle,knuckle.lerp(fork,.37)+UP*.19,fork,fork.lerp(bud,.61)-UP*.15,bud],
				[radius*.74,radius*.59,radius*.44,radius*.26,.007],8,.86)
			crown_base=fork
			# The main leader continues beyond the fork with a torn, dry spur.
			var stub:=mid+right*drift*.57+out*.36-UP*.19
			limb(wood,[mid,stub,stub+out*.48+UP*.17],[.049,.026,.003],5,.82)
			for n in 3:
				var d:=out.rotated(UP,n*1.6-.62)
				var toe:=stub+d*rand_span(.22,.58)+UP*rand_span(-.37,.14)
				limb(wood,[stub,stub.lerp(toe,.4)+right*.077,toe],[.014,.008,.001],3,.81)
			# Keep the second fork in the same branch network as the trunk.
			elbow=knuckle
			for n in 6:
				var d:=(arm+radial(n*2.4)+UP*rand_span(-.47,.85)).normalized()
				fan(sprays,fork.lerp(bud,n*.2),d*1.03,d.cross(UP).normalized().rotated(d,n*.88)*.54,-UP*.14,arm+UP*.64,tint,n%5)
		else:
			limb(wood,[start,collar,elbow,mid,end],[radius*1.36,radius,radius*.79,radius*.53,.009],7,.82)
		# Side shoots soften the fork and break up the space beneath the crown.
		if j<8 and j%3!=1:
			var saved:=rng.state
			var knee:=elbow.lerp(mid,.26)
			var axis:=out.rotated(UP,rand_span(.71,1.54)*signf(drift))
			var fork:=knee+axis*.46+UP*rand_span(-.23,.31)
			var bud:=fork+axis*.36+out*.287+UP*rand_span(-.38,.47)
			limb(wood,[knee,fork,bud],[.044,.019,.005],4,.78)
			for k in 5:
				var off:=axis.rotated(UP,k*.78-1.51)
				var shoot:=off*rand_span(.32,.86)+UP*rand_span(-.41,.33)
				var span:=off.cross(UP).rotated(off,rand_span(-1.27,1.27))*.32
				fan(sprays,fork.lerp(bud,k*.25),shoot,span,UP*.056,off+UP*.52,tint*.81,3+k%2)
			rng.state=saved
		var shade:=rand_span(.73,1.13)*(.89+u*.29)
		var harvest:=Color(1.+.19*lobe,1.-.06*lobe,1.-.22*lobe)
		for k in 7:
			# Open a window at the base of alternate limbs. End buds grow
			# in the direction of their twig, side buds have a looser spread.
			if k==0 and j%3!=0:continue
			var f:=.085+.915*(k+rand_span(.14,.92))/7.
			if k==6:f=1.
			var base:=elbow.lerp(mid,f*2.) if f<.5 else mid.lerp(end,f*2.-1.)
			if oak and k<2:base=elbow.lerp(crown_base,.32+.45*k)
			var turn:=out.rotated(UP,rand_span(.52,1.37)*(1. if k%2 else -1.))
			var branch:=turn+UP*rand_span(-.18,1.21)
			var size:=rand_span(.77,1.62)*(1.18-.47*f)
			var split:=base+(branch*.58+out*.13+right*.093*lobe-UP*.16)*size
			var point:=base+branch*size
			limb(wood,[base,split,point],[.057,.026,.004] if oak else [.039,.022,.004],5,.81)
			var cluster:=(point-start).normalized()
			var color:=tint*harvest*shade*rand_span(.77,1.23)
			for m in 6:
				var origin:=split.lerp(point,m*.2)
				if m==0:origin=base.lerp(split,.79)
				var spread:=radial(m*2.4+theta+f*3.)+UP*rand_span(-.62,.44)
				var axis:=(spread*.86+branch.normalized()*(.64+.20*m)+UP*(-.18+.34*u)).normalized()
				var length2:=rand_span(.81,1.35)
				var side:=axis.cross(UP).normalized().rotated(axis,rand_span(-1.41,1.41))
				var normal:=(cluster*.95+spread*.45+UP*.29).normalized()
				var sag:=-UP*length2*rand_span(.063,.216)
				var tone:=color*rand_span(.78,1.31)
				var delta:=axis*length2
				var slot:=rng.randi_range(0,4)
				if not reserve_spray(origin+delta*.61+sag,.171*length2):continue
				fan(sprays,origin,delta,side*length2*.48,sag,normal,tone,slot)
				if m%3==k%3:
					state=rng.state
					fan(distant,origin+sag-delta*.30,delta*1.60,side*length2*.91,sag,normal,tone,slot,1)
					rng.state=state
				# A short woody rachis joins the main twig even at glancing angles.
				var hinge:=origin+delta*.5+sag
				var saved:=rng.state
				limb(wood,[origin,hinge,origin+delta*.79+sag*.664],[.013,.007,.0015],3,.76)
				if m%2:rng.state=saved
				if m%2 or m==0:continue
				# Drooping peripheral twigs carry free leaves outside the clump.
				var node:=origin+delta*.5+sag
				var sprig:=(axis+side*rand_span(-1.29,1.29)-UP*.47).normalized()*rand_span(.51,.82)
				var wing:=side.rotated(axis,1.28)*sprig.length()*.54
				fan(detail,node,sprig,wing,UP*.093,normal,tone*1.12,rng.randi_range(3,4))
				for b in 2:
					var s:=.58+.31*b
					var stalk:=node+sprig*s+UP*(.093*4.*s*(1.-s))
					var leaf:=(sprig+wing*(1.56 if b%2 else -1.56)).normalized()
					leaf=leaf.rotated(side,rand_span(-.62,.29))*rand_span(.081,.14)
					var folded:=leaf.cross(UP).rotated(leaf.normalized(),rand_span(-1.2,1.2))*.44
					fan(detail,stalk,leaf,folded,UP*.016,normal,tone*1.26,5)
	# Old broken limbs. The swollen collar and split tips project beyond
	# the silhouette even when the tree is seen against the sun.
	for j in 5:
		var i:=3+j
		var base:Vector3=core[i].lerp(core[i+1],rand_span(.13,.73))
		var out:=radial(phase+2.4*j+rand_span(-.48,.48))
		var shoulder:=base+out*float(radii[i])*.94
		var knot:=shoulder+out*.087+UP*.053
		var tip:=knot+out*rand_span(.028,.125)+UP*rand_span(.012,.125)
		limb(wood,[base-UP*.08,shoulder,knot,tip],[.104,.083,.05,.026],7,.76)
		if j==2:
			var finish:=tip+out*.45+UP*.48
			limb(wood,[knot,tip,finish],[.056,.026,.004],4,.72)
			for m in 5:
				var turn:=out.rotated(UP,m*1.15)
				var axis:=turn*.27+UP*rand_span(.03,.28)
				fan(detail,tip.lerp(finish,m*.25),axis,turn.cross(UP)*.143,UP*.027,turn+UP*.32,tint*.92,m)

	if form!=1 or kind==0:climbers(core,radii)

# Small radial sprays growing out of the damp flutes and along the bole.
# Use a separate near mesh so none of this adds work to the shadow passes.
func climbers(core:Array,radii:Array):
	for vine in (7 if oak else 3):
		var angle:=phase+vine*2.22
		var height:=rand_span(.96,2.12) if vine%3 else rand_span(2.69,4.36)
		var n:=int(height*15.)
		var last:=Vector3.ZERO
		for i in n:
			var t:=float(i)/n
			var y:=.08+height*t
			var j:=1
			while core[j+1].y<y:j+=1
			var f:=inverse_lerp(float(core[j].y),float(core[j+1].y),y)
			var centre:Vector3=core[j].lerp(core[j+1],f)
			var dir:=radial(angle+.64*t+.18*cos(y*5.13+phase))
			var radius:=lerpf(radii[j],radii[j+1],f)
			var base:=centre+dir*(radius+.021+.029*cos(t*5.+angle))
			if i:limb(ivy,[last,base],[.007,.006],3,.73)
			last=base
			if rand_span(0.,1.)<.23+.14*sin(phase+y*4.):continue
			var across:=dir.cross(UP)
			var side:=1. if i%2 else -1.
			var spread:=(dir*.48+across*side*rand_span(.32,.86)-UP*rand_span(.24,.91)).normalized()
			var blade:=rand_span(.075,.155)*(1.-.46*t)
			var join:=base+dir*.016+spread*.026
			limb(ivy,[base,join],[.003,.002],3,.61)
			var width:=spread.cross(dir+UP*.55).normalized()
			var top:=width.cross(spread).normalized().rotated(spread,.55*sin(y*8.12+angle))
			width=spread.cross(top).normalized()
			var tone:=Color(.031,.066,.018).lerp(Color(.124,.178,.039),rand_span(0.,.91))
			for row in 6:
				var v:=row*.2
				var span:=.49+.074*sin(y*17.+v*7.)
				var center:=join+blade*(spread*v-UP*v*v*.28)
				for k in 3:
					var wing:=float(k-1)
					var point:=center+blade*(width.rotated(spread,v*.45*cos(y*11.))*wing*span-top*absf(wing)*.145*sin(PI*v))
					var index:=ivy.pos.size()
					ivy.pos.append(point)
					ivy.norm.append((top+width*wing*.32+spread*.27*v).normalized())
					ivy.uv.append(Vector2(2.+float(k)*.5,v))
					ivy.tint.append(tone*(.55+.5*v))
					if row and k:
						ivy.idx.append_array(PackedInt32Array([index-4,index-3,index-1,index-1,index-3,index]))

# Integrate a small skylight column above each shoot. This runs once per
# tree form, shared by every planted copy and both representations of a twig.
func bake_exposure():
	const WIDTH=26
	const DEPTH=22
	const PLANE=WIDTH*WIDTH
	var field:=PackedFloat32Array()
	field.resize(PLANE*DEPTH)
	var cells:=PackedInt32Array()
	for i in origins.size():
		var p:Vector3=origins[i]
		var x:=clampi(roundi(p.x*1.38)+13,1,WIDTH-2)
		var z:=clampi(roundi(p.z*1.38)+13,1,WIDTH-2)
		var y:=clampi(roundi(p.y*1.38),0,DEPTH-2)
		var center:=x+z*WIDTH+y*PLANE
		cells.append(center)
		var weight:float=shoots[i][0].basis.y.length_squared()
		for u in range(-1,2):
			for v in range(-1,2):
				field[center+u+v*WIDTH]+=weight/(1.+2.5*(u*u+v*v))
	for j in range(field.size()-PLANE-1,-1,-1):
		field[j]+=.91*field[j+PLANE]
	offsets.append_array(PackedInt32Array([sprays.pos.size(),detail.pos.size()]))
	for i in cells.size():
		var amount:=field[cells[i]+PLANE]
		var exposure:=.51+.49*exp(-.115*amount)
		shoots[i][2].a=exposure
		for j in range(offsets[i*2],offsets[i*2+2]):
			var value:=sprays.tint[j]
			value.a=exposure
			sprays.tint[j]=value
		for j in range(offsets[i*2+1],offsets[i*2+3]):
			var value:=detail.tint[j]
			value.a=exposure
			detail.tint[j]=value
