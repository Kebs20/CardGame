extends Node3D


enum Role {
	TRICKSTER,
	WARDEN
}


enum Phase {
	ROLE_ROULETTE,
	ROUND_START,
	TRICKSTER_DEPLOY,
	WARDEN_MAIN,
	TRICKSTER_TRICKS,
	COMBAT,
	GAME_OVER,
	MAP_SELECTION,
	END_ROUND,
	# Umani e Mostri sono assegnati dalla ruota iniziale.
}

signal map_chosen(water_lane: int)


const CARD_SCENE = preload("res://Game/Cards/card.tscn")

const CARD_SIZE := Vector2(220.0, 320.0)
const DRAG_SCALE := 0.58
const DRAG_THRESHOLD := 10.0
const DRAG_OFFSET := Vector2(16.0, -12.0)

const ARCHER_ARROW_TEXTURE: Texture2D = preload(
	"res://Game/Sprites/Humans/Archer/Arrow.png"
)


@onready var hand: Control = $UI/ScreenUI/HandArea/Hand
@onready var drag_layer: Control = $UI/ScreenUI/DragLayer
@onready var camera: Camera3D = $World3D/MainCamera
@onready var table_map = $World3D/Table/TableTiles
@onready var map_selection: Control = $UI/ScreenUI/MapSelection

@onready var lanes: Array = [
	$World3D/Lanes/Lane1,
	$World3D/Lanes/Lane2,
	$World3D/Lanes/Lane3,
	$World3D/Lanes/Lane4
]

@onready var player_front_slots: Array = [
	$World3D/Lanes/Lane1/PlayerFront,
	$World3D/Lanes/Lane2/PlayerFront,
	$World3D/Lanes/Lane3/PlayerFront,
	$World3D/Lanes/Lane4/PlayerFront
]

@onready var player_back_slots: Array = [
	$World3D/Lanes/Lane1/PlayerBack,
	$World3D/Lanes/Lane2/PlayerBack,
	$World3D/Lanes/Lane3/PlayerBack,
	$World3D/Lanes/Lane4/PlayerBack
]

@onready var enemy_front_slots: Array = [
	$World3D/Lanes/Lane1/EnemyFront,
	$World3D/Lanes/Lane2/EnemyFront,
	$World3D/Lanes/Lane3/EnemyFront,
	$World3D/Lanes/Lane4/EnemyFront
]

@onready var enemy_back_slots: Array = [
	$World3D/Lanes/Lane1/EnemyBack,
	$World3D/Lanes/Lane2/EnemyBack,
	$World3D/Lanes/Lane3/EnemyBack,
	$World3D/Lanes/Lane4/EnemyBack
]

# Compatibilità con il vecchio codice.
# Il combat vero usa _get_frontmost_unit(), quindi BACK è il punto
# di partenza e FRONT viene usato quando una lane contiene 2 unità.
@onready var player_slots: Array = [
	$World3D/Lanes/Lane1/PlayerFront,
	$World3D/Lanes/Lane2/PlayerFront,
	$World3D/Lanes/Lane3/PlayerFront,
	$World3D/Lanes/Lane4/PlayerFront
]

@onready var enemy_slots: Array = [
	$World3D/Lanes/Lane1/EnemyFront,
	$World3D/Lanes/Lane2/EnemyFront,
	$World3D/Lanes/Lane3/EnemyFront,
	$World3D/Lanes/Lane4/EnemyFront
]


@onready var player_hp_label: Label = $UI/ScreenUI/PlayerHPLabel
@onready var enemy_hp_label: Label = $UI/ScreenUI/EnemyHPLabel
@onready var energy_label: Label = $UI/ScreenUI/EnergyLabel
@onready var deck_label: Label = $UI/ScreenUI/DeckLabel
@onready var phase_button: Button = $UI/ScreenUI/EndTurnButton
@onready var result_label: Label = $UI/ScreenUI/ResultLabel


var role_label: Label = null
var phase_label: Label = null
var round_label: Label = null
var enemy_energy_label: Label = null


var slime: CardData = preload("res://Game/Units/Slime/slime.tres")
var goblin: CardData = preload("res://Game/Units/Goblin/goblin.tres")
var skeleton: CardData = preload("res://Game/Units/Skeleton/skeleton.tres")
var mana_well: CardData = preload("res://Game/Units/Mana_Well/mana_well.tres")
var spore_tower: CardData = preload("res://Game/Units/Spore_Tower/spore_tower.tres")
var archer_tower: CardData = preload("res://Game/Units/Archer_Tower/archer_tower.tres")

var human_archer: CardData = preload("res://Game/Units/Human_Archer/human_archer.tres")
var human_lancer: CardData = preload("res://Game/Units/Human_Lancer/human_lancer.tres")


var cards: Array[Control] = []

var player_deck: Array[CardData] = []
var enemy_deck: Array[CardData] = []
var enemy_hand: Array[CardData] = []

var starting_hand_size: int = 5
var max_hand_size: int = 7


var hovered_card: Control = null
var pressed_card: Control = null
var dragged_card: Control = null
var highlighted_slot = null

var press_position := Vector2.ZERO
var left_was_down := false


var heroes: Array = [HeroState.new(), HeroState.new()]
var player_health: int:
	get: return heroes[0].health
	set(value): heroes[0].health = value
var enemy_health: int:
	get: return heroes[1].health
	set(value): heroes[1].health = value
var rules: MatchRules
var hud
var unit_inspector
var deploy_preview
@export_group("Card Wars Presentation")
@export var summon_reveal_enabled: bool = true
@export_range(0.3, 5.0) var summon_reveal_hold: float = 2.60
@export_range(0.05, 1.0) var summon_camera_duration: float = 0.18
@export_range(20.0, 65.0) var summon_camera_fov: float = 42.0
@export_range(1.0, 6.0) var summon_camera_distance: float = 3.3
@export_range(25.0, 70.0) var board_camera_fov: float = 47.0
@export var board_camera_position := Vector3(0.0, 6.7, 7.7)
@export var board_camera_target := Vector3(0.0, 0.0, -0.1)
@export_range(25.0, 65.0) var duel_camera_fov: float = 42.0
@export_range(0.5, 4.0) var duel_camera_height: float = 1.35
@export_range(0.10, 1.0) var timing_revolution_time: float = 0.25
var cinematic_active: bool = false
var hand_was_visible: bool = true
var summon_reveal
var summon_queue: Array = []
var summon_running: bool = false
var first_attack_side: int = -1
var attacking_side: int = 0

@export_group("Combat Timing")
@export_range(0.2, 5.0) var timing_timeout: float = 1.6
@export_range(0.0, 0.5) var timing_result_hold: float = 0.18
@export_range(0, 5) var defense_block_reduction: int = 1
@export_range(0, 5) var defense_perfect_reduction: int = 2
@export_range(0.0, 1.0) var defense_full_hit_end: float = 0.65
@export_range(0.0, 1.0) var defense_block_end: float = 0.92
@export_group("Attack Focus Camera")
@export var attack_focus_enabled: bool = true
@export_range(0.0, 1.0) var attack_focus_duration: float = 0.12
@export_range(0.0, 1.0) var attack_focus_return_duration: float = 0.12
var attack_focus
var timing_generation: int = 0
var dice_rules := DiceRules.new()
var dice_table
var spell_effects
var last_dice_result: Dictionary = {}
@export var manual_dice_rolls: bool = true
@export var dice_roll_duration: float = 1.45
@export var dice_result_hold: float = 2.25
var attack_timing_ui
var lane_targets: Array = []
var action_in_progress: bool = false

var round_number: int = 0

var player_role: int = Role.TRICKSTER
var enemy_role: int = Role.WARDEN

var current_phase: int = Phase.ROLE_ROULETTE

var player_can_act: bool = false

signal combat_attack_started(unit)
var pending_projectiles: int = 0
var combat_projectiles: Dictionary = {}
var combat_running: bool = false
var game_over: bool = false


# Energia senza cap.
var player_energy: int = 0
var enemy_energy: int = 0

var player_permanent_energy_bonus: int = 0
var enemy_permanent_energy_bonus: int = 0

var player_next_round_energy: int = 0
var enemy_next_round_energy: int = 0


func _ready() -> void:
	unit_inspector=preload("res://Game/UI/unit_inspector.gd").new()
	get_node("UI/ScreenUI").add_child(unit_inspector)
	unit_inspector.setup(self)
	var board_badges=preload("res://Game/UI/board_badges.gd").new()
	get_node("UI/ScreenUI").add_child(board_badges)
	board_badges.setup(self)
	$UI/ScreenUI.theme = PixelUI.make_theme()
	$UI/ScreenUI.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	Input.set_custom_mouse_cursor(load("res://Game/UI/TinySwords/Cursors/Cursor_01.png"),Input.CURSOR_ARROW,Vector2(20,16))
	map_selection.add_theme_stylebox_override("panel", PixelUI.paper())
	for label in [map_selection.get_node("Content/Title"),map_selection.get_node("Content/Description")]:
		label.add_theme_color_override("font_color",PixelUI.INK)
	map_selection.get_node("Content/Title").add_theme_font_size_override("font_size",32)
	randomize()
	_initialize_match_systems()
	var hand_reader=preload("res://Game/UI/hand_reader.gd").new()
	$UI/ScreenUI.add_child(hand_reader);hand_reader.setup(self)
	phase_button.pressed.connect(_on_phase_button_pressed)
	result_label.visible = false
	await _run_map_selection()
	await _run_role_roulette()
	_build_test_decks()
	player_deck.shuffle()
	enemy_deck.shuffle()
	_draw_starting_hand()
	_draw_enemy_starting_hand()
	await get_tree().process_frame
	layout_hand()
	refresh_match_ui()
	await _start_round(false)


