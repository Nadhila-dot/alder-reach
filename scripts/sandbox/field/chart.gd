extends "res://scripts/sandbox/field/pack.gd"
# Metres east and south. The shader, strokes and hit targets share this projection.
const SHORE=preload("res://assets/field/shoreline.png")
const COMPASS=preload("res://assets/field/compass.png")
const VELLUM=preload("res://assets/field/vellum.png")
const SEA=Color("abe8e4")
const WINDS=["north","northeast","east","southeast","south","southwest","west","northwest"]
const LOCAL_ZOOM=2.18
const MAX_ZOOM=6.
var map_scale:=1.
var plot_size:=Vector2.ZERO
var map_window:=Control.new()
var zoom:=1.
var goal_zoom:=1.
var focus_at:=Vector2.ZERO
var goal_focus:=Vector2.ZERO
var dragging:=false
var drag_origin:=Vector2.ZERO
var moved:=false
var chosen:=0
var map_hover:=-1
var map_pointer:=Vector2.INF
var needle:=0.
var pins:=[]
var roads:Array[PackedVector2Array]=[]
var rail:=PackedVector2Array()
var sleepers:=PackedVector2Array()
var legend_open:=false
var legend_row:=0
var trigger_held:=false
var following:=false
var reserved:Array[Rect2]=[]

func setup_map():
	map_window.mouse_filter=Control.MOUSE_FILTER_IGNORE
	$Journal/Wash.add_child(map_window)
	map_window.draw.connect(draw_map)

func open_chart():
	map_pointer=Vector2.INF
	legend_open=false
	trigger_held=false
	following=false
	chosen=0
	# Leave room inland at the beach instead of centring on empty ocean.
	goal_focus=island.actor().clamp(Vector2(-64,-121),Vector2(64,121))
	goal_zoom=LOCAL_ZOOM
	focus_at=goal_focus
	zoom=goal_zoom
	needle=-island.game.camera.rotation.y

func project_point(at:Vector2)->Vector2:
	return (at-focus_at)*map_scale*zoom

func magnify(factor:float,anchor:=Vector2.ZERO):
	var next:=clampf(goal_zoom*factor,1.,MAX_ZOOM)
	goal_focus+=anchor/map_scale*(1./goal_zoom-1./next)
	goal_zoom=next
	following=false
	if next==1.:goal_focus=Vector2.ZERO

func train_pin()->int:
	return island.SITES.size()+1

func case_start()->int:
	return train_pin()+3

func legend_pin(row:int)->int:
	if row<case_start():return row
	var nearest:=-1
	var distance:=INF
	for i in range(case_start(),pins.size()):
		var d:float=pins[0].at.distance_squared_to(pins[i].at)
		if d<distance:
			distance=d
			nearest=i
	return nearest

func legend_rect(i:int)->Rect2:
	return Rect2(-safe_edge().x,-212+i*45,272,45)

func marker_at(point:Vector2)->int:
	if pins.is_empty():return -1
	if legend_open and point.x<legend_rect(0).end.x:
		for i in case_start()+1:
			if legend_rect(i).has_point(point):return legend_pin(i)
		return -1
	var best:=INF
	var result:=-1
	for i in pins.size():
		var distance:float=point.distance_to(pins[i].pos)
		if distance<best and distance<maxf(12.,pins[i].width*.6):
			best=distance
			result=i
	return result

func choose_marker(index:int,center:=true):
	if index<0 or index>=pins.size():return
	chosen=index
	following=center
	if center:
		goal_zoom=maxf(LOCAL_ZOOM,goal_zoom)
		goal_focus=pins[chosen].at
	legend_open=false
	click_sound()

func tracked(i:int)->bool:
	if destination.is_empty() or i<0 or i>=pins.size():return false
	return pins[i].icon==destination.icon and pins[i].get("cache")==destination.get("cache")

