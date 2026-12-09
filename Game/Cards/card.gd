extends Button

@export var data: CardData

@onready var visual: Control = $Visual
@onready var content: Control = $Visual/Margin/Content
@onready var name_label: Label = $Visual/Margin/Content/NameLabel
@onready var artwork: TextureRect = $Visual/Margin/Content/Artwork
@onready var description_label: Label = $Visual/Margin/Content/DescriptionLabel
@onready var attack_label: Label = $Visual/Margin/Content/Stats/AttackLabel
@onready var health_label: Label = $Visual/Margin/Content/Stats/HealthLabel
@onready var cost_label: Label = $Visual/Margin/Content/CostLabel

var meta_label: Label
var keywords_label: Label
var fallback_symbol: Label
var stat_row: HBoxContainer
var cost_row: HBoxContainer
var defense_value: Label
var attack_value: Label
var health_value: Label
var cost_value: Label
var hand_compact:=false

func set_hand_compact(value:bool) -> void:
	hand_compact=value
	_layout_pixel_card.call_deferred()

func _ready() -> void:
	_build_extra_labels()
	update_card()
	_layout_pixel_card.call_deferred()

func _build_extra_labels() -> void:
	content.add_theme_constant_override("separation", 2)
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size.y = 24

	meta_label = Label.new()
	meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta_label.add_theme_font_size_override("font_size", 16)
	meta_label.modulate = Color.WHITE
	meta_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(meta_label)
	content.move_child(meta_label, name_label.get_index() + 1)

	artwork.custom_minimum_size.y = 64
	description_label.custom_minimum_size.y = 72
	description_label.add_theme_font_size_override("font_size", 22)
	description_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	keywords_label = Label.new()
	keywords_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keywords_label.add_theme_font_size_override("font_size", 16)
	keywords_label.modulate = Color(0.94, 0.84, 0.56)
	keywords_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(keywords_label)
	content.move_child(keywords_label, description_label.get_index() + 1)

	attack_label.add_theme_font_size_override("font_size", 16)
	health_label.add_theme_font_size_override("font_size", 22)
	cost_label.hide()
	$Visual/Margin/Content/Stats.hide()
	stat_row=HBoxContainer.new();stat_row.alignment=BoxContainer.ALIGNMENT_CENTER
	stat_row.add_theme_constant_override("separation",8);content.add_child(stat_row)
	attack_value=PixelSymbols.stat(stat_row,"attack","",16,16,true)
	defense_value=PixelSymbols.stat(stat_row,"defense","",16,16,true)
	health_value=PixelSymbols.stat(stat_row,"health","",16,16,true)
	cost_row=HBoxContainer.new();cost_row.alignment=BoxContainer.ALIGNMENT_CENTER;content.add_child(cost_row)
	cost_value=PixelSymbols.stat(cost_row,"energy","",20,18,true)

func _type_name() -> String:
	var type_names: Array[String] = ["TRUPPA", "EDIFICIO", "MAGIA", "TERRENO"]
	return type_names[data.card_type] if data != null else ""

func _keyword_text() -> String:
	if data == null:
		return ""
	var words: Array[String] = []
	if data.has_keyword(&"Support"):
		words.append("SUPPORTO")
	if data.has_keyword(&"Fusion"):
		words.append("FUSIONE")
	if data.has_keyword(&"Charge"):
		words.append("CARICA %d" % data.charge_threshold)
	if data.combat_type == CardData.CombatType.RANGED_RANDOM:
		words.append("DISTANZA")
	if data.has_keyword(&"Quick Strike"):
		words.append("ATTACCO RAPIDO")
	if data.has_keyword(&"Amphibious"):
		words.append("ANFIBIO")
	if data.has_keyword(&"Flying"):
		words.append("VOLANTE")
	if data.attack_priority <= -50:
		words.append("LENTO")
	return "  ·  ".join(words)

