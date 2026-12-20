extends Node3D
# One rig per actor. World motion and inventory remain with the caller.
const BASE=preload("res://assets/characters/finch.glb")
const SIDES=["R","L"]
const ROWAN=preload("res://assets/characters/rowan.glb")
const Stride=preload("res://scripts/characters/stride.gd")
const JOINTS=["Hips","Spine","Chest","Neck","Head","Jaw","Scarf","Strap","Bag","Train",
	"ArmR","ElbowR","HandR","HipR","KneeR","FootR","HemR","EyeR","LowerR","LidR",
	"ArmL","ElbowL","HandL","HipL","KneeL","FootL","HemL","EyeL","LowerL","LidL"]
var model:PackedScene=BASE
var rig:Skeleton3D
var joint:Dictionary[StringName,int]={}
var floor_sample:Callable
var phase:=0.
var clock:=0.
var pace:=0.
var ground_fraction:=.435
var climb:=0.
var lean:=0.
var crouching:=false
var jumping:=false
var tuck:=0.
var in_flight:=false
var landing_time:=0.
var crouch:=0.
var effort:=0.
var momentum:=0.
var terrain_drop:=0.
var balance:=0.
var last_speed:=0.
var foot_y:=Vector2.ZERO
var waiting:=0.
var cold:=true
var eye_surface:MeshInstance3D
var blink_in:=2.6
var blink_id:=0

# Backward Euler damping keeps loose ends bounded on slow frames. Pitch and
# roll live in local radians. The root carries the tip through the skeleton.
class Spring:
	var angle:=Vector2.ZERO
	var velocity:=Vector2.ZERO
	var rate:float
	var limit:float
	var step:float
	var retain:float
	var pull:float

	func _init(hz:float,travel:float):
		rate=hz*TAU
		limit=travel

	func advance(target:Vector2,dt:float):
		# Physics steps and their subdivisions usually share a time base.
		# Recompute implicit damping whenever the actual step changes.
		if dt!=step:
			step=dt
			var h:=dt*rate
			retain=1./(1.+.96*h+h*h)
			pull=rate*h*retain
		velocity=retain*velocity+pull*(target-angle)
		angle=(angle+velocity*dt).limit_length(limit)

	func clear():
		velocity=Vector2.ZERO
		angle=Vector2.ZERO

var fingers:Array[int]=[]
var grip:=0.
var gripping:=false
var gaze:=Vector2.ZERO
var bag:=Spring.new(4.25,.18)
var hem:Array[Spring]=[Spring.new(3.1,.45),Spring.new(3.36,.45)]
var torso:=Spring.new(3.45,.115)
var train:=Spring.new(2.7,.64)
# All skinned pieces use one parent-local pose. Bind names once, outside animate().
static var library:Dictionary={}
var meshes:Array[MeshInstance3D]=[]
var hair:Array[MeshInstance3D]=[]
var detail_level:=-1
var stance:float
var thigh_length:float
var shin_length:float
var ankle:float
var heel_z:float
var toe_z:float
var reactions:=Vector4.ZERO # brow lift, jaw opening, cheek lift, mouth tension
class Limb:
	var arm:int
	var elbow:int
	var hand:int
	var hip:int
	var knee:int
	var foot:int
	var hem:int
	var eye:int
	var lid:int
	var lower:int
	var brow:int
	var cheek:int
	var smile:int
	var contact_shade:Decal
	var contact_floor:=INF
	var plant:=Vector2.INF
	var sample_position:=Vector2.INF
	var ground:=0.
	var broken_plane:=false
	var gradient:=Vector2.ZERO
	var sample_forward:=Vector2.ZERO
	var alignment:=Quaternion.IDENTITY
	var surface:=Quaternion.IDENTITY
	var sole:=Quaternion.IDENTITY
	var goal:=Vector3.ZERO
	var loaded:=0.
	var thigh_axis:Vector3
	var shin_axis:Vector3

	func _init(j:Dictionary,side:String):
		arm=j["Arm"+side]
		elbow=j["Elbow"+side]
		hand=j["Hand"+side]
		hip=j["Hip"+side]
		knee=j["Knee"+side]
		foot=j["Foot"+side]
		hem=j["Hem"+side]
		eye=j["Eye"+side]
		lid=j["Lid"+side]
		lower=j["Lower"+side]
		brow=j["Brow"+side]
		cheek=j["Cheek"+side]
		smile=j["Smile"+side]

class Guide:
	var top:int
	var end:int
	var pivot:Vector3
	var reach:Vector3
	var axis:Vector3
	var tip:Vector3
	var tip_axis:Vector3
	var front:bool
	var lead:Spring
	var follow:Spring

var guides:Array[Guide]=[]
var limbs:Array[Limb]=[]
var rest_offsets:=PackedVector3Array()
var previous_reaction:=Vector4.ZERO
var previous_lid:=-1.
var previous_gaze:=Vector2.INF
var bag_side:=1.
var carriage:=1.
var sway_scale:=1.
var bag_centre:Vector3
var bag_extent:Vector3
var scarf:=Spring.new(4.1,.18)
var strap:=Spring.new(5.1,.1)
var hair_enabled:=true

