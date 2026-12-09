class_name PixelUI
extends RefCounted

const FONT = preload("res://Game/UI/Fonts/PixelifySans.ttf")
const BASE := "res://Game/UI/TinySwords/"
const INK := Color("443329")
const CREAM := Color("fff1ce")
static var textures: Dictionary = {}

static func icon(path: String) -> Texture2D:
	if not textures.has(path):textures[path] = art(load(BASE+path))
	return textures[path]

# Tiny Swords sheets separate their nine-slice pieces with 64px gutters.
# Assemble the provided pieces at runtime, preserving the original artwork.
static func sheet(path: String, edge: int = 64, row: int = -1) -> Texture2D:
	var key := path+str(row)
	if textures.has(key):return textures[key]
	var source: Image = load(BASE+path).get_image()
	if source.is_compressed():source.decompress()
	var horizontal_only := row >= 0 or source.get_height()==64
	var sizes := [edge,64,edge]
	var starts := [0,edge+64,edge+192]
	var width := edge*2+64
	var result := Image.create(width, source.get_height() if source.get_height()==64 else (128 if row>=0 else width),false,Image.FORMAT_RGBA8)
	var dx := 0
	for x in range(3):
		if horizontal_only:
			result.blit_rect(source,Rect2i(starts[x],maxi(0,row)*128,sizes[x],result.get_height()),Vector2i(dx,0))
		else:
			var dy := 0
			for y in range(3):
				result.blit_rect(source,Rect2i(starts[x],starts[y],sizes[x],sizes[y]),Vector2i(dx,dy))
				dy += sizes[y]
		dx += sizes[x]
	var texture := ImageTexture.create_from_image(result.get_region(result.get_used_rect()))
	textures[key] = texture
	return texture

static func style(texture: Texture2D, border: int = 16, padding: int = 14) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = texture
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		box.set_texture_margin(side,border)
		box.set_content_margin(side,padding)
	return box

static func paper() -> StyleBoxTexture:
	return style(sheet("Papers/RegularPaper.png"),16,16)

static func wood() -> StyleBoxTexture:
	return style(sheet("Wood Table/WoodTable.png",128),20,24)

static func ribbon(row: int = 0) -> StyleBoxTexture:
	var box := style(sheet("Ribbons/BigRibbons.png",128,row),18,10)
	box.texture_margin_left = 70
	box.texture_margin_right = 70
	box.content_margin_left = 42
	box.content_margin_right = 42
	return box

static func button(pressed: bool = false) -> StyleBoxTexture:
	var box := style(sheet("Buttons/BigBlueButton_"+("Pressed" if pressed else "Regular")+".png"),12,12)
	box.content_margin_top = 7
	box.content_margin_bottom = 9
	return box

static func bar(fill: bool = false) -> StyleBoxTexture:
	if not fill:return style(sheet("Bars/BigBar_Base.png"),8,0)
	var image: Image = load(BASE+"Bars/BigBar_Fill.png").get_image()
	if image.is_compressed():image.decompress()
	return style(ImageTexture.create_from_image(image),0,0)

