extends RefCounted

# World space uses X east and Z south. The road spline stores deck elevations.
const LOOP = [
	Vector3(-61,11,95), Vector3(-62,9,70), Vector3(-54,6.5,42),
	Vector3(-59,4,11), Vector3(-55,2.5,-23), Vector3(-67,5,-49),
	Vector3(-61,9,-82), Vector3(-36,6,-106), Vector3(-12,2.4,-114),
	Vector3(6,2.2,-114), Vector3(38,2.2,-114), Vector3(59,3,-114),
	Vector3(92,7,-89), Vector3(98,9,-53), Vector3(116,15,-14),
	Vector3(109,18,15), Vector3(113,16,50), Vector3(90,9,87),
	Vector3(78,5,117), Vector3(50,4,134), Vector3(15,7,126),
	Vector3(-19,12,142), Vector3(-50,13,127)
]
const SPUR = [
	Vector3(-62,9,70), Vector3(-79,11,44), Vector3(-106,15,33),
	Vector3(-132,21,45), Vector3(-158,24,28), Vector3(-147,22,-6),
	Vector3(-160,24,-37), Vector3(-140,20,-64), Vector3(-104,14,-64),
	Vector3(-80,11,-74), Vector3(-61,9,-82)
]
const STEP = 0.75
const HALF = 288
const RINGS = 108
const CENTRE = HALF + RINGS
const N = CENTRE * 2 + 1
const BRIDGE = Rect2(6,-117,32,6)
# The dense height field ends at 216 m. Keep the bumpers and wheel
# probes inside it, clear of the coarse mountain and skyline meshes.
const LIMIT = HALF * STEP - 3.0

var trails: Array[PackedVector3Array] = []
var heights := PackedFloat32Array()
var distances := PackedFloat32Array()
var canopy := PackedFloat32Array()
var humus := PackedFloat32Array()
var shelter:=PackedByteArray()
var shade_map:ImageTexture
var ground_materials:Dictionary[bool,ShaderMaterial]={}
var railway:RefCounted
var cells := {}
var noise := FastNoiseLite.new()
var crags := FastNoiseLite.new()

static func edge_distance(p:Vector2)->float:
	return LIMIT-maxf(absf(p.x),absf(p.y))

func _init(cache:Resource=null):
	if cache:
		heights=cache.get_meta("heights")
		distances=cache.get_meta("distances")
		canopy=cache.get_meta("canopy")
		if cache.has_meta("shelter"):shelter=cache.get_meta("shelter")
		trails.assign(cache.get_meta("trails"))
		return
	noise.seed = 34712
	noise.frequency = 1.0
	noise.fractal_octaves = 4
	crags.seed = 179
	crags.frequency = 1.0
	crags.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	crags.fractal_octaves = 3
	heights.resize(N*N)
	distances.resize(N*N)
	distances.fill(90.0)
	canopy.resize(N*N)
	humus.resize(N*N)
	_stamp(LOOP, true)
	_stamp(SPUR, false)
	_sculpt()
	_blend_fork()

# The nearest spline switches sides halfway between the two roads. Blend
# the exposed bank at that join, preserving both wheel tracks and shoulders.
func _blend_fork():
	for pass_index in 5:
		var previous:=heights.duplicate()
		for z in range(56,96):
			for x in range(-107,-72):
				var i:=CENTRE+x+N*(CENTRE+z)
				var weight:=smoothstep(1.93,3.15,distances[i])*(1.-smoothstep(6.4,8.,distances[i]))
				var p:=Vector2(x*STEP,z*STEP)
				var join:=1.-smoothstep(4.,8.,absf(p.x+64.+(60.-p.y)*.087))
				join*=smoothstep(42.,49.,p.y)*(1.-smoothstep(64.,71.,p.y))
				var average:=(previous[i-1]+previous[i+1]+previous[i-N]+previous[i+N])*.25
				heights[i]=lerpf(previous[i],average,weight*join*.89)