func _initialize_match_systems() -> void:
	if rules != null:
		return
	map_selection.hide()
	rules = MatchRules.new()
	add_child(rules)
	rules.setup(self)
	hud = load("res://Game/UI/match_hud.gd").new()
	$UI/ScreenUI.add_child(hud)
	hud.build(self)
	deploy_preview = load("res://Game/UI/deploy_preview.gd").new()
	add_child(deploy_preview)
	dice_table = load("res://Game/Dice/dice_table.gd").new()
	add_child(dice_table)
	spell_effects = preload("res://Game/Effects/spell_effects.gd").new()
	add_child(spell_effects)
	spell_effects.setup(self)
	attack_focus = load("res://Game/Presentation/attack_focus.gd").new()
	add_child(attack_focus)
	attack_focus.setup(self)
	summon_reveal = load("res://Game/UI/summon_reveal.gd").new()
	$UI/ScreenUI.add_child(summon_reveal)
	for index in range(lanes.size()):
		var target = load("res://Game/General/lane_target_3d.gd").new()
		lanes[index].add_child(target)
		target.setup(self, index)
		lane_targets.append(target)
	for label in [player_hp_label, enemy_hp_label, energy_label, deck_label, result_label]:
		label.hide()





func _run_map_selection() -> void:
	current_phase = Phase.MAP_SELECTION
	player_can_act = false
	phase_button.disabled = true
	phase_button.visible = false
	deck_label.text = ""
	energy_label.text = ""
	for lane in lanes:
		lane.visible = false
	update_phase_ui()
	map_selection.visible = true
	var choices = map_selection.get_node("Content/Choices")
	for button in choices.get_children():button.add_theme_font_size_override("font_size",22)
	choices.get_node("GrassButton").pressed.connect(_select_map.bind(false))
	choices.get_node("FordButton").pressed.connect(_select_map.bind(true))
	choices.get_node("AutumnButton").pressed.connect(_select_autumn_map)
	var water_lane: int = await map_chosen
	await table_map.reveal_map(water_lane)
	BoardAudio.set_ambience(water_lane >= 0)
	if water_lane >= 0:
		var water_lane_node = lanes[water_lane]
		water_lane_node.position.y += table_map.get_platform_height()
		var player_front_z: float = table_map.get_front_stone_z(0)
		var enemy_front_z: float = table_map.get_front_stone_z(1)
		water_lane_node.player_front_slot.position.z = player_front_z
		water_lane_node.player_back_slot.position.z = table_map.get_back_stone_z(0)
		water_lane_node.enemy_front_slot.position.z = enemy_front_z
		water_lane_node.enemy_back_slot.position.z = table_map.get_back_stone_z(1)
		for slot in [water_lane_node.player_front_slot,
			water_lane_node.player_back_slot]:
			slot.water_only = true
			slot.water_platform_front_z = player_front_z
		for slot in [water_lane_node.enemy_front_slot,
			water_lane_node.enemy_back_slot]:
			slot.water_only = true
			slot.water_platform_front_z = enemy_front_z
		water_lane_node.player_structure_slot.block_for_water()
		water_lane_node.enemy_structure_slot.block_for_water()
	for lane in lanes:
		lane.visible = true
	phase_button.visible = true


func _select_map(with_water: bool) -> void:
	if not map_selection.visible:
		return
	map_selection.visible = false
	map_chosen.emit((0 if randf()<.5 else 3) if with_water else -1)


# ============================================================
# ROLE ROULETTE
# ============================================================

func _run_role_roulette() -> void:
	current_phase = Phase.ROLE_ROULETTE
	player_can_act = false
	phase_button.disabled = true
	update_phase_ui()
	player_role = await hud.spin_role()
	enemy_role = 1 - player_role
	_choose_first_attacker()
	refresh_match_ui()
	hud.show_first_attacker(attacking_side)
	await _combat_delay(1.4)
	if is_instance_valid(hud):
		hud.overlay.hide()


func _get_role_name(role: int) -> String:
	return "SELVAGGI" if role == Role.TRICKSTER else "CONCORDIA"


func _build_test_decks() -> void:
	player_deck = rules.catalog.build_deck(player_role)
	enemy_deck = rules.catalog.build_deck(enemy_role)


func _draw_starting_hand() -> void:
	for i in range(starting_hand_size):
		rules.draw(0)


func _draw_enemy_starting_hand() -> void:
	for i in range(starting_hand_size):
		_draw_enemy_card()


func draw_card() -> void:
	rules.draw(0)


func _draw_enemy_card() -> void:
	rules.draw(1)


func _start_round(
	draw_new_cards: bool = true
) -> void:
	if game_over:
		return

	current_phase = Phase.ROUND_START
	BoardAudio.play(&"turn")
	player_can_act = false

	round_number += 1
	_choose_first_attacker()
	attacking_side = (first_attack_side + round_number - 1) % 2
	_prepare_unit_rounds()

	_refill_round_energy()

	_resolve_structure_round_start_effects()
	rules.round_start()
	if game_over:
		return

	if draw_new_cards:
		await draw_card()
		_draw_enemy_card()
	if game_over:
		return

	update_energy_ui()
	update_deck_ui()
	update_phase_ui()

	await get_tree().create_timer(0.25).timeout

	await _begin_trickster_deploy()


# ============================================================
# PHASES
# ============================================================

func _begin_trickster_deploy() -> void:
	if game_over:
		return

	current_phase = Phase.TRICKSTER_DEPLOY
	update_phase_ui()
	hud.show_turn_banner("YOUR TURN" if player_role == Role.TRICKSTER else "OPPONENT'S TURN")

	if player_role == Role.TRICKSTER:
		player_can_act = true
		phase_button.disabled = false
		phase_button.text = "FINE SCHIERAMENTO"
		return

	player_can_act = false
	phase_button.disabled = true

	await _run_ai_board_phase()
	await _begin_warden_main()


func _begin_warden_main() -> void:
	if game_over:
		return

	current_phase = Phase.WARDEN_MAIN
	update_phase_ui()
	hud.show_turn_banner("YOUR TURN" if player_role == Role.WARDEN else "OPPONENT'S TURN")

	if player_role == Role.WARDEN:
		player_can_act = true
		phase_button.disabled = false
		phase_button.text = "FINE FASE"
		return

	player_can_act = false
	phase_button.disabled = true

	await _run_ai_board_phase()
	await _begin_trickster_tricks()


func _begin_trickster_tricks() -> void:
	if game_over:
		return

	current_phase = Phase.TRICKSTER_TRICKS
	update_phase_ui()
	hud.show_turn_banner("YOUR TURN" if player_role == Role.TRICKSTER else "OPPONENT'S TURN")

	if player_role == Role.TRICKSTER:
		player_can_act = true
		phase_button.disabled = false
		phase_button.text = "VAI AL COMBAT"
		return

	player_can_act = false
	phase_button.disabled = true

	await _run_ai_trick_phase()
	await _begin_combat()


func _begin_combat() -> void:
	if game_over:
		return

	current_phase = Phase.COMBAT
	player_can_act = false
	hud.show_turn_banner("ATTACK!" if attacking_side == 0 else "DEFEND!")
	await _combat_delay(0.65)

	phase_button.disabled = true
	phase_button.text = "ATTACCA" if attacking_side == 0 else "DIFENDI"

	update_phase_ui()

	await resolve_combat()

	if game_over:
		return

	await _resolve_structure_after_combat_effects()
	if game_over:
		return
	current_phase = Phase.END_ROUND
	update_phase_ui()
	rules.round_end()

	check_game_over()

	if game_over:
		return

	await get_tree().create_timer(0.35).timeout

	await _start_round(true)


func _on_phase_button_pressed() -> void:
	if action_in_progress or cinematic_active or summon_running or (hud != null and hud.inspecting):
		return
	cancel_drag()
	if game_over:
		return

	if not player_can_act:
		return

	player_can_act = false
	phase_button.disabled = true

	clear_slot_highlights()

	match current_phase:
		Phase.TRICKSTER_DEPLOY:
			await _begin_warden_main()

		Phase.WARDEN_MAIN:
			await _begin_trickster_tricks()

		Phase.TRICKSTER_TRICKS:
			await _begin_combat()


# ============================================================
# PHASE RULES
# ============================================================

