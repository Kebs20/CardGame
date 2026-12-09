extends RefCounted

static func spawn(parent: Node3D, kind: String, at: Vector3, looping: bool = false) -> AnimatedSprite3D:
	if kind=="fire":return persistent_fire(parent,at)
	var texture: Texture2D = load("res://Game/Expansion/Effects/"+kind+".png")
	var size := texture.get_height()
	var frames := SpriteFrames.new()
	frames.set_animation_loop(&"default",looping)
	frames.set_animation_speed(&"default",10.0)
	for i in range(texture.get_width()/size):
		var frame := AtlasTexture.new()
		frame.atlas = texture
		frame.region = Rect2(i*size,0,size,size)
		frames.add_frame(&"default",frame)
	var effect := AnimatedSprite3D.new()
	effect.name = kind.capitalize()+"Effect"
	effect.sprite_frames = frames
	effect.pixel_size = .012 if kind=="explosion" else .008
	effect.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	effect.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effect.no_depth_test = false
	parent.add_child(effect)
	effect.position = at
	if not looping:effect.animation_finished.connect(effect.queue_free)
	effect.play()
	return effect

static func persistent_fire(parent:Node3D,at:Vector3) -> AnimatedSprite3D:
	var effect:=AnimatedSprite3D.new();effect.name="FireEffect"
	var texture:=PlaceholderTexture2D.new();texture.size=Vector2(64,64)
	var frames:=SpriteFrames.new();frames.add_frame(&"default",texture)
	effect.sprite_frames=frames;effect.pixel_size=.014;effect.offset.y=32.
	var material:=ShaderMaterial.new();material.shader=preload("res://Game/Tavern/hearth.gdshader")
	effect.material_override=material;effect.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(effect);effect.position=at
	return effect
