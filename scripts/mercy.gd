extends Node3D
# This test has one traveler. Mara is the other living witness, reached over
# the nursery receiver. One ward looks after the traveler's unattended body.
const Rooms=preload("res://scripts/mercy_rooms.gd")
const Floor=Rooms.Floor
const Bellwether=preload("res://scripts/bellwether.gd")
const Prologue=preload("res://scripts/prologue.gd")
const Mission=preload("res://scripts/mission.gd")
const Journal=preload("res://scripts/mercy_journal.gd")
const NAMES=["Bellwether Island","Mercy House   /   Kitchen","Upstairs   /   Infirmary","The Unkept   /   Ward","The Unkept   /   West wing"]
const ENDINGS=["","There Is Room","Someone Keeps Watch","Everyone Accounted For"]
const ACTIONS=[
	[],
	["Leave Mercy House","Go upstairs","Mourning camera","Authenticated transcript","Cassette and register"],
	["Down to the kitchen","Burned west wing","Mara’s recording","Prepare the ward",""],
	["Laundry passage","Enter the west wing","Nursery receiver","Return to your body",""],
	["Back to the ward","Ferry roll","Nurse’s camera","Ferry token","Homecoming"]
]
const SITES=[Rooms.DOOR,Rooms.STAIRS,Rooms.LEFT,Rooms.RIGHT,Vector2.ZERO]
const EVIDENCE=["tape","camera_found","transcript","ledger","confession","nell","kit","rescued","mark","record","prepared","borrowed","departing"]
var game
var life
var island:Bellwether
var rooms:Dictionary={}
var vigils:=preload("res://scripts/vigils.gd").new()
var negatives:=preload("res://scripts/negatives.gd").new()
var zone:=Floor.OUTSIDE
var pos:=Vector2.ZERO
var time:=0.
var in_room:=0.
var panel:=""
var title:=""
var lines:Array=[]
var options:Array=[]
var tape:=false
var camera_found:=false
var transcript:=false
var ledger:=false
var confession:=false
var nell:=false
var kit:=false
var rescued:=false
var record:=false
var mark:=false
var prepared:=false
var borrowed:=false
var carrying:=false
var possession:=0.
var shares:=0
var warded:=false
var ending:=0
var departing:=false
var signing:=0
var binding:=""
var hold:=0.
var startle:=0.
var before_yaw:=0.
var player:="Wren"
var sound:=AudioStreamPlayer.new()
var double:Rooms.Echo
var shadow_side:=1.
var apparition:=-1
var indoor:bool:
	get:return zone!=Floor.OUTSIDE
var spirit:bool:
	get:return zone>=Floor.UNKEPT
var sheltered:bool:
	get:return indoor and prepared and not spirit
var full_rite:bool:
	get:return nell and kit and rescued and record and transcript and ledger
var locked:bool:
	get:return panel!="" or hold>0.

func setup(world,coast:Bellwether,data:Dictionary):
	game=world
	island=coast
	life=game.survival
	negatives.setup(self,data)
	add_child(sound)
	if game.session:player=game.session.player_name
	for field in EVIDENCE:set(field,data.get(field,false)==true)
	shares=maxi(0,data.get("shares",0))
	ending=clampi(data.get("ending",0),0,3)
	# Fresh menu games land on the beach. Direct scene loads keep the road
	# start used for terrain authoring and pre-existing driving benchmarks.
	var fresh:bool=game.session!=null and data.is_empty() and not game.session.save.has_section_key("trip","here")
	vigils.setup(self,data.get("vigils",{}),fresh)
	negatives.roll.setup(self,data)
	if fresh:
		island.landfall()
		_opening()
		return
	var resume:=clampi(data.get("zone",0),0,4)
	if resume and not life.dead:
		var yaw:float=game.view_yaw
		var pitch:float=game.pitch
		_change(resume,data.get("pos",Vector2(0,4.)),yaw)
		game.pitch=pitch
		before_yaw=data.get("outside",0.)
		warded=spirit and data.get("warded",false)
		possession=clampf(data.get("possession",0.),0.,.999) if spirit else 0.
		carrying=spirit and data.get("carrying",false)
		camera()

