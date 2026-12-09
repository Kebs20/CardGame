class_name AttackTimingUI
extends Control

# Shared Attack/Defense presentation. Controller owns timeout and fallback.

var revolution_time: float = 0.25

const WEAK_END: float = 0.18
const NORMAL_END: float = 0.68
const CRIT_END: float = 0.92

const INNER_RADIUS: float = 66.0
const OUTER_RADIUS: float = 100.0

var game = null
var active: bool = false
var showing_result: bool = false
var elapsed: float = 0.0
var start_phase: float = 0.0
var needle_phase: float = 0.0
var ring_center: Vector2 = Vector2.ZERO

var result_grade: String = "NORMAL"
var result_multiplier: float = 1.0

var title_label: Label
var grade_label: Label
var hint_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS

	title_label = _make_label(17)
	title_label.text = "ATTACCO"
	add_child(title_label)

	grade_label = _make_label(20)
	add_child(grade_label)

	hint_label = _make_label(13)
	hint_label.text = "CLICK / SPAZIO"
	hint_label.modulate = Color(0.84, 0.88, 0.92, 0.92)
	add_child(hint_label)


func setup(controller) -> void:
	game = controller


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size+7)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label


# Presentation only: the game controller owns the monotonic deadline.
var defense: bool = false
var block_end: float = 0.92
var full_hit_end: float = 0.65

func begin_timing(_world_pos: Vector3, defend: bool = false) -> void:
	cancel_timing()
	defense = defend
	if not is_instance_valid(game) or not is_instance_valid(game.camera):
		return
	var viewport_size := get_viewport_rect().size
	ring_center = Vector2(viewport_size.x * 0.5, viewport_size.y * 0.70)
	result_grade = "FULL HIT" if defense else "NORMAL"
	result_multiplier = 1.0
	title_label.text = "DEFENSE" if defense else "ATTACCO"
	active = true
	elapsed = 0.0
	start_phase = randf()
	needle_phase = start_phase
	show()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_update_labels()
	queue_redraw()

func cancel_timing() -> void:
	active = false
	showing_result = false
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _process(delta: float) -> void:
	if not active:
		return

	elapsed += delta
	needle_phase = fmod(start_phase + (elapsed / maxf(0.10, revolution_time)), 1.0)
	_update_labels()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not active or not is_visible_in_tree():
		return

	var pressed := false

	if event is InputEventMouseButton:
		pressed = event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	elif event is InputEventKey:
		pressed = event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]

	if not pressed:
		return

	var grade := _grade_for_phase(needle_phase)
	_finish_timing(grade, _multiplier_for_grade(grade))
	get_viewport().set_input_as_handled()


func _finish_timing(grade: String, multiplier: float) -> void:
	if not active:
		return

	active = false
	showing_result = true
	result_grade = grade
	result_multiplier = multiplier
	_update_labels()
	queue_redraw()


func _grade_for_phase(phase: float) -> String:
	var p := fposmod(phase, 1.0)
	if defense:
		if p < full_hit_end:
			return "FULL HIT"
		return "BLOCK" if p < block_end else "PERFECT BLOCK"
	if p < WEAK_END:
		return "WEAK"
	if p < NORMAL_END:
		return "NORMAL"
	if p < CRIT_END:
		return "CRIT"
	return "PERFECT"


func _multiplier_for_grade(grade: String) -> float:
	match grade:
		"WEAK":
			return 0.75
		"CRIT":
			return 1.25
		"PERFECT":
			return 1.50
		_:
			return 1.0


func _grade_color(grade: String) -> Color:
	match grade:
		"BLOCK":
			return Color(0.20, 0.58, 0.92)
		"PERFECT BLOCK":
			return Color(0.65, 1.0, 0.95)
		"FULL HIT":
			return Color(0.85, 0.35, 0.22)
		"WEAK":
			return Color(0.80, 0.25, 0.24, 1.0)
		"CRIT":
			return Color(1.00, 0.57, 0.16, 1.0)
		"PERFECT":
			return Color(0.66, 0.96, 1.00, 1.0)
		_:
			return Color(0.95, 0.80, 0.28, 1.0)


func _update_labels() -> void:
	if title_label == null:
		return

	var current_grade := result_grade if showing_result else _grade_for_phase(needle_phase)
	grade_label.text = current_grade
	grade_label.modulate = _grade_color(current_grade)

	title_label.position = ring_center + Vector2(-100.0, -138.0)
	title_label.size = Vector2(200.0, 28.0)
	grade_label.position = ring_center + Vector2(-75.0, -16.0)
	grade_label.size = Vector2(150.0, 32.0)
	hint_label.position = ring_center + Vector2(-110.0, 112.0)
	hint_label.size = Vector2(220.0, 24.0)

	if showing_result:
		hint_label.text = "DIFESA" if defense else "x%.2f DANNO" % result_multiplier
	else:
		hint_label.text = "CLICK / SPAZIO"


func _draw() -> void:
	if not visible:return
	var plate: Texture2D = PixelUI.icon("Buttons/SmallBlueRoundButton_Regular.png")
	draw_texture_rect(plate,Rect2(ring_center-Vector2(110,110),Vector2(220,220)),false)
	# Discrete square pixels preserve exactly the same angular timing zones.
	for y in range(-100,100,4):
		for x in range(-100,100,4):
			var point := Vector2(x+2,y+2)
			if point.length() < INNER_RADIUS or point.length()>OUTER_RADIUS:continue
			var phase := fposmod((atan2(point.y,point.x)+PI*.5)/TAU,1.0)
			draw_rect(Rect2(ring_center+Vector2(x,y),Vector2(4,4)),_grade_color(_grade_for_phase(phase)))
	var angle := -PI*.5+needle_phase*TAU
	var direction := Vector2(cos(angle),sin(angle))
	for radius in range(62,109,3):
		var point := (ring_center+direction*radius).snapped(Vector2(3,3))
		draw_rect(Rect2(point-Vector2(2,2),Vector2(5,5)),PixelUI.CREAM)
	draw_style_box(PixelUI.ribbon(4),Rect2(ring_center+Vector2(-115,-149),Vector2(230,50)))
	draw_style_box(PixelUI.ribbon(4),Rect2(ring_center+Vector2(-118,100),Vector2(236,50)))
