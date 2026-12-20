extends RefCounted
const BONE=Color("f5ebd3")
const GOLD=Color("efc78b")
const BLOOD=Color("f28b70")
const MIST=Color("9ec6bc")
const INK=Color("101a1c")
var island
const HAND=preload("res://fonts/JimNightshade-Regular.ttf")
var shown:=-1.
var elapsed:=0.
var h
var shade:=GradientTexture2D.new()

func _init():
	shade.gradient=Gradient.new()
	shade.gradient.colors=PackedColorArray([Color(INK,.86),Color(INK,0.)])
	shade.fill_to=Vector2(0.,1.)

func text(s:String,p:Vector2,px:int,tint:=BONE,center:=false,title:=false):
	var face:Font=HAND if title else h.font
	if center:p.x-=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	h.draw_string_outline(face,p+Vector2(0,1),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color(0,0,0,tint.a*.5))
	h.draw_string(face,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func rule(p:Vector2,q:Vector2,c:Color,w:=1.):
	h.draw_line(p,q,c,w,true)

func diamond(p:Vector2,r:float,c:Color):
	h.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),c)

func seal(p:Vector2,r:float,c:Color):
	h.draw_arc(p,r,0,TAU,56,c,1.3,true)
	for i in 3:
		h.draw_arc(p+Vector2.from_angle(i*TAU/3.-PI*.5)*r*.39,r*.56,0,TAU,34,c,1.2,true)
	diamond(p,r*.19,c)

func meter(at:Vector2,name:String,n:float,c:Color):
	text(name,at,11,BONE)
	text(str(ceili(n)),at+Vector2(153,0),12,BONE,true)
	var a:=at+Vector2(0,8)
	rule(a,a+Vector2(164,0),Color(.01,.02,.02,.8),6)
	var end:=a+Vector2(164*n*.01,0)
	rule(a,end,c,5)
	for j in 38:
		var x:=fmod(j*77.31,164.)
		if x>n*1.64:continue
		rule(a+Vector2(x,-2.),a+Vector2(x+2.,-3.-sin(j*7.)),Color(c,.66))
	for i in range(1,4):rule(a+Vector2(41*i,-2),a+Vector2(41*i,2),INK)

