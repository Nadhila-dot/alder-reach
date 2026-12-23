extends Node2D

const CAMPAIGN = "res://valley.tscn"
const Scenery=preload("res://scripts/scenery_cache.gd")
const LAND = "res://baked/bellwether.res"
@onready var subtitle: Label = $UI/Controller/Footer/Stage
@onready var bar: ProgressBar = $UI/Controller/Footer/Progress
@onready var percent: Label = $UI/Controller/Footer/Percent
var failed := false
const Prologue=preload("res://scripts/prologue.gd")
var intro:Prologue

func _progress(value: float, stage: String) -> void:
	bar.value = maxf(bar.value, value)
	percent.text = "%d%%" % int(bar.value)
	subtitle.text = stage

func _ready() -> void:
	$UI.layer = 120
	var sandbox:bool=GameState.save.get_value("trip","sandbox",false)
	if not sandbox and GameState.slot>=0 and not GameState.save.has_section_key("trip","here"):
		$UI/Controller/Footer.hide()
		intro=Prologue.new()
		intro.choose_route=true
		intro.continue_text="E    Thirteen vigils"
		$UI/Controller.add_child(intro)
		await intro.finished
		GameState.save.set_value("trip","long_return",intro.long_return)
		GameState.save.set_value("trip","free_roam",intro.free_roam)
		intro=null
		$UI/Controller/Footer.show()
	GameState.loading_world = true
	GameState.music.stop()
	await RenderingServer.frame_post_draw
	var free_roam:bool=GameState.save.get_value("trip","free_roam",false)
	var world:="res://free_roam.tscn" if free_roam else CAMPAIGN
	if sandbox:world="res://sandbox.tscn"
	var paths := [world]
	if ResourceLoader.exists(LAND):
		paths.append(LAND)
	for path in paths:
		if ResourceLoader.load_threaded_request(path) != OK:
			_error()
			return
	# Ignore the resource cache so each scene gets its own bark materials.
	var requested:=Scenery.available()
	if requested:
		requested=ResourceLoader.load_threaded_request(Scenery.PATH,"",false,ResourceLoader.CACHE_MODE_IGNORE)==OK
	var cache: Resource
	var scene: PackedScene
	# Reserve the last 60% for constructing the world on the main thread.
	for path in paths:
		var progress := []
		while true:
			var status := ResourceLoader.load_threaded_get_status(path, progress)
			if status == ResourceLoader.THREAD_LOAD_LOADED:
				break
			if status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				_error()
				return
			if path == world:
				_progress(15 * progress[0], "Entering Alder Reach" if free_roam else "Crossing to Bellwether")
			else:
				_progress(15 + 25 * progress[0], "Reading terrain")
			await get_tree().process_frame
		if path == world:
			scene = ResourceLoader.load_threaded_get(world)
		else:
			cache = ResourceLoader.load_threaded_get(LAND)
	_progress(40, "Approaching the valley" if free_roam else "Approaching the island")
	await RenderingServer.frame_post_draw
	var game = scene.instantiate()
	game.report_loading = _progress
	game.loaded_land = cache
	if requested:
		while ResourceLoader.load_threaded_get_status(Scenery.PATH)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		game.loaded_scenery=ResourceLoader.load_threaded_get(Scenery.PATH)
	game.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().root.add_child(game)
	await game.world_ready
	scene = null
	cache = null
	GameState.loading_world = false
	if GameState.closing:
		return
	_progress(100, "Bellwether Island" if sandbox else "Includes jump scares" if game.haunting or (game.roaming and (game.roaming.pursuing or not game.roaming.sites.is_empty())) else "Alder Lake")
	await $UI/Controller/Background.show_camp().finished
	await get_tree().create_timer(0.85).timeout
	await create_tween().tween_property($UI/Controller, "modulate:a", 0.0, 0.55).finished
	get_tree().current_scene = game
	game.process_mode = Node.PROCESS_MODE_INHERIT
	queue_free()

func _error() -> void:
	GameState.loading_world = false
	failed = true
	subtitle.text = "Load failed   ·   Esc to return"

func _input(event: InputEvent) -> void:
	if failed and event.is_action_pressed("ui_cancel"):
		get_tree().call_deferred("change_scene_to_file", "res://main_menu.tscn")
