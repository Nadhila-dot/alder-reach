extends Node2D

## New-game screen: the player types a name, then chooses Confirm or Back.
## The picker flourish only sits on the buttons (Confirm / Back), never on the
## name field — the field is just for typing.

@export var move_time := 0.14

@onready var picker: TextureRect = $UI/Controller/SafeArea/Center/StartStack/MenuArea/StartPicker
@onready var name_field: LineEdit = $UI/Controller/SafeArea/Center/StartStack/MenuArea/NameField
@onready var confirm_button: Button = $UI/Controller/SafeArea/Center/StartStack/MenuArea/Confirm
@onready var back_button: Button = $UI/Controller/SafeArea/Center/StartStack/MenuArea/Back

# Vertical navigation order. Index 0 is the name field (no picker); the picker
# is shown for indices >= 1 (Confirm, Back).
@onready var nav: Array[Control] = [name_field, confirm_button, back_button]

var selected_index := 0
var move_tween: Tween

func _ready() -> void:
	GameState.play_main_menu()

	name_field.text_submitted.connect(_on_name_submitted)
	name_field.focus_entered.connect(_select.bind(0, true))
	confirm_button.focus_entered.connect(_select.bind(1, true))
	confirm_button.mouse_entered.connect(_select.bind(1, true))
	confirm_button.pressed.connect(_confirm)
	back_button.focus_entered.connect(_select.bind(2, true))
	back_button.mouse_entered.connect(_select.bind(2, true))
	back_button.pressed.connect(_go_back)

	await get_tree().process_frame
	_select(0, false)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()
		_consume()
	elif event.is_action_pressed("ui_down"):
		_select((selected_index + 1) % nav.size(), true)
		_consume()
	elif event.is_action_pressed("ui_up"):
		_select((selected_index - 1 + nav.size()) % nav.size(), true)
		_consume()
	elif event.is_action_pressed("ui_accept"):
		_activate(selected_index)
		_consume()

func _select(index: int, animated: bool = true) -> void:
	selected_index = index
	var target := nav[selected_index]
	if target.has_focus() == false:
		target.grab_focus()

	# The picker only belongs on the buttons.
	if selected_index == 0:
		picker.visible = false
	else:
		picker.visible = true
		_move_picker(animated)

func _move_picker(animated: bool) -> void:
	var target_rect := nav[selected_index].get_global_rect()
	var target_center := target_rect.get_center()
	var local_center: Vector2 = picker.get_parent().get_global_transform().affine_inverse() * target_center
	var target_position: Vector2 = local_center - (picker.size * 0.5)

	if is_instance_valid(move_tween):
		move_tween.kill()

	if animated and picker.position != Vector2.ZERO:
		move_tween = create_tween()
		move_tween.set_trans(Tween.TRANS_SINE)
		move_tween.set_ease(Tween.EASE_OUT)
		move_tween.tween_property(picker, "position", target_position, move_time)
	else:
		picker.position = target_position

func _activate(index: int) -> void:
	match index:
		0:
			# Enter while typing -> confirm straight away.
			_confirm()
		1:
			_confirm()
		2:
			_go_back()

func _on_name_submitted(_text: String) -> void:
	_confirm()

var starting:=false
func _confirm() -> void:
	if starting:return
	starting=true
	var chosen_name := GameState.sanitize_name(name_field.text)
	if not GameState.create_new_game(chosen_name, GameState.pending_new_slot):
		get_tree().call_deferred("change_scene_to_file","res://load_menu.tscn")
		return
	get_tree().call_deferred("change_scene_to_file", "res://loading.tscn")

func _go_back() -> void:
	GameState.pending_new_slot = -1
	get_tree().call_deferred("change_scene_to_file", "res://main_menu.tscn")

func _consume() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
