extends RefCounted
# Thirteen independent nights interleaved with the original investigation.
# No transient camera, chase or puzzle state is written to disk.
const Chapters=preload("res://scripts/vigil_chapters.gd")
const LIST=Chapters.CHAPTERS
const Echo=preload("res://scripts/echo.gd")
const Box=preload("res://scripts/memorial.gd")
const TITLES={"Trailhead":"Trailhead","HighPines":"High Pines","Ridge":"Ridge","SouthBay":"South Bay",
	"EastBank":"East Bank","Shore":"the wreck","Chapel":"the chapel","House":"Mercy House",
	"Crossing":"North Crossing","Gate":"Toll Gate","Grove":"Hollow Grove","Belfry":"Last Bell",
	"Supply02":"the trail crate","Supply11":"the shore crate","Supply04":"the grove crate","Hart":"the hart"}
const SITES={"Grove":"HollowGrove","Gate":"TollGate","Belfry":"LastBell"}
var enabled:=false
var chapter:=0
var step:=0
var last_night:=0
var witness:Echo
var box:Box
var facing:=false
var held:=0.
var page:=0
var glimpse:=0.
var hunt_finished:=false
var s
var relic:Node3D
var tether:MeshInstance3D
var anchor:=Vector2.INF
var current:Array:
	get:return LIST[chapter][1][step] if chapter<LIST.size() else []
var final_stop:bool:
	get:return chapter<LIST.size() and step==LIST[chapter][1].size()-1
var complete:bool:
	get:return chapter>=LIST.size()
var active:bool:
	get:
		if not enabled or complete or s.ending or s.departing:return false
		if not (s.ledger and s.tape and s.camera_found and s.transcript):return false
		if chapter<4:return true
		if chapter<9:return s.confession and s.prepared
		return s.rescued
var carrying_thread:bool:
	get:return active and current[1]=="deliver"

func setup(story,data:Dictionary,fresh:bool):
	s=story
	enabled=data.get("enabled",false)==true
	if fresh:enabled=story.game.session.save.get_value("trip","long_return",false)
	chapter=clampi(data.get("chapter",0),0,LIST.size())
	if not complete:step=clampi(data.get("step",0),0,LIST[chapter][1].size()-1)
	last_night=maxi(0,data.get("last_night",0))
	hunt_finished=data.get("hart",false)==true
	witness=Echo.new()
	s.add_child(witness)
	witness.build(true)
	witness.hide()
	if enabled:
		var props=preload("res://scripts/procession.gd")
		relic=Node3D.new()
		s.add_child(relic)
		props.mount(relic,"Recorder",Vector3.ZERO,.17)
		props.mount(relic,"Peal",Vector3(.03,.42,-.014)).scale=Vector3.ONE*.76
		var light:=OmniLight3D.new()
		relic.add_child(light)
		light.position=Vector3(0,.31,.17)
		light.light_color=Color("ef9338")
		light.omni_range=1.92
		light.light_energy=1.5
		relic.hide()
		var parts=preload("res://scripts/fabrication.gd").new()
		parts.box(parts.paint("c73320",.8,0.,1.06),Vector3(0,0,-.5),Vector3(.014,.014,1.))
		tether=parts.finish(s,"Ferry cord")
		tether.hide()

func snapshot()->Dictionary:
	return {"enabled":enabled,"chapter":chapter,"step":step,"last_night":last_night,"hart":hunt_finished}

func destination()->Vector2:
	var name:String=current[0]
	if current[1].begins_with("plate"):
		var p:Vector3=s.negatives.sites[int(current[1].right(1))].global_position
		return Vector2(p.x,p.z)
	match name:
		"Shore":return s.island.SHORE
		"House":return s.island.house
		"Chapel":return s.island.chapel
		"Crossing":
			var crossing:Vector3=s.game.haunting.missing.global_position
			return Vector2(crossing.x,crossing.z)
		"Hart":
			if not s.island.bow and s.island.glass<2:
				var nearest:=INF
				var point:=Vector2.INF
				for drop in s.life.drops:
					if not drop.searched and s.life.actor().distance_to(drop.center)<nearest:
						point=drop.center
						nearest=s.life.actor().distance_to(point)
				if point!=Vector2.INF:return point
			return s.island.next_track() if s.island.next_track()!=Vector2.INF else s.island.SHORE
	if name in SITES:return s.game.get_node("Haunts/"+SITES[name]).center
	return s.game.get_node("Survival/"+name).center

