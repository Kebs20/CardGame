extends Control

const ATTACK := Color("efa77c")
const DEFENSE := Color("8bdaeb")
const CREAM := Color("fff0cf")
var headings:Array[Label]=[]
var names:Array[Label]=[]
var values:Array[Label]=[]
var status:Label
var equation:Label
var verdict:Label
var progress:=0.
var resolved:=false
var roll:Dictionary={}

func label(text:String,rect:Rect2,font_size:int,color:Color) -> Label:
	var node:=Label.new()
	node.text=text;node.position=rect.position;node.size=rect.size
	node.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_override("font",PixelUI.FONT)
	node.add_theme_font_size_override("font_size",font_size)
	node.add_theme_color_override("font_color",color)
	add_child(node)
	PixelUI.fit_label(node,rect.size.x,font_size)
	return node

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	size=Vector2(740,118)
	for side in range(2):
		var x:float=14 if side==0 else 504
		var color:Color=ATTACK if side==0 else DEFENSE
		var glyph:=PixelSymbols.icon(self,"attack" if side==0 else "defense",20)
		glyph.position=Vector2(x,12);glyph.size=Vector2(20,20)
		headings.append(label("",Rect2(x+24,9,198,25),22,color))
		names.append(label("",Rect2(x,34,222,23),22,Color("c5c0ae")))
		values.append(label("",Rect2(x,58,222,48),44,CREAM))
	status=label("LANCIO DEI DADI",Rect2(244,10,252,22),21,Color("d5b579"))
	equation=label("",Rect2(244,35,252,32),34,CREAM)
	verdict=label("",Rect2(244,68,252,34),32,CREAM)
	_layout()

func _layout() -> void:
	var viewport_size:=get_viewport_rect().size
	var factor:float=minf(1.,(viewport_size.x-24.)/740.)
	scale=Vector2.ONE*factor
	position=Vector2(roundf((viewport_size.x-740.*factor)*.5),roundf(viewport_size.y-118.*factor-12.))

func begin(data:Dictionary,source_name:String,target_name:String) -> void:
	roll=data;resolved=false;progress=0.
	var profiles:Array=[data.attack,data.defense]
	for side in range(2):
		headings[side].text=("ATTACCO  " if side==0 else "DIFESA  ")+DiceRules.notation(profiles[side])
		PixelUI.fit_label(headings[side],198,22)
		names[side].text=source_name if side==0 else target_name
		PixelUI.fit_label(names[side],222,22)
		values[side].text="IN LANCIO" if profiles[side].count>0 else "0"
		values[side].add_theme_font_size_override("font_size",24)
		values[side].modulate.a=.7
	status.text="LANCIO DEI DADI";equation.text="ATTACCO - DIFESA"
	PixelUI.fit_label(equation,252,22)
	verdict.text="";show();queue_redraw()

func settle_side(side:int) -> void:
	var profile:Dictionary=roll.attack if side==0 else roll.defense
	var faces:Array=roll.attack_faces if side==0 else roll.defense_faces
	var total:int=roll.attack_total if side==0 else roll.defense_total
	values[side].text=str(total)
	if profile.bonus!=0 and not faces.is_empty():values[side].text="%d %+d = %d"%[faces[0],profile.bonus,total]
	PixelUI.fit_label(values[side],222,40 if profile.bonus!=0 else 48)
	values[side].modulate.a=1.

func show_result() -> void:
	if resolved:return
	resolved=true;settle_side(0);settle_side(1)
	status.text="RISULTATO"
	equation.text="%d - %d = %d"%[roll.attack_total,roll.defense_total,roll.damage]
	PixelUI.fit_label(equation,252,32)
	verdict.text="%d DANNI"%roll.damage if roll.damage>0 else "PARATA COMPLETA"
	PixelUI.fit_label(verdict,252,30)
	verdict.add_theme_color_override("font_color",ATTACK if roll.damage>0 else DEFENSE)
	queue_redraw()

func _process(_delta:float) -> void:
	_layout()
	queue_redraw()

func _draw() -> void:
	# Stepped corners and restrained brass inlay match the game's pixel borders.
	var outline:=PackedVector2Array([Vector2(6,0),Vector2(734,0),Vector2(734,6),Vector2(740,6),Vector2(740,112),Vector2(734,112),Vector2(734,118),Vector2(6,118),Vector2(6,112),Vector2(0,112),Vector2(0,6),Vector2(6,6)])
	draw_colored_polygon(outline,Color("977345"))
	draw_rect(Rect2(3,6,734,106),Color("18292e"))
	draw_rect(Rect2(6,3,728,112),Color("18292e"))
	draw_rect(Rect2(8,7,724,3),Color("354441"))
	draw_rect(Rect2(8,108,724,3),Color("101d25"))
	draw_line(Vector2(240,16),Vector2(240,99),Color("596057"),1.)
	draw_line(Vector2(500,16),Vector2(500,99),Color("596057"),1.)
	draw_rect(Rect2(20,110,200,2),ATTACK.darkened(.5))
	draw_rect(Rect2(520,110,200,2),DEFENSE.darkened(.5))
	if not resolved:draw_rect(Rect2(270,108,200*progress,2),Color("c4a268"))