func toggle_track(i:int):
	if i<=0 or tracked(i):destination={}
	else:destination=pins[i].duplicate()
	click_sound()

func chart_input(event:InputEvent,k:int,point:Vector2):
	if event is InputEventMouse:map_pointer=point
	elif k or event is InputEventJoypadButton:map_pointer=Vector2.INF
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				var action:=guide_at(point)
				if action:
					chart_key(action)
					return
				if legend_open:
					choose_marker(marker_at(point))
					legend_open=false
					return
				dragging=true
				drag_origin=point
				moved=false
			elif dragging:
				dragging=false
				if not moved:choose_marker(marker_at(point),false)
		elif event.pressed:
			match event.button_index:
				MOUSE_BUTTON_WHEEL_UP:magnify(1.23,point)
				MOUSE_BUTTON_WHEEL_DOWN:magnify(1./1.23,point)
				MOUSE_BUTTON_RIGHT:
					var hit:=marker_at(point)
					if hit>0:
						choose_marker(hit,false)
						toggle_track(hit)
	elif event is InputEventMouseMotion:
		if dragging:
			if point.distance_to(drag_origin)>4.:moved=true
			if moved:
				following=false
				goal_focus-=event.relative/(sheet_scale*map_scale*zoom)
		elif legend_open:
			for i in case_start()+1:
				if legend_rect(i).has_point(point):legend_row=i
	elif event is InputEventMagnifyGesture:magnify(event.factor,(event.position-sheet_center)/sheet_scale)
	elif event is InputEventPanGesture:
		following=false
		goal_focus+=event.delta*10./(map_scale*zoom)
	elif event is InputEventJoypadMotion and event.axis==JOY_AXIS_TRIGGER_LEFT:
		if event.axis_value>.6 and not trigger_held:
			trigger_held=true
			prefs.pad=true
			k=KEY_Q
		elif event.axis_value<.25:trigger_held=false
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_LEFT_SHOULDER:k=KEY_MINUS
			JOY_BUTTON_RIGHT_SHOULDER:k=KEY_EQUAL
			JOY_BUTTON_RIGHT_STICK:k=KEY_T
			JOY_BUTTON_X:k=KEY_HOME
	if event is InputEventKey and event.echo and event.physical_keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_W,KEY_A,KEY_S,KEY_D]:
		k=event.physical_keycode
	chart_key(k)

func chart_key(k:int):
	if not k:return
	if k==KEY_Q:
		legend_open=not legend_open
		legend_row=mini(chosen,case_start())
		cursors.erase("legend")
		click_sound()
		return
	if legend_open:
		match k:
			KEY_UP,KEY_W:legend_row=wrapi(legend_row-1,0,case_start()+1)
			KEY_DOWN,KEY_S:legend_row=wrapi(legend_row+1,0,case_start()+1)
			KEY_E,KEY_ENTER,KEY_KP_ENTER:choose_marker(legend_pin(legend_row))
		return
	match k:
		KEY_EQUAL,KEY_PLUS,KEY_KP_ADD:magnify(1.3)
		KEY_MINUS,KEY_KP_SUBTRACT:magnify(1./1.3)
		KEY_F:choose_marker(0)
		KEY_HOME,KEY_SPACE:
			following=false
			chosen=0
			goal_zoom=1.
			goal_focus=Vector2.ZERO
		KEY_E:
			if not pins.is_empty():choose_marker((chosen+1)%pins.size())
		KEY_ENTER,KEY_KP_ENTER,KEY_T:
			if chosen or not destination.is_empty():toggle_track(chosen)
		KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D,KEY_UP,KEY_W,KEY_DOWN,KEY_S:
			following=false
			var shift:=58./zoom
			if k in [KEY_LEFT,KEY_A]:goal_focus.x-=shift
			if k in [KEY_RIGHT,KEY_D]:goal_focus.x+=shift
			if k in [KEY_UP,KEY_W]:goal_focus.y-=shift
			if k in [KEY_DOWN,KEY_S]:goal_focus.y+=shift