func outfit_material(key:String)->Material:
	var who:=model.resource_path.get_file().get_basename()
	var id:=who+key
	if library.has(id):return library[id]
	var shader_mat:=ShaderMaterial.new()
	var maps:PackedStringArray=[]
	match key:
		"Pigment":return preload("res://assets/characters/returnee.tres")
		"FinchSkin":
			shader_mat.shader=preload("res://shaders/finch_skin.gdshader")
			shader_mat.set_shader_parameter("pigment",preload("res://assets/characters/finch_pigment.png"))
			shader_mat.set_shader_parameter("detail_map",preload("res://assets/characters/finch_detail.png"))
			maps=["skin","relief","surface"]
		"Original":
			shader_mat.shader=preload("res://shaders/returnee_skin.gdshader")
			shader_mat.set_shader_parameter("pigment",preload("res://assets/characters/finch_pigment.png"))
			shader_mat.set_shader_parameter("atlas",preload("res://assets/characters/finch_Portrait.png"))
			shader_mat.set_shader_parameter("normal_atlas",preload("res://assets/characters/finch_PortraitNormal.jpg"))
			maps=["skin","relief","surface"]
			if who=="finch":
				shader_mat.set_shader_parameter("detail_map",preload("res://assets/characters/finch_detail.png"))
		"Complexion":
			shader_mat.shader=preload("res://shaders/portrait.gdshader")
			maps=["skin","relief","surface"]
		"Fibre","Wisp":
			shader_mat.shader=preload("res://shaders/returnee_wisp.gdshader") if key=="Wisp" else preload("res://shaders/returnee_hair.gdshader")
			shader_mat.set_shader_parameter("swept",who=="finch")
			maps=["fibres"]
		"FinchDetail":
			shader_mat.shader=preload("res://shaders/finch_detail.gdshader")
		"Iris":
			shader_mat.shader=preload("res://shaders/iris.gdshader")
			if who=="finch":
				shader_mat.set_shader_parameter("source_eye",true)
			shader_mat.set_shader_parameter("loom",preload("res://assets/characters/loom.png"))
		_:
			var matte:=StandardMaterial3D.new()
			matte.vertex_color_use_as_albedo=true
			matte.roughness=.87
			matte.metallic_specular=.015 if model==BASE and key=="Detail" else .095
			matte.cull_mode=BaseMaterial3D.CULL_DISABLED
			library[id]=matte
			return matte
	if key in ["Original","Complexion","FinchSkin"]:
		shader_mat.set_shader_parameter("dermis",preload("res://assets/characters/dermis.png"))
	for map in maps:
		shader_mat.set_shader_parameter(map,load("res://assets/characters/"+who+"_"+map+".png"))
	library[id]=shader_mat
	return shader_mat

# A short projection catches indirect shadow under the tread even when
# the sun is behind the hill. The depth falloff stops at the next riser.
static var sole_falloff:GradientTexture2D

func contact_decal()->Decal:
	if not sole_falloff:
		sole_falloff=GradientTexture2D.new()
		sole_falloff.width=64
		sole_falloff.height=128
		sole_falloff.fill=GradientTexture2D.FILL_RADIAL
		sole_falloff.fill_from=Vector2(.5,.5)
		sole_falloff.fill_to=Vector2(1.,.5)
		sole_falloff.gradient=Gradient.new()
		sole_falloff.gradient.offsets=PackedFloat32Array([0.,.46,.74,1.])
		sole_falloff.gradient.colors=PackedColorArray([Color(0,0,0,.81),Color(0,0,0,.62),Color(0,0,0,.21),Color(0,0,0,0)])
	var shade:=Decal.new()
	shade.texture_albedo=sole_falloff
	shade.size=Vector3(.225,.116,.436)
	shade.normal_fade=.65
	shade.distance_fade_enabled=true
	shade.distance_fade_begin=8.
	shade.distance_fade_length=5.
	add_child(shade)
	return shade

func _ready():
	var scene:=model.instantiate()
	add_child(scene)
	rig=scene.find_children("*","Skeleton3D")[0]
	for piece:MeshInstance3D in scene.find_children("*","MeshInstance3D"):
		meshes.append(piece)
		if piece.name=="Eyes" and model==BASE:eye_surface=piece
		piece.extra_cull_margin=.48
		piece.lod_bias=1.25
		if piece.name in ["Expression","FinchDetail"]:piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in piece.mesh.get_surface_count():
			var mat:=piece.mesh.surface_get_material(surface)
			var key:="Wisp" if piece.name=="GroomWisp" else mat.resource_name
			if model==BASE and piece.name=="FinchDetail":
				key="FinchDetail"
				piece.lod_bias=6.
			piece.set_surface_override_material(surface,outfit_material(key))
			if mat.resource_name=="Fibre":
				hair.append(piece)
				piece.lod_bias=1.25
				if piece.name!="GroomBase":piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rest_offsets.resize(rig.get_bone_count())
	for id in rig.get_bone_count():
		rest_offsets[id]=rig.get_bone_rest(id).origin
	for name_ in JOINTS:
		var id:=rig.find_bone(name_)
		assert(id>=0,"Missing returnee bone "+name_)
		joint[name_]=id
	for side in SIDES:
		for digit in ["Thumb","Index","Mid","Ring","Pinky"]:
			for knuckle in range(1,4):
				var id:=rig.find_bone(digit+str(knuckle)+side)
				assert(id>=0,"Missing finger joint")
				fingers.append(id)
		for part in ["Brow","Cheek","Smile"]:
			var id:=rig.find_bone(part+side)
			assert(id>=0,"Missing expression joint "+part+side)
			joint[part+side]=id
		var limb:=Limb.new(joint,side)
		limb.thigh_axis=rest_offsets[limb.knee].normalized()
		limb.shin_axis=rest_offsets[limb.foot].normalized()
		limbs.append(limb)
		for part in ["Temple","Side","Back"]:
			var top:=rig.find_bone(part+side+"A")
			if top<0:continue
			var end:=rig.find_bone(part+side+"B")
			assert(end>=0,"Missing guide tip "+part+side)
			var g:=Guide.new()
			g.top=top
			g.end=end
			g.pivot=rest_offsets[top]
			g.reach=rest_offsets[end]
			g.axis=g.reach.normalized()
			g.front=part=="Temple"
			g.tip=Vector3(0.,-.118,-.069 if g.front else .073)
			g.tip_axis=g.tip.normalized()
			var weight:=float(guides.size()%3)
			g.lead=Spring.new(3.6-weight*.42,.35)
			g.follow=Spring.new(2.9-weight*.37,.49)
			guides.append(g)
			springs.append_array([g.lead,g.follow])
	stance=rig.get_bone_global_rest(joint.Hips).origin.y
	thigh_length=rig.get_bone_rest(joint.KneeL).origin.length()
	shin_length=rig.get_bone_rest(joint.FootL).origin.length()
	ankle=rig.get_bone_global_rest(joint.FootL).origin.y
	# First and last tread on the two lasts in boots.py, relative
	# to the ankle. The sole tilts around one of these during ground contact.
	var last_scale:=1.04 if model==ROWAN else .92
	var ankle_z:=rig.get_bone_global_rest(joint.FootL).origin.z
	heel_z=.072*last_scale-ankle_z
	toe_z=-.195*last_scale-ankle_z
	bag_side=signf(rig.get_bone_rest(joint.Bag).origin.x)
	# Shorter pendulum for Finch. Rowan carries the satchel lower, with
	# a little more counter-rotation and less lateral weight transfer.
	carriage=.95 if model==BASE else 1.075
	sway_scale=1.04 if model==BASE else .91
	# In bag space, include the rolled edge and projecting buckles.
	bag_centre=Vector3(-.204,.936,.023) if model==ROWAN else Vector3(.165,.913,-.093)
	bag_centre-=rig.get_bone_global_rest(joint.Bag).origin
	bag_extent=Vector3(.059,.106,.119) if model==ROWAN else Vector3(.054,.072,.051)
	if bag_side<0.:blink_in=3.34