func _card_allowed_in_phase(
	card_data,
	role: int,
	phase: int
) -> bool:
	if card_data == null:
		return false

	match phase:
		Phase.TRICKSTER_DEPLOY:
			if role != Role.TRICKSTER:
				return false

			return (
				card_data.card_type == CardData.CardType.CREATURE
				or card_data.card_type == CardData.CardType.STRUCTURE
			)

		Phase.WARDEN_MAIN:
			if role != Role.WARDEN:
				return false

			return (
				card_data.card_type == CardData.CardType.CREATURE
				or card_data.card_type == CardData.CardType.STRUCTURE
				or card_data.card_type == CardData.CardType.SPELL
				or card_data.card_type == CardData.CardType.ENVIRONMENT
			)

		Phase.TRICKSTER_TRICKS:
			if role != Role.TRICKSTER:
				return false

			return (
				card_data.card_type == CardData.CardType.SPELL
				or card_data.card_type == CardData.CardType.ENVIRONMENT
			)

	return false


func can_player_play_card(card_data) -> bool:
	return rules != null and not action_in_progress and not cinematic_active and not rules.legal_lanes(card_data, 0, false).is_empty()


func _run_ai_board_phase() -> void:
	await get_tree().create_timer(0.35).timeout
	for step in range(64):
		if game_over:
			return
		var opponent_hand=get_node_or_null("World3D/PixelStage/LanternInn/OpponentHand")
		while opponent_hand!=null and opponent_hand.presentation_busy() and not game_over:
			await get_tree().process_frame
		var choice: Dictionary = rules.choose_ai_play()
		if choice.is_empty():
			break
		if not rules.play(choice.data, 1, choice.lane):
			break
		await _wait_summon_presentations()
		await get_tree().create_timer(0.35).timeout


func _run_ai_trick_phase() -> void:
	await _run_ai_board_phase()














func _process(_delta: float) -> void:
	if hud != null and (hud.overlay.visible or hud.inspecting):
		left_was_down=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		return
	if game_over or action_in_progress or cinematic_active:
		return
	var mouse_position := (
		get_viewport().get_mouse_position()
	)

	var left_down := Input.is_mouse_button_pressed(
		MOUSE_BUTTON_LEFT
	)

	if dragged_card != null:
		_position_drag_card(dragged_card, mouse_position)

		update_drag_slot_highlight(mouse_position)

		if left_was_down and not left_down:
			finish_drag(
				dragged_card,
				mouse_position
			)

		left_was_down = left_down
		return

	update_hovered_card(mouse_position)

	if left_down and not left_was_down:
		pressed_card = hovered_card
		if hovered_card==null and round_number>0 and not hud.inspecting:
			var picked=unit_inspector.pick(mouse_position)
			if picked!=null:
				unit_inspector.open(picked);left_was_down=true;return
		press_position = mouse_position

	elif left_down and pressed_card != null:
		var distance := press_position.distance_to(
			mouse_position
		)

		if distance >= DRAG_THRESHOLD:
			start_drag(pressed_card)

	elif not left_down:
		pressed_card = null

	left_was_down = left_down


# ============================================================
# CARD UI
# ============================================================

func create_card(card_data) -> void:
	var card: Control = CARD_SCENE.instantiate()

	card.data = card_data

	hand.add_child(card)
	card.set_hand_compact(true)
	cards.append(card)

	setup_card_geometry(card)
	set_mouse_ignore_recursive(card)


func setup_card_geometry(card: Control) -> void:
	card.anchor_left = 0.0
	card.anchor_top = 0.0
	card.anchor_right = 0.0
	card.anchor_bottom = 0.0

	card.custom_minimum_size = CARD_SIZE
	card.size = CARD_SIZE
	card.clip_contents = false

	var visual: Control = card.get_node("Visual")

	visual.anchor_left = 0.0
	visual.anchor_top = 0.0
	visual.anchor_right = 1.0
	visual.anchor_bottom = 1.0

	visual.offset_left = 0.0
	visual.offset_top = 0.0
	visual.offset_right = 0.0
	visual.offset_bottom = 0.0
	visual.clip_contents = false


func set_mouse_ignore_recursive(node: Node) -> void:
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE

	for child in node.get_children():
		set_mouse_ignore_recursive(child)


func update_hovered_card(
	mouse_position: Vector2
) -> void:
	var reader:Control=get_node_or_null("UI/ScreenUI/HandReader")
	if reader!=null and reader.visible and is_instance_valid(hovered_card) and reader.get_global_rect().has_point(mouse_position):return
	var new_hovered: Control = null
	var highest_z: int = -999999

	for card in cards:
		if not is_instance_valid(card):
			continue

		if card == dragged_card:
			continue

		var inverse_transform := (
			card
			.get_global_transform_with_canvas()
			.affine_inverse()
		)

		var local_mouse := (
			inverse_transform
			* mouse_position
		)
		var over_preview:=false
		if card==hovered_card:
			var preview:Control=card.get_node("Visual")
			var preview_mouse:=preview.get_global_transform_with_canvas().affine_inverse()*mouse_position
			over_preview=Rect2(Vector2.ZERO,CARD_SIZE).has_point(preview_mouse)

		if Rect2(
			Vector2.ZERO,
			CARD_SIZE
		).has_point(local_mouse) or over_preview:
			if card.z_index >= highest_z:
				highest_z = card.z_index
				new_hovered = card

	if new_hovered == hovered_card:
		return

	if new_hovered != null:BoardAudio.play(&"hover")
	hovered_card = new_hovered
	layout_hand()


func start_drag(card: Control) -> void:
	if card == null:
		return

	if dragged_card != null:
		return

	if not can_player_play_card(card.data):
		return

	BoardAudio.play(&"fan")
	dragged_card = card
	pressed_card = null
	hovered_card = null

	kill_card_tweens(card)

	card.reparent(
		drag_layer,
		true
	)

	setup_card_geometry(card)

	card.pivot_offset = CARD_SIZE / 2.0
	card.set_hand_compact(false)
	card.rotation_degrees = 0.0
	card.scale = Vector2(
		DRAG_SCALE,
		DRAG_SCALE
	)
	card.modulate.a = 0.90
	card.z_index = 500

	var visual: Control = card.get_node("Visual")
	visual.position = Vector2.ZERO
	visual.rotation_degrees = 0.0
	visual.scale = Vector2.ONE
	visual.pivot_offset = CARD_SIZE / 2.0

	_position_drag_card(card, get_viewport().get_mouse_position())

	show_available_player_slots(card.data)
	update_drag_slot_highlight(get_viewport().get_mouse_position())
	layout_hand()


func _position_drag_card(card: Control, pointer: Vector2) -> void:
	# global_position is the transformed upper-left corner, not the unscaled
	# card center. Anchor the visible edge next to the pointer so the preview
	# beneath the pointer stays readable at every window size.
	var rendered_size := CARD_SIZE * card.scale
	var left := pointer.x + DRAG_OFFSET.x
	var viewport_size := get_viewport().get_visible_rect().size
	if left + rendered_size.x > viewport_size.x - 8.0:
		left = pointer.x - DRAG_OFFSET.x - rendered_size.x
	card.global_position = Vector2(maxf(8.0,left),
		clampf(pointer.y-rendered_size.y*.5+DRAG_OFFSET.y,8.0,viewport_size.y-rendered_size.y-8.0))


func finish_drag(card: Control, mouse_position: Vector2) -> void:
	var slot = get_slot_under_mouse(mouse_position)
	if _can_drop(card.data, slot):
		if slot.has_method("commit_support_preview"):
			slot.commit_support_preview()
		play_card(card, slot)
	else:
		if slot != null:
			set_feedback(rules.legal_reason(card.data, 0, slot.lane_index))
		return_card_to_hand(card)
	clear_slot_highlights()


func _can_drop(data, slot) -> bool:
	if slot == null:
		return false

	if data.card_type == CardData.CardType.CREATURE:
		if not slot is LaneSlot3D or slot.side != 0:
			return false

		# Fusion does not consume a second physical slot: keep a single BACK/base
		# target just like before, then let MatchRules resolve the fusion.
		if rules.fusion_target(data, 0, slot.lane_index) != null:
			if slot.position_type != LaneSlot3D.PositionType.BACK:
				return false
		elif not slot.can_accept_player_card(data):
			return false

	if data.card_type == CardData.CardType.STRUCTURE and (not slot is StructureSlot3D or slot.side != 0):
		return false

	return rules.legal_reason(data, 0, slot.lane_index).is_empty()


func get_slot_under_mouse(mouse_position: Vector2):
	if dragged_card != null and dragged_card.data.card_type in [CardData.CardType.SPELL, CardData.CardType.ENVIRONMENT]:
		var origin: Vector3 = camera.project_ray_origin(mouse_position)
		var direction: Vector3 = camera.project_ray_normal(mouse_position)
		if absf(direction.y) < 0.0001:
			return null
		var hit: Vector3 = origin + direction * ((0.24 - origin.y) / direction.y)
		if absf(hit.z) > 3.1:
			return null
		for index in range(lanes.size()):
			if absf(hit.x - lanes[index].global_position.x) < 0.85:
				return lane_targets[index]
		return null
	var ray_origin := camera.project_ray_origin(
		mouse_position
	)

	var ray_direction := camera.project_ray_normal(
		mouse_position
	)

	var ray_end := ray_origin + ray_direction * 1000.0

	var query := PhysicsRayQueryParameters3D.create(
		ray_origin,
		ray_end
	)

	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = 1

	var result := (
		get_world_3d()
		.direct_space_state
		.intersect_ray(query)
	)

	if result.is_empty():
		return null

	var collider = result["collider"]

	if collider.has_method("can_accept_player_card"):
		return collider

	return null


