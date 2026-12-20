extends "res://tests/character_lighting.gd"
# Count the blended outer groom fragments that pass depth at each pixel.
# The core, inner cards and skin still write depth with their real shaders.
# These measurements exclude opaque fragments, discarded pixels and GPU helper lanes.
const PROBE_LAYER:=1<<19
const STEPS:=64
var counter:ShaderMaterial
var wisps:MeshInstance3D

func location(label:String):
	if label!="day":return
	if not counter:
		counter=ShaderMaterial.new()
		counter.shader=Shader.new()
		# Keep the production vertex expansion, including its screen scale.
		var source:=preload("res://shaders/returnee_wisp.gdshader").code
		var vertex:=source.get_slice("#include",0).replace("blend_mix","blend_add, unshaded")
		counter.shader.code=vertex+"\nvoid fragment(){ALBEDO=vec3(1./%d.,0.,0.); ALPHA=1.;}"%STEPS
	for piece in actor.meshes:
		piece.layers=PROBE_LAYER
		if piece.name=="GroomWisp":
			wisps=piece
			piece.material_override=counter
	await super.location(label)

func together():
	pass

func record(label:String):
	if label=="day-medium":return
	# FXAA mixes counts into neighbouring pixels. Measure before filtering.
	view.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	view.use_taa=false
	view.use_debanding=false
	cam.cull_mask=PROBE_LAYER
	cam.attributes=null
	var black:=Environment.new()
	black.background_mode=Environment.BG_COLOR
	black.background_color=Color.BLACK
	black.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED
	black.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	cam.environment=black
	for lamp in game.find_children("*","Light3D",true,false):lamp.hide()
	# A blank control on every view guards against stray illumination.
	wisps.hide()
	await process_frame
	RenderingServer.force_draw(false,DT)
	var control:=view.get_texture().get_image()
	control.convert(Image.FORMAT_RGB8)
	var dark:=control.get_data()
	wisps.show()
	await process_frame
	RenderingServer.force_draw(false,DT)
	var shot_image:=view.get_texture().get_image()
	shot_image.convert(Image.FORMAT_RGB8)
	var raw:=shot_image.get_data()
	var lookup:=PackedInt32Array()
	for i in 256:
		lookup.append(roundi(Color.from_rgba8(i,0,0).srgb_to_linear().r*STEPS))
	var pixels:=0
	var passes:=0
	var peak:=0
	var key:=who+"-"+label
	for i in range(0,raw.size(),3):
		if dark[i]>1:
			push_error(key+" nonzero control")
			failed=true
			return
		if raw[i]<=1:continue
		var count:=lookup[raw[i]]
		if count==0:
			failed=true
			push_error(key+" filtered readback")
			return
		pixels+=1
		passes+=count
		peak=maxi(peak,count)
	if pixels==0 or peak>=STEPS:
		failed=true
		push_error(key+" empty or saturated counter")
	if shot_image.save_png(folder.path_join(key+".png"))!=OK:failed=true
	log_frame(key)
	print(key," pixels ",pixels," fragments ",passes," mean ",float(passes)/maxi(1,pixels)," max ",peak)
