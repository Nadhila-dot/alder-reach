extends Node2D

const Haunting = preload("res://scripts/roaming.gd")

@export var move_time := 0.14
@export var volume_step := 0.1

@onready var picker: TextureRect = $UI/Controller/SafeArea/Center/SettingsStack/MenuArea/SettingsPicker
@onready var buttons: Array[Button] = [
	$UI/Controller/SafeArea/Center/SettingsStack/MenuArea/ButtonsVBox/Volume,
	$UI/Controller/SafeArea/Center/SettingsStack/MenuArea/ButtonsVBox/MusicEnabled,
	$UI/Controller/SafeArea/Center/SettingsStack/MenuArea/ButtonsVBox/Quality,
	$UI/Controller/SafeArea/Center/SettingsStack/MenuArea/ButtonsVBox/Weather,
	$UI/Controller/SafeArea/Center/SettingsStack/MenuArea/ButtonsVBox/Horror,
	$UI/Controller/SafeArea/Center/SettingsStack/MenuArea/ButtonsVBox/Survivor,
	$UI/Controller/SafeArea/Center/SettingsStack/MenuArea/ButtonsVBox/Back,
]

var selected_index := 0
var move_tween: Tween

func _ready() -> void:
	GameState.play_main_menu()

	for i in range(buttons.size()):
		buttons[i].mouse_entered.connect(_select.bind(i, true))
		buttons[i].focus_entered.connect(_select.bind(i, true))
		buttons[i].pressed.connect(_on_button_pressed.bind(i))

	await get_tree().process_frame
	_refresh_labels()
	_select(0, false)
	buttons[0].grab_focus()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_down"):
		_select((selected_index + 1) % buttons.size(), true)
		_handle_input()
	elif event.is_action_pressed("ui_up"):
		_select((selected_index - 1 + buttons.size()) % buttons.size(), true)
		_handle_input()
	elif selected_index in [2,3,4,5] and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		_cycle(1 if event.is_action_pressed("ui_right") else -1)
		_handle_input()
	elif event.is_action_pressed("ui_left"):
		if selected_index == 0:
			_adjust_volume(-volume_step)
			_handle_input()
	elif event.is_action_pressed("ui_right"):
		if selected_index == 0:
			_adjust_volume(volume_step)
			_handle_input()
	elif event.is_action_pressed("ui_accept"):
		_on_button_pressed(selected_index)
		_handle_input()
	elif event.is_action_pressed("ui_cancel"):
		_go_back()
		_handle_input()

func _select(index: int, animated: bool = true) -> void:
	selected_index = index

	if buttons[selected_index].has_focus() == false:
		buttons[selected_index].grab_focus()

	_move_picker(animated)

func _move_picker(animated: bool) -> void:
	var target_rect := buttons[selected_index].get_global_rect()
	var target_center := target_rect.get_center()
	var local_center: Vector2 = picker.get_parent().get_global_transform().affine_inverse() * target_center
	var target_position: Vector2 = local_center - (picker.size * 0.5)

	if is_instance_valid(move_tween):
		move_tween.kill()

	if animated:
		move_tween = create_tween()
		move_tween.set_trans(Tween.TRANS_SINE)
		move_tween.set_ease(Tween.EASE_OUT)
		move_tween.tween_property(picker, "position", target_position, move_time)
	else:
		picker.position = target_position

func _on_button_pressed(index: int) -> void:
	_select(index)

	match index:
		0:
			_adjust_volume(-1. if GameState.volume>=1. else volume_step)
		1:
			GameState.set_music_muted(GameState.music_muted == false)
			_refresh_labels()
		2,3,4,5:
			_cycle(1)
		6:
			_go_back()

func _cycle(step:int):
	if selected_index==2:GameState.quality=wrapi(GameState.quality+step,0,GameState.QUALITY.size())
	elif selected_index==4:GameState.horror=wrapi(GameState.horror+step,0,Haunting.MODES.size())
	elif selected_index==5:
		var options:=GameState.SURVIVORS
		GameState.survivor=options[wrapi(options.find(GameState.survivor)+step,0,options.size())]
	else:GameState.weather=wrapi(GameState.weather+step,0,GameState.WEATHER.size())
	_refresh_labels()

func _adjust_volume(delta: float) -> void:
	var volume := clampf(GameState.get_music_volume_linear() + delta, 0.0, 1.0)
	GameState.set_music_volume_linear(volume)
	_refresh_labels()

func _refresh_labels() -> void:
	buttons[2].text = "Graphics   "+GameState.QUALITY[GameState.quality]
	buttons[3].text = "Sky   "+GameState.WEATHER[GameState.weather]
	buttons[5].text = "Survivor   "+GameState.survivor.capitalize()
	buttons[4].text = "Legacy horror   "+Haunting.MODES[GameState.horror]
	$UI/Controller/SafeArea/Center/SettingsStack/MenuArea/HorrorHint.text = Haunting.HINTS[GameState.horror]
	$UI/Controller/Background.ink.set_shader_parameter("eerie", GameState.horror != 0)
	var volume_percent := int(round(GameState.get_music_volume_linear() * 100.0))
	buttons[0].text = "Volume %d%%" % volume_percent

	if GameState.music_muted:
		buttons[1].text = "Music Disabled"
	else:
		buttons[1].text = "Music Enabled"

func _go_back() -> void:
	GameState.save_settings()
	get_tree().call_deferred("change_scene_to_file", "res://main_menu.tscn")

func _handle_input() -> void:
	var viewport: Viewport = get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
