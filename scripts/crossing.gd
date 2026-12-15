extends Node3D
const Fabrication=preload("res://scripts/fabrication.gd")
const Land=preload("res://scripts/land.gd")
var kit:=Fabrication.new()

func cedar(color:String,deck:=false,upright:=false) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/cedar.gdshader")
	mat.set_shader_parameter("wood",preload("res://assets/surface/rough_wood_Diffuse.jpg"))
	mat.set_shader_parameter("fibre",preload("res://assets/surface/rough_wood_nor_gl.jpg"))
	mat.set_shader_parameter("weathering",preload("res://assets/surface/rough_wood_arm.jpg"))
	mat.set_shader_parameter("upright",upright)
	mat.set_shader_parameter("stain",Color(color))
	mat.set_shader_parameter("boards",deck)
	return mat

func build(land:Land):
	var wood: Array[ShaderMaterial]=[cedar("936a43"),cedar("6b4734"),cedar("77553f")]
	var deck:=cedar("937c68",true)
	var pile:=cedar("76604e",false,true)
	var brace:=kit.paint("493936",.68,.61)
	var rng:=RandomNumberGenerator.new()
	rng.seed=74
	var iron:=kit.paint("292725",.54,.81)
	var amber:=kit.paint("edb051",.45,.36,.31)
	for i in 102:
		var x:=5.84+i*.32
		var y:=2.10+rng.randf_range(-.009,.008)
		kit.box(deck,Vector3(x,y,-114),Vector3(.308,.2,6.09+rng.randf_range(-.12,.09)),.009)
		for z in [-116.44,-115.,-113.,-111.56]:
			kit.cylinder(iron,Vector3(x,y+.10,z),.021,.012,Vector3.ZERO,7)
	# A short repair plate spanning the end of a split timber.
	for joint in [9.04,9.36,17.68,27.6,33.04]:
		var z:float=-114.+(2.19 if joint>18. else -2.16)
		kit.box(brace,Vector3(joint,2.212,z),Vector3(.126,.016,.51),.004)
		for dz in [-.184,.184]:
			kit.cylinder(iron,Vector3(joint,2.224,z+dz),.023,.016,Vector3.ZERO,6)
	for side in [-1,1]:
		var z:float=-114.+side*2.86
		for offset in [0,.4,1.86]:
			kit.box(wood[1],Vector3(22,1.79,z-side*offset),Vector3(32.6,.42,.25))
		for i in 13:
			var x:=6.+i*32./12.
			var crown:=rng.randf_range(3.34,3.43)
			kit.box(pile,Vector3(x,(crown+1.79)*.5,z),Vector3(.221,crown-1.79,.22),.013)
			kit.box(brace,Vector3(x,2.265,z),Vector3(.234,.142,.239),.007)
			kit.cylinder(iron,Vector3(x,2.266,z-side*.124),.031,.021,Vector3(PI/2.,0.,0.),6)
			for h in [2.668,3.176]:
				kit.cylinder(brace,Vector3(x,h,z-side*.234),.044,.009,Vector3(PI/2.,0.,0.),12)
				kit.cylinder(iron,Vector3(x,h,z-side*.244),.024,.021,Vector3(PI/2.,0.,0.),6)
			kit.box(iron,Vector3(x,crown,z),Vector3(.24,.049,.239),.009)
			if i%3==0:
				kit.box(amber,Vector3(x,3.19,z),Vector3(.223,.082,.226))
				kit.box(pile,Vector3(x,-.859,z),Vector3(.51,5.72,.56),.027)
				for sign_x in [-1.,1.]:
					if x+sign_x>5. and x+sign_x<39.:
						kit.box(wood[1],Vector3(x+sign_x*.66,1.25,z),Vector3(1.61,.22,.18),.016,Vector3(0.,0.,sign_x*.67))
				kit.box(iron,Vector3(x,1.509,z),Vector3(.49,.165,.507))
		for y in [2.668,3.176]:
			for span in 6:
				var x:=6.+(span+.5)*32./6.
				var lift:=rng.randf_range(-.015,.013)
				var fresh:bool=side==1 and span==1 and y>3.
				kit.box(wood[0] if fresh else wood[rng.randi_range(1,2)],Vector3(x,y+lift,z-side*.17),Vector3(32./6.-.011,.165,.118),.009)
				if span>0:
					var joint:=Vector3(x-16./6.,y,z-side*.234)
					kit.box(brace,joint,Vector3(.412,.122,.015),.005)
					for dx in [-.157,.157]:
						kit.cylinder(iron,joint+Vector3(dx,0,-side*.011),.018,.021,Vector3(PI/2.,0,0),6)
		for x in range(6,39):
			land.obstacle(Vector2(x,z),.24,3.41)
	var bridge:=kit.finish(self,"Narrows bridge")
	# The deck, rails and piers persist on the opposite shore. A shared
	# visibility parent switches all of the small hardware together.
	kit.box(deck,Vector3(22.,2.1,-114.),Vector3(32.64,.2,6.09))
	for side in [-1,1]:
		var z:float=-114.+side*2.86
		kit.box(wood[1],Vector3(22.,1.79,z),Vector3(32.6,.42,.25))
		for h in [2.668,3.176]:
			kit.box(wood[1],Vector3(22.,h,z-side*.17),Vector3(32.,.165,.118))
		for i in 13:
			var x:=6.+i*32./12.
			kit.box(pile,Vector3(x,2.59,z),Vector3(.221,1.6,.22))
			if i%3==0:kit.box(pile,Vector3(x,-.859,z),Vector3(.51,5.72,.56))
	var outline:=kit.finish(self,"Narrows silhouette")
	outline.visibility_range_begin=88.
	outline.visibility_range_begin_margin=4.
	outline.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bridge.visibility_parent=bridge.get_path_to(outline)
	# Split rail fence at the high pasture with an opening onto the shore.
	for pair in [[17,20],[41,45]]:
		var previous:=Vector3.ZERO
		for i in range(pair[0],pair[1]+1):
			var p:=Vector2(90+sin(i*.41)*3.6,66.+(i-26)*2.7)
			if land.road(p)<4.7 or land.height(p)<1:
				previous=Vector3.ZERO
				continue
			var pos:=land.at(p)
			kit.box(pile,pos+Vector3.UP*.53,Vector3(.15,1.39,.15),.018)
			land.obstacle(p,.109,pos.y+1.21)
			if previous!=Vector3.ZERO:
				var dir:=pos-previous
				for y in [.45,1.03]:
					kit.box(wood[2],(previous+pos)*.5+Vector3.UP*y,Vector3(.104,.139,dir.length()+.12),.019,Vector3(-asin(dir.normalized().y),atan2(dir.x,dir.z),0))
			previous=pos
	if not kit.surfaces.is_empty():kit.finish(self,"Pasture")
