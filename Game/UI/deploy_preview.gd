extends Node3D

var ghosts: Array[Node3D] = []
var phase: float = 0.0

func clear() -> void:
	for ghost in ghosts:
		if is_instance_valid(ghost):
			ghost.hide()
			ghost.queue_free()
	ghosts.clear()

func show_targets(data: CardData, targets: Array) -> void:
	clear()
	for target in targets:
		if target is LaneSlot3D and not target.terrain_allows(data):continue
		var ghost: Node3D
		if data.summon_scene != null:
			var holder: Node = data.summon_scene.instantiate()
			var source = holder.get_node_or_null("Sprite")
			if source is SpriteBase3D:
				ghost = source.duplicate() as Node3D
				if holder is Structure3D and ghost is Sprite3D and data.board_texture!=null:ghost.texture=data.board_texture
				if holder is Unit3D:ghost.set_meta("hover_height",holder.hover_height)
				if holder is Unit3D and holder.body_reference_height_px > 0:
					ghost.pixel_size = holder.body_target_height / holder.body_reference_height_px
				if holder is Structure3D and ghost is Sprite3D and ghost.texture != null:
					if holder.get_node_or_null("ArcherAnchor") == null:
						ghost.pixel_size = Structure3D.fitted_pixel_size(ghost.texture,data.card_id==&"castle")
						ghost.set_meta("building_offset",true)
					var image: Image = ghost.texture.get_image()
					if image.is_compressed():
						image.decompress()
					var bounds := image.get_used_rect()
					ghost.offset.x = ghost.texture.get_width()*.5-(bounds.position.x+bounds.size.x*.5)
					var bottom := 0
					for y in range(image.get_height()):
						for x in range(image.get_width()):
							if image.get_pixel(x,y).a > .85:
								bottom = y+1
					ghost.offset.y = float(bottom)-image.get_height()*.5
				if ghost is AnimatedSprite3D:
					ghost.offset.y = preload("res://Game/Units/sprite_grounding.gd").idle_offset(ghost.sprite_frames)
					ghost.play("idle")
			holder.free()
		if ghost == null:
			var text := Label3D.new()
			text.text = data.card_name
			text.font = PixelUI.FONT
			text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			text.pixel_size = 0.006
			text.font_size = 40
			ghost = text
		add_child(ghost)
		var spawn = target.get_node_or_null("SpawnPoint")
		ghost.global_position = spawn.global_position if spawn != null else target.global_position + Vector3(0, 0.18, 0)
		if target is LaneSlot3D:
			ghost.global_position += target._get_visible_slot_local_center(target.position_type)
			if ghost is SpriteBase3D:
				ghost.flip_h = target._faces_left()

		# Use the same foot clearance as the summoned sprite.
		if data.card_type == CardData.CardType.CREATURE:
			var board=get_tree().root.find_child("TableTiles",true,false)
			if board!=null:ghost.global_position.y=board.surface_y(ghost.global_position)+.012+float(ghost.get_meta("hover_height",0.0))

		if ghost.has_meta("building_offset"):
			ghost.global_position += Structure3D.visual_offset(0)
		if data.card_id==&"castle" and target is StructureSlot3D:
			var second = target.castle_partner()
			if second != null:
				ghost.global_position = (target.get_node("SpawnPoint").global_position+second.get_node("SpawnPoint").global_position)*.5+Structure3D.visual_offset(0)
		ghost.set_meta("preview", true)
		ghosts.append(ghost)

func _process(delta: float) -> void:
	phase += delta * 5.0
	var alpha: float = 0.55 + 0.10 * (sin(phase) + 1.0) * 0.5
	for ghost in ghosts:
		if not is_instance_valid(ghost):
			continue
		if ghost is SpriteBase3D:
			if ghost is AnimatedSprite3D and ghost.animation==&"idle":
				ghost.offset.y=preload("res://Game/Units/sprite_grounding.gd").frame_contact(ghost.sprite_frames,&"idle",ghost.frame).y
			ghost.transparency = 0.0
			ghost.modulate = Color(.82,1.0,.88,alpha)
		elif ghost is GeometryInstance3D:
			ghost.transparency = 1.0 - alpha