func play_card(card: Control, slot) -> void:
	if not _can_drop(card.data, slot):
		return_card_to_hand(card)
		return
	action_in_progress = true
	var placement_position: int = -1
	if slot is LaneSlot3D:
		placement_position = slot.position_type

	var success: bool = rules.play(
		card.data,
		0,
		slot.lane_index,
		placement_position
	)
	await _wait_summon_presentations()
	action_in_progress = false
	if not success:
		return_card_to_hand(card)
	refresh_match_ui()


func consume_player_card(data: CardData) -> void:
	for card in cards:
		if card.data == data:
			cards.erase(card)
			if dragged_card == card:
				dragged_card = null
			pressed_card = null
			hovered_card = null
			card.queue_free()
			layout_hand()
			return


func return_card_to_hand(card: Control) -> void:
	BoardAudio.play(&"cancel")
	card.reparent(
		hand,
		true
	)

	setup_card_geometry(card)
	card.set_hand_compact(true)

	card.modulate.a = 1.0

	card.pivot_offset = Vector2(
		CARD_SIZE.x / 2.0,
		CARD_SIZE.y
	)

	dragged_card = null
	pressed_card = null

	layout_hand()


func kill_card_tweens(card: Control) -> void:
	var layout_tween = card.get_meta("layout_tween") if card.has_meta("layout_tween") else null

	if (
		layout_tween != null
		and layout_tween.is_valid()):
		layout_tween.kill()

	var visual_tween = card.get_meta("visual_tween") if card.has_meta("visual_tween") else null

	if (
		visual_tween != null
		and visual_tween.is_valid()
	):
		visual_tween.kill()


# ============================================================
# HAND LAYOUT
# ============================================================

func layout_hand() -> void:
	var count = cards.size()

	if count == 0:
		return

	var card_width = 220.0
	var card_height = 320.0

	var spacing = 98.0
	var base_scale = 0.50

	var max_angle = 11.0
	var max_curve = 28.0

	var center_x = hand.size.x / 2.0 + 70.0
	var center_index = (count - 1) / 2.0

	var base_y = (
		hand.size.y
		- card_height
		- 40.0
	)

	for i in range(count):
		var card = cards[i]

		if card == dragged_card:
			continue

		var visual = card.get_node("Visual")
		var offset = i - center_index
		var normalized_offset = 0.0

		if center_index > 0:
			normalized_offset = offset / center_index

		var x = (
			center_x
			+ offset * spacing
			- card_width / 2.0
		)

		var curve_y = (
			normalized_offset
			* normalized_offset
			* max_curve
		)

		var y = base_y + curve_y
		var target_position = Vector2(x, y)

		var rotation_amount = (
			normalized_offset
			* max_angle
		)

		card.pivot_offset = Vector2(
			card_width / 2.0,
			card_height
		)

		var old_card_tween = card.get_meta("layout_tween") if card.has_meta("layout_tween") else null

		if (
			old_card_tween != null
			and old_card_tween.is_valid()
		):
			old_card_tween.kill()

		var card_tween = card.create_tween()
		card_tween.set_parallel(true)

		card_tween.tween_property(
			card,
			"position",
			target_position,
			0.15
		)

		card_tween.tween_property(
			card,
			"rotation_degrees",
			rotation_amount,
			0.15
		)

		card_tween.tween_property(
			card,
			"scale",
			Vector2(
				base_scale,
				base_scale
			),
			0.15
		)

		card.set_meta(
			"layout_tween",
			card_tween
		)

		visual.pivot_offset = Vector2(
			card_width / 2.0,
			card_height / 2.0
		)

		var visual_position = Vector2.ZERO
		var visual_scale = Vector2.ONE
		var visual_rotation = 0.0

		if card == hovered_card:
			visual_position.y = -18.0
			visual_scale = Vector2(1.10, 1.10)
			visual_rotation = -rotation_amount
			card.z_index = 100
		else:
			card.z_index = (
				50
				- int(abs(offset) * 5)
			)

		var old_visual_tween = card.get_meta("visual_tween") if card.has_meta("visual_tween") else null

		if (
			old_visual_tween != null
			and old_visual_tween.is_valid()
		):
			old_visual_tween.kill()

		var visual_tween = visual.create_tween()
		visual_tween.set_parallel(true)
		visual_tween.finished.connect(_clamp_hover_preview.bind(card))

		visual_tween.tween_property(
			visual,
			"position",
			visual_position,
			0.15
		)

		visual_tween.tween_property(
			visual,
			"scale",
			visual_scale,
			0.15
		)

		visual_tween.tween_property(
			visual,
			"rotation_degrees",
			visual_rotation,
			0.15
		)

		card.set_meta(
			"visual_tween",
			visual_tween
		)


# ============================================================
# HIGHLIGHTS
# ============================================================

func _clamp_hover_preview(card:Control) -> void:
	if not is_instance_valid(card) or card!=hovered_card:return
	var preview:Control=card.get_node("Visual")
	var transform:=preview.get_global_transform_with_canvas()
	var top_left:=transform*Vector2.ZERO
	var bottom_right:=transform*CARD_SIZE
	var bounds:=get_viewport().get_visible_rect().size
	var shift:=Vector2.ZERO
	if top_left.x<12.:shift.x=12.-top_left.x
	elif bottom_right.x>bounds.x-12.:shift.x=bounds.x-12.-bottom_right.x
	if top_left.y<500.:shift.y=500.-top_left.y
	elif bottom_right.y>bounds.y-34.:shift.y=bounds.y-34.-bottom_right.y
	preview.position+=card.get_global_transform_with_canvas().affine_inverse().basis_xform(shift)

func _get_player_targets_for_card(data) -> Array:
	var result: Array = []
	if data == null:
		return result
	match data.card_type:
		CardData.CardType.CREATURE:
			# FRONT remains invisible/non-interactive for normal placement. When a
			# Support is dragged onto a lane with exactly one normal creature,
			# can_accept_card() makes both FRONT and BACK valid, producing two
			# PvZ-style placement glows. Empty lanes still expose only BACK/base.
			result.append_array(player_front_slots)
			result.append_array(player_back_slots)
		CardData.CardType.STRUCTURE:
			for lane in lanes:
				result.append(lane.player_structure_slot)
		_:
			result.assign(lane_targets)
	return result


func show_available_player_slots(data) -> void:
	var valid: Array = []
	for target in _get_player_targets_for_card(data):
		var allowed: bool = _can_drop(data, target)
		target.set_highlight_state(1 if allowed else 0)
		if allowed:
			valid.append(target)
	deploy_preview.clear()


func update_drag_slot_highlight(mouse_position: Vector2) -> void:
	var slot = get_slot_under_mouse(mouse_position)
	if slot == highlighted_slot:
		return
	if highlighted_slot != null:
		if highlighted_slot.has_method("clear_support_preview"):
			highlighted_slot.clear_support_preview()
		highlighted_slot.set_highlight_state(1 if _can_drop(dragged_card.data, highlighted_slot) else 0)
	if dragged_card.data.card_id==&"castle":show_available_player_slots(dragged_card.data)
	highlighted_slot = slot
	deploy_preview.clear()
	if slot != null:
		if _can_drop(dragged_card.data, slot):
			slot.set_highlight_state(2)
			if dragged_card.data.card_id==&"castle" and slot is StructureSlot3D:
				var second=slot.castle_partner()
				if second!=null:second.set_highlight_state(2)
			deploy_preview.show_targets(dragged_card.data, [slot])
			if rules.fusion_target(dragged_card.data, 0, slot.lane_index) != null:
				set_feedback("FUSION — rilascia per creare Big Slime.")
			elif slot.has_method("show_support_preview"):
				slot.show_support_preview(dragged_card.data)
		else:
			set_feedback(rules.legal_reason(dragged_card.data, 0, slot.lane_index))


func clear_slot_highlights() -> void:
	if deploy_preview != null:
		deploy_preview.clear()
	for target in lane_targets:
		target.set_highlight_state(0)
	highlighted_slot = null

	for slot in player_front_slots:
		if slot.has_method("clear_support_preview"):
			slot.clear_support_preview(true)
		slot.set_highlight_state(0)

	for slot in player_back_slots:
		if slot.has_method("clear_support_preview"):
			slot.clear_support_preview(true)

		slot.set_highlight_state(0)

	for slot in enemy_front_slots:
		if slot.has_method("clear_support_preview"):
			slot.clear_support_preview(true)
		slot.set_highlight_state(0)

	for slot in enemy_back_slots:
		if slot.has_method("clear_support_preview"):
			slot.clear_support_preview(true)

		slot.set_highlight_state(0)

	for lane in lanes:
		if lane.player_structure_slot != null:
			lane.player_structure_slot.set_highlight_state(0)

		if lane.enemy_structure_slot != null:
			lane.enemy_structure_slot.set_highlight_state(0)


# ============================================================
# STRUCTURE EFFECTS
# ============================================================

