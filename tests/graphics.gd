extends Node

# The first six views isolate close materials. The last three share a camera.
const ROUTE=[
	["bark",-64.5,94.1,.91,.766,false,0],
	["leaves",-64.2,95.5,-.085,.093,false,0],
	["forest",-60.8,15.9,.411,-.092,false,0],
	["falls",41.,-115.,.41,-.05,false,0],
	["body",-57.95,98.23,.73,-.145,false,1],
	["gravel",38.5,-124.6,2.76,-.36,false,1],
	["crossing",6.,-114.,-1.49,-.165,true,0],
	["midday",-61.,95.,-.2137,-.213,true,1],
	["overcast",-61.,95.,-.2137,-.213,true,2],
	["sunset",-61.,95.,-.2137,-.213,true,3]]
const DETAILS=[
	["plunge",38.5,-124.6,-1.72,.29,false,1],
	["roots",-65.6,95.8,2.15,-.24,false,1],
	["canopy",-64.5,94.1,.91,.766,false,1],
	["stand",-147.,-4.,-.498,.415,false,1],
	["trail",-61.,95.,-.2137,-.213,true,0]]
# Eye-height samples along the west road, its uphill spur and the ravine.
const WOODLAND=[
	["glade",-62.7,68.3,.56,-.115,false,1],
	["grove",-68.3,75.,-.31,.08,false,0],
	["greenwood",-73.4,51.5,1.04,.065,false,1],
	["understory",-65.,83.6,1.42,-.38,false,1],
	["floor",-68.7,86.65,.46,-.8,false,1],
	["reverse",-62.3,73.,2.84,-.14,false,0],
	["slope",-84.,46.,-1.88,.045,false,0],
	["hollow",-98.,37.8,-.58,.055,false,2],
	["pine",-48.,21.6,-.11,.26,false,1],
	["rise",-121.,42.4,1.81,-.1,false,0],
	["shade",-46.,54.,-1.18,-.04,false,1],
	["needles",-67.75,86.38,.61,.72,false,1]]
const INTERIOR=[
	["clearing",-83.,57.5,.87,-.02,false,1],
	["bracken",-81.,56.,-1.15,-.46,false,1],
	["sunbreak",-92.,52.3,-.4,.07,false,0],
	["woodland",-104.,49.5,-.76,-.06,false,1],
	["verge",-107.,34.4,-.645,-.11,false,1],
	["path",-108.,51.,-1.8,-.055,false,0],
	["thicket",-76.,43.,-.52,.04,false,1],
	["oldgrowth",-127.,37.,-1.78,.23,false,0]]
# Matched views of shade, disturbed ground and wetland communities.
const HABITAT=[
	["nurse",-119.46,-69.81,.602,-.608,false,1],
	["cedar",-60.36,-67.41,-1.91,-.217,false,1],
	["brackets",-59.19,-67.01,-1.91,-.56,false,1],
	["flag",-41.94,53.82,-.4,-.41,false,1],
	["shore",-46.89,-27.28,-.58,-.272,false,0],
	["berry",-65.27,86.91,1.26,-.46,false,1],
	["fronds",-54.23,67.48,.26,-.6,false,1],
	["bloom",-70.05,50.39,.38,-.24,false,0],
	["fallen",-144.78,-51.4,-.69,-.57,false,0],
	["divide",-51.,46.,-1.37,.025,false,1]]
const LIGHTS=[Vector3(.471,.292,-.882),Vector3(.45,1.,-.23),Vector3(.45,1.,-.23),Vector3(.76,.135,-.62)]
# Reuse gameplay poses for comparisons at a fixed output size. The approach
# is on foot, looking up the road towards the bridge from the west bank.
const FOREST=[
	["approach",-10.,-113.9,-1.406,.112,false,0],
	["bank",-10.,-113.9,-1.406,.112,false,1],
	ROUTE[6], ROUTE[7], ROUTE[2], HABITAT[9], DETAILS[1], DETAILS[2],
	WOODLAND[0], WOODLAND[4], WOODLAND[5], INTERIOR[1], INTERIOR[6],
	WOODLAND[2], WOODLAND[7], DETAILS[4], HABITAT[6], ROUTE[1]]
