extends SceneTree
# Exercise the installed GLB, including its actual import settings and named skin binds.
const Returnee=preload("res://scripts/characters/returnee.gd")
var errors:=0

func expect(valid:bool,label:String):
	if not valid:
		push_error(label)
		errors+=1

func _initialize():
	call_deferred("run")

func run():
	var actor:=Returnee.new()
	actor.model=Returnee.BASE
	root.add_child(actor)
	var components:={"Features":"FinchSkin","FinchDetail":"Detail","Eyes":"Iris"}
	for label in components:
		var obj:=actor.find_child(label,true,false) as MeshInstance3D
		expect(obj!=null and obj.skin!=null,"Missing skinned "+label)
		if obj==null or obj.skin==null:continue
		var arrays:=obj.mesh.surface_get_arrays(0)
		var pts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
		var colours:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
		var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
		expect(obj.mesh.surface_get_material(0).resource_name==components[label],label+" binding")
		expect(obj.get_surface_override_material(0)!=null,label+" runtime material")
		expect(uv.size()==pts.size() and colours.size()==pts.size(),label+" missing charts")
		expect(weights.size()==4*pts.size() and indices.size()==weights.size(),label+" weights")
		var joints:={}
		var low:=1.
		var high:=0.
		var bad:=0
		for i in pts.size():
			low=minf(low,colours[i].a)
			high=maxf(high,colours[i].a)
			if not pts[i].is_finite() or not uv[i].is_finite():bad+=1
			var total:=0.
			for j in 4:
				var k:=i*4+j
				if weights[k]<=0.:continue
				total+=weights[k]
				if indices[k]>=obj.skin.get_bind_count():
					bad+=1
					continue
				joints[String(obj.skin.get_bind_name(indices[k]))]=true
			if absf(total-1.)>.002:bad+=1
		expect(bad==0,label+" malformed skin data")
		if label!="FinchDetail":expect(high-low>.8,label+" lost vertex alpha")
		for joint in (["Head","EyeR","EyeL"] if label=="Eyes" else ["Head","LidR","LidL","LowerR","LowerL","BrowR","BrowL","Jaw"]):
			expect(joints.has(joint),label+" missing "+joint)
		print(label," vertices ",pts.size()," joints ",joints.size()," invalid ",bad)
	actor.blink_in=2.
	actor.animate(1./60.,Vector3.ZERO,0.,Vector2.ZERO,false,0.)
	var jaw:int=actor.joint.Jaw
	var resting:=actor.rig.get_bone_pose_rotation(jaw)
	expect(resting.get_angle()<.025,"Resting jaw should preserve the parted lip sculpt")
	actor.blink_in=1./60.
	actor.animate(1./60.,Vector3.ZERO,0.,Vector2.ZERO,false,0.)
	expect(actor.previous_lid>.99,"Missing blink")
	actor.reactions=Vector4(.4,.72,.1,.22)
	for i in 12:actor.animate(1./60.,Vector3.ZERO,0.,Vector2(.32,-.1),false,0.)
	expect(actor.previous_lid<.22,"Lids stuck after blink")
	expect(actor.rig.get_bone_pose_rotation(jaw).angle_to(resting)>.075,"Jaw failed to open")
	actor.free()
	print("Finch face failures ",errors)
	quit(1 if errors else 0)