func _resolve_structure_round_start_effects() -> void:
	var player_bonus: int = 0
	var enemy_bonus: int = 0

	for lane in lanes:
		if lane.player_structure_slot != null:
			var structure = (
				lane
					.player_structure_slot
					.current_structure
			)

			if (
				structure != null
				and is_instance_valid(structure)
				and not structure.dead
				and structure.card_data != null
			):
				if (
					structure.card_data.structure_effect
					== CardData.StructureEffect.ENERGY_ON_ROUND_START
				):
					var amount: int = structure.card_data.effect_value

					player_energy += amount
					player_bonus += amount

		if lane.enemy_structure_slot != null:
			var enemy_structure = (
				lane
					.enemy_structure_slot
					.current_structure
			)

			if (
				enemy_structure != null
				and is_instance_valid(enemy_structure)
				and not enemy_structure.dead
				and enemy_structure.card_data != null
			):
				if (
					enemy_structure.card_data.structure_effect
					== CardData.StructureEffect.ENERGY_ON_ROUND_START
				):
					var amount: int = enemy_structure.card_data.effect_value

					enemy_energy += amount
					enemy_bonus += amount

	if player_bonus > 0:
		print(
			"Player Structures: +",
			player_bonus,
			" Energy this round."
		)

	if enemy_bonus > 0:
		print(
			"Enemy Structures: +",
			enemy_bonus,
			" Energy this round."
		)

	update_energy_ui()


func _resolve_structure_after_combat_effects() -> void:
	for lane_index in range(lanes.size()):
		for side in [attacking_side]:
			if game_over:
				return
			var structure = _get_player_structure(lane_index) if side == 0 else _get_enemy_structure(lane_index)
			if structure == null or structure.card_data == null:
				continue
			if structure.card_data.structure_effect != CardData.StructureEffect.DAMAGE_ENEMY_AFTER_COMBAT:
				continue
			var target = get_opposing_unit_for_structure(side, lane_index)
			if not _is_unit_alive(target):
				continue
			if not await _prepare_attack(structure, target, side, lane_index, true):
				await _return_attack_camera()
				continue
			if structure.has_method("play_after_combat_attack"):
				structure.play_after_combat_attack()
				var tower_deadline: int = Time.get_ticks_msec() + 5000
				while is_instance_valid(structure) and structure.combat_busy and Time.get_ticks_msec() < tower_deadline:
					await get_tree().process_frame
				if is_instance_valid(structure):
					structure.combat_busy = false
			else:
				var damage: int = structure.consume_dice_damage()
				structure.defense_reduction = 0
				_apply_structure_damage_to_lane(side, lane_index, damage)
			await _wait_for_projectiles()
			await _return_attack_camera()
			check_game_over()


func _apply_structure_damage_to_lane(
	owner_side: int,
	lane_index: int,
	damage: int
) -> void:
	if lane_index < 0 or lane_index >= 4:
		return

	var target = null

	if owner_side == 0:
		target = _get_frontmost_unit(1, lane_index)
	else:
		target = _get_frontmost_unit(0, lane_index)

	if target == null:
		return

	if not is_instance_valid(target):
		return

	if target.dead:
		return

	target.take_damage(
		damage
	)

	print(
		"Structure in lane ",
		lane_index + 1,
		" deals ",
		damage,
		" damage."
	)


func get_opposing_unit_for_structure(
	owner_side: int,
	lane_index: int
):
	if lane_index < 0 or lane_index >= 4:
		return null

	if owner_side == 0:
		return _get_frontmost_unit(1, lane_index)

	return _get_frontmost_unit(0, lane_index)


# ============================================================
# COMBAT
# ============================================================

func resolve_combat() -> void:
	if combat_running or game_over:
		return
	combat_running = true
	siege_lanes.clear()
	_prepare_unit_rounds()
	# Snapshot attackers, never targets: deaths and formation changes take
	# effect before the next attack. Lower priority acts later, across all lanes.
	for entry in _build_combat_queue():
		if game_over:
			break
		var unit = entry.unit
		if not _is_unit_alive(unit) or not unit.can_attack_this_round():
			continue
		await _wait_unit_ready(unit)
		if not _is_unit_alive(unit):
			continue

		if unit.is_healer():
			var backs: Array = player_back_slots if entry.side==0 else enemy_back_slots
			var fronts: Array = player_front_slots if entry.side==0 else enemy_front_slots
			if backs[entry.lane].current_unit==unit and _is_unit_alive(fronts[entry.lane].current_unit):
				await _resolve_healing(unit)
				continue
			if unit.attack<=0:continue
		combat_attack_started.emit(unit)
		if _is_ranged_unit(unit):
			await _resolve_ranged_attack(unit, entry.side, entry.lane)
		else:
			var target = _get_frontmost_unit(1 - entry.side, entry.lane)
			if _is_unit_alive(target):
				await _attack_unit_directly(unit, target)
			else:
				await _attack_lane_or_hero(unit, entry.lane, entry.side)
		await _wait_for_projectiles()
		await _return_attack_camera()
		# Let death callbacks finish collapsing FRONT/BACK before retargeting.
		await get_tree().process_frame
		check_game_over()
	combat_running = false
	_cancel_timing()


func _build_combat_queue() -> Array:
	var queue: Array = []
	for lane_index in range(lanes.size()):
		for side in [attacking_side]:
			var fronts: Array = player_front_slots if side == 0 else enemy_front_slots
			var backs: Array = player_back_slots if side == 0 else enemy_back_slots
			for slot in [fronts[lane_index], backs[lane_index]]:
				var unit = slot.current_unit
				if not _is_unit_alive(unit):
					continue
				queue.append({"unit": unit, "side": side, "lane": lane_index,
					"priority": unit.card_data.attack_priority, "order": queue.size()})
	queue.sort_custom(func(a, b):
		if a.priority != b.priority:
			return a.priority > b.priority
		return a.order < b.order)
	return queue


func _wait_for_projectiles(max_wait: float = 1.5) -> void:
	var deadline: int = Time.get_ticks_msec() + int(max_wait * 1000.0)
	while pending_projectiles > 0 and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if pending_projectiles > 0:
		push_warning("Projectile timeout (%d pending); clearing stale projectiles." % pending_projectiles)
		for shot_id in combat_projectiles.keys():
			var shot: Dictionary = combat_projectiles[shot_id]
			if is_instance_valid(shot.node):
				_finish_archer_shot(shot.node, shot.arrival)
			else:
				combat_projectiles.erase(shot_id)
		pending_projectiles = 0
		for child in get_children():
			if is_instance_valid(child) and str(child.name).begins_with("ArcherShotVisual"):
				child.queue_free()


func _prepare_unit_rounds() -> void:
	for side in range(2):
		for unit in _get_all_alive_units(side):
			unit.begin_combat_round(round_number)



func _get_player_structure(lane_index: int):
	if lane_index < 0 or lane_index >= lanes.size():
		return null

	var lane = lanes[lane_index]
	if lane == null:
		return null

	var slot = lane.player_structure_slot
	if slot == null:
		return null

	if slot.is_empty():
		return null

	var structure = slot.current_structure
	if structure == null:
		return null

	if not is_instance_valid(structure):
		return null

	if structure.dead:
		return null

	return structure


func _get_enemy_structure(lane_index: int):
	if lane_index < 0 or lane_index >= lanes.size():
		return null

	var lane = lanes[lane_index]
	if lane == null:
		return null

	var slot = lane.enemy_structure_slot
	if slot == null:
		return null

	if slot.is_empty():
		return null

	var structure = slot.current_structure
	if structure == null:
		return null

	if not is_instance_valid(structure):
		return null

	if structure.dead:
		return null

	return structure


func _attack_structure(
	unit,
	structure
) -> void:
	if unit == null or structure == null:
		return

	if not is_instance_valid(unit):
		return

	if not is_instance_valid(structure):
		return

	if unit.dead or structure.dead:
		return
	if not unit.can_attack_this_round():
		return
	if not await _prepare_attack(unit, structure, unit.team, unit.board_lane):
		return

	if _is_ranged_unit(unit):
		var release_callback := Callable(
			self, "_on_ranged_structure_release"
		).bind(unit, structure)
		unit.attack_impact.connect(release_callback, CONNECT_ONE_SHOT)
		await _play_attack_bounded(unit, null)
		await _wait_for_projectiles()
		return

	# Il danno passa dal frame d'impatto dell'animazione della creatura.
	# La Structure calcola poi l'eventuale overflow verso l'Hero.
	var callback := Callable(
		self,
		"_on_structure_attack_impact"
	).bind(structure)

	if not unit.attack_impact.is_connected(callback):
		unit.attack_impact.connect(
			callback,
			CONNECT_ONE_SHOT
		)

	await _play_attack_bounded(unit, null)


func _on_structure_attack_impact(
	damage: int,
	structure
) -> void:
	if damage <= 0:
		return

	if structure == null:
		return

	if not is_instance_valid(structure):
		return

	if structure.dead:
		return

	var defending_side: int = structure.owner_side
	var overflow: int = structure.take_damage_with_overflow(damage)

	if overflow <= 0:
		return

	if defending_side == 0:
		player_health -= overflow
		player_health = max(player_health, 0)
	else:
		enemy_health -= overflow
		enemy_health = max(enemy_health, 0)

	print(
		"Structure destroyed. ",
		overflow,
		" overflow damage reaches the Hero."
	)

	update_health_ui()
	check_game_over()