func action()->String:
	var name:String=TITLES[current[0]]
	var verb:String=current[1]
	if facing:return "Watch the face" if verb=="stare" else "Look away from the face"
	if final_stop:
		if last_night==s.life.day:return "Next dusk   /   "+name
		if not s.life.night:return "Z   Call dusk at "+name
		return "Z   Begin at "+name
	if verb.begins_with("plate"):return "V   Photograph "+name
	match verb:
		"fuel":return "E   Stack a log at "+name
		"pantry":return "G   Store food at "+name
		"thread":return "Z   Take cord at "+name
		"deliver":return "Z   Walk to "+name
		"hunt":
			if not s.island.bow:return "C   Bind the Echo Bow" if s.island.glass>=2 else "E   Find glass in crates"
			return "E   Track the white hart"
	return "Z   Search "+name

func tip()->String:
	if facing:return "Keep still within 8 m. Fill the circle. Z cancels the encounter."
	if final_stop:
		if last_night==s.life.day:return "One vigil per night. U by a stocked fire sleeps until dawn. Or keep exploring."
		if not s.life.night:return "Finish by night. Z near the mark offers a shortcut to dusk for one ration."
		return "Go on foot. Press Z within 5 m to begin. Each completed vigil is saved."
	match current[1]:
		"fuel":return "Take wood from a mint square on M. E beside the marked camp stacks a log."
		"pantry":return "G puts one ration into the marked camp pantry. Search crates with E for food."
		"hunt":return "C then 1 binds the bow. Press E at each blue track and at the hart."
		"deliver":return "Stay on foot until you press Z at the mark. The truck will break the cord."
		"thread":return "Z at the mark starts a walk with the cord. Bring food and wood first."
	if current[1].begins_with("plate"):return "V outdoors. Stand still 2–12 m away and centre the shrine mask until the circle fills."
	return "Approach the gold diamond on foot. Press Z to examine the evidence."

func goal()->Dictionary:
	var phase:="VIGIL %02d / 13    %s"%[chapter+1,LIST[chapter][0].to_upper()]
	if s.indoor:
		if s.zone==1:return s.Mission.step(phase,"E   Leave by the front door","The next clue is outside. M shows your destination. N opens the vigil archive.",0)
		if s.zone==2:return s.Mission.step(phase,"E   Go down to the kitchen","Head outside to continue the vigil. N opens the archive.",0)
		return s.Mission.step(phase,"X   Wake up in the infirmary","The next clue is outside. You can return to the Unkept later.")
	return s.Mission.step(phase,action(),tip(),-1,destination())

func archive(begin:=true):
	if begin:page=mini(chapter,LIST.size()-1)
	var text:Array=["A D  /  Turn pages     ·     V  /  Lost roll (%d of 8)     ·     J  /  Close"%s.negatives.roll.frames.size(),""]
	if page<chapter:
		for stop in LIST[page][1]:text.append(stop[2])
		text.append("")
		text.append(LIST[page][2])
	elif active:
		text.append("Now    /    "+action())
		text.append(tip())
		text.append("")
		for i in step:text.append("✓   "+LIST[page][1][i][2])
		text.append("")
		text.append("The bell can answer once each night. Supplies return at dawn.")
	else:
		text.append("Follow the gold marker. Return to the house to read the next page.")
		text.append("J shows your current objective.")
	s._card("archive","Vigil %02d     /     %s"%[page+1,LIST[page][0]],text)

func cancel():
	if relic:relic.hide()
	if tether:tether.hide()
	held=0.
	facing=false
	glimpse=0.
	witness.hide()

