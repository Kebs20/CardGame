class_name LaneSlot3D
extends Area3D


enum Side {
	PLAYER,
	ENEMY
}


enum PositionType {
	FRONT,
	BACK
}


const SUPPORT_PREVIEW_NUDGE: float = 0.20


var lane_index: int = 0
var side: int = Side.PLAYER
var position_type: int = PositionType.BACK
var spawn_slot: bool = false
var water_platform_front_z: float = NAN
var water_only: bool = false

var current_card_data = null
var current_unit = null


@onready var slot_mesh: MeshInstance3D = $SlotMesh

var normal_material: Material
var available_material: ShaderMaterial
var hovered_material: ShaderMaterial
var placement_glow: MeshInstance3D = null


# Preview SUPPORT.
var support_preview_unit: Node3D = null
var support_preview_move_tween: Tween = null
var support_preview_alpha_tween: Tween = null
var support_preview_start_position: Vector3 = Vector3.ZERO
var support_preview_sprite: SpriteBase3D = null
var support_preview_original_modulate: Color = Color.WHITE
var support_preview_returning: bool = false


func _ready() -> void:
	create_highlight_materials()
	set_highlight_state(0)


func configure(
	new_lane_index: int,
	new_side: int,
	new_position_type: int,
	can_spawn_here: bool
) -> void:
	lane_index = new_lane_index
	side = new_side
	position_type = new_position_type
	spawn_slot = can_spawn_here


# ============================================================
# PLACEMENT - NORMAL + SUPPORT STILE PvZ
# ============================================================

func can_accept_player_card(card_data) -> bool:
	if side != Side.PLAYER:
		return false

	return can_accept_card(card_data)


func can_accept_card(card_data) -> bool:
	if not terrain_allows(card_data):return false
	if card_data == null:
		return false

	if card_data.card_type != CardData.CardType.CREATURE:
		return false

	var front_slot = _get_lane_slot(
		side,
		PositionType.FRONT
	)
	var back_slot = _get_lane_slot(
		side,
		PositionType.BACK
	)

	if front_slot == null or back_slot == null:
		return false

	var front_used: bool = not front_slot.is_empty()
	var back_used: bool = not back_slot.is_empty()

	var occupied_count: int = int(front_used) + int(back_used)
	var new_is_support: bool = _card_has_support(card_data)

	# Empty lane: exactly ONE placement point, the normal/base BACK slot.
	if occupied_count == 0:
		return position_type == PositionType.BACK and spawn_slot

	# FRONT + BACK already occupied: the lane is full.
	if occupied_count >= 2:
		return false

	var occupied_slot = front_slot if front_used else back_slot
	var existing_is_support: bool = _card_has_support(
		occupied_slot.current_card_data
	)

	if new_is_support:
		# Support + Support remains invalid. With one normal creature already
		# present, the player may explicitly choose FRONT or BACK.
		if existing_is_support:
			return false

		return (
			position_type == PositionType.FRONT
			or position_type == PositionType.BACK
		)

	# Preserve the old rule for non-Support creatures: a normal creature can
	# join a lone Support, using the usual/base BACK drop point. Placement
	# logic will put the normal creature in FRONT.
	return (
		existing_is_support
		and position_type == PositionType.BACK
		and spawn_slot
	)


func is_empty() -> bool:
	if current_unit == null:
		return true

	if not is_instance_valid(current_unit):
		current_unit = null
		current_card_data = null
		return true

	if current_unit.dead:
		current_unit = null
		current_card_data = null
		return true

	return false


func _card_has_support(card_data) -> bool:
	if card_data == null:
		return false

	return card_data.has_keyword(&"Support")


func _get_lane_slot(
	check_side: int,
	check_position_type: int
):
	var lane = get_parent()

	if lane == null:
		return null

	var slot_name: String = ""

	if check_side == Side.PLAYER:
		if check_position_type == PositionType.FRONT:
			slot_name = "PlayerFront"
		else:
			slot_name = "PlayerBack"
	else:
		if check_position_type == PositionType.FRONT:
			slot_name = "EnemyFront"
		else:
			slot_name = "EnemyBack"

	return lane.get_node_or_null(slot_name)


# ============================================================
# SUPPORT PREVIEW
# ============================================================

