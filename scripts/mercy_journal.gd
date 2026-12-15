extends RefCounted
const GOLD=Color("e6b976")
const MINT=Color("91d6cb")
const BLOOD=Color("ed8976")
const PAPER=Color("ece6d6")
const INK=Color(.035,.054,.059,.9)
const LEFT=HORIZONTAL_ALIGNMENT_LEFT
const RIGHT=HORIZONTAL_ALIGNMENT_RIGHT

const Book=preload("res://scripts/casebook.gd")
const Mission=preload("res://scripts/mission.gd")

static func notes(s):
	var next:=Mission.current(s)
	var tasks:=[
		[s.ledger,"Chapel   /   Read the ferry ledger","Chapel   /   Kit Venn, brass swallow, lost at sea"],
		[s.tape,"Kitchen   /   Play the dinner table cassette","Kitchen   /   Two places set for one survivor"],
		[s.camera_found,"Kitchen   /   Inspect the mourning camera","Camera   /   N. Vale, night nurse, red thread"],
		[s.transcript,"Kitchen   /   Check the signed transcript","Transcript   /   Only “ask who they are” is genuine. No Robin on the list."],
		[s.confession,"Real infirmary   /   Hear Mara’s confession at M. VENN","Mara’s confession   /   She wants someone to take her place."],
		[s.prepared,"Real infirmary   /   Prepare the TRAVELER cot","Shelter ready   /   Use the cot again to enter the Unkept."],
		[s.nell,"West Wing   /   Match the nurse to her camera","Nell Vale   /   Restored to her body"],
		[s.kit,"West Wing   /   Match the ferry token to its owner","Kit Venn   /   Laid to rest"],
		[s.record,"West Wing   /   Listen to the recording on the table","Original recording   /   One voice answered every family."],
		[s.rescued,"West Wing   /   Lead Mara from the table back to the TRAVELER cot","Mara is awake."],
		[s.mark,"Kitchen   /   Decide whether to take the keeper’s mark","The register recognizes your hand."]
	]
	var body:=[next.task,next.tip,""]
	if s.vigils.enabled and not s.ending:
		body[2]="%d / 13   Vigils     ·     N   Archive     ·     U   Rest beside a stocked fire"%s.vigils.chapter
	if not s.ending:
		for row in tasks:body.append(("✓     "+row[2]) if row[0] else ("·      "+row[1]))
	else:
		body.append("Your decision is saved. The story has ended for this slot.")
	body.append("")
	body.append("P   Replay the opening story     /     J   Close journal"+("     /     V   Ferry negatives" if s.camera_found else ""))
	s._card("notes","Mission journal",body)

static func _marker(hud,p:Vector2,color:Color):
	var points:=PackedVector2Array([p+Vector2.UP*10,p+Vector2.RIGHT*8,p+Vector2.DOWN*10,p+Vector2.LEFT*8,p+Vector2.UP*10])
	hud.draw_polyline(points,INK,6.,true)
	hud.draw_polyline(points,color,2.5,true)
	hud.draw_circle(p,2.,color)

static func map_target(s,hud,center:Vector2,focus:Vector2,scale_map:float,radius:float):
	var next:=Mission.current(s)
	if next.point==Vector2.INF:return
	var offset:Vector2=(next.point-focus)*scale_map
	var pos:=center+offset.limit_length(radius-13.)
	hud.draw_arc(pos,11.,0.,TAU,28,INK,5.,true)
	hud.draw_arc(pos,11.,0.,TAU,28,GOLD,2.5,true)
	if hud.large:
		var at:=center-Vector2(radius+33.,50.)
		hud.label("CURRENT MISSION",at,15,GOLD,RIGHT)
		hud.label(next.task,at+Vector2(0,30),17,PAPER,RIGHT)
		hud.label("%d m away"%ceili(s.life.actor().distance_to(next.point)),at+Vector2(0,57),15,PAPER,RIGHT)

