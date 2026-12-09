extends Node3D

var lane_index: int = 0
var game
var label: Label3D
var marker: MeshInstance3D
var available_material: ShaderMaterial
var hovered_material: ShaderMaterial

func setup(controller, index: int) -> void:
	game = controller
	lane_index = index
	label = Label3D.new()
	label.font = PixelUI.FONT
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 24
	label.pixel_size = 0.004
	label.position.y = 0.12
	label.outline_size = 8
	add_child(label)
	marker = MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(1.55, 0.72)
	marker.mesh = mesh
	marker.position.y = 0.035
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	_create_highlight_materials()
	set_highlight_state(0)

func can_accept_player_card(data) -> bool:
	return game.rules.legal_reason(data, 0, lane_index).is_empty()

const PLACEMENT_GLOW_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform vec4 glow_color : source_color = vec4(0.18, 0.92, 1.0, 0.68);
uniform float hovered = 0.0;
uniform float pulse_speed = 3.2;

void fragment() {
    vec2 p = (UV - vec2(0.5)) * 2.0;
    p.y *= 1.45;
    float d = length(p);
    float center = 1.0 - smoothstep(0.08, 0.86, d);
    float ring = smoothstep(0.48, 0.72, d) * (1.0 - smoothstep(0.72, 0.98, d));
    float pulse = 0.78 + 0.12 * sin(TIME * pulse_speed);
    pulse = mix(pulse, 1.0, hovered);
    float alpha = (center * 0.28 + ring * 0.82) * glow_color.a;
    alpha *= pulse * mix(0.92, 1.35, hovered);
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
	available_material = _make_glow_material(Color(0.16, 0.88, 1.0, 0.62), 0.0)
	hovered_material = _make_glow_material(Color(0.34, 0.96, 1.0, 0.92), 1.0)

func set_highlight_state(state: int) -> void:
	if marker == null:
		return
	match state:
		0:
			marker.visible = false
		1:
			marker.material_override = available_material
			marker.visible = true
		2:
			marker.material_override = hovered_material
			marker.visible = true

func update_environment() -> void:
	var environment = game.rules.environments[lane_index]
	label.text = environment.data.card_name if environment != null else ""
	label.modulate = environment.data.theme_color if environment != null else Color.WHITE
	set_highlight_state(0)
