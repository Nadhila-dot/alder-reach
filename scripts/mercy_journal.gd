extends RefCounted
const GOLD=Color("e6b976")
const MINT=Color("91d6cb")
const BLOOD=Color("ed8976")
const PAPER=Color("ece6d6")
const INK=Color(.035,.054,.059,.9)
const LEFT=HORIZONTAL_ALIGNMENT_LEFT
const RIGHT=HORIZONTAL_ALIGNMENT_RIGHT

static func goal(s)->String:
	if s.departing:return "Carry the register through the front door"
	if s.ending:return s.ENDINGS[s.ending]
	if s.carrying:return "Lead Mara to your cot in the spirit ward"
	if s.spirit:
		if s.zone==s.Floor.UNKEPT:return "Find the west wing door"
		if not s.nell:return "Check the nurse’s camera on the left"
		if not s.kit:return "Read the brass token on the right"
		return "Play the original at the dinner table"
	if not s.indoor:
		if not s.island.wrecked:return "Salvage the box by the wreck"
		if s.life.actor().y>145.:
			if s.island.bow and s.island.hunt_step<s.island.trails.size():return "Check the blue tracks on the path north"
			return "Head north to the truck    ·    C   Field kit"
		if not s.ledger:return "Read the chapel ledger west of the lake"
		return "Find Mercy House on the west shore"
	if not s.tape:return "Play the cassette at the table"
	if s.zone==s.Floor.KITCHEN:
		if not s.camera_found:return "Examine the camera on the left"
		if not s.transcript:return "Check the transcript on the right"
		if s.full_rite:return "Return to the register"
		if not s.ledger:return "Find the chapel outside for the ferry roll"
		return "Take the far door upstairs"
	if not s.confession:return "Listen beside Mara’s bed on the left"
	if s.rescued:return "Carry the register downstairs"
	return "Use the traveler’s cot on the right"

static func notes(s):
	var tasks:=[
		[s.ledger,"Chapel   /   Read the passenger roll","Kit Venn   ·   Brass swallow   ·   Lost at sea"],
		[s.tape,"Kitchen   /   Play the tape","Two places set. Only one of us made it inside."],
		[s.camera_found,"Kitchen   /   Inspect the camera","Nell Vale   ·   Night nurse   ·   Red thread"],
		[s.transcript,"Kitchen   /   Read the carbon copy","Tape ends at “ask who they are.” No Robin on the list."],
		[s.confession,"Infirmary   /   Listen at Mara’s bed","Mara wants to pass on the keeper’s mark."],
		[s.prepared,"Infirmary   /   Prepare the other cot","Infirmary holds. Use the cot again to project."],
		[s.nell and s.kit,"West wing   /   Histories restored    %d of 2"%(int(s.nell)+int(s.kit)),"Nell woke. Kit is at rest."],
		[s.record,"West wing   /   Play the original cylinder","The Relative forged the invitation."],
		[s.rescued,"West wing   /   Lead Mara from the table to your cot","Mara is awake."],
		[s.mark,"Kitchen   /   Decide whether to take the mark","The register recognizes your hand."]
	]
	var body:=[]
	for row in tasks:
		body.append(("✓     "+row[2]) if row[0] else ("·      "+row[1]))
	body.append("")
	body.append("T   Share with Mara     /     X   Emergency recall     /     E   Interact")
	s._card("notes","Case notes",body)

