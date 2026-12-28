shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// COLOR: r areia, g grama, b concreto, a terra/rocha
#include "common.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D sand_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D conc_n : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 wp;
varying vec3 wn;
varying vec4 wgt;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
	wgt = COLOR;
}
void fragment() {
	float m = texture(noise_tex, wp.xz * 0.017).r;
	float f = texture(noise_tex, wp.xz * 0.23).r;
	float ff = texture(noise_tex, wp.xz * 0.9 + 0.4).r;
	vec4 w = wgt;
	w.g *= 0.55 + f;
	w /= max(w.r + w.g + w.b + w.a, 0.001);
	vec3 sand = mix(vec3(0.78, 0.63, 0.42), vec3(0.90, 0.77, 0.56), m * 0.6 + ff * 0.4);
	float wet = smoothstep(0.15, -1.3, wp.y - 0.25 * sin(g_time * 0.5 + m * 6.0));
	sand *= mix(1.0, 0.52, wet);
	vec3 grass = mix(vec3(0.075, 0.17, 0.03), vec3(0.22, 0.33, 0.07), f * 0.55 + ff * 0.45);
	grass = mix(grass, vec3(0.34, 0.33, 0.12), smoothstep(0.55, 0.75, m) * 0.45);
	// placas de concreto 1.5 m com juntas
	vec2 tp = wn.y > 0.5 ? wp.xz : vec2(wp.x + wp.z, wp.y * 4.0);
	vec2 tf = abs(fract(tp / 1.5) - 0.5);
	float jw = fwidth(tp.x) / 1.5;
	float joint = smoothstep(0.485 - jw, 0.495, max(tf.x, tf.y)) * clamp(1.0 - jw * 5.0, 0.0, 1.0);
	float tile = hash2(floor(tp / 1.5));
	vec3 conc = mix(vec3(0.40, 0.385, 0.37), vec3(0.53, 0.51, 0.48), tile * 0.4 + ff * 0.35 + m * 0.25);
	conc *= 1.0 - joint * 0.45;
	conc *= 1.0 - smoothstep(0.62, 0.8, m) * 0.28 * g_wet;
	vec3 rock = mix(vec3(0.20, 0.155, 0.11), vec3(0.36, 0.29, 0.22), f * 0.6 + ff * 0.4);
	ALBEDO = sand * w.r + grass * w.g + conc * w.b + rock * w.a;
	vec3 ns = texture(sand_n, wp.xz * 0.16).rgb;
	vec3 nc = texture(conc_n, wp.xz * 0.5).rgb;
	NORMAL_MAP = mix(nc, ns, clamp(w.r + w.g, 0.0, 1.0));
	NORMAL_MAP_DEPTH = 0.8 * w.r + 0.9 * w.g + 0.45 * w.b + 1.0 * w.a;
	ROUGHNESS = mix(0.92, 0.35, wet * w.r) - w.b * 0.15 * g_wet;
	SPECULAR = 0.25;
	// vaga-lumes de luz fraca à noite: leve realce azul para não ficar preto
	EMISSION = ALBEDO * vec3(0.05, 0.06, 0.13) * g_night;
}
