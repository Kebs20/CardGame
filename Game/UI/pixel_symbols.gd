class_name PixelSymbols
extends RefCounted

const BASE := "res://Game/UI/Symbols/"
static var textures:Dictionary={}

static func texture(symbol:String) -> Texture2D:
	if not textures.has(symbol):textures[symbol]=load(BASE+symbol+".png")
	return textures[symbol]

static func icon(parent:Node,symbol:String,pixels:int=24) -> TextureRect:
	var node:=TextureRect.new()
	node.texture=texture(symbol);node.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	node.custom_minimum_size=Vector2(pixels,pixels)
	node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

static func stat(parent:Node,symbol:String,value:String,pixels:int=20,font_size:int=18,dark:bool=false) -> Label:
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",4)
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(row)
	icon(row,symbol,pixels)
	var text:=Label.new();text.text=value;text.mouse_filter=Control.MOUSE_FILTER_IGNORE
	text.add_theme_font_override("font",PixelUI.FONT)
	text.add_theme_font_size_override("font_size",font_size)
	text.add_theme_color_override("font_color",PixelUI.INK if dark else PixelUI.CREAM)
	row.add_child(text)
	return text

static func bbcode(symbol:String,pixels:int=20) -> String:
	return "[img=%dx%d]%s%s.png[/img]"%[pixels,pixels,BASE,symbol]
