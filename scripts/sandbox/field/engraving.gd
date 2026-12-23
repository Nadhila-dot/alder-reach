extends Control
# Logical points are scaled at draw time so the engine can rasterize type at
# the viewport's density. Both ink layers use the same instruments and glyphs.
const ART=preload("res://assets/field/specimens.png")
const TIDE_LOCKET=preload("res://assets/field/tide_locket.png")
const INVENTORY_CUTS=preload("res://assets/field/inventory_cuts.png")
const PRINTS=preload("res://assets/field/prints.png")
const BRUSH=preload("res://assets/field/rubbed.png")
const X=[0,251,501,754,1004,1254]
const Y=[0,263,505,757,1009,1254]
const BX=[0,318,632,947,1262]
const TOP=[20,20,20,20,410,436,457,434,632,632,632,632,1025,955,1005,1005]
const BOTTOM=[335,335,335,335,558,526,507,526,920,920,920,920,1159,1210,1188,1188]
const ITEMS=["Tide","Ember","Pearl","Ration","Shiv","Bow"]
var prefs:=preload("res://scripts/sandbox/field/preferences.gd").new()
var BONE:Color
var GOLD:Color
var INK:Color
var BLOOD:Color
var MIST:Color
var body:Font
var script_face:Font
var narrow:Font
var spaced:=FontVariation.new()
var h:Control
var island
var shown:=-1.
var elapsed:=0.
var pulse:=0.
var panel:=false
var on_paper:=false
const FRAME=preload("res://backgrounds/Load Screen.png")
const PICKER=preload("res://bg-items/picker.png")
const FLOWER=preload("res://bg-items/flower.png")
const GILT=Color(1.,.75,.42)
var press:Font
const VERMILION=Color("f15d41")


func setup_ink():
	body=theme.default_font
	press=theme.get_font("print","Field")
	script_face=theme.get_font("title","Field")
	BONE=theme.get_color("ivory","Field")
	GOLD=theme.get_color("brass","Field")
	MIST=theme.get_color("verdigris","Field")
	INK=theme.get_color("ink","Field")
	BLOOD=theme.get_color("alert","Field")
	narrow=theme.get_font("heading","Field")
	spaced.base_font=narrow
	spaced.spacing_glyph=3

func brush(i:int,p:Vector2,extent:Vector2,tone:Color,fraction:=1.,mirror:=false):
	if fraction<=0. or tone.a<=.004:return
	var x:=i%4
	var src:=Rect2(BX[x],TOP[i],(BX[x+1]-BX[x])*fraction,BOTTOM[i]-TOP[i])
	var dest:=Rect2(p-extent*.5,Vector2(extent.x*fraction,extent.y))
	if mirror:dest.size*=-1.
	h.draw_texture_rect_region(BRUSH,dest,src,tone)

# Overlap opposing dry brush marks to leave broken edges around solid ink.
# The span describes the type area, excluding the frayed ends.
func ink_block(at:Vector2,span:Vector2,a:=1.):
	if a<=.005:return
	var ink:=Color(.012,.012,.016,a*(1. if prefs.contrast else .87))
	var size:=span*Vector2(1.19,1.28)
	brush(4,at-Vector2(2,1),size,ink)
	brush(4,at+Vector2(3,2),size,ink,1.,true)
	brush(5,at,span*Vector2(1.23,1.16),Color(ink,.6*a))

func rule(at:Vector2,width:float,tint:Color):
	brush(6,at,Vector2(width,4.),tint)
	brush(6,at,Vector2(width,4.),tint,1.,true)

func imprint(s:String,at:Vector2,px:int,tint:Color,limit:float):
	var n:=roundi(px*prefs.type_size)
	var w:=press.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
	if w>limit:n=maxi(12,floori(n*limit/w))
	h.draw_string(press,at-Vector2(limit*.5,0),s,HORIZONTAL_ALIGNMENT_CENTER,limit,n,tint)

