extends "res://scripts/sandbox/field/engraving.gd"
const DIAL=preload("res://assets/field/steam_dial.png")
const TRUCK_DIAL=preload("res://assets/field/truck_dial.png")
const SHEET_SIZE=Vector2(344,196)
const AUX_OFFSETS=[Vector2(30,-129),Vector2(110,-74),Vector2(132,14),Vector2(82,104)]
const CLUSTER_WIDTH=260.
const ETCH=Color("23211e")
const OXIDE=Color("a22d17")
var rail_inset:=Vector2.ZERO

var trail:=100.
var previous_hp:=-1.
var injury:=0.
var changed:=0.
var reveal:=0.
var food_change:=0.
var last_food:=-1
var last_prompt:=""
var approaching:=0.
var heading:=0.
var equipment:=0.
var alert:=0.
var clarity:=1.
var bearing:=1.
var eye_open:=1.
var objective:=0.
# A chart bearing is local to this expedition. Vehicles can move while the
# chart is closed, and a supply marker expires as soon as its case is taken.
var destination:Dictionary={}

func refresh_destination():
	if destination.is_empty():return
	match destination.icon:
		15:destination.at=island.train.position_2d()
		17:destination.at=island.game.here
		16:
			if destination.cache.taken:destination={}

func update_status(dt:float):
	refresh_destination()
	var p=island.player
	if previous_hp<0.:
		previous_hp=p.health
		trail=p.health
		shown=p.curse
		heading=island.game.camera.rotation.y
		last_food=p.food
	if previous_hp>p.health and (injury<=0. or previous_hp-p.health>.5):injury=4.
	if last_food!=p.food:food_change=2.6
	if absf(p.curse-shown)>.51:changed=3.
	if not island.menu_open() and (Input.is_physical_key_pressed(prefs.keys[2]) or Input.is_joy_button_pressed(0,JOY_BUTTON_LEFT_SHOULDER)):reveal=5.
	previous_hp=p.health
	last_food=p.food
	if injury<3.65 or trail<p.health or prefs.still:trail=move_toward(trail,p.health,dt*85.) if not prefs.still else p.health
	var ease:=1. if prefs.still else 1.-exp(-dt*7.)
	shown=lerpf(shown,p.curse,ease)
	heading=lerp_angle(heading,island.game.camera.rotation.y,1. if prefs.still else 1.-exp(-dt*24.))
	food_change=maxf(0.,food_change-dt)
	injury=maxf(0.,injury-dt)
	reveal=maxf(0.,reveal-dt)
	pulse=maxf(0.,pulse-dt*1.6)
	changed=maxf(0.,changed-dt)
	var expanded:bool=reveal>0. or prefs.choices[0]==1
	var quiet:bool=prefs.choices[0]==2
	var show_all:bool=expanded or (not quiet and elapsed<10.5)
	clarity=lerpf(clarity,1. if show_all or injury>0. or p.health<35. or p.hunger<22. else (0. if quiet else .77),ease)
	equipment=lerpf(equipment,1. if show_all or food_change>0. or p.hunger<22. else 0.,ease)
	alert=lerpf(alert,1. if show_all or island.night or island.clock>=300. else (0. if quiet else .78),ease)
	bearing=lerpf(bearing,1. if show_all or island.focus else (0. if quiet else .8),ease)
	eye_open=lerpf(eye_open,1. if show_all or changed>0. or p.curse>=90. else (0. if quiet else .62),ease)
	objective=lerpf(objective,1. if reveal>0. or (island.intro>0. and island.intro<3.8) else 0.,1. if prefs.still else 1.-exp(-dt*5.))
	var next:=interact()
	if next!="":
		if next!=last_prompt:approaching=0.
		last_prompt=next
	approaching=move_toward(approaching,1. if next else 0.,1. if prefs.still else dt*7.)