func show_support_preview(card_data) -> void:
	if not _card_has_support(card_data):
		return

	if not can_accept_card(card_data):
		return

	var front_slot = _get_lane_slot(
		side,
		PositionType.FRONT
	)
	var back_slot = _get_lane_slot(
		side,
		PositionType.BACK
	)

	if front_slot == null or back_slot == null:
		return

	var front_used: bool = not front_slot.is_empty()
	var back_used: bool = not back_slot.is_empty()

	# No existing creature -> there is nothing to shift for the preview.
	if int(front_used) + int(back_used) != 1:
		return

	var occupied_slot = front_slot if front_used else back_slot

	# Support + Support is not a legal pair.
	if _card_has_support(occupied_slot.current_card_data):
		return

	var unit = occupied_slot.current_unit
	if not unit is Node3D:
		return

	var unit_3d: Node3D = unit as Node3D

	if support_preview_unit == unit_3d and not support_preview_returning:
		return

	# A preview can be owned by either FRONT or BACK. Clear both sides first
	# so switching choice cannot leave two tweens fighting over the same unit.
	front_slot.clear_support_preview(true)
	back_slot.clear_support_preview(true)

	var unit_parent = unit_3d.get_parent()
	if not unit_parent is Node3D:
		return

	var parent_3d: Node3D = unit_parent as Node3D
	support_preview_unit = unit_3d
	support_preview_returning = false
	_stop_formation_tween(unit_3d)
	support_preview_start_position = unit_3d.position

	var target_global: Vector3

	if position_type == PositionType.BACK:
		# New Support will go BEHIND the existing creature. Move the existing
		# creature into FRONT so the player immediately sees the final order.
		var front_spawn = front_slot.get_node_or_null("SpawnPoint")
		if not front_spawn is Node3D:
			return

		var front_spawn_3d: Node3D = front_spawn as Node3D
		target_global = front_spawn_3d.to_global(
			front_slot._get_pair_local_offset(PositionType.FRONT)
		)
	else:
		# New Support will go in FRONT. The existing creature is already the
		# logical BACK unit, so nudge it a little farther backwards during
		# hover. This is only preview feedback; final formation uses the exact
		# BACK marker after the card is played.
		var front_spawn = front_slot.get_node_or_null("SpawnPoint") as Node3D
		var back_spawn = back_slot.get_node_or_null("SpawnPoint") as Node3D

		if front_spawn == null or back_spawn == null:
			return

		var backward_dir: Vector3 = (
			back_spawn.global_position - front_spawn.global_position
		).normalized()

		target_global = unit_3d.global_position + (
			backward_dir * SUPPORT_PREVIEW_NUDGE
		)

	var target_position: Vector3 = parent_3d.to_local(target_global)

	support_preview_move_tween = unit_3d.create_tween()
	support_preview_move_tween.tween_property(
		unit_3d,
		"position",
		target_position,
		0.10
	).set_trans(
		Tween.TRANS_QUAD
	).set_ease(
		Tween.EASE_OUT
	)


func clear_support_preview(
	instant: bool = false
) -> void:
	if support_preview_unit == null:
		return
	if not is_instance_valid(support_preview_unit):
		_kill_support_preview_tweens()
		_support_preview_forget_refs(true)
		return
	_kill_support_preview_tweens()
	_restore_support_preview_sprite()

	if support_preview_unit != null:
		if is_instance_valid(support_preview_unit):
			_apply_unit_visual_layer(support_preview_unit)

			if instant:
				support_preview_unit.position = (
					support_preview_start_position
				)
			else:
				support_preview_move_tween = (
					support_preview_unit.create_tween()
				)
				support_preview_move_tween.tween_property(
					support_preview_unit,
					"position",
					support_preview_start_position,
					0.12
				).set_trans(
					Tween.TRANS_QUAD
				).set_ease(
					Tween.EASE_OUT
				)

	if instant:
		_support_preview_forget_refs(false)
	else:
		support_preview_returning = true
		# Keep the unit reference while returning, so rapid re-entry/cancel
		# cannot strand it halfway between the two markers.
		support_preview_move_tween.tween_callback(_support_preview_forget_refs.bind(true))


func commit_support_preview() -> void:
	# Il drop è valido: fermiamo il pulse ma lasciamo la truppa
	# dove si trova visivamente. _move_unit_between_slots() la
	# reparenta nel FRONT mantenendo il transform globale.
	_kill_support_preview_tweens()
	_restore_support_preview_sprite()
	_support_preview_forget_refs(true)


func _kill_support_preview_tweens() -> void:
	if support_preview_move_tween != null:
		if support_preview_move_tween.is_valid():
			support_preview_move_tween.kill()

	if support_preview_alpha_tween != null:
		if support_preview_alpha_tween.is_valid():
			support_preview_alpha_tween.kill()

	support_preview_move_tween = null
	support_preview_alpha_tween = null


