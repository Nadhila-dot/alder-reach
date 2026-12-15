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
	check(not game.can_walk(Vector2(-202,0)),"Map boundary")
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
