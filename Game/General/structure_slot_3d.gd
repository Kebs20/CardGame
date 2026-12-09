class_name StructureSlot3D
extends Area3D

var lane_index: int = 0
var side: int = 0

var current_card_data = null
var current_structure = null
var water_blocked: bool = false

@onready var slot_mesh: MeshInstance3D = $SlotMesh

var normal_material: Material
var available_material: ShaderMaterial
var hovered_material: ShaderMaterial
var placement_glow: MeshInstance3D = null

func _ready() -> void:
	_create_highlight_materials()
	set_highlight_state(0)

func configure(new_lane_index: int, new_side: int) -> void:
	lane_index = new_lane_index
	side = new_side


func block_for_water() -> void:
	water_blocked = true
	if slot_mesh != null:
		slot_mesh.visible = false
	if placement_glow != null:
		placement_glow.visible = false
	monitoring = false
	monitorable = false
	collision_layer = 0
	collision_mask = 0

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

func _create_highlight_materials() -> void:
	if slot_mesh != null:
		slot_mesh.visible = false

	available_material = _make_glow_material(Color(0.15, 0.90, 1.0, 0.64), 0.0)
	hovered_material = _make_glow_material(Color(0.30, 0.95, 1.0, 0.92), 1.0)

	placement_glow = MeshInstance3D.new()
	placement_glow.name = "PlacementGlow"
	var glow_mesh := PlaneMesh.new()
	glow_mesh.size = Vector2(1.28, 1.14)
	placement_glow.mesh = glow_mesh
	placement_glow.position = Vector3(0.0, 0.045, 0.0)
	placement_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	placement_glow.material_override = available_material
	placement_glow.visible = false
	add_child(placement_glow)

func set_highlight_state(state: int) -> void:
	if slot_mesh != null:
		slot_mesh.visible = false
	if placement_glow == null or water_blocked:
		if placement_glow != null:
			placement_glow.visible = false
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

func is_empty() -> bool:
	if current_structure == null:
		return true
	if not is_instance_valid(current_structure) or current_structure.dead:
		current_structure = null
		current_card_data = null
		return true
	return false

func can_accept_player_card(card_data = null) -> bool:
	if card_data == null:
		return false
	return (
		not water_blocked
		and side == 0
		and is_empty()
		and card_data.card_type == CardData.CardType.STRUCTURE
	)

func place_card(card_data, controller = null) -> bool:
	if water_blocked:
		return false
	if not is_empty():
		return false
	if card_data == null:
		return false
	if card_data.card_type != CardData.CardType.STRUCTURE:
		return false
	if card_data.summon_scene == null:
		return false

	var second = null
	if card_data.card_id == &"castle":
		second = castle_partner()
		if second == null or second.water_blocked or not second.is_empty():return false
	var structure = card_data.summon_scene.instantiate()
	$SpawnPoint.add_child(structure)

	if structure is Node3D:
		var structure_3d: Node3D = structure as Node3D

		# La root della struttura è il centro fisico dello slot.
		# Gli offset grafici restano nella scena della struttura.
		structure_3d.position = Vector3.ZERO

	current_card_data = card_data
	current_structure = structure

	if structure.has_method("setup"):
		structure.setup(card_data, side, lane_index, controller)

	if second != null:
		second.current_structure = structure
		second.current_card_data = card_data
		structure.occupied_lanes = [lane_index,second.lane_index]
		structure.global_position = ($SpawnPoint.global_position+second.get_node("SpawnPoint").global_position)*.5
		structure.tree_exited.connect(second._on_structure_removed.bind(structure))
	structure.tree_exited.connect(_on_structure_removed.bind(structure))
	return true

func _on_structure_removed(structure: Node) -> void:
	if current_structure == structure:
		current_structure = null
		current_card_data = null

func castle_partner():
	var other := lane_index+1 if lane_index<3 else lane_index-1
	# Both structure slots belong to the BattleLane node.
	var parent_lane = get_parent().get_parent()
	var lanes_root = parent_lane.get_parent()
	for candidate in lanes_root.get_children():
		if candidate is BattleLane3D and candidate.lane_index==other:
			return candidate.player_structure_slot if side==0 else candidate.enemy_structure_slot
	return null