func input(key:Key)->bool:
	if not enabled:return false
	if s.panel=="archive" and key==KEY_V:
		s.negatives.roll.page(s)
		return true
	if s.panel=="roll" and key==KEY_N:
		archive(false)
		return true
	if s.panel=="memorial":
		if box.play(key):finish()
		return true
	if s.panel=="archive" and key in [KEY_A,KEY_D]:
		page=clampi(page+(-1 if key==KEY_A else 1),0,mini(chapter,LIST.size()-1))
		archive(false)
		return true
	if s.panel in ["vigil_rest","vigil_sleep","vigil_test"] and key in [KEY_1,KEY_2,KEY_3]:
		var action_id:String=s.panel
		var choice:=int(key)-int(KEY_1)+1
		if choice>s.options.size():return true
		s.panel=""
		if action_id=="vigil_test":
			if choice==LIST[chapter][4]:
				finish()
			else:
				s._cue(preload("res://assets/sound/haunts/splintered_choir.wav"))
				s.game.hud.notice("A voice repeats the wrong answer. N   Check your evidence. Z   Retry.")
				glimpse=2.6
			return true
		if choice==1:
			if action_id=="vigil_rest":
				s.life.meals-=1
				s.life.elapsed=s.life.day_seconds
				s.game.hud.notice("Night has come. Press Z at the mark.")
			else:
				var remaining:float=s.life.day_seconds+s.life.night_seconds-s.life.elapsed
				for camp in s.life.camps:camp.fuel=maxf(0.,camp.fuel-remaining)
				s.life.elapsed=s.life.day_seconds+s.life.night_seconds
				s.life.advance(.0)
				s.game.haunting.reset_at_dawn()
				s.life.warmth=100.
			save()
		return true
	if s.panel!="" or s.hold>0.:return false
	if key==KEY_N:
		s.negatives.lower()
		archive()
		return true
	if not active or s.indoor:return false
	if key==KEY_U and s.life.night and not s.game.driving:
		var camp=s.life.nearest(s.life.camps,s.life.WARM_RADIUS)
		if not camp or camp.fuel<s.life.day_seconds+s.life.night_seconds-s.life.elapsed:
			s.game.hud.notice("Stand beside a camp with enough wood to burn until dawn.")
		else:
			s._card("vigil_sleep","Keep watch until dawn?",["The camp will burn its remaining night’s fuel.","Dawn refreshes crates. You keep all of your evidence."],["Stay by the fire","Keep exploring"])
		return true
	if key!=KEY_Z:return false
	if facing:
		cancel()
		return true
	if s.game.driving or s.game.walker.distance_to(destination())>5.:
		s.game.hud.notice("Follow the gold mark on foot. M   Map")
		return true
	if not final_stop:
		if current[1] in ["inspect","thread","deliver"]:discover()
		else:s.game.hud.notice(action())
		return true
	if last_night==s.life.day:
		s.game.hud.notice("U at a stocked camp rests until dawn. The next vigil starts tomorrow night.")
		return true
	if not s.life.night:
		if s.life.meals<1:s.game.hud.notice("Wait until dusk or bring one ration to call it early.")
		else:s._card("vigil_rest","Call the tide?",["You can spend one ration to wait here until dusk.","Nothing is spent if you let night fall naturally."],["Spend one ration","Keep exploring"])
		return true
	s.negatives.lower()
	s.game.hud.large=false
	s.game.hud.visible=true
	match current[1]:
		"music","reverse":
			if not box:
				box=Box.new()
				s.add_child(box)
			box.open(s,LIST[chapter][0],LIST[chapter][3],current[1]=="reverse")
		"test":
			s._card("vigil_test",LIST[chapter][0],[current[2],"N opens your archive after you close this page."],LIST[chapter][3])
		"stare","back":
			facing=true
			held=0.
			s._cue(preload("res://assets/sound/haunts/silver_salts.wav"),.73)
			s.game.hud.notice(current[2])
	return true

func discover():
	var found:String=current[2]
	step+=1
	s._cue(preload("res://assets/sound/haunts/shutter.wav"),.67)
	s._card("evidence",LIST[chapter][0],[found,"","Next    /    "+action(),tip(),"","N    Revisit the evidence"])
	save()

