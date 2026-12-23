extends "res://scripts/sandbox/field/chart.gd"

const State=preload("res://scripts/game_state.gd")
const Option=State.Option
enum Section { GAME, INTERFACE, KEYBOARD }
const SECTIONS=["Game","Interface","Keyboard"]
const GRAPHICS_NOTES=[
	"Adjusts resolution to keep busy scenes running smoothly.",
	"Detailed scenery with a higher minimum resolution.",
	"Reduces fine detail and the cost of shadows.",
	"Adds indirect lighting, reflections and atmospheric effects.",
	"Simplifies terrain, water and shadows."
]
const GAME_ROWS=[Option.GRAPHICS,Option.SKY,Option.SURVIVOR,Option.VOLUME,Option.MUSIC,Option.HORROR]
var section:=Section.GAME
var profile:State
var settings:=false
var pause_open:=0.
var help_open:=false
var pause_hot:=0
const PAUSE_KEYS=[KEY_ESCAPE,KEY_C,KEY_BACKSPACE,KEY_Q]
var journal:=0.
var page:=""
var page_age:=0.
var adjusting:=-1
var section_hover:=-1
const CLOSE=Rect2(-570,264,136,47)

func _ready():
	setup_ink()
	setup_pack()
	setup_map()
	profile=get_node("/root/GameState")
	prefs.setup(profile.directory)
	$Journal/Sheet.draw.connect(draw_sheet)
	$Click.stream=preload("res://assets/rail/joint_3.wav")

func command(event:InputEvent,key:int)->int:
	var hud=island.game.hud
	var menu:bool=island.menu_open()
	var point:=Vector2.ZERO
	if event is InputEventMouse:
		point=(event.position-sheet_center)/sheet_scale
		if menu and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and (map_close_rect() if hud.large else CLOSE).has_point(point):
			key=KEY_ESCAPE
	if settings and prefs.listening:
		if key:prefs.bind(key)
		elif event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_B:prefs.bind(KEY_ESCAPE)
		return -1
	key=prefs.translate(event,key,island.pack,menu)
	# The legacy world also handles M. Consume it if the map key was rebound.
	if not key and event is InputEventKey and event.physical_keycode==KEY_M:return -1
	if key==KEY_O and not menu:
		hud.visible=true
		reveal=5.
		return -1
	if (key==KEY_ESCAPE and menu) or key in [KEY_I,KEY_M,KEY_TAB]:
		if hud.large and legend_open and key==KEY_ESCAPE:
			legend_open=false
			return -1
		# Each shortcut replaces the current screen. Escape always returns to play.
		island.pack=key==KEY_I and not island.pack
		hud.large=key==KEY_M and not hud.large
		legend_open=false
		settings=key==KEY_TAB and not settings
		hud.visible=true
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if island.menu_open() else Input.MOUSE_MODE_CAPTURED
		feedback=""
		prefs.hint=""
		hot=-1
		dragging=false
		adjusting=-1
		section_hover=-1
		island.intro=0.
		click_sound(.95 if island.menu_open() else .76)
		return -1
	if settings:
		option_input(key,event,point)
		return -1
	if island.pack:
		manage(event,key,point)
		return -1
	if hud.large and key!=KEY_B:
		chart_input(event,key,point)
		return -1
	return key

const SECTION_X:=-365.
const SLIDERS=[1,2,5]
const TRACK_START:=281.
const TRACK_WIDTH:=146.
const NOTES_UI=[
	["Show more detail when your status changes.","Keep the HUD visible while exploring.","Keep warnings and nearby actions in view."],
	"Resize menus and instruments together.",
	"Adjust the size of labels and prompts.",
	"Darken the scene behind menus and strengthen text outlines.",
	"Skip menu fades and selection animations.",
	"Move the HUD away from the edges of the screen.",
	"Show exact health and hunger values beside the meters."
]

func section_rect(i:int)->Rect2:
	return Rect2(SECTION_X-136,-13+i*65,272,62)

func row(i:int)->Rect2:
	return Rect2(-126,-232+59*i,570,58)

func row_count()->int:
	match section:
		Section.GAME:return GAME_ROWS.size()
		Section.KEYBOARD:return prefs.COMMANDS.size()
	return prefs.NAMES.size()

