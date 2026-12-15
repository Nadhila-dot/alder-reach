extends SceneTree
var failures:=0
func check(ok:bool,message:String):
	if not ok:
		failures+=1
		if failures<20:push_error(message)

func _initialize():
	call_deferred("run")

func press(key:Key,down:bool):
	var e:=InputEventKey.new()
	e.pressed=down
	e.keycode=key
	e.physical_keycode=key
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func offroad_trip(game):
	# Leave the road just beyond spawn, crossing the rocks on the
	# lakeside shoulder. Use the actual input, tires and suspension.
	var trail:PackedVector3Array=game.land.trails[0]
	var start:=Vector2(trail[1].x,trail[1].z)
	var along:=trail[2]-trail[1]
	game.here=start
	game.yaw=atan2(along.z,-along.x)
	game.align_car(1.)
	press(KEY_W,true)
	for i in 240:
		game._physics_process(1./60.)
		if game.here.distance_to(start)>=19. or game.speed<=0.:break
	press(KEY_W,false)
	check(game.here.distance_to(start)>=19.,"Cross the rocky shoulder")
	press(KEY_SPACE,true)
	for i in 50:game._physics_process(1./60.)
	press(KEY_SPACE,false)
	check(game.speed==0. and game.land.road(game.here)>15.,"Park off road")
	game.switch_mode()
	check(not game.driving,"Get out to explore")
	game.switch_mode()
	check(game.driving,"Re-enter off road")
	press(KEY_S,true)
	for i in 300:
		game._physics_process(1./60.)
		if game.here.distance_to(start)<.17:break
	press(KEY_S,false)
	check(game.here.distance_to(start)<.17,"Reverse back across rocks")
	game.recover()

func steep_climb(game):
	# The north face rises over 18 metres in six horizontal metres.
	# Start from rest with either end of the truck facing uphill.
	for reverse in [false,true]:
		game.here=Vector2(0.,-181.)
		game.yaw=PI if reverse else 0.
		game.speed=0.
		game.align_car(1.)
		var base:float=game.car.position.y
		var throttle:=KEY_S if reverse else KEY_W
		press(throttle,true)
		for i in 600:
			game._physics_process(1./60.)
			if game.here.y<=-187. or game.speed==0.:break
		press(throttle,false)
		check(game.car.position.y>base+17.,"Keep climbing the north face")
		check(game.low_range>.95 and absf(game.speed)>1. and absf(game.speed)<3.,"Crawl on steep terrain")
		check(game.car.transform.is_finite(),"Steep suspension")
	game.recover()
	check(game.low_range==0.,"Normal gearing on recovery")

func obstacle_clearance(game):
	# Isolate the obstacle height from the surrounding forest.
	var natural:Dictionary=game.land.cells
	game.land.cells={}
	game.here=game.SPAWN
	game.yaw=0.
	game.align_car(1.)
	var tire:Node3D=game.car.tires[0]
	var initial:=tire.global_position.y
	var rock:=Vector2(tire.global_position.x,tire.global_position.z)
	var ground:float=game.land.height(rock)
	game.land.obstacle(rock,.68,ground+.46)
	check(game.can_drive(game.here,0.),"Small rock blocks truck")
	check(not game.land.clear(rock,.31,ground+.22),"Walking collision changed")
	game.align_car(1.)
	check(tire.global_position.y>initial+.25,"Wheel must ride up over rock")
	game.land.obstacle(rock,1.,ground+1.15)
	check(not game.can_drive(game.here,0.),"Boulder collision")
	game.land.cells=natural
	for p in [Vector2(-67.2,97.),Vector2(22.,-116.6),Vector2(13.,0.),Vector2(game.land.LIMIT+1.,0.)]:
		game.here=p
		check(not game.can_drive(p,0.),"Drove through trunk, rail, lake or boundary at %s"%p)
	game.recover()

func valley_edge(game):
	# The eastern crest used to stop the truck in open terrain.
	game.here=Vector2(201.,141.1)
	game.yaw=-PI*.5
	game.align_car(1.)
	press(KEY_W,true)
	for i in 180:game._physics_process(1./60.)
	press(KEY_W,false)
	check(game.here.x>203.,"Cross the eastern crest")
	game.recover()
	game.here=Vector2(game.land.LIMIT,8.)
	game.yaw=-PI*.5
	game.align_car(1.)
	press(KEY_W,true)
	for i in 10:game._physics_process(1./60.)
	check(game.here.x<=game.land.LIMIT and game.speed==0.,"Stop at the marked edge")
	press(KEY_A,true)
	for i in 161:game._physics_process(1./60.)
	press(KEY_W,false)
	press(KEY_A,false)
	check(game.here.x<game.land.LIMIT-1.,"Steer away from a head-on boundary stop")
	game.recover()