func interact()->String:
	var game=island.game
	if game.jumping or island.hand.visible or island.train.riding or island.train.on_ladder:return ""
	if island.train.near_ladder():return "FClimb tower"
	if island.train.can_board():return "FBoard No. 28"
	var c=island.focus
	if c:return "ETake "+island.NAMES[c.kind] if c.opened else "EOpen supply case"
	if game.driving:return "FStep out" if absf(game.speed)<1.8 else ""
	if game.walker.distance_to(game.here)<3.9:return "FDrive 4×4"
	return ""

func meter(p:Vector2,index:int,n:float,warning:bool):
	var a:=clarity
	var width:=183. if index==0 else 156.
	var tone:=Color("e17864") if index==0 else GOLD
	mark(6+index,p,27.,Color(BLOOD if warning else BONE,a))
	var start:=p+Vector2(18,0)
	var extent:=Vector2(width+20.,14. if index==0 else 12.)
	var center:=start+Vector2(width*.5,0.)
	var stroke:=5 if index==0 else 7
	brush(stroke,center,extent,Color(INK,a))
	if index==0 and trail>n:brush(stroke,center,extent,Color(BONE,a),trail*.01)
	if n>0.:brush(stroke,center,extent,Color(tone,a),.06+.88*n*.01 if n<100. else 1.)
	if prefs.choices[6] or reveal>0. or warning or injury>0. or prefs.choices[0]==1:
		text(str(ceili(n)),start+Vector2(width+14,6),16,Color(BONE,a))
	if warning:text("Wounded" if index==0 else "Hungry",start+Vector2(width+49,6),16,BLOOD)

func compass(p:Vector2):
	if bearing<=.01:return
	for i in 48:
		var diff:=wrapf(i*TAU/48.+heading,-PI,PI)
		if absf(diff)>1.08:continue
		var at:=p+Vector2(diff*199,0)
		var c:=Color(BONE,bearing*(1.-smoothstep(.74,1.08,absf(diff))))
		if i%6==0:label(["N","NE","E","SE","S","SW","W","NW"][i/6],at+Vector2(0,6),18,c,true)
		else:
			var tick:=Vector2(3,11 if i%3==0 else 6)
			brush(0,at,tick+Vector2(2,2),Color(INK,c.a))
			brush(0,at,tick,c)
	mark(23,p-Vector2(0,18),19.,Color(GOLD,bearing))
	var origin:Vector2=island.actor()
	if not destination.is_empty():
		var v:Vector2=destination.at-origin
		var turn:=wrapf(atan2(v.x,-v.y)+heading,-PI,PI)
		var at:=p+Vector2(clampf(turn,-1.,1.)*199.,30.)
		var color:=Color(GOLD,bearing)
		if v.length()<2.:
			text("Here",p+Vector2(0,36),20,color,true,true)
			return
		mark(destination.icon,at,26.,color)
		if absf(turn)>1.:
			var dir:=Vector2(signf(turn)*6.,0)
			var tip:=at+dir*3.6
			h.draw_polyline(PackedVector2Array([tip-dir-Vector2(0,5),tip,tip-dir+Vector2(0,5)]),color,2.,true)
		text("%d m"%roundi(v.length()),at+Vector2(0,27),17,color,true)
		return
	var nearest:Vector2
	var distance:=INF
	for c in island.cases:
		if c.taken or c.loose:continue
		var delta:Vector2=c.point-origin
		if delta.length()<distance:
			nearest=delta
			distance=delta.length()
	if distance<65. and not island.train.riding:waymark(p,nearest,16,GOLD)
	if not island.train.riding:waymark(p,island.train.position_2d()-origin,15,MIST)

func waymark(p:Vector2,v:Vector2,i:int,c:Color):
	var diff:=wrapf(atan2(v.x,-v.y)+heading,-PI,PI)
	if absf(diff)>.99 or v.length()<1.:return
	var at:=p+Vector2(199*diff,-34 if i==16 else 23)
	mark(i,at,22.,Color(c,bearing))