func _restore_support_preview_sprite() -> void:
	if support_preview_sprite == null:
		return

	if not is_instance_valid(support_preview_sprite):
		return

	support_preview_sprite.modulate = (
		support_preview_original_modulate
	)


func _support_preview_forget_refs(
	keep_move_tween: bool
) -> void:
	# Se stiamo tornando indietro manteniamo il tween vivo anche se
	# non conserviamo più il riferimento all'unità.
	if keep_move_tween:
		support_preview_move_tween = null

	support_preview_unit = null
	support_preview_returning = false
	support_preview_sprite = null
	support_preview_alpha_tween = null


# ============================================================
# SUMMON / PLACE
# ============================================================

func summon(card_data) -> bool:
	if not can_accept_card(card_data):
		return false

	return _place_card_in_lane(card_data, -1)


func place_card(
	card_data,
	_game_controller,
	requested_position: int = -1
) -> bool:
	# MatchRules always invokes the logical BACK slot. For a player Support
	# drop, requested_position carries the FRONT/BACK choice made by hover.
	if requested_position >= 0:
		var requested_slot = _get_lane_slot(side, requested_position)
		if requested_slot == null or not requested_slot.can_accept_card(card_data):
			return false
	elif not can_accept_card(card_data):
		return false

	return _place_card_in_lane(card_data, requested_position)


func _place_card_in_lane(
	card_data,
	requested_position: int = -1
) -> bool:
	var front_slot = _get_lane_slot(
		side,
		PositionType.FRONT
	)
	var back_slot = _get_lane_slot(
		side,
		PositionType.BACK
	)

	if front_slot == null or back_slot == null:
		return false

	var front_used: bool = not front_slot.is_empty()
	var back_used: bool = not back_slot.is_empty()

	# Normalize an unusual FRONT-only state before placing the next creature.
	if front_used and not back_used:
		if not front_slot._move_unit_between_slots(front_slot, back_slot):
			return false
		front_used = false
		back_used = true

	# First creature: one BASE slot only. Logical storage stays BACK.
	if not front_used and not back_used:
		return back_slot._spawn_and_assign(card_data)

	if front_used or not back_used:
		return false

	var back_is_support: bool = _card_has_support(
		back_slot.current_card_data
	)
	var new_is_support: bool = _card_has_support(card_data)

	# NORMAL already present + new SUPPORT. The player's chosen glow decides
	# which unit is FRONT and which one is BACK. AI/default keeps old behavior
	# (Support behind) by treating -1 as BACK.
	if not back_is_support and new_is_support:
		if requested_position == PositionType.FRONT:
			var front_success: bool = front_slot._spawn_and_assign(card_data)
			if front_success:
				back_slot._refresh_lane_visual_formation(true)
			return front_success

		if not _move_unit_between_slots(back_slot, front_slot):
			return false

		var back_success: bool = back_slot._spawn_and_assign(card_data)
		back_slot._refresh_lane_visual_formation(true)
		return back_success

	# SUPPORT already alone + new NORMAL: preserve the established rule.
	# Support remains BACK and the normal creature enters FRONT.
	if back_is_support and not new_is_support:
		var success: bool = front_slot._spawn_and_assign(card_data)
		if success:
			back_slot._refresh_lane_visual_formation(true)
		return success

	return false


func _spawn_and_assign(card_data) -> bool:
	if not terrain_allows(card_data):return false
	if not is_empty():
		return false

	var unit = _spawn_unit(card_data)

	if unit == null:
		return false

	current_card_data = card_data
	current_unit = unit

	_refresh_lane_visual_formation(true)

	return true


func _move_unit_between_slots(
	from_slot,
	to_slot
) -> bool:
	if from_slot == null or to_slot == null:
		return false

	if from_slot.is_empty():
		return false

	if not to_slot.is_empty():
		return false

	var unit = from_slot.current_unit
	var data = from_slot.current_card_data
	if not to_slot.terrain_allows(data):return false

	if unit == null or not is_instance_valid(unit):
		return false

	var destination_parent = to_slot.get_node_or_null(
		"SpawnPoint"
	)

	if destination_parent == null:
		destination_parent = to_slot

	# keep_global_transform mantiene il preview esattamente dov'è mentre
	# cambiamo il parent logico BACK -> FRONT.
	from_slot.commit_support_preview()
	_stop_formation_tween(unit)
	from_slot._disconnect_unit_signals(unit)
	from_slot.current_unit = null
	from_slot.current_card_data = null
	unit.reparent(
		destination_parent,
		true
	)

	to_slot.current_unit = unit
	to_slot.current_card_data = data

	to_slot._connect_unit_signals(unit)

	if unit is Node3D:
		to_slot._apply_unit_visual_layer(
			unit as Node3D
		)

	return true


