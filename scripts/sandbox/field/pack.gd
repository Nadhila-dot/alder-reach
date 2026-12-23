extends "res://scripts/sandbox/field/exploration.gd"
const NOTES=[
	"A salt-stained pendant from the dormitory.",
	"A soot-darkened token from the chapel.",
	"A little star worn smooth by someone’s thumb.",
	"A parcel of provisions. Restores up to 42 hunger.",
	"A salvaged blade with a worn leather grip.",
	"A wooden bow recovered from the trail."
]
const CENTRE=Vector2(-50,-13)
const WARD_SIZE=367.
const GROUP_X:=-443.
const ACTION_KEYS=[KEY_E,KEY_X,KEY_R]
const ACTION_WIDTHS=[100.,138.,165.]
# Hit IDs cover six items, three ward sockets, then three actions.
const GROUP_START:=12
const GROUPS=["All items","Keepsakes","Supplies","Ward circle"]
var category:=0

func group_rect(i:int)->Rect2:
	return Rect2(GROUP_X-121,-67+i*62,242,60)

func choose_group(i:int):
	category=i
	hot=-1
	if i>0:selection=selection%3+(3 if i==2 else 0)
	feedback=""
	click_sound()

func in_group(i:int)->bool:
	return category==0 or i/3==(1 if category==2 else 0)
const SOCKETS=[Vector2(.50,.11),Vector2(.88,.735),Vector2(.12,.735)]
const DYES=[Color("349f9d"),Color("c05737"),Color("c09043"),Color("917559"),Color("88715d"),Color("88715d")]
var stones:Array[TextureRect]=[]
var charge:=Vector3.ZERO

func setup_pack():
	$Journal/Wash/Plate.material.set_shader_parameter("sockets",PackedVector2Array(SOCKETS))
	for i in 6:
		var stone:=TextureRect.new()
		stone.mouse_filter=Control.MOUSE_FILTER_IGNORE
		stone.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		stone.texture=preload("res://assets/field/slates.png")
		var ink:=ShaderMaterial.new()
		ink.shader=preload("res://shaders/field_slate.gdshader")
		ink.set_shader_parameter("cell",Vector2(i%3,i/3))
		ink.set_shader_parameter("brush",BRUSH)
		ink.set_shader_parameter("dye",DYES[i])
		stone.material=ink
		$Journal/Wash.add_child(stone)
		stones.append(stone)

func lay_pack(dt:float):
	var plate:TextureRect=$Journal/Wash/Plate
	plate.texture=preload("res://assets/field/ward.png")
	plate.size=Vector2.ONE*WARD_SIZE*sheet_scale
	plate.position=sheet_center+CENTRE*sheet_scale-plate.size*.5
	var p=island.player
	for i in 3:
		var occupied:bool=i<p.circle.size() and (i!=slot or returning or flight>.7)
		charge[i]=move_toward(charge[i],1. if occupied else 0.,1. if prefs.still else dt*1.6)
	plate.material.set_shader_parameter("charge",charge)
	for i in 6:
		var stone:=stones[i]
		stone.visible=in_group(i)
		if not stone.visible:continue
		var r:=tile(i).grow(4.)
		stone.position=sheet_center+r.position*sheet_scale
		stone.size=r.size*sheet_scale
		var held:bool=counts[i]>0 or ITEMS[i] in p.circle
		stone.material.set_shader_parameter("strength",((.81 if i<3 else .27) if held else 0.)+(.19 if selection==i else 0.))
		stone.material.set_shader_parameter("light",(.14 if selection==i else 0.)+.28*hover[i])
var selection:=0
var last_selection:=0
var settle:=1.
var feedback:=""
var feedback_time:=0.
var hot:=-1
var hover:=PackedFloat32Array()
var flight:=1.
var flying_item:=0
var slot:=0
var returning:=false
var counts:=[]
var flash:=[]
var sheet_scale:=1.
var sheet_center:Vector2

func tile(i:int)->Rect2:
	if category==3:return Rect2(237+116*(i%3),-158,106,106)
	return Rect2(-301+169*(i%3),-178+(166*(i/3) if category==0 else (68 if category==1 else 83)),159,159)

func socket(i:int)->Vector2:
	return CENTRE+(SOCKETS[i]-Vector2(.5,.5))*WARD_SIZE

func action_rect(i:int)->Rect2:
	# Footer order matches the available actions. Never leave an empty gap
	# between the right edge and the first usable command.
	var x:=563.
	for action in ACTION_KEYS.size():
		if not enabled_action(action):continue
		var width:float=ACTION_WIDTHS[action]
		x-=width
		if action==i:return Rect2(x,266,width,44)
	return Rect2()

func enabled_action(i:int)->bool:
	match i:
		0:return can_use()
		1:return can_drop()
		2:return not island.player.circle.is_empty()
	return false