func exploration(area:Vector2,margin:Vector2):
	var game=island.game
	var p=island.player
	var mid:=area*.5
	if island.impact>0.:h.draw_rect(Rect2(Vector2.ZERO,area),Color(.58,.04,.015,.27*island.impact))
	if island.chill>0.:h.draw_rect(Rect2(Vector2.ZERO,area),Color(.36,.62,.74,.21*island.chill))
	var corner:=margin+Vector2(12,14)
	if clarity>.01:
		meter(corner,0,p.health,p.health<=30.)
		meter(corner+Vector2(0,25),1,p.hunger,p.hunger<22.)
	compass(Vector2(mid.x,corner.y+3))
	var time:=Vector2(area.x-corner.x-54,corner.y+3)
	var mins:=int(fposmod(360.+island.clock*2. if not island.night else 1080.+(island.clock-360.)*3.,1440.))
	var late:bool=island.clock>=300. and not island.night
	if alert>.01:
		mark(9 if island.night else 8,time-Vector2(85,0),35.,Color(MIST if island.night else (BLOOD if late else GOLD),alert))
		label("Day %02d    %02d:%02d"%[island.day,mins/60,mins%60],time+Vector2(0,6),21,Color(BONE,alert),true,126.)
		if late:label("Dusk",time+Vector2(0,35),16,Color(BLOOD,alert),true)
	var foot:=Vector2(margin.x,area.y-margin.y)
	var rail:bool=island.train.riding or island.train.on_ladder
	if equipment>.01 and not rail:
		if game.driving:foot.x+=CLUSTER_WIDTH+8.
		var point:=foot-Vector2(-20,49)
		mark(3,point,44.+(0. if prefs.still else maxf(0.,food_change-2.)*7),Color(BONE,equipment))
		text(str(p.food),point+Vector2(29,7),22,Color(BONE,equipment))
		if (p.hunger<22. or reveal>0. or elapsed<10. or prefs.choices[0]==1):
			if p.food and p.hunger<100.:prompt(prefs.glyph(3),"Eat",foot-Vector2(0,11),Color(BONE,equipment))
			prompt(prefs.glyph(0),"Pack",foot+Vector2(74,-11),Color(BONE,equipment))
			prompt(prefs.glyph(1),"Map",foot+Vector2(152,-11),Color(BONE,equipment))
			prompt("LS" if prefs.pad else "Tab","Settings",foot+Vector2(231,-11),Color(BONE,equipment))
	if eye_open>.01:sigil(area-margin-Vector2(53,59),41.,eye_open)
	if rail:railway(island.train,mid)
	elif game.driving:truck_panel(game,Vector2(margin.x,area.y-margin.y))
	else:
		h.draw_circle(mid,2.5,Color(INK,.55))
		h.draw_circle(mid,1.45,BONE)
	if approaching>.01 and not rail:
		var pt:=Vector2(mid.x,foot.y-45)
		var k:=last_prompt.left(1)
		if prefs.pad:k="A" if k=="E" else "X"
		prompt(k,last_prompt.substr(1),pt-Vector2(66,0),Color(BONE,approaching),230.)
	var hud=game.hud
	var notice_at:=Vector2(mid.x,corner.y+102)
	if hud.timer>0.:
		var alpha:=1. if prefs.still else smoothstep(0.,.24,minf(hud.timer,2.1-hud.timer))
		bulletin(hud.message,notice_at,alpha,hud.message=="Save failed")
	elif island.intro>3.8:
		chapter_banner(notice_at,10.-island.intro)
	elif objective>.01 and not rail:
		var at:=corner+Vector2(172,112)
		ink_block(at,Vector2(342,104),objective)
		on_paper=true
		text("The keepsakes",at-Vector2(0,18),30,Color(BONE,objective),true,true,290.)
		rule(at-Vector2(0,7),270.,Color(BONE,.55*objective))
		text("Find the children’s keepsakes to weaken",at+Vector2(0,14),17,Color(BONE,objective),true,false,309.)
		text("the curse before nightfall.",at+Vector2(0,34),17,Color(BONE,objective),true)
		on_paper=false