# Stamp each segment into a local band, retaining the closest grade and distance.
func _stamp(points: Array, loop: bool):
	var trail := PackedVector3Array()
	var n := points.size()
	var last := n if loop else n-1
	for i in last:
		var a: Vector3 = points[(i+n-1)%n] if i or loop else points[0]
		var b: Vector3 = points[i]
		var c: Vector3 = points[(i+1)%n]
		var d: Vector3 = points[(i+2)%n] if i+2<n or loop else points[n-1]
		for j in 12:
			trail.append(b.cubic_interpolate(c, a, d, j/12.0))
	trail.append(points[0] if loop else points[-1])
	trails.append(trail)
	for i in trail.size()-1:
		var p := trail[i]
		var delta := trail[i+1]-p
		var ab := Vector2(delta.x,delta.z)
		var inv := 1.0/ab.length_squared()
		var ix := roundi(p.x/STEP)+CENTRE
		var iz := roundi(p.z/STEP)+CENTRE
		for z in range(iz-28,iz+29):
			for x in range(ix-28,ix+29):
				var v := Vector2((x-CENTRE)*STEP-p.x,(z-CENTRE)*STEP-p.z)
				var t := clampf(v.dot(ab)*inv,0,1)
				var dist := (v-t*ab).length()
				var idx := z*N+x
				if dist < distances[idx]:
					distances[idx] = dist
					heights[idx] = p.y+delta.y*t

func _axis(i:int) -> float:
	var j := i-CENTRE
	return STEP*j+signi(j)*pow(maxi(0,absi(j)-HALF),2)*0.11

func channel(z:float) -> float:
	var upstream:=smoothstep(3.,21.,absf(z+114.))
	return 22.+upstream*(6.8*sin(z*.115)+3.35*sin(z*.218))

func _sculpt():
	var axes := PackedFloat32Array()
	for i in N:
		axes.append(_axis(i))
	for row in N:
		var z := axes[row]
		var center := channel(z)
		for col in N:
			var x := axes[col]
			var k := row*N+col
			var r := sqrt(x*x+z*z)
			var broad := noise.get_noise_2d(x*.012,z*.012)
			var fine := noise.get_noise_2d(x*.077,z*.077)
			var mass := crags.get_noise_2d(x*.0036,z*.0036)
			var base := 6.0+10.0*broad+1.4*fine
			# Uneven shoreline and a narrow channel continuing beneath the bridge.
			var lake := Vector2((x-14.0)*1.23,(z-4.0)*.92).length()-79.0+9*broad+2*fine
			var inlet := absf(x-center)-6.25+fine*2.8+broad*1.4
			inlet = maxf(inlet,absf(z+114)-56.0)
			lake = minf(lake,inlet)
			var h := lerpf(clampf(lake*.32,-10,12),base,smoothstep(0,40,lake))
			h += smoothstep(80,158,-x)*15 + smoothstep(86,140,x)*10
			h += smoothstep(82,136,z)*5
			var gorge:=smoothstep(112.,154.,-z)*(1.-smoothstep(25.,70.,absf(x-center)))
			h += gorge*smoothstep(4.,20.,inlet)*(14.+mass*8.+broad*7.)
			h += smoothstep(60.,83.,-x)*smoothstep(35.,92.,z)*smoothstep(142.,181.,200.-absf(z-84.))*(7.+broad*5.)
			h += smoothstep(1.,7.,lake)*(.16*noise.get_noise_2d(x*.381,z*.381)+.73*fine)
			# The broken western escarpment separates the high trail from the shore.
			var ledge := smoothstep(0,12,-x-84.0+broad*12+fine*3+mass*4)
			ledge *= smoothstep(0,24,x+136)*smoothstep(0,28,66-absf(z+9))
			h += ledge*(24+11*mass+9*broad)
			var edge := smoothstep(155,290,r+25*broad)
			h += edge*(31+15*mass+17*broad)
			# A wooded foothill, a folded high ridge, then a second, more distant divide.
			# Leave a low saddle in the northeast for light down the valley.
			if r>205.:
				var az:=atan2(x,-z)
				var notch:=smoothstep(.06,.44,absf(az-.49))
				var fold:=crags.get_noise_2d(x*.00143+34.,z*.00143)
				var spine:=478.+74.*sin(az*6.)+44.*mass
				var shoulder:=maxf(0.,1.-absf(r-spine)/220.)
				var peaks:=.67+.19*cos(az*11.+1.37)+.09*sin(az*24.)
				h=lerpf(h,39.+broad*9.+mass*10.,smoothstep(219.,325.,r))
				h+=smoothstep(220.,358.,r)*(.23+.77*notch)*shoulder*(128.*peaks+60.*fold+22.*mass+7.*fine)
				h+=smoothstep(535.,884.,r)*(.27+.73*notch)*(153.+50.*fold+33.*mass+35.*sin(az*8.))
			# Gravel beds have a slight crown and two worn wheel grooves.
			var dist := distances[k]
			var grade := heights[k]+.088*fine+.048*broad-.054*smoothstep(.65,1.25,dist)
			grade+=smoothstep(1.68,4.5,dist)*(.29+.24*fine+.23*broad)
			grade -= .134*(1.0-smoothstep(.0,.59,absf(dist-.96)))
			grade += (.031*fine+.038*noise.get_noise_2d(x*.63,z*.63))*smoothstep(.15,2.4,dist)
			var carve := 1.0-smoothstep(3.25,14.0,dist)
			if absf(z+114)<18:
				var opening := (1.0-smoothstep(12.0,16.0,absf(x-22))) * (1.0-smoothstep(9.0,18.0,absf(z+114)))
				carve *= 1.0-opening
			heights[k] = lerpf(h,grade,carve)
			if absf(x-22.)<16.9 and absf(z+114.)<3.5:
				heights[k]=minf(2.16,heights[k])
			# Head pool and feeder run from the cataract into the Narrows.
			if x>20. and x<74. and z < -118.:
				var pool:=Vector2((x-46.)*.68,z+126.).length()-4.6
				var feeder:=maxf(absf(z+126.+1.8*sin(x*.21))-2.85,absf(x-36.)-11.)
				var bank:=minf(pool,feeder)+fine*.94
				var inlet_h:=clampf(bank*.56,-2.2,3.0)
				heights[k]=lerpf(heights[k],minf(inlet_h,heights[k]),(1.-smoothstep(.0,4.2,bank))*smoothstep(4.,7.,-z-114.))
				var wall:=smoothstep(47.,54.,x)*(1.-smoothstep(55.,72.,x))
				wall*=smoothstep(118.,123.,-z)*(1.-smoothstep(133.,150.,-z))
				heights[k]+=wall*(13.+broad*3.+mass*2.6)
			var grove := noise.get_noise_2d(x*.023+73,z*.023+55)
			var west := smoothstep(65,131,-x)
			var clearing := smoothstep(26,60,Vector2(x+55,z-64).length())
			canopy[k] = clampf(.4+.66*grove+.53*west+.22*broad+.16*edge-.42*(1-clearing),0,1)