func paint(hud):
	h=hud
	if not island or not island.ready_to_play:return
	var dt:float=minf(h.get_process_delta_time(),.1)
	elapsed+=dt
	var player=island.player
	if shown<0.:shown=player.curse
	shown=lerpf(shown,player.curse,1.-exp(-dt*5.))
	var scale:float=minf(h.size.x/1280.,h.size.y/720.)
	h.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*scale)
	var size:Vector2=h.size/scale
	var m:=size*.5
	midpoint=m
	ui_scale=scale
	var game=island.game
	if island.impact>0.:h.draw_rect(Rect2(Vector2.ZERO,size),Color(.58,.04,.015,.27*island.impact))
	if island.chill>0.:h.draw_rect(Rect2(Vector2.ZERO,size),Color(.36,.62,.74,.21*island.chill))
	if player.health<=0. or game.paused:
		h.draw_rect(Rect2(Vector2.ZERO,size),Color(INK,.83))
		seal(m-Vector2(0,122),28,GOLD)
		text("B E L L W E T H E R     /     D A Y   %02d"%island.day,m-Vector2(0,56),13,GOLD,true)
		if game.paused:
			text("Mercy House",m,50,BONE,true,true)
			text("Esc   Resume         Backspace   Save & leave         Q   Quit",m+Vector2(0,72),17,BONE,true)
			text("E   Search      B   Eat      I   Pack      M   Map      C   View      F   Drive      R   Recover 4×4",m+Vector2(0,126),15,MIST,true)
			text("On foot      Space   Jump      Shift   Sneak      Ctrl   Sprint      Walk into rocks to climb",m+Vector2(0,154),15,MIST,true)
		else:
			text("The island kept you.",m,44,BONE,true,true)
			text("Enter   Return at dawn with your keepsakes",m+Vector2(0,66),18,GOLD,true)
		return
	if h.large or island.pack:
		h.draw_rect(Rect2(Vector2.ZERO,size),Color(INK,.87))
		if h.large:atlas(m)
		else:
			open_time+=dt
			inventory(m)
		return
	h.draw_texture_rect(shade,Rect2(0,size.y-158,size.x,-158),false,Color(Color.WHITE,.72))
	var left:=Vector2(46,44)
	meter(left,"HP",player.health,BLOOD)
	meter(left+Vector2(0,27),"FOOD",player.hunger,GOLD)
	var compass:=Vector2(m.x,46)
	var yaw:float=game.camera.rotation.y
	for i in 48:
		var diff:=wrapf(i*TAU/48.+yaw,-PI,PI)
		if absf(diff)>1.1:continue
		var pos:=compass+Vector2(diff*181.,0.)
		var tint:=Color(BONE,1.-smoothstep(.72,1.1,absf(diff)))
		if i%6==0:text(["N","NE","E","SE","S","SW","W","NW"][i/6],pos+Vector2(0,4),14,tint,true)
		else:rule(pos-Vector2(0,2),pos+Vector2(0,2),tint)
	diamond(compass-Vector2(0,17),4,GOLD)
	var mark:=Vector2(size.x-72,size.y-70)
	h.draw_circle(mark,39.,Color(INK,.62))
	h.draw_arc(mark,36,-PI*.75,PI*.75,64,Color(BONE,.25),2.,true)
	h.draw_arc(mark,36,-PI*.75,-PI*.75+PI*1.5*shown*.01,64,MIST if player.amplified else BLOOD,3.,true)
	seal(mark-Vector2(0,11),10,MIST if player.amplified else GOLD)
	text("%d%%"%roundi(shown),mark+Vector2(0,16),22,BONE,true,true)
	text("CURSE",mark+Vector2(0,42),10,BONE,true)
	var quick:=Vector2(58,size.y-57)
	icon("Ration",quick,18.,BONE)
	text("×%d"%player.food,quick+Vector2(35,5),15,BONE,true)
	text("B   Eat      I   Pack      M   Map",quick+Vector2(-17,32),13,BONE)
	if island.intro>0.:
		var amount:=smoothstep(0.,1.,island.intro)*smoothstep(0.,.85,10.-island.intro)
		h.draw_texture_rect(shade,Rect2(0,0,size.x,245.),false,Color(Color.WHITE,amount))
	var mins:=int(fposmod(360.+island.clock*2. if not island.night else 1080.+(island.clock-360.)*3.,1440.))
	var stamp:="DAY  %02d     /     %02d:%02d"%[island.day,mins/60,mins%60]
	text(stamp,Vector2(size.x-111,48),14,BONE,true)
	text("N I G H T" if island.night else ("D U S K" if island.clock>=300. else "D A Y L I G H T"),Vector2(size.x-111,69),11,GOLD,true)
	if island.train.riding or island.train.on_ladder:island.train.hud(self,m)
	elif game.driving:
		text("%02d   km/h"%roundi(absf(game.speed)*3.6),size-Vector2(202,50),32,BONE,true,true)
	else:
		h.draw_circle(m,2.8,Color(INK,.65))
		h.draw_circle(m,1.7,BONE)
	if island.intro>0.:
		var t:float=island.intro
		var a:=smoothstep(0.,1.,t)*smoothstep(0.,.85,10.-t)
		var top:=Vector2(m.x,95+12*(1.-a))
		text("M E R C Y    H O U S E      /      2 5    Y E A R S    L A T E R",top,12,Color(GOLD,a),true)
		text("Everyone who returned is cursed.",top+Vector2(0,49),36,Color(BONE,a),true,true)
		text("Find the children’s keepsakes to weaken the curse before nightfall.",top+Vector2(0,80),17,Color(BONE,a),true)
	var prompt:=""
	var c=island.focus
	if not game.jumping and not island.hand.visible and not island.train.riding and not island.train.on_ladder:
		if island.train.near_ladder():prompt="F     Climb tower"
		elif island.train.can_board():prompt="F     Board No. 28"
		elif c:prompt="E     Take "+island.NAMES[c.kind] if c.opened else "E     Open supply case"
		elif game.driving:prompt="F     Step out" if absf(game.speed)<1.8 else ""
		elif game.walker.distance_to(game.here)<3.9:prompt="F     Drive 4×4"
	var a:=Vector2(m.x,size.y-57)
	if prompt!="":
		var words:=prompt.split(" ",false,1)
		var box:=Rect2(a-Vector2(105,23),Vector2(29,29))
		h.draw_rect(box,Color(INK,.72))
		h.draw_rect(box,BONE,false,1.2)
		text(words[0],box.get_center()+Vector2(0,5),14,BONE,true)
		text(words[1].strip_edges(),box.end+Vector2(11,-1),25,BONE,false,true)
	if h.timer>0.:
		var alpha:=smoothstep(0.,.4,h.timer)
		text(h.message,Vector2(m.x,(136 if island.train.riding else 95)+8*alpha),18,Color(GOLD,alpha),true)
	elif player.hunger<22.:text("Hungry   /   B to eat",a-Vector2(0,54),16,BLOOD,true)

