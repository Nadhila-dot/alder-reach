extends RefCounted
# One instance per survivor. The world owns the clock and supply cases.
const MEMORIES=[
	"You kept watch outside the dormitory while Mara counted heads.",
	"You hid the missing children’s names inside the chapel hymnals.",
	"You remember the blue tiles below the infirmary and a locked lift.",
	"Mara taught you to find the shore by following the sound of gulls."
]
var health:=100.
var hunger:=84.
var food:=1
var keepsakes:Array=[]
var gear:Array=[]
var memory:=0
const CHARMS=["Tide","Ember","Pearl"]
var circle:Array=[]
var amplified:bool:
	get:return circle.size()==3 and circle.count(circle[0])==3
var curse:float:
	get:
		var base:=96.-12.*mini(7,keepsakes.size())-2.*maxi(0,keepsakes.size()-7)
		return base*.5 if amplified else base

func count(id:String)->int:
	if id=="Ration":return food
	if id in CHARMS:return keepsakes.count(id)-circle.count(id)
	return gear.count(id)

func take_one(id:String)->bool:
	if count(id)<=0:return false
	if id=="Ration":food-=1
	elif id in CHARMS:keepsakes.erase(id)
	else:gear.erase(id)
	return true

func bind_charm(id:String)->bool:
	if id not in CHARMS or circle.size()>=3 or count(id)<=0:return false
	circle.append(id)
	return true

func restore(data:Dictionary):
	health=clampf(data.get("health",100.),0.,100.)
	hunger=clampf(data.get("hunger",84.),0.,100.)
	food=maxi(0,data.get("food",1))
	memory=clampi(data.get("memory",0),0,MEMORIES.size()-1)
	keepsakes.assign(data.get("keepsakes",[]))
	gear.assign(data.get("gear",[]))
	circle.clear()
	for id in data.get("circle",[]):bind_charm(id)

func snapshot()->Dictionary:
	return {"health":health,"hunger":hunger,"food":food,"memory":memory,
		"keepsakes":keepsakes.duplicate(),"gear":gear.duplicate(),"circle":circle.duplicate()}

func advance(dt:float,running:bool):
	hunger=maxf(0.,hunger-dt*(.21 if running else .125))
	if hunger<=0.:health=maxf(0.,health-dt*1.25)
	elif hunger>70.:health=minf(100.,health+dt*.22)

func eat()->bool:
	if food==0 or hunger>=100.:return false
	food-=1
	hunger=minf(100.,hunger+42.)
	return true
