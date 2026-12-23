extends Node

# The real world is already drawing under the loading screen. Prepare the
# variants that may only come into view after a drive or on opening the pack.
func prepare(forest:Node3D,display:Control):
	var resident:={}
	const OFF:=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	const BOTH:=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	for patches:Array in forest.districts.values():
		for patch in patches:
			var mask:int=resident.get(patch.kind,0)
			if patch.node:mask|=1<<patch.node.cast_shadow
			resident[patch.kind]=mask
	for kind:String in resident:
		if not forest.models.has(kind):continue
		var mask:int=resident[kind]
		var casts:bool=kind=="Reedmace" and not forest.low_spec
		if not casts and (mask & (1<<OFF))==0:prepare_mesh(forest.models[kind],OFF)
		# Sword ferns switch shadow modes on foot. The reed bed may be
		# completely absent from the district in which a save was loaded.
		if (casts or kind=="sword") and (mask & (1<<BOTH))==0:prepare_mesh(forest.models[kind],BOTH)
	for pool:MultiMesh in forest.leaf_solver.meshes:
		if pool.instance_count==0:prepare_mesh(pool.mesh,OFF,true)
	if display:prepare_journal(display)

func prepare_mesh(mesh:Mesh,shadows:int,custom:=false):
	# Create the same vertex layout as the streamed MultiMesh. Keep the
	# real pools empty so prewarming cannot affect their upload capacity.
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.use_colors=true
	multi.use_custom_data=custom
	multi.mesh=mesh
	multi.instance_count=1
	var instance:=MultiMeshInstance3D.new()
	instance.visible=false
	if not custom:instance.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	instance.cast_shadow=shadows
	instance.multimesh=multi
	add_child(instance)

func prepare_journal(display:Control):
	# Canvas pipelines require a draw. Render each actual shader once without
	# showing the journal, changing focus or advancing its animation.
	var preview:=SubViewport.new()
	preview.disable_3d=true
	preview.render_target_update_mode=SubViewport.UPDATE_ONCE
	preview.use_hdr_2d=display.get_viewport().use_hdr_2d
	preview.msaa_2d=display.get_viewport().msaa_2d
	var seen:={}
	for source:TextureRect in display.find_children("*","TextureRect",true,false):
		var material:=source.material as ShaderMaterial
		if not material or seen.has(material.shader):continue
		var sample:=TextureRect.new()
		sample.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		sample.size=Vector2(4,4)
		sample.position.x=4.*seen.size()
		sample.texture=source.texture if source.texture else preload("res://assets/field/ward.png")
		sample.material=material
		preview.add_child(sample)
		seen[material.shader]=true
	preview.size=Vector2i(maxi(1,seen.size())*4,4)
	add_child(preview)