const ITEMS=["Tide","Ember","Pearl","Ration","Shiv","Bow"]
const HUES=[Color("83d8d3"),Color("ef966e"),Color("e9d5a3"),Color("efc386"),BONE,BONE]
var selection:=0
var open_time:=0.
var feedback:=""
var feedback_time:=0.
var ui_scale:=1.
var midpoint:=Vector2.ZERO
var hot:=-1

func tile(i:int)->Rect2:
	return Rect2(midpoint+Vector2(72+138*(i%3),-177+109*(i/3)),Vector2(129,100))

func socket(i:int)->Vector2:
	return midpoint+Vector2(-267,0)+Vector2.from_angle(-PI*.5+i*TAU/3.)*144.

func hit_test(p:Vector2)->int:
	for i in 6:
		if tile(i).has_point(p):return i
	for i in 3:
		if socket(i).distance_to(p)<44.:return 6+i
	for i in 2:
		if action_rect(i).has_point(p):return 9+i
	return -1

func action_rect(i:int)->Rect2:
	return Rect2(midpoint+Vector2(72+208*i,195),Vector2(197,42))

func manage(event:InputEvent,key:int):
	var p=island.player
	if event is InputEventMouseMotion:
		hot=hit_test(event.position/ui_scale)
		return
	if event is InputEventMouseButton and event.pressed:
		var part:=hit_test(event.position/ui_scale)
		if part<0:return
		if part<6:
			selection=part
			feedback=""
			if event.button_index==MOUSE_BUTTON_RIGHT:key=KEY_X
			elif event.double_click:key=KEY_E
			else:return
		elif part<9:
			if part-6<p.circle.size():
				p.circle.remove_at(part-6)
				island.save()
				feedback=""
				return
			key=KEY_E
		else:key=KEY_E if part==9 else KEY_X
	var id:String=ITEMS[selection]
	match key:
		KEY_LEFT,KEY_A:selection=wrapi(selection-1,0,6)
		KEY_RIGHT,KEY_D:selection=wrapi(selection+1,0,6)
		KEY_UP,KEY_DOWN,KEY_W,KEY_S:selection=(selection+3)%6
		KEY_X:feedback=island.discard(id)
		KEY_R:
			if p.circle.size()>0:
				p.circle.pop_back()
				feedback="Returned to pack"
				island.save()
			else:feedback="The circle is empty"
		KEY_E,KEY_ENTER,KEY_SPACE,KEY_B:
			if id=="Ration" or key==KEY_B:
				if p.eat():
					feedback="Ate a ration"
					island.save()
				else:feedback="Already full" if p.food else "No rations"
			elif selection>=3:feedback="Collectible  /  Keep or drop"
			elif p.bind_charm(id):
				feedback="Protection amplified" if p.amplified else "Placed in circle"
				island.save()
			elif p.circle.size()==3:feedback="Remove a charm first"
			else:feedback="No loose copies"
		_:return
	if key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_W,KEY_A,KEY_S,KEY_D]:feedback=""
	feedback_time=elapsed+2.