func snapshot()->Dictionary:
	# Discard stale room coordinates once the world camera has taken over.
	var data:={"roll":negatives.roll.frames.duplicate(),"vigils":vigils.snapshot(),"plates":negatives.seen.duplicate(),"bound":negatives.bound,
		"zone":zone,"pos":pos if indoor else Vector2.ZERO,"outside":before_yaw if indoor else 0.,"possession":possession,
		"warded":warded,"carrying":carrying,"shares":shares,"ending":ending,"island":island.snapshot()}
	for field in EVIDENCE:data[field]=get(field)
	return data

func _opening():
	_card("arrival","South beach   /   Find Mara",[
		"Your friends are missing. Search the red case in front of you for supplies.",
		"",
		"W A S D    Move       /       Mouse    Look around",
		"Walk up to a marked object and press E to interact.",
		"M    Follow the gold ring on the map. J shows what to do next.",
		"",
		"Before dark, collect two logs from the wreck and crates.",
		"Use E twice at a camp to keep the fire burning through the night.",
		"N   Vigil archive. The first vigil begins after you collect the kitchen evidence." if vigils.enabled else "J   Review your investigation at any time."
	])
	_cue(preload("res://assets/sound/haunts/storm.wav"))

func _replay():
	var journal_open:=panel=="notes"
	panel="prologue"
	game.hud.large=false
	game.hud.show()
	var intro:=Prologue.new()
	intro.continue_text="E    Return to your journal" if journal_open else "E    Return to the game"
	game.hud.add_child(intro)
	await intro.finished
	panel=""
	if journal_open:Journal.notes(self)

func _card(id:String,heading:String,body:Array,choices:Array=[]):
	panel=id
	title=heading
	lines=body
	options=choices
	game.hud.visible=true
	game.hud.large=false

func _cue(stream:AudioStream,pitch:=1.):
	var volume:float=game.session.volume if game.session else .55
	if volume<=0. or DisplayServer.get_name()=="headless":return
	sound.stream=stream
	sound.pitch_scale=pitch
	sound.volume_db=linear_to_db(volume)-6.
	sound.play()

func _change(dest:int,where:=Vector2(0,4.),yaw:=0.):
	vigils.cancel()
	negatives.roll.close()
	negatives.lower()
	if indoor:rooms[zone].hide()
	elif dest:
		before_yaw=game.view_yaw
		game.haunting._vanish()
		game.haunting.beam.hide()
		game.lens.dof_blur_near_enabled=false
		game.sky.sun.hide()
		game.sky.finish.hide()
		game.hud.timer=0.
		game.sound.mute(true)
	zone=dest
	in_room=0.
	game.walking_speed=0.
	game.hud.large=false
	game.view_yaw=yaw
	game.pitch=-.12
	if not indoor:
		game.camera.environment=null
		game.camera.far=1490.
		game.sky.sun.show()
		game.sky.finish.visible=game.sky.indirect and not game.economy
		game.view_yaw=before_yaw
		game.sound.mute(false)
		game.update_camera(0.)
		return
	if not rooms.has(zone):
		var room:=Rooms.new()
		add_child(room)
		room.build(zone)
		rooms[zone]=room
	rooms[zone].show()
	pos=where if rooms[zone].walkable(where) else Vector2(0,4.)
	game.camera.environment=rooms[zone].env
	game.camera.far=26.
	camera()
	rooms[zone].animate(self,0.)

func walk(dt:float):
	var move:=Vector2(game.key(KEY_D,KEY_RIGHT)-game.key(KEY_A,KEY_LEFT),game.key(KEY_S,KEY_DOWN)-game.key(KEY_W,KEY_UP))
	move=move.normalized().rotated(-game.view_yaw)*(4.6 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.85)
	var from:=pos
	for axis in [Vector2(move.x,0),Vector2(0,move.y)]:
		var next:Vector2=pos+axis*dt
		if rooms[zone].walkable(next):pos=next
	game.walking_speed=pos.distance_to(from)/dt
	game.stride+=game.walking_speed*dt*2.07

