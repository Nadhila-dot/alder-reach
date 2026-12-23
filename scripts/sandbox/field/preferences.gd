extends RefCounted
# Local to this installation. Never touch journey slots or consume movement keys.
const NAMES=["HUD mode","Interface scale","Text size","High contrast","Reduced motion","Safe inset","Show values"]
const VALUES=[["Dynamic","Persistent","Minimal"],["90%","100%","110%"],["100%","110%","120%"],["Off","On"],["Off","On"],["3%","5%","7%"],["Off","On"]]
const COMMANDS=["Field pack","Island chart","Reveal HUD","Eat ration","Bind or use","Drop one","Release last"]
const DEFAULTS=[KEY_I,KEY_M,KEY_O,KEY_B,KEY_E,KEY_X,KEY_R]
const PAD=["Y","View","LB","D-down","A","X","RB"]
const SPARES=[KEY_J,KEY_K,KEY_L,KEY_N,KEY_P,KEY_U,KEY_Y,KEY_Z,KEY_O,KEY_I,KEY_M,KEY_B]
var keys:=DEFAULTS.duplicate()
var choices:=[0,1,0,0,0,0,0]
var focus:=0
var listening:=false
var pad:=false
var path:String
var hint:=""
var contrast:bool:
	get:return choices[3]==1
var still:bool:
	get:return choices[4]==1
var scale_factor:float:
	get:return .9+choices[1]*.1
var type_size:float:
	get:return 1.+choices[2]*.1
var inset:float:
	get:return .03+.02*choices[5]

func setup(folder:String):
	path=folder.path_join("field.cfg")
	var f:=ConfigFile.new()
	if f.load(path)!=OK:return
	for i in choices.size():
		choices[i]=clampi(f.get_value("ui",NAMES[i],choices[i]),0,VALUES[i].size()-1)
	var list:Array=[]
	for i in keys.size():
		var k:int=f.get_value("keys",COMMANDS[i],DEFAULTS[i])
		# Tab now belongs to Settings. O was reserved in older profiles.
		if k==KEY_TAB:k=KEY_O
		if not valid(i,k) or k in list:return
		list.append(k)
	keys=list

func save():
	var f:=ConfigFile.new()
	for i in choices.size():f.set_value("ui",NAMES[i],choices[i])
	for i in keys.size():f.set_value("keys",COMMANDS[i],keys[i])
	if f.save(path)!=OK:hint="Could not save interface preferences"

func valid(i:int,k:int)->bool:
	return k in SPARES or (i>=4 and k in [KEY_E,KEY_X,KEY_R])

func bind(k:int):
	var i:=focus-NAMES.size()
	if k==KEY_ESCAPE:
		listening=false
		hint=""
		return
	if not valid(i,k) or (keys.has(k) and keys[i]!=k):
		hint="Reserved key. Try J, K, L, N, P, U, Y or Z."
		return
	keys[i]=k
	listening=false
	hint=""
	save()

func glyph(i:int)->String:
	return PAD[i] if pad else OS.get_keycode_string(keys[i])

func translate(event:InputEvent,k:int,pack:bool,menu:bool)->int:
	if event is InputEventJoypadButton and event.pressed:
		pad=true
		match event.button_index:
			JOY_BUTTON_Y:return KEY_I
			JOY_BUTTON_BACK:return KEY_M
			JOY_BUTTON_B:return KEY_ESCAPE if menu else 0
			JOY_BUTTON_A:return KEY_E
			JOY_BUTTON_X:return KEY_X if pack else KEY_F
			JOY_BUTTON_RIGHT_SHOULDER:return KEY_R if pack else 0
			JOY_BUTTON_LEFT_SHOULDER:return KEY_O
			JOY_BUTTON_LEFT_STICK:return KEY_TAB
			JOY_BUTTON_DPAD_UP:return KEY_UP
			JOY_BUTTON_DPAD_DOWN:return KEY_DOWN if menu else KEY_B
			JOY_BUTTON_DPAD_LEFT:return KEY_LEFT
			JOY_BUTTON_DPAD_RIGHT:return KEY_RIGHT
			JOY_BUTTON_RIGHT_STICK:return KEY_B if pack else 0
	if event is InputEventMouseButton or k or (menu and event is InputEventMouseMotion and event.relative.length()>1.):pad=false
	if not k:return 0
	var i:=keys.find(k)
	if i>=0 and (i<4 or pack):return DEFAULTS[i]
	if k in [KEY_I,KEY_M,KEY_B,KEY_O] or (pack and k in DEFAULTS):return 0
	return k

func change(delta:int):
	if focus>=NAMES.size():
		listening=true
		hint="Press a keyboard key or Esc to cancel."
		return
	choices[focus]=wrapi(choices[focus]+delta,0,VALUES[focus].size())
	save()
