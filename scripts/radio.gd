extends Node

const WATER=preload("res://assets/sound/haunts/low_water.wav")
const UNDERTOW=preload("res://assets/sound/haunts/undertow.wav")
const STATIC=preload("res://assets/sound/haunts/dead_air.wav")
var water:AudioStreamPlayer
var drums:AudioStreamPlayer
var receiver:AudioStreamPlayer
var pressure:=0.
var remaining:=0.
var silence:=0.
var pending:Array[String]=[]
var line:=""
var heard:={}
var callsign:="DRIVER"

func _player(stream:AudioStream)->AudioStreamPlayer:
	var node:=AudioStreamPlayer.new()
	node.stream=stream
	node.volume_db=-80.
	add_child(node)
	return node

func _ready():
	water=_player(WATER)
	drums=_player(UNDERTOW)
	receiver=_player(STATIC)
	if DisplayServer.get_name()!="headless":
		water.play()
		drums.play()

func mute(value:bool):
	for voice in [water,drums,receiver]:voice.stream_paused=value

func _exit_tree():
	for voice in [water,drums,receiver]:voice.stop()

func reset():
	pressure=0.
	silence=0.
	remaining=0.
	pending.clear()
	heard.clear()
	receiver.stop()

func visit(site):
	if heard.has(site) or site.transmission.is_empty():return
	heard[site]=true
	pending.append(site.transmission)

func fourth_knock():
	remaining=0.
	receiver.stop()
	pending.push_front("{driver}|I’ve got them both. There’s room for one more.")

func update(dt:float,danger:float,quiet:bool,volume:float,music_muted:bool):
	# The two loops share a downbeat. Keep them in phase through the silences.
	pressure=move_toward(pressure,danger,dt*(1.4 if danger>pressure else .28))
	silence=move_toward(silence,1. if quiet else 0.,dt*4.)
	remaining=maxf(0.,remaining-dt)
	if remaining<=0. and not quiet and not pending.is_empty():
		line=pending.pop_front()
		remaining=5.6
		receiver.volume_db=linear_to_db(maxf(.00001,volume))-9.
		receiver.pitch_scale=.78 if line.begins_with("ELI") else 1.
		if volume>0. and DisplayServer.get_name()!="headless":receiver.play()
	var mix_db:=linear_to_db(maxf(.00001,volume))-silence*48.
	if remaining>1.:mix_db-=5.
	water.volume_db=-80. if music_muted else mix_db-12.-pressure*4.
	drums.volume_db=-80. if music_muted else mix_db-8.+linear_to_db(maxf(.0001,pressure))

func draw(hud):
	if remaining<=.65 or line.is_empty():return
	var parts:=line.split("|",true,1)
	if parts.size()!=2:return
	var alpha:=smoothstep(.65,1.1,remaining)*(1.-smoothstep(5.26,5.6,remaining))
	var mid:Vector2=hud.size*.5
	var pos:=Vector2(mid.x,hud.size.y-118.)
	var nameplate:=parts[0].replace("{driver}",callsign.to_upper())
	var tint:=Color("ef8676") if line.begins_with("{driver}") else Color("e8c78e")
	tint.a=alpha
	hud.label("02:16     /     "+nameplate,pos,15,tint)
	hud.label(parts[1],pos+Vector2(0,31),21,Color(.98,.96,.88,alpha))
