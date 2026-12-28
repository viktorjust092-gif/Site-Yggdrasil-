// Poeira, brasas, vaga-lumes, neve, folhas: caixa que acompanha o jogador. tipo 0 folhas 1 vagalumes 2 neve 3 areia 4 brasas 5 chuva
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;
#include "comum.gdshaderinc"
uniform int tipo = 0; uniform vec3 cor : source_color = vec3(1.0);
varying float al; varying vec3 lit;
void vertex() {
	vec3 s = MODEL_MATRIX[3].xyz, v = tipo == 0 ? vec3(0.9, -0.7, 0.5) : tipo == 1 ? vec3(0.1, 0.12, 0.1) : tipo == 2 ? vec3(1.4, -1.5, 0.6) : tipo == 3 ? vec3(4.5, -0.15, 2.0) : tipo == 4 ? vec3(0.5, 0.9, 0.2) : vec3(1.5, -17.0, 0.6);
	float f = s.x * 7.0; vec3 p = s + v * g_t * (0.6 + 0.8 * fract(f)) + vec3(sin(g_t * 0.9 + f), 0.4 * sin(g_t * 0.7 + f * 2.0), cos(g_t * 0.8 + f)) * (tipo == 5 ? 0.0 : 0.6); vec3 b = vec3(44.0, 12.0, 44.0), o = g_jog - vec3(22.0, 0.5, 22.0); p = mod(p - o, b) + o;
	vec3 c = (VIEW_MATRIX * vec4(p, 1.0)).xyz; vec2 e = UV * 2.0 - 1.0; float t = tipo == 0 ? 0.085 : tipo == 2 ? 0.045 : tipo == 5 ? 0.02 : 0.04;
	if (tipo == 5) c.xy += vec2(e.x * 0.012 + e.y * 0.04, -e.y * 0.55); else { float g = g_t * (1.0 + fract(f * 3.0) * 2.0) + f; if (tipo == 0) e.y *= abs(sin(g * 1.3)) * 0.9 + 0.1; c.xy += mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * e * t; }
	float m = mancha(p); al = tipo == 1 || tipo == 4 ? 0.35 + 0.65 * pow(0.5 + 0.5 * sin(g_t * 1.7 + f * 5.0), 3.0) : tipo == 5 ? 0.22 : 0.45 + 0.5 * m; lit = cor * (tipo == 1 || tipo == 4 ? 3.5 : 0.5 + 0.9 * m); al *= smoothstep(22.0, 15.0, length(p.xz - g_jog.xz));
	POSITION = PROJECTION_MATRIX * vec4(c, 1.0);
}
void fragment() { vec2 e = UV * 2.0 - 1.0; float r = length(e); ALBEDO = lit; ALPHA = al * (tipo == 0 ? step(abs(e.x) * 1.7 + abs(e.y), 1.0) : tipo == 5 ? 1.0 : smoothstep(1.0, 0.1, r)); }
