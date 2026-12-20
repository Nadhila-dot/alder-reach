extends "res://tests/character_sheet.gd"
# Fixed viewports, animation phases and exposures for revision comparisons.
const DT:=1./60.
var folder:=OS.get_environment("ALDER_TEST_DIR")
var view:SubViewport
var cam:Camera3D
var turn:Node3D
var actor:Returnee
var game
var who:String
var offset:float
var options:=OS.get_cmdline_user_args()

func run():
	root.unfocusable=true
	if not folder.is_absolute_path() or not DirAccess.get_files_at(folder).is_empty() or DisplayServer.get_name()=="headless" or root.get_node("GameState").directory!=folder:
		push_error("Use a new absolute ALDER_TEST_DIR and a windowed renderer")
		quit(1)
		return
	RenderingServer.render_loop_enabled=false
	if not "--field" in options:
		view=studio()
		cam=view.get_camera_3d()
		turn=Node3D.new()
		view.add_child(turn)
		for name_ in ["finch","rowan"]:
			who=name_
			offset=0. if who=="finch" else .087
			actor=Returnee.new()
			actor.model=Returnee.BASE if who=="finch" else Returnee.ROWAN
			turn.add_child(actor)
			await inspect_actor()
			actor.free()
		view.free()
	if not "--studio" in options:await field()
	RenderingServer.render_loop_enabled=true
	await process_frame
	OS.delay_msec(200)
	print("Inspection exported to ",folder)
	quit()

func shot(label:String):
	await process_frame
	RenderingServer.force_draw(false,DT)
	var image:=view.get_texture().get_image()
	var path:=folder.path_join(who+"-"+label+".jpg")
	if image.save_jpg(path,.965)!=OK:push_error(path)

func frame_subject(yaw:float,centre:Vector3,height:float,wide:=true):
	turn.rotation.y=yaw
	view.size=Vector2i(1280,960) if wide else Vector2i(960,1440)
	cam.size=height
	cam.position=centre-Vector3.BACK*5.7
	cam.look_at(centre)

func pose(speed:=0.,grasp:=0.):
	actor.suspend()
	actor.blink_in=3.
	actor.phase=0.
	actor.clock=0.
	for i in 60:
		actor.animate(DT,Vector3.FORWARD*speed,0.,Vector2(-.08,-.04),false,grasp)

func inspect_actor():
	pose()
	# Flush newly registered skin bindings before saving the first pose.
	await process_frame
	RenderingServer.force_draw(false,DT)
	var centre:=Vector3.UP*.913
	var head:=Vector3.UP*(1.596+offset)
	for label in ["front","side","rear","quarter"]:
		var angle:float={"front":0.,"side":-PI/2.,"rear":PI,"quarter":-.655}[label]
		frame_subject(angle,centre,2.04,false)
		await shot(label)
	frame_subject(-.25,head,.429)
	await shot("face")
	frame_subject(-1.57,head,.44)
	await shot("profile")
	frame_subject(2.44,head,.469)
	await shot("hair")
	# Keep the lens fixed to isolate gaps caused by dropping a hair layer.
	# A magnified inspection, distinct from the third-person field views.
	frame_subject(-.61,head+Vector3.UP*.05,.425)
	cam.position.y+=3.
	cam.look_at(head+Vector3.UP*.05)
	for level in 3:
		actor.set_detail(level)
		await shot("crown%d"%level)
	actor.set_detail(0)
	pose()
	frame_subject(.38,Vector3.UP*(1.204+offset*.72),.723)
	await shot("jacket")
	frame_subject(-1.21,Vector3.ZERO,.365)
	var wrist:Vector3=actor.rig.get_bone_global_pose(actor.joint.HandR).origin
	frame_subject(-1.21,actor.rig.to_global(wrist)-Vector3.UP*.052,.34)
	await shot("hand")
	frame_subject(-.77,Vector3.UP*.147,.395)
	await shot("boots")
	frame_subject(-1.51,Vector3(0.,.117,-.053),.392)
	await shot("last")
	frame_subject(2.83,Vector3.UP*.152,.382)
	await shot("heels")
	frame_subject(-.5,centre,2.04,false)
	for label in ["walk","jog","run","crouch"]:
		var low:bool=label=="crouch"
		if "crouching" in actor:actor.set("crouching",low)
		pose({"walk":1.875,"jog":3.35,"run":6.1,"crouch":0.}[label],1. if low and not "crouching" in actor else 0.)
		await shot(label)
	if "crouching" in actor:actor.set("crouching",false)
	pose()
	var clay:=StandardMaterial3D.new()
	clay.albedo_color=Color("adaaa5")
	clay.roughness=.72
	clay.cull_mode=BaseMaterial3D.CULL_DISABLED
	for mesh in actor.meshes:
		if mesh in actor.hair:mesh.visible=false
		else:mesh.material_override=clay
	frame_subject(-.31,centre,2.04,false)
	await shot("clay")
	frame_subject(-.58,head,.386)
	await shot("head")

