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
		trees.hide()
		_style_menu()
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

func _style_menu():
	var panel:Control=$"../SafeArea"
	var title:=panel.find_child("Title") as Label
	var face:=SystemFont.new()
	face.font_names=PackedStringArray(["Baskerville","Georgia","Times New Roman","DejaVu Serif"])
	if title:
		title.add_theme_font_override("font",face)
		title.add_theme_font_size_override("font_size",82)
		title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var menu=panel.find_child("ButtonsVBox")
	if menu:
		for button in menu.get_children():
			button.add_theme_font_override("font",face)
			button.add_theme_font_size_override("font_size",32)
	if panel.find_child("MenuStack"):
		var place:=Label.new()
		place.text="B E L L W E T H E R    /    I S L A N D"
		place.add_theme_font_size_override("font_size",15)
		place.add_theme_color_override("font_color",Color("deb784"))
		place.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		place.position=Vector2(0,-32)
		place.size=Vector2(640,26)
		title.get_parent().add_child(place)
		var motto:=Label.new()
		motto.text="The world forgot them. The island didn’t."
		motto.add_theme_font_override("font",face)
		motto.add_theme_font_size_override("font_size",25)
		motto.add_theme_color_override("font_color",Color("e4d2b7"))
		motto.position=Vector2(0,271)
		motto.size=Vector2(640,40)
		motto.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		menu.get_parent().add_child(motto)
	panel.modulate.a=0.
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(panel,"modulate:a",1.,.48)