# Keep the original field for the distribution of the forest. Finish the
# actual surface after scattering so a local cut cannot reseed the valley.
const WEST=Rect2(-144,-81,85,158)
const NORTH=Rect2(12,-171,59,55)
const SHINGLE=Rect2(29,-126,14,6)

func settle():
	# Round the sharp transitions where the road cut meets the ridge.
	# The wheel tracks retain their original camber and height.
	for area in [WEST,NORTH]:
		var west:bool=area==WEST
		var cells_to_smooth:=PackedInt32Array()
		var weights:=PackedFloat32Array()
		for z in range(ceili(area.position.y/STEP),floori(area.end.y/STEP)+1):
			for x in range(ceili(area.position.x/STEP),floori(area.end.x/STEP)+1):
				var p:=Vector2(x,z)*STEP
				var k:=CENTRE+x+(CENTRE+z)*N
				var inset:Vector2=(p-area.position).min(area.end-p)
				var w:=smoothstep(0.,6.,minf(inset.x,inset.y))*smoothstep(3.3,5.6,distances[k])
				if w<=0.:continue
				if west:
					# A lower saddle above the northern fork, and a long
					# bedrock shoulder dropping in two steps to the lake.
					var fold:=noise.get_noise_2d(p.x*.045,p.y*.045)
					var toe:=-p.x-76.+2.8*sin(.111*p.y)+2.6*fold
					var rise:=.22*smoothstep(-4.,7.,toe)+.48*smoothstep(4.,10.,toe)+.30*smoothstep(9.,21.,toe)
					var ridge:=smoothstep(-66.,-31.,p.y)*(1.-smoothstep(16.,46.,p.y))
					var summit:=16.+17.*ridge+4.2*fold+1.9*sin(p.y*.19+p.x*.12)
					var relief:=6.+(summit-6.)*rise+fold
					# A traversable bench contours around the head of the
					# ridge. Leave an open overlook above the shoreline.
					var bench:=smoothstep(-120.,-102.,p.x)*(1.-smoothstep(-89.,-75.,p.x))
					bench*=smoothstep(-69.,-58.,p.y)*(1.-smoothstep(-30.,-8.,p.y))
					var grade:=18.+.084*(p.y+47.)-.132*(p.x+96.)+.92*fold
					grade+=.38*sin(p.x*.28+p.y*.16)+.21*sin(p.y*.47)
					relief=lerpf(relief,grade,bench)
					var shoulder:=smoothstep(-136.,-110.,p.x)*(1.-smoothstep(-79.,-70.,p.x))
					shoulder*=smoothstep(-71.,-58.,p.y)*(1.-smoothstep(20.,47.,p.y))
					heights[k]=lerpf(heights[k],relief,shoulder*w*smoothstep(3.3,8.,distances[k]))
					# The spur cuts diagonally across the escarpment. Carry a
					# sloping wooded terrace around the bend, instead of two
					# tall round shoulders dividing the road and its junction.
					var bench_weight:=smoothstep(-137.,-115.,p.x)*(1.-smoothstep(-74.,-61.,p.x))
					bench_weight*=smoothstep(-13.,29.,p.y)*(1.-smoothstep(56.,75.,p.y))
					var apron:=9.2+.158*(-p.x-66.)+.091*(53.-p.y)
					apron+=1.41*fold+.65*sin(p.x*.22+p.y*.135)+.24*noise.get_noise_2d(p.x*.23,p.y*.17)
					# Feather into the ridgeline over several tree lengths.
					# Keep the wheel tracks untouched while reducing cut height.
					var margin:=smoothstep(2.9,5.2,distances[k])
					heights[k]=lerpf(heights[k],apron,margin*bench_weight)
				else:
					var bank:=smoothstep(28.,33.,p.x)*(1.-smoothstep(39.,44.,p.x))
					bank*=smoothstep(-127.,-124.6,p.y)*(1.-smoothstep(-119.,-117.,p.y))
					# A shallow shingle beach between the pool and abutment.
					var beach:=.22+.238*(p.y+124.6)+.18*noise.get_noise_2d(p.x*.42,p.y*.38)
					heights[k]=lerpf(heights[k],beach,bank)
					w*=smoothstep(1.,3.,shelf_distance(p))
				cells_to_smooth.append(k)
				weights.append(w*.78)
		for pass_index in (12 if west else 4):
			var prev:=heights.duplicate()
			for j in cells_to_smooth.size():
				var k:=cells_to_smooth[j]
				var average:=(prev[k-1]+prev[k+1]+prev[k-N]+prev[k+N])*.25
				heights[k]=lerpf(prev[k],average,weights[j])
	# Weather the exposed cut from the toe uphill. Never move the tracks.
	# A short relaxation at the end rounds the transition to the upper rock.
	var bank_cells:=PackedInt32Array()
	for z in range(1,99):
		for x in range(-178,-82):
			var i:=CENTRE+x+N*(CENTRE+z)
			if distances[i]>3.02 and distances[i]<20.:bank_cells.append(i)
	for pass_index in 18:
		var old:=heights.duplicate()
		for i in bank_cells:
			var row:=float(i/N-CENTRE)*STEP
			var col:=float(i%N-CENTRE)*STEP
			var influence:=smoothstep(0.,11.,row)*(1.-smoothstep(60.,73.,row))
			influence*=smoothstep(-133.,-121.,col)*(1.-smoothstep(-73.,-62.,col))
			influence*=smoothstep(3.,4.,distances[i])*(1.-smoothstep(10.,19.,distances[i]))
			var bottom:=minf(minf(old[i-N],old[i+N]),minf(old[i-1],old[i+1]))
			var avg:=(old[i-N]+old[i+N]+old[i-1]+old[i+1])*.25
			var grade:=minf(old[i],bottom+.398)
			heights[i]=lerpf(old[i],lerpf(grade,avg,.28 if pass_index<15 else .91),influence)
	# The cascade spills over a solid lip, continuous with the pool floor.
	# Irregular buttresses frame the water on either side of the drop.
	for z in range(-196,-156):
		for x in range(57,82):
			var p:=Vector2(x,z)*STEP
			var k:=CENTRE+x+(CENTRE+z)*N
			var side:=absf(p.y+126.45)
			var flank:=smoothstep(3.55,6.6,side)
			var seam:=noise.get_noise_2d(p.x*.37,p.y*.29)
			var lip:=14.8+.65*sin(p.y*.81)+flank*(2.4+2.1*seam)
			var depth:=p.x+flank*(2.2+1.2*seam)+.38*seam
			var wall:=lip*(.31*smoothstep(46.2,49.6,depth)+.69*smoothstep(48.9,50.7,depth))
			var blend:=(1.-smoothstep(6.,9.,side))*(1.-smoothstep(52.,60.,p.x))
			heights[k]=lerpf(heights[k],maxf(heights[k],wall-.45),blend*smoothstep(44.,47.,depth))
	# Cut a tributary and weather the high bank into beds. Do this before
	# seating vegetation so collision, visual terrain and roots all agree.
	for z in range(-198,-159):
		for x in range(59,93):
			var p:=Vector2(x,z)*STEP
			var k:=CENTRE+x+(CENTRE+z)*N
			var y:=heights[k]
			var mask:=smoothstep(45.,52.,p.x)*(1.-smoothstep(61.,69.,p.x))
			mask*=smoothstep(-148.,-138.,p.y)*(1.-smoothstep(-127.,-120.,p.y))
			mask*=smoothstep(12.,18.,y)*smoothstep(6.,11.,distances[k])
			if mask<=0.:continue
			var beds:=noise.get_noise_2d(.14*p.x,.11*p.y)
			var drainage:=absf(p.y+126.64+1.24*sin(.38*p.x)+.64*beds)
			var eroded:=y+2.09*beds+.43*noise.get_noise_2d(.58*p.x,.41*p.y)
			var plate:=fposmod(eroded+.26*p.x-.17*p.y,3.78)
			eroded+=.65*(3.78*smoothstep(1.12,2.45,plate)-plate)
			var channel:=14.1+.039*(p.x-51.)+.22*beds
			var runoff:=1.-smoothstep(1.54,8.6,drainage)
			eroded=lerpf(eroded,minf(eroded,channel),runoff)
			heights[k]=lerpf(y,eroded,mask)
	raise_shelf()