# Cache centre lines once. Sleeper spacing is in metres so it stays anchored
# through curves, independent of zoom and of the route's sampling density.
func survey_lines():
	var land=island.game.land
	var ink:ShaderMaterial=$Journal/Wash.material
	var field:=Image.create_from_data(land.N,land.N,false,Image.FORMAT_RF,land.heights.to_byte_array())
	ink.set_shader_parameter("elevation",ImageTexture.create_from_image(field))
	ink.set_shader_parameter("field_width",land.N*land.STEP)
	ink.set_shader_parameter("shelter",land.shade_map)
	ink.set_shader_parameter("shore",SHORE)
	ink.set_shader_parameter("vellum",VELLUM)
	needle=-island.game.camera.rotation.y
	for path in land.trails:
		var road:=PackedVector2Array()
		for v in path:road.append(Vector2(v.x,v.z))
		roads.append(road)
	var gap:=0.
	for v in island.train.route.samples:
		var p:=Vector2(v.x,v.z)
		if not rail.is_empty():
			var a:=rail[-1]
			var length:=a.distance_to(p)
			var along:=a.direction_to(p)
			var crossbar:=along.orthogonal()*1.55
			while gap<length:
				var point:=a+along*gap
				sleepers.append(point-crossbar)
				sleepers.append(point+crossbar)
				gap+=5.3
			gap-=length
		rail.append(p)

func pin(title:String,icon:int,at:Vector2,tone:Color,width:float):
	var anchor:=project_point(at)
	var pos:=anchor
	# Only separate overlapping prints. A short leader keeps the true position.
	for trial in 25:
		var clear:=true
		for other in pins:
			if pos.distance_to(other.pos)<.51*(width+other.width)+1.:
				clear=false
				break
		if clear:break
		pos=anchor+Vector2.from_angle((-at).angle()+[0.,1.19,-1.19,.6,-.6,1.54,-1.54][trial%7])*(27.+floorf(trial/7.)*12.)
	pins.append({"title":title,"icon":icon,"at":at,"pos":pos,"tone":tone,"width":width})

func lay_chart(dt:float):
	if rail.is_empty():survey_lines()
	map_window.size=size
	plot_size=size/sheet_scale
	map_scale=minf(plot_size.y/514.,plot_size.x/530.)
	if following and chosen<pins.size():goal_focus=pins[chosen].at
	var limit:=Vector2.ONE*minf(216.,(goal_zoom-1.)*370.)
	goal_focus=goal_focus.clamp(-limit,limit)
	var t:=1. if prefs.still or dragging else 1.-exp(-dt*16.)
	zoom=lerpf(zoom,goal_zoom,t)
	focus_at=focus_at.lerp(goal_focus,t)
	var stock:TextureRect=$Journal/Wash
	stock.material.set_shader_parameter("offset",sheet_center/sheet_scale)
	stock.material.set_shader_parameter("paper_size",plot_size)
	stock.material.set_shader_parameter("metres",1./(map_scale*zoom))
	stock.material.set_shader_parameter("focus",focus_at)
	var last_case=pins[chosen].cache if chosen>=case_start() else null
	if last_case:chosen=0
	pins.clear()
	pin("Your position",18,island.actor(),GOLD,34)
	for i in island.SITES.size():
		var site=island.SITES[i]
		pin("Ward circle" if i==1 else site[0],10+i,Vector2(site[1],site[2]),BONE,38)
	pin("No. 28",15,island.train.position_2d(),SEA,33)
	pin("Bellwether Quay",19,island.train.track.ladder,BONE,32)
	pin("4×4",17,island.game.here,SEA,32)
	for c in island.cases:
		if not c.taken and not c.loose:
			if c==last_case:chosen=pins.size()
			pin("Supply case",16,c.point,BONE,15 if zoom<2.6 else 21)
			pins[-1].cache=c
	map_hover=marker_at(map_pointer) if not dragging and map_pointer.is_finite() else -1
	needle=lerp_angle(needle,target_angle(),1. if prefs.still else 1.-exp(-dt*15.))
	map_window.queue_redraw()

