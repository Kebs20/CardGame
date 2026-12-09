extends Node3D

var elapsed := 0.0
var clouds: Array[Sprite3D] = []
var anchors := [Vector3(-3.2,1.15,.15),Vector3(3.1,1.35,-1.0),Vector3(-2.5,1.0,2.8)]

func _ready() -> void:
	for i in range(anchors.size()):
		var cloud := Sprite3D.new()
		cloud.name = "Cloud"+str(i)
		var texture := AtlasTexture.new()
		texture.atlas = load("res://Game/Expansion/Atmosphere/Clouds_01.png" if i%2==0 else "res://Game/Expansion/Atmosphere/Clouds_03.png")
		texture.region = Rect2(0,0,576,162)
		cloud.texture = texture
		cloud.pixel_size = .0026 if i<2 else .0022
		cloud.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		cloud.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.modulate = Color(.94,.98,1,.32)
		cloud.position = anchors[i]
		add_child(cloud)
		clouds.append(cloud)

func _process(delta: float) -> void:
	elapsed += delta
	var camera := get_viewport().get_camera_3d()
	# Clear the duel/summon close-up completely, without touching combat state.
	var visibility := clampf((camera.global_position.y-4.0)/2.0,0,1) if camera else 1.0
	for i in range(clouds.size()):
		var phase := fmod(elapsed/18.0+float(i)/3.0,1.0)
		clouds[i].position = Vector3(lerpf(-3.4,3.4,phase),2.05+.25*sin(phase*TAU+i),1.7-float(i)*1.5)
		clouds[i].modulate.a = .30*smoothstep(.10,.25,phase)*(1.0-smoothstep(.70,.88,phase))*visibility
	var plants := get_parent().get_node_or_null("Decorations")
	if plants != null:
		for plant in plants.get_children():
			if plant is AnimatedSprite3D:plant.speed_scale=.86+.10*sin(elapsed*.35+plant.position.x*.45)
