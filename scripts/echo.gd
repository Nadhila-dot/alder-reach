extends Node3D
# Local -Z is forward. The hips, neck and limbs use the pivots from art/mercy.py.
const Cast=preload("res://scripts/procession.gd")
var torso:=Node3D.new()
var head:=Node3D.new()
var legs:Array[Node3D]=[]
var knees:Array[Node3D]=[]
var arms:Array[Node3D]=[]
var binding:MeshInstance3D
var pack:MeshInstance3D
var side:float
var turn:=0.

func build(second:bool,traveler:=false):
	side=1. if second else -1.
	var role:="Traveler" if traveler else ("Guest" if second else "Mara")
	add_child(torso)
	torso.add_child(head)
	head.position.y=.713
	Cast.mount(torso,role+"Coat")
	Cast.mount(head,role+"Head")
	pack=Cast.mount(torso,"Pack")
	binding=Cast.mount(head,"Thread")
	binding.hide()
	for i in 2:
		var s:=2.*i-1.
		var hip:=Cast.mount(torso,"Trouser",Vector3(.107*s,0,0))
		legs.append(hip)
		knees.append(Cast.mount(hip,"Boot",Vector3(0,-.382,0)))
		arms.append(Cast.mount(torso,role+"Arm"+str(i),Vector3(.234*s,.495,0)))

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