func set_section(next:int):
	if section==next:return
	section=next
	prefs.focus=0
	prefs.hint=""
	adjusting=-1
	cursors.erase("setting")
	click_sound()

func adjust(i:int,x:float):
	var t:=clampf((x-row(i).position.x-TRACK_START)/TRACK_WIDTH,0.,1.)
	var value:=roundi(t*(prefs.VALUES[i].size()-1))
	if prefs.choices[i]!=value:
		prefs.choices[i]=value
		prefs.save()
		click_sound()

func game_hint(id:int)->String:
	match id:
		Option.GRAPHICS:
			if island.game.graphics_locked():return "Low spec is required by the current renderer or launch options."
			return GRAPHICS_NOTES[island.game.graphics_preset()]
		Option.SKY:
			if island.clock>=island.DUSK-60.:return "Your sky choice takes effect at dawn."
			return "Set the daytime sky. Nightfall still follows the island clock."
		Option.SURVIVOR:return "Switch survivors and keep your gear and progress."
		Option.VOLUME:return "Adjust the volume of the title music."
		Option.MUSIC:return "Turn the title music on or off."
		Option.HORROR:return "Only affects older free-roam saves."
	return ""

func game_value(id:int)->String:
	# F2, F3 and the daily weather can override the saved starting values.
	match id:
		Option.GRAPHICS:return State.QUALITY[island.game.graphics_preset()]
		Option.SKY:return State.WEATHER[island.weather]
	return profile.option_value(id)

func change_setting(step:int,activate:=false):
	if section==Section.KEYBOARD:
		prefs.begin_bind()
		return
	if section==Section.INTERFACE:
		prefs.change(step)
		return
	var id:int=GAME_ROWS[prefs.focus]
	match id:
		Option.GRAPHICS:
			if island.game.graphics_locked():return
			profile.quality=island.game.graphics_preset()
		Option.SKY:profile.weather=island.weather
	profile.change_option(id,step,.1,activate)
	match id:
		Option.GRAPHICS:island.game.apply_graphics(profile.quality)
		Option.SKY:island.set_day_sky(profile.weather)
		Option.SURVIVOR:
			island.foot_view.select_survivor(island)
			island.game.update_camera(0.)
	profile.save_settings()

func option_input(k:int,event:InputEvent,p:Vector2):
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		if event is InputEventMouseButton and not event.pressed:
			adjusting=-1
			return
		if event is InputEventMouseMotion:
			if adjusting>=0:
				adjust(adjusting,p.x)
				return
			# Showing the cursor can emit a stationary event over another row.
			if event.relative.is_zero_approx():return
		var click:=event is InputEventMouseButton
		if click and event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:return
		section_hover=-1
		for i in SECTIONS.size():
			if section_rect(i).has_point(p):
				section_hover=i
				if click:set_section(i)
				return
		for i in row_count():
			if not row(i).has_point(p):continue
			prefs.focus=i
			if not click:return
			var x:=p.x-row(i).position.x
			if section==Section.INTERFACE and i in SLIDERS and x>=TRACK_START-14. and x<=TRACK_START+TRACK_WIDTH+14. and event.button_index==MOUSE_BUTTON_LEFT:
				adjusting=i
				adjust(i,p.x)
			else:
				var previous:bool=event.button_index==MOUSE_BUTTON_RIGHT or (x>283. and x<377.)
				change_setting(-1 if previous else 1,not previous and x<483.)
				click_sound()
			return
		return
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_LEFT_SHOULDER:k=KEY_Q
			JOY_BUTTON_RIGHT_SHOULDER:k=KEY_E
			JOY_BUTTON_A:k=KEY_ENTER
	if not k:return
	section_hover=-1
	match k:
		KEY_Q,KEY_E:
			set_section(wrapi(section+(-1 if k==KEY_Q else 1),0,SECTIONS.size()))
			return
		KEY_DOWN,KEY_S:prefs.focus=wrapi(prefs.focus+1,0,row_count())
		KEY_UP,KEY_W:prefs.focus=wrapi(prefs.focus-1,0,row_count())
		KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D:
			if section==Section.KEYBOARD:return
			change_setting(-1 if k in [KEY_LEFT,KEY_A] else 1)
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:change_setting(1,true)
		KEY_DELETE,KEY_BACKSPACE:
			if section!=Section.KEYBOARD:return
			prefs.keys=prefs.DEFAULTS.duplicate()
			prefs.save()
		_:return
	click_sound()