func _spawn_unit(card_data):
	if card_data.summon_scene == null:
		return null

	var unit = card_data.summon_scene.instantiate()
	var spawn_point = get_node_or_null(
		"SpawnPoint"
	)

	if spawn_point != null:
		spawn_point.add_child(
			unit
		)
	else:
		add_child(
			unit
		)

	if unit is Node3D:
		var unit_3d: Node3D = unit as Node3D

		# La root dell'unità è il punto di contatto col tavolo.
		# Il suo Sprite si occupa solo dell'offset grafico.
		unit_3d.position = Vector3.ZERO

		_apply_unit_visual_layer(
			unit_3d
		)

	if "team" in unit:
		unit.team = side

	if unit.has_method("setup"):
		unit.setup(card_data)

	_connect_unit_signals(unit)

	return unit


func _apply_unit_visual_layer(
	unit
) -> void:
	if unit == null:
		return

	if not is_instance_valid(unit):
		return

	# Do NOT force FRONT above BACK. Units are real objects in the 3D board:
	# their visibility/overlap must come from camera perspective and physical
	# position, not from an artificial render-priority stack.
	var sprite_node = unit.get_node_or_null(
		"Sprite"
	)

	if sprite_node is SpriteBase3D:
		var sprite_3d: SpriteBase3D = (
			sprite_node as SpriteBase3D
		)

		sprite_3d.no_depth_test = false
		sprite_3d.render_priority = 0

	_apply_unit_lane_facing(unit)


func _apply_unit_lane_facing(unit) -> void:
	if unit == null:
		return

	if not is_instance_valid(unit):
		return

	if unit.has_method("set_lane_facing"):
		unit.set_lane_facing(_faces_left())


func _faces_left() -> bool:
	# Vista dal giocatore: le lane a sinistra guardano verso destra,
	# quelle a destra guardano verso sinistra. Vale per entrambe le squadre.
	return lane_index >= 2


func _connect_unit_signals(unit: Node) -> void:
	var callback := _on_unit_removed.bind(unit)
	if not unit.tree_exited.is_connected(callback):
		unit.tree_exited.connect(callback)
	if unit.has_signal("died") and not unit.is_connected("died", callback):
		unit.connect("died", callback)


func _disconnect_unit_signals(unit: Node) -> void:
	var callback := _on_unit_removed.bind(unit)
	if unit.tree_exited.is_connected(callback):
		unit.tree_exited.disconnect(callback)
	if unit.has_signal("died") and unit.is_connected("died", callback):
		unit.disconnect("died", callback)


func remove_unit_reference() -> void:
	current_unit = null
	current_card_data = null
	call_deferred("_refresh_lane_visual_formation", true)


func _on_unit_removed(unit: Node) -> void:
	if current_unit != unit:
		return
	clear_support_preview(true)
	_stop_formation_tween(unit)
	_disconnect_unit_signals(unit)
	if current_unit == unit:
		current_unit = null
		current_card_data = null

	# Se muore la truppa FRONT, il SUPPORT rimasto da solo torna
	# dolcemente al centro dello slot BACK.
	call_deferred("_refresh_lane_visual_formation", true)


func _get_projected_quad_centroid(points: PackedVector2Array) -> Vector2:
	if points.size() < 3:
		return Vector2.ZERO

	var twice_area: float = 0.0
	var centroid_x: float = 0.0
	var centroid_y: float = 0.0

	for i in range(points.size()):
		var current: Vector2 = points[i]
		var next: Vector2 = points[(i + 1) % points.size()]
		var cross: float = current.x * next.y - next.x * current.y
		twice_area += cross
		centroid_x += (current.x + next.x) * cross
		centroid_y += (current.y + next.y) * cross

	if absf(twice_area) < 0.00001:
		var average := Vector2.ZERO
		for point in points:
			average += point
		return average / float(points.size())

	return Vector2(
		centroid_x / (3.0 * twice_area),
		centroid_y / (3.0 * twice_area)
	)