func bulletin(message:String,at:Vector2,amount:=1.,warning:=false):
	if amount<=.005:return
	var parts:=message.split("    /    ",false,1)
	if parts.is_empty():return
	var wide:=parts.size()==2
	var width:=clampf(script_face.get_string_size(parts[0],HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(28.*prefs.type_size)).x+54.,244.,512.)
	if wide:width=maxf(width,minf(512.,parts[1].length()*9.*prefs.type_size+50.))
	ink_block(at,Vector2(width,94 if wide else 62),amount)
	on_paper=true
	text(parts[0],at+Vector2(0,-10 if wide else 8),28,Color(VERMILION if warning else BONE,amount),true,true,width-26.)
	if wide:
		rule(at, width-30.,Color(BONE,.56*amount))
		var danger:=parts[1].begins_with("Curse") or parts[0]=="Nightfall"
		text(parts[1],at+Vector2(0,30),24,Color(VERMILION if danger else BONE,amount),true,true,width-24.)
	on_paper=false

# Retarget from the visible position when the player changes selection quickly.
var cursors:={}
func moving_picker(id:String,at:Vector2,width:float,gap:float,alpha:=1.):
	if not cursors.has(id) or prefs.still:
		cursors[id]={"start":at,"target":at,"time":elapsed}
	var cursor:Dictionary=cursors[id]
	var t:=clampf((elapsed-cursor.time)/.14,0.,1.)
	var pos:Vector2=cursor.start.lerp(cursor.target,sin(t*PI*.5))
	if cursor.target!=at:
		cursor.start=pos
		cursor.target=at
		cursor.time=elapsed
	picker(pos,width,gap,alpha)

# The start menu's two leaf rules have generous transparent margins.
# Stretch the connecting hairline only, preserving the engraved ends.
func picker(at:Vector2,width:float,gap:float,alpha:=1.):
	for side in [-1,1]:
		var center:=at+Vector2(0,side*gap*.5)
		var y:=116. if side<0 else 349.
		var end:=minf(26.,width*.145)
		var left:=center-Vector2(width*.5,end*.44)
		var tint:=Color(GILT,alpha)
		h.draw_texture_rect_region(PICKER,Rect2(left,Vector2(end,end*.88)),Rect2(0,y-40,92,80),tint)
		h.draw_texture_rect_region(PICKER,Rect2(left+Vector2(end,0),Vector2(width-2.*end,end*.88)),Rect2(92,y-40,316,80),tint)
		h.draw_texture_rect_region(PICKER,Rect2(left+Vector2(width-end,0),Vector2(end,end*.88)),Rect2(408,y-40,92,80),tint)

func flower(at:Vector2,width:float,alpha:=1.):
	h.draw_texture_rect(FLOWER,Rect2(at-Vector2.ONE*width*.5,Vector2.ONE*width),false,Color(GILT,alpha))

func wash(p:Vector2,extent:Vector2,a:float):
	brush(1,p,extent,Color("070e12",minf(1.,a*(1.5 if prefs.contrast else .87))))

func label(s:String,p:Vector2,px:int,tint:=BONE,center:=false,limit:=1000.):
	text(s.to_upper(),p,px,tint,center,false,limit,true)

func text(s:String,p:Vector2,px:int,tint:=BONE,center:=false,title:=false,limit:=1000.,caps:=false):
	if tint.a<=.005 or s.is_empty():return
	var face:Font=script_face if title else ((spaced if panel else narrow) if caps else body)
	var n:=roundi(px*(prefs.type_size if px<29 else 1.))
	var w:=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
	if w>limit:
		n=maxi(11,floori(n*limit/w))
		w=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
	if center:p.x-=w*.5
	if prefs.contrast and tint.a>.43 and not on_paper:tint=Color(tint.lightened(.32),maxf(.95,tint.a))
	if title or (not on_paper and (not panel or prefs.contrast or px<=22)):
		h.draw_string_outline(face,p+Vector2(0,1),s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,5 if prefs.contrast else 3,Color(0,0,0,tint.a*(.65 if not panel else .46)))
	h.draw_string(face,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,tint)

