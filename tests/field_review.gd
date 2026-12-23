extends "res://tests/character_lighting.gd"
# Matched sandbox cameras. Only pause input and world simulation. HUD time runs.
func location(label:String):
	if who!="finch" or label!="day":return
	game.hud.show()
	var s=game.sandbox
	var p=s.player
	var ui=s.display
	s.weather=1
	s.clock=45.
	p.memory=3
	s.light_cycle()
	if "--instruments" in options:
		await vehicle_review()
		return
	game.walker=Vector2(-20,182)
	game.view_yaw=-.25
	game.pitch=-.1
	s.foot_view.facing=game.view_yaw
	s.foot_view.last=Vector3.INF
	s.focus=s.nearest()
	for i in 65:game.update_camera(DT)
	await shot("quay")
	if "--matrix" in options:
		var esc:=InputEventKey.new()
		esc.pressed=true
		esc.physical_keycode=KEY_ESCAPE
		deliver(esc)
		check(game.paused,"Escape opens the pause menu")
		for i in 4:await process_frame
		check(ui.pause_open>0. and ui.pause_open<1.,"Pause menu fades in")
		await shot("pause")
		check(ui.pause_open==1.,"Pause menu finishes fading in")
		var arrow:=InputEventKey.new()
		arrow.pressed=true
		arrow.physical_keycode=KEY_DOWN
		deliver(arrow)
		check(ui.pause_hot==1,"Keyboard moves the pause picker")
		arrow.physical_keycode=KEY_UP
		deliver(arrow)
		check(ui.pause_hot==0,"Return to Resume")
		var button:=InputEventMouseButton.new()
		button.pressed=true
		button.button_index=MOUSE_BUTTON_LEFT
		var factor:float=minf(ui.size.x/1280.,ui.size.y/720.)*ui.prefs.scale_factor
		button.position=ui.size*.5
		deliver(button)
		check(game.paused and not ui.help_open,"Center of the scene is outside the menu")
		button.position=(ui.pause_origin(ui.size/factor)+ui.pause_row(1).get_center())*factor
		check(button.position.x<ui.size.x*.3,"Pause controls stay on the left")
		deliver(button)
		check(ui.help_open and game.paused,"Click Controls without unpausing")
		await shot("controls")
		deliver(esc)
		check(not ui.help_open,"Escape returns to pause menu")
		arrow.physical_keycode=KEY_ENTER
		deliver(arrow)
		check(ui.help_open,"Enter selects Controls")
		deliver(esc)
		deliver(esc)
		check(not game.paused,"Escape resumes from pause")
		await process_frame
		await process_frame
		ui.prefs.choices[4]=1
		deliver(esc)
		await process_frame
		await process_frame
		check(ui.pause_open==1.,"Reduced motion skips the fade")
		check(ui.pause_hot==0,"Reopening selects Resume")
		var joy:=InputEventJoypadButton.new()
		joy.pressed=true
		joy.button_index=JOY_BUTTON_DPAD_UP
		deliver(joy)
		check(ui.pause_hot==3,"D-pad moves up and wraps")
		joy.button_index=JOY_BUTTON_DPAD_DOWN
		deliver(joy)
		check(ui.pause_hot==0,"D-pad returns to Resume")
		joy.button_index=JOY_BUTTON_A
		deliver(joy)
		check(not game.paused,"A resumes play")
		ui.prefs.pad=false
		ui.prefs.choices[4]=0
		p.health=0.
		await shot("death")
		p.health=100.
		ui.previous_hp=100.
		ui.injury=0.
		ui.trail=100.
	for step in [["chapter",8.6],["return",5.9],["objective",2.]]:
		s.intro=step[1]
		await shot(step[0])
	s.intro=0.
	game.hud.notice("Tide locket    /    Curse 76%")
	await shot("notice")
	game.hud.timer=0.
	s.pack=true
	p.food=0
	await shot("empty")
	p.food=2
	p.gear=["Shiv","Bow"]
	p.keepsakes=["Tide","Ember","Tide","Tide","Pearl"]
	await shot("collection")
	if "--matrix" in options:
		check(not ui.action_rect(3).has_area(),"Inventory omits the quick ration button")
		press(KEY_TAB)
		check(ui.settings and not s.pack and not game.hud.large,"Settings replaces Inventory")
		press(KEY_ESCAPE)
		check(not s.menu_open(),"Close Settings directly to gameplay")
		press(KEY_M)
		check(game.hud.large and not s.pack and not ui.settings,"M opens the standalone map")
		press(KEY_I)
		check(s.pack and not game.hud.large,"Return to Inventory from Map")
		mouse(ui.group_rect(1).get_center(),true)
		check(ui.category==1 and ui.selection==0,"Filter to keepsakes with mouse")
		await shot("keepsakes")
		check(ui.stones[0].visible and not ui.stones[3].visible,"Hide supplies in keepsakes")
		press(KEY_3)
		check(ui.category==2 and ui.selection==3,"Filter to supplies with keyboard")
		await shot("ration")
		var hunger_before:float=p.hunger
		mouse(ui.action_rect(0).get_center(),true)
		check(p.food==1 and p.hunger>hunger_before,"Use a selected ration from Inventory")
		p.food=2
		p.hunger=hunger_before
		mouse(ui.tile(5).get_center(),true)
		check(ui.selection==5,"Click filtered bow in the first row")
		await shot("supplies")
		press(KEY_2)
		press(KEY_RIGHT)
		press(KEY_1)
		check(ui.category==0 and ui.selection==0,"Wrap within the row and restore all items")
		press(KEY_M)
		check(game.hud.large and not s.pack,"M replaces Inventory")
		press(KEY_I)
		check(s.pack and not game.hud.large,"I replaces the map")
	p.bind_charm("Tide")
	p.bind_charm("Tide")
	await shot("partial")
	p.bind_charm("Tide")
	await shot("complete")
	ui.selection=4
	await shot("gear")
	s.pack=false
	game.hud.large=true
	await shot("map")
	check(ui.map_window.size.is_equal_approx(ui.size),"Terrain fills the viewport")
	check(ui.zoom>2. and not ui.legend_open,"Open on the local area with the legend tucked away")
	if "--matrix" in options:
		check(ui.pins[0].at==s.actor(),"Player pin at live position")
		check(ui.pins[6].at==s.train.position_2d(),"Train pin at live position")
		check(is_equal_approx(ui.target_angle(),-game.camera.rotation.y),"Compass follows the view on the player row")
		press(KEY_TAB)
		check(ui.settings and not game.hud.large,"Tab replaces the map")
		press(KEY_M)
		check(game.hud.large and not ui.settings,"M replaces Settings")
		for i in 3:
			press(KEY_Q)
			mouse(ui.legend_rect(6+i).get_center(),true)
			check(ui.chosen==6+i,"Select train, water tower and truck from the key")
		mouse(ui.guide_rect(5).get_center(),true)
		check(ui.legend_open,"Click to open map legend")
		await shot("legend")
		mouse(ui.legend_rect(ui.case_start()).get_center(),true)
		check(ui.chosen>=ui.case_start(),"The supply key locates an available case")
		var nearest:float=s.actor().distance_to(ui.pins[ui.chosen].at)
		for c in s.cases:
			if not c.taken and not c.loose:
				check(nearest<=s.actor().distance_to(c.point),"The selected case is nearest to the player")
		press(KEY_Q)
		mouse(ui.legend_rect(0).get_center(),true)
		check(ui.chosen==0,"Return the picker to the player")
		mouse(ui.guide_rect(0).get_center(),true)
		check(ui.goal_zoom>1. and ui.goal_focus==s.actor(),"Click to center on the player")
		mouse(ui.guide_rect(4).get_center(),true)
		check(ui.goal_zoom==1. and ui.goal_focus==Vector2.ZERO,"Click to reset the view")
		for i in s.SITES.size():
			var site=s.SITES[i]
			check(ui.pins[i+1].at==Vector2(site[1],site[2]),"Chart coordinates for "+site[0])
		press(KEY_Q)
		mouse(ui.legend_rect(1).get_center(),true)
		check(ui.chosen==1,"Choose landmark from the list")
		var direction:Vector2=s.actor().direction_to(ui.pins[1].at)
		check(Vector2.UP.rotated(ui.target_angle()).is_equal_approx(direction),"Compass points toward the chosen landmark")
		await shot("map-chapel")
		check(absf(angle_difference(ui.needle,ui.target_angle()))<.001,"Compass needle settles on the bearing")
		press(KEY_T)
		press(KEY_ESCAPE)
		await shot("tracking")
		check(not s.menu_open() and ui.tracked(1),"Carry a tracked bearing into play")
		press(KEY_M)
		await process_frame
		await process_frame
		pad(JOY_BUTTON_RIGHT_STICK)
		check(ui.destination.is_empty(),"Clear bearing from the player marker")
		press(KEY_F)
		check(ui.chosen==0 and ui.goal_focus.is_equal_approx(s.actor()),"Center chart on player")
		press(KEY_SPACE)
		await shot("overview")
		mouse(ui.pins[3].pos,true)
		check(ui.chosen==3,"Select cabin with mouse")
		pad(JOY_BUTTON_RIGHT_SHOULDER)
		pad(JOY_BUTTON_DPAD_DOWN)
		await shot("chart-detail")
		check(ui.focus_at.y>10. and ui.zoom>1.2,"Pan and zoom chart")
		pad(JOY_BUTTON_A)
		check(ui.chosen==4,"Next landmark with gamepad")
		pad(JOY_BUTTON_X)
		check(ui.goal_zoom==1. and ui.goal_focus==Vector2.ZERO,"Reset chart")
		press(KEY_EQUAL)
		press(KEY_RIGHT)
		check(ui.goal_zoom>1. and ui.goal_focus.x>0.,"Keyboard chart controls")
		press(KEY_SPACE)
		press(KEY_EQUAL)
		for j in 20:await process_frame
		var from:Vector2=ui.goal_focus
		mouse(Vector2.ZERO)
		var motion:=InputEventMouseMotion.new()
		motion.relative=Vector2(32,0)
		motion.position=ui.sheet_center+motion.relative
		s.handle(motion)
		check(ui.goal_focus.x<from.x,"Mouse drag pans chart")
		var up:=InputEventMouseButton.new()
		up.position=motion.position
		up.button_index=MOUSE_BUTTON_LEFT
		s.handle(up)
		press(KEY_SPACE)
	game.hud.large=false
	p.circle.clear()
	p.keepsakes.clear()
	p.health=18.
	p.hunger=12.
	await shot("warning")
	p.health=100.
	p.hunger=84.
	game.walker=TRAIL
	game.view_yaw=-1.07
	s.foot_view.facing=game.view_yaw
	s.foot_view.last=Vector3.INF
	s.focus=null
	for i in 65:game.update_camera(DT)
	for time in [121.,330.,390.]:
		s.clock=time
		s.light_cycle()
		await shot("woods-"+str(int(time)))
	await vehicle_review()
	if "--matrix" in options:await matrix()