func set_detail(level:int):
	if detail_level==level:return
	detail_level=level
	if level>0:
		for guide in guides:
			rig.reset_bone_pose(guide.top)
			rig.reset_bone_pose(guide.end)
		for spring in springs:spring.clear()
	if level==2:
		gaze=Vector2.ZERO
		expression(.25)
	for piece in hair:
		piece.visible=hair_enabled and (level==0 or piece.name=="GroomBase" or (level==1 and piece.name=="GroomBody"))

func offset_joint(id:int,delta:Vector3)->Vector3:
	var origin:=rest_offsets[id]+delta
	rig.set_bone_pose_position(id,origin)
	return origin

# A fixation leads the small settling turn of the head. Each entry is
# yaw, pitch in radians and the length of the hold. Tiny refixations
# share an aim with the previous hold. No gameplay RNG is consumed.
const LOOKS:=[
	Vector3(.019,.011,1.52), Vector3(.157,.022,.46),
	Vector3(.144,.005,1.67), Vector3(-.078,-.036,1.19),
	Vector3(-.036,-.029,.42), Vector3(-.181,.031,1.84),
	Vector3(-.159,.044,.59), Vector3(.007,.012,2.1),
	Vector3(.08,-.084,.95), Vector3(.063,-.062,.36),
	Vector3(-.031,.023,1.75)]
var fixation:=0
var hold:float=LOOKS[0].z
var follow_aim:=Vector2.ZERO
var interest:=0.

func observe(dt:float,rest:float) -> Vector2:
	hold-=dt
	if hold<=0.:
		fixation=(fixation+1)%LOOKS.size()
		hold=LOOKS[fixation].z*(1. if model==BASE else 1.16)
	var mark:Vector3=LOOKS[fixation]
	var target:=Vector2(mark.x,mark.y)*rest
	if model==BASE:target*=Vector2(.77,.82)
	else:target*=Vector2(-.78,.91)
	var attention:=smoothstep(.048,.137,target.length())
	interest=lerpf(interest,attention,1.-exp(-dt*3.9))
	follow_aim=follow_aim.lerp(target*.61,1.-exp(-dt*4.2))
	return target-follow_aim

func expression(lid:float):
	var attention:=smoothstep(.25,.86,sin(clock*1.13+.82*bag_side))
	var subtle:Vector4
	if model==BASE:
		var breath:=sin(clock*2.53-.4)
		# Let the cheek descend and the corners release with the jaw.
		var opening:=smoothstep(.04,.83,reactions.y+.20*effort)
		subtle=reactions+Vector4(.24*interest-.11*effort+.051*attention-.018,
			.086*effort-.093*opening+.012*maxf(0.,-breath)+.009*interest,
			.052+.13*attention-.06*interest-.34*opening,
			.14*attention-.088*interest+.21*opening)
	else:
		subtle=reactions+Vector4(.14*attention+.12*interest-.096*effort,.104*effort+.02*maxf(.0,sin(clock*2.53))+.043*interest,
			.079*attention,.088*sin(clock*.91)-.117)
	# Apply each channel against its last *written* value. The thresholds
	# correspond to at most 0.05 mm on the skin. Do not quantize blinks.
	if absf(previous_reaction.y-subtle.y)>.002:
		rotate_joint(joint.Jaw,-.167*subtle.y)
		previous_reaction.y=subtle.y
	var looking:=previous_gaze.distance_squared_to(gaze)>.000001
	if eye_surface and (looking or absf(previous_lid-lid)>.001):
		eye_surface.set_instance_shader_parameter(&"eye_pose",Vector3(gaze.x,gaze.y,lid))
	if looking:
		var toe_in:=.016 if model==BASE else .012
		for i in 2:
			var yaw:=gaze.x+toe_in*(2.*i-1.)
			rig.set_bone_pose_rotation(limbs[i].eye,Quaternion.from_euler(Vector3(gaze.y,yaw,0.)))
		previous_gaze=gaze
	if absf(previous_lid-lid)>.001 or absf(previous_reaction.z-subtle.z)>.01:
		for i in 2:
			var side:=limbs[i]
			var closed:=minf(1.,lid*(1.+.055*i))
			# Keep the lash just outside the cheek at full closure.
			if model==BASE:
				# The upper margin travels around a 12.1 mm globe. Lower and
				# upper weights taper to zero at the corners of the opening.
				var arc:=.00205*sin(PI*closed)+.00104*closed
				offset_joint(side.lid,Vector3(0.,-.0124*closed,-arc))
				offset_joint(side.lower,Vector3(0.,.0025*closed+.00083*subtle.z,-.00136*closed))
			else:
				var slide:=-.0018*sin(closed*PI)-.0014*smoothstep(.51,1.,closed)
				offset_joint(side.lid,Vector3(0.,-.0154*closed,slide))
				offset_joint(side.lower,Vector3.UP*(.0024*closed+.0014*subtle.z))
		previous_lid=lid
	if absf(previous_reaction.x-subtle.x)>.006:
		offset_joint(limbs[0].brow,Vector3.UP*(.00342*subtle.x))
		offset_joint(limbs[1].brow,Vector3.UP*(.006*subtle.x))
		previous_reaction.x=subtle.x
	if absf(previous_reaction.z-subtle.z)>.01:
		var lift:=Vector3(0.,.003*subtle.z,-.0016*subtle.z)
		for side in limbs:offset_joint(side.cheek,lift)
		previous_reaction.z=subtle.z
	if absf(previous_reaction.w-subtle.w)>.008:
		offset_joint(limbs[0].smile,Vector3(-.003,.00228,0.)*subtle.w)
		offset_joint(limbs[1].smile,Vector3(.003,.004,0.)*subtle.w)
		previous_reaction.w=subtle.w

var springs:=[bag,hem[0],hem[1],train,torso,scarf,strap]