func target_angle()->float:
	var delta:Vector2=pins[chosen].at-pins[0].at
	return -island.game.camera.rotation.y if delta.length()<.5 else atan2(delta.x,-delta.y)

func draw_map():
	if pins.is_empty():return
	h=map_window
	panel=true
	on_paper=true
	var density:=map_scale*zoom*sheet_scale
	h.draw_set_transform(sheet_center-focus_at*density,0.,Vector2.ONE*density)
	var weight:=1./sqrt(zoom)
	for road in roads:
		h.draw_polyline(road,Color("483526"),3.7*weight,true)
		h.draw_polyline(road,Color("ebce93"),2.35*weight,true)
	h.draw_polyline(rail,INK,3.35*weight,true)
	h.draw_multiline(sleepers,BONE,1.24*weight,true)
	h.draw_polyline(rail,Color("b5ab8d"),.69*weight,true)
	h.draw_set_transform(sheet_center,0.,Vector2.ONE*sheet_scale)
	reserved.clear()
	var edge:=safe_edge()
	reserved.append(Rect2(-edge,Vector2(348,88)))
	reserved.append(Rect2(edge.x-150,-edge.y,158,171))
	for item in pins:
		var anchor:=project_point(item.at)
		if item.pos!=anchor:
			h.draw_line(anchor,item.pos,INK,1.4,true)
			h.draw_circle(anchor,2.5,INK,true,-1.,true)
			h.draw_circle(anchor,1.6,item.tone,true,-1.,true)
		var radius:Vector2=Vector2.ONE*(item.width*.56+3.)
		reserved.append(Rect2(item.pos-radius,radius*2.))
	for i in range(pins.size()-1,-1,-1):draw_pin(i)
	var hot:=map_hover if map_hover>=0 and not legend_open else chosen
	if hot>0:place_name(hot,true)
	for i in range(1,case_start()):
		if i!=hot:place_name(i,false)
	region_names()
	on_paper=false

func available(box:Rect2)->bool:
	if not Rect2(-plot_size*.5,plot_size-Vector2(0,plot_size.y*.12)).encloses(box):return false
	for r in reserved:
		if box.intersects(r):return false
	reserved.append(box)
	return true

func place_name(i:int,active:bool):
	var item=pins[i]
	var title:String=item.title
	if active:title+="   %d m"%roundi(item.at.distance_to(pins[0].at))
	var n:=roundi((23 if active else 18)*prefs.type_size)
	var span:=press.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,n)+Vector2(12,2)
	var tint:=GOLD if active or tracked(i) else BONE
	var side:=1 if item.at.x>=0 else -1
	for dir in [Vector2(side,0),Vector2(-side,0),Vector2.DOWN,Vector2.UP]:
		var at:Vector2=item.pos+dir*(span*.5+Vector2.ONE*(item.width*.56+5.))
		if not available(Rect2(at-span*.5,span)):continue
		if active:ink_block(at,span+Vector2(4,0))
		var p:=at+Vector2(-span.x*.5+6,n*.3)
		h.draw_string_outline(press,p,title,HORIZONTAL_ALIGNMENT_LEFT,-1,n,4,Color(INK,.9))
		h.draw_string(press,p,title,HORIZONTAL_ALIGNMENT_LEFT,-1,n,tint)
		return

