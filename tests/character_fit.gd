extends "res://tests/character_lighting.gd"
# Long-lens study at the quay. The plate is three 724 px squares.
# Hold one live idle pose while the lens moves around the eye plane.
func location(label:String):
	if who!="finch":return
	if "--integrated" in options and label in ["shade","sun"]:
		view.size=Vector2i(1440,810)
		await super.location(label)
		return
	if label!="day":return
	view.size=Vector2i(1448,1448)
	var foot=game.sandbox.foot_view
	game.sandbox.weather=1
	game.sandbox.clock=0.
	game.sandbox.light_cycle()
	game.walker=QUAY
	game.view_yaw=-.14
	game.pitch=-.055
	foot.facing=game.view_yaw
	foot.last=Vector3.INF
	foot.reach=foot.zoom
	foot.fov=53.
	actor.suspend()
	actor.phase=0.
	actor.clock=0.
	actor.blink_in=3.
	for i in 65:game.update_camera(DT)
	if "--integrated" in options:
		view.size=Vector2i(1440,810)
		await record("quay-play")
		view.size=Vector2i(1448,1448)
	actor.rig.force_update_all_bone_transforms()
	var skull:int=actor.rig.find_bone("Head")
	var pose:Transform3D=actor.rig.global_transform*actor.rig.get_bone_global_pose(skull)*actor.rig.get_bone_global_rest(skull).affine_inverse()
	var axis:=pose.basis.orthonormalized()
	# Optional modelling light. Leave the real gameplay path unchanged.
	if "--soft" in options:
		view.scaling_3d_scale=1.
		view.msaa_3d=Viewport.MSAA_4X
		game.sky.sun.light_energy=1.52
		game.sky.env.ambient_light_energy=1.12
		var fill:=DirectionalLight3D.new()
		view.add_child(fill)
		fill.light_color=Color("fff6eb")
		fill.light_energy=.55
		fill.look_at(axis*Vector3(.54,-.37,1.),axis.y)
	if "--clay" in options:
		# Hold the animated rig. Remove the colour and normal maps, hair and
		# costume so the actual orbit, lips, jaw and cranium can be judged.
		var clay:=StandardMaterial3D.new()
		clay.albedo_color=Color("aaa39d")
		clay.roughness=.76
		clay.cull_mode=BaseMaterial3D.CULL_DISABLED
		for piece in actor.find_children("*","MeshInstance3D",true,false):
			if piece.name.begins_with("Groom") or piece.name.begins_with("Outfit"):
				piece.visible=false
			else:
				piece.material_override=clay
	cam.fov=11.78
	for i in 3:
		var yaw:float=[-.014,.601,1.46][i]
		var target:Vector3=pose*Vector3([.0064,-.015,0.][i],[1.578,1.577,1.575][i],-[.08,.071,.047][i])
		cam.global_position=target+axis*(Vector3.FORWARD.rotated(Vector3.UP,yaw)*1.445)
		cam.look_at(target,axis.y)
		cam.rotate_object_local(Vector3.BACK,[-.018,-.029,.0][i])
		await record(["front","oblique","side"][i])
	if "--integrated" in options:
		for i in 4:
			actor.blink_in=[.042,0.,-.06,2.][i]+DT
			actor.animate(DT,Vector3.ZERO,foot.facing,Vector2(game.view_yaw,game.pitch),false,.0)
			cam.global_position=pose*Vector3(.0064,1.578,-.08)+axis*Vector3.FORWARD*1.445
			cam.look_at(pose*Vector3(.0064,1.578,-.08),axis.y)
			await record("blink%d"%i)
		actor.reactions=Vector4(.55,.57,.19,.32)
		actor.animate(DT,Vector3.ZERO,foot.facing,Vector2(.33,-.02),false,0.)
		actor.rig.force_update_all_bone_transforms()
		pose=actor.rig.global_transform*actor.rig.get_bone_global_pose(skull)*actor.rig.get_bone_global_rest(skull).affine_inverse()
		cam.global_position=pose*Vector3(.0064,1.578,-1.525)
		cam.look_at(pose*Vector3(.0064,1.578,-.08),pose.basis.y)
		await record("speaking")
		actor.reactions=Vector4.ZERO
func together():
	pass