func suspend():
	if cold:return
	cold=true
	last_glance=0.
	fixation=0
	hold=LOOKS[0].z
	follow_aim=Vector2.ZERO
	interest=0.
	rig.reset_bone_poses()
	previous_reaction=Vector4.ZERO
	previous_lid=-1.
	previous_gaze=Vector2.INF
	for limb in limbs:
		if limb.contact_shade:limb.contact_shade.hide()
		limb.contact_floor=INF
		limb.plant=Vector2.INF
		limb.sample_position=Vector2.INF
		limb.surface=Quaternion.IDENTITY
	terrain_drop=0.
	in_flight=false
	landing_time=0.
	crouch=0.
	balance=0.
	effort=0.
	momentum=0.
	detail_level=-1
	for s in springs:s.clear()
	pace=0.
	climb=0.
	lean=0.
	waiting=0.
	grip=0.
	gripping=false
	gaze=Vector2.ZERO
	foot_y=Vector2.ZERO

func rotate_joint(id:int,x:float,y:=0.,z:=0.)->Quaternion:
	var rotation_:=Quaternion.from_euler(Vector3(x,y,z))
	rig.set_bone_pose_rotation(id,rotation_)
	return rotation_

func secondary(dt:float,speed:float,turn:float,kick:float,bob:float,reach:float):
	var motion:=minf(1.,speed/6.1)
	var whip:=clampf(-turn*.052,-.37,.37)
	var pitch:float=-.33*motion-.145*kick-.12*bob-.19*reach
	var wave:=sin(phase*TAU)*motion
	var swish:=whip+.08*wave
	# Integrate damped springs at most four times after a hitch.
	var steps:=clampi(ceili(dt*60.),1,4)
	var h:=dt/steps
	for step in steps:
		torso.advance(Vector2(-.085*kick-.025*bob,-.12*whip),h)
		scarf.advance(Vector2(pitch*.21,swish*.35),h)
		strap.advance(Vector2(pitch*.1,swish*.19),h)
		bag.advance(Vector2(.38*pitch,.37*swish),h)
		train.advance(Vector2(-.41*motion-.1*kick-.072*bob,whip*.65),h)
		hem[0].advance(Vector2(-.14*motion-.14*wave-.055*kick,whip*.42),h)
		hem[1].advance(Vector2(-.14*motion+.14*wave-.055*kick,whip*.42),h)

# Solve the bend of each two-link guide in head space. Push the joint away
# from the jaw and the tip away from the hood and nearest shoulder.
var last_glance:=0.
var previous_feet:=Vector3.INF
var gaze_offset:=Vector2.ZERO
var breath_scale:=1.

func outside(point:Vector3,center:Vector3,r:float)->Vector3:
	var v:=point-center
	if v.length_squared()>=r*r:return point
	return center+v.normalized()*r

func comb(dt:float,turn:float,kick:float,speed:float,glance:float,head_pose:Quaternion):
	var motion:=minf(speed/6.,1.)
	var flick:=clampf((glance-last_glance)/dt,-4.,4.)
	last_glance=glance
	var wp:=global_position
	var breeze:=smoothstep(.61,.95,sin(wp.x*.29+wp.z*.43+.16*(wp.y+1.62)))
	var gust:=sin(wp.x*.14+wp.z*.19+clock*.94)*breeze
	var wind:=basis.transposed()*Vector3(.85,.24,.51)*gust
	var counter:=head_pose.inverse()
	var left:=counter*Vector3(.139,-.124,.003)
	var right:=counter*Vector3(-.139,-.124,.003)
	var hood:=counter*Vector3(0.,-.079,.099)
	var jaw:=Vector3(0.,.078,-.056)
	var steps:=clampi(ceili(dt*60.),1,4)
	var h:=dt/steps
	var base_lift:=.21*motion+.112*kick+.064*wind.z
	var base_sway:=clampf((turn+flick*.71)*.034,-.33,.33)+.078*wind.x
	for i in guides.size():
		var strand:=guides[i]
		var pivot:=strand.pivot
		var reach:=strand.reach
		var a:=strand.lead
		var b:=strand.follow
		var ripple:=sin(phase*TAU+.72*i)*motion
		var front:=strand.front
		var sign_x:=signf(pivot.x)
		var lift:=base_lift+.048*ripple
		var sway:=base_sway+.06*ripple
		var target:=Vector2(-lift,(-1. if front else 1.)*sway)
		for j in steps:
			a.advance(target*(.54 if front else .8),h)
			b.advance(.67*target-a.velocity*.042,h)
		var first:=Quaternion.from_euler(Vector3(a.angle.x,0.,a.angle.y))
		# The first link is vertical. Keep its swing without recomputing
		# a direction quaternion when the jaw did not move the joint.
		var elbow:=pivot+first*reach
		if elbow.distance_squared_to(jaw)<.073*.073:
			elbow=outside(elbow,jaw,.073)
			first=Quaternion(strand.axis,(elbow-pivot).normalized())
		var second:=Quaternion.from_euler(Vector3(b.angle.x,0.,b.angle.y))
		var rest:=strand.tip
		var free_tip:=elbow+first*(second*rest)
		var shoulder:=left if sign_x>0. else right
		if free_tip.distance_squared_to(hood)<.11*.11 or free_tip.distance_squared_to(shoulder)<.098*.098:
			var end:=outside(outside(free_tip,hood,.11),shoulder,.098)
			second=Quaternion(strand.tip_axis,(first.inverse()*(end-elbow)).normalized())
		rig.set_bone_pose_rotation(strand.top,first)
		rig.set_bone_pose_rotation(strand.end,second)