func _ensure_fallback_symbol() -> void:
	if fallback_symbol != null and is_instance_valid(fallback_symbol):
		return
	fallback_symbol = Label.new()
	fallback_symbol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fallback_symbol.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fallback_symbol.add_theme_font_size_override("font_size", 17)
	fallback_symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	artwork.add_child(fallback_symbol)
	fallback_symbol.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func update_card() -> void:
	if data == null:
		return
	if meta_label == null or keywords_label == null:
		_build_extra_labels()

	name_label.text = data.card_name
	meta_label.text = "%s  ·  %s" % [CardCatalog.FACTION_NAMES[data.faction], _type_name()]
	keywords_label.text = _keyword_text()
	keywords_label.visible = not keywords_label.text.is_empty()
	description_label.text = data.description
	tooltip_text = data.description+"\n\n"+DiceRules.HELP
	if data.card_type == CardData.CardType.STRUCTURE:
		tooltip_text += "\nAssedio 1: perde 1 HP al primo colpo subito da una truppa alleata nella lane, una volta per combattimento. Nessun danno in eccesso all Hero."

	visual.add_theme_stylebox_override("panel", PixelUI.paper())
	for label in [name_label,meta_label,description_label,keywords_label,attack_label,health_label,cost_label]:
		label.add_theme_color_override("font_color",PixelUI.INK)
		label.modulate = Color.WHITE

	cost_label.text = "ENERGIA  %d" % data.cost
	cost_value.text=str(data.cost)
	attack_value.text=DiceRules.attack_text(data)
	defense_value.text=DiceRules.defense_text(data)
	health_value.text=str(data.health)
	stat_row.visible=data.card_type in [CardData.CardType.CREATURE,CardData.CardType.STRUCTURE]
	cost_label.modulate = Color("345f73")

	var card_art:Texture2D=PixelUI.art(data.artwork) if data.artwork!=null else PixelUI.spell_art(data.card_id)
	if card_art != null:
		artwork.texture = card_art
		if fallback_symbol != null and is_instance_valid(fallback_symbol):
			fallback_symbol.hide()
	else:
		artwork.texture = null
		_ensure_fallback_symbol()
		fallback_symbol.show()
		fallback_symbol.text = _type_name()
		fallback_symbol.modulate = PixelUI.INK

	match data.card_type:
		CardData.CardType.CREATURE:
			attack_label.visible = true
			health_label.visible = true
			attack_label.text = "A %s · D %s" % [DiceRules.attack_text(data),DiceRules.defense_text(data)]
			health_label.text = "HP  %d" % data.health
		CardData.CardType.STRUCTURE:
			attack_label.visible = true
			attack_label.text = "A %s · D %s" % [DiceRules.attack_text(data),DiceRules.defense_text(data)]
			health_label.visible = true
			health_label.text = "HP  %d" % data.health
		CardData.CardType.SPELL, CardData.CardType.ENVIRONMENT:
			attack_label.visible = false
			health_label.visible = false
	_layout_pixel_card.call_deferred()

func _place(control: Control, rect: Rect2) -> void:
	control.custom_minimum_size = Vector2.ZERO
	control.position = rect.position
	control.size = rect.size

func _layout_pixel_card() -> void:
	content.size=Vector2(196,296)
	description_label.visible=not hand_compact
	keywords_label.visible=not hand_compact and not keywords_label.text.is_empty()
	_place(name_label,Rect2(0,0,196,44))
	name_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	name_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	for font_size in [22,20,18,16]:
		name_label.add_theme_font_size_override("font_size",font_size)
		if name_label.get_minimum_size().y<=44:break
	_place(name_label,Rect2(0,0,196,44))
	_place(meta_label,Rect2(0,44,196,18))
	PixelUI.fit_label(meta_label,196,16)
	_place(artwork,Rect2(38,64,120,42))
	_place(description_label,Rect2(0,110,196,104))
	description_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	description_label.add_theme_constant_override("line_spacing",2)
	for font_size in [18,16]:
		description_label.add_theme_font_size_override("font_size",font_size)
		if description_label.get_minimum_size().y<=104:break
	_place(description_label,Rect2(0,110,196,104))
	keywords_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	keywords_label.add_theme_font_size_override("font_size",14)
	_place(keywords_label,Rect2(0,216,196,38))
	_place(stat_row,Rect2(0,254,196,20))
	_place(cost_row,Rect2(0,276,196,20))
	if fallback_symbol!=null:fallback_symbol.add_theme_color_override("font_color",PixelUI.INK)
	if hand_compact:
		_place(artwork,Rect2(22,70,152,150))
		_place(stat_row,Rect2(0,238,196,24))
		_place(cost_row,Rect2(0,271,196,24))