# Approach the low-branched fir south of the road above the west bank.
const FIR=[
	["standoff",-37.55,-102.95,-2.472,.536,false,0],
	["step",-36.48,-101.68,-2.472,.626,false,0],
	["close",-35.41,-100.41,-2.472,.716,false,0],
	["low",-36.,-101.,-2.458,.14,false,0],
	["lift",-38.,-103.,-2.458,.88,false,0],
	WOODLAND[11], ROUTE[2], FOREST[0], ROUTE[7], DETAILS[2]]
const RIDGE=[
	["ridge",-46.056313,-96.32825,-.46605359,.22245426,false,0],
	["banked",-46.056313,-96.32825,-.46605359,-.058,false,1],
	["north",-34.1,-108.3,-.21,.16,false,0],
	["outcrop",-37.55,-102.95,-2.472,.033,false,1],
	["pass",-44.8,-97.2,-.295,.238,false,2],
	FOREST[0], ROUTE[7], WOODLAND[4], WOODLAND[11]]
var view:=SubViewport.new()
var game
var folder:=OS.get_environment("ALDER_BENCH")
var rid:RID
var args:=OS.get_cmdline_user_args()

func _ready():
	get_tree().root.unfocusable=true
	if DisplayServer.get_name()=="headless":
		push_error("Graphics benchmark needs a GPU")
		get_tree().quit(1)
		return
	if folder.is_empty():folder="user://graphics"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	call_deferred("run")

func pose(row:Array):
	var p:=Vector2(row[1],row[2])
	game.driving=row[5]
	game.here=p if game.driving else game.SPAWN
	game.yaw=-PI/2 if row[0]=="crossing" else 0.
	if row[0] in ["ridge","banked"]:
		game.here=Vector2(-34.75683,-107.763596)
		game.yaw=-38.633494
	game.walker=p
	game.align_car(1.)
	game.view_yaw=row[3]
	game.pitch=row[4]
	game.update_camera(1.)
	# These cameras sit on regraded banks. Keep the tripod height identical
	# for all captures, including when run against the original heightfield.
	if "--woods" in args or "--interior" in args:
		var tripod:Dictionary={"grove":11.01052,"hollow":15.6005,"slope":13.83473,"greenwood":11.79129,"glade":10.65702,
			"verge":16.76158,"thicket":12.68559,
			"clearing":13.52058,"bracken":13.21829,"sunbreak":14.46857,"woodland":17.44898,
			"path":18.90121,"oldgrowth":22.21733}
		if tripod.has(row[0]):game.camera.global_position.y=tripod[row[0]]
	var mode:int=row[6]
	if game.sky.has_method("weather"):
		game.sky.weather(mode)
	elif mode!=0 or "--details" in args:
		# Baseline builds only had the golden-hour sky. Apply identical
		# light directions for the additional three lighting controls.
		var sky=game.sky
		sky.sun.look_at(-LIGHTS[mode],Vector3.UP)
		sky.sun.light_color=[Color("ffd898"),Color("fff7ed"),Color("e8f0ff"),Color("ffb576")][mode]
		sky.sun.light_energy=[3.83,3.15,.65,2.65][mode]
		sky.sky_mat.set_shader_parameter("sun",LIGHTS[mode].normalized())
		sky.env.ambient_light_energy=.78 if mode==2 else (.44 if mode==0 else .5)
		sky.sun.shadow_enabled=mode!=2

func stats(a:Array)->Array:
	a.sort()
	var mean:=0.
	for v in a:mean+=v
	mean/=a.size()
	var dev:=0.
	for v in a:dev+=(v-mean)*(v-mean)
	return [mean,a[a.size()/2],a[int(.95*a.size())],a[int(.99*a.size())],sqrt(dev/a.size())]

func draw_frame():
	if "--manual" in args:
		# An obscured host window can stop draw signals on macOS.
		await get_tree().process_frame
		RenderingServer.force_draw(false,1./30.)
	else:
		await RenderingServer.frame_post_draw

