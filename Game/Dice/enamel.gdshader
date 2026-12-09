shader_type spatial;
render_mode unshaded, cull_back;

uniform vec4 base_color : source_color = vec4(0.40, 0.08, 0.06, 1.0);
uniform bool brass = false;
uniform float impact : hint_range(0.0, 1.0) = 0.0;
uniform float player_glow=0.;
varying vec3 world_normal;
varying vec3 local_point;

void vertex() {
    world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
    local_point = VERTEX;
}

void fragment() {
    vec3 n = normalize(world_normal);
    float lit = clamp(dot(n, normalize(vec3(-0.45, 0.85, 0.65))) * 0.5 + 0.5, 0.0, 1.0);
    float steps = floor(lit * 4.0) / 4.0;
    vec3 color = base_color.rgb * (0.42 + steps * 0.72);
    if (brass) {
        color = mix(vec3(0.19, 0.12, 0.09), base_color.rgb, 0.3 + steps * 0.7);
        color += vec3(0.15, 0.11, 0.04) * step(0.87, lit);
    } else {
        // Small fixed pixel flecks, not animated noise or a realistic material.
        vec3 cell = floor(local_point * 48.0);
        float fleck = fract(sin(dot(cell, vec3(12.9898, 78.233, 31.17))) * 43758.5453);
        color += vec3(0.028, 0.020, 0.012) * step(0.95, fleck);
        color += base_color.rgb * 0.16 * step(0.88, lit);
    }
    ALBEDO = color + vec3(0.14, 0.10, 0.035) * impact + vec3(.32,.25,.11)*player_glow;
    EMISSION=vec3(.40,.29,.11)*player_glow*.45;
}