func diamond(at:Vector2,r:float,tone:Color):
	h.draw_colored_polygon(PackedVector2Array([at-Vector2(0,r),at+Vector2(r*.74,0),at+Vector2(0,r),at-Vector2(r*.74,0)]),tone)

func setting_value(i:int,p:Vector2,tone:Color):
	if section==Section.KEYBOARD:
		var center:=p+Vector2(410,29)
		if prefs.listening and prefs.focus==i:
			text("Press a key",center+Vector2(0,8),28,GOLD,true,true)
		else:
			brush(13,center,Vector2(63,45),Color.WHITE)
			h.draw_string(body,center-Vector2(30,-7),OS.get_keycode_string(prefs.keys[i]),HORIZONTAL_ALIGNMENT_CENTER,60,21,tone)
		return
	var value:String=game_value(GAME_ROWS[i]) if section==Section.GAME else prefs.VALUES[i][prefs.choices[i]]
	if section==Section.INTERFACE and i in SLIDERS:
		var origin:=p+Vector2(TRACK_START,29)
		var fill:float=TRACK_WIDTH*float(prefs.choices[i])/(prefs.VALUES[i].size()-1)
		rule(origin+Vector2(TRACK_WIDTH*.5,0),TRACK_WIDTH+12.,Color(BONE,.54))
		if fill>0.:rule(origin+Vector2(fill*.5,0),fill+8.,GOLD)
		for step in prefs.VALUES[i].size():
			var tick:=origin+Vector2(TRACK_WIDTH*step/(prefs.VALUES[i].size()-1),0)
			if step==prefs.choices[i]:
				diamond(tick,11.,tone)
				diamond(tick,5.,INK)
			else:diamond(tick,4.,MIST)
		text(value,p+Vector2(496,37),28,tone,true,true,77.)
	else:
		for side in [-1,1]:
			var tip:Vector2=p+Vector2(410+side*100,29)
			var arm:=Vector2(side*7,0)
			h.draw_polyline(PackedVector2Array([tip-arm-Vector2(0,7),tip,tip-arm+Vector2(0,7)]),Color(tone,1. if i==prefs.focus else .51),1.7,true)
		text(value,p+Vector2(410,38),31,tone,true,true,171.)

func options():
	text("Settings",Vector2(SECTION_X,-128),64,BONE,true,true)
	flower(Vector2(SECTION_X,-67),144.)
	for i in SECTIONS.size():
		var at:=section_rect(i).get_center()
		var tone:=GOLD if section==i else (BONE if section_hover==i else MIST)
		text(SECTIONS[i],at+Vector2(0,10),38,tone,true,true)
		if section==i:
			diamond(at-Vector2(98,0),6.,GOLD)
			diamond(at+Vector2(98,0),6.,GOLD)
	moving_picker("setting",row(prefs.focus).get_center(),590.,56.)
	for i in row_count():
		var pt:=row(i).position
		var tone:=GOLD if i==prefs.focus else BONE
		var title:String
		match section:
			Section.GAME:title=State.OPTION_LABELS[GAME_ROWS[i]]
			Section.INTERFACE:title=prefs.NAMES[i]
			Section.KEYBOARD:title=["Inventory","Map"][i] if i<2 else prefs.COMMANDS[i]
		text(title,pt+Vector2(36,38),32,tone,false,true,225.)
		setting_value(i,pt,tone)
	var hint:String=prefs.hint
	if not hint and section==Section.GAME:hint=game_hint(GAME_ROWS[prefs.focus])
	if not hint and section==Section.INTERFACE:
		hint=NOTES_UI[0][prefs.choices[0]] if prefs.focus==0 else NOTES_UI[prefs.focus]
	if hint:text(hint,Vector2(row(0).get_center().x,222),23,MIST,true,true,620.)
	if prefs.listening:return
	prompt("LB / RB" if prefs.pad else "Q / E","Category",Vector2(-112,288),BONE,169.)
	prompt("D-pad" if prefs.pad else "Up / Down","Select",Vector2(72,288),BONE,177.)
	if section==Section.KEYBOARD:
		prompt("A" if prefs.pad else "Enter","Rebind",Vector2(250,288),BONE,139.)
		if not prefs.pad:prompt("Backspace","Reset keys",Vector2(386,288),BONE,190.)
	else:prompt("A" if prefs.pad else "Left / Right","Change",Vector2(262,288),BONE,207.)

