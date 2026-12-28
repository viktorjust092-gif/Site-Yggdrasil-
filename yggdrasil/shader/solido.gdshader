// Cenario: arvores, ruinas, pedras. COLOR=cor(a=brilho) UV=(metal,rugosidade) UV2=(vento/tinta,camada)
shader_type spatial;
render_mode cull_disabled;
#include "comum.gdshaderinc"
varying vec3 op; varying vec3 on; varying vec3 wp; varying vec3 tin; varying flat vec2 k;
uniform vec4 cor_unica = vec4(0.0);
void vertex() {
	float e = length(MODEL_MATRIX[1].xyz); op = VERTEX * e; on = NORMAL; k = UV2; tin = INSTANCE_CUSTOM.rgb;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (UV2.x > 0.01) { float f = g_t * 1.7 + wp.x * 0.35 + wp.z * 0.28; vec3 w = vec3(sin(f), 0.35 * sin(f * 1.9 + VERTEX.x * 3.0), cos(f * 0.8)) * 0.09 * UV2.x; w += vec3(sin(f * 4.3 + VERTEX.y * 9.0), cos(f * 5.1 + VERTEX.x * 9.0), 0.0) * 0.022; VERTEX += w * clamp(VERTEX.y * 0.35, 0.0, 1.6); }
}
void fragment() {
	// abre um recorte pontilhado quando algo fica entre a camera e o jogador
	vec4 pj = VIEW_MATRIX * vec4(g_jog + vec3(0.0, 1.0, 0.0), 1.0); vec2 d2 = VERTEX.xy / -VERTEX.z - pj.xy / -pj.z;
	float cob = (1.0 - smoothstep(0.07, 0.17, length(d2 * vec2(1.0, 0.85)))) * smoothstep(0.8, 2.6, VERTEX.z - pj.z);
	float dz = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))); if (cob * 0.86 > dz) discard;
	vec4 r; vec3 t = detalhe(op, on, k.y, k.y < 5.0 ? 0.32 : 0.62, r);
	vec3 a = COLOR.rgb; if (k.x > 0.01) { a = tin * (0.55 + 0.9 * COLOR.r); r = vec4(0.5, 0.5, 0.75, 1.0); t = vec3(0.0); }
	float m = mancha(wp); float topo = smoothstep(0.55, 0.95, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	ALBEDO = a * r.w * mix(0.62, 1.35, m) * (1.0 - 0.25 * g_umi * topo);
	vec3 n = NORMAL; if (k.x > 0.01 && !FRONT_FACING) n = -n;
	NORMAL = normalize(n + (VIEW_MATRIX * MODEL_MATRIX * vec4(t, 0.0)).xyz * 0.9 / max(0.001, length(MODEL_MATRIX[1].xyz)));
	METALLIC = UV.x; ROUGHNESS = clamp(UV.y * (0.5 + 0.6 * r.z) - 0.25 * g_umi * topo, 0.12, 1.0); SPECULAR = 0.4;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = COLOR.rgb * COLOR.a * 2.6 * (0.85 + 0.15 * sin(g_t * 7.0 + wp.x * 3.0)) + g_solcor * fr * 0.10 * m * (k.x > 0.01 ? 2.2 : 1.0);
	if (k.x > 0.01) EMISSION += a * g_solcor * 0.16 * m;
}