func vehicle_review():
	var s=game.sandbox
	var ui=s.display
	var full:bool="--matrix" in options or "--instruments" in options
	s.clock=127.
	s.light_cycle()
	if full:await truck_instruments()
	s.train.board()
	game.update_camera(DT)
	await shot("cab")
	if full:
		press(KEY_O)
		await shot("rail-guide")
		ui.reveal=0.
		await rail_instruments()

func truck_instruments():
	var ui=game.sandbox.display
	var old_orbit:float=game.orbit_delay
	var old_view:float=game.view_yaw
	var old_pitch:float=game.pitch
	var old_steer:float=game.steer
	var old_range:float=game.low_range
	var old_speed:float=game.speed
	var old_reveal:float=ui.reveal
	game.driving=true
	game.view_yaw=game.yaw+.45
	game.orbit_delay=3.
	game.pitch=-.24
	game.speed=13.
	game.steer=.5
	game.low_range=0.
	game.car.animate(game.speed,game.steer,false,false,0.)
	for i in 50:game.update_camera(DT)
	check(ui.angle_reading(-12.2,"L","R")=="L12°" and ui.angle_reading(.1,"L","R")=="0°","Steering sign and centre")
	check(is_equal_approx(ui.dial_angle(50.,100.),deg_to_rad(270.)),"Truck speed scale midpoint")
	await shot("truck")
	game.speed=-2.
	game.low_range=1.
	game.steer=-.75
	game.car.animate(game.speed,game.steer,false,false,0.)
	ui.reveal=4.
	game.update_camera(DT)
	await shot("truck-reverse")
	game.driving=false
	game.orbit_delay=old_orbit
	game.view_yaw=old_view
	game.pitch=old_pitch
	game.speed=old_speed
	game.low_range=old_range
	game.steer=old_steer
	game.car.animate(old_speed,old_steer,false,false,0.)
	ui.reveal=old_reveal

