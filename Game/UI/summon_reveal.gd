extends Control

var panel: PanelContainer
var portrait: TextureRect
var title: Label
var description: Label
var stats: Label
var animation: Tween

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 250
	panel = PanelContainer.new()
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left = -325
	panel.offset_right = 325
	panel.offset_top = -202
	panel.offset_bottom = -20
	var style := PixelUI.paper()
	panel.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	panel.add_child(row)
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(130, 145)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(portrait)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	title = Label.new()
	title.custom_minimum_size.y = 32
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", PixelUI.INK)
	text.add_child(title)
	description = Label.new()
	description.add_theme_color_override("font_color",PixelUI.INK)
	description.add_theme_font_size_override("font_size", 24)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text.add_child(description)
	stats = Label.new()
	stats.add_theme_color_override("font_color",PixelUI.INK)
	stats.add_theme_font_size_override("font_size", 24)
	text.add_child(stats)
	hide()

func reveal(data: CardData, side: int) -> void:
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.text = ("TU · " if side == 0 else "AVVERSARIO · ") + data.card_name
	PixelUI.fit_label(title,460,28)
	description.add_theme_font_size_override("font_size",20)
	description.text = data.description if not data.description.is_empty() else "Combatte nella sua lane."
	portrait.texture = data.artwork
	# Sprite atlases contain transparent margins; fill the portrait with the art.
	if data.artwork != null:
		var source_texture: Texture2D = data.artwork.atlas if data.artwork is AtlasTexture else data.artwork
		var image := source_texture.get_image()
		if image != null and not image.is_empty():
			if image.is_compressed():
				if image.decompress() != OK:
					image = null
		if image != null and not image.is_empty():
			if data.artwork is AtlasTexture:
				image = image.get_region(Rect2i(data.artwork.region))
			var used := image.get_used_rect()
			if used.has_area():
				portrait.texture = ImageTexture.create_from_image(image.get_region(used))
	stats.text = "A %s · D %s · HP %d · COSTO %d" % [DiceRules.attack_text(data),DiceRules.defense_text(data),data.health,data.cost]
	show()
	if animation != null and animation.is_valid():
		animation.kill()
	panel.modulate.a = 0.0
	animation = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	animation.tween_property(panel, "modulate:a", 1.0, 0.18)

func dismiss() -> void:
	if animation != null and animation.is_valid():
		animation.kill()
	hide()
