extends Control
const Land=preload("res://scripts/land.gd")
const INK=Color("162124")
const PAPER=Color("fff2d2")
const GOLD=Color("edb85b")
var game
var large:=false
var map:ImageTexture
var message:=""
var timer:=0.
var font:=ThemeDB.fallback_font

func setup(owner_game,cache:Resource=null):
	game=owner_game
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	# The sandbox displays its own illustrated chart. Keep the atlas for legacy saves.
	if game.sandbox:return
	var atlas:Image=cache.get_meta("atlas") if cache else draw_atlas(game.land)
	map=ImageTexture.create_from_image(atlas)

static func draw_atlas(land) -> Image:
	var image:=Image.create(512,512,false,Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			var p:=Vector2(x-256,y-256)
			var h:float=land.height(p)
			var brush:float=land.sample(land.canopy,p)
			var tint:=Color("bbaa82").lerp(Color("596951"),brush)
			tint=tint.darkened(.135 if fposmod(h,4.)<.33 else 0.)
			if h<0:tint=Color("467275").lerp(Color("93b6ac"),exp(h*.39))
			if land.road(p)<1.43:tint=Color("f5deb3")
			image.set_pixel(x,y,tint)
	image.generate_mipmaps()
	return image

func notice(s:String):
	timer=2.1
	message=s

func _process(dt:float):
	timer-=dt
	if map:queue_redraw()

func label(s:String,at:Vector2,px:int,color:=PAPER,alignment:=HORIZONTAL_ALIGNMENT_CENTER):
	var width:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if alignment==HORIZONTAL_ALIGNMENT_CENTER:at.x-=width*.5
	elif alignment==HORIZONTAL_ALIGNMENT_RIGHT:at.x-=width
	draw_string_outline(font,at+Vector2(0,1),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color(0,0,0,.57))
	draw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func marker(pos:Vector2,rotation_value:float):
	var poly:=PackedVector2Array()
	for pt in [Vector2(0,-10),Vector2(6.5,7),Vector2(0,4),Vector2(-6.5,7)]:
		poly.append(pos+pt.rotated(rotation_value))
	draw_colored_polygon(poly,PAPER)
	poly.append(poly[0])
	draw_polyline(poly,INK,1.65,true)

func draw_limits(circle:PackedVector2Array,origin:Vector2,extent:float):
	var border:=PackedVector2Array([
		origin+Vector2(-extent,-extent),origin+Vector2(extent,-extent),
		origin+Vector2(extent,extent),origin+Vector2(-extent,extent)])
	for outside in Geometry2D.clip_polygons(circle,border):
		draw_colored_polygon(outside,Color(.04,.07,.07,.56))
	border.append(border[0])
	for line in Geometry2D.intersect_polyline_with_polygon(border,circle):
		draw_polyline(line,INK,3.,true)
		draw_polyline(line,GOLD,1.5,true)

func _draw():
	if not is_instance_valid(game) or not map:return
	if game.sandbox:return
	if game.mercy and not game.paused and not game.survival.dead:
		if game.mercy.indoor or game.mercy.panel!="":
			if game.mercy.panel=="":
				game.survival.draw(self)
				if timer>0.:label(message,Vector2(size.x*.5,size.y-53),18)
			game.mercy.draw(self)
			return
	var actor:Vector2=game.here if game.driving else game.walker
	var middle:=size*.5
	var radius:=79.
	var center:=Vector2(117,size.y-114)
	var scale_map:=1.15
	var focus:=actor
	if large:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.02,.03,.04,.56))
		radius=minf(size.x,size.y)*.391
		center=middle
		focus=Vector2.ZERO
		scale_map=radius/290.
	var rotation_value:float=-game.view_yaw
	draw_circle(center,radius+5.,Color(.05,.07,.07,.71),true,-1,true)
	var pts:=PackedVector2Array()
	var tex:=PackedVector2Array()
	for i in 96:
		var q:=Vector2.from_angle(i*TAU/96.)*radius
		pts.append(center+q)
		tex.append((focus+q/scale_map)/512.+Vector2(.5,.5))
	draw_colored_polygon(pts,Color(.69,.63,.53,.81),tex,map)
	if Land.edge_distance(focus)*scale_map<radius:
		draw_limits(pts,center-focus*scale_map,Land.LIMIT*scale_map)
	draw_arc(center,radius,0.,TAU,96,PAPER*.84,1.5,true)
	for n in 24:
		var dir:=Vector2.from_angle(n*TAU/24.)
		draw_line(center+dir*(radius-1.),center+dir*(radius-(7. if n%6==0 else 3.)),INK,1.,true)
	label("N",center+Vector2(0,-radius+19),13)
	if not game.driving:
		var offset:Vector2=((game.here-focus)*scale_map).limit_length(radius-9.)
		draw_circle(center+offset,7,INK)
		draw_circle(center+offset,4.5,GOLD)
	if large and game.roaming:
		for site in game.roaming.sites:
			var spot:Vector2=center+(site.center-focus)*scale_map
			draw_circle(spot,6.,INK)
			draw_circle(spot,3.8,Color("e57155"))
	if game.roaming and game.roaming.has_target():
		var pin:Vector2=center+((game.roaming.target()-focus)*scale_map).limit_length(radius-7.)
		draw_circle(pin,8.,INK)
		draw_circle(pin,5.,GOLD)
	if game.survival:game.survival.draw_map(self,center,focus,scale_map,radius)
	if game.island:game.island.draw_map(self,center,focus,scale_map,radius)
	if game.mercy:game.mercy.Journal.map_target(game.mercy,self,center,focus,scale_map,radius)
	marker(center+(actor-focus)*scale_map,rotation_value)
	if large:
		label("B E L L W E T H E R    I S L A N D" if game.island else "A L D E R    R E A C H",center-Vector2(0,radius+23.),22)
		label("North Crossing",center+Vector2(20,-130)*scale_map,15)
		label("High Pines",center+Vector2(-132,-19)*scale_map,15)
		label("Alder Lake",center+Vector2(13,4)*scale_map,17)
		label("M    Close map",center+Vector2(0,radius+39.),16)
	elif game.driving:
		var at:=size-Vector2(49,58)
		label("%02d"%roundi(absf(game.speed)*3.6),at-Vector2(59,0),43,PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
		label("KM/H",at,15,PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
		var gear:="R" if game.speed<-.1 else "D"
		if game.low_range>.5:gear="R 4L" if game.speed<-.1 else "4L"
		label(gear,at-Vector2(25,22),16,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	if timer>0:label(message,Vector2(middle.x,size.y-53),18)
	elif not game.driving and game.walker.distance_to(game.here)<3.9:
		label("F    Drive",Vector2(middle.x,size.y-53),18)
	elif not game.paused and not large and Land.edge_distance(actor)<6.:
		var hint:="Turn or reverse" if game.driving else "Turn back"
		label("Valley edge    ·    "+hint+"    ·    R    Return to road",Vector2(middle.x,size.y-53),18,GOLD)
	if game.survival and not game.paused:game.survival.draw(self)
	if game.mercy and not game.paused:game.mercy.draw(self)
	if game.roaming and not game.paused:game.roaming.draw_hud(self,actor)
	if game.haunting and not game.paused and not large and not (game.survival and game.survival.dead):game.haunting.radio.draw(self)
	if game.paused:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.022,.04,.043,.79))
		label("T H E    E M P T Y    P L A C E",middle-Vector2(0,119),27)
		label("W A S D    Move or drive       •       Mouse    Look around",middle-Vector2(0,46),19)
		label("F    Enter or exit       •       Space    Brake       •       Shift    Run",middle,19)
		label("R    Return to road       •       M    Map       •       H    Hide displays",middle+Vector2(0,46),19)
		if game.survival:label("E   Interact    •    G   Store food    •    B   Eat    •    C   Craft    •    J   Journal    •    P   Story    •    T   Share    •    X   Recall",middle+Vector2(0,87),17)
		else:
			var mode:String=game.Roaming.MODES[game.roaming.mode] if game.roaming else "Off"
			label("N    Horror   ·   "+mode+"       •       E    Inspect       •       J    Journal",middle+Vector2(0,87),18)
		label("F2   Graphics    •    F3   Sky    •    Backspace   Save & menu    •    Esc   Resume    •    Q   Quit",middle+Vector2(0,129),17,GOLD)