func _on_ranged_structure_release(damage: int, attacker, structure) -> void:
	if structure == null or not is_instance_valid(structure) or structure.dead:
		return
	_play_archer_shot_visual(attacker, structure,
		Callable(self, "_on_structure_attack_impact").bind(damage, structure))





func _get_frontmost_unit(
	owner_side: int,
	lane_index: int
):
	if lane_index < 0 or lane_index >= 4:
		return null

	var front_slot = null
	var back_slot = null

	if owner_side == 0:
		front_slot = player_front_slots[lane_index]
		back_slot = player_back_slots[lane_index]
	else:
		front_slot = enemy_front_slots[lane_index]
		back_slot = enemy_back_slots[lane_index]

	if front_slot != null and _is_unit_alive(front_slot.current_unit):
		return front_slot.current_unit

	if back_slot != null and _is_unit_alive(back_slot.current_unit):
		return back_slot.current_unit

	return null


func _is_unit_alive(unit) -> bool:
	return (
		unit != null
		and is_instance_valid(unit)
		and unit.is_inside_tree()
		and not unit.is_queued_for_deletion()
		and not unit.dead
	)


func _is_ranged_unit(unit) -> bool:
	if not _is_unit_alive(unit):
		return false

	if unit.card_data == null:
		return false

	return (
		unit.card_data.combat_type
		== CardData.CombatType.RANGED_RANDOM
	)


func _attack_unit_directly(
	attacker,
	target
) -> void:
	if not _is_unit_alive(attacker):
		return

	if not _is_unit_alive(target):
		return

	if not await _prepare_attack(attacker, target, attacker.team, attacker.board_lane):
		return

	await _play_attack_bounded(attacker, target)

	if _is_unit_alive(target):
		await _wait_unit_ready(target)


func _attack_lane_or_hero(
	unit,
	lane_index: int,
	owner_side: int
) -> void:
	if not _is_unit_alive(unit):
		return

	var structure = null

	if owner_side == 0:
		structure = _get_enemy_structure(lane_index)
	else:
		structure = _get_player_structure(lane_index)

	if structure != null:
		await _attack_structure(
			unit,
			structure
		)
		return

	if owner_side == 0:
		await player_unit_attack_enemy(unit)
	else:
		await enemy_unit_attack_player(unit)





func _resolve_ranged_attack(unit, owner_side: int, lane_index: int) -> void:
	if not _is_unit_alive(unit) or not unit.can_attack_this_round():
		return
	var selection: Dictionary = _select_archer_target(unit, owner_side, lane_index)
	match selection.type:
		"hero":
			await _ranged_attack_hero(unit, owner_side == 0)
		"structure":
			await _attack_structure(unit, selection.target)
		"unit":
			await _ranged_attack_unit(unit, selection.target)


func _select_archer_target(unit, owner_side: int, lane_index: int) -> Dictionary:
	var opposing_side: int = 1 - owner_side
	var front = _get_frontmost_unit(opposing_side, lane_index)
	var structure = _get_enemy_structure(lane_index) if owner_side == 0 else _get_player_structure(lane_index)
	# Empty lane always wins over Support, even when other lanes have enemies.
	# A hostile Structure is still a valid enemy in this lane.
	if not _is_unit_alive(front) and structure == null:
		return {"type": "hero", "target": null}
	var own_front = player_front_slots[lane_index].current_unit if owner_side == 0 else enemy_front_slots[lane_index].current_unit
	var own_back = player_back_slots[lane_index].current_unit if owner_side == 0 else enemy_back_slots[lane_index].current_unit
	if own_back == unit and _is_unit_alive(own_front):
		return _get_all_archer_random_targets(opposing_side).pick_random()
	if _is_unit_alive(front):
		return {"type": "unit", "target": front}
	return {"type": "structure", "target": structure}


func _get_all_archer_random_targets(
	owner_side: int
) -> Array:
	var result: Array = []

	var units := _get_all_alive_units(owner_side)

	for unit in units:
		result.append({
			"type": "unit",
			"target": unit
		})

	for i in range(4):
		var structure = null

		if owner_side == 0:
			structure = _get_player_structure(i)
		else:
			structure = _get_enemy_structure(i)

		if structure != null:
			result.append({
				"type": "structure",
				"target": structure
			})

	return result


func _get_all_alive_units(
	owner_side: int
) -> Array:
	var result: Array = []

	var front_slots: Array
	var back_slots: Array

	if owner_side == 0:
		front_slots = player_front_slots
		back_slots = player_back_slots
	else:
		front_slots = enemy_front_slots
		back_slots = enemy_back_slots

	for i in range(4):
		var front_unit = front_slots[i].current_unit
		var back_unit = back_slots[i].current_unit

		if _is_unit_alive(front_unit):
			result.append(front_unit)

		if _is_unit_alive(back_unit):
			result.append(back_unit)

	return result


func _ranged_attack_unit(
	attacker,
	target
) -> void:
	if not _is_unit_alive(attacker):
		return
	if not attacker.can_attack_this_round():
		return

	if not _is_unit_alive(target):
		return

	if not await _prepare_attack(attacker, target, attacker.team, attacker.board_lane):
		return

	var callback := Callable(self, "_on_ranged_unit_release").bind(attacker, target)

	if not attacker.attack_impact.is_connected(callback):
		attacker.attack_impact.connect(
			callback,
			CONNECT_ONE_SHOT
		)

	await _play_attack_bounded(attacker, null)
	await _wait_for_projectiles()


func _on_ranged_unit_release(damage: int, attacker, target) -> void:
	if not _is_unit_alive(target):
		return
	_play_archer_shot_visual(attacker, target,
		Callable(self, "_on_ranged_unit_impact").bind(damage, target, HitSfx.impact_kind_for_card(attacker.card_data)))


func _play_archer_shot_visual(
	attacker,
	target,
	on_arrival: Callable = Callable()
) -> void:
	if not attacker is Node3D:
		return

	if not target is Node3D:
		return

	var attacker_3d: Node3D = attacker as Node3D
	var target_3d: Node3D = target as Node3D

	var projectile: Sprite3D = Sprite3D.new()

	projectile.name = "ArcherShotVisual"
	projectile.texture = ARCHER_ARROW_TEXTURE
	if attacker is Unit3D and attacker.card_data != null and attacker.card_data.projectile_texture != null:
		projectile.texture = attacker.card_data.projectile_texture

	projectile.pixel_size = 0.01

	projectile.texture_filter = (
		BaseMaterial3D.TEXTURE_FILTER_NEAREST
	)

	projectile.billboard = (
		BaseMaterial3D.BILLBOARD_DISABLED
	)

	add_child(projectile)
	pending_projectiles += 1
	combat_projectiles[projectile.get_instance_id()] = {"node": projectile, "arrival": on_arrival}

	var start_position: Vector3 = (
		attacker_3d.global_position
		+ Vector3(
			0.0,
			0.30,
			0.0
		)
	)

	var end_position: Vector3 = (
		target_3d.global_position
		+ Vector3(
			0.0,
			0.30,
			0.0
		)
	)

	projectile.global_position = start_position
	
	var start_screen: Vector2 = camera.unproject_position(
		start_position
	)

	var end_screen: Vector2 = camera.unproject_position(
		end_position
	)

	var shot_direction: Vector2 = (
		end_screen - start_screen
	)

	var shot_angle: float = atan2(
		shot_direction.y,
		shot_direction.x
	)

	projectile.global_basis = camera.global_basis

	projectile.rotate_object_local(
		Vector3(0.0, 0.0, 1.0),
		-shot_angle
	)

	var shot_tween: Tween = (
		projectile.create_tween()
	)

	shot_tween.tween_property(
		projectile,
		"global_position",
		end_position,
		0.22
	).set_trans(
		Tween.TRANS_LINEAR
	)

	shot_tween.tween_callback(_finish_archer_shot.bind(projectile, on_arrival))


func _finish_archer_shot(projectile: Sprite3D, on_arrival: Callable) -> void:
	if not is_instance_valid(projectile):
		return
	var shot_id: int = projectile.get_instance_id()
	if not combat_projectiles.has(shot_id):
		return
	combat_projectiles.erase(shot_id)
	pending_projectiles = maxi(0, pending_projectiles - 1)
	if on_arrival.is_valid():
		on_arrival.call()
	if is_instance_valid(projectile):
		projectile.queue_free()


func _on_ranged_unit_impact(
	damage: int,
	target,
	impact_kind: StringName = &"bow"
) -> void:
	if damage <= 0:
		return

	if not _is_unit_alive(target):
		return

	HitSfx.arm_next(impact_kind)
	target.take_damage(damage)


func _ranged_attack_hero(
	attacker,
	player_is_attacking_enemy: bool
) -> void:
	if not _is_unit_alive(attacker):
		return
	if not attacker.can_attack_this_round():
		return

	if not await _prepare_attack(attacker, null, attacker.team, attacker.board_lane):
		return

	var callback := Callable(self, "_on_ranged_hero_release").bind(
		attacker, player_is_attacking_enemy)

	if not attacker.attack_impact.is_connected(callback):
		attacker.attack_impact.connect(
			callback,
			CONNECT_ONE_SHOT
		)

	await _play_attack_bounded(attacker, null)
	await _wait_for_projectiles()


