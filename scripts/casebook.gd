extends RefCounted
# Brass corners, a hand drawn bell and the thirteen empty settings.
const HAND=preload("res://fonts/JimNightshade-Regular.ttf")
const GRAIN=preload("res://assets/surface/rough_wood_Diffuse.jpg")
const EDGE=Color("866947")
const GILT=Color("e8c28b")
const BONE=Color("f1ead6")
const REED=Color("9dd7c9")

static func bell(canvas,p:Vector2,tint:Color):
	canvas.draw_arc(p-Vector2(0,12),3.5,0.,TAU,20,tint,1.2,true)
	for k:float in [-1.,1.]:
		var points:=PackedVector2Array()
		for v in [Vector2(0,-10),Vector2(4,-9),Vector2(7,-6),Vector2(8,2),Vector2(11,7),Vector2(0,7)]:
			points.append(p+v*Vector2(k,1))
		canvas.draw_polyline(points,tint,1.45,true)
	canvas.draw_circle(p+Vector2(0,10),2.,tint)

static func page(s,hud,r:Rect2):
	var dark:=Color("0a1215") if not s.spirit else Color("061718")
	var gold:=GILT if not s.spirit else REED
	hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color(.006,.012,.016,.69))
	hud.draw_rect(Rect2(r.position+Vector2(10,15),r.size),Color(0,0,0,.41))
	hud.draw_rect(r,dark)
	hud.draw_texture_rect(GRAIN,r,false,Color(.38,.37,.29,.11))
	hud.draw_rect(r,EDGE,false,1.)
	hud.draw_rect(r.grow(-7.),Color(.53,.43,.27,.44),false,1.)
	for x:float in [-1.,1.]:
		for y:float in [-1.,1.]:
			var p:=r.get_center()+(r.size*.5-Vector2(13,13))*Vector2(x,y)
			hud.draw_polyline(PackedVector2Array([p-Vector2(32*x,0),p-Vector2(8*x,0),p-Vector2(0,8*y),p-Vector2(0,32*y)]),gold,1.,true)
			hud.draw_circle(p,1.8,gold)
	var at:=r.position+Vector2(43,38)
	hud.label("B E L L W E T H E R      /      M E R C Y    H O U S E",at,14,gold,HORIZONTAL_ALIGNMENT_LEFT)
	var title_size:=53
	while title_size>30 and HAND.get_string_size(s.title,0,-1,title_size).x>856.:title_size-=1
	hud.draw_string(HAND,at+Vector2(-1,52),s.title,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size,BONE)
	bell(hud,at+Vector2(855,-3),gold)
	if s.vigils.enabled:
		for j in 13:
			var pt:=at+Vector2(589.+j*18.,-3)
			var color:=REED if j<s.vigils.chapter else EDGE
			if j==s.vigils.chapter:color=gold
			hud.draw_arc(pt,5.,0.,TAU,16,color,1.2,true)
			if j<s.vigils.chapter:hud.draw_circle(pt,2.6,REED)
		if not s.vigils.complete:
			var pos:=at+Vector2(589+s.vigils.chapter*18,-3)
			hud.draw_line(pos-Vector2(0,9),pos+Vector2(0,9),gold,1.5)
	hud.draw_line(at+Vector2(0,67),at+Vector2(870,67),Color(.59,.47,.32,.48),1.)