func animate(dt:float,velocity:Vector3,facing:float,look:Vector2,scramble:bool,reach:float,
		economy:=false,range_m:=0.):
	if not visible or range_m>55.:
		suspend()
		return
	if global_position.distance_squared_to(previous_feet)>16.:suspend()
	var travelling:=global_position.distance_squared_to(previous_feet)>.0000001
	previous_feet=global_position
	waiting+=dt
	var interval:=1./12. if range_m>22. else (1./30. if economy or range_m>10. else 0.)
	if not cold and waiting+.0001<interval:return
	dt=clampf(waiting,.001,.1)
	waiting=0.
	var speed:=Vector2(velocity.x,velocity.z).length()
	var jog:=smoothstep(1.9,3.35,speed)
	var sprint:=smoothstep(3.35,6.1,speed)
	var run:=.4*jog+.6*sprint
	if cold:
		rotation.y=facing
		last_speed=speed
		cold=false
	var yaw:=rotation.y
	var delta:=wrapf(facing-yaw,-PI,PI)*(1.-exp(-dt*17.))
	if delta!=0.:
		yaw+=delta
		rotation.y=yaw
	var turn:=delta/dt
	var kick:=clampf((speed-last_speed)/maxf(.1,dt*38.),-1.,1.)
	last_speed=speed
	clock+=dt
	var blend:=1.-exp(-dt*13.)
	var response:=1.-exp(-dt*10.)
	effort=lerpf(effort,run,response)
	momentum=lerpf(momentum,kick,1.-exp(-dt*7.5))
	crouch=lerpf(crouch,1. if crouching and not scramble else 0.,response)
	var low:=crouch*(1.-reach)
	pace=lerpf(pace,smoothstep(.03,1.65,speed),blend)
	climb=lerpf(climb,1. if scramble and speed>.1 else 0.,blend)
	lean=lerpf(lean,clampf(turn*.027,-.16,.16)*pace,blend)
	# Shorten support as stride grows. The sole travels about 82 cm in
	# stance from walk through sprint, keeping each leg within reach.
	var stride:=1.87+.56*jog+1.12*sprint-.58*climb-.49*low
	ground_fraction=.435-.1*jog-.101*sprint+.057*climb
	if model==BASE:
		# Maintain the contact path length while shortening a walk to
		# include double support. Carry cadence through braking.
		run=effort
		var walking:=1.-smoothstep(0.,.4,run)
		stride=1.49+.94*(1.-walking)+1.12*maxf(0.,(run-.4)/.6)-.37*climb-.33*low
		ground_fraction=minf(.64,(.812-.16*climb-.112*low)/stride)
	# Recover from flight on the leading foot and flex into the landing.
	if in_flight and not jumping:
		landing_time=.23
	in_flight=jumping
	landing_time=maxf(0.,landing_time-dt)
	var impact:=sin(PI*pow(1.-landing_time/.23,.7)) if landing_time>0. else 0.
	if not jumping:phase=fposmod(phase+speed*dt/stride,1.)
	# Keep the feet distance-driven. Read captured upper body motion at
	# the same R/L contact phase even when changing speed half way through.
	var gait:=pace*(1.-tuck)*(1.-.91*climb)*(1.-reach)*(1.-.79*low)
	var body:=Vector4.ZERO
	var arms:=Vector4.ZERO
	if gait>.001:
		var tick:=phase*Stride.COUNT
		var start:=int(tick)
		var stop:=(start+1)%Stride.COUNT
		var t:=tick-start
		# Only sample both recordings during the cross-fade.
		if effort<.9999:
			var walk_body:Vector4=Stride.WALK_BODY[start]
			var walk_arms:Vector4=Stride.WALK_ARMS[start]
			body=walk_body.lerp(Stride.WALK_BODY[stop],t)
			arms=walk_arms.lerp(Stride.WALK_ARMS[stop],t)
		if effort>.0001:
			var run_body:Vector4=Stride.RUN_BODY[start]
			var run_arms:Vector4=Stride.RUN_ARMS[start]
			run_body=run_body.lerp(Stride.RUN_BODY[stop],t)
			run_arms=run_arms.lerp(Stride.RUN_ARMS[stop],t)
			body=body.lerp(run_body,effort) if effort<.9999 else run_body
			arms=arms.lerp(run_arms,effort) if effort<.9999 else run_arms
	var bob:=lerpf(-cos(2.*TAU*(phase-lerpf(.051,.105,run))),body.x,.74*gait)*pace
	var sway:=cos(TAU*phase)*pace
	var breath:=sin(clock*2.53)*breath_scale
	var near_detail:=range_m<14.
	if near_detail:secondary(dt,speed,turn,kick,bob,reach)
	set_detail(0 if near_detail else (1 if range_m<25. else 2))
	var rest:=(1.-pace)*(1.-reach)
	var idle_aim:=observe(dt,rest) if near_detail else Vector2.ZERO
	var settle_aim:=follow_aim if near_detail else Vector2.ZERO
	var finch:=model==BASE
	var squat:=(.009 if finch else .016)*rest+.027*pace+.032*run+.056*impact+.088*climb+.305*reach+.257*low
	var height:=stance-squat-.036*tuck+(.015+.019*run)*bob+.002*breath
	var shift:=(sin(clock*.91*carriage)*.009+.041*bag_side)*rest*(1.-.67*low)
	# Let the supporting hip carry the satchel. The free hand hangs a
	# little farther back until she turns, crouches or moves to grasp.
	var slack:=rest*(1.-low)*(1.-climb) if model==BASE else 0.
	var transfer_weight:=slack*(.5+.5*sin(.84*clock+.4))
	if finch:
		# A small weight transfer about centre. A permanent hip offset also
		# rolls both spine joints and doubles the drop at the loaded wrist.
		shift=slack*(.002*bag_side+.009*sin(clock*.91*carriage)+.003*sin(clock*1.36))
	var curl:=.059+.056*pace+.156*effort+.084*impact+.21*climb+.49*reach+.46*low+.115*momentum+.023*body.w*gait
	# Shift over the supporting leg. Counter-rotate the shoulders so the
	# head stays quiet even when the unloaded side of the pelvis drops.
	var transfer:=cos(TAU*(phase-ground_fraction*.5))*pace*(1.-tuck)
	var twist:=lerpf(sway,body.z,.51*gait)*carriage
	var roll:=.024*body.y*gait
	# Fit both contact patches before posing the pelvis. On a traverse
	# the uphill knee flexes while the lower foot limits hip height.
	for i in 2:
		plan_step(i,limbs[i],fposmod(phase+i*.5,1.),run,reach,low,stride,dt,near_detail,travelling)
	var crossfall:=clampf((foot_y.y-foot_y.x)*.66,-.11,.11)
	balance=lerpf(balance,crossfall,1.-exp(-dt*11.))
	var pelvis:=Vector3(shift-(.022-.01*run)*transfer*sway_scale,height,.093*reach+.125*low+(.008 if finch else .015)*rest)
	var hip_turn:=Quaternion.from_euler(Vector3(-.038*pace-.093*low,-.082*sway+1.51*shift,1.38*shift-.034*transfer+balance+roll))
	var drop:=0.
	for side in limbs:
		if side.loaded<.001:continue
		var d:=pelvis+hip_turn*rest_offsets[side.hip]-side.goal
		var span:=thigh_length+shin_length-.005
		var limit:=sqrt(maxf(.01,span*span-d.x*d.x-d.z*d.z))
		drop=maxf(drop,(d.y-limit)*side.loaded)
	# A new, lower tread can arrive before the knee has yielded. Limit
	# vertical velocity on approach and absorb part of the step at the knee.
	if finch and pace>.01:
		# Anticipate a lower landing from the sample already taken under
		# the swinging boot. Do not bias height on a level floor.
		var landing:float=maxf(0.,-minf(foot_y.x,foot_y.y))
		drop=maxf(drop,minf(.042,landing*.61)*pace)
		drop=minf(drop,terrain_drop+dt*.94)
	terrain_drop=clampf(maxf(drop,terrain_drop-dt*.83),0.,.26)
	pelvis.y-=terrain_drop
	rig.set_bone_pose_position(joint.Hips,pelvis)
	rig.set_bone_pose_rotation(joint.Hips,hip_turn)
	var spine_pose:=rotate_joint(joint.Spine,-curl*.61+.014*breath+torso.angle.x,.112*sway+.14*reach-1.24*shift,lean+torso.angle.y-1.35*shift-.73*balance)
	var chest_pose:=rotate_joint(joint.Chest,-curl*.39-.024*breath,.126*twist+.06*reach-1.68*shift,.032*transfer-1.16*shift-.24*balance-(.002 if finch else .013)*bag_side*rest-.77*roll)
	var glance:=.57*sin(look.x-yaw)
	var neck:=rotate_joint(joint.Neck,.47*curl+.32*settle_aim.y,.26*glance-.055*sway+.32*settle_aim.x)
	var head:=rotate_joint(joint.Head,.39*curl+.31*look.y-.32*reach+.013*breath-.065
			+(.052 if model==BASE else 0.)+.68*settle_aim.y,
			.45*glance-.069*twist+(.021 if model==BASE else .036)*sin(clock*1.7)+.68*settle_aim.x,
			-.55*lean+.034*bag_side*rest-(.21 if model==BASE else .37)*settle_aim.x+.042*transfer_weight)
	if near_detail and not guides.is_empty():comb(dt,turn,kick,speed,glance,neck*head)
	rotate_joint(joint.Scarf,scarf.angle.x,0.,scarf.angle.y)
	rotate_joint(joint.Strap,strap.angle.x,0.,strap.angle.y)
	rotate_joint(joint.Train,minf(0.,train.angle.x)-.22*reach-.24*low,0.,train.angle.y)
	var bag_pose:=rotate_joint(joint.Bag,minf(.02,bag.angle.x)-.15*reach,0.,bag.angle.y)
	blink_in-=dt
	if blink_in<-.1:
		blink_id+=1
		blink_in=2.4+1.32*sin(blink_id*4.27)
	# Fast blink closure, slower reopening. Upper lid follows downward gaze.
	var openness:=.869+.016*bag_side+.013*breath-.045*effort+clampf(gaze.y*.41,-.13,.056)+.053*reactions.x
	if model==BASE:
		# On a quick look up the brow leads. Keep the upper lid resting
		# on the iris as the chin follows, including during a reaction.
		openness=clampf(openness+.064+.028*interest-.012*maxf(0.,reactions.x),.69,.965)
	var lid:=1.-openness*smoothstep(.006,.073 if blink_in>0. else .096,absf(blink_in))
	var focus:=idle_aim.x
	var pitch:=clampf(.22*look.y-.34*reach+.037*rest+.023*momentum,-.26,.22)
	pitch+=idle_aim.y+(-.022 if model==BASE else -.029)*rest
	var aim:=Vector2(glance*.27+focus,pitch)+gaze_offset
	gaze=gaze.lerp(aim,1.-exp(-dt*(27. if model==BASE else 22.)))
	if detail_level<2:
		expression(lid)
	var next_grip:=.46-(.192 if model==BASE else .135)*rest+.52*effort+.16*climb+.059*slack+.066*transfer_weight
	if absf(grip-next_grip)>.003 or reach>0. or gripping:
		grip=lerpf(grip,next_grip,blend)
		gripping=reach>0.
		curl_fingers(reach)
	for i in 2:
		var side:=limbs[i]
		var sign_:=i*2.-1.
		var swing:=sign_*sway
		var loaded:=sign_==bag_side
		# Let the upper arm swing behind the torso, with a softer bend
		# through the passing pose and a firmer elbow at running speed.
		var drive:=lerpf((.32+.24*effort)*swing,arms[i*2]*carriage,gait)
		var walking:=gait*(1.-effort)
		drive-=.105*walking
		var arm:=.08+.32*tuck+.052*bag_side*sign_*rest+drive*(.88 if loaded else 1.)+.78*climb+.41*low-.062*momentum
		var elbow:=.36*tuck+lerpf(.284+.074*sign_*rest+.088*pace+.98*effort,arms[i*2+1],gait)+.37*climb+.42*low
		elbow=lerpf(elbow,.27+.092*swing,walking*.55)
		if finch:
			# The rest forearm already angles forward. Let the elbow settle
			# behind the ribcage without carrying the hand out in front.
			arm-=rest*(.107+.052*bag_side*sign_)+.012*sign_*slack
			elbow-=(.096+.062*sign_)*slack
			arm-=drive*.075*gait
		if i==0:
			arm=lerpf(arm,.83,reach)
			elbow=lerpf(elbow,.27,reach)
		else:arm-=.25*reach
		var settle:=(.065 if loaded else .108)
		var shoulder:=Vector3(0.,(-.008 if loaded else .003)*rest+.009*absf(drive),-.029*drive-.005*rest)
		var clearance:=.083 if loaded else 0.
		var wrist_y:=.31*run-.1+.29*rest
		if finch:
			settle=.012
			shoulder=Vector3(0.,-.001*sign_*rest+.006*absf(drive),-.034*drive-.002*rest)
			clearance*=1.-rest
			wrist_y-=.06*slack
		var upper_arm:=rotate_joint(side.arm,arm-elbow*.32+.13*run,sign_*(.034+.093*run),sign_*(.008+.026*run+.008*breath-settle*rest))
		var origin:=offset_joint(side.arm,shoulder)
		var forearm:=rotate_joint(side.elbow,elbow,sign_*(.121*run-.099-clearance+.17*rest),sign_*(clearance-.088-.065*run+.052*rest))
		var wrist:=rotate_joint(side.hand,.082*swing-.07*rest-.038*momentum,sign_*wrist_y,sign_*(.039*rest-.061*effort))
		if loaded and near_detail:
			clear_bag(side,i,spine_pose,chest_pose,bag_pose,origin,upper_arm,forearm,wrist)
		leg(i,side,effort,reach+low,pelvis,hip_turn)