func _get_visible_slot_local_center(
	target_position_type: int
) -> Vector3:
	var target_slot = _get_lane_slot(side, target_position_type)
	var camera := get_viewport().get_camera_3d()

	if target_slot == null or camera == null:
		return Vector3.ZERO

	var target_marker := target_slot.get_node_or_null(
		"SpawnPoint"
	) as Node3D
	var target_mesh := target_slot.get_node_or_null(
		"SlotMesh"
	) as MeshInstance3D

	if target_marker == null or target_mesh == null:
		return Vector3.ZERO

	# IMPORTANT: the unit is centered on what the player actually sees,
	# not on the lane root, the Structure, or the mathematical centre of
	# the square before perspective. We project the four top corners of the
	# visible slot and use the area centroid of that screen-space quad.
	var aabb: AABB = target_mesh.get_aabb()
	var x_min: float = aabb.position.x
	var x_max: float = aabb.position.x + aabb.size.x
	var z_min: float = aabb.position.z
	var z_max: float = aabb.position.z + aabb.size.z
	var top_y: float = aabb.position.y + aabb.size.y

	var local_corners: Array[Vector3] = [
		Vector3(x_min, top_y, z_min),
		Vector3(x_max, top_y, z_min),
		Vector3(x_max, top_y, z_max),
		Vector3(x_min, top_y, z_max)
	]
	var projected := PackedVector2Array()

	for local_corner in local_corners:
		var world_corner: Vector3 = target_mesh.to_global(local_corner)
		projected.append(camera.unproject_position(world_corner))

	var visible_center: Vector2 = _get_projected_quad_centroid(projected)
	var ray_origin: Vector3 = camera.project_ray_origin(visible_center)
	var ray_direction: Vector3 = camera.project_ray_normal(visible_center)

	if absf(ray_direction.y) < 0.00001:
		return Vector3.ZERO

	var slot_plane_y: float = target_marker.global_position.y
	var distance: float = (slot_plane_y - ray_origin.y) / ray_direction.y
	var centered_world: Vector3 = ray_origin + ray_direction * distance
	var centered_local: Vector3 = target_marker.to_local(centered_world)

	return Vector3(centered_local.x, 0.0, centered_local.z)


func _get_single_local_offset(
	target_position_type: int
) -> Vector3:
	return _get_visible_slot_local_center(target_position_type)


func _get_pair_local_offset(
	target_position_type: int
) -> Vector3:
	# FRONT and BACK already are two different board slots. Do not add
	# hand-tuned depth offsets: each unit belongs to the visual centre of
	# its own slot. This also keeps the formation symmetric in every lane.
	return _get_visible_slot_local_center(target_position_type)


func _stop_formation_tween(unit: Node) -> void:
	if not is_instance_valid(unit) or not unit.has_meta("formation_tween"):
		return
	var tween: Tween = unit.get_meta("formation_tween")
	if tween != null and tween.is_valid():
		tween.kill()
	unit.remove_meta("formation_tween")


func _set_unit_local_position(
	unit,
	target: Vector3,
	animated: bool
) -> void:
	if unit == null or not is_instance_valid(unit):
		return

	if not unit is Node3D:
		return

	var unit_3d: Node3D = unit as Node3D
	_stop_formation_tween(unit_3d)

	if not animated:
		unit_3d.position = target
		return

	var tween: Tween = unit_3d.create_tween()
	unit_3d.set_meta("formation_tween", tween)
	tween.tween_property(
		unit_3d,
		"position",
		target,
		0.20
	).set_trans(
		Tween.TRANS_QUAD
	).set_ease(
		Tween.EASE_OUT
	)


