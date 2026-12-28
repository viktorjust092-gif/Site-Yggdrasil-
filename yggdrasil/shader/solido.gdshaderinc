// Cenario. COLOR=cor(a=brilho) UV=(metal,rugosidade) UV2=(vento/tinta,camada). GRANDE: recorta quando cobre o jogador e tem textura.
#include "comum.gdshaderinc"
varying vec3 op; varying vec3 on; varying vec3 wp; varying vec3 wn; varying vec3 tin; varying float mc; varying float so; varying flat vec2 k;
void vertex() {
	float e = length(MODEL_MATRIX[1].xyz); op = VERTEX * e; on = NORMAL; k = UV2; tin = INSTANCE_CUSTOM.rgb;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL / e;
	if (UV2.x > 0.01) { float f = g_t * 1.7 + wp.x * 0.35 + wp.z * 0.28; vec3 w = vec3(sin(f), 0.35 * sin(f * 1.9 + VERTEX.x * 3.0), cos(f * 0.8)) * 0.09 * UV2.x; w += vec3(sin(f * 4.3 + VERTEX.y * 9.0), cos(f * 5.1 + VERTEX.x * 9.0), 0.0) * 0.022; VERTEX += w * clamp(VERTEX.y * 0.35, 0.0, 1.6); }
	mc = mancha(wp); so = 1.0;
#ifndef GRANDE
	so = sombra1(MODEL_MATRIX[3].xyz + vec3(0.0, 0.25, 0.0), 0.5);
#endif
}
void fragment() {
	vec3 a = COLOR.rgb, n = normalize(wn); vec4 r = vec4(0.5, 0.5, 0.75, 1.0); bool pl = k.x > 0.01;
	if (pl) a = tin * (0.55 + 0.9 * COLOR.r); else if (!FRONT_FACING) n = -n;
	float s = so;
#ifdef GRANDE
	vec4 pj = VIEW_MATRIX * vec4(g_jog + vec3(0.0, 1.0, 0.0), 1.0); vec2 d2 = VERTEX.xy / -VERTEX.z - pj.xy / -pj.z;
	float cob = (1.0 - smoothstep(0.07, 0.17, length(d2 * vec2(1.0, 0.85)))) * smoothstep(0.8, 2.6, VERTEX.z - pj.z);
	if (cob > 0.0 && cob * 0.86 > fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) discard;
	if (!pl) { vec3 t = detalhe(op, on, k.y, k.y < 5.0 ? 0.32 : 0.62, r); n = normalize(n + mat3(MODEL_MATRIX) * t * 0.9 / max(0.001, length(MODEL_MATRIX[1].xyz))); }
	s = sombra1(wp + n * 0.15, 0.30);
#endif
	float topo = smoothstep(0.55, 0.95, n.y); a *= r.w * mix(0.62, 1.35, mc) * (1.0 - 0.25 * g_umi * topo);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float fr = 1.0 - clamp(dot(n, v), 0.0, 1.0); fr *= fr * fr;
	vec3 c = ilumina(a, n, v, clamp(UV.y * (0.5 + 0.6 * r.z) - 0.25 * g_umi * topo, 0.12, 1.0), 0.4, UV.x, s, pontos(wp, n));
	c += COLOR.rgb * COLOR.a * 2.6 * (0.85 + 0.15 * sin(g_t * 7.0 + wp.x * 3.0)) + g_solcor * fr * 0.10 * mc * (pl ? 2.2 : 1.0); if (pl) c += a * g_solcor * 0.16 * mc;
	ALBEDO = neblina(c, wp, CAMERA_POSITION_WORLD);
}