# Find a route from the point back to dry road, respecting bank grade and tree collisions.
func path_to_road(game,start:Vector2,spacing:=.12) -> bool:
	if not game.can_walk(start):return false
	var frontier:Array[Vector2i]=[Vector2i.ZERO]
	var seen:Dictionary={Vector2i.ZERO:true}
	var i:=0
	while i<frontier.size() and i<48000:
		var cell:=frontier[i]
		i+=1
		var pos:=start+Vector2(cell)*spacing
		if game.land.road(pos)<1.48 and game.land.height(pos)>1. and not game.land.BRIDGE.has_point(pos):
			return true
		for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next:Vector2i=cell+step
			if seen.has(next):continue
			var dest:=start+Vector2(next)*spacing
			if not game.can_walk(dest) or absf(game.land.height(pos)-game.land.height(dest))>.205:continue
			seen[next]=true
			frontier.append(next)
	return false

func run():
	var game=load("res://valley.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.switch_mode()
	check(not game.driving and game.can_walk(game.walker),"Exit vehicle")
	game.switch_mode()
	check(game.driving,"Re-enter vehicle")
	press(KEY_W,true)
	for k in 90:
		game._physics_process(1./60.)
		game._process(1./60.)
	check(game.speed>6. and game.here.y<89.,"Accelerate with W")
	press(KEY_D,true)
	for k in 12:game._physics_process(1./60.)
	check(game.yaw<-.025,"Steer with D")
	press(KEY_D,false)
	press(KEY_W,false)
	press(KEY_SPACE,true)
	for k in 60:game._physics_process(1./60.)
	press(KEY_SPACE,false)
	check(game.speed==0.,"Brake")
	press(KEY_S,true)
	for k in 20:game._physics_process(1./60.)
	check(game.speed<0.,"Reverse")
	press(KEY_S,false)
	game.speed=0.
	game.switch_mode()
	var first:Vector2=game.walker
	press(KEY_W,true)
	for k in 24:
		game._physics_process(1./60.)
		game._process(1./60.)
	press(KEY_W,false)
	check(game.walker.distance_to(first)>.95,"Walk forward")
	game.switch_mode()
	check(game.driving,"Return to driver seat")
	game.here=game.SPAWN
	game.speed=9.
	game.switch_mode()
	check(game.driving,"Moving exit lock")
	game.recover()
	check(game.speed==0 and game.here.distance_to(game.SPAWN)<.1,"Return to road")
	offroad_trip(game)
	steep_climb(game)
	obstacle_clearance(game)
	valley_edge(game)
	for trail in game.land.trails:
		var length:=0.
		var samples:=0
		var blocked:=0
		var grade:=0.
		for j in trail.size()-1:
			var v:Vector3=trail[j]
			var ab:Vector3=trail[j+1]-v
			length+=ab.length()
			var bearing:=atan2(-ab.x,-ab.z)
			var n:=ceili(ab.length()/.28)
			for i in n:
				var q:=v+ab*float(i)/n
				var p:=Vector2(q.x,q.z)
				if samples==0:game.here=p
				if not game.can_drive(p,bearing):
					blocked+=1
					check(false,"Blocked at %s (%s)"%[p,game.land.height(p)])
				grade=maxf(grade,absf(game.land.height(p)-q.y))
				game.here=p
				game.yaw=bearing
				game.align_car(.016)
				check(game.car.position.is_finite(),"Suspension invalid")
				samples+=1
		print("Route %.1f m, %d samples, %d blocked, max grade error %.3f m"%[length,samples,blocked,grade])
	check(not game.can_walk(Vector2(13,0)),"Lake bed is off limits")
	check(not game.can_walk(Vector2(-game.land.LIMIT-1.,0)),"Map boundary")
	check(path_to_road(game,game.land.SHELF_END),"Upstream shelf reachable on foot")
	check(path_to_road(game,Vector2(14.,-96.)),"Below the falls reachable on foot")
	# Walking positions estimated from the two minimaps. Exercise both
	# approaches, then check the foreground grade along each line of sight.
	for pair in [[Vector2(38.5,-124.6),2.76],[Vector2(-95.9,-47.55),PI]]:
		var start:Vector2=pair[0]
		check(path_to_road(game,start,.18),"No walking path from %s to the road"%start)
		var eye:Vector3=game.land.at(start)+Vector3.UP*1.655
		for i in range(1,16):
			var p:Vector2=start+game.forward(pair[1])*.25*i
			check(game.land.height(p)<eye.y-.37,"Bank blocks view at %s"%p)
			var target:=Vector3(p.x,eye.y,p.y)
			check(not game.forest.soil.intersects(eye,target),"Rock intersects view at %s"%p)
	check(not game.forest.soil.allows(Vector3(38.,0.,-123.)),"Grass in washed gravel")
	check(not game.can_walk(Vector2(49.5,-126.)),"Can climb the waterfall face")
	game.queue_free()
	await create_timer(.18).timeout
	await process_frame
	print("Failures ",failures)
	quit(1 if failures else 0)