func icon(id:String,p:Vector2,r:float,c:Color):
	if id in ["Tide","Ember","Pearl"]:
		h.draw_arc(p,r*.9,0,TAU,56,c,1.6,true)
		h.draw_arc(p,r*.76,0,TAU,56,Color(c,c.a*.6),1.,true)
		h.draw_arc(p-Vector2(0,r),r*.14,0,TAU,20,c,1.6,true)
		for i in 8:
			diamond(p+Vector2.from_angle(i*PI*.25)*r*.89,r*.085,c)
		if id=="Pearl":
			for i in 8:
				var a:=Vector2.from_angle(i*PI*.25)
				rule(p+a*r*.26,p+a*r*(.66 if i%2==0 else .49),c,1.5)
			h.draw_circle(p,r*.18,c)
		elif id=="Tide":
			for i in 3:
				var pts:=PackedVector2Array()
				for j in 17:pts.append(p+Vector2((j-8)*.063,(i-1)*.27+sin(j*.37)*.116)*r)
				h.draw_polyline(pts,c,1.9,true)
		else:
			for i in 3:
				var pts:=PackedVector2Array()
				for j in 17:
					var t:=j/16.
					pts.append(p+Vector2((i-1)*.26+sin(t*TAU)*.09,.42-t*(1.04 if i==1 else .72))*r)
				h.draw_polyline(pts,c,2.1,true)
	elif id=="Ration":
		h.draw_rect(Rect2(p-Vector2(.85,.57)*r,Vector2(1.7,1.14)*r),c,false,2.)
		for i in [-1,1]:rule(p+Vector2(i*.65,-.54)*r,p+Vector2(i*.65,.54)*r,c,1.5)
		rule(p-Vector2(.3,0)*r,p+Vector2(.3,0)*r,c,3.)
		rule(p-Vector2(0,.3)*r,p+Vector2(0,.3)*r,c,3.)
	elif id=="Bow":
		var center:=p+Vector2(-.54,.54)*r
		h.draw_arc(center,r*1.42,-PI*.5,0,40,c,2.5,true)
		rule(center-Vector2(0,1.42)*r,center+Vector2(1.42,0)*r,c,1.)
		rule(p+Vector2(-.7,.7)*r,p+Vector2(.8,-.8)*r,c,1.6)
	else:
		var v:=Vector2(.72,-.72)*r
		rule(p-v,p-v*.24,c,5.)
		rule(p-v*.25-v.orthogonal()*.25,p-v*.25+v.orthogonal()*.25,c,2.)
		h.draw_colored_polygon(PackedVector2Array([p-v*.19-v.orthogonal()*.15,p-v*.19+v.orthogonal()*.15,p+v*.76+v.orthogonal()*.09,p+v]),c)