func chapter_banner(at:Vector2,age:float):
	var a:=1. if prefs.still else smoothstep(0.,.42,age)*(1.-smoothstep(5.77,6.2,age))
	var curse:float=float(age>=3.) if prefs.still else smoothstep(2.65,3.16,age)
	var offset:=Vector2(0,23.*curse)
	var title:=at-offset
	ink_block(at,Vector2(370,96+46*curse),a)
	on_paper=true
	text("Mercy House",title,41,Color(BONE,a),true,true,297.)
	text("25 years later",title+Vector2(0,27),23,Color(MIST,a),true,true,232.)
	if curse>0.:
		rule(title+Vector2(0,38),307.,Color(BONE,.63*curse*a))
		text("Everyone who returned is cursed.",title+Vector2(0,70),28,Color(VERMILION,a*curse),true,true,326.)
	on_paper=false

func railway(t,m:Vector2):
	var base:=Vector2(m.x,m.y*2.-rail_inset.y-15)
	if t.on_ladder:
		var hint:="W / S   Climb     F   Descend"
		if t.climb>=1.:hint="E   Supply tender     F   Descend" if t.at_tower() else "Tender away     F   Descend"
		text(hint,base,18,BONE,true)
		return
	if t.cab:
		var target:String=t.aimed_control()
		h.draw_circle(m,2.,GOLD if target else BONE)
		var pt:=base-Vector2(0,34)
		if target and reveal<=0.:
			if target=="Steam":
				prompt("LMB","Open",pt-Vector2(122,0),BONE,114.)
				prompt("RMB","Close",pt+Vector2(2,0),BONE,114.)
			elif target=="Reverser":
				prompt("LMB","Neutral" if t.lever==1 else "Forward",pt-Vector2(201,0),BONE,131.)
				prompt("RMB","Neutral" if t.lever==-1 else "Reverse",pt-Vector2(57,0),BONE,131.)
				prompt("Space","Brake",pt+Vector2(86,0),BONE,124.)
			else:prompt("LMB",target,pt-Vector2(62,0),BONE,168.)
	var notice:=""
	if t.water<10.:notice="Low water    /    Stop and press V for reserve water"
	elif t.stoking>0.:notice="Firing    /    %d shovels left"%t.coal
	elif absf(t.speed)<3. and not t.at_tower() and absf(wrapf(t.distance,-t.route.length*.5,t.route.length*.5))<7.:
		var offset:=wrapf(t.distance,-t.route.length*.5,t.route.length*.5)
		notice="Water tower    /    %s %.1f m"%["Reverse" if offset>0. else "Forward",absf(offset)]
	elif t.handbrake:notice="Space   Release handbrake"
	elif absf(t.roll)>.124:notice="Hold on    /    Space   Brake"
	if notice and island.game.hud.timer<=0.:
		bulletin(notice,Vector2(m.x,rail_inset.y+116),1.,t.water<10. or absf(t.roll)>.124)
	var origin:=Vector2(rail_inset.x,base.y)
	train_panel(t,origin+Vector2(0,15))
	if reveal>0.:
		train_guide(base,origin.x+CLUSTER_WIDTH)
	elif t.regulator==0. and t.lever!=0 and absf(t.speed)<.2:
		prompt("Wheel","Open throttle",base-Vector2(83,0),BONE,175.)
	elif t.controls>0. or t.cab:
		prompt(prefs.glyph(2),"All controls",base-Vector2(65,0),BONE,165.)

func train_guide(base:Vector2,left:float):
	# At large UI scales keep the key list clear of both instruments.
	var at:=Vector2(maxf(base.x,left+289.),base.y-83.)
	var keys:=["1","2","3","Space","Wheel","R","T","X","E","Shift","C","Alt+wheel","F","V","H","G"]
	var names:=["Reverse","Neutral","Forward","Brake","Throttle","Boost","Coal","Fire doors","Walk / window","Controls","View","Zoom","Leave at rest","Refill","Whistle","Bell"]
	ink_block(at,Vector2(563,150))
	on_paper=true
	for i in keys.size():
		var point:=at+Vector2(-269+134*(i%4),-49+32*(i/4))
		var key_size:=62 if i==11 else 40
		text(keys[i],point+Vector2(key_size*.5,5),15,GOLD,true,false,key_size)
		text(names[i],point+Vector2(key_size+5,6),22,BONE,false,true,127.-key_size)
	on_paper=false