func _on_ranged_hero_release(damage: int, attacker,
	player_is_attacking_enemy: bool) -> void:
	if not _is_unit_alive(attacker):
		return
	var target_marker := Marker3D.new()
	add_child(target_marker)
	target_marker.global_position = Vector3(
		attacker.global_position.x, 0.4,
		-3.8 if player_is_attacking_enemy else 3.8)
	_play_archer_shot_visual(attacker, target_marker,
		Callable(self, "_finish_ranged_hero_shot").bind(
			damage, player_is_attacking_enemy, target_marker, HitSfx.impact_kind_for_card(attacker.card_data)))


func _finish_ranged_hero_shot(damage: int,
	player_is_attacking_enemy: bool, target_marker: Marker3D, impact_kind: StringName = &"bow") -> void:
	if is_instance_valid(target_marker):
		target_marker.queue_free()
	_on_ranged_hero_impact(damage, player_is_attacking_enemy, impact_kind)


func _on_ranged_hero_impact(
	damage: int,
	player_is_attacking_enemy: bool,
	impact_kind: StringName = &"bow"
) -> void:
	if game_over:
		return

	if damage > 0:
		HitSfx.arm_next(impact_kind)
		HitSfx.play_hit()

	if player_is_attacking_enemy:
		enemy_health -= damage
		enemy_health = max(enemy_health, 0)
	else:
		player_health -= damage
		player_health = max(player_health, 0)

	update_health_ui()
	check_game_over()


# ============================================================
# DIRECT HERO DAMAGE
# ============================================================

func player_unit_attack_enemy(unit) -> void:
	if unit == null:
		return

	if not is_instance_valid(unit):
		return

	if unit.dead:
		return
	if not unit.can_attack_this_round():
		return

	if not await _prepare_attack(unit, null, unit.team, unit.board_lane):
		return

	var callback := Callable(
		self,
		"_on_player_direct_attack_impact"
	)

	if not unit.attack_impact.is_connected(callback):
		unit.attack_impact.connect(
			callback,
			CONNECT_ONE_SHOT
		)

	await _play_attack_bounded(unit, null)


func enemy_unit_attack_player(unit) -> void:
	if unit == null:
		return

	if not is_instance_valid(unit):
		return

	if unit.dead:
		return
	if not unit.can_attack_this_round():
		return

	if not await _prepare_attack(unit, null, unit.team, unit.board_lane):
		return

	var callback := Callable(
		self,
		"_on_enemy_direct_attack_impact"
	)

	if not unit.attack_impact.is_connected(callback):
		unit.attack_impact.connect(
			callback,
			CONNECT_ONE_SHOT
		)

	await _play_attack_bounded(unit, null)


func _on_player_direct_attack_impact(
	damage: int
) -> void:
	if game_over:
		return

	if damage > 0:
		HitSfx.play_hit()

	enemy_health -= damage
	enemy_health = max(enemy_health, 0)

	update_health_ui()
	check_game_over()


func _on_enemy_direct_attack_impact(
	damage: int
) -> void:
	if game_over:
		return

	if damage > 0:
		HitSfx.play_hit()

	player_health -= damage
	player_health = max(player_health, 0)

	update_health_ui()
	check_game_over()


# ============================================================
# ENERGY API FOR STRUCTURES
# ============================================================

func give_player_energy_now(amount: int) -> void:
	player_energy += amount
	update_energy_ui()


func give_enemy_energy_now(amount: int) -> void:
	enemy_energy += amount
	update_energy_ui()


func give_player_energy_next_round(
	amount: int
) -> void:
	player_next_round_energy += amount


func give_enemy_energy_next_round(
	amount: int
) -> void:
	enemy_next_round_energy += amount


func increase_player_energy_income(
	amount: int
) -> void:
	player_permanent_energy_bonus += amount


func increase_enemy_energy_income(
	amount: int
) -> void:
	enemy_permanent_energy_bonus += amount


# ============================================================
# UI
# ============================================================

func update_health_ui() -> void:
	player_hp_label.text = (
		"YOUR HP: "
		+ str(player_health)
	)

	enemy_hp_label.text = (
		"ENEMY HP: "
		+ str(enemy_health)
	)


func update_energy_ui() -> void:
	energy_label.text = (
		"ENERGY: "
		+ str(player_energy)
	)

	if enemy_energy_label != null:
		enemy_energy_label.text = (
			"ENEMY ENERGY: "
			+ str(enemy_energy)
		)


func update_deck_ui() -> void:
	deck_label.text = (
		"DECK: "
		+ str(player_deck.size())
	)


func update_phase_ui() -> void:
	if hud != null:
		hud.refresh()
	for label in [role_label, phase_label, round_label, enemy_energy_label]:
		if label != null:
			label.hide()
	if phase_label == null:
		return

	round_label.text = (
		"ROUND: "
		+ str(round_number)
	)

	match current_phase:
		Phase.MAP_SELECTION:
			phase_label.text = "SCEGLI MAPPA"

		Phase.ROLE_ROULETTE:
			phase_label.text = "CHOOSING ROLE..."

		Phase.ROUND_START:
			phase_label.text = "ROUND START"

		Phase.TRICKSTER_DEPLOY:
			phase_label.text = "SELVAGGI: SCHIERAMENTO"

		Phase.WARDEN_MAIN:
			phase_label.text = "CONCORDIA: FASE PRINCIPALE"

		Phase.TRICKSTER_TRICKS:
			phase_label.text = "SELVAGGI: TRUCCHI"

		Phase.COMBAT:
			phase_label.text = "COMBAT"

		Phase.GAME_OVER:
			phase_label.text = "GAME OVER"


# ============================================================
# GAME OVER
# ============================================================

func check_game_over() -> void:
	if game_over:
		return
	if enemy_health <= 0 or player_health <= 0:
		end_game(enemy_health <= 0)


func end_game(player_won: bool) -> void:
	if game_over:
		return
	BoardAudio.play(&"victory" if player_won else &"defeat")
	game_over = true
	player_can_act = false
	current_phase = Phase.GAME_OVER
	cancel_drag()
	clear_slot_highlights()
	phase_button.disabled = true
	var outcome: String = "PAREGGIO" if player_health <= 0 and enemy_health <= 0 else ("HAI VINTO" if player_won else "HAI PERSO")
	result_label.text = outcome
	if hud != null:
		hud.show_result(outcome)
	refresh_match_ui()


func restart_match() -> void:
	get_tree().reload_current_scene()


func cancel_drag() -> void:
	if dragged_card != null and is_instance_valid(dragged_card):
		return_card_to_hand(dragged_card)
	pressed_card = null
	hovered_card = null
	clear_slot_highlights()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed):
		cancel_drag()


func set_feedback(message: String) -> void:
	if hud != null:
		hud.show_feedback(message)


func update_environment_visual(lane: int) -> void:
	if lane >= 0 and lane < lane_targets.size():
		lane_targets[lane].update_environment()


func refresh_match_ui() -> void:
	update_health_ui()
	update_energy_ui()
	update_deck_ui()
	if hud != null:
		hud.refresh()


# Deadlines belong to the controller, never to the transient UI/creature.
func _cancel_timing() -> void:
	if is_instance_valid(dice_table):dice_table.clear()
	timing_generation += 1
	if is_instance_valid(attack_timing_ui):
		attack_timing_ui.cancel_timing()


func _attack_context_valid(attacker, target, side: int, lane: int, tower: bool) -> bool:
	if game_over or not _is_unit_alive(attacker) or not attacker.is_inside_tree():
		return false
	if tower:
		if attacker.owner_side != side or attacker.lane_index != lane:
			return false
	else:
		if attacker.team != side or attacker.board_lane != lane or not attacker.can_attack_this_round():
			return false
	if target != null:
		if not _is_unit_alive(target) or not target.is_inside_tree():
			return false
		var target_side = target.get("team") if target.get("team") != null else target.get("owner_side")
		if target_side != 1 - side:
			return false
	return true


