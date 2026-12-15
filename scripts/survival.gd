extends Node3D

const Outpost=preload("res://scripts/outpost.gd")
const LOG_SECONDS=65.
const WARM_RADIUS=5.6
@export_range(30.,1200.) var day_seconds:=180.
@export_range(30.,1200.) var night_seconds:=120.

# Map time and stores are shared. The backpack and vital signs belong to the survivor.
var game
var camps:Array[Outpost]=[]
var drops:Array[Outpost]=[]
var elapsed:=0.
var day:=1
var night:bool:
	get:return elapsed>=day_seconds
var darkness:float:
	get:return smoothstep(day_seconds-34.,day_seconds+9.,elapsed)*(1.-smoothstep(day_seconds+night_seconds-18.,day_seconds+night_seconds,elapsed))
var health:=100.
var food:=93.
var warmth:=100.
var wood:=0
var meals:=1
var dead:bool:
	get:return health<=0.
var protected:=false
var cause:=""
var hurt:=0.

func setup(world):
	game=world
	for point in get_children():
		if point is Outpost:
			point.setup(game.land)
			if point.shelter:camps.append(point)
			else:drops.append(point)
	restore(game.survival_data)
	if day==1 and elapsed<1.:game.hud.notice("M   Find supplies and a camp before dark")

func actor()->Vector2:
	return game.here if game.driving else game.walker

func nearest(points:Array[Outpost],radius:float)->Outpost:
	var best:Outpost
	var p:=actor()
	for point in points:
		var d:=p.distance_to(point.center)
		if d<=radius:
			radius=d
			best=point
	return best

func interact(key:Key):
	if dead:return
	var camp:=nearest(camps,3.6)
	if key==KEY_B:
		if food>=95. and health>=95.:game.hud.notice("Already full")
		elif meals>0 or (camp and camp.meals>0):
			if meals>0:meals-=1
			else:camp.meals-=1
			food=minf(100.,food+48.)
			health=minf(100.,health+13.)
			game.hud.notice("Ate one ration")
		else:game.hud.notice("No rations left")
		return
	if game.driving:
		game.hud.notice("Stop and press F to get out")
		return
	if key==KEY_G:
		if not camp:game.hud.notice("Store food at a camp")
		elif meals<=0:game.hud.notice("No rations to store")
		else:
			meals-=1
			camp.meals+=1
			game.hud.notice("Stored a ration in the camp pantry")
		return
	if camp:
		if wood<=0:game.hud.notice("Find firewood in a supply crate")
		elif camp.fuel>=night_seconds:game.hud.notice("Enough wood for a full night")
		else:
			wood-=1
			camp.fuel+=LOG_SECONDS
			game.hud.notice("Fire stoked" if night else "Wood stacked    ·    Fire starts at dusk")
			camp.refresh(night,elapsed)
		return
	var drop:=nearest(drops,2.6)
	if not drop:game.hud.notice("M   Find a supply crate or camp")
	elif drop.searched:game.hud.notice("Empty until dawn")
	else:
		drop.searched=true
		wood+=1
		meals+=1
		drop.refresh(night,elapsed)
		if game.island:game.island.glass+=1
		game.hud.notice("+1 wood    ·    +1 ration    ·    +1 dreamglass")

func damage(amount:float,reason:String):
	if dead or amount<=0.:return
	health=maxf(0.,health-amount)
	if amount>1.:hurt=.7
	if dead:
		cause=reason
		game.hud.visible=true
		game.hud.large=false
		game.sound.mute(true)
		if game.haunting:game.haunting.mute(true)

func struck():
	if protected:return
	if game.mercy and game.mercy.negatives.bound:
		game.mercy.negatives.bound=false
		game.hud.notice("The salt knot snapped. The watcher missed you.")
		return
	damage(13. if not night else 26.,"The visitor caught you")

func advance(dt:float):
	if dead:return
	dt=minf(dt,.25)
	hurt=maxf(0.,hurt-dt)
	var before:=elapsed
	elapsed+=dt
	var burn:=maxf(0.,minf(elapsed,day_seconds+night_seconds)-maxf(before,day_seconds))
	for camp in camps:
		camp.fuel=maxf(0.,camp.fuel-burn)
	if elapsed>=day_seconds+night_seconds:
		elapsed-=day_seconds+night_seconds
		day+=1
		for drop in drops:
			drop.searched=false
			drop.refresh(false,elapsed)
		game.hud.notice("Night %d survived    ·    Supplies replenished"%(day-1))
	elif before<day_seconds and night:game.hud.notice("Nightfall    ·    Stay close to a fire")
	elif before<day_seconds-35. and elapsed>=day_seconds-35.:game.hud.notice("Dusk in 35 seconds    ·    Stack wood at camp")
	for camp in camps:camp.refresh(night,elapsed)
	var near:=nearest(camps,WARM_RADIUS)
	protected=night and near!=null and near.fuel>0.
	var exertion:float=0. if game.driving else game.walking_speed
	food=maxf(0.,food-dt*(.22+.017*exertion))
	var cold:float=(1.14 if game.driving else 1.47)+minf(.35,.035*(day-1))
	if game.mercy and game.mercy.sheltered:protected=true
	if protected:warmth=minf(100.,warmth+dt*5.)
	elif night:warmth=maxf(0.,warmth-dt*cold)
	else:warmth=minf(100.,warmth+dt*1.45)
	if warmth<=0.:damage(3.6*dt,"The cold took you")
	if food<=0.:damage(1.6*dt,"You ran out of food")
	if not dead and protected and food>25. and warmth>50.:health=minf(100.,health+dt*.64)