# A low tongue of gravel across the eastern bank. Clear a walking line
# between the big stream boulders while keeping the rapids on both sides.
const SHELF_END=Vector2(22.33,-126.95)
const SHELF_START=Vector2(34.,-121.1)

func shelf_distance(p:Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p,SHELF_START,SHELF_END))

func raise_shelf():
	for z in range(CENTRE-176,CENTRE-155):
		for x in range(CENTRE+24,CENTRE+51):
			var point:=Vector2(_axis(x),_axis(z))
			var dist:=shelf_distance(point)
			if dist>2.62:continue
			var y:=.238+.065*noise.get_noise_2d(point.x,point.y)+.86*smoothstep(28.,35.,point.x)
			var k:=z*N+x
			heights[k]=maxf(heights[k],y-2.44*smoothstep(.64,2.63,dist))

func mesh_data() -> Array:
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var normals := PackedVector3Array()

	vertices.resize(N*N)
	colors.resize(N*N)
	normals.resize(N*N)

	for row in N:
		for col in N:
			var i := row*N+col
			vertices[i] = Vector3(_axis(col),heights[i],_axis(row))
			colors[i] = Color(minf(1,distances[i]/10.0),canopy[i],humus[i],1)

	for z in N:
		for x in N:
			var i := z*N+x
			var ew := vertices[mini(N-1,x+1)+z*N]-vertices[maxi(0,x-1)+z*N]
			var ns := vertices[mini(N-1,z+1)*N+x]-vertices[maxi(0,z-1)*N+x]
			normals[i] = ns.cross(ew).normalized()
	return [vertices,normals,colors]

