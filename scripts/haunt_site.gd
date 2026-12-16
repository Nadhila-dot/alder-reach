extends Marker3D

const Clock=preload("res://scripts/knocking_clock.gd")
var relic:Clock
const Landmark=preload("res://scripts/landmark.gd")
@export_enum("Chapel","Circle","Cabin","Gate","Belfry") var landmark:String="Chapel"
@export_enum("Watch","Hunt","Ambush") var encounter:String="Watch"
@export_range(4.,100.) var radius:=25.
@export_range(1.,50.) var trigger:=12.
@export_range(0.,1.) var darkness:=1.
@export var ambience:AudioStream
@export var transmission:String
@export_enum("None","Hollow Grove","Toll Gate","Last Bell") var negative:int=0
@export var plate_offset:=Vector3.ZERO

var center:Vector2
var armed:=true
var away:=0.
var lamp:OmniLight3D
var bed:AudioStreamPlayer3D
var bell:MeshInstance3D
var toll:AudioStreamPlayer3D
var swing:=0.
var silhouette:Node3D

func setup(land):
	for child in get_children():
		if child is Clock:relic=child
	center=Vector2(global_position.x,global_position.z)
	global_position=land.at(center)
	Landmark.new().build(self,land)
	bell=get_node_or_null("Bell")
	if landmark=="Cabin":
		silhouette=Node3D.new()
		add_child(silhouette)
		silhouette.position=Vector3(1.29,3.92,2.58)
		silhouette.rotation.y=PI
		var props=preload("res://scripts/procession.gd")
		props.mount(silhouette,"GuestCoat")
		props.mount(silhouette,"GuestHead",Vector3.UP*.713)
		silhouette.hide()
	if bell:
		toll=AudioStreamPlayer3D.new()
		add_child(toll)
		toll.position=bell.position-Vector3.UP
		toll.stream=preload("res://assets/sound/haunts/bell.wav")
		toll.unit_size=14.
		toll.max_db=-6.
		toll.max_distance=radius+10.
	lamp=OmniLight3D.new()
	bed=AudioStreamPlayer3D.new()
	add_child(lamp)
	lamp.light_color=Color("ff5024")
	lamp.omni_range=5.8
	lamp.position=Vector3(0,1.67,1.19)
	lamp.visible=false
	add_child(bed)
	bed.stream=ambience
	bed.position.y=1.8
	bed.unit_size=12.
	bed.max_db=-8.
	bed.max_distance=radius+10. # Include the chase camera behind the driver.

func strike(volume:float):
	if relic:relic.begin()
	armed=false
	away=0.
	if bell:
		swing=1.
		toll.volume_db=linear_to_db(maxf(.00001,volume)) - 5.
		toll.pitch_scale=.71 if landmark=="Belfry" else 1.
		if volume>0. and DisplayServer.get_name()!="headless":toll.play()

func influence(actor:Vector2,clock:float,dt:float,volume:float)->float:
	var distance:=actor.distance_to(center)
	if silhouette:
		silhouette.visible=distance>8. and distance<31. and sin(clock*.387)>.16
		silhouette.position.x=1.29+.133*sin(clock*.91)
		silhouette.rotation.z=.16*sin(clock*.4)
	if not armed:
		away=away+dt if distance>radius+2. else 0.
		if away>=4.:armed=true
	if bell and swing>0.:
		swing=maxf(0.,swing-dt*.18)
		bell.rotation.z=.97*sin((1.-swing)*22.)*swing*swing
	if distance>=radius:
		if bed.playing:bed.stop()
		if toll and toll.playing:toll.stop()
		lamp.visible=false
		return 0.
	var depth:=1.-smoothstep(minf(trigger*.55,radius*.5),radius,distance)
	lamp.visible=true
	lamp.light_energy=depth*(2.4+.39*sin(6.1*clock)+.24*sin(14.3*clock))
	bed.pitch_scale=.78+.38*depth
	bed.volume_db=linear_to_db(maxf(.00001,depth*volume))-6.
	if ambience and not bed.playing and volume>0. and DisplayServer.get_name()!="headless":
		bed.play()
	return depth*darkness

func mute(value:bool):
	if relic:relic.mute(value)
	bed.stream_paused=value
	if bell:toll.stream_paused=value

func _exit_tree():
	if bed:bed.stop()
	if toll:toll.stop()
