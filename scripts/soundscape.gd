extends Node
var motor:AudioStreamPlayer
var surf:AudioStreamPlayer
var air:AudioStreamPlayer
var trail:AudioStreamPlayer
var thrush:AudioStreamPlayer
var step:AudioStreamPlayer
var next_call:=4.6
var distance:=0.
var rng:=RandomNumberGenerator.new()

func player(track:String,volume:float,loop:=true) -> AudioStreamPlayer:
	var voice:=AudioStreamPlayer.new()
	var wav:AudioStreamWAV=load("res://assets/sound/"+track+".wav")
	if loop:
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=wav.data.size()/2
	voice.volume_db=volume
	voice.stream=wav
	add_child(voice)
	if loop and DisplayServer.get_name()!="headless":voice.play()
	return voice

func _ready():
	rng.seed=327
	motor=player("drive",-25.)
	air=player("breeze",-19.)
	if get_parent().has_node("Sandbox"):surf=player("surf",-65.)
	trail=player("shingle",-65.)
	thrush=player("thrush",-30.,false)
	step=player("step",-13.,false)

func update(game,dt:float):
	if DisplayServer.get_name()=="headless":return
	var moving:float=absf(game.speed) if game.driving else 0.
	var rate:=1.-exp(-dt*5.)
	var aboard:bool=game.sandbox!=null and game.sandbox.train.riding
	if surf:
		var eye:Vector3=game.camera.global_position
		var coast:=smoothstep(155.,198.,maxf(absf(eye.x),absf(eye.z)))
		var near_sea:=coast*(1.-smoothstep(4.,22.,eye.y))
		surf.volume_db=lerpf(surf.volume_db,linear_to_db(.0003+near_sea*(.021 if aboard else .224)),rate)
	var gear:=floorf(moving/8.)
	var rpm:=.79+.108*moving-.43*gear
	rpm+=.32*game.low_range*smoothstep(.1,1.6,moving)
	motor.pitch_scale=lerpf(motor.pitch_scale,rpm,rate)
	motor.volume_db=lerpf(motor.volume_db,(-23.+minf(9.,moving)) if game.driving else -63.,rate)
	air.volume_db=lerpf(air.volume_db,-18.+moving*.25 if game.driving else (-23. if aboard else -12.),rate)
	trail.volume_db=lerpf(trail.volume_db,linear_to_db(.001+minf(moving*.013,.31)),rate)
	trail.pitch_scale=clampf(.54+moving*.04,.54,1.54)
	if game.driving:return
	next_call-=dt
	if next_call<0:
		next_call=rng.randf_range(8.2,19.7)
		thrush.pitch_scale=rng.randf_range(.87,1.19)
		thrush.play()
	if game.jumping:return
	distance+=game.walking_speed*dt
	if distance>.92:
		step.volume_db=-25. if game.sneaking else -13.
		step.pitch_scale=rng.randf_range(.85,1.15)
		step.play()
		distance=0.

func mute(value:bool):
	for voice in get_children():voice.stream_paused=value

func _exit_tree():
	for voice in get_children():voice.stop()