func field():
	view=SubViewport.new()
	view.size=Vector2i(1440,810)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	game=load("res://sandbox.tscn").instantiate()
	view.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.hud.hide()
	for type in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for voice in game.find_children("*",type,true,false):voice.stop()
	var s=game.sandbox
	s.intro=0.
	game.driving=false
	cam=game.camera
	var foot=s.foot_view
	var hill:=Vector2.ZERO
	var best:=0.
	var yaw:=0.
	for x in range(-96,61,4):
		for z in range(72,152,4):
			var p:=Vector2(x,z)
			var h:float=game.ground_at(p)
			if h<best or not game.can_walk(p):continue
			var dx:=Vector2.RIGHT*.5
			var dz:=Vector2.DOWN*.5
			var gradient:=Vector2(game.ground_at(p+dx)-game.ground_at(p-dx),game.ground_at(p+dz)-game.ground_at(p-dz))
			if gradient.length()>.51 or gradient.length()<.31:continue
			if h-game.ground_at(p-gradient.normalized()*14.)<3.:continue
			hill=p
			best=h
			yaw=atan2(gradient.x,gradient.y)+.39
	print("Hillside ",hill," height ",best," yaw ",yaw)
	for name_ in ["finch","rowan"]:
		who=name_
		foot.actor.free()
		actor=Returnee.new()
		actor.model=Returnee.BASE if who=="finch" else Returnee.ROWAN
		s.add_child(actor)
		foot.actor=actor
		actor.floor_sample=game.ground_at
		for label in ["quay","sunlight","overcast","shade","hill","slope"]:
			s.weather=2 if label=="overcast" else 1
			s.clock=0.
			s.light_cycle()
			game.walker=Vector2(-20.45,192.25)
			game.pitch=-.13
			game.view_yaw=-.14
			if label in ["hill","slope"]:
				game.walker=hill
				game.view_yaw=yaw
				game.pitch=-.315
			if label=="shade":
				game.walker=Vector2(-95.4,93.5)
			foot.facing=game.view_yaw
			if label in ["sunlight","overcast","shade","slope"]:game.view_yaw+=2.58
			actor.suspend()
			actor.blink_in=3.
			actor.clock=0.
			foot.reach=foot.zoom
			for i in 65:game.update_camera(DT)
			print(who," ",label," position ",actor.position," camera arm ",foot.reach)
			for i in 4:
				await process_frame
				RenderingServer.force_draw(false,DT)
			await shot(label)
		if "--movie" in options:
			game.walker=Vector2(-20.45,196.9)
			game.pitch=-.135
			game.view_yaw=0.
			foot.facing=0.
			actor.suspend()
			foot.reach=foot.zoom
			for i in 32:game.update_camera(DT)
			for i in 180:
				var t:=i/30.
				var speed:=1.875*smoothstep(.4,1.,t)*(1.-smoothstep(2.92,3.58,t))
				game.walk_velocity=Vector2.UP*speed
				var destination:Vector2=game.walker+game.walk_velocity/30.
				if game.can_walk(destination):game.walker=destination
				else:game.walk_velocity=Vector2.ZERO
				game.view_yaw=-smoothstep(3.32,6.,t)*2.51
				game.update_camera(1./30.)
				await shot("%04d"%i)
			game.walk_velocity=Vector2.ZERO
			print("End walk ",who," at ",game.walker)
			actor.suspend()
			game.walker=hill
			game.pitch=-.28
			foot.facing=yaw
			game.view_yaw=yaw
			for i in 48:game.update_camera(DT)
			for i in 102:
				game.view_yaw=yaw+2.67*smoothstep(0.,1.,i/101.)
				game.update_camera(1./30.)
				await shot("%04d"%(180+i))
	view.queue_free()
	await process_frame
