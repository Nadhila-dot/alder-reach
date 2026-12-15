extends RefCounted
# Low woody growth on disturbed banks and along the drip line of mature
# trees. The bank and the plant share one field of accumulated shelter.
const Land=preload("res://scripts/land.gd")
const Surface=preload("res://scripts/botany.gd").Surface
const SIDE=1152
const DENSITY=SIDE/432.
var occlusion:=PackedByteArray()
var rng:=RandomNumberGenerator.new()
var colony:=FastNoiseLite.new()

# Compact, soft contact shadows. Combine overlapping screens of foliage
# as partial occluders rather than adding independent black circles.
func stamp(p:Vector2,size:float,strength:float):
	var center:=(p+Vector2.ONE*216.)*DENSITY-Vector2.ONE*.5
	var radius:=maxf(1.,size*DENSITY)
	var inv:=1./(radius*radius)
	for y in range(maxi(0,ceili(center.y-radius)),mini(SIDE,floori(center.y+radius)+1)):
		var dy:=(y-center.y)*(y-center.y)
		for x in range(maxi(0,ceili(center.x-radius)),mini(SIDE,floori(center.x+radius)+1)):
			var f:=1.-(dy+(x-center.x)*(x-center.x))*inv
			if f<=0.:continue
			var k:=y*SIDE+x
			occlusion[k]+=int((255-occlusion[k])*strength*f*f)

# A bed of exposed granite breaks into shorter blocks along its strike.
# Use the same elevation and clearance samples for the rock and collision.
func seams(world):
	var land:Land=world.land
	rng.seed=31092
	colony.seed=816
	colony.frequency=.056
	colony.fractal_octaves=3
	for i in 4200:
		var p:=Vector2(rng.randf_range(-194.,193.),rng.randf_range(-193.,182.))
		var rise:=gradient(land,p)
		var grade:=rise.length()
		if grade<.22 or grade>.94 or land.height(p)<3.:continue
		if colony.get_noise_2dv(p)+.71*grade<.55:continue
		var up:=rise.normalized()
		var across:=up.orthogonal()
		var length:=rng.randf_range(1.1,2.62)
		var bearing:=-across.angle()+rng.randf_range(-.24,.24)
		for j in rng.randi_range(3,6):
			var scale_factor:=length if not j else length*rng.randf_range(.27,.77)
			var q:=p if not j else p+length*(across*rng.randf_range(-2.1,2.1)-up*rng.randf_range(.18,1.57))
			var h:=land.height(q)
			if land.road(q)<5.5+scale_factor or h<1.1 or land.shelf_distance(q)<scale_factor+3.:continue
			if Land.BRIDGE.grow(6.).has_point(q) or not land.clear(q,scale_factor*.86,h-.7):continue
			var size:=Vector3(1.22,rng.randf_range(.8,1.27),.78)*scale_factor
			var yaw:=bearing+rng.randf_range(-.27,.27)
			var basis:=Basis(Vector3.UP,yaw).scaled_local(size)
			var drop:=.0
			for axis:Vector3 in [basis.x,basis.z]:
				var offset:=Vector2(axis.x,axis.z)*.76
				drop=maxf(drop,h-minf(land.height(q+offset),land.height(q-offset)))
			var sink:=maxf(.19*size.y,drop-.18*size.y)
			var top:=.68*size.y-sink
			if top<.16*scale_factor:continue
			world.place("rock_moss_set_012",q,size,yaw,-sink)
			if top>.24:land.obstacle(q,.86*scale_factor,h+top)

func gradient(land:Land,p:Vector2)->Vector2:
	return Vector2(land.height(p+Vector2.RIGHT)-land.height(p-Vector2.RIGHT),
		land.height(p+Vector2.DOWN)-land.height(p-Vector2.DOWN))*.5

# Coarse grasses follow the brows of open banks. Larger bushes settle in
# pockets downhill of the outcrops. Break up the intervening open soil.
func heath(world,taken:Dictionary):
	var land:Land=world.land
	rng.seed=19282
	colony.seed=9471
	colony.frequency=.081
	for i in 11900:
		var p:=Vector2(rng.randf_range(-195.,195.),rng.randf_range(-193.,185.))
		if land.height(p)<1.2 or land.road(p)<6.4:continue
		var rise:=gradient(land,p)
		var grade:=rise.length()
		if grade<.115 or grade>1.05:continue
		var field:=colony.get_noise_2dv(p)
		if field+.48*grade<.19:continue
		var up:=rise.normalized()
		var across:=up.orthogonal()
		var shade:=land.sample(land.humus,p)
		var exposed:=clampf(.43+.36*grade+.31*field-.58*shade+.32*up.y,0.,1.)
		var tone:=Color(.64,.96,.94).lerp(Color(1.48,1.04,.55),exposed)
		var woody:=field>.17 or shade>.37
		var reach:=rng.randf_range(1.55,4.64)
		for j in rng.randi_range(7,16):
			var q:=p+across*rng.randf_range(-reach,reach)-up*rng.randf_range(-.91,1.73)
			var h:=land.height(q)
			if h<.83 or land.road(q)<4.62 or land.steep(q,.97) or not land.clear(q,.34,h-.22):continue
			if Land.BRIDGE.grow(2.).has_point(q) or land.shelf_distance(q)<1.8:continue
			var cell:=Vector2i((q/.82).floor())
			if taken.has(cell):continue
			taken[cell]=true
			var s:=rng.randf_range(.78,1.56)
			var yaw:=rng.randf()*TAU
			if woody and j<4:
				world.place("coppice",q,Vector3(s,s*(1.48-.61*grade),s),yaw,-.059,tone)
				stamp(q,s*1.6,.67)
			else:
				world.place("heath",q,Vector3(1.54*s,1.18*s,1.54*s),yaw,-.04,tone)
				stamp(q,s*.89,.34)

