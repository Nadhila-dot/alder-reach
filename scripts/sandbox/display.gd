extends RefCounted
const BONE=Color("f5ebd3")
const GOLD=Color("efc78b")
const BLOOD=Color("f28b70")
const MIST=Color("9ec6bc")
const INK=Color("101a1c")
var island
var serif:=SystemFont.new()
var shown:=-1.
var elapsed:=0.
var h
var shade:=GradientTexture2D.new()

func _init():
	shade.gradient=Gradient.new()
	shade.gradient.colors=PackedColorArray([Color(INK,.86),Color(INK,0.)])
	shade.fill_to=Vector2(0.,1.)
	serif.font_names=PackedStringArray(["Baskerville","Georgia","Times New Roman","DejaVu Serif"])

func text(s:String,p:Vector2,px:int,tint:=BONE,center:=false,title:=false):
	var face:Font=serif if title else h.font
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
	text(name,at,13,BONE)
	text(str(ceili(n)),at+Vector2(153,0),12,c,true)
	var a:=at+Vector2(0,10)
	rule(a,a+Vector2(164,0),Color(.01,.02,.02,.8),6)
	rule(a,a+Vector2(164*n*.01,0),c,3)
	for i in range(1,4):rule(a+Vector2(41*i,-2),a+Vector2(41*i,2),INK)

func paint(hud):
	h=hud
	if not island or not island.ready_to_play:return
	var dt:float=minf(h.get_process_delta_time(),.1)
	elapsed+=dt
	var player=island.player
	if shown<0.:shown=player.curse
	shown=lerpf(shown,player.curse,1.-exp(-dt*5.))
	var scale:float=clampf(minf(h.size.x/1280.,h.size.y/720.),.65,2.)
	h.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*scale)
	var size:Vector2=h.size/scale
	var m:=size*.5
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
			text("E   Search      B   Eat      I   Pack      M   Map      F   Drive      R   Recover 4×4",m+Vector2(0,126),15,MIST,true)
		else:
			text("The island kept you.",m,44,BONE,true,true)
			text("Enter   Return at dawn with your keepsakes",m+Vector2(0,66),18,GOLD,true)
		return
	if h.large or island.pack:
		h.draw_rect(Rect2(Vector2.ZERO,size),Color(INK,.92))
		if h.large:atlas(m)
		else:inventory(m)
		return
	h.draw_texture_rect(shade,Rect2(0,size.y-158,size.x,-158),false,Color(Color.WHITE,.72))
	var left:=Vector2(80,size.y-75)
	h.draw_circle(left,46,Color(INK,.79),true,-1,true)
	h.draw_arc(left,41,0,TAU,80,Color(BONE,.28),2,true)
	h.draw_arc(left,41,-PI*.5,-PI*.5+TAU*shown*.01,80,BLOOD,3,true)
	seal(left-Vector2(0,15),10,Color(BLOOD,.78+.2*sin(elapsed*2.)))
	text("%d%%"%roundi(shown),left+Vector2(0,11),19,BONE,true,true)
	text("C U R S E",left+Vector2(0,26),9,GOLD,true)
	meter(left+Vector2(64,-17),"H E A L T H",player.health,BLOOD)
	meter(left+Vector2(64,19),"H U N G E R",player.hunger,GOLD)
	if island.intro>0.:
		var amount:=smoothstep(0.,1.,island.intro)*smoothstep(0.,.85,10.-island.intro)
		h.draw_texture_rect(shade,Rect2(0,0,size.x,245.),false,Color(Color.WHITE,amount))
	var mins:=int(fposmod(360.+island.clock*2. if not island.night else 1080.+(island.clock-360.)*3.,1440.))
	var stamp:="DAY  %02d     /     %02d:%02d"%[island.day,mins/60,mins%60]
	text(stamp,Vector2(size.x-111,48),14,BONE,true)
	text("N I G H T" if island.night else ("D U S K" if island.clock>=300. else "D A Y L I G H T"),Vector2(size.x-111,69),11,GOLD,true)
	text("I   Pack       M   Map       B   Eat  ×%d"%player.food,size-Vector2(155,42),14,BONE,true)
	if game.driving:
		text("%02d   km/h"%roundi(absf(game.speed)*3.6),size-Vector2(115,91),28,BONE,true,true)
	else:
		h.draw_circle(m,2.8,Color(INK,.65))
		h.draw_circle(m,1.7,BONE)
	if island.intro>0.:
		var t:float=island.intro
		var a:=smoothstep(0.,1.,t)*smoothstep(0.,.85,10.-t)
		var top:=Vector2(m.x,61+12*(1.-a))
		text("M E R C Y    H O U S E      /      2 5    Y E A R S    L A T E R",top,12,Color(GOLD,a),true)
		text("Everyone who returned is cursed.",top+Vector2(0,49),36,Color(BONE,a),true,true)
		text("Find the children’s keepsakes to weaken the curse before nightfall.",top+Vector2(0,80),17,Color(BONE,a),true)
	var prompt:=""
	var c=island.focus
	if not island.hand.visible:
		if c:prompt="E     Take "+island.NAMES[c.kind] if c.opened else "E     Open supply case"
		elif game.driving:prompt="F     Step out" if absf(game.speed)<1.8 else ""
		elif game.walker.distance_to(game.here)<3.9:prompt="F     Drive 4×4"
	var a:=Vector2(m.x,size.y-68)
	if prompt!="":
		h.draw_rect(Rect2(a-Vector2(123,25),Vector2(246,39)),Color(INK,.82))
		rule(a-Vector2(123,25),a+Vector2(123,-25),Color(GOLD,.7))
		text(prompt,a,16,BONE,true)
	if h.timer>0.:
		var alpha:=smoothstep(0.,.4,h.timer)
		text(h.message,Vector2(m.x,95+8*alpha),18,Color(GOLD,alpha),true)
	elif player.hunger<22.:text("Hungry   /   B to eat",a-Vector2(0,54),16,BLOOD,true)

