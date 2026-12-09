extends "res://Game/Units/structure_3d.gd"


const ARCHER_FRAMES: SpriteFrames = preload("res://Game/Units/Archer_Tower/archer_visual_frames.tres")

@export_range(0.10, 2.00, 0.01)
var archer_visual_scale: float = 0.65

# Roof standing point in the 128 x 256 tower artwork.
@export var roof_pixel: Vector2 = Vector2(64.0, 92.0)


var combat_busy: bool = false
var archer_visual: AnimatedSprite3D = null

var tower_game_controller = null

var archer_attack_hit_frame: int = 5
var archer_base_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	_force_center_on_slot()
	_create_archer_visual()
	_update_archer_anchor()


func _process(_delta: float) -> void:
	super._process(_delta)
	_update_archer_anchor()
	var camera := get_viewport().get_camera_3d()
	if camera != null and not is_zero_approx(global_basis.determinant()):
		var up := global_basis.orthonormalized().inverse() * camera.global_basis.y
		name_label.position = up * 1.68
		stats_label.position = up * 1.53


func _update_archer_anchor() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or sprite.texture == null:
		return
	if is_zero_approx(global_basis.determinant()):
		return
	# Both sprites share the tower's billboard plane, including depth.
	# A world-Y anchor would drift sideways on the outer lanes.
	var roof := Vector2(
		roof_pixel.x - sprite.texture.get_width() * 0.5 + sprite.offset.x,
		sprite.texture.get_height() * 0.5 - roof_pixel.y + sprite.offset.y
	) * sprite.pixel_size
	var camera_basis := global_basis.orthonormalized().inverse() * camera.global_basis
	$ArcherAnchor.position = sprite.position + camera_basis.x * roof.x + camera_basis.y * roof.y + camera_basis.z * 0.018


func setup(
	data,
	new_owner_side: int,
	new_lane_index: int,
	game_controller
) -> void:
	tower_game_controller = game_controller

	super.setup(
		data,
		new_owner_side,
		new_lane_index,
		game_controller
	)

	_force_center_on_slot()
	_update_archer_facing()


func _create_archer_visual() -> void:
	if archer_visual != null:
		return
	# Decoration only: no creature script, stats, slot, or independent HP.
	archer_visual = AnimatedSprite3D.new()
	archer_visual.name = "ArcherVisual"
	archer_visual.sprite_frames = ARCHER_FRAMES
	archer_visual.pixel_size = 0.9 / 76.0
	archer_visual.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	archer_visual.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	archer_base_offset = Vector2(4.0, preload("res://Game/Units/sprite_grounding.gd").idle_offset(ARCHER_FRAMES))
	archer_visual.offset = archer_base_offset
	archer_visual.scale = Vector3.ONE * archer_visual_scale
	archer_visual.no_depth_test = false
	archer_visual.render_priority = 0
	$ArcherAnchor.add_child(archer_visual)
	archer_visual.play("idle")

func _update_archer_facing() -> void:
	if archer_visual == null:
		return

	var should_flip: bool = false

	# Both sides face the table center in screen space.
	should_flip = lane_index >= 2 if owner_side == 0 else lane_index < 2

	archer_visual.flip_h = should_flip

	# L'offset X che centra l'artwork va specchiato insieme alla
	# texture, altrimenti l'Archer sembra scivolare di lato sulla torre.
	archer_visual.offset = archer_base_offset

	if should_flip:
		archer_visual.offset.x = -archer_base_offset.x


func play_after_combat_attack() -> void:
	combat_busy = true
	await _perform_after_combat_attack()
	combat_busy = false
	defense_reduction = 0

func _perform_after_combat_attack() -> void:
	if dead:
		return

	if tower_game_controller == null:
		return

	if archer_visual == null:
		return

	var target = (
		tower_game_controller
			.get_opposing_unit_for_structure(
				owner_side,
				lane_index
			)
	)

	if target == null:
		return

	if not is_instance_valid(target):
		return

	if target.dead:
		return

	_update_archer_facing()

	if not archer_visual.sprite_frames.has_animation(
		"attack"
	):
		_fire_arrow(target, Callable(self, "_apply_tower_damage").bind(target))
		await tower_game_controller._wait_for_projectiles()
		return

	var frame_count: int = (
		archer_visual
			.sprite_frames
			.get_frame_count(
				"attack"
			)
	)

	var real_hit_frame: int = clamp(
		archer_attack_hit_frame,
		0,
		frame_count - 1
	)

	archer_visual.stop()
	archer_visual.frame = 0

	archer_visual.play(
		"attack"
	)

	if real_hit_frame > 0:
		var release_deadline: int = Time.get_ticks_msec() + 1500
		while (
			is_instance_valid(target)
			and not target.dead
			and archer_visual.animation == "attack"
			and archer_visual.frame < real_hit_frame
			and combat_busy and not dead and Time.get_ticks_msec() < release_deadline
		):
			await get_tree().process_frame

	if (
		is_instance_valid(target)
		and not target.dead
	):
		_fire_arrow(target, Callable(self, "_apply_tower_damage").bind(target))

	await tower_game_controller._wait_for_projectiles()
	var finish_deadline: int = Time.get_ticks_msec() + 2000
	while archer_visual.is_playing() and archer_visual.animation == "attack" and combat_busy and not dead and Time.get_ticks_msec() < finish_deadline:
		await get_tree().process_frame
	if archer_visual.is_playing() and archer_visual.animation == "attack":
		archer_visual.stop()

	if (
		not dead
		and archer_visual != null
		and archer_visual.sprite_frames.has_animation(
			"idle"
		)
	):
		archer_visual.play(
			"idle"
		)


func _fire_arrow(
	target,
	on_arrival: Callable = Callable()
) -> void:
	if not combat_busy or dead:
		return
	if tower_game_controller == null:
		return

	if archer_visual == null:
		return

	if not tower_game_controller.has_method(
		"_play_archer_shot_visual"
	):
		return

	GameSfx.call_deferred("play_bow_attack")
	tower_game_controller._play_archer_shot_visual(
		archer_visual,
		target,
		on_arrival
	)


func _apply_tower_damage(
	target
) -> void:
	if not combat_busy or dead or card_data == null:
		return

	if target == null:
		return

	if not is_instance_valid(target):
		return

	if target.dead:
		return

	var damage: int = consume_dice_damage()
	defense_reduction = 0
	if damage <= 0:
		return

	HitSfx.arm_next(HitSfx.IMPACT_BOW)
	target.take_damage(
		damage
	)
	
func _force_center_on_slot() -> void:
	# Centra tutta la struttura rispetto al nodo
	# in cui viene spawnata.
	position.x = 0.0
	position.z = 0.0

	var tower_sprite = get_node_or_null("Sprite")

	if tower_sprite is Node3D:
		var tower_3d: Node3D = tower_sprite as Node3D

		# Manteniamo soltanto l'altezza Y scelta nella scena.
		tower_3d.position.x = 0.0
		tower_3d.position.z = 0.0

	var archer_anchor = get_node_or_null("ArcherAnchor")

	if archer_anchor is Node3D:
		var anchor_3d: Node3D = archer_anchor as Node3D

		# Manteniamo soltanto l'altezza Y dell'Archer.
		anchor_3d.position.x = 0.0
		anchor_3d.position.z = 0.0
