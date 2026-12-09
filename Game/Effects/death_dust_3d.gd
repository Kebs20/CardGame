class_name DeathDust3D
extends Node3D

@onready var sprite: AnimatedSprite3D = $Sprite


func _ready() -> void:
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.play("death")


# visual_height is measured in world units and comes from the unit BODY size,
# not from the whole source frame. This keeps the dust coherent for units
# with long weapons such as the Lancer.
func configure(
	visual_height: float,
	visual_world_offset: Vector2 = Vector2.ZERO,
	_render_priority: int = 25
) -> void:
	if sprite == null:
		return

	var safe_height: float = maxf(visual_height, 0.05)
	sprite.pixel_size = safe_height / 64.0
	# Death FX stays in the same physical depth as the unit instead of being
	# forced above other board actors.
	sprite.no_depth_test = false
	sprite.render_priority = 0

	# Preserve the visual centre used by the original character sprite.
	# SpriteBase3D.offset is in source pixels, so convert the old offset to
	# world units before translating it to this 64x64 effect.
	if not is_zero_approx(sprite.pixel_size):
		sprite.offset = visual_world_offset / sprite.pixel_size


func _on_animation_finished() -> void:
	queue_free()