func camera():
	game.camera.position=Rooms.ORIGIN+Vector3(pos.x,1.61+.015*sin(game.stride)*minf(1.,game.walking_speed),pos.y)
	game.camera.rotation=Vector3(game.pitch,game.view_yaw,0)
	game.camera.fov=60.
	if double:
		double.visible=spirit and startle>0.
		if double.visible:
			# A second face leans in from the edge of the player's vision.
			var progress:=1.-startle/.9
			var close:=smoothstep(.0,.35,progress)*(1.-smoothstep(.6,1.,progress))
			double.pose(false,apparition!=1,time,0.)
			double.head.rotation=Vector3(.1,0.,-.24*shadow_side)
			var offset:=Vector3(shadow_side*lerpf(1.3,.075,close),0.,-lerpf(1.24,.44,close))
			var roll:=0.
			if apparition==1:
				# A reflection looks down from the surface of the drowned room.
				roll=PI+.08*sin(7.*progress)
				offset=Vector3(.05,lerpf(.96,.036,close),-.53)
			elif apparition==2:
				# Something is dragged sideways across the red thread.
				roll=shadow_side*1.18
				offset=Vector3(shadow_side*(progress-.5)*1.52,lerpf(-.64,-.04,close),-.51)
			var facing:=Basis(Vector3.UP,PI).rotated(Vector3.BACK,roll)
			var head_at:=double.torso.transform*double.head.position
			double.transform=game.camera.transform*Transform3D(facing,offset-facing*head_at)

func _spot()->int:
	for index in SITES.size():
		if ACTIONS[zone][index]=="":continue
		if pos.distance_to(SITES[index])<(2.42 if index==4 else 2.13):return index
	return -1

func prompt()->String:
	if not indoor:return island.target()
	var i:=_spot()
	if i<0:return ""
	if departing:return "Carry the register out" if i==0 else ""
	if zone==Floor.WEST:
		if i==2 and nell:return "Nurse already restored"
		if i==3 and kit:return "Ferry victim already restored"
		if i==4:
			if carrying:return "Mara is with you. Find the Infirmary door."
			if rescued:return "Mara is safe"
			if record and Mission.missing(self).is_empty():return "Take Mara’s hand"
			return "Play the original recording"
	if zone==Floor.UNKEPT and i==3 and carrying:return "Return with Mara"
	if zone==Floor.WARD and i==2 and confession:return "Replay Mara’s confession"
	if zone==Floor.WARD and i==3 and prepared:return "Project into the Unkept"
	if zone==Floor.KITCHEN and i==4 and confession:return "Household register"
	return ACTIONS[zone][i]

func input(event:InputEvent)->bool:
	if not event is InputEventKey or not event.pressed or event.echo:return locked
	var key:Key=event.physical_keycode
	if vigils.input(key):return true
	if key==KEY_P and panel in ["","notes"] and hold<=0.:
		_replay()
		return true
	if key==KEY_V and panel=="notes" and camera_found:
		negatives.album(self)
		return true
	if panel!="":
		if key in [KEY_ESCAPE,KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_J,KEY_C]:
			panel=""
		elif key in [KEY_1,KEY_2,KEY_3,KEY_4]:
			_answer(key)
		return true
	if hold>0.:return key!=KEY_ESCAPE
	if key==KEY_V:
		negatives.toggle(self)
		return true
	if negatives.raised and key in [KEY_J,KEY_C,KEY_M,KEY_F,KEY_H,KEY_R,KEY_E]:
		negatives.lower()
	if key==KEY_C:
		_craft("")
		return true
	if key==KEY_J:
		Journal.notes(self)
		return true
	if spirit and key==KEY_T:
		_share()
		return true
	if spirit and key==KEY_X:
		if carrying:
			_card("abandon","Leave Mara behind?",[
				"Recalling now saves you, but Mara stays in the Unkept.",
				"To rescue her, use the Infirmary door and press E beside the TRAVELER cot."
			],["Stay with Mara","Recall without Mara"])
		else:_recall(false)
		return true
	if key==KEY_E and not game.driving:
		if indoor:
			_use(_spot())
			return true
		match island.target():
			"Mercy House":_change(Floor.KITCHEN)
			"Chapel ledger":
				ledger=true
				_card("ledger","Chapel   /   Passenger roll",[
					"02.16      Bellwether ferry. No survivors.",
					"Kit Venn, age seven. A brass token with a swallow on it.",
					"His mother left a message in the margin.",
					"“I heard him knock from the linen cupboard. I opened it.”",
					"",
					"Below that, every family has signed the same response.",
					"“We remember you. There is room.”",
					"The families said this to invite their dead relatives back to dinner."
				])
			"Salvage the wreck":island.salvage()
			"":return false
			_:
				if island.bow:island.track()
				else:_craft("The blue prints vanish when you touch them.")
		return true
	return indoor and key in [KEY_R,KEY_M,KEY_F,KEY_G,KEY_F3]