func _process(dt:float):
	if not island.ready_to_play:return
	elapsed+=dt
	if island.game.paused:
		pause_open=1. if prefs.still else minf(1.,pause_open+dt/.17)
	else:
		pause_open=0.
		help_open=false
		pause_hot=0
		cursors.erase("pause")
	update_status(dt)
	var hud=island.game.hud
	var active:bool=island.menu_open() and not island.game.paused and island.player.health>0.
	if not active:
		settings=false
		prefs.listening=false
	var target:="options" if settings else ("map" if hud.large else "pack")
	if active and target!=page:
		page=target
		page_age=0.
		if page=="map":open_chart()
	page_age+=dt
	journal=move_toward(journal,1. if active else 0.,1. if prefs.still or island.player.health<=0. or island.game.paused else dt/(.24 if active else .17))
	$Journal.visible=journal>0.
	if journal>0.:
		update_pack(dt)
		var a:=smoothstep(0.,1.,journal)
		var bounds:=size*(1.-2.*prefs.inset)
		sheet_scale=minf(minf(bounds.x/1160.,bounds.y/640.),minf(size.x/1280.,size.y/720.)*prefs.scale_factor)
		sheet_center=size*.5+Vector2(0,(1.-a)*10.*sheet_scale)
		$Journal.modulate.a=a
		var bg:TextureRect=$Journal/Wash
		bg.material.set_shader_parameter("atlas",page=="map")
		bg.material.set_shader_parameter("inventory",page=="pack")
		bg.material.set_shader_parameter("shade",.55 if prefs.contrast else 1.)
		var plate:TextureRect=$Journal/Wash/Plate
		plate.visible=page=="pack" and category==3
		plate.material.set_shader_parameter("contrast",prefs.contrast)
		if page=="pack":lay_pack(dt)
		else:
			for stone in stones:stone.hide()
		map_window.visible=page=="map"
		if page=="map":lay_chart(dt)
		else:
			dragging=false
			map_pointer=Vector2.INF
		$Journal/Sheet.modulate.a=1. if prefs.still else .58+.42*smoothstep(0.,.15,page_age)
		$Journal/Sheet.queue_redraw()
	else:
		page=""
		cursors.erase("landmark")
		cursors.erase("legend")
		map_pointer=Vector2.INF
		dragging=false
	queue_redraw()

func draw_sheet():
	if journal<=0.:return
	panel=true
	h=$Journal/Sheet
	h.draw_set_transform(sheet_center,0.,Vector2.ONE*sheet_scale)
	on_paper=page=="map"
	if page=="map":
		atlas()
		chart_guide()
	elif page=="pack":
		inventory()
	else:options()
	if page!="map":
		prompt("B" if prefs.pad else "Esc","Cancel" if page=="options" and prefs.listening else "Close",CLOSE.position+Vector2(5,24),BONE,115.)
	on_paper=false

func _draw():
	if not island.ready_to_play or journal>=1.:return
	h=self
	panel=false
	on_paper=false
	var ui_scale:=minf(size.x/1280.,size.y/720.)*prefs.scale_factor
	h.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*ui_scale)
	var area:=size/ui_scale
	var m:=area*.5
	rail_inset=area*prefs.inset
	if island.game.paused:
		draw_pause(area)
		return
	if island.player.health<=0.:
		h.draw_texture_rect(FRAME,Rect2(Vector2.ZERO,area),false)
		mark(24,m-Vector2(0,143),86.,GOLD)
		text("The island kept you.",m,50,BONE,true,true)
		flower(m+Vector2(0,26),136.)
		prompt("Enter","Return at dawn with your keepsakes",m+Vector2(-171,71),GOLD,390.)
		return
	exploration(area,rail_inset)

# All pause hit tests and rendering share the same left anchor in logical points.
func pause_origin(area:Vector2)->Vector2:
	var half_width:=223. if help_open else 145.
	return Vector2(maxf(area.x*.19,area.x*prefs.inset+half_width),area.y*.5+14.)

