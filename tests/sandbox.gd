extends SceneTree
var failures:=0
func _initialize():call_deferred("run")

func check(ok:bool,description:String):
	if not ok:
		failures+=1
		push_error(description)

func press(s,key:Key):
	var e:=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=key
	s.handle(e)

func run():
	var state=root.get_node("GameState")
	var folder:=OS.get_environment("ALDER_TEST_DIR")
	if not OS.has_feature("editor") or not folder.is_absolute_path() or state.directory!=folder or not DirAccess.get_files_at(folder).is_empty():
		push_error("Run with an empty ALDER_TEST_DIR")
		quit(1)
		return
	check(state.create_new_game("June",0) and state.save.get_value("trip","sandbox",false),"Default to sandbox")
	var world=load("res://sandbox.tscn").instantiate()
	root.add_child(world)
	world.set_process(false)
	world.set_physics_process(false)
	var s=world.sandbox
	world.session=state
	check(world.survival==null and world.mercy==null and world.haunting==null and not world.driving,"Independent start")
	check(s.focus==s.cases[0] and not s.night,"Starting cache")
	for c in s.cases:
		var reachable:=false
		for j in 16:
			var pos:Vector2=c.point+Vector2.from_angle(j*TAU/16.)*1.45
			if world.can_walk(pos) and absf(world.land.height(pos)-c.position.y)<1.5:reachable=true
		check(reachable,"Walkable approach to "+str(c.index))
	press(s,KEY_E)
	s.advance(.8)
	check(s.cases[0].opened and not s.cases[0].taken,"Open without taking")
	press(s,KEY_E)
	s.advance(.2)
	check(s.hand.visible and s.player.curse==96.,"Wait for grasp")
	s.advance(.2)
	check(s.player.curse==84. and s.cases[0].taken,"Reduce curse at contact")
	s.advance(.4)
	press(s,KEY_E)
	check(not s.hand.visible and s.player.keepsakes.size()==1,"No duplicate loot")
	var before:float=s.player.hunger
	s.advance(12.)
	check(s.player.hunger<before and s.director.active==null,"Hunger during safe day")
	press(s,KEY_B)
	check(s.player.hunger>before and s.player.food==0,"Eat")
	s.hurt(10.)
	check(s.player.health==100.,"Daytime immunity to supernatural damage")
	s.clock=s.DUSK-.1
	s.advance(.2)
	check(s.night and s.torch.visible,"Nightfall")
	var both:Dictionary=s.director.types.duplicate()
	for id in both:
		s.director.types={id:both[id]}
		s.director.delay=0.
		s.advance(.1)
		check(s.director.active!=null,"Spawn "+str(id))
		if s.director.active:
			s.director.active.position=world.land.at(s.actor())
			var hp:float=s.player.health
			s.advance(.1)
			check(s.player.health<hp and s.director.active==null,"Night effect "+str(id))
	s.director.types=both
	s.director.delay=0.
	s.advance(.1)
	var cache
	for c in s.cases:
		if c.kind=="Ration":cache=c;break
	cache.remove_item()
	s.clock=s.CYCLE-.05
	s.advance(.1)
	check(not s.night and not s.director.active and not s.torch.visible and s.day==2,"Dawn cleanup")
	check(not cache.taken and s.cases[0].taken,"Only food regenerates")
	s.player.hunger=0.
	s.player.health=1.
	s.advance(1.)
	check(s.player.health==0.,"Starvation")
	press(s,KEY_ENTER)
	check(s.player.health==100. and s.day==3 and s.player.curse==84.,"Recovery")
	check(state.checkpoint(world) and state.load_slot(0),"Save and reload")
	var saved:Dictionary=state.save.get_value("trip","sandbox_data",{})
	check(saved==s.snapshot(),"Preserve loot, clock, memory and inventory")
	# Mixed relics provide ordinary protection. Only matching trios amplify it.
	s.player.keepsakes.append_array(["Tide","Tide","Pearl"])
	press(s,KEY_I)
	press(s,KEY_E)
	press(s,KEY_E)
	press(s,KEY_RIGHT)
	press(s,KEY_RIGHT)
	press(s,KEY_E)
	check(not s.player.amplified and s.player.curse==48.,"Mixed circle")
	press(s,KEY_R)
	press(s,KEY_LEFT)
	press(s,KEY_LEFT)
	press(s,KEY_E)
	check(s.player.amplified and s.player.curse==24.,"Matching trio")
	press(s,KEY_X)
	check(s.drops.is_empty(),"Bound copies cannot drop")
	press(s,KEY_R)
	press(s,KEY_X)
	check(s.drops.size()==1 and s.player.curse==60.,"Release and discard")
	check(state.load_slot(0) and state.save.get_value("trip","sandbox_data")==s.snapshot(),"Persist circle and drop")
	press(s,KEY_I)
	press(s,KEY_E)
	s.advance(.85)
	check(s.drops.is_empty() and s.player.count("Tide")==1,"Recover dropped item")
	var rock:=Vector2(-6.026287,-137.0951)
	check(world.ground_at(rock)>world.land.height(rock)+.65,"Support on real crag")
	check(world.can_walk(rock,true) and world.can_drive(rock,0.),"Crag accessible on foot and by truck")
	world.session=null
	world.queue_free()
	await create_timer(.3).timeout
	print("Sandbox failures ",failures)
	quit(1 if failures else 0)
