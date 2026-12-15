extends Node3D
# Lens-space blocking for four short encounters. Keep camera control with the player.
const Echo=preload("res://scripts/echo.gd")
const Kit=preload("res://scripts/fabrication.gd")
enum Kind { MASK, GRIP, DROWNED, FALL }
const LENGTH=[.73,.93,1.39,1.05]
const SOUNDS=[
	preload("res://assets/sound/haunts/breach.wav"),
	preload("res://assets/sound/haunts/splinter.wav"),
	preload("res://assets/sound/haunts/undertow_cry.wav"),
	preload("res://assets/sound/haunts/falling_iron.wav")
]
const FIRST={"Chapel":Kind.MASK,"Cabin":Kind.GRIP,"Belfry":Kind.FALL,"Gate":Kind.DROWNED,"Circle":Kind.MASK}
var remaining:Array[int]=[]
var last:=-1
var hands:Array[Node3D]=[]
var drowned:Array[Echo]=[]
var side:=1.

func _ready():
	for i in 2:
		var echo:=Echo.new()
		add_child(echo)
		echo.build(i==1)
		echo.turn=1.
		echo.pose(false,true,0.,0.)
		drowned.append(echo)
		var wrist:=Node3D.new()
		add_child(wrist)
		hands.append(wrist)
		_hand(wrist,1. if i else -1.)
	hide()

func _hand(wrist:Node3D,s:float):
	var kit:=Kit.new()
	var ash:=kit.paint("7a7e72",.9,0.,.23)
	var nail:=kit.paint("1c171b")
	var string:=kit.paint("bf1a12",.76,0.,.5)
	kit.box(ash,Vector3(0,-.32,0),Vector3(.112,.68,.103),.039)
	kit.box(ash,Vector3(0,.044,0),Vector3(.165,.198,.079),.034)
	for i in 3:kit.ring(string,Vector3(0,-.09-i*.021,0),.074,.007,Vector3(i*.05,0,.12))
	for i in 5:
		var finger:=Node3D.new()
		wrist.add_child(finger)
		finger.position=Vector3(s*(i-1.68)*.04,.12 if i<4 else .018,0)
		var length:=.115-.017*absf(i-1.4)
		kit.box(ash,Vector3(0,length*.5,0),Vector3(.03,length,.029),.012)
		kit.box(ash,Vector3(0,length+.043,.014),Vector3(.024,.099,.028),.009,Vector3(.35,0,0))
		kit.box(nail,Vector3(0,length+.112,.049),Vector3(.016,.081,.013),.005,Vector3(.87,0,0))
		kit.finish(finger,"Knuckle")
	kit.finish(wrist,"Wrist")

# Draw without replacement, preferring a site's signature on its first encounter.
func begin(place:String,rng:RandomNumberGenerator)->float:
	if remaining.is_empty():remaining.assign([Kind.MASK,Kind.GRIP,Kind.DROWNED,Kind.FALL])
	var pool:=remaining.duplicate()
	pool.erase(last)
	var preferred:int=FIRST.get(place,-1)
	last=preferred if pool.has(preferred) else pool[rng.randi_range(0,pool.size()-1)]
	remaining.erase(last)
	side=-1. if rng.randi()%2 else 1.
	for hand in hands:hand.visible=last==Kind.GRIP
	for echo in drowned:echo.visible=last==Kind.DROWNED
	visible=true
	return LENGTH[last]

func stage(camera:Camera3D,visitor,seconds_left:float):
	global_transform=camera.global_transform
	var t:float=1.-seconds_left/LENGTH[last]
	visitor.visible=last in [Kind.MASK,Kind.FALL]
	match last:
		Kind.GRIP:
			for hand in hands:
				var s:=1. if hand==hands[1] else -1.
				var reach:=smoothstep(0.,.28,t-(.14 if s==side else 0.))
				hand.position=Vector3(s*lerpf(.69,.168,reach),-.17-.52*smoothstep(.78,1.,t),-.49)
				hand.rotation.z=s*(.79+.09*sin(11.*t))
				for i in 5:
					hand.get_child(i).rotation=Vector3(.58*smoothstep(.26,.71,t),0.,-s*((i-1.5)*.2 if i<4 else 1.21))
		Kind.DROWNED:
			for echo in drowned:
				var rush:=smoothstep(.34,.51,t) if echo.side==side else smoothstep(.67,.8,t)
				var rise:=smoothstep(0.,.24,t)
				var face:=Vector3(echo.side*lerpf(.39,.145,rush),lerpf(-.92,.015,rise),-lerpf(1.25,.45,rush))
				echo.position=face-echo.torso.transform*echo.head.position
				echo.head.rotation.z=echo.side*(.14+.52*rush)
		Kind.MASK,Kind.FALL:
			var turn:=Basis(Vector3.UP,PI)
			var face:=Vector3.ZERO
			if last==Kind.FALL:
				var drop:=smoothstep(.04,.36,t)
				turn=turn.rotated(Vector3.BACK,PI+side*.31*sin(t*7.))
				face=Vector3(.09*side*cos(t*10.),lerpf(1.2,-.09,drop)+smoothstep(.75,1.,t),-.68)
			else:
				var rush:=smoothstep(0.,.28,t)
				face=Vector3(side*.47*(1.-rush),-.02,-lerpf(2.4,.66,rush))
				turn=turn.rotated(Vector3.BACK,side*.13*sin(t*11.))
			visitor.global_transform=global_transform*Transform3D(turn,face-turn*visitor.head.position)
