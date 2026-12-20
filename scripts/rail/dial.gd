extends Node2D
# Render the enamel face once. Only the physical needle moves.
var title:String
var units:String
var maximum:int
func _draw():
	var m:=Vector2(192,192)
	var dark:=Color("24262a")
	var font:=ThemeDB.fallback_font
	draw_circle(m,192,Color("695744"))
	for j in 16:
		draw_circle(m,188-j*2,Color("85755e").lerp(Color("d4c7a7"),smoothstep(0.,15.,j)))
	draw_arc(m,166,0,TAU,120,dark,1.4,true)
	draw_arc(m,179,0,TAU,120,dark,3.,true)
	for j in 51:
		var a:=deg_to_rad(137.+j*5.24)
		var v:=Vector2.from_angle(a)
		var major:=j%5==0
		var danger:=j>=45 and units in ["PSI","KM/H"]
		draw_line(m+v*161,m+v*(137 if major else 150),Color("aa2f1e") if danger else dark,5 if major else 2,true)
		if j%10==0:
			draw_string(font,m+v*113-Vector2(47,-9),str(maximum*j/50),HORIZONTAL_ALIGNMENT_CENTER,94,30,dark)
	draw_string(font,Vector2(0,157),units,HORIZONTAL_ALIGNMENT_CENTER,384,21,dark)
	draw_string(font,Vector2(0,277),title,HORIZONTAL_ALIGNMENT_CENTER,384,25,dark)
	draw_string(font,Vector2(0,310),"B  •  R",HORIZONTAL_ALIGNMENT_CENTER,384,15,Color("936333"))