func pause_row(i:int)->Rect2:
	return Rect2(-145,-81+i*62,290,60)

func pause_command(event:InputEvent,key:int)->int:
	if event is InputEventJoypadButton and event.pressed:
		prefs.pad=true
		match event.button_index:
			JOY_BUTTON_DPAD_UP:key=KEY_UP
			JOY_BUTTON_DPAD_DOWN:key=KEY_DOWN
			JOY_BUTTON_A:key=KEY_ENTER
			JOY_BUTTON_B:key=KEY_ESCAPE
	elif event is InputEventMouse or key:
		prefs.pad=false
	if event is InputEventMouse:
		var factor:=minf(size.x/1280.,size.y/720.)*prefs.scale_factor
		var at:Vector2=event.position/factor-pause_origin(size/factor)
		var click:bool=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and pause_open>=.9
		if help_open:
			if click:key=KEY_ESCAPE
		else:
			for i in PAUSE_KEYS.size():
				if pause_row(i).has_point(at):
					pause_hot=i
					if click:key=PAUSE_KEYS[i]
					break
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and pause_open>=.9:
		key=KEY_ESCAPE if help_open else PAUSE_KEYS[pause_hot]
	elif not help_open and key in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
		pause_hot=wrapi(pause_hot+(-1 if key in [KEY_UP,KEY_W] else 1),0,PAUSE_KEYS.size())
		click_sound()
		return 0
	if key==KEY_C or (help_open and key==KEY_ESCAPE):
		help_open=not help_open
		return 0
	return key

func draw_pause(area:Vector2):
	var a:=smoothstep(0.,1.,pause_open)
	var m:=pause_origin(area)
	# Fade the shade to the right of the text, keeping the scene in view.
	var edge:=m.x+(208. if help_open else 120.)
	var near:=Color(Color.BLACK,a*(.92 if prefs.contrast else .78))
	var far:=Color(Color.BLACK,.40*a)
	h.draw_rect(Rect2(0.,0.,edge,area.y),near)
	h.draw_polygon(PackedVector2Array([Vector2(edge,0),Vector2(area.x,0),area,Vector2(edge,area.y)]),
		PackedColorArray([near,far,far,near]))
	on_paper=true
	var ivory:=Color(BONE,a)
	var amber:=Color(GOLD,a)
	if help_open:
		text("Controls",m-Vector2(0,151),48,ivory,true,true)
		flower(m-Vector2(0,130),102.,a)
		var keys:=[prefs.glyph(0),prefs.glyph(1),prefs.glyph(3),prefs.glyph(2),"E","C","F","R","Space","Shift","Ctrl","LS" if prefs.pad else "Tab"]
		var names:=["Inventory","Map","Eat","Reveal HUD","Search","View","Drive","Recover 4×4","Jump","Sneak","Sprint","Settings"]
		if island.train.riding:
			keys=["1","2","3","Space","T","R","E","C","F","V","Wheel",prefs.glyph(2)]
			names=["Reverse","Neutral","Forward","Brake","Add coal","Boost","Walk / window","Camera","Leave at rest","Refill","Throttle","Train guide"]
		for i in keys.size():
			prompt(keys[i],names[i],m+Vector2(-212+238*(i%2),-101+39*(i/2)),ivory,218.)
		if not island.train.riding:text("Walk into rocks to climb",m+Vector2(0,143),18,ivory,true)
		prompt("B" if prefs.pad else "Esc","Back",m+Vector2(-44,179),ivory)
	else:
		text("Paused",m-Vector2(0,165),64,ivory,true,true)
		flower(m-Vector2(0,127),144.,a)
		moving_picker("pause",m+pause_row(pause_hot).get_center(),255.,58.,a)
		for i in 4:
			var center:=m+pause_row(i).get_center()
			text(["Resume","Controls","Save & leave","Quit game"][i],center+Vector2(0,9),36,amber if i==pause_hot else ivory,true,true,245.)
		if island.game.hud.timer>0. and island.game.hud.message=="Save failed":
			text("Save failed",m+Vector2(0,191),18,Color(BLOOD,a),true)
	on_paper=false
