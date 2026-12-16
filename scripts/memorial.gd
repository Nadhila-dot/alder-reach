extends SubViewport
# The three bells on Nell's clock. The model lives in its own world so that
# the player can study it in any light without moving the main camera.
const Cast=preload("res://scripts/procession.gd")
const BRASS=Color("eabe79")
const SILVER=Color("a2d7c8")
const PAPER=Color("ebdfc9")
const HAND=preload("res://fonts/JimNightshade-Regular.ttf")
const NOTE=preload("res://assets/sound/haunts/bell.wav")
var bells:Array[MeshInstance3D]=[]
var needle:MeshInstance3D
var mask:MeshInstance3D
var clock:=0.
var beats:=PackedInt32Array()
var struck:=[-5.,-5.,-5.]
var turn:=0
var replay:=0
var next:=0.
var last:=-1
var status:=""
var reverse:=false
var s
var dial:Node3D
var theme:=""

func _ready():
	size=Vector2i(920,840)
	transparent_bg=true
	own_world_3d=true
	dial=Node3D.new()
	add_child(dial)
	Cast.mount(dial,"Mechanism")
	needle=Cast.mount(dial,"Needle",Vector3(0,.895,-.028))
	for i in 3:
		bells.append(Cast.mount(dial,"Peal",Vector3((1-i)*.407,.72,-.22)))
	mask=Cast.mount(dial,"GuestHead",Vector3(0,.942,-.122))
	mask.scale=Vector3.ONE*1.02
	mask.hide()
	var camera:=Camera3D.new()
	add_child(camera)
	camera.position=Vector3(0,.91,-2.21)
	camera.fov=40.
	camera.look_at(Vector3(0,.69,0))
	for sign_value:float in [-1.,1.]:
		var light:=OmniLight3D.new()
		add_child(light)
		light.position=Vector3(sign_value*.76,1.32,-.98)
		light.light_color=Color("89c5cd") if sign_value<0 else Color("ffab67")
		light.omni_range=4.
		light.light_energy=3.5
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	set_process(false)

func open(story,title:String,pattern:Array,backward:bool):
	s=story
	s.panel="memorial"
	s.game.hud.large=false
	s.game.hud.visible=true
	theme=title
	beats=PackedInt32Array(pattern)
	reverse=backward
	clock=0.
	again()
	set_process(true)
	render_target_update_mode=SubViewport.UPDATE_ALWAYS

func close():
	s.panel=""
	set_process(false)
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	s.sound.stop()

func again():
	turn=0
	replay=0
	next=clock+.6
	status="Watch the bells"
	last=-1
	mask.hide()

func ring(which:int):
	struck[which]=clock
	last=which
	s._cue(NOTE,[.72,1.,1.44][which])

func _process(dt:float):
	clock+=minf(dt,.1)
	if replay<=beats.size() and clock>=next:
		if replay<beats.size():
			ring(beats[replay]-1)
			next=clock+.86
		else:
			status="Now play it backwards" if reverse else "Your turn"
			last=-1
		replay+=1
	dial.rotation.y=.036*sin(clock*1.2)
	needle.rotation.z=lerp_angle(needle.rotation.z,-TAU*(turn if replay>beats.size() else replay)/beats.size(),minf(1.,dt*5.8))
	for i in 3:
		var t:float=clock-struck[i]
		bells[i].rotation.z=sin(15.*t)*exp(-3.6*t)*.7 if t>=0 else 0.

func play(key:Key)->bool:
	if key in [KEY_ESCAPE,KEY_J]:
		close()
		return false
	if key==KEY_R:
		again()
		return false
	if replay<=beats.size() or key<KEY_1 or key>KEY_3:return false
	var note:=int(key)-int(KEY_1)
	ring(note)
	var wanted:=beats[beats.size()-1-turn if reverse else turn]
	if note+1!=wanted:
		status="A fourth bell answered. Try again."
		turn=0
		mask.show()
		s._cue(preload("res://assets/sound/haunts/splintered_choir.wav"),.91)
		return false
	turn+=1
	mask.hide()
	status="Keep going"
	if turn==beats.size():
		close()
		return true
	return false

func draw(hud):
	var c:Vector2=hud.size*.5
	hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color(.006,.014,.019,.95))
	var p:=c-Vector2(573,284)
	hud.label("M E R C Y    H O U S E        /        T H E    B E L L    B O X",p,16,BRASS,HORIZONTAL_ALIGNMENT_LEFT)
	hud.draw_line(p+Vector2(0,27),p+Vector2(1146,27),Color("755e41"))
	hud.draw_texture_rect(get_texture(),Rect2(p+Vector2(0,45),Vector2(531,485)),false)
	p+=Vector2(590,143)
	hud.draw_string(HAND,p,theme,HORIZONTAL_ALIGNMENT_LEFT,-1,58,PAPER)
	hud.label("Repeat the notes in reverse order." if reverse else "Repeat the notes in the same order.",p+Vector2(0,51),21,PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	hud.label("The numbers light up with the bells.",p+Vector2(0,85),18,SILVER,HORIZONTAL_ALIGNMENT_LEFT)
	for i in 3:
		var center:=p+Vector2(44+i*119,165)
		var bright:bool=i==last and clock-struck[i]<.51
		hud.draw_circle(center,36,BRASS if bright else Color("11232a"))
		hud.draw_arc(center,36.,0.,TAU,64,BRASS,1.6,true)
		hud.label(str(i+1),center+Vector2(0,10),25,Color.BLACK if bright else PAPER)
	for i in beats.size():
		hud.draw_circle(p+Vector2(8+i*34,239),6.,SILVER if i<turn else Color("394a4e"))
	hud.label(status,p+Vector2(0,299),22,BRASS,HORIZONTAL_ALIGNMENT_LEFT)
	hud.label("1 – 3   Play     /     R   Replay     /     Esc   Leave",p+Vector2(0,393),17,PAPER,HORIZONTAL_ALIGNMENT_LEFT)