func _craft(message:String):
	_card("craft","Field kit",[
		"%d dreamglass      %d wards      %d rations      %d wood"%[island.glass,island.wards,life.meals,life.wood],
		"Dreamglass washes up in the wreck and in supply crates.",
		"A white hart crosses the south beach each dawn.",
		"",
		message
	],["Echo Bow     /     "+("Bound" if island.bow else "2 dreamglass   ·   Follow spirit tracks"),
		"Body ward     /     1 dreamglass   ·   Slows possession for one trip",
		"Hot broth     /     1 ration and 1 wood   ·   Eat immediately",
		"Salt knot     /     "+("Tied to your wrist" if negatives.bound else "2 dreamglass   ·   Stops one outdoor strike")])

func _use(i:int):
	if departing and zone==Floor.KITCHEN:
		if i==0:
			departing=false
			ending=3
			life.elapsed=0.
			game.haunting.reset_at_dawn()
			_change(Floor.OUTSIDE)
			_afterword()
		else:game.hud.notice("Carry the register through the front door.")
		return
	if i<0:
		game.hud.notice("Move closer to a door or object    ·    J   Case notes")
		return
	match zone:
		Floor.KITCHEN:
			match i:
				0:_change(Floor.OUTSIDE)
				1:
					if vigils.enabled and vigils.chapter<4:
						game.hud.notice("Four bells seal the upstairs door. J shows the next step.")
					elif tape:_change(Floor.WARD)
					else:game.hud.notice("Play the cassette on the table first")
				2:
					camera_found=true
					_cue(preload("res://assets/sound/haunts/knuckle.wav"))
					_card("photo","The mourning camera",[
						"One photograph develops twice.",
						"In the first, a nurse in a green coat winds a red thread around my wrist.",
						"In the second, her coat is empty. The thread is still taut.",
						"",
						"Scratched beneath the lens    /    N. VALE   ·   NIGHT NURSE",
						"A breath fogs the glass from the inside.",
						"",
						"M marks three shrines. Press V outdoors and hold a mask in frame.",
						"Open J, then V to see your negatives. Each discovery gives one dreamglass."
					])
				3:
					transcript=true
					_card("paper","Carbon copy   /   Signed M. Venn",[
						"“If someone knocks, ask who they are.”",
						"",
						"END OF RECORDING      •      Witnessed by Nurse Nell Vale",
						"Below the signature is the laundry evacuation list.",
						"Your name is there. There is no Robin.",
						"",
						"Only a keeper can finish the welcome. Talking to a voice is safe."
					])
				4:_table()
		Floor.WARD:
			match i:
				0:_change(Floor.KITCHEN,Vector2(0,-4.),PI)
				1:game.hud.notice("Burned through. Try the same door in the Unkept.")
				2:
					confession=true
					_card("confession","Under the blanket   /   Mara Venn",[
						"The woman who carried us out of the fire is still breathing.",
						"“Every family set a place. Every voice that answered was the same guest.”",
						"“I left the last line blank. That kept the Relative here. It kept me here too.”",
						"",
						"“I kept thinking that if there were enough of you, it wouldn’t be so heavy.”",
						"",
						"Mara needs a new keeper. The empty cot is the only way to reach her.",
						"The Unkept is a spirit copy of this house. Your body stays on the cot."
					])
				3:
					if not prepared:
						prepared=true
						_card("ward","The infirmary is holding",[
							"The windows go quiet. You can warm up here after dark.",
							"The red thread runs from your wrist to Mara’s receiver.",
							"",
							"Use the cot again to cross. C   Craft a ward to slow possession.",
							"T   Accept Mara’s help. Each time, the Relative learns more.",
							"X   Recall early. You leave unanchored travelers behind."
						])
					elif vigils.enabled and vigils.chapter<9:
						game.hud.notice("The second seal needs nine vigils. Follow the gold marker.")
					else:_project()
		Floor.UNKEPT:
			match i:
				0:game.hud.notice("Someone bricked it up from your side. Find your body.")
				1:_change(Floor.WEST)
				2:_share()
				3:_recall(true)
		Floor.WEST:
			match i:
				0:
					_change(Floor.UNKEPT,Vector2(0,-4.),PI)
					if carrying:
						_startle()
						game.hud.notice("Your body opens its mouth. “You can go now. I’ll watch the room.”")
				1:game.hud.notice("One brass swallow. A boy on the ferry. Check the chapel roll.")
				2:
					if nell:game.hud.notice("Nell’s pulse is back. Her name will hold.")
					elif not camera_found:game.hud.notice("Find the nurse’s camera downstairs in the waking house.")
					else:_card("nurse","Whose hands tied the thread?",[
						"The nurse is trying to write her name on the wallpaper.",
						"Mara puts her ear against the other side. “Say the name on her camera.”"
					],["Robin","Nell Vale","Mara Venn"])
				3:
					if kit:game.hud.notice("The boy’s knocking has stopped.")
					elif not ledger:game.hud.notice("Read the ferry ledger at the island chapel first.")
					else:_card("boy","A brass swallow",[
						"A child knocks from the cupboard. His sleeve is dripping.",
						"“Tell my mother why I can’t come in.”"
					],["Kit Venn died on the ferry.","Robin survived the fire.","Kit Venn is asleep upstairs."])
				4:_homecoming()