# Both vehicle sheets use the same layout in art/instruments.py. Only the
# couplings rotate. Lettering on all four satellite dials remains upright.
func instrument_cluster(sheet:Texture2D,foot:Vector2)->Vector2:
	var compact:bool=prefs.choices[0]==2 and reveal<=0.
	var center:=foot+Vector2(83,-84 if compact else -150)
	var scale:=sheet.get_size()/SHEET_SIZE
	if not compact:
		for i in AUX_OFFSETS.size():
			var offset:Vector2=AUX_OFFSETS[i]
			var axis:=offset.normalized()
			var mount:=center+axis*85.
			var corners:=PackedVector2Array()
			var uv:=PackedVector2Array()
			for point in [Vector2(-14,-9),Vector2(14,-9),Vector2(14,9),Vector2(-14,9)]:
				corners.append(mount+axis*point.x+axis.orthogonal()*point.y)
				uv.append((Vector2(82,183)+point)/SHEET_SIZE)
			h.draw_polygon(corners,PackedColorArray([Color.WHITE]),uv,sheet)
			var face:=Vector2(210+86*(i%2),45+89*(i/2))
			h.draw_texture_rect_region(sheet,Rect2(center+offset-Vector2(43,43),Vector2(86,86)),
				Rect2((face-Vector2(43,43))*scale,Vector2(86,86)*scale))
	h.draw_texture_rect_region(sheet,Rect2(center-Vector2(82,82),Vector2(164,164)),
		Rect2(Vector2(0,7)*scale,Vector2(164,164)*scale))
	return center

func train_panel(t,foot:Vector2):
	var center:=instrument_cluster(DIAL,foot)
	speedometer(center,t)
	if prefs.choices[0]==2 and reveal<=0.:return
	resource_gauge(center+AUX_OFFSETS[0],t.pressure/160.,"%d psi"%roundi(t.pressure),t.pressure<40.)
	resource_gauge(center+AUX_OFFSETS[1],t.water*.01,"%d%%"%ceili(t.water),t.water<10.)
	resource_gauge(center+AUX_OFFSETS[2],t.heat,"%d%%"%roundi(t.heat*100.),false)
	resource_gauge(center+AUX_OFFSETS[3],float(t.coal)/t.COAL_CAPACITY,str(t.coal),t.coal==0)

func truck_panel(game,foot:Vector2):
	var center:=instrument_cluster(TRUCK_DIAL,foot)
	var gear:="4L" if game.low_range>.5 else "4H"
	var travel:="R" if game.speed<-.1 else ("D" if game.speed>.1 else "N")
	h.draw_string(narrow,center+Vector2(-18,40),gear,HORIZONTAL_ALIGNMENT_CENTER,36.,15,BONE)
	imprint(travel,center+Vector2(0,56),13,ETCH,16.)
	gauge_hand(center,dial_angle(game.speed,100./3.6),61.,ETCH)
	if prefs.choices[0]==2 and reveal<=0.:return
	# Wheel angular speed and steering lock follow the actual tyre animation.
	var rpm:float=absf(game.speed)*60./(TAU*game.Wagon.RADIUS)
	var steer:=rad_to_deg(game.steer*game.Wagon.STEER_LOCK)
	var pitch_deg:=rad_to_deg(game.car.rotation.x)
	var roll_deg:=-rad_to_deg(game.car.rotation.z)
	resource_gauge(center+AUX_OFFSETS[0],rpm/600.,"%d rpm"%roundi(rpm),false)
	resource_gauge(center+AUX_OFFSETS[1],.5+.5*game.steer,angle_reading(steer,"L","R"),false)
	resource_gauge(center+AUX_OFFSETS[2],.5+pitch_deg/180.,angle_reading(pitch_deg,"−","+"),false)
	resource_gauge(center+AUX_OFFSETS[3],.5+roll_deg/180.,angle_reading(roll_deg,"L","R"),false)