# Keep every vertex along each patch edge, even next to a full-detail
# neighbour. Fan the perimeter cells into the coarser interior grid.
const PATCH=72
func terrain_lod(step:int)->PackedInt32Array:
	var result:=PackedInt32Array()
	var width:=PATCH+1
	for z in range(0,PATCH,step):
		for x in range(0,PATCH,step):
			var a:=z*width+x
			var b:=a+step
			var c:=b+step*width
			var d:=a+step*width
			if x!=0 and z!=0 and x+step!=PATCH and z+step!=PATCH:
				result.append_array(PackedInt32Array([a,b,d,d,b,c]))
				continue
			var center:=a+(width+1)*(step/2)
			for side in [[a,1,z==0],[b,width,x+step==PATCH],[c,-1,z+step==PATCH],[d,-width,x==0]]:
				var stride:int=1 if side[2] else step
				for k in range(0,step,stride):
					var i:int=side[0]+k*side[1]
					result.append_array(PackedInt32Array([center,i,i+stride*side[1]]))
	return result

# The two materials share textures. Keep a visited preset alive while cycling
# so going back through Low spec doesn't synchronously upload every map again.
func ground_material(low_spec:bool)->ShaderMaterial:
	if ground_materials.has(low_spec):return ground_materials[low_spec]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ground_lite.gdshader") if low_spec else preload("res://shaders/ground.gdshader")
	mat.set_shader_parameter("shelter",shade_map)
	for channel in ["grass_path_3","forest_leaves_03","grass_ground","forest_ground_04","rock_face_03","stony_dirt_path","rocky_trail","aerial_grass_rock"]:
		if low_spec and channel in ["grass_path_3","forest_leaves_03","stony_dirt_path"]:continue
		var path := "res://assets/surface/"+str(channel)
		mat.set_shader_parameter(channel,load(path+"_Diffuse.jpg"))
		if channel!="aerial_grass_rock" and (not low_spec or channel in ["rock_face_03","rocky_trail"]):
			mat.set_shader_parameter(channel+"_n",load(path+"_nor_gl.jpg"))
	ground_materials[low_spec]=mat
	return mat