static func waypoint(s,hud,next:Dictionary,tint:Color):
	var target:Vector3
	var near:=false
	if s.indoor:
		if next.spot<0:return
		var point:Vector2=s.SITES[next.spot]
		target=s.Rooms.ORIGIN+Vector3(point.x,1.87 if next.spot<2 else 1.25,point.y)
		near=s._spot()==next.spot
	else:
		if next.point==Vector2.INF:return
		target=s.game.land.at(next.point)+Vector3.UP*1.65
		near=s.life.actor().distance_to(next.point)<2.4
	if near:return
	var cam:Camera3D=s.game.camera
	var bounds:=Rect2(40,204,hud.size.x-80,hud.size.y-435)
	var behind:=cam.is_position_behind(target)
	var screen:Vector2=hud.size*.5 if behind else cam.unproject_position(target)
	var delta:=target-cam.global_position
	if behind or screen.x<bounds.position.x or screen.x>bounds.end.x:
		var side:=1. if delta.dot(cam.global_basis.x)>0. else -1.
		screen=Vector2(hud.size.x*.5+side*bounds.size.x*.5,hud.size.y*.5)
		var arrow:=PackedVector2Array([screen+Vector2(side*14,-7),screen+Vector2(side*21,0),screen+Vector2(side*14,7)])
		hud.draw_polyline(arrow,INK,6.,true)
		hud.draw_polyline(arrow,tint,3.,true)
	screen=screen.clamp(bounds.position,bounds.end)
	_marker(hud,screen,tint)
	if not s.indoor:hud.label("%d m"%ceili(s.life.actor().distance_to(next.point)),screen+Vector2(0,29),15,PAPER)

static func draw(s,hud):
	if hud.large or s.life.dead or s.panel=="prologue":return
	var size:Vector2=hud.size
	var middle:=size*.5
	if s.panel!="":
		_panel(s,hud,middle)
		return
	var next:=Mission.current(s)
	var tint:=MINT if s.spirit else GOLD
	var ink:=Rect2(size.x-506,24,480,148)
	hud.draw_rect(ink,INK)
	hud.draw_rect(Rect2(ink.position,Vector2(480,2)),tint)
	if s.vigils.active:Book.bell(hud,ink.position+Vector2(449,36),tint)
	var x:float=ink.position.x+17.
	var phase_size:=15
	while phase_size>11 and hud.font.get_string_size(next.phase,LEFT,-1,phase_size).x>(289. if s.spirit else 407.):phase_size-=1
	hud.label(next.phase,Vector2(x,52),phase_size,tint,LEFT)
	if s.spirit:hud.label("NAMES   %d / 2"%(int(s.nell)+int(s.kit)),Vector2(size.x-44,52),15,PAPER,RIGHT)
	hud.label(s.NAMES[s.zone],Vector2(x,78),16,Color("b5c4bf"),LEFT)
	var font_size:=20
	while font_size>14 and hud.font.get_string_size(next.task,LEFT,-1,font_size).x>445.:font_size-=1
	hud.label(next.task,Vector2(x,112),font_size,PAPER,LEFT)
	var hint:="J   Mission journal    M   Map    C   Craft    P   Story"
	if s.camera_found:hint="J   Journal    M   Map    C   Craft    V   Camera"
	if s.indoor:hint="J   Mission journal      C   Craft      B   Eat"
	if s.spirit:hint="J   Journal      T   Share      X   Recall"
	if s.carrying:hint="E   Rescue at cot      T   Share      X   Leave Mara"
	if s.vigils.active and not s.indoor:hint="J   Next step    N   Archive    M   Map    U   Rest"
	if s.game.driving:hint="Stop and press F to get out     /     M   Map     J   Journal"
	hud.label(hint,Vector2(x,146),15,Color("bdc5ba"),LEFT)
	waypoint(s,hud,next,tint)
	var target:String=s.prompt()
	if target!="" and s.hold<=0.:
		var verb:="F    Get out" if s.game.driving else "E    "+target
		hud.draw_rect(Rect2(middle.x-240,size.y-201,480,42),INK)
		hud.label(verb,Vector2(middle.x,size.y-173),18,GOLD)
	if s.indoor:
		hud.draw_circle(middle,2.,PAPER)
		if s.sheltered:hud.label("WARD   /   Sheltered",Vector2(44,215),16,MINT,LEFT)
	if s.spirit:
		var state:="Steady breathing"
		if s.possession>.26:state="A second pulse"
		if s.possession>=.58:state="Your body is moving"
		if s.possession>=.82:state="T   Share now" if s.carrying else "X   Recall now"
		var gauge:=BLOOD if s.possession>=.58 else MINT
		hud.draw_rect(Rect2(middle.x-206,24,412,92),INK)
		hud.label(state,Vector2(middle.x-190,52),17,gauge,LEFT)
		hud.label("%d%%"%roundi(s.possession*100.),Vector2(middle.x+190,52),17,gauge,RIGHT)
		hud.draw_rect(Rect2(middle.x-190,64,380,5),Color("39484c"))
		hud.draw_rect(Rect2(middle.x-190,64,380*s.possession,5),gauge)
		hud.label(("Ward active" if s.warded else "Exposed")+"    /    Memories shared   %d"%s.shares,Vector2(middle.x,97),15,PAPER)
		if s.hold>0.:hud.label("Mara is signing   ·   %.1f"%s.hold,middle+Vector2(0,56),21,GOLD)
		if s.startle>0.:
			hud.draw_rect(Rect2(Vector2.ZERO,size),Color(.21,.014,.008,.23*s.startle))
			hud.label("A second breath, right beside your ear.",middle+Vector2(0,-88),23,PAPER)

