extends Node3D
# Local -Z is forward. The same coat turns up in the chapel, the crossing and the rear glass.
const Kit=preload("res://scripts/fabrication.gd")
var torso:=Node3D.new()
var head:=Node3D.new()
var legs:Array[Node3D]=[]
var knees:Array[Node3D]=[]
var arms:Array[Node3D]=[]
var binding:MeshInstance3D
var pack:MeshInstance3D
var side:float
var turn:=0.

func build(second:bool):
	side=1. if second else -1.
	add_child(torso)
	torso.add_child(head)
	var kit:=Kit.new()
	var coat:=kit.paint("bf6d36" if second else "397776",.86)
	var wool:=kit.paint("2a3137" if second else "9e5930",.94)
	var skin:=kit.paint("9e9c8b" if second else "c4bba2",.84,0.,.22)
	var sole:=kit.paint("211e20",.89)
	var denim:=kit.paint("293138",.96)
	var tape:=kit.paint("ebd7a0",.62,.0,.068)
	var canvas:=kit.paint("605844",.92)
	var cord:=kit.paint("d72b19",.62,0.,.98)
	# Split parka, front pockets and pack straps.
	kit.box(coat,Vector3(0,.285,0),Vector3(.425,.625,.29),.105)
	kit.box(sole,Vector3(0,.288,-.146),Vector3(.014,.51,.012))
	kit.box(wool,Vector3(0,.558,0),Vector3(.375,.146,.336),.068)
	kit.box(denim,Vector3(0,.02,0),Vector3(.39,.158,.25),.06)
	for s:float in [-1.,1.]:
		kit.box(sole,Vector3(.148*s,.356,-.132),Vector3(.042,.366,.031),.01,Vector3(0,0,-s*.096))
		kit.box(coat,Vector3(.102*s,.159,-.15),Vector3(.147,.106,.033),.013)
		kit.box(tape,Vector3(.15*s,.403,-.151),Vector3(.048,.042,.013))
	kit.finish(torso,"Anorak")
	kit.box(canvas,Vector3(0,.283,.22),Vector3(.368,.484,.225),.065)
	kit.box(sole,Vector3(0,.376,.343),Vector3(.336,.059,.032),.01)
	kit.box(tape,Vector3(0,.377,.364),Vector3(.21,.022,.012))
	pack=kit.finish(torso,"Pack")
	head.position.y=.713
	kit.box(skin,Vector3.ZERO,Vector3(.242,.295,.241),.083)
	kit.box(sole,Vector3(0,.017,.068),Vector3(.259,.265,.17),.061)
	kit.box(skin,Vector3(0,-.023,-.123),Vector3(.041,.059,.038),.012)
	kit.box(sole,Vector3(0,-.078,-.118),Vector3(.056,.083,.027),.012)
	for s:float in [-1.,1.]:
		kit.box(sole,Vector3(.05*s,.01,-.119),Vector3(.078,.057,.026),.012)
		kit.box(sole,Vector3(.052*s,.039,-.117),Vector3(.056,.011,.012),0.,Vector3(0,0,.11*s))
		kit.box(skin,Vector3(.121*s,0,0),Vector3(.038,.065,.04),.012)
	kit.box(wool,Vector3(0,.122,.007),Vector3(.282,.167,.295),.082)
	kit.box(wool,Vector3(0,.075,.006),Vector3(.289,.062,.292),.028)
	if second:kit.box(wool,Vector3(0,.051,-.171),Vector3(.264,.026,.156),.011)
	else:kit.box(sole,Vector3(0,-.112,.151),Vector3(.12,.284,.104),.051,Vector3(-.31,0.,0.))
	kit.finish(head,"Face")
	# The same red cord as the clock appears under the skin.
	for s:float in [-1.,1.]:
		kit.box(cord,Vector3(s*.05,.01,-.133),Vector3(.036,.013,.009))
		kit.box(cord,Vector3(s*.055,-.042,-.125),Vector3(.007,.102,.011),0.,Vector3(0.,0.,s*.096))
	for i in 3:
		kit.ring(cord,Vector3(0,-.074+i*.051,0),.154,.006,Vector3(.12*i,0.,.18-i*.15))
	binding=kit.finish(head,"Red thread")
	binding.visible=false
	for s:float in [-1.,1.]:
		var hip:=Node3D.new()
		torso.add_child(hip)
		hip.position=Vector3(s*.107,0,0)
		kit.box(denim,Vector3(0,-.193,0),Vector3(.181,.449,.211),.063)
		kit.finish(hip,"Thigh")
		legs.append(hip)
		var knee:=Node3D.new()
		hip.add_child(knee)
		knee.position.y=-.382
		kit.box(denim,Vector3(0,-.17,0),Vector3(.15,.406,.163),.045)
		kit.box(sole,Vector3(0,-.399,-.043),Vector3(.165,.18,.275),.04)
		kit.finish(knee,"Boot")
		knees.append(knee)
		var arm:=Node3D.new()
		torso.add_child(arm)
		arm.position=Vector3(s*.234,.495,0)
		kit.box(coat,Vector3(0,-.149,0),Vector3(.147,.421,.17),.059)
		kit.box(tape,Vector3(0,-.197,0),Vector3(.15,.035,.174),.012)
		kit.box(coat,Vector3(0,-.431,-.05),Vector3(.137,.295,.154),.046,Vector3(.32,0,0))
		kit.box(sole,Vector3(0,-.594,-.1),Vector3(.112,.156,.136),.038)
		kit.finish(arm,"Mitten")
		arms.append(arm)

func pose(seated:bool,marked:bool,clock:float,dt:float):
	pack.visible=not seated
	binding.visible=marked
	turn=move_toward(turn,1. if marked else 0.,dt*1.46)
	torso.position.y=0. if seated else .87
	torso.rotation.x=.032*sin(clock*2.)-.11*turn
	head.rotation=Vector3(.07*sin(clock*1.6),side*turn*PI+.09*sin(clock*.94),turn*side*.38)
	for i in 2:
		legs[i].rotation.x=1.48 if seated else 0.
		knees[i].rotation.x=-1.47 if seated else -.08
		arms[i].rotation.x=.79 if seated else -.13-.08*sin(clock*1.1+i)
