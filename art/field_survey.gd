extends SceneTree
# Run with godot --headless --script res://art/field_survey.gd -- --baked
# Signed shoreline at 4 samples/metre. No illustrated terrain, roads or pins.
const RES=2048
const OUT="res://assets/field/"
var distance:=PackedFloat32Array()
var noise:=FastNoiseLite.new()

func _initialize():
	var land=preload("res://scripts/land.gd").new(load("res://baked/bellwether.res"))
	var rail=preload("res://scripts/rail/route.gd").new()
	rail.configure(rail.COAST,true)
	rail.grade(land)
	var wet:=PackedByteArray()
	wet.resize(RES*RES)
	distance.resize(RES*RES)
	distance.fill(200.)
	for y in RES:
		for x in RES:
			var p:=(Vector2(x,y)+Vector2(.5,.5))*.25-Vector2.ONE*256.
			var i:=x+y*RES
			wet[i]=int(land.sample(land.heights,p)<0.)
			if x and wet[i]!=wet[i-1]:
				distance[i]=.5
				distance[i-1]=.5
			if y and wet[i]!=wet[i-RES]:
				distance[i]=.5
				distance[i-RES]=.5
	# Chamfer transform for engraved parallel water lines.
	for direction in [1,-1]:
		for y in range(1,RES-1):
			for x in range(1,RES-1):
				var i:=y*RES+x
				if direction<0:i=RES*RES-i-1
				var j:int=i-direction*RES
				distance[i]=minf(distance[i],minf(1.+minf(distance[i-direction],distance[j]),1.4142+minf(distance[j-1],distance[j+1])))
	for i in distance.size():
		wet[i]=clampi(roundi(128.+distance[i]*(-1. if wet[i] else 1.)),0,255)
	var img:=Image.create_from_data(RES,RES,false,Image.FORMAT_L8,wet)
	if img.save_png(OUT+"shoreline.png")!=OK:quit(1);return
	noise.seed=842
	noise.frequency=1.
	noise.fractal_octaves=3
	if paper().save_png(OUT+"vellum.png")!=OK:quit(1);return
	quit(roll().save_png(OUT+"roller.png"))

func field(x:float,y:float)->float:
	return noise.get_noise_2d(x,y)

func paper()->Image:
	var paper_img:=Image.create(1024,1024,false,Image.FORMAT_RGBA8)
	var rng:=RandomNumberGenerator.new()
	rng.seed=2911
	for y in 1024:
		var left:=8.+field(y*.012,8)*10.+field(y*.22,1)*4.
		var right:=1016.+field(y*.022,3)*11.+field(y*.2,0)*3.
		for x in 1024:
			var d:=minf(x-left,right-x)+rng.randf_range(-1.,1.)
			var grain:=field(x*.43,y*.48)*.09+field(x*.022,y*.025)*.063
			grain+=field(x*.0031,y*.004)*.12+field(x*.021,y*.58)*.037
			var stain:=smoothstep(.29,.65,field(x*.014,y*.013)+grain)*.094
			var fade:=exp(-maxf(0,d)*.058)
			var light:=.924+grain-stain-.16*fade-.26*(1.-smoothstep(0.,3.,d))
			paper_img.set_pixel(x,y,Color(light,light-.077-.063*fade,light-.218-.18*fade,clampf(d,0.,1.)))
	return paper_img

# Brass end caps, a dark wood pin and a hand-rolled lip. The second roller
# uses the same strip upside down. Only the distance between the rolls animates.
func roll()->Image:
	var strip:=Image.create(1536,96,false,Image.FORMAT_RGBA8)
	for x in 1536:
		var u:=mini(x,1535-x)
		var radius:=15.
		var color:=Color("704227")
		if u<24:
			radius=sqrt(maxf(0.,1.-pow((u-16.)/16.,2.)))*24.
			color=Color("b78748")
		elif u<34 or u>46 and u<64:
			radius=28. if u<34 else 43.
			color=Color("b58243") if u%7 else Color("6e4826")
		elif u>=64:
			radius=38.+field(x*.008,.4)*4.+field(x*.16,.2)*1.5
			color=Color("ecd7ac")
			if u<70:color=Color("916c4e")
			if u<89:color*=.85
		for y in 96:
			var t:=(y-47.+field(x*.006,3.)*2.)/maxf(.01,radius)
			if absf(t)>1.:continue
			var v:=.51+.45*sqrt(1.-t*t)-.19*t+.14*exp(-pow((t+.38)*6.,2.))
			v+=.08*field(x*.13,y*.51)+.042*field(x*.022,y*.065)
			if u>=64 and absf(t-.68-field(x*.017,1)*.045)<.032:v-=.25
			var c:=color*v
			c.a=clampf((1.-absf(t))*radius,0.,1.)
			strip.set_pixel(x,y,c)
	return strip
