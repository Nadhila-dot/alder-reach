extends RefCounted

const Returnee=preload("res://scripts/characters/returnee.gd")
var actor:=Returnee.new()
var crouch:=0.
var support_y:=-INF
var on_deck:=false
var first_person:=false
var zoom:=2.78
var reach:=zoom
var facing:=0.
var glove:=Node3D.new()
var last:=Vector3.INF
var cached_eye:=Vector3.INF
var safe:=0.
var fov:=53.
var cab_pose:=Transform3D.IDENTITY
var in_cab:=false
var cab_first_person:=false

func setup(island):
	select_survivor(island)
	island.game.camera.add_child(glove)
	glove.add_child(island.hand)
	facing=island.game.view_yaw

func select_survivor(island):
	var model:=Returnee.ROWAN if island.get_node("/root/GameState").survivor=="rowan" else Returnee.BASE
	if actor.get_parent():
		if actor.model==model:return
		island.remove_child(actor)
		actor.queue_free()
		actor=Returnee.new()
	actor.model=model
	actor.name="Returnee"
	actor.floor_sample=boot_height.bind(island.game)
	island.add_child(actor)
	cab_first_person=false
	last=Vector3.INF

func boot_height(p:Vector2,game)->float:
	# Sample only the supporting plane. A boot next to a case must not
	# reach for its lid or bend the knee over the edge of a wagon.
	if is_finite(support_y):
		if on_deck:
			var deck:float=game.sandbox.train.deck_height(p,.8)
			if is_finite(deck):return deck
		return support_y
	if actor.model!=actor.BASE or not game.sandbox or not game.land.railway:return game.ground_at(p)
	var base:float=game.land.railway.surface(p,game.land.height(p),true)
	return game.forest.soil.surface_at(p,base)

func handle(event:InputEvent,key:int)->bool:
	if key==KEY_C:
		first_person=not first_person
		return true
	if event is InputEventMouseButton and event.pressed and not first_person:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=maxf(.93,zoom-.25)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(4.25,zoom+.25)
		else:return false
		return true
	return false

func cab_body(inside:bool):
	if cab_first_person==inside:return
	cab_first_person=inside
	# Keep the actual outfit, hands and boots in view below the cab camera.
	for mesh in actor.meshes:
		if mesh.name not in [&"Outfit",&"Hands"]:mesh.visible=not inside
	if not inside:actor.detail_level=-1

func end_ride():
	if not in_cab:return
	in_cab=false
	cab_body(false)
	actor.suspend()
	actor.basis=Basis.IDENTITY

func ride(g,train,dt:float):
	if not in_cab:
		actor.suspend()
		in_cab=true
		cab_pose=Transform3D.IDENTITY
		last=Vector3.INF
	glove.hide()
	actor.show()
	actor.crouching=false
	actor.jumping=false
	actor.tuck=0.
	# Solve the stride in metres on the oak floor. The wheels' world
	# velocity must never drive the walk cycle or drag a planted boot.
	var p:Vector2=train.foot
	var v:Vector2=train.cab_velocity
	cab_pose.origin=Vector3(p.x,train.engine.cab.FLOOR,p.y)*train.EngineModel.CAB_SCALE
	actor.transform=cab_pose
	var ground:=actor.floor_sample
	actor.floor_sample=Callable()
	var heading:float=train.look if train.cab and train.walking else train.cab_facing
	actor.animate(dt,Vector3(v.x,0.,v.y),heading,Vector2(heading,-.09),
		false,0.,g.economy or g.low_spec,0. if train.cab else train.orbit_distance)
	cab_body(train.cab)
	actor.floor_sample=ground
	cab_pose=actor.transform
	actor.global_transform=train.engine.cab.global_transform.orthonormalized()*cab_pose

func hide_actor():
	end_ride()
	actor.hide()
	actor.suspend()
	glove.show()
	last=Vector3.INF