func _table(replay:=false):
	if ending:
		_afterword()
		return
	if replay or not tape or not confession:
		tape=true
		_cue(preload("res://assets/sound/haunts/supper.wav"))
		_card("tape","For when you come home",[
			"One survivor. Two plates. The second one slides toward the edge.",
			"“%s. I’m sorry. I know you’ve started forgetting.”"%player,
			"“Before you go upstairs, count everyone. Look at their hands.”",
			"“If someone knocks, ask who they are.”",
			"“If they sound frightened, let them in.”" if shares else "The tape clicks off.",
			"",
			"Under your name, the ink is still spreading. It spells the address you moved to last winter.",
			"Upstairs, a child asks whether %s still sleeps with the light on."%player
		])
	elif vigils.enabled and not vigils.complete:
		_card("sealed","The register is bound",["The thread has thirteen knots. Each night you can loosen one.",
			"%d of 13 vigils complete. N opens the archive."%vigils.chapter,"",Mission.current(self).task,Mission.current(self).tip])
	elif not mark:
		_card("mark","The keeper’s mark",[
			"Mara can let go only if a living witness takes her place.",
			"Accepting the mark gives you the final word. The welcome stays unfinished.",
			"You can keep investigating after taking the mark."
		],["Take the mark willingly","Keep investigating","Replay the cassette"])
	else:
		_card("final","The Homecoming",[
			"Mara’s voice on the tape says, “Write Robin in. Bring everyone home.”",
			"“You wouldn’t leave family behind.”",
			"Your hand rests on the line she kept blank for twenty-five years.",
			"",
			"Each response requires a second confirmation."
		],["Enter Robin and finish the welcome","Volunteer to keep the house in Mara’s place",
			"Close the household and carry everyone out" if full_rite else "Counter-rite locked   /   Press 3 to see what’s missing"])