func _prepare_attack(attacker, target, side: int, lane: int, tower: bool = false) -> bool:
	_cancel_timing()
	var phase_at_start: int = current_phase
	if not _attack_context_valid(attacker, target, side, lane, tower):return false
	attacker.dice_damage = -1
	if get_tree().paused or Engine.time_scale<=0.:return false
	var power: int = attacker.card_data.effect_value if tower else attacker.attack
	var defense_data: CardData = target.card_data if target != null else null
	# The visual dice decide their values at rest; do not preselect a result.
	var attack_dice := DiceRules.attack_profile(attacker.card_data,power)
	var defense_dice := DiceRules.defense_profile(defense_data)
	var roll: Dictionary = DiceRules.resolve_faces(attack_dice,defense_dice,[0] if attack_dice.count>0 else [],[0] if defense_dice.count>0 else [])
	var had_target:bool=target!=null
	var target_lane = target.get("board_lane") if target != null and target.get("board_lane") != null else (target.get("lane_index") if target != null else lane)
	_set_cinematic(true)
	dice_table.begin(roll,attacker.card_data.card_name,target.card_data.card_name if target != null else "Hero",dice_roll_duration,(0 if side==0 else 1) if manual_dice_rolls and DisplayServer.get_name()!="headless" else -1)
	var generation: int = timing_generation
	var result_until: int = -1
	while result_until<0 or Time.get_ticks_msec()<result_until:
		if dice_table.landed and result_until<0:result_until=Time.get_ticks_msec()+int(clampf(dice_result_hold,0.,4.)*1000.)
		if (had_target and not _is_unit_alive(target)) or get_tree().paused or Engine.time_scale<=0. or generation!=timing_generation or current_phase!=phase_at_start or not _attack_context_valid(attacker,target,side,lane,tower):
			_cancel_timing()
			return false
		if target != null:
			var now_lane = target.get("board_lane") if target.get("board_lane") != null else target.get("lane_index")
			if now_lane!=target_lane:
				_cancel_timing()
				return false
		await get_tree().process_frame
	_cancel_timing()
	if (had_target and not _is_unit_alive(target)) or current_phase!=phase_at_start or not _attack_context_valid(attacker,target,side,lane,tower):return false
	attacker.dice_damage = roll.damage
	last_dice_result = roll.duplicate(true)
	if not tower:attacker.set_attack_timing(1.0,"DICE")
	attacker.defense_reduction=0
	var target_pos: Vector3 = target.global_position if target != null else Vector3(attacker.global_position.x,.4,-3.8 if side==0 else 3.8)
	if is_instance_valid(attack_focus):
		_set_duel_visibility(attacker,target)
		attack_focus.focus(attacker.global_position,target_pos,side)
		await _combat_delay(attack_focus_duration if attack_focus_enabled else 0.)
	if (had_target and not _is_unit_alive(target)) or current_phase!=phase_at_start or not _attack_context_valid(attacker,target,side,lane,tower):
		if is_instance_valid(attacker):attacker.dice_damage=-1
		return false
	return true


func _combat_delay(seconds: float) -> void:
	var deadline: int = Time.get_ticks_msec() + int(clampf(seconds, 0.0, 3.0) * 1000.0)
	while Time.get_ticks_msec() < deadline and not game_over:
		await get_tree().process_frame


func _return_attack_camera() -> void:
	await _combat_delay(.45)
	_cancel_timing()
	if is_instance_valid(attack_focus):
		attack_focus.restore()
		await _combat_delay(attack_focus_return_duration if attack_focus_enabled else 0.0)
		attack_focus.finish_restore()
	_set_cinematic(false)


func _wait_unit_ready(unit) -> void:
	var deadline: int = Time.get_ticks_msec() + 2500
	while _is_unit_alive(unit) and (unit.attacking or unit.taking_hit) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if _is_unit_alive(unit):
		unit.attacking = false
		unit.taking_hit = false
		unit.attack_target = null


func _play_attack_bounded(unit, target) -> void:
	if not _is_unit_alive(unit) or not unit.can_attack_this_round():
		return
	# Do not await a coroutine hosted on a node that can be freed by death.
	unit.play_attack_animation(target)
	var deadline: int = Time.get_ticks_msec() + 3500
	while _is_unit_alive(unit) and (unit.attacking or unit.taking_hit) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if is_instance_valid(unit):
		if not unit.dead and unit.attacking and not unit.attack_hit_done:
			unit._apply_attack_damage()
		unit.attacking = false
		unit.taking_hit = false
		unit.attack_target = null
		unit.dice_damage = -1
		unit.defense_reduction = 0
		unit.set_attack_timing(1.0, "NORMAL")
		# An aborted animation must not leave a one-shot connected for next round.
		for connection in unit.attack_impact.get_connections():
			var callback: Callable = connection.callable
			if callback.get_object() == self:
				unit.attack_impact.disconnect(callback)
		if not unit.dead:
			unit.play_idle()


func _choose_first_attacker() -> void:
	if first_attack_side < 0:
		first_attack_side = randi_range(0, 1)
	attacking_side = first_attack_side if round_number <= 1 else (first_attack_side + round_number - 1) % 2


var cinematic_visibility: Array = []
var cinematic_facing: Array = []

func _set_cinematic(enabled: bool) -> void:
	BoardAudio.set_ducked(enabled)
	if enabled and not cinematic_active:
		hand_was_visible = hand.get_parent().visible
		hand.get_parent().hide()
	if not enabled:
		_restore_duel_visibility()
		if cinematic_active:
			hand.get_parent().visible = hand_was_visible
	cinematic_active = enabled
	if is_instance_valid(hud):
		hud.refresh()


func _set_duel_visibility(attacker, target) -> void:
	_restore_duel_visibility()
	if not attack_focus_enabled:
		return
	for side in range(2):
		var actors: Array = _get_all_alive_units(side)
		for lane in range(lanes.size()):
			var structure = _get_player_structure(lane) if side == 0 else _get_enemy_structure(lane)
			if is_instance_valid(structure) and structure not in actors:
				actors.append(structure)
		for actor in actors:
			if actor != attacker and actor != target:
				cinematic_visibility.append({"node": actor, "visible": actor.visible})
				actor.hide()
			elif actor.has_method("set_lane_facing"):
				cinematic_facing.append({"node": actor, "flip": actor.sprite.flip_h})
				actor.set_lane_facing(side == 1)


func _restore_duel_visibility() -> void:
	for entry in cinematic_visibility:
		if is_instance_valid(entry.node):
			entry.node.visible = entry.visible
	cinematic_visibility.clear()
	for entry in cinematic_facing:
		if is_instance_valid(entry.node):
			entry.node.set_lane_facing(entry.flip)
	cinematic_facing.clear()


func queue_summon_reveal(unit, data: CardData, side: int) -> void:
	if summon_reveal_enabled:
		summon_queue.append({"unit": unit, "data": data, "side": side})
	elif is_instance_valid(unit) and unit.has_method("play_spawn_animation"):
		# Presentation disabled: still give the creature its visual summon pop.
		unit.call_deferred("play_spawn_animation")


func _wait_summon_presentations() -> void:
	if summon_running:
		return
	summon_running = true
	# Let the opponent visibly place the card before the summon camera cuts away.
	var opponent_hand=get_node_or_null("World3D/PixelStage/LanternInn/OpponentHand")
	var placement_deadline:int=Time.get_ticks_msec()+5000
	while opponent_hand!=null and opponent_hand.presentation_busy() and not game_over and Time.get_ticks_msec()<placement_deadline:
		await get_tree().process_frame
	# Keep the presentation bounded, but scale the watchdog with the longer
	# readable summon hold so multi-summon effects are not cut short.
	var reveal_budget_ms: int = int(
		maxf(
			12.0,
			float(summon_queue.size()) * (summon_reveal_hold + summon_camera_duration + attack_focus_return_duration + 0.75)
		) * 1000.0
	)
	var batch_deadline: int = Time.get_ticks_msec() + reveal_budget_ms
	while not summon_queue.is_empty() and not game_over and Time.get_ticks_msec() < batch_deadline:
		var entry: Dictionary = summon_queue.pop_front()
		if not summon_reveal_enabled or not _is_unit_alive(entry.unit):
			continue
		_set_cinematic(true)
		if is_instance_valid(attack_focus):
			attack_focus.summon(entry.unit)
		if is_instance_valid(summon_reveal):
			summon_reveal.reveal(entry.data, entry.side)
		await _combat_delay(clampf(summon_camera_duration, 0.05, 1.0))
		if _is_unit_alive(entry.unit):
			entry.unit.play_spawn_animation()
		var deadline: int = Time.get_ticks_msec() + int(clampf(summon_reveal_hold, 0.3, 5.0) * 1000.0)
		while Time.get_ticks_msec() < deadline and not game_over and _is_unit_alive(entry.unit):
			if not is_instance_valid(summon_reveal) or not summon_reveal.is_visible_in_tree():
				break
			await get_tree().process_frame
		if is_instance_valid(summon_reveal):
			summon_reveal.dismiss()
		await _return_attack_camera()
	summon_queue.clear()
	summon_running = false
	_set_cinematic(false)

var siege_lanes: Dictionary = {}

func apply_siege_pressure(defender) -> void:
	if not combat_running or defender.team==attacking_side:return
	var key := str(defender.team)+":"+str(defender.board_lane)
	if siege_lanes.has(key):return
	var building = _get_player_structure(defender.board_lane) if defender.team==0 else _get_enemy_structure(defender.board_lane)
	if not is_instance_valid(building):return
	siege_lanes[key] = true
	# One chip per defending lane per combat; never spills into Hero damage.
	building.take_damage(1)

func _resolve_healing(unit) -> void:
	if not _is_unit_alive(unit):return
	var names: Array[String] = []
	for ally in rules.units_in_lane(unit.team,unit.board_lane):
		if ally.health<ally.max_health:names.append(ally.unit_name)
	if not names.is_empty():set_feedback("CURA: "+", ".join(names))
	# Stay on the board: no focus, actor relocation, hiding or cinematic mode.
	await unit.play_heal_animation()
	await _combat_delay(.15)

func _refill_round_energy() -> void:
	# PvZ Heroes: fresh budget = round number; unspent resources expire.
	player_energy = maxi(0,round_number+player_permanent_energy_bonus+player_next_round_energy)
	enemy_energy = maxi(0,round_number+enemy_permanent_energy_bonus+enemy_next_round_energy)
	player_next_round_energy = 0
	enemy_next_round_energy = 0

func _select_autumn_map() -> void:
	if not map_selection.visible:return
	table_map.set_autumn()
	_select_map(false)
