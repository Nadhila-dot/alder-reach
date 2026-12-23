extends Node

const Haunting=preload("res://scripts/roaming.gd")
# The title buttons follow this order. The field menu presents graphics first.
enum Option { VOLUME, MUSIC, GRAPHICS, SKY, HORROR, SURVIVOR }
const OPTION_LABELS=["Volume","Music","Graphics","Sky","Legacy horror","Survivor"]
enum Graphics { ADAPTIVE, FULL, PERFORMANCE, CINEMATIC, LOW_SPEC }
const QUALITY=["Adaptive","Full","Performance","Cinematic","Low spec"]
const LOW_SPEC:=Graphics.LOW_SPEC
const WEATHER=["Golden hour","Midday","Overcast","Sunset"]
const FIELDS=["here","walker","driving","yaw","pitch","view_yaw","zoom","clues","sandbox_data","survival_data","mercy_data"]
var directory:="user://"
var pending_new_slot:=-1
var slot:=-1
var player_name:=""
var quality:=0
var weather:=0
var horror:=0
const SURVIVORS := ["finch", "rowan"]
var survivor:String = SURVIVORS[0]
var music_muted:=false
var volume:=.55
var music:=AudioStreamPlayer.new()
var closing:=false
var loading_world:=false
var save:=ConfigFile.new()

func _ready():
	if OS.has_feature("editor") and OS.has_environment("ALDER_TEST_DIR"):
		directory=OS.get_environment("ALDER_TEST_DIR")
		DirAccess.make_dir_recursive_absolute(directory)
	add_child(music)
	get_tree().auto_accept_quit=false
	# Use physical memory only as a first-run hint. Honour explicit preferences.
	var memory:int=OS.get_memory_info().get("physical",0)
	if memory>0 and memory<=4*1024*1024*1024:quality=LOW_SPEC
	var file:=ConfigFile.new()
	if file.load(directory.path_join("preferences.cfg"))==OK:
		quality=clampi(file.get_value("video","quality",quality),0,QUALITY.size()-1)
		weather=clampi(file.get_value("video","weather",0),0,3)
		horror=clampi(file.get_value("play","horror",0),0,Haunting.MODES.size()-1)
		var choice := str(file.get_value("play", "survivor", SURVIVORS[0]))
		survivor = choice if choice in SURVIVORS else SURVIVORS[0]
		music_muted=file.get_value("audio","muted",false)
		volume=clampf(file.get_value("audio","volume",.55),0.,1.)

	if "--low-spec" in OS.get_cmdline_user_args():quality=LOW_SPEC

func _input(event:InputEvent):
	# Available from every menu, the loading screen and the valley.
	if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode==KEY_F11 or event.keycode==KEY_F11):
		var window:=get_window()
		window.mode=Window.MODE_WINDOWED if window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else Window.MODE_FULLSCREEN
		get_viewport().set_input_as_handled()

func _notification(what:int):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:quit_game()

func quit_game():
	if closing:return
	closing=true
	if music.playing:
		music.stop()
		# Let the mixer return its playback object before the tree is torn down.
		await get_tree().create_timer(.12).timeout
	# Loading awaits renderer callbacks and owns the threaded scene handles.
	# Let it finish before destroying the renderer and releasing the world.
	while loading_world:await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().quit()

func _exit_tree():
	music.stop()
	music.stream=null

func option_value(id:int)->String:
	match id:
		Option.VOLUME:return "%d%%"%roundi(volume*100.)
		Option.MUSIC:return "Disabled" if music_muted else "Enabled"
		Option.GRAPHICS:return QUALITY[quality]
		Option.SKY:return WEATHER[weather]
		Option.HORROR:return Haunting.MODES[horror]
		Option.SURVIVOR:return survivor.capitalize()
	return ""

