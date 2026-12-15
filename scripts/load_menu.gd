extends Node2D

## Load screen: three save-slot cards. Each card is an empty frame with the save
## name shown below it; the picker flourish brackets the selected slot's name.
## Left/Right picks a slot, Enter loads it (or starts a new game in an empty
## slot), Delete erases it, Esc returns to the main menu.

@export var move_time := 0.14
## Nudges the picker down so its top flourish clears the card and it brackets
## the name/date block instead of the card border.
@export var picker_y_offset := 14.0

@onready var picker: TextureRect = $UI/Controller/SafeArea/Center/LoadStack/SlotsArea/SlotPicker
@onready var cards: Array[Panel] = [
	$UI/Controller/SafeArea/Center/LoadStack/SlotsArea/Card0,
	$UI/Controller/SafeArea/Center/LoadStack/SlotsArea/Card1,
	$UI/Controller/SafeArea/Center/LoadStack/SlotsArea/Card2,
]
@onready var name_labels: Array[Label] = [
	$UI/Controller/SafeArea/Center/LoadStack/SlotsArea/Name0,
	$UI/Controller/SafeArea/Center/LoadStack/SlotsArea/Name1,
	$UI/Controller/SafeArea/Center/LoadStack/SlotsArea/Name2,
]
@onready var date_labels: Array[Label] = [
	$UI/Controller/SafeArea/Center/LoadStack/SlotsArea/Date0,
	$UI/Controller/SafeArea/Center/LoadStack/SlotsArea/Date1,
	$UI/Controller/SafeArea/Center/LoadStack/SlotsArea/Date2,
]
@onready var delete_buttons: Array[Button] = [
	$UI/Controller/SafeArea/Center/LoadStack/SlotsArea/Card0/Delete,
	$UI/Controller/SafeArea/Center/LoadStack/SlotsArea/Card1/Delete,
	$UI/Controller/SafeArea/Center/LoadStack/SlotsArea/Card2/Delete,
]
@onready var delete_confirm: Control = $UI/Controller/DeleteConfirm
@onready var delete_save_name: Label = $UI/Controller/DeleteConfirm/Center/Stack/SaveName
@onready var delete_cancel: Button = $UI/Controller/DeleteConfirm/Center/Stack/Actions/Cancel
@onready var delete_confirm_button: Button = $UI/Controller/DeleteConfirm/Center/Stack/Actions/Confirm

var selected_index := 0
var pending_delete_index := -1
var move_tween: Tween

func _ready() -> void:
	GameState.play_main_menu()

	for i in range(cards.size()):
		cards[i].mouse_entered.connect(_select.bind(i, true))
		cards[i].gui_input.connect(_on_card_gui_input.bind(i))
		delete_buttons[i].mouse_entered.connect(_select.bind(i, true))
		delete_buttons[i].pressed.connect(_request_delete.bind(i))

	delete_cancel.pressed.connect(_close_delete_confirm)
	delete_confirm_button.pressed.connect(_confirm_delete)

	_refresh_cards()
	await get_tree().process_frame
	_select(0, false)

func _input(event: InputEvent) -> void:
	if delete_confirm.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_delete_confirm()
			_consume()
		return

	if event.is_action_pressed("ui_cancel"):
		_go_back()
		_consume()
	elif event.is_action_pressed("ui_right"):
		_select((selected_index + 1) % cards.size(), true)
		_consume()
	elif event.is_action_pressed("ui_left"):
		_select((selected_index - 1 + cards.size()) % cards.size(), true)
		_consume()
	elif event.is_action_pressed("ui_accept"):
		_activate(selected_index)
		_consume()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_DELETE:
		_request_delete(selected_index)
		_consume()

func _on_card_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(index, true)
		_activate(index)

func _select(index: int, animated: bool = true) -> void:
	selected_index = index
	_highlight()
	_move_picker(animated)

func _highlight() -> void:
	for i in range(cards.size()):
		cards[i].modulate = Color(1, 1, 1, 1.0) if i == selected_index else Color(1, 1, 1, 0.5)
		name_labels[i].modulate = Color(1, 1, 1, 1.0) if i == selected_index else Color(1, 1, 1, 0.6)