func save():
	if s.game.session and not s.game.session.checkpoint(s.game):s.game.hud.notice("Unable to save vigil progress")

func finish():
	var page_text:String=LIST[chapter][2]
	var name:String=LIST[chapter][0]
	cancel()
	chapter+=1
	step=0
	last_night=s.life.day
	s.island.glass+=1
	s.life.warmth=minf(100.,s.life.warmth+43.)
	s._cue(preload("res://assets/sound/haunts/bell.wav"),.61)
	var next:Dictionary=s.Mission.current(s)
	s._card("vigil_done","%02d   /   %s"%[chapter,name],[page_text,"",
		"✓   One dreamglass recovered. The bell returns a little warmth.","",
		"Next    /    "+next.task,next.tip,"","N    Read the archive     /     J    Review the investigation"])
	save()

func advance(dt:float):
	if not active or s.indoor:
		if enabled:cancel()
		return
	var game=s.game
	relic.visible=not final_stop and current[1] in ["inspect","thread","deliver"]
	if relic.visible:
		var point:=destination()
		if anchor!=point:
			anchor=point
			relic.global_position=game.land.at(point)+Vector3.UP*.93
		relic.position.y=game.land.height(point)+.93+.033*sin(s.time*1.9)
		relic.rotation.y=.23*sin(s.time*.53)
	tether.visible=carrying_thread and not game.driving
	if tether.visible:
		var hand:Vector3=game.camera.global_transform*Vector3(.34,-.24,-.56)
		var dest:Vector3=game.land.at(destination())+Vector3.UP*1.2
		tether.global_position=hand
		if hand.distance_to(dest)>.05:
			tether.look_at(dest)
			tether.scale.z=minf(5.,hand.distance_to(dest))
	if carrying_thread and game.driving:
		step-=1
		game.hud.notice("The cord broke. Return to the marked end on foot.")
		save()
	if not final_stop:
		var verb:String=current[1]
		if verb.begins_with("plate") and int(verb.right(1)) in s.negatives.seen:
			discover()
		elif verb=="hunt" and hunt_finished:discover()
		elif verb in ["pantry","fuel"]:
			var camp=game.get_node("Survival/"+current[0])
			if s.life.actor().distance_to(camp.center)<4. and not game.driving:
				if (verb=="pantry" and camp.meals>0) or (verb=="fuel" and camp.fuel>0.):discover()
	if facing:
		var point:=destination()
		if game.driving or game.walker.distance_to(point)>8. or not s.life.night:
			cancel()
			game.hud.notice("The figure slipped away. Return to the mark at night.")
			return
		var spot:Vector3=game.land.at(point)
		witness.show()
		witness.global_position=spot.lerp(game.camera.position-Vector3.UP*1.65,.72*smoothstep(0.,6.,held))
		var v:Vector3=game.camera.position-spot
		witness.rotation.y=atan2(-v.x,-v.z)
		witness.pose(false,false,s.time,dt)
		witness.head.rotation.z=.8*sin(held*.67)
		var look:float=-game.camera.global_basis.z.dot(game.camera.position.direction_to(spot+Vector3.UP*1.54))
		var correct:bool=look>.88 if current[1]=="stare" else look<-.28
		held=clampf(held+dt*(1. if correct else -1.35),0.,6.)
		if held>=6.:finish()
	elif glimpse>0.:
		glimpse-=dt
		witness.visible=glimpse>0.
		witness.global_position=game.camera.global_transform*Vector3(1.1,-1.62,-2.5)
		witness.global_rotation=Vector3(0,game.view_yaw+PI,0)
		witness.pose(false,false,s.time,dt)

func draw(hud):
	if not facing or s.panel!="" or hud.large:return
	var p:Vector2=hud.size*.5
	hud.draw_arc(p,52.,0.,TAU,64,Color(.01,.018,.02,.78),6.,true)
	if held>.001:hud.draw_arc(p,52.,-PI*.5,TAU*held/6.-PI*.5,64,Color("edd19b"),4.,true)
	hud.label("Keep it in sight" if current[1]=="stare" else "Keep it behind you",p+Vector2(0.,86.),18)