func hit_test(p:Vector2)->int:
	for i in 6:
		if in_group(i) and tile(i).has_point(p):return i
	for i in GROUPS.size():
		if group_rect(i).has_point(p):return GROUP_START+i
	if category==3:
		for i in 3:
			if socket(i).distance_to(p)<41.:return 6+i
	for i in ACTION_KEYS.size():
		if action_rect(i).has_point(p):return 9+i
	return -1

func update_pack(dt:float):
	if hover.is_empty():
		hover.resize(9)
		for id in ITEMS:
			counts.append(island.player.count(id))
			flash.append(0.)
	for i in hover.size():hover[i]=move_toward(hover[i],1. if i==hot else 0.,dt*10. if not prefs.still else 1.)
	for i in 6:
		var n:int=island.player.count(ITEMS[i])
		flash[i]=1. if n!=counts[i] else maxf(0.,flash[i]-dt*2.)
		counts[i]=n
	if last_selection!=selection:
		last_selection=selection
		settle=0.
	settle=minf(1.,settle+dt/.15) if not prefs.still else 1.
	flight=minf(1.,flight+dt/.38) if not prefs.still else 1.

func click_sound(rate:=1.):
	if DisplayServer.get_name()=="headless":return
	$Click.pitch_scale=rate
	$Click.play()

func transfer(i:int,id:String,back:bool):
	slot=i
	flying_item=ITEMS.find(id)
	returning=back
	pulse=1.
	changed=3.
	flight=1. if prefs.still or category!=3 else 0.
	click_sound(.85 if back else (1.65 if island.player.amplified else 1.25))

func release(i:int):
	var p=island.player
	if i>=p.circle.size() or i<0:return
	transfer(i,p.circle[i],true)
	p.circle.remove_at(i)
	feedback="Returned to pack"
	feedback_time=elapsed+2.
	island.save()

func can_use()->bool:
	var p=island.player
	if p.count(ITEMS[selection])<=0:return false
	if selection==3:return p.hunger<100.
	return selection<3 and p.circle.size()<3

func can_drop()->bool:
	return island.player.count(ITEMS[selection])>0 and not (island.game.driving or island.train.riding or island.train.on_ladder)

func manage(event:InputEvent,key:int,point:Vector2):
	var p=island.player
	if event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_LEFT_SHOULDER:
		choose_group((category+1)%GROUPS.size())
		return
	if event is InputEventMouseMotion:
		hot=hit_test(point)
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:return
		var part:=hit_test(point)
		if part<0:return
		if part>=GROUP_START:
			choose_group(part-GROUP_START)
			return
		if part<6:
			if selection!=part:click_sound()
			selection=part
			feedback=""
			if event.button_index==MOUSE_BUTTON_RIGHT:key=KEY_X
			elif event.double_click:key=KEY_E
			else:return
		elif part<9:
			if part-6<p.circle.size():
				release(part-6)
				return
			if selection>=3 or part-6!=p.circle.size():return
			key=KEY_E
		else:key=ACTION_KEYS[part-9]
	var id:String=ITEMS[selection]
	var before:=selection
	match key:
		KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D:
			var offset:=3 if category==2 else 0
			var delta:=-1 if key in [KEY_LEFT,KEY_A] else 1
			selection=wrapi(selection+delta,offset,offset+(6 if category==0 else 3))
		KEY_UP,KEY_DOWN,KEY_W,KEY_S:
			if category==0:selection=(selection+3)%6
			else:
				choose_group(1 if category==3 else 3-category)
				return
		KEY_1,KEY_2,KEY_3,KEY_4:
			choose_group(key-KEY_1)
			return
		KEY_X:feedback=island.discard(id)
		KEY_R:
			if p.circle.size()>0:release(p.circle.size()-1)
			else:feedback="The circle is empty"
		KEY_E,KEY_ENTER,KEY_SPACE,KEY_B:
			if id=="Ration" or key==KEY_B:
				if p.eat():
					click_sound(.82)
					feedback="Ate a ration"
					island.save()
				else:feedback="Already full" if p.food else "No rations"
			elif selection>=3:feedback="Stored as gear"
			elif p.bind_charm(id):
				transfer(p.circle.size()-1,id,false)
				if p.amplified:
					feedback="" if category==3 else "Protection amplified"
				else:feedback="Placed in circle"
				island.save()
			elif p.circle.size()==3:feedback="Remove a charm first"
			else:feedback="No loose copies"
		_:return
	if before!=selection:
		hot=-1
		click_sound()
		feedback=""
	feedback_time=elapsed+2.

