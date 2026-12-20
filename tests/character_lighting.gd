extends "res://tests/character_audit.gd"
# Freeze only world time and input. Use the production scene, sun and shaders.
# The chase shot uses the unmodified on-foot camera. For inspection a longer
# lens looks along a marked sight line. Never scale either actor to fit a shot.
const SETUPS = ["day","sun","shade","cloud","back","chapel","sunset","night"]
const LENSES = ["face","bust","waist","body","play","medium"]
const QUAY = Vector2(-20.45,192.25)
const HILL = Vector2(-96,92)
const TRAIL = Vector2(-95.4,93.5)
const DOWNHILL = Vector2(-.5,.8660254)
const CHAPEL = Vector2(-70.6,70)
var manifest:FileAccess
var failed:=false

func run():
	root.unfocusable=true
	if not folder.is_absolute_path() or not DirAccess.get_files_at(folder).is_empty() or DisplayServer.get_name()=="headless" or root.get_node("GameState").directory!=folder:
		push_error("Use an empty absolute ALDER_TEST_DIR and a windowed renderer")
		quit(1)
		return
	RenderingServer.render_loop_enabled=false
	view=SubViewport.new()
	view.size=Vector2i(1440,810)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	game=load("res://sandbox.tscn").instantiate()
	view.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.hud.hide()
	game.sandbox.intro=0.
	game.driving=false
	cam=game.camera
	var foot=game.sandbox.foot_view
	manifest=FileAccess.open(folder.path_join("lenses.csv"),FileAccess.WRITE)
	manifest.store_csv_line(["frame","feet","camera","fov","scale","msaa","lod","hair","sun","weather","clock"])
	for role in ["finch","rowan"]:
		who=role
		offset=0. if who=="finch" else .087
		foot.actor.free()
		actor=Returnee.new()
		actor.model=Returnee.BASE if who=="finch" else Returnee.ROWAN
		game.sandbox.add_child(actor)
		foot.actor=actor
		actor.floor_sample=game.ground_at
		if "--travel" in options:
			await travel()
		else:
			for setup in SETUPS:
				await location(setup)
			await location("hill")
	if not "--travel" in options:
		await together()
	for type in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for voice in game.find_children("*",type,true,false):voice.stop()
	manifest.close()
	view.queue_free()
	RenderingServer.render_loop_enabled=true
	await process_frame
	await process_frame
	OS.delay_msec(200)
	quit(1 if failed else 0)

func record(label:String):
	# Flush visibility, skinning and previous-frame lighting after the cut.
	for i in 4:
		await process_frame
		RenderingServer.force_draw(false,DT)
	var key:=who+"-"+label
	if view.get_texture().get_image().save_jpg(folder.path_join(key+".jpg"),.975)!=OK:
		push_error(key)
		failed=true
	log_frame(key)

func log_frame(key:String):
	manifest.store_csv_line([key,str(actor.global_position),str(cam.global_transform),str(cam.fov),
		str(view.scaling_3d_scale),str(view.msaa_3d),str(view.mesh_lod_threshold),str(actor.detail_level),
		str(game.sky.direction),str(game.sandbox.weather),str(game.sandbox.clock)])

func location(label:String):
	var s=game.sandbox
	var foot=s.foot_view
	s.weather={"cloud":2,"back":1}.get(label,1)
	s.clock={"sunset":s.DUSK-44.,"night":s.DUSK+10.}.get(label,0.)
	s.light_cycle()
	game.walker={"shade":TRAIL+DOWNHILL*4.05,"sun":TRAIL,"chapel":CHAPEL,"hill":HILL}.get(label,QUAY)
	var yaw:float={"shade":-1.07,"sun":-1.07,"back":PI-1.07,"chapel":-PI/2.,"hill":-1.31404}.get(label,-.14)
	game.pitch=-.315 if label=="hill" else -.13
	game.view_yaw=yaw
	foot.facing=yaw
	foot.last=Vector3.INF
	foot.reach=foot.zoom
	foot.fov=53.
	actor.suspend()
	actor.blink_in=3.
	actor.phase=0.
	actor.clock=0.
	for i in 65:game.update_camera(DT)
	if not actor.visible:
		push_error("Obstructed orbit at "+label)
		failed=true
	await record(label+"-play")
	if label=="hill":return
	# The chapel's open front faces east. Shoot through the actual doorway.
	var sight:=yaw+(.0 if label=="chapel" else .34)
	var ray:=Vector3.FORWARD.rotated(Vector3.UP,sight)
	# Keep the torch position fixed in world space for the inspection lenses.
	# The closer lens must not move its light into the subject's face.
	s.torch.top_level=true
	s.torch.global_position=actor.global_position+Vector3.UP*1.73+ray*2.16+Vector3(.17,0.,0.)
	s.torch.look_at(actor.global_position+Vector3.UP*1.22)
	for lens in LENSES:
		if lens=="play":continue
		var i:=LENSES.find(lens)
		var height:float=[1.564,1.502,1.342,.91,0.,1.03][i]+offset*[1.,1.,.83,.5,0.,.5][i]
		var arm:float=[.94,1.36,1.84,2.92,0.,12.][i]
		var centre:=actor.global_position+Vector3.UP*height
		if label in ["sun","shade"] and lens in ["face","bust","waist"]:
			# On the traverse the uphill foot lowers the whole pelvis.
			# Use fixed marks, so future changes in foot IK remain visible.
			centre.y-=.065 if who=="rowan" else .024
		if lens in ["face","bust"]:
			centre+=Vector3(.036 if who=="finch" else -.036,0.,-.121).rotated(Vector3.UP,yaw)
		if lens=="medium" and label!="chapel":
			# From the water, clear the rise and undergrowth along the ridge.
			ray=Vector3(-.12,0.,1.).normalized()
			if label in ["shade","sun"]:
				var azimuth:=1.08 if label=="shade" else 1.4
				ray=Vector3(cos(azimuth),0.,sin(azimuth))
			arm=10.6
		cam.fov=[21.,24.,30.,40.,53.,48.][i]
		var rise:=2.35 if label in ["shade","sun"] else 3.1
		cam.global_position=centre+ray*arm+Vector3.UP*[.014,.053,.12,.24,0.,.6 if label=="chapel" else rise][i]
		cam.look_at(centre)
		if lens=="medium":
			for frame in 5:
				actor.animate(DT,Vector3.ZERO,yaw,Vector2(yaw,game.pitch),false,0.,game.economy,arm)
		await record(label+"-"+lens)
	s.torch.top_level=false
	s.torch.transform=Transform3D.IDENTITY

