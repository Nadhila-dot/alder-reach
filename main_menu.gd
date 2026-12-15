extends Node2D
const Prologue=preload("res://scripts/prologue.gd")
var intro:Prologue

func _ready() -> void:
	GameState.play_main_menu()
	$UI/Controller/Story.pressed.connect(_story)

func _unhandled_input(event:InputEvent):
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_P:
		get_viewport().set_input_as_handled()
		_story()

func _story():
	if intro:return
	intro=Prologue.new()
	intro.continue_text="E    Back to the menu"
	$UI/Controller.add_child(intro)
	await intro.finished
	intro=null
