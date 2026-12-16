extends Control
# The same recording is available before the crossing and from a saved trip.
signal finished
const HAND=preload("res://fonts/JimNightshade-Regular.ttf")
const COAST=preload("res://backgrounds/crossing.png")
const GOLD=Color("edbf80")
const PAPER=Color("f3ead8")
const TEXT=[
	"You grew up at Mercy House, a children’s home on Bellwether Island.",
	"After a ferry sank, families set an extra place at dinner for the dead.",
	"Something answered. It stole memories to imitate the people they",
	"loved. They called it the Relative.",
	"",
	"Twenty-five years ago, the house caught fire. Your caretaker,",
	"Mara Venn, led you and the other children out. She stayed behind.",
	"",
	"Now you’re forgetting the faces of people you love. So are the others.",
	"Then a tape arrives. You know that voice.",
	"",
	"“It’s Mara. It knows where you live. Come back for me.”",
	"",
	"You sail back to rescue Mara. A storm tears your boat apart.",
	"You wake alone on the beach."
]
var free_roam:=false
var choose_route:=false
var long_return:=true
var short_button:=Rect2()
var continue_text:="E    Begin on the beach"
var elapsed:=0.
var button:=Rect2()
var font:=ThemeDB.fallback_font

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	name="Prologue"

func _input(event:InputEvent):
	var key:bool=event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_ESCAPE,KEY_P]
	var click:bool=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and button.has_point(event.position)
	var short_key:bool=event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_K
	var short_click:bool=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and short_button.has_point(event.position)
	if choose_route and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F:
		free_roam=true
		key=true
	if choose_route and (short_key or short_click):
		long_return=false
		key=true
	if not key and not click:
		if event is InputEventKey:get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	set_process_input(false)
	hide()
	finished.emit()
	queue_free()

func _process(dt:float):
	elapsed+=dt
	queue_redraw()

func _draw():
	draw_texture_rect(COAST,Rect2(Vector2.ZERO,size),false,Color("7a827f"))
	draw_rect(Rect2(Vector2.ZERO,size),Color(.012,.033,.043,.58))
	var a:=(size-Vector2(1280,748))*.5
	draw_rect(Rect2(a+Vector2(12,14),Vector2(828,722)),Color(.027,.054,.063,.92))
	draw_rect(Rect2(a+Vector2(12,14),Vector2(3,722)),GOLD)
	draw_string(font,a+Vector2(54,61),"B E L L W E T H E R     /     P R O L O G U E",0,-1,15,GOLD)
	draw_string(HAND,a+Vector2(50,147),"The last children of Mercy House",0,-1,60,PAPER)
	for i in TEXT.size():
		draw_string(font,a+Vector2(54,193+28*i),TEXT[i],0,-1,21,GOLD if i==11 else PAPER)
	button=Rect2(a+Vector2(54,629),Vector2(303,56))
	draw_rect(button,GOLD.lightened(.18) if button.has_point(get_local_mouse_position()) else GOLD)
	draw_string(font,button.position+Vector2(0,35),continue_text,HORIZONTAL_ALIGNMENT_CENTER,303,19,Color("122328"))
	if choose_route:
		short_button=Rect2(a+Vector2(383,629),Vector2(370,56))
		draw_rect(short_button,GOLD.lightened(.22) if short_button.has_point(get_local_mouse_position()) else GOLD,false,1.5)
		draw_string(font,short_button.position+Vector2(0,35),"K    Short investigation",HORIZONTAL_ALIGNMENT_CENTER,370,19,PAPER)
		draw_string(font,a+Vector2(54,715),"F    Free roam in Alder Reach    ·    No survival or story objectives",0,-1,16,PAPER)
	else:
		draw_string(font,a+Vector2(391,664),"J   Mission journal      P   Replay story",0,-1,17,PAPER)
	# A hand-labelled cassette. The small scuffs rotate with the two reels.
	draw_set_transform(a+Vector2(1061,349),.11)
	var body:=Rect2(-192,-117,384,234)
	draw_rect(body.grow(8),Color(.01,.01,.01,.42))
	draw_rect(body,Color("202526"))
	draw_rect(body,Color("928677"),false,2.)
	draw_rect(Rect2(-174,-99,348,156),Color("d9c6a2"))
	draw_string(HAND,Vector2(-172,-52),"For when you come home",HORIZONTAL_ALIGNMENT_CENTER,344,32,Color("322727"))
	draw_rect(Rect2(-174,-41,348,8),Color("903c2d"))
	draw_rect(Rect2(-119,-26,238,74),Color("443733"))
	draw_rect(Rect2(-48,-8,96,38),Color("211b1a"))
	for side:float in [-1.,1.]:
		var p:=Vector2(side*81,11)
		draw_circle(p,31.,Color("e5d6b5"),true,-1,true)
		draw_circle(p,21.,Color("211f1f"),true,-1,true)
		for i in 6:
			var d:=Vector2.from_angle(i*PI/3.+elapsed*.78)
			draw_line(p+d*14.,p+d*23.,PAPER,4.,true)
		for y:float in [-106.,106.]:draw_circle(Vector2(side*180,y),3.,Color("aaa496"))
		draw_circle(Vector2(side*109,91),8.,Color("0a0e0f"))
	draw_line(Vector2(-147,67),Vector2(147,67),Color("676057"),2.)
	draw_set_transform(Vector2.ZERO)
