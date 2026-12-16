extends Node3D
const Props=preload("res://scripts/sandbox/props.gd")
var lid:MeshInstance3D
var item:MeshInstance3D
var kind:String
var opened:=false
var taken:=false
var loose:=false
var point:Vector2
var index:int

func setup(land,p:Vector2,number:int,id:String,angle:float,state:int):
	point=p
	index=number
	kind=id
	loose=number<0 or id in ["Bow","Shiv"]
	opened=loose or state>=1
	taken=state==2
	position=land.at(p)
	rotation.y=angle
	if not loose:
		Props.mount(self,"Case")
		lid=Props.mount(self,"Lid",Vector3(0,.484,-.32))
		lid.rotation.x=-1.94 if opened else 0.
		land.obstacle(p,.46,position.y+.53)
		for i in 2:
			var tag:=Label3D.new()
			tag.text="MH    /    %03d"%(index+1)
			tag.position=Vector3(0,.31 if i==0 else .533,-.309 if i==0 else .372)
			tag.rotation.y=PI if i==0 else 0.
			if i:tag.position=Vector3(.17,.213,.336)
			tag.pixel_size=.00084
			tag.font_size=31
			tag.outline_size=0
			tag.modulate=Color("ead5a2")
			tag.visibility_range_end=12.
			add_child(tag)
	item=Props.mount(self,id,Vector3(0,.08 if loose else .415,0))
	item.visible=opened and not taken
	item.rotation.y=.32 if loose else -.3
	if loose:
		var axis:=Vector2(sin(angle+.32),cos(angle+.32))*(.55 if id=="Bow" else .16)
		item.rotation.x=atan2(land.height(p-axis)-land.height(p+axis),axis.length()*2.)

func reveal():
	opened=true
	item.show()

func remove_item():
	item.hide()
	taken=true

func refill():
	taken=false
	opened=false
	lid.rotation.x=0.
	item.hide()