static func _panel(s,hud,c:Vector2):
	var show_next:bool=s.panel in ["ledger","tape","paper","photo","confession","ward","anchor","original","awake","depart","extract"]
	var height:float=182.+(54. if show_next else 0.)+s.lines.size()*30.+s.options.size()*45.
	var box:=Rect2(c-Vector2(479,height*.5),Vector2(958,height))
	Book.page(s,hud,box)
	var p:=box.position+Vector2(43,137)
	for line in s.lines:
		var px:=19
		while px>14 and hud.font.get_string_size(line,LEFT,-1,px).x>863.:px-=1
		var color:=MINT if line.begins_with("✓") else PAPER
		if s.panel in ["notes","archive"] and line==s.lines[0]:color=GOLD
		hud.label(line,p,px,color,LEFT)
		p.y+=30.
	p.y+=8.
	for i in s.options.size():
		hud.draw_rect(Rect2(p-Vector2(0,25),Vector2(870,36)),Color("1c3032"))
		hud.draw_rect(Rect2(p-Vector2(0,25),Vector2(43,36)),Color("483725"))
		hud.label(str(i+1),p+Vector2(14,0),18,GOLD,LEFT)
		hud.label(s.options[i],p+Vector2(52,0),18,PAPER,LEFT)
		p.y+=45
	if show_next:
		var next:=Mission.current(s)
		hud.draw_rect(Rect2(p-Vector2(0,23),Vector2(870,41)),Color("203133"))
		hud.label("NEXT     /     "+next.task,p+Vector2(14,4),18,GOLD,LEFT)
	var foot:="E    Close" if s.options.is_empty() else "1 – %d    Choose       /       Esc    Back"%s.options.size()
	if s.panel=="archive":foot="A    Previous page     /     D    Next page     /     J    Close"
	if show_next:foot="E    Close this page, then follow the next step"
	if s.panel=="arrival":foot="E    Start exploring"
	hud.label(foot,box.end-Vector2(42,21),15,GOLD,RIGHT)