func inventory(m:Vector2):
	var p=island.player
	var q:=m-Vector2(267,0)
	var ink:=Color("0a1215")
	var pale:=Color(BONE,.54)
	var accent:Color=MIST if p.amplified else GOLD
	var appear:=smoothstep(0.,.3,open_time)
	text("Mercy House",m+Vector2(-475,-245),55,BONE,false,true)
	text("B E L L W E T H E R     /     D A Y   %02d"%island.day,m+Vector2(-474,-218),12,GOLD)
	text("Field pack",m+Vector2(72,-235),53,BONE,false,true)
	text("I    /    CLOSE",m+Vector2(432,-248),12,BONE,true)
	rule(m+Vector2(-476,-199),m+Vector2(477,-199),Color(GOLD,.47))
	rule(m+Vector2(0,-169),m+Vector2(0,235),Color(BONE,.16))
	for r in [120.,144.,151.]:
		h.draw_arc(q,r,-PI*.5,-PI*.5+TAU*appear,128,Color(accent,.43),1.,true)
	for i in 60:
		var a:=Vector2.from_angle(i*TAU/60.)
		rule(q+a*151.,q+a*(160. if i%5==0 else 154.),Color(accent,.55))
	for i in 3:
		rule(socket(i),socket((i+1)%3),Color(accent,.7 if p.amplified else .23),1.4)
	h.draw_circle(q,82.,ink)
	h.draw_arc(q,82.,0,TAU,90,Color(BONE,.24),2.,true)
	h.draw_arc(q,82.,-PI*.5,-PI*.5+TAU*shown*.01,96,accent if p.amplified else BLOOD,3.,true)
	seal(q-Vector2(0,41),13,accent)
	text("%d%%"%roundi(shown),q+Vector2(0,19),48,BONE,true,true)
	text("C U R S E",q+Vector2(0,43),12,accent,true)
	for i in 3:
		var pos:=socket(i)
		var filled:bool=i<p.circle.size()
		h.draw_circle(pos,44.,ink)
		h.draw_arc(pos,42.,0,TAU,56,accent if hot==6+i or filled else pale,1.6,true)
		if filled:
			var id:String=p.circle[i]
			icon(id,pos,29.,HUES[ITEMS.find(id)])
		else:
			rule(pos-Vector2(9,0),pos+Vector2(9,0),pale)
			rule(pos-Vector2(0,9),pos+Vector2(0,9),pale)
	text("Ward amplified" if p.amplified else "Ward circle",q+Vector2(0,200),36,accent,true,true)
	text("Curse halved while bound" if p.amplified else "Bind three matching keepsakes to halve the curse.",q+Vector2(0,227),15,BONE,true)
	text("R    Remove last    /    Click a slot to release it",q+Vector2(0,259),13,pale,true)
	for i in 6:
		var rect:=tile(i)
		var id:String=ITEMS[i]
		var count:int=p.count(id)
		var active:=selection==i
		h.draw_rect(rect,Color(GOLD,.16) if active else Color(BONE,.09 if hot==i else .047))
		h.draw_rect(rect,GOLD if active else Color(BONE,.42 if hot==i else .12),false,1.6 if active else 1.)
		if active:rule(rect.position,rect.position+Vector2(rect.size.x,0),GOLD,3.)
		icon(id,rect.get_center()-Vector2(0,7),27.,HUES[i] if count else Color(BONE,.32))
		text(str(count),rect.end-Vector2(16,11),14,BONE if count else pale,true)
	var name:String=ITEMS[selection]
	var x:=m+Vector2(72,0)
	text(island.NAMES[name],x+Vector2(0,94),38,HUES[selection],false,true)
	var desc:String=["A salt-stained pendant from the dormitory.","A soot-darkened token from the chapel.","A little star worn smooth by someone’s thumb.","Restores up to 42 hunger.","A salvaged keepsake. Stored as gear.","Recovered from the trail. Stored as gear."][selection]
	text(desc,x+Vector2(0,126),15,BONE)
	var info:="Loose   %d      /      Bound   %d"%[p.count(name),p.circle.count(name)] if selection<3 else "In pack   %d"%p.count(name)
	text(feedback if feedback!="" and elapsed<feedback_time else info,x+Vector2(0,163),15,MIST)
	for i in 2:
		var rect:=action_rect(i)
		var label:="X    Drop one" if i else ("E    Eat" if selection==3 else "E    Bind")
		if i==0 and selection>3:continue
		h.draw_rect(rect,Color(GOLD,.27 if hot==9+i else .085))
		h.draw_rect(rect,Color(GOLD,.6),false,1.)
		text(label,rect.get_center()+Vector2(0,5),15,BONE,true)
	text("Arrow keys    Select          B    Eat ration",x+Vector2(0,260),13,pale)
	text(p.MEMORIES[p.memory],m+Vector2(0,316),16,Color(BONE,.76),true)

func atlas(m:Vector2):
	var origin:=m-Vector2(245,245)
	h.draw_texture_rect(h.map,Rect2(origin,Vector2(490,490)),false,Color("c3c7af"))
	text("Bellwether Island",m-Vector2(0,265),32,BONE,true,true)
	var k:=490./512.
	var route:=PackedVector2Array()
	for pt in island.train.route.samples:route.append(m+Vector2(pt.x,pt.z)*k)
	h.draw_polyline(route,INK,3.,true)
	h.draw_polyline(route,GOLD,1.,true)
	var engine:Vector2=m+island.train.position_2d()*k
	diamond(engine,7,BLOOD)
	text("No. 28",engine+Vector2(0,-12),14,BONE,true)
	for site in island.SITES:
		var pos:=m+Vector2(site[1],site[2])*k
		diamond(pos,6,INK)
		diamond(pos,3,GOLD)
	for c in island.cases:
		if not c.taken and not c.loose:
			h.draw_circle(m+c.point*k,4.,INK)
			h.draw_circle(m+c.point*k,2.3,BONE)
	var car:Vector2=m+island.game.here*k
	text("4×4",car+Vector2(18,5),14,GOLD)
	h.marker(m+island.actor()*k,-island.game.camera.rotation.y)
	text("●   Supply cases      ◆   Landmarks      M   Close",m+Vector2(0,279),15,BONE,true)
	if island.train.riding:
		var train=island.train
		text("No. 28     /     LEVER  %s     /     %02d km/h"%[train.lever_label(),roundi(absf(train.speed)*3.6)],m+Vector2(0,309),15,GOLD,true)