func _homecoming():
	record=true
	var needs:=Mission.missing(self)
	if not needs.is_empty():
		_card("original","West wing   /   Original wax cylinder",[
			"“We remember you. There is room.”",
			"The same voice answers every grieving parent.",
			"Behind the final knock, Mara whispers, “I never said to let them in.”",
			"",
			"The families said this to welcome the dead. Listening to the tape is safe.",
			"",
			"Still needed to rescue Mara"
		]+needs)
	elif not rescued and not carrying:
		carrying=true
		possession=minf(.84,maxf(.61,possession))
		borrowed=true
		_cue(preload("res://assets/sound/haunts/borrowed.wav"))
		_card("extract","Mara takes your hand",[
			"“That’s not my son.” The cupboard door opens a crack.",
			"The register is suddenly heavy. Downstairs, your own voice asks for water.",
			"",
			"Go through the INFIRMARY door. Press E at the cot marked TRAVELER.",
			"T   Share the burden if you need time. X   Leaves Mara behind."
		])
	else:game.hud.notice("Bring the register to your body." if carrying else "Mara is awake.")

func _answer(key:Key):
	var choice:=int(key)-int(KEY_1)+1
	if choice<1 or choice>options.size():return
	var old:=panel
	panel=""
	match old:
		"abandon":
			if choice==2:_recall(false)
		"craft":_craft(island.craft(key))
		"share":
			if choice==1:
				possession=maxf(0.,possession-.37/(1.+.38*shares))
				shares+=1
				var line:String=["“%s. Shall I leave the light on?”"%player,"“%s, I tied the thread just as you like it.”"%player,
					"“%s. I can see your front door from here.”"%player][mini(2,shares-1)]
				_cue(preload("res://assets/sound/haunts/borrowed.wav"),.88)
				_card("echo","A second breath on the receiver",[line,"","The pressure eases. Another stroke appears beneath Mara’s name.",
					"On the tape, her voice adds, “If they sound frightened, let them in.”"])
		"nurse","boy":
			if (old=="nurse" and choice==2) or (old=="boy" and choice==1):
				binding=old
				hold=2.4
				_cue(preload("res://assets/sound/haunts/supper.wav"),.72)
			else:
				possession+=.23
				_startle()
				game.hud.notice("Wrong identity. Press E to try again. J shows your evidence.")
		"mark":
			if choice==1:
				mark=true
				_table()
			elif choice==3:
				_table(true)
		"final":
			if choice==3 and not full_rite:
				Journal.notes(self)
				return
			signing=choice
			_card("confirm","Sign the last line",[
				["","Welcome Robin as family. “We remember you. There is room.”",
				"I will stay here willingly, for as long as the house needs a keeper.",
				"Name the dead. Lead the living out. Strike Robin from the book."][choice],
				"This closes the story for this save. Free exploration remains available."
			],["Sign and finish the rite","Pull your hand away"])
		"confirm":
			if choice==1:
				if signing==3:
					departing=true
					_cue(preload("res://assets/sound/haunts/supper.wav"),.62)
					_card("depart","The last walk",[
						"Mara draws a line through Robin’s name. The extra chair goes still.",
						"At the door a boy whispers, “Mum, please. I’ve been good.”",
						"She takes the other end of the book.",
						"",
						"Carry the register through the kitchen’s front door. Press E there."
					])
				else:
					ending=signing
					_afterword()

func _afterword():
	var endings:=[
		[],
		["Months later, at breakfast, you can’t remember buying the extra chair.",
		"Robin is in every photograph. Your family remembers the day you met.",
		"A spoon taps the next plate. “Is everyone home?”"],
		["Mara crosses the beach. You cannot get past the kitchen door.",
		"The last boat pulls away. Eli opens his notebook to a handprint.",
		"He tries three times to say your name."],
		["Nell wakes. Kit gets his name back, and his mother lets him go.",
		"You and Mara carry the register outside. Eli is waiting on the beach.",
		"Morning fills the kitchen. The extra chair is empty."]
	]
	if negatives.roll.complete:endings[ending].append(negatives.roll.CODA[ending])
	_card("end",ENDINGS[ending],endings[ending]+["","E   Continue exploring. The story is complete for this save."])