static func draw(s,hud):
	if hud.large or s.life.dead:return
	var size:Vector2=hud.size
	var middle:=size*.5
	if s.panel!="":
		_panel(s,hud,middle)
		return
	var top:=Vector2(size.x-26,24)
	var ink:=Rect2(top-Vector2(434,0),Vector2(434,104))
	hud.draw_rect(ink,INK)
	hud.draw_rect(Rect2(ink.position,Vector2(434,2)),MINT if s.spirit else GOLD)
	var x:float=ink.position.x+17.
	hud.label(s.NAMES[s.zone].to_upper(),Vector2(x,52),15,MINT if s.spirit else GOLD,LEFT)
	hud.label(goal(s),Vector2(x,81),17,PAPER,LEFT)
	var hint:="E  Interact      C  Craft      J  Notes      M  Map"
	if s.indoor:hint="E  Interact      C  Craft      J  Notes      B  Eat"
	if s.spirit:hint="T  Share with Mara     X  Recall     J  Notes"
	hud.label(hint,Vector2(x,111),15,Color("bdc5ba"),LEFT)
	var target:String=s.prompt()
	if target!="":
		var verb:="F    Get out" if s.game.driving else "E    "+target
		hud.draw_rect(Rect2(middle.x-195,size.y-201,390,42),INK)
		hud.label(verb,Vector2(middle.x,size.y-173),18,GOLD)
	if s.indoor:
		hud.draw_circle(middle,2.,PAPER)
		if s.sheltered:hud.label("WARD   /   Sheltered",Vector2(44,215),16,MINT,LEFT)
	if s.spirit:
		var state:="Steady breathing"
		if s.possession>.26:state="A second pulse"
		if s.possession>=.58:state="Your body is moving"
		if s.possession>=.82:state="Recall now"
		var tint:=BLOOD if s.possession>=.58 else MINT
		hud.draw_rect(Rect2(middle.x-206,24,412,92),INK)
		hud.label(state,Vector2(middle.x-190,52),17,tint,LEFT)
		hud.label("%d%%"%roundi(s.possession*100.),Vector2(middle.x+190,52),17,tint,RIGHT)
		hud.draw_rect(Rect2(middle.x-190,64,380,5),Color("39484c"))
		hud.draw_rect(Rect2(middle.x-190,64,380*s.possession,5),tint)
		hud.label(("Ward active" if s.warded else "Exposed")+"    /    Memories shared   %d"%s.shares,Vector2(middle.x,97),15,PAPER)
		if s.hold>0.:hud.label("Mara is signing   ·   %.1f"%s.hold,middle+Vector2(0,56),21,GOLD)
		if s.startle>0.:
			hud.draw_rect(Rect2(Vector2.ZERO,size),Color(.21,.014,.008,.23*s.startle))
			hud.label("A second breath, right beside your ear.",middle+Vector2(0,-88),23,PAPER)

static func _panel(s,hud,c:Vector2):
	var height:float=182.+s.lines.size()*30.+s.options.size()*45.
	var box:=Rect2(c-Vector2(479,height*.5),Vector2(958,height))
	hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color(.006,.012,.016,.65))
	hud.draw_rect(box,Color("101b1e"),true)
	hud.draw_rect(box,Color("74634b"),false,1.)
	hud.draw_rect(Rect2(box.position,Vector2(4,height)),GOLD)
	var p:=box.position+Vector2(43,38)
	hud.label("M E R C Y   H O U S E      /      B E L L W E T H E R",p,14,GOLD,LEFT)
	hud.label("S O L O",p+Vector2(865,0),14,MINT,RIGHT)
	hud.label(s.title,p+Vector2(0,50),34,PAPER,LEFT)
	p.y+=92
	for line in s.lines:
		var px:=19
		while px>14 and hud.font.get_string_size(line,LEFT,-1,px).x>863.:px-=1
		hud.label(line,p,px,MINT if line.begins_with("✓") else PAPER,LEFT)
		p.y+=30.
	p.y+=8.
	for i in s.options.size():
		hud.draw_rect(Rect2(p-Vector2(0,25),Vector2(870,36)),Color("203133"))
		hud.label(str(i+1),p+Vector2(14,0),18,GOLD,LEFT)
		hud.label(s.options[i],p+Vector2(52,0),18,PAPER,LEFT)
		p.y+=45
	var foot:="E    Continue" if s.options.is_empty() else "1 – %d    Choose       /       Esc    Back"%s.options.size()
	hud.label(foot,box.end-Vector2(42,21),15,GOLD,RIGHT)
