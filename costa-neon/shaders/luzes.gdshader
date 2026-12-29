shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Luzes de cidade, estrada e casa isolada vistas de longe: um ponto por instância, nunca menor que o pixel. INSTANCE_CUSTOM: rgb e semente.
#include "common.gdshaderinc"
global uniform vec3 g_cam;
uniform sampler2D mask_tex : repeat_disable, filter_nearest;
varying flat vec3 cor;
varying vec2 q;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float d = distance(o, g_cam);
	// de longe sobram menos pontos, cada um ainda brilhando: a cidade cintila em vez de virar uma mancha branca
	float razante = clamp(abs(g_cam.y - o.y) / d * 4.0, 0.25, 1.0);
	float viva = clamp((clamp(3200.0 / d, 0.10, 1.0) * razante - INSTANCE_CUSTOM.w) * 12.0 + 1.0, 0.0, 1.0);
	bool fora = g_night < 0.05 || viva <= 0.0;
	if (!fora && distance(o.xz, g_cam.xz) < 1700.0) {
		vec2 k = mod(floor(o.xz / 120.0 + 0.5), 32.0);
		fora = texelFetch(mask_tex, ivec2(int(k.x), int(k.y)), 0).r > 0.5;
	}
	float px = d * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float r = max(2.6, px * 1.5);
	float k = clamp(2.6 / (px * 1.5), 0.0, 1.0);
	float pisca = 0.82 + 0.18 * sin(g_time * (1.0 + INSTANCE_CUSTOM.w * 4.0) + INSTANCE_CUSTOM.w * 90.0);
	cor = INSTANCE_CUSTOM.rgb * MODEL_MATRIX[0].x * mix(0.24, 1.0, k) * viva * pisca * exp(-d / 26000.0) * smoothstep(0.05, 0.7, g_night) * 1.5;
	q = VERTEX.xy * 2.0;
	vec4 v = VIEW_MATRIX * vec4(o, 1.0);
	v.xy += q * r;
	POSITION = fora ? vec4(2.0, 2.0, 2.0, 1.0) : PROJECTION_MATRIX * v;
}
void fragment() {
	float a = max(1.0 - dot(q, q), 0.0);
	ALBEDO = cor * a * a;
}
