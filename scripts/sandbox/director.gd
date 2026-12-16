extends Node3D
const Threat=preload("res://scripts/sandbox/threat.gd")
var types:Dictionary={}
var active:Threat
var delay:=5.
var rng:=RandomNumberGenerator.new()

func register_enemy(id:StringName,script:Script):
	types[id]=script

func _ready():
	register_enemy(&"relative",preload("res://scripts/sandbox/relative.gd"))
	register_enemy(&"bell_echo",preload("res://scripts/sandbox/bell_echo.gd"))

func clear():
	if active:
		active.free()
		active=null

func advance(world,dt:float):
	if not world.night or world.player.health<=0.:
		clear()
		delay=6.
		return
	if active:
		if active.advance(dt):clear()
		return
	delay-=dt*(1.6 if world.game.driving and absf(world.game.speed)>3. else 1.)
	if delay>0. or types.is_empty():return
	delay=2.
	for attempt in 12:
		var p:Vector2=world.actor()+Vector2.from_angle(rng.randf_range(0.,TAU))*rng.randf_range(10.,18.)
		if not world.game.can_walk(p):continue
		var id=types.keys()[rng.randi_range(0,types.size()-1)]
		active=types[id].new()
		add_child(active)
		active.start(world,p)
		delay=rng.randf_range(12.,24.)+(100.-world.player.curse)*.34
		return
