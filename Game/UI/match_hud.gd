extends Control

var game

var player_panel: PanelContainer
var enemy_panel: PanelContainer
var phase_panel: PanelContainer
var feedback_panel: PanelContainer

var player_faction: Label
var player_hp_bar: ProgressBar
var player_hp_text: Label
var player_energy: Label
var player_piles: Label
var player_hand: Label
var player_discard: Label

var enemy_faction: Label
var enemy_hp_bar: ProgressBar
var enemy_hp_text: Label
var enemy_energy: Label
var enemy_piles: Label
var enemy_hand: Label
var enemy_discard: Label

var round_label: Label
var phase_label: Label
var turn_label: Label
var feedback: Label
var instructions: Label
var deck_info: Label
var inspect_button: Button

var overlay: PanelContainer
var modal_title: Label
var modal_content: VBoxContainer
var inspecting: bool = false
var refresh_time: float = 0.0
var feedback_tween: Tween
var turn_banner: Label
var banner_tween: Tween
var spell_tweens: Array = [null,null]

func flash_spell(side: int, color: Color) -> void:
	var panel: PanelContainer=player_panel if side==0 else enemy_panel
	if not is_instance_valid(panel):return
	if spell_tweens[side]!=null and spell_tweens[side].is_valid():spell_tweens[side].kill()
	var tween:=create_tween()
	spell_tweens[side]=tween
	tween.tween_property(panel,"self_modulate",Color(1.+color.r*.32,1.+color.g*.32,1.+color.b*.32),.08)
	tween.tween_interval(.22)
	tween.tween_property(panel,"self_modulate",Color.WHITE,.45)

func show_turn_banner(message: String) -> void:
	if not is_instance_valid(turn_banner):
		turn_banner = Label.new()
		add_child(turn_banner)
		turn_banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		turn_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		turn_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		turn_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		turn_banner.z_index = 400
		turn_banner.add_theme_font_size_override("font_size", 64)
		turn_banner.add_theme_color_override("font_color", Color("fff0bc"))
		turn_banner.add_theme_color_override("font_outline_color", Color("15222c"))
		turn_banner.add_theme_constant_override("outline_size", 4)
	if banner_tween != null and banner_tween.is_valid():
		banner_tween.kill()
	turn_banner.text = message
	turn_banner.modulate.a = 0.0
	turn_banner.show()
	banner_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	banner_tween.tween_property(turn_banner, "modulate:a", 1.0, 0.08)
	banner_tween.tween_interval(0.42)
	banner_tween.tween_property(turn_banner, "modulate:a", 0.0, 0.12)
	banner_tween.tween_callback(turn_banner.hide)

const BG := Color(0.025, 0.043, 0.055, 0.94)
const BG_SOFT := Color(0.045, 0.070, 0.085, 0.94)
const HUMAN := Color("b6e4de")
const MONSTER := Color("ffdab0")
const TEXT_MUTED := Color("e0d2ac")
const GOLD := Color("edce87")
const GOOD := Color("8ed081")

func _process(delta: float) -> void:
	refresh_time += delta
	if refresh_time >= 0.12:
		refresh_time = 0.0
		refresh()

func _label(parent: Node, text: String, font_size: int = 18) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if parent==modal_content else TextServer.AUTOWRAP_OFF
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if parent == modal_content:label.add_theme_color_override("font_color",PixelUI.INK)
	parent.add_child(label)
	return label

func _panel_style(_color: Color, _border: Color = Color.TRANSPARENT, _radius: int = 12) -> StyleBoxFlat:
	var box:=StyleBoxFlat.new();box.bg_color=Color("20262b")
	box.border_color=Color("8f7446");box.set_border_width_all(2)
	box.set_content_margin_all(10);box.shadow_color=Color(0,0,0,.3);box.shadow_size=3
	return box

func _button_style(_color: Color, _border: Color) -> StyleBoxTexture:
	return PixelUI.button()

