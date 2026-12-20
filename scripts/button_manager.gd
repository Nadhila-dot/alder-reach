extends Control

@export var picker_x_offset := 0.0
@export var picker_y_offset := -3.0
@export var move_time := 0.14
@export var tree_lift := 10.0

@onready var picker: TextureRect = $MainMenuPicker
@onready var buttons: Array[Button] = [
	$ButtonsVBox/Start,
	$ButtonsVBox/Load,
	$ButtonsVBox/Settings,
	$ButtonsVBox/Exit,
]
@onready var trees: Array[TextureRect] = [
	$"../../../../TreeCluster/TreeStart",
	$"../../../../TreeCluster/TreeLoad",
	$"../../../../TreeCluster/TreeSettings",
]

var selected_index := 0
var move_tween: Tween
var tree_tweens: Array[Tween] = []
var tree_rest_positions: Array[Vector2] = []

func _ready() -> void:
	for i in range(buttons.size()):
		buttons[i].mouse_entered.connect(_select.bind(i, true))
		buttons[i].focus_entered.connect(_select.bind(i, true))
		buttons[i].pressed.connect(_on_button_pressed.bind(i))

	await get_tree().process_frame
	for tree in trees:
		tree_rest_positions.append(tree.position)
		tree_tweens.append(null)

	_select(selected_index, false)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_down"):
		_select((selected_index + 1) % buttons.size(), true)
		accept_event()
	elif event.is_action_pressed("ui_up"):
		_select((selected_index - 1 + buttons.size()) % buttons.size(), true)
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		buttons[selected_index].pressed.emit()
		accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_move_picker(false)

func _select(index: int, animated: bool = true) -> void:
	selected_index = index
	# A pointer already over a button can enter on the first frame.
	# Keep its selection until _ready has measured the tree positions.
	if tree_rest_positions.is_empty():
		return

	if buttons[selected_index].has_focus() == false:
		buttons[selected_index].grab_focus()

	_move_picker(animated)
	_lift_tree(animated)

func _move_picker(animated: bool) -> void:
	var target_rect := buttons[selected_index].get_global_rect()
	var target_center := target_rect.get_center()
	var local_center := get_global_transform().affine_inverse() * target_center
	var target_position := local_center - (picker.size * 0.5) + Vector2(picker_x_offset, picker_y_offset)

	if is_instance_valid(move_tween):
		move_tween.kill()

	if animated:
		move_tween = create_tween()
		move_tween.set_trans(Tween.TRANS_SINE)
		move_tween.set_ease(Tween.EASE_OUT)
		move_tween.tween_property(picker, "position", target_position, move_time)
	else:
		picker.position = target_position

func _lift_tree(animated: bool) -> void:
	var active_tree: int = min(selected_index, trees.size() - 1)

	for i in range(trees.size()):
		var target_position: Vector2 = tree_rest_positions[i]
		if i == active_tree:
			target_position.y -= tree_lift

		if is_instance_valid(tree_tweens[i]):
			tree_tweens[i].kill()

		if animated:
			tree_tweens[i] = create_tween()
			tree_tweens[i].set_trans(Tween.TRANS_SINE)
			tree_tweens[i].set_ease(Tween.EASE_OUT)
			tree_tweens[i].tween_property(trees[i], "position", target_position, move_time)
		else:
			trees[i].position = target_position

func _on_button_pressed(index: int) -> void:
	_select(index)

	match index:
		0:
			if GameState.slot_exists(0) and GameState.slot_exists(1) and GameState.slot_exists(2):
				get_tree().call_deferred("change_scene_to_file","res://load_menu.tscn")
				return
			GameState.pending_new_slot = -1
			get_tree().call_deferred("change_scene_to_file", "res://start_menu.tscn")
		1:
			get_tree().call_deferred("change_scene_to_file", "res://load_menu.tscn")
		2:
			get_tree().call_deferred("change_scene_to_file", "res://settings_menu.tscn")
		3:
			GameState.quit_game()
