class_name BattleLane3D
extends Node3D


const STRUCTURE_SLOT_SCENE = preload(
	"res://Game/General/structure_slot_3d.tscn"
)


@export_range(0, 3, 1)
var lane_index: int = 0


@onready var player_front_slot = $PlayerFront
@onready var player_back_slot = $PlayerBack

@onready var enemy_front_slot = $EnemyFront
@onready var enemy_back_slot = $EnemyBack

@onready var player_structure_point = (
	get_node_or_null(
		"PlayerStructurePoint"
	)
)

@onready var enemy_structure_point = (
	get_node_or_null(
		"EnemyStructurePoint"
	)
)


var player_structure_slot = null
var enemy_structure_slot = null


func _ready() -> void:
	_resolve_lane_index_from_name()

	# FRONT è interno: non è cliccabile e non mostra lo slot.
	player_front_slot.configure(
		lane_index,
		LaneSlot3D.Side.PLAYER,
		LaneSlot3D.PositionType.FRONT,
		false
	)

	# BACK è l'unico punto di drop visibile/cliccabile.
	player_back_slot.configure(
		lane_index,
		LaneSlot3D.Side.PLAYER,
		LaneSlot3D.PositionType.BACK,
		true
	)


	_make_front_slot_internal(player_front_slot)

	enemy_front_slot.configure(
		lane_index,
		LaneSlot3D.Side.ENEMY,
		LaneSlot3D.PositionType.FRONT,
		false
	)

	enemy_back_slot.configure(
		lane_index,
		LaneSlot3D.Side.ENEMY,
		LaneSlot3D.PositionType.BACK,
		true
	)


	_make_front_slot_internal(enemy_front_slot)

	_disable_old_slot("PlayerMid")
	_disable_old_slot("EnemyMid")

	_create_structure_slots()


func _make_front_slot_internal(slot) -> void:
	if slot == null:
		return

	# NON nascondiamo tutto il nodo, altrimenti anche la truppa
	# spostata nel FRONT diventerebbe invisibile.
	var mesh = slot.get_node_or_null("SlotMesh")

	if mesh != null:
		mesh.visible = false

	if slot is Area3D:
		slot.monitoring = false
		slot.monitorable = false
		slot.collision_layer = 0
		slot.collision_mask = 0


# Lane1 -> 0
# Lane2 -> 1
# Lane3 -> 2
# Lane4 -> 3
func _resolve_lane_index_from_name() -> void:
	var lane_name: String = str(name)

	if not lane_name.begins_with("Lane"):
		return

	var number_text: String = lane_name.trim_prefix("Lane")

	if not number_text.is_valid_int():
		return

	lane_index = clamp(
		int(number_text) - 1,
		0,
		3
	)


func _create_structure_slots() -> void:
	if player_structure_point == null:
		player_structure_point = Marker3D.new()
		player_structure_point.name = "PlayerStructurePoint"
		player_structure_point.position = Vector3(
			0,
			0,
			2.35
		)
		add_child(
			player_structure_point
		)

	if enemy_structure_point == null:
		enemy_structure_point = Marker3D.new()
		enemy_structure_point.name = "EnemyStructurePoint"
		enemy_structure_point.position = Vector3(
			0,
			0,
			-2.35
		)
		add_child(
			enemy_structure_point
		)


	player_structure_slot = (
		STRUCTURE_SLOT_SCENE.instantiate()
	)

	player_structure_point.add_child(
		player_structure_slot
	)

	player_structure_slot.position = Vector3.ZERO

	player_structure_slot.configure(
		lane_index,
		0
	)

	enemy_structure_slot = (
		STRUCTURE_SLOT_SCENE.instantiate()
	)

	enemy_structure_point.add_child(
		enemy_structure_slot
	)

	enemy_structure_slot.position = Vector3.ZERO

	enemy_structure_slot.configure(
		lane_index,
		1
	)


func _disable_old_slot(
	node_name: String
) -> void:
	var slot = get_node_or_null(
		node_name
	)

	if slot == null:
		return

	slot.visible = false

	if slot is Area3D:
		slot.monitoring = false
		slot.monitorable = false
		slot.collision_layer = 0
		slot.collision_mask = 0
