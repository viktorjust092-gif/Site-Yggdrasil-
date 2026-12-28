// Ar: feixes de luz por ray marching contra a mancha de nuvens, neblina de chao e escuridao nas bordas.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "comum.gdshaderinc"
// sem textura de profundidade: no renderizador Compatibility ela quebra a leitura de tela do filme.gdshader
uniform vec3 nevoa : source_color; uniform float feixe = 1.0; uniform int passos = 14; uniform float raio = 30.0; uniform float dens = 1.0; uniform float titulo = 0.0;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 0.5, 1.0); vec3 dir = (INV_VIEW_MATRIX * vec4(normalize(v.xyz / v.w), 0.0)).xyz, o = CAMERA_POSITION_WORLD; float L = dir.y < -0.01 ? min(160.0, (0.3 - o.y) / dir.y) : 160.0;
	float t0 = dir.y < -0.02 ? max(0.0, (9.0 - o.y) / dir.y) : 0.0; t0 = min(t0, L); vec3 f = o + dir * L;
	float dz = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))), ps = (min(L, 90.0) - t0) / float(passos), lz = 0.0;
	for (int i = 0; i < passos; i++) { vec3 p = o + dir * (t0 + ps * (float(i) + dz)); float h = clamp(1.0 - p.y / 11.0, 0.0, 1.0); lz += mancha(p) * h * (0.65 + 0.7 * texture(g_ruido, p.xz / 23.0 + vec2(g_t * 0.012, p.y * 0.05)).b); }
	lz *= ps * 0.030 * feixe; lz = pow(lz, 1.35); if (titulo > 0.5) lz = min(lz * 0.09, 0.30);
	float dj = length(f.xz - g_jog.xz), bd = smoothstep(raio * 0.55, raio * 1.35, dj), fum = texture(g_ruido, f.xz / 38.0 + g_t * 0.006).r;
	float bx = clamp(1.0 - f.y / 2.6, 0.0, 1.0) * smoothstep(0.38, 0.80, fum) * 0.42 * dens; float a = clamp(max(bd * (0.86 + 0.14 * titulo), bx), 0.0, 1.0);
	if (titulo > 0.5) a = bx * 0.5 * step(dir.y, -0.01);
	vec3 nc = nevoa * mix(1.0, 0.45, bd * (1.0 - titulo)); ALBEDO = nc * a + g_solcor * lz; ALPHA = a;
}