func make_ground(cache:Resource=null,low_spec:=false) -> Node3D:
	var data:Array=cache.get_meta("terrain") if cache else mesh_data()
	if railway and cache:data=railway.update_mesh(data,self)
	var vertices:PackedVector3Array=data[0]
	var normals:PackedVector3Array=data[1]
	var colors:PackedColorArray=data[2]
	var mat:=ground_material(low_spec)

	# Independent patches keep the far peaks out of the local shadow cascades.
	var terrain := Node3D.new()
	terrain.name = "Moraine"
	var levels:={.095:terrain_lod(2),.23:terrain_lod(4),.52:terrain_lod(8)}
	var indices := PackedInt32Array()
	for z in PATCH:
		for x in PATCH:
			var a := z*(PATCH+1)+x
			var b := a+PATCH+1
			indices.append_array(PackedInt32Array([a,a+1,b,b,a+1,b+1]))
	for rz in range(0,N-1,PATCH):
		for rx in range(0,N-1,PATCH):
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var c := PackedColorArray()
			for row in range(rz,rz+PATCH+1):
				var k := row*N+rx
				v.append_array(vertices.slice(k,k+PATCH+1))
				n.append_array(normals.slice(k,k+PATCH+1))
				c.append_array(colors.slice(k,k+PATCH+1))
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = v
			arrays[Mesh.ARRAY_NORMAL] = n
			arrays[Mesh.ARRAY_COLOR] = c
			arrays[Mesh.ARRAY_INDEX] = indices
			var mesh := ArrayMesh.new()
			var outer:=maxi(absi(rz+PATCH/2-CENTRE),absi(rx+PATCH/2-CENTRE))>HALF
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],levels)
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = mat
			if outer:
				mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			terrain.add_child(mi)
	return terrain

func _grid(x:float) -> float:
	if absf(x)<=HALF*STEP:
		return CENTRE+x/STEP
	var a := (sqrt(STEP*STEP+.44*(absf(x)-HALF*STEP))-STEP)/.22
	return CENTRE+signf(x)*(HALF+minf(a,RINGS-1.001))

func sample(field:PackedFloat32Array,p:Vector2) -> float:
	var x := _grid(p.x)
	var z := _grid(p.y)
	var i := int(x)+int(z)*N
	var u := x-int(x)
	var v := z-int(z)
	if u+v<1:
		return field[i]*(1-u-v)+field[i+1]*u+field[i+N]*v
	return field[i+N+1]*(u+v-1)+field[i+1]*(1-v)+field[i+N]*(1-u)