func prepare(world):
	seams(world)
	var land:Land=world.land
	rng.seed=920633
	colony.seed=731
	colony.frequency=.113
	colony.fractal_octaves=3
	occlusion.resize(SIDE*SIDE)
	for kind:String in world.groups.keys():
		var fir:=kind in ["pine0","pine1","pine2"]
		var tree:=fir or kind.begins_with("aspen")
		var rock:=kind.begins_with("rock_moss")
		if not tree and not rock and kind not in ["shrub_021","tree_stump_010","dead_tree_trunk0"]:continue
		for patch:Array in world.groups[kind].values():
			for i in range(0,patch.size(),2):
				var t:Transform3D=patch[i]
				var p:=Vector2(t.origin.x,t.origin.z)
				var radius:=t.basis.x.length()
				if tree:
					stamp(p,(5.3 if fir else 6.7)*radius,.44)
					stamp(p,1.72*radius,.68)
				else:
					stamp(p,radius*(1.8 if rock else 1.25),.78)
	# Lateral runners grow along contours. Vary the length and open gaps
	# within each band. Shorter, yellowing stems survive on dry shoulders.
	var taken:={}
	for i in 11700:
		var p:=Vector2(rng.randf_range(-195.,195.),rng.randf_range(-186.,183.))
		var d:=land.road(p)
		if d<3.58 or d>39. or Land.BRIDGE.grow(1.).has_point(p):continue
		var h:=land.height(p)
		if h<.32:continue
		var rise:=gradient(land,p)
		var grade:=rise.length()
		var gap:=colony.get_noise_2dv(p)
		var shade:=land.sample(land.humus,p)
		var wet:=1.-smoothstep(.7,7.,h)
		if grade>1.15 or gap+.26*wet+.31*shade+.58*grade<.34:continue
		var across:=rise.normalized().orthogonal()
		var count:=rng.randi_range(3,8)
		var age:=rng.randf_range(.54,1.24)
		for j in count:
			var q:=p+across*rng.randf_range(-2.65,2.65)+rise.normalized()*rng.randf_range(-.78,.78)
			var elevation:=land.height(q)
			if land.road(q)<3.19 or elevation<.34 or Land.BRIDGE.grow(1.).has_point(q):continue
			if land.steep(q,.99) or not land.clear(q,.27,elevation-.08):continue
			var cell:=Vector2i((q/.82).floor())
			if taken.has(cell):continue
			taken[cell]=true
			var dry:=clampf(.54+.32*grade+.32*gap-.41*wet-.42*shade,0.,1.)
			var s:=age*rng.randf_range(.58,1.27)
			var tone:=Color(.71,.98,.93).lerp(Color(1.2,.84,.45),dry)
			if j==0 and grade<.55 and shade<.74:s*=1.48
			world.place("coppice",q,Vector3(s,s*(1.13-.45*grade),s),rng.randf()*TAU,-.044,tone)
			stamp(q,s*1.3,.54)
			# Small scree fans collect below weathered seams. Stay below
			# ankle height so the existing traversal surface stays accurate.
			if grade>.53 and j%3==0:
				var r:=rng.randf_range(.11,.22)
				world.place("rock_moss_set_012",q,Vector3(r,r*.79,r),rng.randf()*TAU,-.24*r)
	heath(world,taken)
	land.shelter=occlusion

# A woody rosette with bent compound leaf sprays. Root every stem at the
# same point. Interior leaves face upward, outside canes arch over the bank.
func shrub()->ArrayMesh:
	rng.seed=4612
	var shoots:=Surface.new()
	var reduced:=PackedInt32Array()
	for i in 13:
		var angle:=2.4*i+rng.randf_range(-.32,.32)
		var out:=Vector3(cos(angle),0.,sin(angle))
		var side:=out.cross(Vector3.UP)
		var v:=i/13.
		var length:=rng.randf_range(.67,1.01)
		var delta:=(out*(.23+.62*v)+Vector3.UP*(1.19-.89*v))*length
		var span:=side.rotated(delta.normalized(),rng.randf_range(-.97,.97))*(.21+.14*v)
		var arch:=Vector3.UP*(.11+.22*v)+side*rng.randf_range(-.11,.11)
		# The last cell is a single leaf, never a metre-wide shrub spray.
		var slot:=i%5
		var u:=(slot%3)/3.
		var band:=.5 if slot>=3 else 0.
		var tint:=Color(.115,.238,.073).lerp(Color(.25,.329,.063),rng.randf())
		var start:=shoots.pos.size()
		for j in 4:
			var t:=j/3.
			var base:=delta*t+arch*(4.*t*(1.-t))
			var wing:=span.rotated(out,.43*t)
			var n:=(out*.7+Vector3.UP*(1.2-.44*t)).normalized()
			shoots.strip(base-wing,base+wing,n,u+.003,u+.33,band+.496-.492*t,tint*(.32+.83*t),j==0)
			shoots.norm[-2]=(n-side*.49).normalized()
			shoots.norm[-1]=(n+side*.49).normalized()
		if i%3!=2:
			for k in [0,1,4,4,1,5,4,5,6,6,5,7]:reduced.append(start+k)
	var mesh:=ArrayMesh.new()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/coppice.gdshader")
	mat.set_shader_parameter("leaves",preload("res://assets/flora/cottonwood.png"))
	mat.set_shader_parameter("light_map",preload("res://assets/flora/leaf_light.res"))
	shoots.add_to(mesh,mat,{.036:reduced})
	return mesh
