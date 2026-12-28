// Luz propria do jogo: sol com sombra, contraluz, ambiente e 5 pontos de luz em uma so passada.
// Nao usa as luzes do motor: elas obrigam o driver a compilar varias versoes de cada shader e a desenhar tudo de novo.
#include "base.gdshaderinc"
#include "sombra.gdshaderinc"
global uniform sampler2DArray g_cor : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform sampler2DArray g_rel : filter_linear_mipmap, repeat_enable;
global uniform sampler2D g_sombra : filter_nearest, repeat_disable;
global uniform float g_umi;
global uniform vec4 g_luz;      // cor do sol, a = lado do mapa de sombra em texels (0 desliga)
global uniform vec3 g_amb;
global uniform vec4 g_fog;      // cor, a = densidade
global uniform vec4 g_l0; global uniform vec4 g_l1; global uniform vec4 g_l2; global uniform vec4 g_l3; global uniform vec4 g_l4;
global uniform vec3 g_c0; global uniform vec3 g_c1; global uniform vec3 g_c2; global uniform vec3 g_c3; global uniform vec3 g_c4;
float prof(vec2 u) { vec2 c = textureLod(g_sombra, u, 0.0).rg; return c.r + c.g / 255.0; }
// folga em metros
float sombra1(vec3 p, float folga) {
	if (g_luz.a < 1.0) return 1.0; vec3 s = no_sol(p); vec2 b = abs(s.xy - 0.5); if (max(b.x, b.y) > 0.495) return 1.0;
	return prof(s.xy) < s.z - folga * length(g_sz.xyz) ? 0.0 : 1.0;
}
// 4 leituras com peso bilinear: borda macia sem serrilhado
float sombra4(vec3 p, float folga) {
	if (g_luz.a < 1.0) return 1.0; vec3 s = no_sol(p); vec2 b = abs(s.xy - 0.5); if (max(b.x, b.y) > 0.49) return 1.0;
	vec2 t = s.xy * g_luz.a - 0.5, f = fract(t); vec2 o = (floor(t) + 0.5) / g_luz.a; float e = 1.0 / g_luz.a, z = s.z - folga * length(g_sz.xyz);
	vec4 q = vec4(prof(o), prof(o + vec2(e, 0.0)), prof(o + vec2(0.0, e)), prof(o + vec2(e, e))); q = step(vec4(z), q);
	f = f * f * (3.0 - 2.0 * f); return mix(mix(q.x, q.y, f.x), mix(q.z, q.w, f.x), f.y);
}
vec3 ponto(vec4 l, vec3 c, vec3 p, vec3 n) {
	vec3 d = l.xyz - p; float d2 = dot(d, d), k = max(1.0 - d2 / (l.w * l.w), 0.0); float i = inversesqrt(max(d2, 0.04)); return c * (k * k * i * max(dot(n, d) * i, 0.0));
}
vec3 pontos(vec3 p, vec3 n) { return ponto(g_l0, g_c0, p, n) + ponto(g_l1, g_c1, p, n) + ponto(g_l2, g_c2, p, n) + ponto(g_l3, g_c3, p, n) + ponto(g_l4, g_c4, p, n); }
vec3 ilumina(vec3 a, vec3 n, vec3 v, float rug, float esp, float met, float som, vec3 pt) {
	const vec3 CD = vec3(0.095, 0.605, 0.790); const vec3 CC = vec3(0.341, 0.396, 0.55);
	float nl = max(dot(n, g_sol), 0.0) * som, nc = max(dot(n, CD), 0.0); vec3 f0 = mix(vec3(0.08 * esp), a, met);
	// GGX com Fresnel: e o que faz o chao brilhar contra o sol
	vec3 h = normalize(v + g_sol); float al = max(rug * rug, 0.02), a2 = al * al, nh = max(dot(n, h), 0.0), nv = max(dot(n, v), 0.02), q = nh * nh * (a2 - 1.0) + 1.0, f = 1.0 - max(dot(v, h), 0.0); f *= f * f * f * f;
	float br = a2 / (q * q) * 0.4 / mix(2.0 * nl * nv + 0.02, nl + nv, al);
	vec3 es = g_luz.rgb * (f0 + (1.0 - f0) * f) * min(nl * br, 8.0) + f0 * 0.5 * (g_amb + CC * nc + pt);
	return a * (1.0 - met * 0.85) * (g_amb + g_luz.rgb * nl + CC * nc + pt) + es;
}
vec3 neblina(vec3 c, vec3 p, vec3 o) { return g_fog.a > 0.0 ? mix(g_fog.rgb, c, exp(-distance(p, o) * g_fog.a)) : c; }
vec3 detalhe(vec3 p, vec3 n, float cam, float esc, out vec4 r) {
	vec3 a = abs(n); vec2 uv = a.y > a.x && a.y > a.z ? p.xz : (a.x > a.z ? p.zy : p.xy);
	r = texture(g_rel, vec3(uv * esc, cam));
	vec2 d = (r.xy * 2.0 - 1.0); vec3 t = a.y > a.x && a.y > a.z ? vec3(d.x, 0.0, d.y) : (a.x > a.z ? vec3(0.0, d.y, d.x) : vec3(d.x, d.y, 0.0));
	r.w *= 0.55 + 0.75 * texture(g_cor, vec3(uv * esc, cam)).a; return t;
}
