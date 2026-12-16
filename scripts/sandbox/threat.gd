extends Node3D
# Extension points for a single, targeted night encounter. The director owns lifetime.
var island
var age:=0.
var lifetime:=24.
var voice:=AudioStreamPlayer3D.new()

func start(world,where:Vector2):
	island=world
	position=island.game.land.at(where)
	voice.unit_size=7.
	voice.max_distance=45.
	add_child(voice)
	arrive()

func arrive():
	pass

func advance(dt:float)->bool:
	age+=dt
	return age>=lifetime or act(dt)

func act(_dt:float)->bool:
	return false

func _exit_tree():
	voice.stop()
