shader_type spatial;
render_mode cull_disabled, depth_draw_never;
#include "comum.gdshaderinc"
uniform sampler2D reflexo : source_color, filter_linear, repeat_disable; uniform float refl = 1.0; uniform vec3 ceu : source_color; uniform vec3 cor; uniform float lava = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 a = texture(g_ruido, wp.xz * 0.085 + vec2(g_t * 0.011, g_t * 0.006)).rg, b = texture(g_ruido, wp.xz * 0.21 - vec2(g_t * 0.013, 0.0)).ba; vec2 o = a + b - 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(o.x * 0.45, 1.0, o.y * 0.45, 0.0)).xyz); float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5), m = mancha(wp);
	vec3 rf = mix(ceu, texture(reflexo, clamp(vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + o * 0.035, vec2(0.002), vec2(0.998))).rgb, refl);
	float q = smoothstep(0.42, 0.60, a.x * 0.6 + b.x * 0.4); vec3 lv = mix(vec3(1.0, 0.22, 0.02) * 2.6, vec3(0.05, 0.015, 0.012), q);
	ALBEDO = mix(cor * mix(0.5, 1.4, m), vec3(0.03), lava); EMISSION = mix(rf * (0.28 + 0.8 * fr) + g_solcor * smoothstep(0.62, 0.90, a.y * b.y * 2.0) * 0.18 * m, lv, lava);
	ROUGHNESS = mix(0.08, 0.8, lava); SPECULAR = 0.6; ALPHA = mix(0.86, 1.0, lava);
}
