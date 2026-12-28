// Globais leves: vento/tempo e as nuvens que fazem a mancha de luz no chao.
global uniform sampler2D g_ruido : filter_linear_mipmap, repeat_enable;
global uniform vec3 g_sol;      // direcao ate o sol
global uniform vec3 g_solcor;
global uniform vec3 g_jog;      // foco da camera
global uniform float g_t;
float mancha(vec3 p) {
	vec2 q = p.xz - g_sol.xz / max(g_sol.y, 0.2) * p.y;
	float a = textureLod(g_ruido, q / 46.0 + vec2(g_t * 0.004, g_t * 0.0025), 0.0).r, b = textureLod(g_ruido, q / 17.0 - vec2(g_t * 0.003, 0.0), 0.0).g;
	return smoothstep(0.40, 0.66, a * 0.68 + b * 0.32);
}