func inventory(m:Vector2):
	var p=island.player
	var x:=m-Vector2(315,205)
	text("M E R C Y    H O U S E      /      P E R S O N A L    E F F E C T S",x,13,GOLD)
	text("Field pack",x+Vector2(0,61),46,BONE,false,true)
	text(p.MEMORIES[p.memory],x+Vector2(0,104),16,MIST)
	rule(x+Vector2(0,133),x+Vector2(630,133),Color(GOLD,.49))
	var i:=0
	for id in ["Tide","Ember","Pearl"]:
		var at:=x+Vector2(86+207*i,205)
		seal(at,29,[MIST,BLOOD,GOLD][i] if id in p.keepsakes else Color(BONE,.27))
		text(island.NAMES[id]+"    ×%d"%p.keepsakes.count(id),at+Vector2(0,60),16,BONE,true)
		i+=1
	text("Curse   %d%%     /     Each keepsake removes 12 points. A trace always remains."%p.curse,x+Vector2(0,319),16,GOLD)
	text("Rations   ×%d          Shiv   ×%d          Bow   ×%d"%[p.food,p.gear.count("Shiv"),p.gear.count("Bow")],x+Vector2(0,371),17,BONE)
	text("I    Close          B    Eat",x+Vector2(0,433),15,MIST)

func atlas(m:Vector2):
	var origin:=m-Vector2(245,245)
	h.draw_texture_rect(h.map,Rect2(origin,Vector2(490,490)),false,Color("c3c7af"))
	text("Bellwether Island",m-Vector2(0,265),32,BONE,true,true)
	var k:=490./512.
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
	h.marker(m+island.actor()*k,-island.game.view_yaw)
	text("●   Supply cases      ◆   Landmarks      M   Close",m+Vector2(0,279),15,BONE,true)