static func make_theme() -> Theme:
	FONT.set("antialiasing",TextServer.FONT_ANTIALIASING_NONE)
	FONT.set("subpixel_positioning",TextServer.SUBPIXEL_POSITIONING_DISABLED)
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 22
	theme.set_font_size("font_size","TooltipLabel",18)
	theme.set_constant("line_spacing","TooltipLabel",3)
	theme.set_font_size("normal_font_size","RichTextLabel",20)
	theme.set_font_size("bold_font_size","RichTextLabel",20)
	theme.set_constant("line_separation","RichTextLabel",4)
	theme.set_color("font_color","Label",CREAM)
	theme.set_color("default_color","RichTextLabel",INK)
	for font_name in ["normal_font","bold_font","italics_font","bold_italics_font","mono_font"]:
		theme.set_font(font_name,"RichTextLabel",FONT)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var box := button(state=="pressed")
		if state=="hover":box.modulate_color=Color(1.15,1.15,1.08)
		if state=="disabled":box.modulate_color=Color(.58,.63,.63)
		if state=="focus":box.modulate_color=Color(1.15,1.1,.8,.4)
		theme.set_stylebox(state,"Button",box)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		theme.set_color(state,"Button",CREAM)
	theme.set_color("font_disabled_color","Button",Color("c7c5af"))
	theme.set_stylebox("panel","TooltipPanel",paper())
	theme.set_color("font_color","TooltipLabel",INK)
	theme.set_stylebox("panel","PanelContainer",paper())
	theme.set_stylebox("panel","Panel",paper())
	for type in ["VScrollBar","HScrollBar"]:
		theme.set_stylebox("scroll",type,style(sheet("Papers/RegularPaper.png"),4,4))
		for state in ["grabber","grabber_highlight","grabber_pressed"]:
			theme.set_stylebox(state,type,style(sheet("Buttons/BigBlueButton_Regular.png"),4,4))
	return theme

static func art(texture: Texture2D) -> Texture2D:
	var source: Texture2D = texture.atlas if texture is AtlasTexture else texture
	var image := source.get_image()
	if image.is_compressed():image.decompress()
	if texture is AtlasTexture:image=image.get_region(Rect2i(texture.region))
	var bounds := image.get_used_rect()
	return ImageTexture.create_from_image(image.get_region(bounds)) if bounds.has_area() else texture

static func spell_art(key:StringName) -> Texture2D:
	var names:Dictionary={&"acid":"acid",&"venom":"poison",&"raise":"revive",&"curse":"wither",&"drain":"absorb",&"fireball":"fire",&"fury":"attack",&"growth":"growth",&"surge":"energy",&"bolt":"bolt",&"study":"insight"}
	if not names.has(key):return null
	var cache_key:String="spell_card_"+str(key)
	if textures.has(cache_key):return textures[cache_key]
	var definitions:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://Game/Effects/PixelSpells/animations.json"))
	var definition:Dictionary=definitions[names[key]]
	var atlas:Texture2D=load("res://Game/Effects/PixelSpells/"+definition.texture)
	var frame:=AtlasTexture.new();frame.atlas=atlas
	var rect:Array=definition.regions[int(definition.regions.size()/3)]
	frame.region=Rect2(rect[0],rect[1],rect[2],rect[3])
	textures[cache_key]=art(frame)
	return textures[cache_key]

static func fit_label(label: Label, width: float, preferred: int) -> void:
	var chosen := preferred
	while chosen>16 and FONT.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,chosen).x>width:
		chosen -= 2
	label.add_theme_font_size_override("font_size",chosen)
	label.clip_text = true

static func table_texture() -> Texture2D:
	if textures.has("table_surface"):return textures["table_surface"]
	var original := sheet("Wood Table/WoodTable.png",128).get_image()
	var result := Image.create(640,544,false,Image.FORMAT_RGBA8)
	var edge := 40
	var sx := [0,edge,original.get_width()-edge]
	var sy := [0,edge,original.get_height()-edge]
	var dx := [0,edge,640-edge]
	var dy := [0,edge,544-edge]
	for y in range(3):
		for x in range(3):
			var sw: int = edge if x!=1 else original.get_width()-edge*2
			var sh: int = edge if y!=1 else original.get_height()-edge*2
			var dw: int = edge if x!=1 else 640-edge*2
			var dh: int = edge if y!=1 else 544-edge*2
			var piece := original.get_region(Rect2i(sx[x],sy[y],sw,sh))
			piece.resize(dw,dh,Image.INTERPOLATE_NEAREST)
			result.blit_rect(piece,Rect2i(0,0,dw,dh),Vector2i(dx[x],dy[y]))
	textures["table_surface"] = ImageTexture.create_from_image(result)
	return textures["table_surface"]
