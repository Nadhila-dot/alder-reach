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
var curse:float:
	get:return maxf(12.,96.-12.*keepsakes.size())

func restore(data:Dictionary):
	health=clampf(data.get("health",100.),0.,100.)
	hunger=clampf(data.get("hunger",84.),0.,100.)
	food=maxi(0,data.get("food",1))
	memory=clampi(data.get("memory",0),0,MEMORIES.size()-1)
	keepsakes.assign(data.get("keepsakes",[]))
	gear.assign(data.get("gear",[]))

func snapshot()->Dictionary:
	return {"health":health,"hunger":hunger,"food":food,"memory":memory,
		"keepsakes":keepsakes.duplicate(),"gear":gear.duplicate()}

func advance(dt:float,running:bool):
	hunger=maxf(0.,hunger-dt*(.21 if running else .125))
	if hunger<=0.:health=maxf(0.,health-dt*1.25)
	elif hunger>70.:health=minf(100.,health+dt*.22)

func eat()->bool:
	if food==0 or hunger>=100.:return false
	food-=1
	hunger=minf(100.,hunger+42.)
	return true
