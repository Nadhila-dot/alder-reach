extends Node3D
# The sound walks from the lintel to the back of the wagon. On the last beat
# the case snaps back to the house, leaving whatever answered in the car.
const Kit=preload("res://scripts/fabrication.gd")
const KNOCK=preload("res://assets/sound/haunts/knuckle.wav")
const INWARD=preload("res://assets/sound/haunts/inward.wav")
const WINDING=preload("res://assets/sound/haunts/winding.wav")
const TIMES=[0.,.64,1.48,7.08]
const FACE=Vector3(PI/2.,0,0)
signal answered
var casing:MeshInstance3D
var minute:MeshInstance3D
var knock:AudioStreamPlayer3D
var breath:AudioStreamPlayer3D
var gears:AudioStreamPlayer3D
var elapsed:=-1.
var beat:=0
var riding:=false

func _ready():
	var kit:=Kit.new()
	var cedar:=kit.paint("3e2320",.69)
	var brass:=kit.paint("bd8d52",.39,.62,.09)
	var ivory:=kit.paint("f4dbb0",.73,0.,.48)
	var black:=kit.paint("1b1619",.68)
	var thread:=kit.paint("ad201c",.88,0.,.35)
	kit.box(cedar,Vector3(0,-.086,0),Vector3(.79,.78,.2),.044)
	kit.cylinder(cedar,Vector3.ZERO,.438,.23,FACE,48)
	for y:float in [-.48,-.53]:
		kit.box(brass if y>-.5 else cedar,Vector3(0,y,0),Vector3(.96,.06,.35),.016)
	kit.ring(brass,Vector3(0,0,.126),.366,.033,FACE)
	kit.cylinder(ivory,Vector3(0,0,.119),.345,.026,FACE,48)
	for i in 60:
		var a:=TAU*i/60.
		var mark:=i%5==0
		var p:=Vector3(sin(a),cos(a),0)*(.284 if mark else .309)
		kit.box(black,p+Vector3.BACK*.134,Vector3(.018 if mark else .006,.073 if mark else .017,.009),0.,Vector3(0,0,-a))
	for s:float in [-1.,1.]:
		kit.box(thread,Vector3(0,-.32,.167),Vector3(.86,.018,.016),0.,Vector3(0,0,s*.22))
		kit.cylinder(brass,Vector3(s*.39,.16,0),.053,.39)
		kit.ring(brass,Vector3(s*.38,.4,0),.065,.014,FACE)
	var hour:=-TAU*(2.+16./60.)/12.
	kit.box(black,Vector3(-sin(hour),cos(hour),0)*.09+Vector3.BACK*.15,Vector3(.032,.21,.016),0.,Vector3(0,0,hour))
	kit.cylinder(brass,Vector3(0,0,.186),.031,.033,FACE)
	casing=kit.finish(self,"Tide clock")
	kit.box(black,Vector3(0,.108,.171),Vector3(.018,.296,.012))
	minute=kit.finish(casing,"Minute hand")
	minute.rotation.z=-TAU*16./60.
	knock=_voice(KNOCK)
	breath=_voice(INWARD)
	gears=_voice(WINDING)

func _voice(sample:AudioStream)->AudioStreamPlayer3D:
	var voice:=AudioStreamPlayer3D.new()
	voice.stream=sample
	voice.max_distance=43.
	voice.unit_size=11.
	voice.max_db=-6.
	add_child(voice)
	return voice

func reset():
	elapsed=-1.
	beat=0
	riding=false
	casing.transform=Transform3D.IDENTITY
	minute.rotation.z=-TAU*16./60.
	for voice in [knock,breath,gears]:voice.stop()

func begin():
	if elapsed>=0.:return
	elapsed=0.
	beat=0

func _play(voice:AudioStreamPlayer3D,where:Vector3,gain:float,volume:float):
	voice.global_position=where
	voice.volume_db=gain+linear_to_db(maxf(.00001,volume))
	if volume>0. and DisplayServer.get_name()!="headless":voice.play()

func advance(game,dt:float,volume:float):
	if elapsed<0.:return
	elapsed+=dt
	if beat<TIMES.size() and elapsed>=TIMES[beat]:
		var source:Vector3=global_position
		match beat:
			0:_play(gears,source,-13.,volume)
			1:source=to_global(Vector3(1.1,-1.82,0.))
			2:
				riding=true
				source=game.car.global_transform*Vector3(0,1.4,1.87)
				_play(breath,source,-7.,volume)
			3:
				source=game.camera.global_transform*Vector3(-.56,0,.74)
				riding=false
				casing.transform=Transform3D.IDENTITY
				minute.rotation.z=-TAU*16./60.
				answered.emit()
		knock.pitch_scale=[.94,.83,.72,.59][beat]
		_play(knock,source,-3.,volume)
		beat+=1
	if riding:
		var hitch:=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.58),Vector3(.22,1.19,2.4))
		casing.global_transform=game.car.body.global_transform*hitch
		minute.rotation.z=-TAU*16./60.+floorf((elapsed-TIMES[2])*12.)*TAU/60.
		gears.global_position=casing.global_position
		breath.global_position=game.camera.global_transform*Vector3(.58,.1,.75)
	if elapsed>9.:elapsed=-1.

func mute(value:bool):
	for voice in [knock,breath,gears]:voice.stream_paused=value

func _exit_tree():
	for voice in [knock,breath,gears]:voice.stop()