func rail_instruments():
	var t=game.sandbox.train
	var ui=game.sandbox.display
	check(is_equal_approx(ui.dial_angle(0.,t.TOP_SPEED),deg_to_rad(125.)),"Dial rests at zero")
	check(is_equal_approx(ui.dial_angle(-t.CRUISE_SPEED,t.TOP_SPEED),deg_to_rad(328.)),"Reverse uses ground speed magnitude")
	check(is_equal_approx(ui.dial_angle(t.TOP_SPEED,t.TOP_SPEED),deg_to_rad(415.)),"Dial reaches full scale")
	check(is_equal_approx(ui.resource_angle(-.1),deg_to_rad(161.)),"Small hands stop at zero")
	check(is_equal_approx(ui.resource_angle(.5),deg_to_rad(270.)),"Half full points straight up")
	check(is_equal_approx(ui.resource_angle(1.1),deg_to_rad(379.)),"Small hands stop at full scale")
	var old_pressure:float=t.pressure
	var old_heat:float=t.heat
	var old_coal:int=t.coal
	var old_water:float=t.water
	var old_controls:float=t.controls
	t.set_view(false)
	t.look=.42
	t.pitch=-.34
	t.controls=0.
	t.set_lever(1)
	t.regulator=.7
	t.speed=t.CRUISE_SPEED*t.regulator
	t.pose(.4)
	game.update_camera(DT)
	await shot("cruise")
	t.regulator=1.
	t.speed=t.TOP_SPEED
	t.turbo=true
	t.water=7.
	t.pressure=38.
	t.heat=.85
	t.coal=0
	ui.prefs.choices=[1,2,2,1,1,2,1]
	ui.reveal=5.
	await shot("rail-danger")
	ui.reveal=0.
	ui.prefs.choices=[2,1,0,0,0,0,0]
	t.pressure=old_pressure
	t.heat=old_heat
	t.coal=old_coal
	t.water=old_water
	t.turbo=false
	t.set_lever(-1)
	t.speed=-t.CRUISE_SPEED
	await shot("rail-reverse")
	ui.prefs.choices[0]=0
	t.set_view(true)
	t.controls=old_controls
	t.speed=0.
	t.regulator=0.
	t.set_lever(0)