func _move_picker(animated: bool) -> void:
	var target := name_labels[selected_index]
	var target_center := target.get_global_rect().get_center()
	target_center.y += picker_y_offset
	var local_center: Vector2 = picker.get_parent().get_global_transform().affine_inverse() * target_center
	var target_position := local_center - (picker.size * 0.5)

	if is_instance_valid(move_tween):
		move_tween.kill()

	if animated:
		move_tween = create_tween()
		move_tween.set_trans(Tween.TRANS_SINE)
		move_tween.set_ease(Tween.EASE_OUT)
		move_tween.tween_property(picker, "position", target_position, move_time)
	else:
		picker.position = target_position

func _activate(index: int) -> void:
	if GameState.slot_exists(index):
		if GameState.load_slot(index):
			get_tree().call_deferred("change_scene_to_file", "res://loading.tscn")
	else:
		# Empty slot -> start a fresh game that will live here.
		GameState.pending_new_slot = index
		get_tree().call_deferred("change_scene_to_file", "res://start_menu.tscn")

func _request_delete(index: int) -> void:
	if GameState.slot_exists(index) == false:
		return

	_select(index, true)
	pending_delete_index = index
	var info: Dictionary = GameState.get_slot_info(index)
	delete_save_name.text = str(info.get("name", "Save %d" % (index + 1)))
	delete_confirm.visible = true
	delete_cancel.grab_focus()

func _close_delete_confirm() -> void:
	delete_confirm.visible = false
	pending_delete_index = -1
	get_viewport().gui_release_focus()

func _confirm_delete() -> void:
	var index := pending_delete_index
	_close_delete_confirm()
	_delete(index)

func _delete(index: int) -> void:
	if GameState.slot_exists(index) == false:
		return
	GameState.delete_slot(index)
	_refresh_cards()

func _refresh_cards() -> void:
	for i in range(cards.size()):
		var info := GameState.get_slot_info(i)
		delete_buttons[i].visible = bool(info["exists"])
		var photo:=cards[i].get_node_or_null("Vista") as TextureRect
		if not photo:
			photo=TextureRect.new()
			photo.name="Vista"
			photo.position=Vector2(5,5)
			photo.size=Vector2(160,190)
			photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
			photo.mouse_filter=Control.MOUSE_FILTER_IGNORE
			photo.modulate=Color(.76,.76,.76)
			cards[i].add_child(photo)
			cards[i].move_child(photo,0)
		var path:=GameState.path(i)+".jpg"
		photo.texture=null
		if info["exists"] and FileAccess.file_exists(path):
			var img:=Image.load_from_file(path)
			if img:photo.texture=ImageTexture.create_from_image(img)
		if info["exists"]:
			name_labels[i].text = str(info["name"])
			date_labels[i].text = _relative_time(info)
		else:
			name_labels[i].text = "Empty"
			date_labels[i].text = ""

## Turns a slot's last-played stamp into "just now", "4 minutes ago", etc.
func _relative_time(info: Dictionary) -> String:
	var unix := int(info.get("last_played_unix", 0))
	if unix <= 0:
		# Legacy saves without a unix stamp: parse the stored datetime string.
		var stamp := str(info.get("last_played", ""))
		if stamp.is_empty():
			return ""
		unix = int(Time.get_unix_time_from_datetime_string(stamp.replace(" ", "T")))

	var diff := int(Time.get_unix_time_from_system()) - unix
	if diff < 0:
		diff = 0

	if diff < 60:
		return "just now"
	if diff < 3600:
		return _ago(diff / 60, "minute")
	if diff < 86400:
		return _ago(diff / 3600, "hour")
	var days := diff / 86400
	if days < 7:
		return _ago(days, "day")
	if days < 30:
		return _ago(days / 7, "week")
	if days < 365:
		return _ago(days / 30, "month")
	return _ago(days / 365, "year")

func _ago(amount: int, unit: String) -> String:
	var plural := "" if amount == 1 else "s"
	return "%d %s%s ago" % [amount, unit, plural]

func _go_back() -> void:
	get_tree().call_deferred("change_scene_to_file", "res://main_menu.tscn")

func _consume() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