# Deterministic 30 fps follow-camera takes. Supply only the path and view
# input. Keep ground height, obstructions, camera boom and actor live.
func travel():
	var s=game.sandbox
	var foot=s.foot_view
	s.weather=1
	s.clock=0.
	s.light_cycle()
	var frame:=0
	for section in ["quay","hill","trail","chapel"]:
		game.walker={"quay":QUAY+Vector2.DOWN*4.65,"hill":HILL,"trail":TRAIL+DOWNHILL*1.6,"chapel":CHAPEL}[section]
		var direction:=DOWNHILL if section=="trail" else (Vector2.RIGHT if section=="chapel" else Vector2.UP)
		var yaw:float=-1.31404 if section=="hill" else atan2(-direction.x,-direction.y)
		foot.facing=yaw
		foot.last=Vector3.INF
		foot.reach=foot.zoom
		foot.fov=53.
		game.pitch=-.28 if section=="hill" else -.135
		game.view_yaw=yaw
		game.walk_velocity=Vector2.ZERO
		actor.suspend()
		actor.phase=0.
		actor.clock=0.
		actor.blink_in=3.
		for i in 40:game.update_camera(DT)
		for i:int in {"quay":180,"hill":102,"trail":150,"chapel":93}[section]:
			var t:=i/30.
			var speed:=0.
			match section:
				"quay":
					speed=1.875*smoothstep(.4,1.,t)*(1.-smoothstep(2.92,3.58,t))
					game.view_yaw=yaw-2.51*smoothstep(3.32,6.,t)
				"hill":game.view_yaw=yaw+2.67*smoothstep(0.,1.,i/101.)
				"trail":
					speed=(1.875*smoothstep(.08,.54,t)+4.225*smoothstep(1.6,2.43,t))*(1.-smoothstep(3.1,3.98,t))
				"chapel":speed=1.875*smoothstep(.22,.73,t)*(1.-smoothstep(2.08,2.8,t))
			game.walk_velocity=direction*speed
			var next:Vector2=game.walker+game.walk_velocity/30.
			if speed>0. and not game.can_walk(next):
				push_error("Blocked "+section+" at "+str(next))
				failed=true
				break
			game.walker=next
			game.update_camera(1./30.)
			await process_frame
			RenderingServer.force_draw(false,1./30.)
			if view.get_texture().get_image().save_jpg(folder.path_join("%s-%04d.jpg"%[who,frame]),.965)!=OK:
				failed=true
				return
			log_frame("%s-%04d"%[who,frame])
			frame+=1
		print(who," ",section," end ",game.walker," frame ",frame)

func together():
	var friend:=Returnee.new()
	game.sandbox.add_child(friend)
	friend.floor_sample=game.ground_at
	var s=game.sandbox
	s.clock=0.
	s.weather=1
	s.light_cycle()
	var centre:=Vector3(QUAY.x,game.ground_at(QUAY),QUAY.y)
	friend.position=centre+Vector3.RIGHT*.425
	actor.position=centre-Vector3.RIGHT*.425
	for body in [friend,actor]:
		body.position.y=game.ground_at(Vector2(body.position.x,body.position.z))
		body.suspend()
		body.blink_in=3.
		body.clock=0.
	cam.position=centre+Vector3(0,1.45,-2.21)
	cam.fov=37.
	cam.look_at(centre+Vector3.UP*1.28)
	who="pair"
	for frame in 90:
		var attention:=smoothstep(12.,20.,frame)*(1.-smoothstep(48.,89.,frame))
		friend.reactions=Vector4(.62,.41,.12,.16)*attention
		actor.reactions=Vector4(.42,.13,.24,-.25)*smoothstep(25.,44.,frame)
		if frame==32:friend.blink_in=0.
		friend.animate(DT,Vector3.ZERO,.36,Vector2(.18+.88*attention,.08),false,0.)
		actor.animate(DT,Vector3.ZERO,-.28,Vector2(-.2-.71*smoothstep(21.,49.,frame),-.07),false,0.)
		if frame in [11,19,32,55,89]:await record(str(frame))
