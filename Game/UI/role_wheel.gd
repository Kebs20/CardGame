extends Control

var angle: float = 0.0:
	set(value):
		angle = value
		queue_redraw()

func _draw() -> void:
	var center := size*.5
	var radius := minf(size.x,size.y)*.40
	var plate: Texture2D = PixelUI.icon("Buttons/SmallBlueRoundButton_Regular.png")
	draw_texture_rect(plate,Rect2(center-Vector2.ONE*(radius+30),Vector2.ONE*(radius+30)*2),false)
	for y in range(-int(radius),int(radius),4):
		for x in range(-int(radius),int(radius),4):
			var point := Vector2(x+2,y+2)
			if point.length()>radius:continue
			var half := fposmod(atan2(point.y,point.x)-angle,TAU)<PI
			draw_rect(Rect2(center+Vector2(x,y),Vector2(4,4)),Color("ae6648") if half else Color("477f94"))
	for half in range(2):
		var theta := angle+(half+.5)*PI
		var point := center+Vector2(cos(theta),sin(theta))*radius*.55
		draw_string(PixelUI.FONT,point-Vector2(57,-8),"SELVAGGI" if half==0 else "CONCORDIA",HORIZONTAL_ALIGNMENT_CENTER,114,22,PixelUI.CREAM)
	for step in range(5):
		draw_rect(Rect2(center+Vector2(-14+step*3,-radius-12+step*4),Vector2(28-step*6,4)),PixelUI.CREAM)