func shot(label:String):
	for i in 38:await process_frame
	await record(label)

# The capture scene ignores live inputs. Enable only this synchronous dispatch.
func deliver(event:InputEvent):
	var previous:bool=game.inspecting
	game.inspecting=false
	game._unhandled_input(event)
	game.inspecting=previous

func pad(code:int):
	var e:=InputEventJoypadButton.new()
	e.pressed=true
	e.button_index=code
	game.sandbox.handle(e)

func press(code:Key):
	var e:=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=code
	game.sandbox.handle(e)

func matrix():
	var s=game.sandbox
	var p=s.player
	var ui=s.display
	s.train.park()
	s.landfall()
	game.update_camera(DT)
	s.focus=s.nearest()
	ui.selection=0
	p.keepsakes=["Tide","Tide","Tide","Ember","Pearl"]
	ui.elapsed=26.
	ui.injury=0.
	ui.food_change=0.
	ui.changed=0.
	await shot("quiet")
	press(KEY_O)
	check(ui.reveal>0. and not s.menu_open(),"O recalls the HUD")
	await shot("reveal")
	pad(JOY_BUTTON_Y)
	await shot("controller")
	for group in [1,2,3,0]:
		pad(JOY_BUTTON_LEFT_SHOULDER)
		check(ui.category==group and ui.in_group(ui.selection),"Cycle categories on controller")
	check(ui.selection==0,"Return from Ward to the selected locket")
	press(KEY_4)
	await shot("ward")
	pad(JOY_BUTTON_A)
	for i in 7:await process_frame
	await record("transfer")
	pad(JOY_BUTTON_A)
	pad(JOY_BUTTON_A)
	await shot("pad-full")
	check(p.amplified and ui.feedback.is_empty(),"Ward displays its active protection once")
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	if p.circle.size()!=2:failed=true
	press(KEY_1)
	pad(JOY_BUTTON_B)
	pad(JOY_BUTTON_LEFT_STICK)
	check(ui.settings and not s.pack and not game.hud.large,"Stick opens Settings directly")
	check(ui.section==ui.Section.GAME and ui.prefs.focus==0,"Settings opens on Graphics")
	await shot("game-settings")
	pad(JOY_BUTTON_DPAD_DOWN)
	pad(JOY_BUTTON_DPAD_RIGHT)
	check(s.weather==2 and game.sky.hour==2,"Change sky on controller")
	mouse(ui.row(1).position+Vector2(310,29),true)
	check(s.weather==1 and game.sky.hour==1,"Restore sky with the left arrow")
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(ui.section==ui.Section.INTERFACE,"Shoulder opens Interface")
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(ui.section==ui.Section.KEYBOARD,"Shoulder opens Keyboard")
	pad(JOY_BUTTON_LEFT_SHOULDER)
	pad(JOY_BUTTON_B)
	check(not s.menu_open(),"B closes standalone Settings")
	press(KEY_TAB)
	check(ui.settings and s.blocked() and not s.pack and not game.hud.large,"Tab opens Settings directly and blocks movement")
	await shot("options")
	mouse(ui.row(2).position+Vector2(ui.TRACK_START+ui.TRACK_WIDTH,29),true)
	check(ui.prefs.choices[2]==2,"Select maximum text size")
	mouse(ui.row(2).position+Vector2(ui.TRACK_START,29),true)
	check(ui.prefs.choices[2]==0,"Restore text size")
	mouse(ui.section_rect(ui.Section.KEYBOARD).get_center(),true)
	check(ui.section==ui.Section.KEYBOARD and ui.prefs.focus==0,"Click Keyboard to show bindings")
	await shot("keyboard")
	press(KEY_ENTER)
	press(KEY_TAB)
	check(ui.prefs.listening and not ui.prefs.keys.has(KEY_TAB),"Tab stays reserved for Settings")
	press(KEY_ESCAPE)
	press(KEY_Q)
	check(ui.section==ui.Section.INTERFACE and ui.prefs.focus==0,"Return to Interface")
	press(KEY_TAB)
	check(not s.menu_open(),"Tab closes Settings to gameplay")
	press(KEY_I)
	for dims in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(1470,956),Vector2i(1440,900),Vector2i(2560,1080)]:
		view.size=dims
		var key:="size-"+str(dims.x)+"-"+str(dims.y)
		ui.prefs.choices=[1,2,2,1,1,2,1] if dims.x==1280 or dims.x==1470 else [1,1,0,0,0,0,0]
		await shot(key+"-pack")
		if dims.x==1280 or dims.x==2560 and dims.y==1080:
			press(KEY_M)
			await shot(key+"-map")
			check(ui.map_window.size.is_equal_approx(ui.size),"Responsive map size at "+key)
			press(KEY_TAB)
			await shot(key+"-settings")
			press(KEY_I)
			press(KEY_4)
			await shot(key+"-ward")
			press(KEY_1)
			await process_frame
		var old:int=p.circle.size()
		mouse(ui.tile(1).get_center())
		check(ui.selection==1,"Select Ember at "+key)
		mouse(ui.action_rect(0).get_center())
		check(p.circle.size()==old+1 and p.circle.back()=="Ember","Bind from mouse action at "+key)
		press(KEY_4)
		mouse(ui.socket(old))
		press(KEY_1)
		check(p.circle.size()==old,"Release the clicked socket at "+key)
		mouse(ui.tile(0).get_center())
		check(ui.selection==0,"Return to the Tide stack at "+key)
		press(KEY_I)
		await shot(key+"-hud")
		press(KEY_I)
	press(KEY_I)
	ui.prefs.choices[0]=2
	ui.reveal=0.
	s.focus=null
	await shot("minimal")
	p.health=20.
	p.hunger=15.
	p.keepsakes.clear()
	p.circle.clear()
	await shot("minimal-danger")
	press(KEY_TAB)
	press(KEY_E)
	press(KEY_ENTER)
	press(KEY_K)
	press(KEY_ESCAPE)
	press(KEY_K)
	check(s.pack,"Open with remapped key")
	press(KEY_K)
	check(not s.pack,"Close with remapped key")
	press(KEY_I)
	check(not s.pack,"Retired shortcut should not open the pack")
	var saved=preload("res://scripts/sandbox/field/preferences.gd").new()
	saved.setup(folder)
	check(saved.keys[0]==KEY_K,"Key survives preference reload")
	press(KEY_TAB)
	press(KEY_BACKSPACE)
	press(KEY_ESCAPE)
	press(KEY_I)
	check(s.pack,"Defaults restore the inventory shortcut")
	press(KEY_I)
	check(not s.pack,"Defaults restored")
	var start:=Time.get_ticks_usec()
	for i in 120:ui.update_status(DT)
	print("Status update CPU mean, excluding drawing (us) ",(Time.get_ticks_usec()-start)/120.)
	print("Field review failures ",int(failed))

func mouse(at:Vector2,release:=false):
	var ui=game.sandbox.display
	var e:=InputEventMouseButton.new()
	e.position=ui.sheet_center+at*ui.sheet_scale
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	game.sandbox.handle(e)
	if release:
		e.pressed=false
		game.sandbox.handle(e)

func check(ok:bool,description:String):
	if not ok:
		failed=true
		push_error(description)

func together():
	pass