func mark(i:int,p:Vector2,width:float,c:Color,shadow:=true):
	var x:=i%5
	var y:=i/5
	var src:=Rect2(X[x],Y[y],X[x+1]-X[x],Y[y+1]-Y[y])
	var dest:=Rect2(p-Vector2.ONE*width*.5,Vector2.ONE*width)
	if shadow and not on_paper:h.draw_texture_rect_region(PRINTS,Rect2(dest.position+Vector2(0,1.6),dest.size),src,Color(0,0,0,c.a*.92))
	h.draw_texture_rect_region(PRINTS,dest,src,c)

func category_icon(i:int,p:Vector2,tone:Color):
	var cell:=INVENTORY_CUTS.get_size()*.5
	var src:=Rect2(cell*Vector2(i%2,i/2),cell)
	# Allow for the pendant's bail and the space above the folded parcel.
	var span:Vector2=Vector2.ONE*[41.,44.,43.,45.][i]
	var dest:=Rect2(p-span*.5,span)
	h.draw_texture_rect_region(INVENTORY_CUTS,dest,src,tone)

func specimen(i:int,p:Vector2,width:float,a:=1.):
	var art:Texture2D=ART
	var src:=Rect2(512*(i%3),512*(i/3),512,512)
	if ITEMS[i]=="Tide":
		art=TIDE_LOCKET
		src=Rect2(Vector2.ZERO,art.get_size())
		width*=.87
	var dest:=Rect2(p-Vector2.ONE*width*.5,Vector2.ONE*width)
	h.draw_texture_rect_region(art,Rect2(dest.position+Vector2(1,4),dest.size),src,Color(0,0,0,.62*a))
	h.draw_texture_rect_region(art,dest,src,Color(1,1,1,a))

func key_width(key:String)->float:
	return maxf(34.,body.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x*1.22+18)

func keycap(key:String,p:Vector2,c:Color):
	var width:=key_width(key)
	if panel or on_paper:
		h.draw_string(body,p-Vector2(width*.5,-5),key,HORIZONTAL_ALIGNMENT_CENTER,width,16,Color(GOLD,c.a))
		return
	brush(15,p+Vector2(0,1.6),Vector2(width,29),Color(INK,c.a*.8))
	brush(15,p,Vector2(width,29),c)
	h.draw_string(body,p-Vector2(width*.5,-5),key,HORIZONTAL_ALIGNMENT_CENTER,width,16,Color(INK,c.a))

func prompt(k:String,s:String,p:Vector2,c:=BONE,extent:=135.):
	var use_script:bool=panel or on_paper or island.train.riding
	var half:=key_width(k)*.5
	keycap(k,p+Vector2(half,0),c)
	text(s,p+Vector2(half*2+5,7),23 if use_script else 18,c,false,use_script,extent-half*2-6)

func sigil(p:Vector2,r:float,a:float):
	var full:bool=island.player.amplified
	var critical:=shown>=90. and not full
	var tone:Color=MIST if full else (BLOOD if critical else GOLD)
	var beat:=.5 if prefs.still else .5+.5*sin(elapsed*2.6)
	brush(9,p,Vector2.ONE*r*2.49,Color(BONE,.32*a))
	brush(9,p,Vector2.ONE*r*2.49,Color(tone,a),clampf(shown*.01,0.,1.))
	mark(24,p-Vector2(0,r*.28),r*1.23,Color(tone.lerp(BONE,.18+.35*beat if critical else .35),a))
	text("%d%%"%roundi(shown),p+Vector2(0,r*.62),roundi(r*.5),Color(BONE,a),true,false,r*1.5)
	label("Warded" if full else "Curse",p+Vector2(0,r+14),16,Color(tone,a),true)