func _build_hero_panel(is_player: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	add_child(panel);panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",_panel_style(BG))
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT if is_player else Control.PRESET_TOP_RIGHT)
	panel.offset_left=12 if is_player else -260
	panel.offset_right=260 if is_player else -12
	panel.offset_top=12;panel.offset_bottom=108
	var rows:=VBoxContainer.new();rows.add_theme_constant_override("separation",4);panel.add_child(rows)
	var faction_label:=_label(rows,"",18)
	faction_label.add_theme_font_size_override("font_size",20)
	var health_row:=HBoxContainer.new();health_row.add_theme_constant_override("separation",6);rows.add_child(health_row)
	PixelSymbols.icon(health_row,"health",20)
	var hp_bar:ProgressBar=preload("res://Game/UI/hero_health_bar.gd").new()
	hp_bar.custom_minimum_size=Vector2(90,20);hp_bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	hp_bar.max_value=20;hp_bar.value=20;hp_bar.show_percentage=false
	hp_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE;health_row.add_child(hp_bar)
	var hp_text:=_label(health_row,"",18)
	hp_text.add_theme_font_size_override("font_size",18)
	hp_text.size_flags_horizontal=Control.SIZE_SHRINK_END
	var resources:=HBoxContainer.new();resources.add_theme_constant_override("separation",7);rows.add_child(resources)
	var energy:=PixelSymbols.stat(resources,"energy","",16,16)
	var hand:=PixelSymbols.stat(resources,"hand","",16,16)
	var piles:=PixelSymbols.stat(resources,"deck","",16,16)
	var discard:=PixelSymbols.stat(resources,"discard","",16,16)
	if is_player:
		player_faction=faction_label;player_hp_text=hp_text;player_hp_bar=hp_bar
		player_energy=energy;player_hand=hand;player_piles=piles;player_discard=discard
	else:
		enemy_faction=faction_label;enemy_hp_text=hp_text;enemy_hp_bar=hp_bar
		enemy_energy=energy;enemy_hand=hand;enemy_piles=piles;enemy_discard=discard
	return panel

func build(controller) -> void:
	game = controller
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 200

	player_panel = _build_hero_panel(true)
	enemy_panel = _build_hero_panel(false)

	phase_panel = PanelContainer.new()
	add_child(phase_panel)
	phase_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	phase_panel.offset_left = -146
	phase_panel.offset_top = 10
	phase_panel.offset_right = 146
	phase_panel.offset_bottom = 82
	phase_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var phase_style := _panel_style(BG)
	phase_style.content_margin_top = 8
	phase_style.content_margin_bottom = 8
	phase_style.content_margin_left = 12
	phase_style.content_margin_right = 12
	phase_panel.add_theme_stylebox_override("panel", phase_style)

	var phase_rows := VBoxContainer.new()
	phase_rows.alignment = BoxContainer.ALIGNMENT_CENTER
	phase_rows.add_theme_constant_override("separation", 0)
	phase_panel.add_child(phase_rows)

	round_label = _label(phase_rows, "ROUND 1", 13)
	round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_label.modulate = TEXT_MUTED
	phase_label = _label(phase_rows, "", 21)
	phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turn_label = _label(phase_rows, "", 13)
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_label.add_theme_font_size_override("font_size",22)
	phase_label.add_theme_font_size_override("font_size",26)
	turn_label.add_theme_font_size_override("font_size",20)

	feedback_panel = PanelContainer.new()
	add_child(feedback_panel)
	feedback_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	feedback_panel.offset_left = -260
	feedback_panel.offset_top = 88
	feedback_panel.offset_right = 260
	feedback_panel.offset_bottom = 138
	feedback_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feedback_panel.add_theme_stylebox_override("panel", PixelUI.ribbon(4))
	feedback = _label(feedback_panel, "", 14)
	feedback.add_theme_font_size_override("font_size",20)
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback.custom_minimum_size.y = 40
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	feedback.modulate = GOLD

	inspect_button = Button.new()
	inspect_button.text = "MAZZO / SCARTI"
	inspect_button.focus_mode = Control.FOCUS_NONE
	add_child(inspect_button)
	inspect_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	inspect_button.offset_left = 16
	inspect_button.offset_top = 116
	inspect_button.offset_right = 204
	inspect_button.offset_bottom = 152
	inspect_button.add_theme_font_size_override("font_size", 18)
	inspect_button.pressed.connect(show_piles)

	# Compatibilità: il vecchio codice può ancora leggere deck_info.
	deck_info = _label(self, "", 1)
	deck_info.hide()

	instructions = _label(self, "TRASCINA PER GIOCARE   |   ESC ANNULLA", 13)
	instructions.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	instructions.offset_left = 18
	instructions.offset_top = -28
	instructions.offset_right = 450
	instructions.offset_bottom = -4
	instructions.modulate = PixelUI.CREAM
	instructions.add_theme_font_size_override("font_size",16)

	# Il bottone fase fa parte della scena originale: qui gli diamo il layout finale.
	if game.phase_button != null:
		game.phase_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		game.phase_button.offset_left = -224
		game.phase_button.offset_top = 116
		game.phase_button.offset_right = -16
		game.phase_button.offset_bottom = 152
		game.phase_button.add_theme_font_size_override("font_size", 18)

	overlay = PanelContainer.new()
	add_child(overlay)
	overlay.z_index = 500
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.set_anchors_preset(Control.PRESET_CENTER)
	overlay.offset_left = -330
	overlay.offset_right = 330
	overlay.offset_top = -265
	overlay.offset_bottom = 265
	overlay.add_theme_stylebox_override("panel", PixelUI.paper())
	modal_content = VBoxContainer.new()
	modal_content.add_theme_constant_override("separation", 10)
	overlay.add_child(modal_content)
	overlay.hide()

