@tool
extends Button
class_name LucideIconButton

@export var icon_name: StringName = &"circle-question-mark":
	set(value):
		icon_name = value
		_refresh()

@export_range(8, 256, 1) var icon_size := 24:
	set(value):
		icon_size = value
		_refresh()

@export var icon_color := Color.WHITE:
	set(value):
		icon_color = value
		_refresh()

func _ready() -> void:
	_refresh()

func _refresh() -> void:
	LucideIcons.apply_to_button(self, icon_name, icon_size, icon_color)
	custom_minimum_size = Vector2(icon_size + 16, icon_size + 16)
	if tooltip_text.is_empty():
		tooltip_text = String(icon_name).replace("-", " ").capitalize()