# Compose just the loaded arm in bag space. Hips is the common ancestor.
# Reading global poses partway through posing forces skeleton updates while
# the other arm and legs are still dirty.
func clear_bag(side:Limb,i:int,spine:Quaternion,chest:Quaternion,pouch:Quaternion,
		origin:Vector3,arm:Quaternion,elbow:Quaternion,hand:Quaternion):
	var inv:=pouch.inverse()
	var into_bag:=inv*spine*chest
	var pivot:=rest_offsets[joint.Spine]-rest_offsets[joint.Bag]+spine*rest_offsets[joint.Chest]
	var shoulder:=inv*pivot+into_bag*origin
	var upper:=into_bag*arm
	var lower:=upper*elbow
	var wrist:=shoulder+upper*rest_offsets[side.elbow]+lower*rest_offsets[side.hand]
	var knuckle:=wrist+lower*(hand*rest_offsets[fingers[15*i+6]])
	var correction:=maxf(arm_clearance(wrist,shoulder),arm_clearance(knuckle,shoulder))
	if correction<=0.:return
	var axis:=into_bag.inverse()*Vector3.BACK
	var turn:=Quaternion(axis.normalized(),bag_side*minf(correction,.34))
	rig.set_bone_pose_rotation(side.arm,turn*arm)