func angle_reading(degrees:float,negative:String,positive:String)->String:
	var value:=roundi(degrees)
	if value==0:return "0°"
	return "%s%d°"%[negative if value<0 else positive,absi(value)]

# Angles match the printed endpoints. Always use ground speed, even in reverse.
func dial_angle(speed:float,limit:float)->float:
	return deg_to_rad(125.+290.*clampf(absf(speed)/limit,0.,1.))

func resource_angle(fraction:float)->float:
	return deg_to_rad(161.+218.*clampf(fraction,0.,1.))

func gauge_hand(at:Vector2,angle:float,length:float,tone:Color):
	var axis:=Vector2.from_angle(angle)
	var big:=length>40.
	var pin:=4.4 if big else 2.9
	var tip:=at+axis*length
	var tail:=at-axis*(9.5 if big else 6.5)
	var side:=axis.orthogonal()
	var shade:=Vector2(.6,1.) if big else Vector2(.4,.6)
	h.draw_line(tail+shade,tip+shade,Color(0,0,0,.26),1.7,true)
	h.draw_line(at,tip-axis*13. if big else tip,tone,1.,true)
	h.draw_line(at,tail,tone,2.4 if big else 1.6,true)
	h.draw_circle(tail,pin*.72,tone,true,-1.,true)
	if big:
		# A pierced index meets the track beyond the row of numerals.
		h.draw_line(tip-axis*3.,tip,tone,1.,true)
		var eye:=at+axis*53.
		h.draw_polyline(PackedVector2Array([eye-axis*5.,eye+side*1.9,eye+axis*5.,eye-side*1.9,eye-axis*5.]),tone,1.2,true)
	h.draw_circle(at,pin,ETCH,true,-1.,true)
	h.draw_circle(at,pin*.73,Color("ac8554"),true,-1.,true)
	h.draw_circle(at-Vector2.ONE*.5,pin*.44,Color("dec593"),true,-1.,true)
	h.draw_line(at-side*pin*.46,at+side*pin*.46,ETCH,.8,true)

func resource_gauge(at:Vector2,fill:float,value:String,warning:bool):
	var tone:=OXIDE if warning else ETCH
	# Keep the live figures inside the fixed space below the printed name.
	var size_px:=mini(15,roundi(13.*prefs.type_size))
	h.draw_string(narrow,at+Vector2(-19,26),value,HORIZONTAL_ALIGNMENT_CENTER,38.,size_px,tone)
	gauge_hand(at-Vector2(0,2),resource_angle(fill),29.,tone)

func speedometer(at:Vector2,t):
	var status:="Boost" if t.turbo else ""
	if t.braking or t.handbrake:status="Brake"
	elif t.slip>.08:status="Slip"
	var direction:=at+Vector2(0,52)
	if status:
		h.draw_string(script_face,at+Vector2(-25,56),status,HORIZONTAL_ALIGNMENT_CENTER,36.,16,OXIDE)
		direction.x+=18.
	var reading:="%3d%%"%roundi(t.regulator*100.)
	for i in 4:
		h.draw_string(narrow,at+Vector2(-16+i*8,39),reading[i],HORIZONTAL_ALIGNMENT_CENTER,8.,13 if i<3 else 10,BONE)
	if t.lever==0:imprint("N",direction+Vector2(0,4),12,ETCH,14.)
	else:
		var side:=Vector2(t.lever,0)
		var head:=direction+side*2.
		h.draw_line(direction-side*6.,head,ETCH,1.3,true)
		h.draw_colored_polygon(PackedVector2Array([head+Vector2(0,2.7),head-Vector2(0,2.7),head+side*5.]),ETCH)
	gauge_hand(at,dial_angle(t.speed,t.TOP_SPEED),61.,ETCH)
