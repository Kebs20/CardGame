extends Control
var angle:float=0.:
	set(value):angle=value;queue_redraw()
func _draw() -> void:
	var center:Vector2=(size*.5).floor()
	var radius:=minf(size.x,size.y)*.40
	for y in range(-int(radius)-15,int(radius)+15,3):
		for x in range(-int(radius)-15,int(radius)+15,3):
			var p:=Vector2(x+1.5,y+1.5);var d:=p.length()
			if d>radius+12:continue
			var theta:=atan2(p.y,p.x)-angle
			var wild:=fposmod(theta,TAU)<PI
			var color:=Color("493529")
			if d>radius+6:color=Color("99704a") if y>0 else Color("e0be7c")
			elif d>radius:color=Color("302b2c")
			elif d>radius-8:color=Color("ba985a")
			else:
				color=Color("8d4038") if wild else Color("285c70")
				if absf(sin(theta))<.025:color=Color("ddbd7c")
				if d>radius-17 and fposmod(theta*20.,TAU)<.35:color=Color("e0bd77")
			if d<13:color=Color("dfbe78") if d>6 else Color("62402e")
			draw_rect(Rect2(center+Vector2(x,y),Vector2(3,3)),color)
	for half in range(2):
		var theta:=angle+(float(half)+.5)*PI
		var at:Vector2=(center+Vector2(cos(theta),sin(theta))*radius*.55).snapped(Vector2.ONE*3)
		if half==1:
			for row in range(11):
				var width:int=27 if row<6 else 27-(row-5)*4
				draw_rect(Rect2(at+Vector2(-width*.5,-20+row*3),Vector2(width,3)),Color("e6d0a0"))
			draw_rect(Rect2(at+Vector2(-3,-15),Vector2(6,27)),Color("315d6b"))
			draw_rect(Rect2(at+Vector2(-9,-3),Vector2(18,3)),Color("315d6b"))
		else:
			for claw in range(3):
				for step in range(10):
					draw_rect(Rect2(at+Vector2(-18+claw*12+floor(step*.4)*3,-15+step*3),Vector2(6,3)),Color("f1d19d"))
	for row in range(7):draw_rect(Rect2(center+Vector2(-12+row*1.5,-radius-21+row*3),Vector2(24-row*3,3)),Color("f3da9b"))
	draw_string(PixelUI.FONT,Vector2(0,size.y-1),"SELVAGGI     /     CONCORDIA",HORIZONTAL_ALIGNMENT_CENTER,size.x,24,PixelUI.INK)
