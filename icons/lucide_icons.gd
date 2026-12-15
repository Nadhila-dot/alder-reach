extends RefCounted
class_name LucideIcons

const FONT: FontFile = preload("res://icons/lucide.ttf")
const CODEPOINTS_PATH := "res://icons/lucide-codepoints.json"

static var _codepoints: Dictionary = {}
static var _loaded := false

static func glyph(icon_name: StringName) -> String:
	_ensure_loaded()
	var normalized_name := _normalize_name(icon_name)
	if _codepoints.has(normalized_name) == false:
		push_warning("Unknown Lucide icon: %s" % normalized_name)
		return ""
	return String.chr(int(_codepoints[normalized_name]))

static func has_icon(icon_name: StringName) -> bool:
	_ensure_loaded()
	return _codepoints.has(_normalize_name(icon_name))

static func icon_names() -> Array[String]:
	_ensure_loaded()
	var names: Array[String] = []
	for icon_name: Variant in _codepoints.keys():
		names.append(str(icon_name))
	names.sort()
	return names

static func apply_to_label(label: Label, icon_name: StringName, size: int = 24, color: Color = Color.WHITE) -> void:
	label.text = glyph(icon_name)
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

static func apply_to_button(button: Button, icon_name: StringName, size: int = 24, color: Color = Color.WHITE) -> void:
	button.text = glyph(icon_name)
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_hover_color", color)
	button.add_theme_color_override("font_focus_color", color)

static func _ensure_loaded() -> void:
	if _loaded:
		return

	_loaded = true
	var file := FileAccess.open(CODEPOINTS_PATH, FileAccess.READ)
	if file == null:
		push_error("Could not open Lucide codepoints at %s" % CODEPOINTS_PATH)
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_codepoints = parsed as Dictionary
	else:
		push_error("Lucide codepoints JSON is invalid")

static func _normalize_name(icon_name: StringName) -> String:
	return String(icon_name).strip_edges().to_lower().replace("_", "-")
