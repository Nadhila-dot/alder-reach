extends MultiMeshInstance3D
# In world space the wake hangs over the rails it came from, even on a bend.
# A single instanced draw carries the stack and both cylinder drains.
const STACK=Vector3(0,2.775,-1.846)
const LIMIT=144
const ATLAS=preload("res://assets/rail/exhaust.png")
const SIZE=Vector2.ONE
class Puff:
	var source:Vector3
	var jet:Vector3
	var drift:Vector3
	var tile:float
	var age:float
	var life:float
	var angle:float
	var spin:float
	var strength:float
	var soot:float
	var width:float
	var drain:bool

var rng:=RandomNumberGenerator.new()
var live:Array[Puff]=[]
var free_list:Array[Puff]=[]
var clock:=0.
var interval:=0.
var vent:=0.
var last_stack:=Vector3.INF
var last_wheel:=0.
var mat:=ShaderMaterial.new()

func _ready():
	top_level=true
	global_transform=Transform3D.IDENTITY
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rng.seed=2828
	mat.shader=preload("res://shaders/rail_steam.gdshader")
	mat.set_shader_parameter("atlas",ATLAS)
	mat.set_shader_parameter("eddies",preload("res://assets/rail/forge.png"))
	var quad:=QuadMesh.new()
	quad.size=SIZE
	quad.material=mat
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data=true
	multimesh.mesh=quad
	multimesh.instance_count=LIMIT
	multimesh.visible_instance_count=0
	for i in LIMIT:free_list.append(Puff.new())

func emit_cloud(pos:Vector3,jet:Vector3,age:float,power:float,soot:float,density:float,drain:bool):
	if free_list.is_empty():return
	var p:=free_list.pop_back() as Puff
	p.source=pos
	p.jet=jet
	p.drain=drain
	p.drift=Vector3(1.37+.44*sin(clock*.73),1.54+power*.59,.65+.46*cos(clock*.92))
	if drain:p.drift=Vector3(.47,.51,.24)
	p.drift+=Vector3(rng.randf_range(-.44,.44),rng.randf_range(-.36,.42),rng.randf_range(-.45,.45))
	p.age=age
	p.life=rng.randf_range(.46,.76) if drain else rng.randf_range(2.42,3.14)
	p.tile=float(rng.randi()%16)
	p.angle=rng.randf_range(-PI,PI)
	p.spin=rng.randf_range(-1.32,1.32)
	p.width=rng.randf_range(.81,1.15)*(.89+.38*power)
	p.strength=density
	p.soot=soot
	live.append(p)

func advance(train,dt:float):
	var pose:Transform3D=train.engine.global_transform.orthonormalized()
	var stack:=pose*STACK
	var camera:Camera3D=train.island.game.camera
	if dt<=0. or stack.distance_squared_to(camera.global_position)>135.*135.:
		last_stack=Vector3.INF
		multimesh.visible_instance_count=0
		return
	if last_stack.distance_squared_to(stack)>maxf(4.,dt*17.)**2:
		free_list.append_array(live)
		live.clear()
		interval=0.
		vent=0.
		last_stack=stack
		last_wheel=train.wheel_travel
	dt=minf(dt,.25)
	clock+=dt
	for i in range(live.size()-1,-1,-1):
		var p:=live[i]
		p.age+=dt
		if p.age>=p.life:
			free_list.append(p)
			live.remove_at(i)
	var power:=absf(train.throttle) if not train.braking and train.water>0. else 0.
	var load:=clampf(power+.14*train.slip,0.,1.)
	var motion:Vector3=-pose.basis.z*train.speed
	var period:=1./(16.+10.*load+absf(train.speed)*.38)
	if train.island.game.economy:period*=1.42
	var stroke:float=TAU*train.engine.DRIVER_RADIUS*train.SCALE*.25
	# Resample inside a long frame so the stack never leaves a dotted line.
	interval-=dt
	while interval<=0.:
		var f:=1.+interval/dt
		var phase:=fposmod(lerpf(last_wheel,train.wheel_travel,f)/stroke,1.)
		var beat:=load*(1.-smoothstep(.04,.51,phase))
		var up:float=2.11+3.05*load+beat*1.87+train.heat*.98
		var jet:=pose.basis.y*up+motion*.83
		var darkness:=clampf(.45+.39*load+.26*train.heat,0.,1.)
		var density:float=.26+.4*load+.18*train.heat+.16*beat
		emit_cloud(last_stack.lerp(stack,f),jet,-interval,load+beat*.47,darkness,density,false)
		interval+=period
	# Condensate jets wash across the wheels as the driver opens the regulator.
	var release:float=train.drain_strength()
	vent=maxf(-dt,vent-dt)
	if release>.03:
		while vent<=0.:
			for side in [-1.,1.]:
				var pos:=pose*Vector3(side*.708,.303,-1.681)+motion*vent
				var jet:=motion*.58+pose.basis*Vector3(side*1.52,.12,3.37)
				emit_cloud(pos,jet,-vent,release,0.,.42*release,true)
			vent+=.076
	last_stack=stack
	last_wheel=train.wheel_travel
	mat.set_shader_parameter("ambient",1.-.91*train.island.game.sky.eerie)
	for i in live.size():
		var p:=live[i]
		var a:=p.age
		var f:=a/p.life
		# Entrained air arrests the initial jet while the warm plume keeps rising.
		var drag:=.185 if p.drain else .392
		var travel:=drag*(1.-exp(-a/drag))
		var at:=p.source+p.jet*travel+p.drift*(a-travel)
		var scale_m:float=(.29+a*1.46 if p.drain else .63+1.65*a+1.49*travel)*p.width
		var fade:=1.-smoothstep(.13,1.,f)
		var alpha:=p.strength*fade*(1. if p.drain else .37+.63*fade)
		var angle:=p.angle+p.spin*(travel+a*.37)
		multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_m),at))
		multimesh.set_instance_custom_data(i,Color(p.tile,angle,alpha,p.soot*(1.-.34*f)))
	multimesh.visible_instance_count=live.size()