func region_names():
	for region in [["Alder Lake",Vector2(13,4)],["North Pass",Vector2(-28,-185)],
			["East Ridge",Vector2(148,5)],["West Coast",Vector2(-192,-16)],["Bellwether Quay",Vector2(-87,174)]]:
		var center:=project_point(region[1])
		var lake:bool=region[0]=="Alder Lake"
		if not lake and zoom<1.45:continue
		var width:=minf(226.,map_scale*zoom*(85. if lake else 53.))
		var span:=Vector2(width,34.)
		if width<96. or not available(Rect2(center-span*.5,span)):continue
		if lake:
			text("Alder Lake",center+Vector2(0,10),38,Color(BONE,.88),true,true,width)
			flower(center+Vector2(0,30),89.,.75)
		else:
			on_paper=false
			label(region[0],center+Vector2(0,6),19,Color(BONE,.8),true,width)
			on_paper=true

func draw_pin(i:int):
	var item=pins[i]
	var pos:Vector2=item.pos
	var width:float=item.width
	var active:=i==chosen or tracked(i)
	var tone:Color=GOLD if active else item.tone
	if i==0:
		var facing:float=-island.game.camera.rotation.y
		h.draw_set_transform(sheet_center+pos*sheet_scale,facing,Vector2.ONE*sheet_scale)
		var fan:=PackedVector2Array([Vector2.ZERO])
		for j in 15:fan.append(Vector2.UP.rotated((j-7)*.085)*52.)
		h.draw_colored_polygon(fan,Color(GOLD,.25))
		h.draw_arc(Vector2.ZERO,52.,-PI*.5-.59,-PI*.5+.59,24,Color(GOLD,.84),1.25,true)
		brush(2,Vector2.ZERO,Vector2.ONE*47.,INK)
		mark(18,Vector2.ZERO,width,GOLD)
		h.draw_set_transform(sheet_center,0.,Vector2.ONE*sheet_scale)
	else:
		if i>=case_start() and not active and i!=map_hover:
			var box:=PackedVector2Array([pos+Vector2.UP*11,pos+Vector2.RIGHT*11,pos+Vector2.DOWN*11,pos+Vector2.LEFT*11,pos+Vector2.UP*11])
			h.draw_colored_polygon(box,Color(INK,.84))
			h.draw_polyline(box,Color(BONE,.85),1.,true)
			mark(16,pos,13.,BONE)
			return
		brush(2,pos,Vector2.ONE*width*1.49,Color(INK,.86))
		mark(item.icon,pos,width,tone)
	if active or i==map_hover:
		var beat:=0. if prefs.still else sin(elapsed*3.)
		var radius:=width*.64+3.+beat*1.4
		h.draw_arc(pos,radius,0.,TAU,64,Color(INK,.66),3.,true)
		h.draw_arc(pos,radius,0.,TAU,64,tone,1.35,true)
		if tracked(i):
			for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
				h.draw_line(pos+dir*(radius-4.),pos+dir*(radius+7.),GOLD,2.3,true)
func compass_rose(p:Vector2):
	var dial:=Rect2(p-Vector2.ONE*101.,Vector2.ONE*202.)
	h.draw_texture_rect(COMPASS,Rect2(dial.position+Vector2(1,4),dial.size),false,Color(0,0,0,.65))
	h.draw_texture_rect(COMPASS,dial,false)
	var dir:=Vector2.UP.rotated(needle)
	var wing:=dir.orthogonal()*5.5
	for side in [1,-1]:
		var tip:Vector2=p+dir*(56.*side)
		var dye:=VERMILION if side==1 else BONE
		h.draw_colored_polygon(PackedVector2Array([p+wing,p-wing,tip]),dye)
		h.draw_colored_polygon(PackedVector2Array([p,p-wing,tip]),dye.darkened(.45))
		h.draw_polyline(PackedVector2Array([p+wing,tip,p-wing]),INK,1.,true)
	h.draw_circle(p,6.,ETCH,true,-1.,true)
	h.draw_circle(p,4.5,GOLD,true,-1.,true)
	h.draw_circle(p,2.3,Color("996236"),true,-1.,true)

func safe_edge()->Vector2:
	return plot_size*(.5-prefs.inset)-Vector2(14,15)