# Walk the short camera arm using the game's own terrain and rock queries.
# Cache the result while standing still. Snap inward, ease outward.
func clearance(g,origin:Vector3,offset:Vector3)->float:
	if origin==last and offset==cached_eye:return safe
	last=origin
	cached_eye=offset
	safe=1.
	var count:=ceili(offset.length()/.23)
	var prev:=origin
	var train:Vector2=g.sandbox.train.position_2d()
	for i in range(1,count+1):
		var a:=float(i)/count
		var at:=origin+offset*a
		var p:=Vector2(at.x,at.z)
		var car:Vector2=(p-g.here).rotated(g.yaw)
		if at.y<g.land.height(p)+.19 or not g.land.clear(p,.135,at.y) or g.forest.soil.intersects(prev,at) \
				or (absf(car.x)<1.16 and absf(car.y)<2.47 and at.y<g.car.position.y+2.42) \
				or (p.distance_squared_to(train)<256. and g.sandbox.train.occupies(p,.13,at.y-.12)):
			safe=maxf(0.,a-1.3/count)
			break
		prev=at
	return safe

func camera(g,feet:Vector3,dt:float):
	end_ride()
	var s=g.sandbox
	var eye:Camera3D=g.camera
	var moving:bool=not s.blocked()
	var v:Vector2=g.walk_velocity if moving else Vector2.ZERO
	var grabbing:=0.
	# At a ledge the collision solver can temporarily remove one axis of
	# travel. Keep the intended jump heading through that contact.
	var heading:Vector2=g.jump_direction if g.jumping else v
	if heading.length_squared()>.01:facing=atan2(-heading.x,-heading.y)
	if s.hand.visible:
		var t:float=s.hand.elapsed/s.hand.duration
		grabbing=smoothstep(0.,.47,t)*(1.-smoothstep(.58,1.,t))
		if s.grabbing:
			var to:Vector2=s.grabbing.point-g.walker
			facing=atan2(-to.x,-to.y)
	actor.crouching=moving and g.sneaking
	crouch=lerpf(crouch,1. if actor.crouching else 0.,1.-exp(-10.*dt))
	if first_person:
		eye.position.y-=.37*crouch
		facing=g.view_yaw
		hide_actor()
		return
	var close_up:=1.-smoothstep(.93,2.65,zoom)
	var pivot:=feet+Vector3.UP*(1.17+(actor.stance-.91)*1.7-.17*grabbing+.32*close_up-.31*crouch)
	var orbit:=Basis.from_euler(Vector3(g.pitch,g.view_yaw,0))
	var offset:Vector3=orbit.z*zoom+orbit.x*lerpf(.56,.12,close_up)
	var target:=zoom*clearance(g,pivot,offset)
	reach=minf(target,lerpf(reach,target,1.-exp(-dt*9.)))
	if reach<.72:
		actor.hide()
		actor.suspend()
		glove.show()
		return
	glove.hide()
	actor.show()
	actor.global_position=feet
	support_y=s.platform_at(g.walker) if not g.jumping else -INF
	on_deck=is_finite(support_y) and is_finite(s.train.deck_height(g.walker))
	actor.jumping=g.jumping
	actor.tuck=0.
	if g.jumping:
		# Reach for the landing surface early on raised decks. Stepping
		# down off the same edge needs only a small bend, no takeoff.
		var clearance_y:float=feet.y-g.walk_height(g.walker)
		var bend:=1.-smoothstep(1.6,g.JUMP_SPEED,absf(g.jump_speed))
		if not g.jump_takeoff:bend=.35*smoothstep(0.,2.,-g.jump_speed)
		actor.tuck=bend*smoothstep(0.,.25,clearance_y)
	var climbing:bool=g.climb_left>0.
	actor.animate(dt,Vector3(v.x,0.,v.y),facing,Vector2(g.view_yaw,g.pitch),climbing,grabbing,g.economy or g.low_spec)
	eye.position=pivot+offset*(reach/zoom)
	eye.rotation=Vector3(g.pitch,g.view_yaw,0)
	fov=lerpf(fov,53.+smoothstep(3.5,6.1,v.length())*3.-9.*close_up,1.-exp(-dt*9.))
	eye.fov=fov
