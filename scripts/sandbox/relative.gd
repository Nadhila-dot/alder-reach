extends "res://scripts/sandbox/threat.gd"
var figure:=preload("res://scripts/visitor.gd").new()

func arrive():
	add_child(figure)
	voice.stream=preload("res://assets/sound/haunts/inward.wav")
	if DisplayServer.get_name()!="headless":voice.play()

func act(dt:float)->bool:
	var camera:Camera3D=island.game.camera
	var p:=Vector2(position.x,position.z)
	var target:Vector2=island.actor()
	var seen:bool=-camera.global_basis.z.dot(camera.global_position.direction_to(position+Vector3.UP*1.6))>.86
	var moving:=not seen and age>1.
	figure.pose(age,moving)
	if p.distance_to(target)<1.65:
		island.hurt(24.)
		return true
	if moving:
		p=p.move_toward(target,dt*(2.15+island.player.curse*.025))
		if island.game.land.height(p)<0.:return true
		position=island.game.land.at(p)
	rotation.y=atan2(p.x-target.x,p.y-target.y)
	return p.distance_to(target)>54.
