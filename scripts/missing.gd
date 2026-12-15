extends Marker3D
# This marker is the centre of the crossing. Local X runs along the deck.
const Echo=preload("res://scripts/echo.gd")
@export var chapel:Marker3D
@export var relic:Node3D
@export var rail_offset:=2.34
var pair:Array[Echo]=[]
var in_car:=0.
var crossed:=[false,false]
var murmur:AudioStreamPlayer3D

func _ready():
	for i in 2:
		var figure:=Echo.new()
		add_child(figure)
		figure.build(i==1)
		figure.visible=false
		pair.append(figure)
	murmur=AudioStreamPlayer3D.new()
	murmur.stream=preload("res://assets/sound/haunts/inward.wav")
	murmur.max_db=-8.
	murmur.max_distance=20.
	murmur.unit_size=6.
	add_child(murmur)
	if relic:relic.answered.connect(_answer)

func reset():
	in_car=0.
	crossed.fill(false)
	murmur.stop()
	for echo in pair:
		echo.visible=false
		echo.turn=0.

func _answer():
	in_car=5.2

func _exit_tree():
	murmur.stop()

func advance(game,actor:Vector2,clock:float,dt:float,volume:float):
	in_car=maxf(in_car-dt,0.)
	var distance:=actor.distance_to(Vector2(global_position.x,global_position.z))
	var at_chapel:bool=chapel!=null and actor.distance_to(Vector2(chapel.global_position.x,chapel.global_position.z))<26.
	for i in 2:
		var echo:=pair[i]
		var side:=echo.side
		var marked:=false
		var seated:=false
		echo.visible=true
		if distance>42.:crossed[i]=false
		if in_car>0.:
			# The space behind the headrests was empty a moment ago.
			seated=true
			echo.global_transform=game.car.body.global_transform*Transform3D(Basis.IDENTITY,Vector3(side*.388,1.012,1.602))
			marked=in_car<4.98-i*1.14
		elif at_chapel:
			var p:=chapel.to_global(Vector3(side*1.19,0.,-1.16))
			echo.global_position=game.land.at(Vector2(p.x,p.z))
			echo.global_basis=chapel.global_basis
			marked=game.camera.global_position.distance_to(p)<6.2
		elif distance<38. and not crossed[i]:
			var p:=to_global(Vector3(side*8.2,0.,side*rail_offset))
			echo.global_position=game.land.at(Vector2(p.x,p.z))
			echo.global_rotation=Vector3(0.,PI if side>0. else 0.,0.)
			var eye:Vector3=game.camera.global_position
			var face:=echo.global_position+Vector3.UP*1.65
			marked=eye.distance_to(face)<12.
			# After you pass, the next glance back finds an empty rail.
			if marked and game.camera.is_position_behind(face):
				crossed[i]=true
				echo.visible=false
				murmur.global_position=face
				murmur.volume_db=-6.+linear_to_db(maxf(.00001,volume))
				if volume>0. and DisplayServer.get_name()!="headless":murmur.play()
		else:
			echo.visible=false
		if echo.visible:echo.pose(seated,marked,clock,dt)
		else:echo.turn=0.