func atlas():
	var edge:=safe_edge()
	var top:=-edge
	text("Bellwether Island",top+Vector2(0,40),51,BONE,false,true,345.)
	var at:=top+Vector2(16,71)
	mark(9 if island.night else 8,at,31.,GOLD)
	var mins:=int(fposmod(360.+island.clock*2. if not island.night else 1080.+(island.clock-360.)*3.,1440.))
	label("Day %02d    %02d:%02d"%[island.day,mins/60,mins%60],at+Vector2(23,6),17,GOLD)
	var dial:=Vector2(edge.x-63,-edge.y+63)
	h.draw_set_transform(sheet_center+dial*sheet_scale,0.,Vector2.ONE*sheet_scale*.72)
	compass_rose(Vector2.ZERO)
	h.draw_set_transform(sheet_center,0.,Vector2.ONE*sheet_scale)
	var wind:String=WINDS[wrapi(roundi(target_angle()*8./TAU),0,8)]
	var metres:=roundi(pins[0].at.distance_to(pins[chosen].at))
	var caption:="Facing "+wind
	if chosen:caption=("%d m %s"%[metres,wind]) if metres else "You’re here"
	text(caption,dial+Vector2(-5,88),24,GOLD,true,true,170.)
	if chosen:
		text(pins[chosen].title,dial+Vector2(-5,115),26,BONE,true,true,174.)
	elif not destination.is_empty():
		text(destination.title+"   %d m"%roundi(pins[0].at.distance_to(destination.at)),top+Vector2(0,115),26,GOLD,false,true)
	chart_scale(Vector2(edge.x-66,edge.y-55))
	draw_zoom()
	if legend_open:draw_legend()

func draw_legend():
	var top:=-plot_size*.5
	var extent:=plot_size.y
	var end:=legend_rect(0).end.x+10.
	var dark:=Color("080d0e",.92)
	h.draw_rect(Rect2(top,Vector2(end-top.x,extent)),dark)
	var p:=Vector2(end,top.y)
	h.draw_polygon(PackedVector2Array([p,p+Vector2(135,0),p+Vector2(135,extent),p+Vector2(0,extent)]),PackedColorArray([dark,Color(INK,0),Color(INK,0),dark]))
	var center:=legend_rect(0).get_center()
	text("Map legend",center-Vector2(0,65),43,BONE,true,true)
	flower(center-Vector2(0,41),110.)
	moving_picker("legend",legend_rect(legend_row).get_center(),270.,45.)
	for row in case_start()+1:
		var i:=legend_pin(row)
		var r:=legend_rect(row)
		var tone:=GOLD if row==legend_row else BONE
		if i<0:tone=Color(MIST,.5)
		var title:String=pins[i].title if i>=0 else "No supplies"
		if row==train_pin()+1:title="Water tower"
		mark(pins[i].icon if i>=0 else 16,r.position+Vector2(40,22),32.,tone)
		text(title,r.position+Vector2(76,30),28,tone,false,true,188.)

func chart_scale(p:Vector2):
	var metres:=100 if map_scale*zoom<1.45 else (50 if map_scale*zoom<2.9 else (25 if map_scale*zoom<5.8 else 10))
	var unit:=map_scale*zoom*metres*.25
	var start:=p-Vector2(2.*unit,0)
	h.draw_rect(Rect2(start-Vector2.ONE,Vector2(4*unit+2,6)),INK)
	for i in 4:
		var r:=Rect2(start+Vector2(i*unit,0),Vector2(unit,4))
		h.draw_rect(r,BONE,i%2==0,-1. if i%2==0 else 1.)
	on_paper=false
	text("%d m"%metres,p-Vector2(0,8),16,BONE,true)
	on_paper=true

func zoom_button(side:int)->Rect2:
	return Rect2(Vector2(safe_edge().x-37,-side*83)-Vector2(0,20),Vector2(40,40))