func snapshot()->Dictionary:
	var stores:={}
	for camp in camps:stores[str(camp.name)]=[camp.fuel,camp.meals]
	var taken:Array[String]=[]
	for drop in drops:
		if drop.searched:taken.append(str(drop.name))
	return {"day":day,"elapsed":elapsed,"stores":stores,"taken":taken,"cause":cause,
		"survivor":{"health":health,"warmth":warmth,"food":food,"wood":wood,"meals":meals}}

func restore(data:Dictionary):
	day=maxi(1,data.get("day",1))
	elapsed=clampf(data.get("elapsed",0.),0.,day_seconds+night_seconds)
	cause=data.get("cause","")
	var stats:Dictionary=data.get("survivor",{})
	health=clampf(stats.get("health",100.),0.,100.)
	warmth=clampf(stats.get("warmth",100.),0.,100.)
	food=clampf(stats.get("food",93.),0.,100.)
	wood=maxi(0,stats.get("wood",0))
	meals=maxi(0,stats.get("meals",1))
	for camp in camps:
		var store:Array=data.get("stores",{}).get(str(camp.name),[0.,0])
		camp.fuel=maxf(0.,store[0])
		camp.meals=maxi(0,store[1])
		camp.refresh(night,elapsed)
	for drop in drops:
		drop.searched=str(drop.name) in data.get("taken",[])
		drop.refresh(night,elapsed)
	var near:=nearest(camps,WARM_RADIUS)
	protected=night and near!=null and near.fuel>0.

func retry():
	if not dead:return
	if game.mercy:game.mercy.retry()
	game.driving=true
	game.here=game.SPAWN
	game.yaw=0.
	game.recover()
	game.paused=false
	hurt=0.
	restore({"day":day})
	if game.haunting:game.haunting.reset_at_dawn()
	game.sound.mute(false)
	if game.session and not game.session.checkpoint(game):game.hud.notice("Save failed")

func draw_map(hud,center:Vector2,focus:Vector2,scale_map:float,radius:float):
	for drop in drops:
		var p:=center+(drop.center-focus)*scale_map
		if drop.searched or p.distance_to(center)>radius-6.:continue
		hud.draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),hud.INK)
		hud.draw_rect(Rect2(p-Vector2(2.5,2.5),Vector2(5,5)),Color("a1ede1"))
	for camp in camps:
		var p:=center+(camp.center-focus)*scale_map
		if p.distance_to(center)>radius-8.:continue
		hud.draw_circle(p,8.,hud.INK)
		var color:Color=Color("ff7541") if camp.fuel>0. else hud.GOLD
		hud.draw_polyline(PackedVector2Array([p+Vector2(-5,4),p+Vector2(0,-5),p+Vector2(5,4)]),color,2.5,true)
	if hud.large:hud.label("Mint square    Supplies       /       Tent    Camp",center+Vector2(0,radius-40),15)

func draw(hud):
	if dead:
		hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color(.025,.012,.016,.91))
		var c:Vector2=hud.size*.5
		hud.label(cause,c-Vector2(0,41),38)
		hud.label("DAY %02d     /     %d nights survived"%[day,day-1],c+Vector2(0,5),18,hud.GOLD)
		hud.label("Enter    Retry this day at dawn       •       Esc    Save and return to menu",c+Vector2(0,78),21)
		return
	if hud.large:return
	if hurt>0.:hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color(.53,.04,.01,.21*hurt))
	var left:=HORIZONTAL_ALIGNMENT_LEFT
	var secs:=ceili(day_seconds+(night_seconds if night else 0.)-elapsed)
	var clock:="Dawn" if night else "Dusk"
	hud.draw_rect(Rect2(25,24,292,165),Color(.025,.054,.059,.77))
	hud.draw_rect(Rect2(25,24,3,165),hud.GOLD)
	hud.label("%s %02d"%["NIGHT" if night else "DAY",day],Vector2(43,53),18,hud.GOLD,left)
	hud.label("%s in %d:%02d"%[clock,secs/60,secs%60],Vector2(299,53),16,hud.PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
	var levels:=[health,warmth,food]
	var colors:=[Color("dc8068"),Color("efb357"),Color("a7cfb3")]
	for i in 3:
		var y:=79.+i*27.
		hud.label(["Health","Warmth","Food"][i],Vector2(43,y),15,hud.PAPER,left)
		hud.draw_rect(Rect2(123,y-9,175,6),Color("415052"))
		hud.draw_rect(Rect2(123,y-9,1.75*levels[i],6),colors[i] if levels[i]>20. else Color("ff4935"))
	hud.label("Wood  %d     /     Rations  %d     ·     B  Eat"%[wood,meals],Vector2(43,171),15,hud.PAPER,left)
	if game.mercy and (game.mercy.indoor or game.mercy.prompt()!=""):return
	var camp:=nearest(camps,WARM_RADIUS)
	var drop:=nearest(drops,3.5)
	var hint:=""
	if camp:
		hint="Fire  %ds    ·    Pantry  %d"%[ceili(camp.fuel),camp.meals]
		if game.driving:hint+="    ·    F  Get out"
		elif actor().distance_to(camp.center)<=3.6:hint+="    ·    E  Add wood    G  Store food"
		else:hint+="    ·    Move closer to stock camp"
	elif drop and not drop.searched:
		hint="F   Get out for supplies" if game.driving else "E   Take wood and food" if actor().distance_to(drop.center)<=2.6 else "Move closer to the crate"
	elif warmth<30.:hint="Freezing    ·    Find a lit camp"
	elif food<25.:hint="Hungry    ·    B  Eat"
	elif day==1 and elapsed<26.:hint="M   Find two crates, then add both logs to a camp"
	if hint!="":hud.label(hint,Vector2(hud.size.x*.5,50),17,hud.PAPER)
