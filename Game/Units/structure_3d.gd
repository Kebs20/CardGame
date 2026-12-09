class_name Structure3D
extends Node3D

var dice_damage: int = -1

func consume_dice_damage() -> int:
	var amount: int = maxi(0,dice_damage)
	dice_damage = -1
	return amount

signal died


var card_data = null
var structure_name: String = ""

var max_health: int = 1
var health: int = 1

# 0 = PLAYER, 1 = ENEMY
var owner_side: int = 0
var lane_index: int = 0
var occupied_lanes: Array = []

var controller = null
var defense_reduction: int = 0
var dead: bool = false
var visual_tween: Tween
var fire_effect: AnimatedSprite3D


@onready var sprite: Sprite3D = $Sprite
@onready var name_label: Label3D = $NameLabel
@onready var stats_label: Label3D = $StatsLabel

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or is_zero_approx(global_basis.determinant()):
		return
	var up := global_basis.orthonormalized().inverse() * camera.global_basis.y
	# Untextured structures are identified inside their own slot.
	name_label.position = up * (1.30 if sprite.texture != null else 0.12)
	stats_label.position = up * (1.15 if sprite.texture != null else -0.12)
	if sprite.texture != null and get_node_or_null("ArcherAnchor") == null:
		sprite.position = visual_offset(owner_side)
		name_label.position = sprite.position-up*.05
		stats_label.position = sprite.position-up*.18
	var obscures := false
	if is_instance_valid(controller):
		var foot := camera.unproject_position(global_position)
		var roof := camera.unproject_position(global_position+camera.global_basis.y*.68)
		for unit in controller.rules.units_in_lane(owner_side,lane_index):
			var uf := camera.unproject_position(unit.global_position)
			var ut := camera.unproject_position(unit.global_position+camera.global_basis.y*.9)
			if absf(uf.x-foot.x)<absf(foot.y-roof.y)*.7 and uf.y>roof.y and ut.y<foot.y:
				obscures = true
	sprite.transparency = .22 if obscures else 0.0
	if is_instance_valid(fire_effect):fire_effect.position = sprite.position+up*.28+camera.global_basis.z*.04



func setup(
	data,
	new_owner_side: int,
	new_lane_index: int,
	game_controller
) -> void:
	card_data = data
	structure_name = data.card_name

	max_health = data.health
	health = max_health

	owner_side = new_owner_side
	lane_index = new_lane_index
	occupied_lanes = [lane_index]

	controller = game_controller
	for label in [name_label, stats_label]:
		label.font = PixelUI.FONT
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.render_priority = 30
		label.font_size = 40
		label.pixel_size = 0.004
		label.hide() # The shared board badge replaces distant world-space text.

	# Structures use the same real 3D depth as creatures. They are no longer
	# forced behind every unit by a fake render layer.
	sprite.no_depth_test = false
	sprite.render_priority = 0

	_update_visual()
	_play_spawn_animation()


func _update_visual() -> void:
	name_label.text = structure_name
	stats_label.text = "%d HP · D %s" % [health,DiceRules.defense_text(card_data)]
	if health>0 and health*2<=max_health and not is_instance_valid(fire_effect):
		fire_effect = preload("res://Game/Expansion/pixel_effect.gd").spawn(self,"fire",Vector3(0,.28,.06),true)

	var texture_to_use = null

	if card_data != null:
		if card_data.board_texture != null:
			texture_to_use = card_data.board_texture
		elif card_data.artwork != null:
			texture_to_use = card_data.artwork

	sprite.texture = texture_to_use
	sprite.visible = texture_to_use != null
	if texture_to_use != null:
		# Full texture coordinates also remain valid for the tower roof anchor.
		var image: Image = texture_to_use.get_image()
		if image.is_compressed():
			image.decompress()
		var bottom := 0
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				if image.get_pixel(x,y).a > .85:
					bottom = y + 1
		if get_node_or_null("ArcherAnchor") == null:
			sprite.pixel_size = fitted_pixel_size(texture_to_use,card_data.card_id==&"castle")
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.position = Vector3.ZERO
		var bounds := image.get_used_rect()
		sprite.offset.x = texture_to_use.get_width()*.5-(bounds.position.x+bounds.size.x*.5)
		sprite.offset.y = float(bottom) - texture_to_use.get_height() * .5



# Infligge danno e restituisce quello che supera gli HP rimasti.
# Esempio: 1 HP, prende 3 -> muore e ritorna 2.
func take_damage_with_overflow(
	amount: int
) -> int:
	if amount <= 0:
		return 0

	if dead:
		return amount

	HitSfx.play_hit()

	var overflow: int = max(
		amount - health,
		0
	)

	health = max(
		health - amount,
		0
	)

	stats_label.text = "%d HP · D %s" % [health,DiceRules.defense_text(card_data)]
	if health>0 and health*2<=max_health and not is_instance_valid(fire_effect):
		fire_effect = preload("res://Game/Expansion/pixel_effect.gd").spawn(self,"fire",Vector3(0,.28,.06),true)

	if health <= 0:
		die()
	else:
		_play_hit_animation()

	return overflow


# Compatibilità con eventuali chiamate vecchie.
func take_damage(
	amount: int
) -> void:
	take_damage_with_overflow(
		amount
	)


func die() -> void:
	if dead:
		return

	dead = true
	if is_instance_valid(fire_effect):fire_effect.queue_free()
	var burst = preload("res://Game/Expansion/pixel_effect.gd").spawn(get_parent(),"explosion",position+sprite.position+Vector3(0,.35,0))
	died.emit()

	if visual_tween != null and visual_tween.is_valid():
		visual_tween.kill()
	var tween := create_tween()
	visual_tween = tween

	tween.set_parallel(
		true
	)

	tween.tween_property(
		self,
		"scale",
		Vector3.ZERO,
		0.20
	)

	tween.tween_property(
		self,
		"rotation_degrees:z",
		18.0,
		0.20
	)

	await tween.finished

	queue_free()


func _play_spawn_animation() -> void:
	scale = Vector3.ZERO

	if visual_tween != null and visual_tween.is_valid():
		visual_tween.kill()
	var tween := create_tween()
	visual_tween = tween

	tween.tween_property(
		self,
		"scale",
		Vector3(1.12, 1.12, 1.12),
		0.16
	).set_trans(
		Tween.TRANS_BACK
	)

	tween.tween_property(
		self,
		"scale",
		Vector3.ONE,
		0.08
	)


func _play_hit_animation() -> void:
	var start_scale := scale

	if visual_tween != null and visual_tween.is_valid():
		visual_tween.kill()
	var tween := create_tween()
	visual_tween = tween

	tween.tween_property(
		self,
		"scale",
		start_scale * 0.90,
		0.05
	)

	tween.tween_property(
		self,
		"scale",
		start_scale,
		0.07
	)

static func fitted_pixel_size(texture: Texture2D, wide: bool = false) -> float:
	var image := texture.get_image()
	if image.is_compressed():image.decompress()
	var bounds := image.get_used_rect()
	return minf((3.0 if wide else 1.22)/maxf(1,bounds.size.x),(1.06 if wide else .88)/maxf(1,bounds.size.y))

static func visual_offset(side: int) -> Vector3:
	return Vector3(0,0,.65 if side==0 else -.60)
