extends Node3D

var sprite: AnimatedSprite3D
var light: OmniLight3D
var elapsed := 0.0
var lifetime := 1.0

func setup(frames: SpriteFrames, at: Vector3, width: float, tint: Color, glow: Color) -> void:
	global_position=at
	sprite=AnimatedSprite3D.new()
	sprite.sprite_frames=frames
	sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded=false
	sprite.no_depth_test=false
	sprite.render_priority=4
	sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.modulate=tint
	var first: Texture2D=frames.get_frame_texture(&"default",0)
	sprite.pixel_size=width/float(first.get_width())
	add_child(sprite)
	lifetime=float(frames.get_frame_count(&"default"))/frames.get_animation_speed(&"default")
	sprite.animation_finished.connect(queue_free)
	sprite.play()
	light=OmniLight3D.new()
	light.light_color=glow
	light.omni_range=width*1.05
	light.light_energy=.0
	light.shadow_enabled=false
	add_child(light)

func _process(delta: float) -> void:
	elapsed+=delta
	# A gentle pulse ties the pixel artwork to the tabletop without bleaching it.
	light.light_energy=sin(clampf(elapsed/lifetime,0.,1.)*PI)*.38
	# Safety net if an animation is interrupted; effects never become persistent.
	if elapsed>lifetime+.2:queue_free()