func arm_clearance(p:Vector3,shoulder:Vector3)->float:
	var v:=p-bag_centre
	var separation:=maxf(absf(v.y)-bag_extent.y,absf(v.z)-bag_extent.z)
	var move:=bag_extent.x+.046-bag_side*v.x
	return move*(1.-smoothstep(.025,.112,separation))/maxf(.19,shoulder.y-p.y)

# Curl towards the palm. Keep the thumb across the index and close the
# reaching hand as the pickup reaches its contact frame.
const KNUCKLE_BEND=[.84,1.11,.7]

func curl_fingers(reach:float):
	# Without a pickup both hands have the same curl and opposite Z bend.
	# Reflect about the YZ plane. The rotation about X stays unchanged.
	var mirror:=reach<=0.
	for i in (1 if mirror else 2):
		var amount:=grip
		if i==0 and not mirror:
			amount=grip*(1.-reach)+.78*smoothstep(.74,1.,reach)
		var sign_:=1.-2.*i
		var relax:=maxf(0.,.62-amount)*(1.-reach)
		for j in 15:
			var digit:=floori(j/3.)
			var bend:float=sign_*KNUCKLE_BEND[j%3]*amount*(.87+.078*digit)
			var curl:Quaternion
			if j<3:
				curl=Quaternion.from_euler(Vector3(-.47*amount,0.,bend*.34))
			else:
				curl=Quaternion(Vector3.BACK,bend)
				# Spread at the first knuckle only. Close at contact.
				if j%3==0:
					curl*=Quaternion(Vector3.RIGHT,(digit-2.42)*.084*relax)
			rig.set_bone_pose_rotation(fingers[15*i+j],curl)
			if mirror:
				rig.set_bone_pose_rotation(fingers[15+j],Quaternion(curl.x,-curl.y,-curl.z,curl.w))

# Sample the tread centre, heel, toe and both edges. A discontinuous
# stair riser must not tip the whole foot like a ramp. In that case
# settle the sole onto the higher tread instead.
func ground_patch(side:Limb,point:Vector2,forward:Vector2):
	var across:=Vector2(-forward.y,forward.x)
	var centre:float=floor_sample.call(point)
	var toe:float=floor_sample.call(point-forward*toe_z)
	var heel:float=floor_sample.call(point-forward*heel_z)
	var left:float=floor_sample.call(point-across*.048)
	var right:float=floor_sample.call(point+across*.048)
	var dx:=(right-left)/.096
	var dz:=(heel-toe)/(heel_z-toe_z)
	side.broken_plane=absf(toe-toe_z*dz-centre)>.003 or absf((left+right)*.5-centre)>.003
	if absf(toe-toe_z*dz-centre)>.036:dz=0.
	if absf((left+right)*.5-centre)>.024:dx=0.
	var slope:=Vector2(dx,dz).limit_length(.62)
	side.gradient=slope
	side.alignment=Quaternion(Vector3.UP,Vector3(-slope.x,1.,-slope.y).normalized())
	var edge:=maxf(right-.048*slope.x,left+.048*slope.x)
	var ends:=maxf(toe-toe_z*slope.y,heel-heel_z*slope.y)
	side.ground=maxf(centre,maxf(edge,ends))
	side.sample_position=point
	side.sample_forward=forward