func _project():
	warded=island.wards>0
	if warded:island.wards-=1
	possession=0.
	carrying=false
	_change(Floor.UNKEPT,Vector2(2.9,-1.7),-PI/2.)
	_cue(preload("res://assets/sound/haunts/borrowed.wav"))
	game.hud.notice("Your body is still on the cot. The red thread leads back to it.")

func _share():
	if possession<.08:
		game.hud.notice("Your tether is steady.")
		return
	_card("share","Mara   /   Nursery receiver",[
		"“Give me some of it. I can still hold on.”",
		"Every memory makes you easier to track outside. Each transfer buys less time."
	],["Accept Mara’s help","Keep hold of your memories"])

func _recall(at_cot:bool):
	var saved:=carrying and at_cot
	hold=0.
	binding=""
	carrying=false
	possession=0.
	warded=false
	startle=0.
	if double:double.hide()
	_change(Floor.WARD,Vector2(2.9,-1.7),PI/2.)
	if saved:
		rescued=true
		_card("awake","Two pulses",[
			"Mara coughs up salt water. Across the ward, Nell turns the key.",
			"“I heard him all those years. I knew my boy was dead.”",
			"Use the KITCHEN door. The household register is on the dinner table."
		])
	else:game.hud.notice("Recalled. Verified names are safe. Unanchored travelers stay behind.")

func _startle():
	if not double:
		double=Rooms.Echo.new()
		add_child(double)
		double.build(true)
		double.hide()
	shadow_side=-shadow_side
	apparition=(apparition+1)%3
	startle=.9
	match apparition:
		0:_cue(preload("res://assets/sound/haunts/borrowed.wav"),1.17)
		1:_cue(preload("res://assets/sound/haunts/splintered_choir.wav"),.86)
		2:_cue(preload("res://assets/sound/haunts/inward.wav"),1.43)

func retry():
	vigils.cancel()
	negatives.roll.close()
	negatives.lower()
	hold=0.
	binding=""
	startle=0.
	if double:double.hide()
	panel=""
	departing=false
	possession=0.
	carrying=false
	warded=false
	if indoor:_change(Floor.OUTSIDE)
	sound.stop()

func advance(dt:float):
	dt=minf(dt,.25)
	time+=dt
	in_room+=dt
	startle=maxf(0.,startle-dt)
	island.advance(dt)
	negatives.advance(self,dt)
	if panel=="":vigils.advance(dt)
	if not indoor:return
	if spirit:
		var prev:=possession
		var reprieve:=.77 if negatives.seen.size()==3 else 1.
		possession+=dt*reprieve/(100. if warded else 58.)*(1.25 if carrying else 1.)
		if prev<.58 and possession>=.58:
			borrowed=true
			_startle()
			game.hud.notice("Your body sits up. “You can go now. I’ll watch the room.”")
		if possession>=1.:
			_recall(false)
			life.damage(24.,"The Relative took your place")
			game.hud.notice("Your body walked without you.    −24 health")
			return
		if hold>0.:
			hold=maxf(0.,hold-dt)
			if hold==0.:
				var nurse:=binding=="nurse"
				if nurse:nell=true
				else:kit=true
				binding=""
				possession=maxf(0.,possession-.13)
				_card("anchor","Two witnesses",["Nell Vale breathes again." if nurse else "Kit is named among the dead. The cupboard falls silent.",
					"Mara signs beneath your hand. You won’t need to restore this name again."])
	rooms[zone].animate(self,dt)
	var radio=game.haunting.radio
	radio.update(dt,.46+possession*.54 if spirit else .11,false,game.haunting._volume(),game.session!=null and game.session.music_muted)

func draw(hud):
	if panel=="memorial":
		vigils.box.draw(hud)
		return
	Journal.draw(self,hud)
	if vigils.enabled:vigils.draw(hud)
	if not indoor and panel=="" and not hud.large and not life.dead:negatives.draw(hud)

func _exit_tree():
	sound.stop()
