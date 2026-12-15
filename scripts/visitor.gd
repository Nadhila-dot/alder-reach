extends Node3D
# The same ferry bells that mark the dead hang from the watcher's crown.
const Cast=preload("res://scripts/procession.gd")
var head:MeshInstance3D
var cloak:MeshInstance3D
var limbs:Array[MeshInstance3D]=[]

func _ready():
	head=Cast.mount(self,"WardenHead",Vector3.UP*2.13)
	cloak=Cast.mount(self,"WardenMantle")
	for i in 2:
		var s:=2.*i-1.
		var arm:=Cast.mount(self,"WardenArm"+str(i),Vector3(.35*s,1.78,0.))
		arm.rotation.z=.125*s
		limbs.append(arm)

func pose(clock:float,moving:bool):
	var step:=sin(clock*7.8) if moving else 0.
	var sway:=sin(clock*1.43)
	head.rotation=Vector3(.09+.032*sway,.14*sin(.74*clock),-.14+.062*sway)
	head.position.y=2.13+.021*sway+.018*absf(step)
	cloak.rotation.z=.016*sway
	limbs[0].rotation.x=.11+.38*step
	limbs[1].rotation.x=.11-.38*step
