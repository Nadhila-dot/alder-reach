extends Node3D
const Props=preload("res://scripts/sandbox/props.gd")
var fingers:Array=[]
var elapsed:=0.
var duration:=.76
var target:=Vector3.ZERO
var held:MeshInstance3D

func _ready():
	hide()
	var glove:=Props.mount(self,"Glove")
	for i in 4:
		var digit:=Props.mount(glove,"Digit",Vector3((i-1.5)*.022,.002,-.096))
		digit.rotation.y=(1.5-i)*.062
		digit.scale.z=[1.,1.08,.97,.79][i]
		var tip:=Props.mount(digit,"Tip",Vector3(0,0,-.037))
		fingers.append([digit,tip])
	for part in find_children("*","MeshInstance3D",true,false):
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func begin(point:Vector3):
	target=point
	elapsed=0.
	show()
	advance(0.)

func carry(id:String):
	held=Props.mount(self,id,Vector3(-.015,-.042,-.117))
	held.scale=Vector3.ONE*.66
	held.rotation.y=.7
	if id in ["Tide","Ember","Pearl"]:held.rotation.x=.84
	if id=="Bow":held.rotation.y=1.55

func advance(dt:float):
	elapsed+=dt
	var t:=minf(1.,elapsed/duration)
	var reach:=smoothstep(0.,.49,t)*(1.-smoothstep(.57,1.,t))
	position=Vector3(.23,-.34,-.175).lerp(target,reach)
	rotation=Vector3(-.38+.48*reach,.49+.14*reach,-.35+.27*reach)
	for pair in fingers:
		var curl:=.32-.23*reach+.98*smoothstep(.42,.64,t)
		pair[0].rotation.x=-curl*.48
		pair[1].rotation.x=-curl
	if t>=1.:
		hide()
		if held:
			held.queue_free()
			held=null
