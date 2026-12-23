extends "res://tests/character_lighting.gd"
# Match the gameplay lenses on both survivors using the isolated capture scene.
func location(label:String):
	if label!="day":return
	var s=game.sandbox
	var t=s.train
	s.weather=1
	s.clock=45.
	s.light_cycle()
	t.park()
	t.distance=0.
	t.pose(0.)
	t.board()
	game.update_camera(DT)
	if t.aimed_control()!="Reverser":
		push_error(who+" boarding aim "+t.aimed_control())
		failed=true
	if who=="finch":
		game.hud.show()
		await record("controls")
	t.pitch=-1.39
	game.update_camera(DT)
	await record("boots")
	t.set_view(true)
	t.set_lever(1)
	t.adjust_steam(7.)
	for i in 25:
		t.advance(DT)
		game.update_camera(DT)
	if who=="finch":
		await record("forward")
		game.hud.large=true
		await record("map")
		game.hud.large=false
	t.set_view(false)
	t.orbit_distance=5.
	for i in 15:
		t.advance(DT)
		game.update_camera(DT)
	await record("aboard")
	game.hud.hide()
	if who=="finch":
		# A full broadside keeps the stack, cab and tender at the same scale.
		for shot in [["broadside",PI*.5],["quarter",2.25]]:
			t.orbit_distance=10.5
			t.pitch=-.055
			t.look=shot[1]
			game.update_camera(DT)
			await record(shot[0])
		t.orbit_distance=8.45
		t.set_view(false)
		game.update_camera(DT)
		await record("orbit")
		t.orbit_distance=5.
		t.pitch=.005
	t.look=-PI*.5
	game.update_camera(DT)
	await record("opposite")
	t.handle(InputEventKey.new(),KEY_E)
	game.update_camera(DT)
	if who=="finch":await record("lean")
	t.set_view(false)
	t.look=PI*.5
	for i in 24:game.update_camera(DT)
	await record("window")

func together():
	pass
