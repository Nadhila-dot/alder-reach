extends TextureRect

@export var landscape: Texture2D
@export var campsite: Texture2D
@export var wide_menu := false
var ink := ShaderMaterial.new()

func _ready() -> void:
	ink.shader = preload("res://shaders/menu_ink.gdshader")
	ink.set_shader_parameter("landscape", landscape)
	ink.set_shader_parameter("eerie", GameState.horror != 0)
	ink.set_shader_parameter("loading", campsite != null)
	if campsite:
		ink.set_shader_parameter("camp", campsite)
	else:
		var trees := $"../TreeCluster" as Control
		trees.modulate = Color("b99a6b88")
		trees.scale = Vector2.ONE * 0.72
	resized.connect(_layout)
	_layout()
	material = ink

func _layout() -> void:
	ink.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	if campsite:
		return
	var center := maxf(450 if wide_menu else 350, size.x * (0.32 if wide_menu else 0.245))
	$"../SafeArea".add_theme_constant_override("margin_right", roundi(size.x - center * 2 + 36))
	ink.set_shader_parameter("shade_end", (center + (620 if wide_menu else 450)) / size.x)
	$"../TreeCluster".pivot_offset = Vector2(90, size.y - 42)

func show_camp() -> Tween:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(_set_dissolve, 0.0, 1.0, 0.85)
	return tween

func _set_dissolve(amount: float) -> void:
	ink.set_shader_parameter("dissolve", amount)
