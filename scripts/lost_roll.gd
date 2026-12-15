extends RefCounted
# The evacuation portraits can be found in any order, on detours from the
# main investigation. Only the developed frame numbers are stored in a save.
const Echo=preload("res://scripts/echo.gd")
const TINT=Color("f9aba3")
const WORDS=[
	"Nell holds a card up to the lens. IF I FORGET YOU, SHOW ME THIS.",
	"Mara, sewing names into eight coat collars. Her own coat lies on the floor.",
	"A girl in the doorway points at the person taking the picture.",
	"Your name is sewn into the photographer’s cuff.",
	"Eight children wait on the quay. Both your hands are visible.",
	"The reflection in the ferry window shows who is holding the camera.",
	"An empty coat. The sleeves are rolled up exactly the way you roll yours.",
	"On the inside of the empty collar, your name. On the outside, MUM."
]
const CODA=[
	"",
	"That winter a parcel arrives. The coat fits your mother perfectly.",
	"A week later, every coat on the mainland loses its label except yours.",
	"Mara unpicks the last stitch. For the first time in years you remember your mother’s laugh."
]
const SOUND=[
	preload("res://assets/sound/haunts/winding.wav"),
	preload("res://assets/sound/haunts/knuckle.wav"),
	preload("res://assets/sound/haunts/inward.wav"),
	preload("res://assets/sound/haunts/borrowed.wav")
]
var spots:Dictionary={}
var frames:Array[int]=[]
var cast:Array[Echo]=[]
var glow:OmniLight3D
var index:=0
var progress:=0.
var age:=0.
var enabled:=false
var complete:bool:
	get:return frames.size()==WORDS.size()

func setup(s,data:Dictionary):
	enabled=s.vigils.enabled
	if not enabled:return
	for crate in s.life.drops:
		var n:int=crate.portrait
		if n<1 or n>WORDS.size():continue
		# Find a clear place beside that crate, independent of the player's approach.
		for i in 32:
			var p:Vector2=crate.center+Vector2.from_angle(crate.rotation.y+i*2.4)*(1.6+i*.057)
			if not s.game.can_walk(p):continue
			spots[n]=s.game.land.at(p)
			break
		if n in data.get("roll",[]) and n not in frames:frames.append(n)
	for role in 3:
		var person:=Echo.new()
		s.add_child(person)
		person.build(role==1,role==2)
		person.hide()
		cast.append(person)
	glow=OmniLight3D.new()
	s.add_child(glow)
	glow.light_color=Color("c3edfa")
	glow.omni_range=2.9
	glow.hide()

func close():
	if not index:return
	for person in cast:person.hide()
	glow.hide()
	index=0
	age=0.
	progress=0.

func page(s):
	var body:=["Optional   /   M shows pink rings. Walk to one. Press V and keep the figure centred.",
		"Develop two frames for a salt knot. If one is already tied, you get a ration instead.",""]
	for n in range(1,WORDS.size()+1):
		body.append(("✓    %02d     "%n+WORDS[n-1]) if n in frames else "·     %02d     Unexposed"%n)
	body.append("")
	body.append("On the back of the last print, a date. Your first day at Mercy House." if complete else "You can return for any missing frame before you sign the register.")
	body.append("N    Back to the vigil archive")
	s._card("roll","The lost roll    /    %d of 8"%frames.size(),body)

func map(hud,center:Vector2,focus:Vector2,factor:float,radius:float):
	if not enabled or complete or not hud.large or hud.game.mercy.ending:return
	for n in spots:
		if n in frames:continue
		var spot:Vector3=spots[n]
		var point:=center+(Vector2(spot.x,spot.z)-focus)*factor
		if point.distance_to(center)>radius-10.:continue
		hud.draw_arc(point,9.,0.,TAU,24,Color("331320"),4.,true)
		hud.draw_arc(point,9.,0.,TAU,24,TINT,2.,true)
	hud.label("Pink rings    /    Lost roll     ·     N then V",center+Vector2(0.,radius-63.),15,TINT)

func advance(s,dt:float):
	if not enabled or complete or s.ending or s.departing or s.vigils.facing or s.life.dead:
		close()
		return
	var camera:Camera3D=s.game.camera
	var film=s.negatives
	if not index:
		for n in spots:
			if n in frames or camera.position.distance_to(spots[n])>13.:continue
			index=n
			s._cue(SOUND[(n-1)%4],.78+.05*n)
			break
	if not index:return
	var place:Vector3=spots[index]
	var delta:=camera.position-place
	if delta.length()>16.:
		close()
		return
	var look:float=-camera.global_basis.z.dot(camera.position.direction_to(place+Vector3.UP*1.34))
	var centered:bool=look>.982 and delta.length()>2. and s.game.walking_speed<.22
	if centered and film.raised and s.game.forest.soil.intersects(camera.position,place+Vector3.UP*1.34):
		centered=false
	age+=dt
	progress=clampf(progress+dt*(1. if film.raised and centered else -2.),0.,film.SECONDS)
	# The camera sees through the sitter. The borrowed face turns towards
	# the lens only after the player has committed to the exposure.
	var fraction:float=progress/film.SECONDS
	var role:int=[0,2,1,0,2,1,2,0][index-1]
	var person:=cast[role]
	var hidden:=cast[(role+1)%3]
	var side:=1. if index%2 else -1.
	var yaw:=atan2(-delta.x,-delta.z)
	person.show()
	person.global_position=place
	person.rotation.y=yaw
	person.pose(false,false,s.time,dt)
	person.pack.hide()
	person.arms[0].rotation.z=0.
	var rise:float=smoothstep(0.,.66,age)
	var turn:=smoothstep(.32,.81,fraction)
	person.head.rotation.z=side*lerpf(.13,.97,turn)
	match index%4:
		0:
			person.rotation.y+=PI
			person.head.rotation.y+=PI*side*turn
		1:
			person.arms[0].rotation.x=rise*(2.3+.22*sin(age*3.))
			person.arms[0].rotation.z=side*.27
		2:
			person.torso.rotation.x-=.83*(1.-turn)
			person.head.rotation.x+=.6*(1.-turn)
		3:
			person.arms[0].rotation.x=rise*1.46
			person.arms[1].rotation.x=rise*1.46
			person.head.rotation.x=-.48+turn
	hidden.visible=film.raised and fraction>.21
	if hidden.visible:
		hidden.global_position=place+Basis(Vector3.UP,yaw)*Vector3(side*(.12+.41*turn),.26*turn,.38)
		hidden.rotation.y=yaw
		hidden.pose(false,false,s.time,dt)
		hidden.binding.show()
		hidden.arms[0].rotation.z=0.
		hidden.head.rotation.z=-side*(.18+turn*.82)
	glow.show()
	glow.global_position=place+Vector3.UP*1.59+delta.normalized()*.86
	glow.light_energy=rise*(1.33+.16*sin(age*3.)+turn)
	if fraction<1.:return
	frames.append(index)
	frames.sort()
	var reward:=""
	if frames.size()%2==0:
		if film.bound:
			s.life.meals+=1
			reward="    +1 ration"
		else:
			film.bound=true
			reward="    Salt knot tied"
	s._cue(preload("res://assets/sound/haunts/shutter.wav"),.88)
	s.game.hud.notice("Lost roll    %d / 8%s    ·    N then V to read"%[frames.size(),reward])
	close()
	film.lower()
	s.vigils.save()
