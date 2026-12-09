shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec4 ink : source_color = vec4(0.08, 0.10, 0.10, 0.35);
uniform float strength = 1.0;
uniform float ripple = -1.0;
void fragment() {
    vec2 p = (floor(UV * 48.0) + 0.5) / 48.0;
    float r = length(p * 2.0 - 1.0);
    float a = r < 0.5 ? 1.0 : (r < 0.73 ? 0.52 : (r < 0.9 ? 0.18 : 0.0));
    if (ripple >= 0.0) {
        float ring = 0.30 + ripple * 0.6;
        a = step(abs(r - ring), 0.032) * (1.0-ripple);
    }
    ALBEDO = ink.rgb;
    ALPHA = ink.a * a * strength;
}