func height(p:Vector2) -> float:
	if BRIDGE.has_point(p):
		return 2.2
	return sample(heights,p)

# Grade of the actual ground triangle, independent of physics step size.
func steep(p:Vector2,limit:float)->bool:
	if BRIDGE.has_point(p):return false
	var cell:=p/STEP+Vector2.ONE*CENTRE
	var x:=int(cell.x)
	var z:=int(cell.y)
	var i:=z*N+x
	var y:=heights[i] if cell.x-x+cell.y-z<1. else heights[i+N+1]
	var dx:=heights[i+1]-y
	var dz:=heights[i+N]-y
	return dx*dx+dz*dz>limit*limit*STEP*STEP

func road(p:Vector2) -> float:
	return sample(distances,p)

func at(p:Vector2) -> Vector3:
	return Vector3(p.x,height(p),p.y)

func obstacle(p:Vector2,radius:float,top:float):
	var cell := Vector2i((p/6).floor())
	var bucket: Array = cells.get_or_add(cell,[])
	bucket.append(Vector4(p.x,p.y,radius,top))

func clear(p:Vector2,radius:float,y:float) -> bool:
	var cell := Vector2i((p/6).floor())
	for i in range(cell.x-1,cell.x+2):
		for j in range(cell.y-1,cell.y+2):
			var bucket = cells.get(Vector2i(i,j))
			if bucket == null: continue
			for o: Vector4 in bucket:
				if y<o.w and p.distance_squared_to(Vector2(o.x,o.y)) < (o.z+radius)*(o.z+radius):
					return false
	return true

# One neighbourhood query for all four tires. Return each obstacle's
# rise above its own footing, independent of the direction of approach.
func drive_obstacles(p:Vector2,radius:float)->Array[Vector4]:
	var found:Array[Vector4]=[]
	var cell:=Vector2i((p/6).floor())
	for i in range(cell.x-1,cell.x+2):
		for j in range(cell.y-1,cell.y+2):
			var bucket=cells.get(Vector2i(i,j))
			if bucket==null:continue
			for o:Vector4 in bucket:
				var base:=Vector2(o.x,o.y)
				var reach:=o.z+radius
				if p.distance_squared_to(base)<reach*reach:
					found.append(Vector4(o.x,o.y,o.z,o.w-height(base)))
	return found

# A conservative height mesh for Godot's software occlusion buffer.
# Each shared vertex is below the minimum of all adjacent source cells,
# including the coarsest terrain LOD. Never bridge the river or a road cut.
func occluder()->OccluderInstance3D:
	var args:=OS.get_cmdline_user_args()
	if ClassDB.class_exists(&"AlderTerrainOcclusion") and "--script-forest" not in args and "--legacy-occluder" not in args:
		var solver=ClassDB.instantiate(&"AlderTerrainOcclusion")
		var surface:Array=solver.surface(heights,N,HALF,STEP)
		if surface.size()==2:return _occlusion_mesh(surface[0],surface[1])
	return coarse_occluder()

func coarse_occluder()->OccluderInstance3D:
	const SPAN=12
	const COUNT=2*HALF/SPAN
	var points:=PackedVector3Array()
	var triangles:=PackedInt32Array()
	for iz in COUNT+1:
		for ix in COUNT+1:
			var x:int=ix*SPAN-HALF
			var z:int=iz*SPAN-HALF
			var low:=INF
			for v in range(z-SPAN,z+SPAN+1):
				var offset:=(v+CENTRE)*N+CENTRE+x
				for u in range(-SPAN,SPAN+1):low=minf(low,heights[offset+u])
			var k:=points.size()
			points.append(Vector3(x*STEP,low-.46,z*STEP))
			if ix and iz:
				var a:=k-COUNT-2
				triangles.append_array(PackedInt32Array([a,a+1,k-1,k-1,a+1,k]))
	return _occlusion_mesh(points,triangles)

func _occlusion_mesh(points:PackedVector3Array,triangles:PackedInt32Array)->OccluderInstance3D:
	var occlusion:=ArrayOccluder3D.new()
	occlusion.set_arrays(points,triangles)
	var instance:=OccluderInstance3D.new()
	instance.occluder=occlusion
	return instance