func plan_step(i:int,side:Limb,t:float,run:float,reach:float,low:float,stride:float,dt:float,detail:bool,travelling:bool):
	# Move the contact patch at ground speed. Recover on a curved path with
	# a higher trailing heel than leading toe and a shorter reach when running.
	var s:=i*2.-1.
	var support:=ground_fraction
	var extent:=stride*support*.5
	var swing:=clampf((t-support)/(1.-support),0.,1.)
	var contact:=minf(t/support,1.)
	var z:=lerpf(-extent,extent,contact)
	var rise:=0.
	var arc:=1.
	if swing>0.:
		rise=sin(PI*swing)
		arc=cos(PI*swing)
		# Hermite recovery has the same fore-aft velocity at toe-off and
		# heel strike as the distance-driven stance. Avoid a kick at wrap.
		var tangent:=stride*(1.-support)
		z=extent*(1.-2.*smoothstep(0.,1.,swing))+tangent*swing*(1.-swing)*(1.-2.*swing)
	z=(z+.052+.024*run)*pace+(.031 if model==BASE else .076)*s*bag_side*(1.-pace)*(1.-reach)
	var x:=s*lerpf(.126 if bag_side<0. else .102,.075-.007*run,pace)+.022*s*reach+.048*s*low
	# Lock the loaded sole in world space through changes in heading and
	# stride length. Release before recovery, or when pivoting out of reach.
	if not jumping and model==BASE and detail and travelling and pace>.68 and reach<.01 and swing==0.:
		var root:=global_transform
		var at:=root*Vector3(x,0.,z)
		var point:=Vector2(at.x,at.z)
		if not side.plant.is_finite():side.plant=point
		var error:=(side.plant-point).limit_length(.112)
		side.plant=point+error
		var local:=root.basis.transposed()*Vector3(error.x,0.,error.y)
		var hold:=1.-smoothstep(.74,1.,contact)
		x+=local.x*hold
		z+=local.z*hold
	else:
		side.plant=Vector2.INF
	var lift:=rise*(.064+.16*run+.128*climb)*(1.+.52*arc)*pace
	lift+=.023*smoothstep(.58,.82,swing)*(1.-smoothstep(.87,1.,swing))*pace
	if model==BASE:
		# Keep the returning foot low in a walk. Restore clearance as
		# the heel folds up into a run or on a climb.
		lift*=.69+.31*maxf(run,climb)
	var heel:=.233-.134*run
	var toe:=-.45-.22*run
	var roll:=heel*(1.-smoothstep(0.,.24,contact))+toe*smoothstep(.64,1.,contact)
	if swing>0.:
		roll=lerpf(toe,heel,smoothstep(.22,.88,swing))-(.18+.086*run)*rise
	roll*=pace
	if jumping:
		# Tuck the trailing foot and bring the leading knee forward.
		z=lerpf(z,.19*s,tuck)
		lift=lerpf(lift,.13+.043*s,tuck)
		roll=lerpf(roll,-.28-.14*s,tuck)
	var pitch:=Quaternion(Vector3.RIGHT,roll)
	var foot:=pitch if pace>.99999 else Quaternion.from_euler(Vector3(roll,-s*.083*(1.-pace),0.))
	var pivot:=Vector3(0.,-ankle,heel_z if roll>=0. else toe_z)
	var offset:=pivot-pitch*pivot
	var target:=0.
	var alignment:=Quaternion.IDENTITY
	side.loaded=1.-smoothstep(0.,.18,swing)*(1.-smoothstep(.82,1.,swing))*pace
	if jumping:
		side.loaded=0.
	elif detail and floor_sample.is_valid():
		var root:=global_transform
		var at:=root*Vector3(x,0.,z)
		var point:=Vector2(at.x,at.z)
		var forward:=Vector2(-root.basis.z.x,-root.basis.z.z)
		# In free swing there is no contact plane to fit. Keep checking the
		# elevation under the swinging foot. Restore the five-point footprint
		# before touchdown or immediately on steps, rock or a steep traverse.
		var airborne:=side.loaded<.5 and lift>.032 and side.sample_position.is_finite() and side.gradient.length_squared()<.04
		var ground:=side.ground
		if airborne:
			ground=floor_sample.call(point)
			airborne=absf(ground-side.ground)<.024
		if not airborne:
			if point.distance_squared_to(side.sample_position)>(.000036 if model==BASE else .0004) or forward.dot(side.sample_forward)<.999:
				ground_patch(side,point,forward)
			ground=side.ground
		alignment=side.alignment
		target=clampf(ground-root.origin.y,-.26,.31)
	# Preserve a stationary world patch while the root changes elevation.
	# Ease the sole away from the ground tangent in flight.
	var contact_rotation:=alignment
	if side.loaded>=1.:
		foot_y[i]=target
		side.surface=alignment
	else:
		var response:=lerpf(1.-exp(-dt*28.),1.,side.loaded)
		foot_y[i]=lerpf(foot_y[i],target,response)
		side.surface=side.surface.slerp(alignment,response)
		contact_rotation=Quaternion.IDENTITY.slerp(side.surface,.32+.68*side.loaded)
	side.sole=contact_rotation*foot
	side.goal=Vector3(x,lift+foot_y[i],z)+contact_rotation*(Vector3.UP*ankle+offset)

	# Plane fitting uses the untipped footprint. Sample the actual rolled
	# sole against narrow treads and risers, including heel and toe lift.
	if not jumping and model==BASE and detail and floor_sample.is_valid() and lift<.105 and (side.broken_plane or side.gradient.length_squared()>.0001 or absf(target)>.003):
		var pos:=global_transform*side.goal
		var basis_world:=global_basis*Basis(side.sole)
		var sole:=pos-basis_world.y*ankle
		var gap:=INF
		for pad in [sole,sole+basis_world.z*heel_z,sole+basis_world.z*toe_z,sole+basis_world.x*.048,sole-basis_world.x*.048]:
			var floor_y:float=floor_sample.call(Vector2(pad.x,pad.z))
			gap=minf(gap,pad.y-floor_y)
		var settle:=lerpf(minf(0.,gap),gap,side.loaded)
		var corrected:=side.goal.y-settle
		if is_finite(side.contact_floor) and pace>.01:
			corrected=maxf(corrected,side.contact_floor-dt*1.55)
		side.contact_floor=corrected
		side.goal.y=corrected
	else:side.contact_floor=INF
	if model==BASE and DisplayServer.get_name()!="headless":
		var cast:=not jumping and detail and floor_sample.is_valid() and lift<.06
		if cast:
			if not side.contact_shade:side.contact_shade=contact_decal()
			var sole_centre:=Vector3(0.,-ankle,(heel_z+toe_z)*.5)
			side.contact_shade.transform=Transform3D(Basis(side.sole),side.goal+side.sole*sole_centre)
			side.contact_shade.modulate.a=1.-smoothstep(.001,.06,lift)
			side.contact_shade.show()
		elif side.contact_shade:side.contact_shade.hide()

func leg(i:int,side:Limb,run:float,reach:float,pelvis:Vector3,hip_turn:Quaternion):
	var s:=i*2.-1.
	var goal:=side.goal
	var foot:=side.sole
	var to_foot:=goal-(pelvis+hip_turn*rest_offsets[side.hip])
	var axis:=to_foot.normalized()
	var pole:=Vector3(s*(.052+.16*reach),0.,-1.).slide(axis).normalized()
	var d:=clampf(to_foot.length(),.16,thigh_length+shin_length-.0016)
	var along:=(d*d+thigh_length*thigh_length-shin_length*shin_length)/(2.*d)
	var knee:=axis*along+pole*sqrt(maxf(0.,thigh_length*thigh_length-along*along))
	var upper:=Quaternion(side.thigh_axis,knee.normalized())
	var lower:=Quaternion(side.shin_axis,(axis*d-knee).normalized())
	rig.set_bone_pose_rotation(side.hip,hip_turn.inverse()*upper)
	rig.set_bone_pose_rotation(side.knee,upper.inverse()*lower)
	rig.set_bone_pose_rotation(side.foot,lower.inverse()*foot)
	# Follow the leading thigh so the coat clears it, then let the cloth trail.
	var cloth:Spring=hem[i]
	rotate_joint(side.hem,maxf(atan2(-knee.z,-knee.y)*.91-.02,cloth.angle.x),0.,cloth.angle.y+s*(.055*run+.12*reach))
