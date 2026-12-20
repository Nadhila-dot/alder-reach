extends "res://tests/character_fit.gd"
# Freeze one production pose. The same actor and the same camera intrinsics
# move from the quay to an isolated lighting stage, without editing the world.
func location(label:String):
	if who!="finch" or label!="day":return
	await super.location(label)
	var skull:=actor.rig.find_bone("Head")
	var inv:Transform3D=(actor.rig.global_transform*actor.rig.get_bone_global_pose(skull)*actor.rig.get_bone_global_rest(skull).affine_inverse()).affine_inverse()
	var matrices:={}
	for idx in actor.rig.get_bone_count():
		var m:Transform3D=inv*actor.rig.global_transform*actor.rig.get_bone_global_pose(idx)*actor.rig.get_bone_global_rest(idx).affine_inverse()
		var b:=m.basis
		matrices[actor.rig.get_bone_name(idx)]=[[b.x.x,b.y.x,b.z.x,m.origin.x],[b.x.y,b.y.y,b.z.y,m.origin.y],[b.x.z,b.y.z,b.z.z,m.origin.z]]
	var file:=FileAccess.open(folder.path_join("pose.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(matrices,"",true,true))
	file.close()
	print("Gaze ",actor.gaze," Lid ",actor.previous_lid," Reaction ",actor.previous_reaction)
	var world_view:=view
	var game_cam:=cam
	var parent:=actor.get_parent()
	var original:=actor.global_transform
	view=SubViewport.new()
	view.size=Vector2i(1448,1448)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.msaa_3d=Viewport.MSAA_4X
	root.add_child(view)
	world_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	actor.reparent(view,false)
	actor.global_transform=inv*original
	cam=Camera3D.new()
	view.add_child(cam)
	cam.fov=11.78
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("737373")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.32
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	cam.environment=env
	for spec in [[Vector3(.53,.50,-.53),1.07],[Vector3(-.56,.23,-.36),.38],[Vector3(-.3,.23,.27),.52]]:
		var lamp:=DirectionalLight3D.new()
		view.add_child(lamp)
		lamp.light_energy=spec[1]
		lamp.shadow_enabled=true
		lamp.directional_shadow_max_distance=3.
		lamp.shadow_bias=.017
		lamp.shadow_normal_bias=.46
		lamp.light_angular_distance=4.
		lamp.look_at(-spec[0])
	var grey:=StandardMaterial3D.new()
	grey.albedo_color=Color(.32,.32,.32).linear_to_srgb()
	grey.roughness=.73
	grey.cull_mode=BaseMaterial3D.CULL_DISABLED
	for mode in ["studio","clay"]:
		if mode=="clay":
			for piece in actor.meshes:
				piece.visible=piece.name in ["Features","FinchDetail","Eyes"]
				piece.material_override=grey
		for i in 3:
			var yaw:float=[-.014,.601,1.46][i]
			var target:=Vector3([.0064,-.015,0.][i],[1.578,1.577,1.575][i],-[.08,.071,.047][i])
			cam.global_position=target+Vector3.FORWARD.rotated(Vector3.UP,yaw)*1.445
			cam.look_at(target)
			cam.rotate_object_local(Vector3.BACK,[-.018,-.029,0.][i])
			await record(mode+str(i))
	actor.reparent(parent,false)
	actor.global_transform=original
	view.queue_free()
	view=world_view
	cam=game_cam

func together():
	# The macOS Metal compiler may still own asynchronous shader callbacks
	# after the last readback. Allow the temporary stage to drain before exit.
	if DisplayServer.get_name()=="macOS":
		var until:=Time.get_ticks_msec()+2400
		while Time.get_ticks_msec()<until:
			await process_frame
			OS.delay_msec(15)