func _clear_modal(title: String) -> void:
	overlay.offset_top = -265
	overlay.offset_bottom = 265
	for child in modal_content.get_children():
		modal_content.remove_child(child)
		child.queue_free()
	modal_title = _label(modal_content, title, 25)
	modal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay.show()

func spin_role() -> int:
	_clear_modal("CONCORDIA O SELVAGGI")
	var subtitle := _label(modal_content, "La sorte assegna la tua fazione.
Concordia: fase principale. Selvaggi: schieramento e Trick.", 14)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.modulate = Color.WHITE
	var wheel = load("res://Game/UI/role_spinner.gd").new()
	wheel.custom_minimum_size = Vector2(350, 300)
	modal_content.add_child(wheel)
	var role: int = randi_range(0, 1)
	var destination: float = 5.0 * TAU + (PI if role == 0 else 0.0)
	var tween := create_tween()
	tween.tween_property(wheel, "angle", destination, 2.4).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	await tween.finished
	modal_title.text = "FAZIONE: %s" % ("SELVAGGI" if role == 0 else "CONCORDIA")
	await get_tree().create_timer(0.8).timeout
	overlay.hide()
	return role

func _role_color(role: int) -> Color:
	return MONSTER if role == game.Role.TRICKSTER else HUMAN

func show_first_attacker(side: int) -> void:
	_clear_modal("PRIMO ATTACCO")
	overlay.offset_top = -170
	overlay.offset_bottom = 170
	var result := _label(modal_content, "ATTACCHI TU" if side == 0 else "ATTACCA L'AVVERSARIO", 30)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var explanation := _label(modal_content, "I Selvaggi schierano per primi.\nPoi i turni di attacco e difesa si alternano.", 18)
	explanation.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _phase_name() -> String:
	var names: Dictionary = {
		game.Phase.MAP_SELECTION: "SCELTA MAPPA",
		game.Phase.ROLE_ROULETTE: "ASSEGNAZIONE RUOLI",
		game.Phase.ROUND_START: "INIZIO ROUND",
		game.Phase.TRICKSTER_DEPLOY: "SCHIERAMENTO",
		game.Phase.WARDEN_MAIN: "FASE PRINCIPALE",
		game.Phase.TRICKSTER_TRICKS: "MAGIE SELVAGGI",
		game.Phase.COMBAT: "ATTACCA" if game.attacking_side == 0 else "DIFENDI",
		game.Phase.END_ROUND: "FINE ROUND",
		game.Phase.GAME_OVER: "PARTITA TERMINATA"
	}
	return names.get(game.current_phase, "")

func refresh() -> void:
	if game == null or game.rules == null:
		return

	var rules = game.rules
	var match_info_visible: bool = game.current_phase not in [game.Phase.MAP_SELECTION, game.Phase.ROLE_ROULETTE]
	player_panel.visible = match_info_visible
	enemy_panel.visible = match_info_visible
	phase_panel.visible = match_info_visible
	feedback_panel.visible = match_info_visible and not game.game_over and not game.cinematic_active and not feedback.text.is_empty() and feedback.modulate.a > .5

	var player_color := _role_color(game.player_role)
	var enemy_color := _role_color(game.enemy_role)

	player_faction.text = "TU · %s" % game._get_role_name(game.player_role)
	player_faction.modulate = player_color
	player_hp_bar.max_value = game.heroes[0].max_health
	player_hp_bar.value = game.player_health
	player_hp_text.text = "%d / %d" % [game.player_health, game.heroes[0].max_health]
	player_hp_text.tooltip_text = "Eroe: difesa 1d2 contro gli attacchi. Gli effetti diretti mantengono il danno indicato."
	player_energy.tooltip_text = "Energia del round: 1, 2, 3... La riserva inutilizzata non passa al round successivo. I bonus delle carte sono separati."
	player_energy.text = str(game.player_energy)
	player_hand.text = "%d/%d"%[game.cards.size(),game.max_hand_size]
	player_piles.text = str(game.player_deck.size())
	player_discard.text = str(rules.discard[0].size())

	var inn=game.get_node_or_null("World3D/PixelStage/LanternInn")
	var rival:String=inn.opponent_name.split(" · ")[0] if inn!=null else "AVV."
	enemy_faction.text = "%s · %s" % [rival,game._get_role_name(game.enemy_role)]
	PixelUI.fit_label(enemy_faction,224,20)
	PixelUI.fit_label(player_faction,224,20)
	enemy_faction.modulate = enemy_color
	enemy_hp_bar.max_value = game.heroes[1].max_health
	enemy_hp_bar.value = game.enemy_health
	enemy_hp_text.text = "%d / %d" % [game.enemy_health, game.heroes[1].max_health]
	enemy_hp_text.tooltip_text = player_hp_text.tooltip_text
	enemy_energy.text = str(game.enemy_energy)
	enemy_hand.text = str(game.enemy_hand.size())
	enemy_piles.text = str(game.enemy_deck.size())
	enemy_discard.text = str(rules.discard[1].size())

	round_label.text = "TURNO %d · %s" % [game.round_number, "TU ATTACCHI" if game.attacking_side == 0 else "TU DIFENDI"]
	phase_label.text = _phase_name()
	PixelUI.fit_label(phase_label,264,20)
	PixelUI.fit_label(round_label,264,16)
	turn_label.text = "TOCCA A TE" if game.player_can_act else ("RISOLUZIONE..." if game.action_in_progress or game.combat_running else "TURNO AVVERSARIO")
	turn_label.modulate = GOOD if game.player_can_act else TEXT_MUTED
	PixelUI.fit_label(turn_label,264,16)

	for card in game.cards:
		if not is_instance_valid(card):
			continue
		var playable: bool = not rules.legal_lanes(card.data, 0, false).is_empty()
		card.modulate = Color.WHITE
		card.artwork.modulate = Color.WHITE if playable else Color(.65,.65,.7)
		card.tooltip_text = card.data.description + ("\nAssedio 1: al primo colpo subito da una truppa alleata nella lane, perde 1 HP. Una volta per combat." if card.data.card_type==CardData.CardType.STRUCTURE else "") + "\n\n"+DiceRules.HELP+"\n\n" + ("Pronta: trascina sul tavolo." if playable else rules.best_legal_reason(card.data, 0))

	if game.phase_button != null:
		game.phase_button.disabled = not game.player_can_act or game.game_over or game.action_in_progress or game.cinematic_active
		game.phase_button.visible = not game.cinematic_active and game.current_phase not in [game.Phase.MAP_SELECTION, game.Phase.ROLE_ROULETTE, game.Phase.GAME_OVER]
	inspect_button.visible = game.round_number > 0 and not game.game_over and not game.cinematic_active
	instructions.visible = game.round_number > 0 and not game.game_over and not game.cinematic_active

func show_feedback(message: String) -> void:
	if feedback == null:
		return
	var lines := PackedStringArray()
	var line := ""
	for word in message.split(" "):
		if (line+" "+word).length()>46:
			lines.append(line)
			line = word
		else:line += (" " if not line.is_empty() else "")+word
	lines.append(line)
	feedback.text = "\n".join(lines)
	feedback.tooltip_text = message
	feedback.add_theme_font_size_override("font_size",18)
	feedback.modulate = GOLD
	if feedback_tween != null and feedback_tween.is_valid():
		feedback_tween.kill()
	feedback_tween = create_tween()
	feedback_tween.tween_interval(2.0)
	feedback_tween.tween_property(feedback, "modulate:a", 0.45, 0.55)

func show_piles() -> void:
	if game.dragged_card != null or game.action_in_progress or game.cinematic_active or game.round_number == 0 or game.game_over:
		return
	inspecting = true
	_clear_modal("MAZZO E SCARTI")

	var text := RichTextLabel.new()
	text.custom_minimum_size = Vector2(590, 345)
	text.bbcode_enabled = true
	text.fit_content = false

	var deck_counts: Dictionary = {}
	for card in game.player_deck:
		deck_counts[card.card_name] = int(deck_counts.get(card.card_name, 0)) + 1
	var rows: Array[String] = []
	for key in deck_counts:
		rows.append("%s ×%d" % [key, deck_counts[key]])
	rows.sort()

	text.text = "[b]CARTE RIMASTE NEL MAZZO[/b]  [color=#79644e](ordine nascosto)[/color]\n"
	text.text += "  ·  ".join(rows)
	text.text += "\n\n[b]I TUOI SCARTI — %d[/b]\n" % game.rules.discard[0].size()
	if game.rules.discard[0].is_empty():
		text.text += "[color=#79644e]Nessuna carta.[/color]"
	else:
		for card in game.rules.discard[0]:
			text.text += "%s\n" % card.card_name

	text.text += "\n[b]SCARTI AVVERSARI — %d[/b]\n" % game.rules.discard[1].size()
	if game.rules.discard[1].is_empty():
		text.text += "[color=#79644e]Nessuna carta.[/color]"
	else:
		for card in game.rules.discard[1]:
			text.text += "%s\n" % card.card_name
	modal_content.add_child(text)

	var close := Button.new()
	close.text = "TORNA ALLA PARTITA"
	close.custom_minimum_size.y = 46
	close.pressed.connect(func(): overlay.hide(); inspecting = false)
	modal_content.add_child(close)

func show_result(outcome: String) -> void:
	inspecting = false
	_clear_modal(outcome)
	overlay.offset_top = -130
	overlay.offset_bottom = 130
	var subtitle := _label(modal_content, "Partita conclusa al round %d" % game.round_number, 17)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.modulate = Color.WHITE
	var score := _label(modal_content, "%s  %d HP     ·     %s  %d HP" % [
		game._get_role_name(game.player_role), game.player_health,
		game._get_role_name(game.enemy_role), game.enemy_health
	], 21)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var restart := Button.new()
	restart.text = "NUOVA PARTITA"
	restart.custom_minimum_size.y = 58
	restart.pressed.connect(func(): game.restart_match())
	modal_content.add_child(restart)
