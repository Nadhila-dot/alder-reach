extends RefCounted
# The three missing photographs. The site (including its local transform)
# lives on the map. Only the discoveries and the thread survive a save.
const Cast=preload("res://scripts/procession.gd")
const Echo=preload("res://scripts/echo.gd")
const INK=Color(.015,.034,.041,.83)
const SILVER=Color("aae2d8")
const AMBER=Color("ffc177")
const NAMES=["","Hollow Grove","Toll Gate","Last Bell"]
const NOTES=["",
	"Nine masks in a circle. On the back, a tenth face has left a warm oval in the emulsion.",
	"The tollkeeper punched every ticket twice. Once to board. Once to be remembered.",
	"Mara tied a bell to every wrist. The one she kept in her pocket was still ringing."]
const SECONDS=1.65
var roll:=preload("res://scripts/lost_roll.gd").new()
var sites:Dictionary={}
var seen:Array[int]=[]
var bound:=false
var raised:=false
var target:=0
var progress:=0.
var image:Echo
var trace:OmniLight3D
var centered:=false
var near:=0

func setup(story,data:Dictionary):
	for site in story.game.haunting.sites:
		if site.negative==0:continue
		var shrine:=Cast.mount(site,"Votive",site.plate_offset)
		var p:=Vector2(shrine.global_position.x,shrine.global_position.z)
		shrine.global_position=story.game.land.at(p)
		story.game.land.obstacle(p,.24,shrine.global_position.y+1.93)
		shrine.visibility_range_end=54.
		sites[site.negative]=shrine
		var face:=Cast.mount(shrine,"GuestHead",Vector3(0,1.23,.175),PI)
		face.visibility_range_end=34.
		face.scale=Vector3.ONE*1.19
		if site.negative in data.get("plates",[]) and site.negative not in seen:
			seen.append(site.negative)
	bound=data.get("bound",false)==true
	image=Echo.new()
	story.add_child(image)
	image.build(true)
	image.hide()
	trace=OmniLight3D.new()
	image.add_child(trace)
	trace.omni_range=2.6
	trace.light_color=SILVER
	trace.light_energy=1.5
	trace.position=Vector3(.32,1.58,-.47)

func lower():
	raised=false
	centered=false
	progress=0.
	target=0
	if image:image.hide()

func toggle(story):
	if raised:
		lower()
		return
	if not story.camera_found:
		story.game.hud.notice("Find the mourning camera in the kitchen first.")
	elif story.indoor or story.game.driving:
		story.game.hud.notice("Take the camera outside on foot. M marks the three shrines.")
	else:
		story.game.hud.large=false
		story.game.hud.visible=true
		raised=true
		story._cue(preload("res://assets/sound/haunts/silver_salts.wav"),1.)

func album(story):
	var lines:=["Three shrines were built from the ferry’s doors.","V outdoors   /   Centre a shrine and stand still within 12 m. M shows the locations.",""]
	for id in range(1,4):
		if id not in sites:continue
		lines.append(("✓    " if id in seen else "·     ")+NAMES[id])
		lines.append(NOTES[id] if id in seen else "The glass is still clear.")
		lines.append("")
	if seen.size()==sites.size():
		lines.append("All three reflections show your back. Someone was standing where you are now.")
		lines.append("The three bells hold. Time in the Unkept moves more slowly.")
	else:lines.append("Each exposure gives one dreamglass. Complete the set to slow possession.")
	story._card("album","The ferry negatives   /   %d of %d"%[seen.size(),sites.size()],lines)