func _refresh_lane_visual_formation(
	animated: bool = true
) -> void:
	var front_slot = _get_lane_slot(
		side,
		PositionType.FRONT
	)
	var back_slot = _get_lane_slot(
		side,
		PositionType.BACK
	)

	if front_slot == null or back_slot == null:
		return

	var front_alive: bool = not front_slot.is_empty()
	var back_alive: bool = not back_slot.is_empty()

	# Each unit stays centered on its own marker, without lateral offsets.
	if front_alive and back_alive:
		_set_unit_local_position(
			front_slot.current_unit,
			_get_pair_local_offset(PositionType.FRONT),
			animated
		)

		_set_unit_local_position(
			back_slot.current_unit,
			_get_pair_local_offset(PositionType.BACK),
			animated
		)

		front_slot._apply_unit_visual_layer(
			front_slot.current_unit
		)
		back_slot._apply_unit_visual_layer(
			back_slot.current_unit
		)
		return

	# Se rimane soltanto BACK, deve tornare esattamente alla
	# posizione base dello slot. Questo copre il caso in cui muore
	# la truppa davanti e rimane l'Archer.
	if back_alive:
		_set_unit_local_position(
			back_slot.current_unit,
			back_slot._get_single_local_offset(PositionType.BACK),
			animated
		)
		back_slot._apply_unit_visual_layer(
			back_slot.current_unit
		)
		return

	# Se muore il SUPPORT dietro e rimane soltanto FRONT, la truppa
	# non deve restare avanzata. La riportiamo logicamente nel BACK
	# e poi la animiamo verso il centro originale della lane.
	if front_alive and not back_alive:
		var surviving_unit = front_slot.current_unit

		if front_slot._move_unit_between_slots(
			front_slot,
			back_slot
		):
			back_slot._set_unit_local_position(
				back_slot.current_unit,
				back_slot._get_single_local_offset(PositionType.BACK),
				animated
			)
			back_slot._apply_unit_visual_layer(
				back_slot.current_unit
			)
		elif surviving_unit != null:
			front_slot._set_unit_local_position(
				surviving_unit,
				front_slot._get_single_local_offset(PositionType.FRONT),
				animated
			)


# ============================================================
# HIGHLIGHT
# ============================================================

const PLACEMENT_GLOW_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform vec4 glow_color : source_color = vec4(0.18, 1.0, 0.48, 0.72);
uniform float hovered = 0.0;
uniform float pulse_speed = 3.2;

void fragment() {
    vec2 p = (UV - vec2(0.5)) * 2.0;
    p.y *= 1.12;
    float d = length(p);

    float center = 1.0 - smoothstep(0.10, 0.82, d);
    float outer = 1.0 - smoothstep(0.70, 1.0, d);
    float ring = smoothstep(0.48, 0.72, d) * (1.0 - smoothstep(0.72, 0.98, d));

    float pulse = 0.78 + 0.12 * sin(TIME * pulse_speed);
    pulse = mix(pulse, 1.0, hovered);

    float alpha = (center * 0.24 + outer * 0.18 + ring * 0.82);
    alpha *= glow_color.a * pulse * mix(0.92, 1.35, hovered);

    ALBEDO = glow_color.rgb;
    EMISSION = glow_color.rgb * mix(1.6, 3.4, hovered);
    ALPHA = alpha;
}
"""


func _make_glow_material(color: Color, hover_amount: float) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = PLACEMENT_GLOW_SHADER

	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("glow_color", color)
	material.set_shader_parameter("hovered", hover_amount)
	return material


func create_highlight_materials() -> void:
	# SlotMesh remains only as invisible geometry reference + collision helper.
	# The visible placement feedback is a separate soft plane, so the board is
	# completely clean until the player actually drags a valid card.
	if slot_mesh != null:
		slot_mesh.visible = false

	available_material = _make_glow_material(
		Color(0.18, 1.0, 0.48, 0.68),
		0.0
	)
	hovered_material = _make_glow_material(
		Color(0.30, 1.0, 0.62, 0.92),
		1.0
	)

	placement_glow = MeshInstance3D.new()
	placement_glow.name = "PlacementGlow"

	var glow_mesh := PlaneMesh.new()
	glow_mesh.size = Vector2(1.30, 1.16)
	placement_glow.mesh = glow_mesh
	placement_glow.position = Vector3(0.0, 0.045, 0.0)
	placement_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	placement_glow.material_override = available_material
	placement_glow.visible = false
	add_child(placement_glow)


func set_highlight_state(state: int) -> void:
	# The physical/logical slot never disappears; only its graphics do.
	if slot_mesh != null:
		slot_mesh.visible = false

	# FRONT is normally an internal logical slot. It becomes ray-pickable only
	# while it is being shown as a valid Support placement option.
	if position_type == PositionType.FRONT:
		var front_interactive: bool = state > 0
		monitoring = front_interactive
		monitorable = front_interactive
		collision_layer = 1 if front_interactive else 0
		collision_mask = 0

	if placement_glow == null:
		return

	match state:
		0:
			placement_glow.visible = false

		1:
			placement_glow.material_override = available_material
			placement_glow.visible = true

		2:
			placement_glow.material_override = hovered_material
			placement_glow.visible = true

func terrain_allows(data) -> bool:
	return data != null and (not water_only or data.can_enter_water())