func run():
	view.size=Vector2i(1920,1080)
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(view)
	rid=view.get_viewport_rid()
	var capture:bool="--capture" in args
	RenderingServer.viewport_set_measure_render_time(rid,not capture)
	game=load("res://valley.tscn").instantiate()
	view.add_child(game)
	game.inspecting=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	game.set_process(false)
	game.set_process_unhandled_input(false)
	game.set_physics_process(false)
	game.hud.visible=false
	for voice in game.sound.get_children():voice.stop()
	print("Benchmark ",view.size," ",RenderingServer.get_video_adapter_name()," ",OS.get_cmdline_user_args())
	var raw:FileAccess
	if not capture:
		raw=FileAccess.open(folder.path_join("samples.csv"),FileAccess.WRITE)
		raw.store_line("name,index,frame_ms,render_cpu_ms,render_gpu_ms,update_us")
	var csv:=FileAccess.open(folder.path_join("poses.csv" if capture else "results.csv"),FileAccess.WRITE)
	if capture:csv.store_line("name,x,y,z,yaw,pitch,fov")
	else:csv.store_line("name,n,mean_ms,p50_ms,p95_ms,p99_ms,sd_ms,render_cpu_ms,render_gpu_ms,update_us,static_MiB,device_MiB,rss_MiB,draws,primitives")
	var route:=WOODLAND if "--woods" in args else (DETAILS if "--details" in args else ROUTE)
	if "--interior" in args:route=INTERIOR
	if "--habitat" in args:route=HABITAT
	if "--forest" in args:route=FOREST
	if "--fir" in args:
		view.size=Vector2i(1600,1004)
		route=FIR.slice(0,3) if "--short" in args else FIR
		if "--walk-fir" in args:
			# 3.32 m in both directions, with extra time to see each endpoint.
			# Play through the close-needle transition without resetting the view.
			route=[]
			for i in 150:
				var f:=smoothstep(7.,68.,float(mini(i,149-i)))
				var row:Array=FIR[0].duplicate()
				row[0]="walk%03d"%i
				for col in [1,2,3,4]:row[col]=lerpf(FIR[0][col],FIR[2][col],f)
				route.append(row)
	if "--ridge" in args:
		view.size=Vector2i(1920,1206)
		route=RIDGE.slice(0,3) if "--short" in args else RIDGE
	if "--retina" in args:
		view.size=Vector2i(2940,1846)
		route=FOREST.slice(0,3)
	print("Output ",view.size," scale ",view.scaling_3d_scale)
	for row in route:
		pose(row)
		var warmup:=24 if capture else 40
		if "--walk-fir" in args and row[0]!="walk000":warmup=1
		for j in warmup:
			await draw_frame()
		if capture:
			var eye:Camera3D=game.camera
			var pos:=eye.global_position
			csv.store_line("%s,%.5f,%.5f,%.5f,%.6f,%.6f,%.3f"%[row[0],pos.x,pos.y,pos.z,eye.rotation.y,eye.rotation.x,eye.fov])
			var image:=view.get_texture().get_image()
			if image.save_jpg(folder.path_join(row[0]+".jpg"),.97)!=OK:
				get_tree().quit(1)
				return
			print("Captured ",row[0]," ",pos)
		else:
			var frames:=[]
			var cpu:=[]
			var gpu:=[]
			var update:=[]
			var start:=Time.get_ticks_usec()
			for j in (24 if "--quick" in args else 120):
				var t:=Time.get_ticks_usec()
				game.update_camera(1./60.)
				update.append(Time.get_ticks_usec()-t)
				await draw_frame()
				var now:=Time.get_ticks_usec()
				frames.append(float(now-start)*.001)
				start=now
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			var rss:=[]
			if OS.get_name()=="macOS":OS.execute("/bin/ps",["-o","rss=","-p",str(OS.get_process_id())],rss)
			var resident:=float(str(rss[0]).strip_edges())/1024. if rss else -1.
			for i in frames.size():
				raw.store_line("%s,%d,%.3f,%.3f,%.3f,%d"%[row[0],i,frames[i],cpu[i],gpu[i],update[i]])
			raw.flush()
			var values:=[row[0],frames.size()]+stats(frames)+[stats(cpu)[0],stats(gpu)[0],stats(update)[0],OS.get_static_memory_usage()/1048576.,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,resident,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]
			var line:="%s,%d,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.2f,%.1f,%.1f,%.1f,%d,%d"%values
			csv.store_line(line)
			print(line)
		csv.flush()
	csv.close()
	if raw:raw.close()
	view.queue_free()
	await get_tree().create_timer(.3).timeout
	get_tree().quit()