func advance(story,dt:float):
	near=0
	if story.indoor or story.game.driving or story.game.hud.large or not story.camera_found:
		roll.close()
		lower()
		return
	var camera:Camera3D=story.game.camera
	var best:=12.
	for id in sites:
		var shrine:MeshInstance3D=sites[id]
		var dist:=camera.global_position.distance_to(shrine.global_position+Vector3.UP*1.22)
		if dist<best:
			near=id
			best=dist
	if near:
		roll.close()
	else:
		roll.advance(story,dt)
	if not raised:return
	if near!=target:
		progress=0.
		target=near
	centered=false
	image.hide()
	if not target:return
	var item:MeshInstance3D=sites[target]
	var direction:=item.global_position+Vector3.UP*1.22-camera.global_position
	var facing:float=-camera.global_basis.z.dot(direction.normalized())
	centered=facing>.98 and best>1.58 and story.game.walking_speed<.22
	if target in seen:return
	progress=clampf(progress+dt*(1. if centered else -2.4),0.,SECONDS)
	# The negative moves separately from the effigy in the physical world.
	if progress>.16:
		image.show()
		var along:=smoothstep(.16,SECONDS,progress)
		var toward:=Vector3(-direction.x,0,-direction.z).normalized()
		image.global_position=item.global_position+toward*lerpf(.45,minf(best-.68,2.05),along)
		image.global_rotation=Vector3(0,atan2(-toward.x,-toward.z),0)
		image.pose(false,false,story.time,dt)
		image.head.rotation.z=-.7*along
		image.binding.visible=along>.6
		image.scale=Vector3.ONE*lerpf(.1,1.,smoothstep(.16,.81,progress))
	if progress<SECONDS:return
	seen.append(target)
	seen.sort()
	story.island.glass+=1
	story._cue(preload("res://assets/sound/haunts/shutter.wav"),1.)
	lower()
	album(story)

func draw_map(hud,center:Vector2,focus:Vector2,factor:float,radius:float):
	roll.map(hud,center,focus,factor,radius)
	for id in sites:
		var p:Vector3=sites[id].global_position
		var screen:=center+(Vector2(p.x,p.z)-focus)*factor
		if screen.distance_to(center)>radius-10.:continue
		var tint:=AMBER if id in seen else SILVER
		hud.draw_circle(screen,9.,INK)
		hud.draw_arc(screen,7.,0.,TAU,18,tint,2.,true)
		if hud.large:
			var dx:float=-14. if id!=3 else 14.
			hud.label(NAMES[id],screen+Vector2(dx,(-12 if id==2 else 6)),14,tint,HORIZONTAL_ALIGNMENT_RIGHT if dx<0. else HORIZONTAL_ALIGNMENT_LEFT)

func draw(hud):
	if not raised:
		if roll.index:
			hud.label("V    Photograph the figure    /    Lost roll",hud.size*Vector2(.5,.68),18,roll.TINT)
		elif near and near not in seen:
			hud.label("V    Raise the mourning camera",hud.size*Vector2(.5,.68),18,SILVER)
		return
	var c:Vector2=hud.size*.5
	var r:float=hud.size.y*.168
	var tint:=roll.TINT if roll.index else (SILVER if centered else AMBER)
	hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color(.06,.21,.23,.17))
	hud.draw_arc(c,r,0.,TAU,100,Color(.03,.05,.06,.78),5.,true)
	hud.draw_arc(c,r,0.,TAU,100,SILVER,1.,true)
	var elapsed:=roll.progress if roll.index else progress
	if elapsed>0.:
		hud.draw_arc(c,r,-PI*.5,TAU*elapsed/SECONDS-PI*.5,100,AMBER,4.,true)
	var text:="Find a shrine or a pink ring" if roll.enabled and not roll.complete else "Move within 12 m of a shrine"
	if roll.index:
		text="Hold still on the face"
		if hud.game.camera.position.distance_to(roll.spots[roll.index])<=2.:text="Take a step back"
	if target:
		text="Stand still and centre the mask" if not centered else "Hold still"
		if target in seen:text="Already developed"
		elif hud.game.camera.global_position.distance_to(sites[target].global_position+Vector3.UP*1.22)<=1.58:text="Take a step back"
	for i in 4:
		var v:=Vector2.from_angle(i*PI*.5)
		hud.draw_line(c+v*12.,c+v*25.,tint,2.)
	var at:=c+Vector2(0,r+41.)
	hud.draw_rect(Rect2(at-Vector2(226,23),Vector2(452,35)),INK)
	hud.label(text+"    /    V   Lower",at,17,tint)
