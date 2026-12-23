extends CompositorEffect
# Opt-in until the probe approximation passes the moving-camera comparison.
# The shader runs on the main device, with no per-frame CPU texture readback.
const LightCache=preload("res://scripts/light_cache.gd")
const KERNEL:="res://shaders/rail_light.glsl"
const INV_SPAN:=1./(LightCache.WIDTH*LightCache.Land.STEP)
var rd:RenderingDevice
var shader:=RID()
var pipeline:=RID()
var sampler:=RID()
var depth_sampler:=RID()
var grid:=RID()
var ready:=false
var mutex:=Mutex.new()
var light:=Vector4.ZERO
var ambient:=0.

func install(probes:Image):
	effect_callback_type=EFFECT_CALLBACK_TYPE_POST_OPAQUE
	access_resolved_depth=true
	access_resolved_color=true
	# The editor imports the compute module into the export. A headless
	# checkout may have no imported shader, so retain the native GI path.
	if not ResourceLoader.exists(KERNEL):return
	var file:=load(KERNEL) as RDShaderFile
	if not file or not file.base_error.is_empty():return
	var spirv:=file.get_spirv()
	if not spirv or spirv.bytecode_compute.is_empty():return
	RenderingServer.call_on_render_thread(_prepare.bind(probes,spirv))

func _prepare(probes:Image,spirv:RDShaderSPIRV):
	rd=RenderingServer.get_rendering_device()
	if not rd:return
	shader=rd.shader_create_from_spirv(spirv)
	if not shader.is_valid():return
	pipeline=rd.compute_pipeline_create(shader)
	if not pipeline.is_valid():return
	var format:=RDTextureFormat.new()
	format.width=probes.get_width()
	format.height=probes.get_height()
	format.format=RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	format.usage_bits=RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	grid=rd.texture_create(format,RDTextureView.new(),[probes.get_data()])
	var state:=RDSamplerState.new()
	depth_sampler=rd.sampler_create(state)
	state.mag_filter=RenderingDevice.SAMPLER_FILTER_LINEAR
	state.min_filter=RenderingDevice.SAMPLER_FILTER_LINEAR
	sampler=rd.sampler_create(state)
	mutex.lock()
	ready=grid.is_valid() and sampler.is_valid() and depth_sampler.is_valid()
	mutex.unlock()

func available()->bool:
	mutex.lock()
	var ok:=ready
	mutex.unlock()
	return ok

func set_sky(sun:Vector3,energy:float,sky:float):
	mutex.lock()
	light=Vector4(sun.x,sun.y,sun.z,energy)
	ambient=sky
	mutex.unlock()

func texture_unit(index:int,texture:RID,filter_rid:=RID())->RDUniform:
	var unit:=RDUniform.new()
	unit.binding=index
	unit.uniform_type=RenderingDevice.UNIFORM_TYPE_IMAGE
	if filter_rid.is_valid():
		unit.uniform_type=RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
		unit.add_id(filter_rid)
	unit.add_id(texture)
	return unit

func _render_callback(_stage:int,data:RenderData):
	var buffers:=data.get_render_scene_buffers() as RenderSceneBuffersRD
	if not buffers or not ready:return
	var size:=buffers.get_internal_size()
	if size.x<1 or size.y<1:return
	var scene:=data.get_render_scene_data()
	var camera:=scene.get_cam_transform()
	var projection:=scene.get_cam_projection()
	var right:=camera.basis.x/projection.x.x
	var down:=-camera.basis.y/projection.y.y
	var forward:=-camera.basis.z
	var eye:=camera.origin
	mutex.lock()
	var sun:=light
	var sky:=ambient
	mutex.unlock()
	var params:=PackedFloat32Array([
		right.x,right.y,right.z,projection.get_z_near(),
		down.x,down.y,down.z,projection.get_z_far(),
		forward.x,forward.y,forward.z,INV_SPAN,
		eye.x,eye.y,eye.z,0.,sun.x,sun.y,sun.z,sun.w,sky,0.,0.,0.]).to_byte_array()
	var uniforms:Array[RDUniform]=[texture_unit(0,buffers.get_color_layer(0)),
		texture_unit(1,buffers.get_depth_layer(0),depth_sampler),texture_unit(2,grid,sampler)]
	var bindings:=UniformSetCacheRD.get_cache(shader,0,uniforms)
	var commands:=rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(commands,pipeline)
	rd.compute_list_bind_uniform_set(commands,bindings,0)
	rd.compute_list_set_push_constant(commands,params,params.size())
	rd.compute_list_dispatch(commands,(size.x+7)/8,(size.y+7)/8,1)
	rd.compute_list_end()

func _notification(what:int):
	if what==NOTIFICATION_PREDELETE and rd:
		for handle in [pipeline,shader,grid,sampler,depth_sampler]:
			if handle.is_valid():rd.free_rid(handle)
