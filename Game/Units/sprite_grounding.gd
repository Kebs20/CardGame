extends RefCounted
# Cache the common idle baseline, ignoring translucent painted shadows.
static var baselines: Dictionary = {}
static var contacts: Dictionary = {}

static func frame_contact(frames: SpriteFrames, animation: StringName, frame: int) -> Vector2:
	var texture := frames.get_frame_texture(animation, frame)
	var key := texture.get_instance_id()
	if contacts.has(key):return contacts[key]
	var image: Image = texture.atlas.get_image() if texture is AtlasTexture else texture.get_image()
	if image.is_compressed():image.decompress()
	if texture is AtlasTexture:image=image.get_region(Rect2i(texture.region))
	var bottom:=0
	for y in range(image.get_height()-1,-1,-1):
		for x in range(image.get_width()):
			if image.get_pixel(x,y).a>.85:bottom=y+1;break
		if bottom>0:break
	var total:=0.;var count:=0
	for y in range(maxi(0,bottom-4),bottom):
		for x in range(image.get_width()):
			if image.get_pixel(x,y).a>.85:total+=x+.5;count+=1
	var result:=Vector2(total/maxi(1,count)-image.get_width()*.5,bottom-image.get_height()*.5)
	contacts[key]=result
	return result

static func idle_offset(frames: SpriteFrames) -> float:
	if frames == null or not frames.has_animation(&"idle"):
		return 0.0
	var key := frames.get_instance_id()
	if baselines.has(key):
		return baselines[key]
	var baseline := -INF
	for i in range(frames.get_frame_count(&"idle")):
		var texture := frames.get_frame_texture(&"idle", i)
		# Decompress the atlas before cropping; AtlasTexture.get_image cannot
		# crop GPU-compressed imports and otherwise returns an empty frame.
		var image: Image = texture.atlas.get_image() if texture is AtlasTexture else texture.get_image()
		if image.is_compressed():
			image.decompress()
		if texture is AtlasTexture:
			image = image.get_region(Rect2i(texture.region))
		var bottom := 0
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				if image.get_pixel(x,y).a > .85:
					bottom = y+1
		baseline = maxf(baseline, bottom-image.get_height()*.5)
	baselines[key] = baseline
	return baseline