func change_option(id:int,step:int,volume_step:=.1,activate:=false):
	match id:
		Option.VOLUME:
			set_music_volume_linear(0. if activate and volume>=1. else clampf(volume+step*volume_step,0.,1.))
		Option.MUSIC:set_music_muted(not music_muted)
		Option.GRAPHICS:quality=wrapi(quality+step,0,QUALITY.size())
		Option.SKY:weather=wrapi(weather+step,0,WEATHER.size())
		Option.HORROR:horror=wrapi(horror+step,0,Haunting.MODES.size())
		Option.SURVIVOR:survivor=SURVIVORS[wrapi(SURVIVORS.find(survivor)+step,0,SURVIVORS.size())]

func save_settings():
	var file:=ConfigFile.new()
	file.set_value("video","quality",quality)
	file.set_value("video","weather",weather)
	file.set_value("play","horror",horror)
	file.set_value("play","survivor",survivor)
	file.set_value("audio","muted",music_muted)
	file.set_value("audio","volume",volume)
	if file.save(directory.path_join("preferences.cfg"))!=OK:push_error("Cannot save preferences")

func play_main_menu():
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	slot=-1
	if not music.stream:
		const LOCAL_TRACK := "res://music/main-menu/main-menu-loop.mp3"
		if ResourceLoader.exists(LOCAL_TRACK):
			music.stream=load(LOCAL_TRACK)
		else:
			music.stream=preload("res://assets/sound/haunts/low_water.wav")
		music.finished.connect(music.play)
	set_music_volume_linear(volume)
	if not music.playing:music.play()

func get_music_volume_linear()->float:
	return volume

func set_music_volume_linear(value:float):
	volume=value
	music.volume_db=linear_to_db(maxf(.00001,0. if music_muted else volume))
	if music.stream is AudioStreamWAV:music.volume_db-=12.

func set_music_muted(value:bool):
	music_muted=value
	set_music_volume_linear(volume)

func path(i:int)->String:
	return directory.path_join("journey%d.cfg"%i)

func slot_exists(i:int)->bool:
	return FileAccess.file_exists(path(i))

func get_slot_info(i:int)->Dictionary:
	var file:=ConfigFile.new()
	if not slot_exists(i):return {"exists":false}
	if file.load(path(i))!=OK:return {"exists":true,"name":"Unreadable"}
	return {"exists":true,"name":file.get_value("trip","name","Driver"),"last_played_unix":file.get_value("trip","time",0)}

func sanitize_name(value:String)->String:
	var clean:=value.strip_edges().left(18)
	return "Driver" if clean.is_empty() else clean

func create_new_game(driver:String,i:int)->bool:
	if i<0:
		for j in 3:
			if not slot_exists(j):
				i=j
				break
	if i<0 or i>=3 or slot_exists(i):return false
	save.clear()
	save.set_value("trip","sandbox",true)
	player_name=driver
	slot=i
	return checkpoint(null)

func checkpoint(game)->bool:
	if slot<0:return false
	save.set_value("trip","name",player_name)
	save.set_value("trip","time",int(Time.get_unix_time_from_system()))
	if game:
		if game.sandbox:game.sandbox_data=game.sandbox.snapshot()
		if game.survival:game.survival_data=game.survival.snapshot()
		if game.mercy:game.mercy_data=game.mercy.snapshot()
		for key in FIELDS:save.set_value("trip",key,game.get(key))
	var file:=path(slot)
	if save.save(file+".tmp")!=OK:return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(file+".tmp"),ProjectSettings.globalize_path(file))==OK

func restore(game):
	for key in FIELDS:
		var value=save.get_value("trip",key,game.get(key))
		if typeof(value)==typeof(game.get(key)):game.set(key,value)

func load_slot(i:int)->bool:
	if save.load(path(i))!=OK or not save.has_section_key("trip","name"):return false
	slot=i
	player_name=save.get_value("trip","name")
	return true

func delete_slot(i:int):
	for ext in ["",".jpg"]:
		var file:String=path(i)+ext
		if FileAccess.file_exists(file):DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