func draw_zoom():
	var at:=Vector2(safe_edge().x-17,0)
	h.draw_line(at-Vector2(0,60),at+Vector2(0,60),Color(INK,.8),4.,true)
	h.draw_line(at-Vector2(0,60),at+Vector2(0,60),BONE,1.,true)
	for i in 9:
		var tick:=at+Vector2(0,i*15-60)
		var arm:=Vector2(7 if i%4==0 else 4,0)
		h.draw_line(tick-arm,tick+arm,BONE,1.,true)
	brush(0,at+Vector2(0,60.-120.*log(zoom)/log(MAX_ZOOM)),Vector2(34,7),GOLD)
	for side in [-1,1]:
		var box:=zoom_button(side)
		var tone:=GOLD if box.has_point(map_pointer) else BONE
		var center:=box.get_center()
		for arm in [Vector2(8,0),Vector2(0,8)]:
			if arm.y and side<0:continue
			h.draw_line(center-arm,center+arm,INK,4.,true)
			h.draw_line(center-arm,center+arm,tone,2.,true)

const GUIDE_KEYS=[KEY_F,0,KEY_EQUAL,KEY_E,KEY_SPACE,KEY_Q,KEY_T]
const GUIDE_X=[-395,-270,-119,35,166,345,485,615]

func map_close_rect()->Rect2:
	return Rect2(-safe_edge().x,safe_edge().y-42,121,44)

func guide_rect(i:int)->Rect2:
	return Rect2(GUIDE_X[i]*safe_edge().x/615.,safe_edge().y-42,(GUIDE_X[i+1]-GUIDE_X[i])*safe_edge().x/615.,44)

func guide_at(point:Vector2)->int:
	if not legend_open:
		if zoom_button(1).has_point(point):return KEY_EQUAL
		if zoom_button(-1).has_point(point):return KEY_MINUS
	for i in GUIDE_KEYS.size():
		var r:=guide_rect(i)
		if not r.has_point(point):continue
		if GUIDE_KEYS[i]==KEY_EQUAL and point.x<r.position.x+key_width("− / +")*.5:return KEY_MINUS
		return GUIDE_KEYS[i]
	return 0

func chart_guide():
	var bottom:=safe_edge().y-20
	var half:=plot_size*.5
	var dark:=Color("060908",.94)
	var start:=Vector2(-half.x,bottom-45.)
	h.draw_polygon(PackedVector2Array([start,Vector2(half.x,start.y),Vector2(half.x,bottom),Vector2(-half.x,bottom)]),PackedColorArray([Color(INK,0),Color(INK,0),dark,dark]))
	h.draw_rect(Rect2(-half.x,bottom,plot_size.x,half.y-bottom),dark)
	prompt("B" if prefs.pad else "Esc","Back" if legend_open else "Close",map_close_rect().position+Vector2(0,22),BONE,118.)
	if legend_open:
		prompt("D-pad" if prefs.pad else "Up / Down","Select",Vector2(250,bottom),BONE,180.)
		prompt("A" if prefs.pad else "Enter","Locate",Vector2(430,bottom),BONE,140.)
		return
	var keys:=["","D-pad","LB / RB","A","X","LT","RS"] if prefs.pad else ["F","WASD","− / +","E","Space","Q","T"]
	var actions:=["Center","Pan","Zoom","Next","Overview","Legend","Track"]
	if tracked(chosen) or (not chosen and not destination.is_empty()):actions[6]="Clear"
	for i in GUIDE_KEYS.size():
		if keys[i].is_empty():continue
		var r:=guide_rect(i)
		var over:bool=GUIDE_KEYS[i]!=0 and r.has_point(map_pointer)
		var tone:=GOLD if over else BONE
		if i==6 and not chosen and destination.is_empty():tone=Color(MIST,.54)
		prompt(keys[i],actions[i],r.position+Vector2(0,22),tone,r.size.x)