func ward():
	var p=island.player
	for i in 3:
		var pos:=socket(i)
		if i<p.circle.size() or (i==p.circle.size() and selection<3 and can_use()):
			brush(1,pos,Vector2.ONE*80,Color(MIST,.09+.4*hover[6+i]))
		if i<p.circle.size() and (flight>=1. or returning or slot!=i):
			mark(ITEMS.find(p.circle[i]),pos,53.,BONE)

func collection():
	text("Inventory",Vector2(GROUP_X,-151),60,BONE,true,true)
	flower(Vector2(GROUP_X,-113),144.)
	moving_picker("group",group_rect(category).get_center(),242.,58.)
	for i in GROUPS.size():
		var r:=group_rect(i)
		var tone:=GOLD if i==category else (BONE if hot==GROUP_START+i else MIST)
		category_icon(i,r.position+Vector2(42,30),tone)
		text(GROUPS[i],r.position+Vector2(76,39),32,tone,false,true,151.)
	var p=island.player
	for i in 6:
		if not in_group(i):continue
		var r:=tile(i)
		var count:int=counts[i]
		var active:=i==selection
		var bound:int=p.circle.count(ITEMS[i])
		var a:=1. if count or bound else (.57 if active else .22)
		var raised:=hover[i]
		if active:
			var extent:=Vector2.ONE*(46.+settle*7.)*r.size.x/159.
			brush(8,r.position+Vector2(14,r.size.y-14),extent,GOLD)
			brush(8,r.position+Vector2(r.size.x-14,14),extent,GOLD,1.,true)
		elif raised>.01:brush(7,r.end-Vector2(r.size.x*.5,7),Vector2(r.size.x*.7,10),Color(BONE,raised))
		# Leave room for the count beyond the bow tip, even on hover.
		var inset:=Vector2(12,13) if i==5 else Vector2(5,6)
		var width:=70. if category==3 else (109. if i==5 else 119.)
		mark(i,r.get_center()-inset,width+(4*raised if not prefs.still else 0.),Color(BONE,a))
		if bound:brush(11,r.position+Vector2(18,19),Vector2.ONE*(23 if category==3 else 34),Color("bde894"))
		if count or bound:
			var amount:=str(count) if count else "Bound"
			label(amount,r.end-Vector2(19 if count else 45,12), (20 if category==3 else 26) if count else 14,MIST if flash[i]>.05 else BONE,true)
	if category==1:
		text(p.MEMORIES[p.memory],Vector2(-54,96),22,BONE,true,true,480.)
	elif category==3:
		text("Keepsakes",Vector2(405,-181),32,BONE,true,true)
	if feedback and elapsed<feedback_time:text(feedback,Vector2(-54,199),18,MIST,true,false,451.)

func inspection():
	var p=island.player
	var id:String=ITEMS[selection]
	var n:int=counts[selection]
	var owned:bool=n or id in p.circle
	var at:=Vector2(405,-88)
	var tween:=smoothstep(0.,1.,settle)
	if category!=3:specimen(selection,at+Vector2(0,(1.-tween)*7.),268.,(.6+.4*tween)*(1. if owned else .6))
	var title:=Vector2(405,29 if category==3 else 77)
	text(island.NAMES[id],title,42,GOLD,true,true,290.)
	flower(title+Vector2(0,20),92.)
	text(NOTES[selection],title+Vector2(0,55),23,BONE,true,true,333.)
	if category==3:
		text("Loose    %d          Bound    %d"%[n,p.circle.count(id)],Vector2(405,121),18,BONE,true)
		if p.amplified:text("Protection amplified",Vector2(405,157),23,GOLD,true,true)
		elif p.circle.size()==3:text("Release a keepsake to bind another.",Vector2(405,157),17,MIST,true,false,310.)
		else:
			text("Bind three matching keepsakes",Vector2(405,155),17,MIST,true,false,305.)
			text("to halve the curse.",Vector2(405,178),17,MIST,true)
	elif selection==3 and p.hunger>=100.:
		text("Already full",Vector2(405,174),22,MIST,true,true)

func inventory():
	if category==3:ward()
	collection()
	inspection()
	if prefs.pad:prompt("LB","Category",Vector2(-430,288),BONE,145.)
	for i in ACTION_KEYS.size():
		if not enabled_action(i):continue
		var rect:=action_rect(i)
		var key:String=prefs.glyph(4+i)
		var action:String=["Eat" if selection==3 else "Bind","Drop one","Release last"][i]
		prompt(key,action,rect.position+Vector2(10,22),GOLD if hot==9+i else BONE,rect.size.x-13)
	if category==3 and flight<1.:
		var t:=smoothstep(0.,1.,flight)
		if returning:t=1.-t
		var source:=tile(flying_item).get_center()
		var at:=source.lerp(socket(slot),t)-Vector2(0,sin(t*PI)*37.)
		wash(at,Vector2(94,94),.7)
		mark(flying_item,at,lerpf(70.,53.,t),BONE)
