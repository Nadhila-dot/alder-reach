extends Node3D

const Kit=preload("res://scripts/fabrication.gd")
const TITLE_FONT=preload("res://fonts/JimNightshade-Regular.ttf")
const PLACES=["The fork","Lakeside bend","West rail","East rail"]
const SITES=[Vector2(-58.8,70.),Vector2(-58.,-23.),Vector2(6.3,-116.38),Vector2(37.5,-116.38)]
const TITLES=["A damp envelope","A page of field notes","Scratched into the rail","The relief ledger"]
const NOTES=[
	"If I’m late, follow my lamps along the lake to North Crossing. If you hear me calling from the bridge, keep going. I lost my voice last winter.\n\n— Mara Vale, night keeper",
	"I stopped. The footsteps kept going. When I turned around, I saw my coat walking down the road to the bridge.\n\nI was still wearing it.",
	"It waits by the last lamp. It can wear your coat, but it needs a name to let me go.\n\nWhatever you do, leave the ledger blank.",
	"The book is already open. The ink is wet.\n\nKeeper relieved     Mara Vale\nKeeper on duty     %s\n\nAcross the bridge a woman takes off her coat and walks home."
]

var game
var lamp:=Node3D.new()
var glow:=OmniLight3D.new()
var page:=-1
var save_failed:=false

func setup(world):
	game=world
	game.clues=clampi(game.clues,0,SITES.size())
	add_child(lamp)
	var kit:=Kit.new()
	var iron:=kit.paint("3b3026",.47,.55)
	var glass:=kit.paint("ffad42",.28,.08,4.5)
	var wood:=kit.paint("75503a")
	kit.cylinder(wood,Vector3(0,.63,0),.067,1.28)
	kit.cylinder(iron,Vector3(0,1.26,0),.178,.065)
	kit.cylinder(glass,Vector3(0,1.46,0),.112,.34)
	kit.cylinder(iron,Vector3(0,1.65,0),.164,.056)
	for i in 4:
		var a:=TAU*i/4.
		kit.cylinder(iron,Vector3(.12*cos(a),1.46,.12*sin(a)),.012,.38)
	kit.ring(iron,Vector3(0,1.72,0),.08,.009,Vector3(PI/2.,0,0))
	kit.finish(lamp,"Survey lamp")
	lamp.add_child(glow)
	glow.position.y=1.47
	glow.light_color=Color("ffab44")
	glow.omni_range=5.6
	_place()

func has_target()->bool:
	return game.clues<SITES.size()

func target()->Vector2:
	return SITES[game.clues]

func _place():
	lamp.visible=has_target()
	if lamp.visible:lamp.position=game.land.at(target())

func flicker(clock:float):
	glow.light_energy=3.2+.2*sin(clock*5.6)+.13*sin(clock*13.7)

func open(reopen:bool)->bool:
	game.hud.visible=true
	if reopen:
		if game.clues==0:
			game.hud.notice("Follow the gold marker to the first lamp")
			return false
	else:
		if not has_target():return false
		var actor:Vector2=game.here if game.driving else game.walker
		if actor.distance_to(target())>5.5 or absf(game.speed)>.7:return false
		game.clues+=1
		_place()
		if game.session:save_failed=not game.session.checkpoint(game)
	page=game.clues-1
	game.hud.large=false
	return true

func handle_key(key:Key):
	match key:
		KEY_ESCAPE,KEY_J,KEY_E:
			page=-1
			if save_failed:game.hud.notice("Save failed")
		KEY_LEFT,KEY_A:page=maxi(0,page-1)
		KEY_RIGHT,KEY_D:page=mini(game.clues-1,page+1)

func draw_hud(hud,actor:Vector2):
	var middle:Vector2=hud.size*.5
	if page>=0:
		hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color(.012,.024,.034,.72))
		var width:=minf(634.,hud.size.x-60.)
		var pos:=middle-Vector2(width*.5,211.)
		hud.draw_rect(Rect2(pos,Vector2(width,422)),Color("101e22f7"))
		var start:=pos+Vector2(42.,0.)
		hud.draw_line(start+Vector2(0.,42.),start+Vector2(42.,42.),hud.GOLD,2.)
		hud.label("THE NIGHT KEEPER     /     %02d     %s"%[page+1,PLACES[page].to_upper()],start+Vector2(58.,47.),14,hud.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
		hud.draw_string(TITLE_FONT,start+Vector2(0.,114.),TITLES[page],HORIZONTAL_ALIGNMENT_LEFT,-1.,55,hud.PAPER)
		var body:String=NOTES[page]
		if page==NOTES.size()-1:
			body=body%(game.session.player_name if game.session else "Driver")
		hud.draw_multiline_string(hud.font,start+Vector2(0.,157.),body,HORIZONTAL_ALIGNMENT_LEFT,width-84.,20,-1,hud.PAPER)
		hud.draw_line(start+Vector2(0,353),start+Vector2(width-84.,353.),Color("766446"),1.)
		hud.label("A / D    Pages    ·    %d / %d"%[1+page,game.clues],start+Vector2(0.,391.),16,hud.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
		hud.label("E    Close",pos+Vector2(width-42.,391.),16,hud.GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
		return
	if hud.large:return
	var detail:="Shift complete     ·     J   Journal"
	if has_target():
		var distance:=actor.distance_to(target())
		detail="%s    ·    %d m    ·    J   Journal"%[PLACES[game.clues],ceili(distance)]
		if distance<=5.5:
			detail="Space   Brake to inspect" if absf(game.speed)>.7 else "E   Inspect the lamp"
	hud.label("THE NIGHT KEEPER    %d / 4"%game.clues,Vector2(38,44),15,hud.GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	hud.label(detail,Vector2(38,72),18,hud.PAPER,HORIZONTAL_ALIGNMENT_LEFT)
