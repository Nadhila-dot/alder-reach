extends Node3D
# A ragged reed cloak and a split birch mask. Local -Z faces the player.
const Kit = preload("res://scripts/fabrication.gd")
var head := Node3D.new()
var cloak := MeshInstance3D.new()
var limbs: Array[MeshInstance3D] = []

func _ready():
	var kit := Kit.new()
	var soot := kit.paint("100f13")
	var bone := kit.paint("bca98b",.85,0.,.19)
	var eyes := kit.paint("ffd690",.35,0.,3.6)
	var bark := kit.paint("392c25")
	add_child(head)
	head.position.y = 2.13
	# Carved brow, hollow sockets, and two long, uneven cheek plates.
	kit.box(soot,Vector3.ZERO,Vector3(.35,.48,.34),.14)
	kit.box(bone,Vector3(0,.128,-.132),Vector3(.31,.19,.15),.063)
	for s:float in [-1.,1.]:
		kit.box(bone,Vector3(s*.094,-.092,-.161),Vector3(.085,.26+s*.027,.095),.026,Vector3(.12,0.,-.19*s))
		kit.box(soot,Vector3(s*.077,.026,-.188),Vector3(.117,.086,.06),.029,Vector3(0.,0.,.22*s))
		kit.box(eyes,Vector3(s*.073,.022,-.22),Vector3(.029,.042,.012),.005)
		kit.box(bark,Vector3(s*.164,.161,0.),Vector3(.074,.28,.067),.028,Vector3(0.,0.,-.51*s))
		kit.box(bark,Vector3(s*.305,.302,0.),Vector3(.057,.29,.064),.023,Vector3(0.,0.,-1.08*s))
		for i in 3:
			var height:=.135+.068*sin(i*3.7+s*2.)
			kit.box(bark,Vector3(s*(.24+.098*i),.32+.055*i,0.),Vector3(.026,height+.057,.034),.011,Vector3(0.,0.,-.29*s))
	kit.box(bone,Vector3(0,-.049,-.208),Vector3(.044,.30,.09),.02,Vector3(.18,0.,0.))
	kit.finish(head,"Birch mask")
	for s:float in [-1.,1.]:
		kit.box(soot,Vector3(0,-.39,0.),Vector3(.132,.86,.158),.06)
		kit.box(bark,Vector3(0,-.88,0.),Vector3(.079,.25,.101),.032)
		for finger in 4:
			kit.box(bark,Vector3(.012*s,-1.045,(finger-1.5)*.026),Vector3(.024,.173-.018*absf(finger-1.7),.022),.008,Vector3(0.,0.,.13*s))
		var arm:=kit.finish(self,"Sleeve")
		arm.position=Vector3(.354*s,1.78,0.)
		arm.rotation.z=.125*s
		limbs.append(arm)
	# Each ring is a different cut of the same pleated fabric.
	var cloth:=SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	cloth.set_material(kit.paint("171b20",.98))
	var last:=PackedVector3Array()
	const CUTS=56
	for section:Vector3 in [Vector3(.04,.48,.32),Vector3(.69,.35,.25),Vector3(1.21,.24,.16),
			Vector3(1.75,.40,.236),Vector3(1.90,.28,.206),Vector3(2.07,.125,.132)]:
		var ring:=PackedVector3Array()
		for i in CUTS:
			var angle:=TAU*i/CUTS
			var fold:=sin(angle*11.+section.x*.4)*.034
			var hem:=.14*absf(sin(i*7.71)) if section.x<.1 else 0.
			ring.append(Vector3((section.y+fold)*cos(angle),section.x+hem,(section.z+fold)*sin(angle)))
		if not last.is_empty():
			for i in CUTS:
				var next:=(i+1)%CUTS
				for point in [last[i],last[next],ring[i],ring[i],last[next],ring[next]]:
					cloth.add_vertex(point)
		last=ring
	cloth.generate_normals()
	cloak.mesh=cloth.commit()
	add_child(cloak)

func pose(clock:float, moving:bool):
	var step:=sin(clock*7.8) if moving else .0
	var sway:=sin(clock*1.43)
	head.rotation=Vector3(.09+.032*sway,.14*sin(.74*clock),-.14+.062*sway)
	head.position.y=2.13+.021*sway+.018*absf(step)
	cloak.rotation.z=.016*sway
	limbs[0].rotation.x=.11+.38*step
	limbs[1].rotation.x=.11-.38*step
