// Compartilhado: texturas em camadas, mancha de luz das nuvens (a mesma que desenha os feixes no ar) e vento.
global uniform sampler2DArray g_cor : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform sampler2DArray g_rel : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform sampler2D g_ruido : filter_linear_mipmap, repeat_enable;
global uniform vec3 g_sol;      // direcao ate o sol
global uniform vec3 g_solcor;
global uniform vec3 g_jog;      // posicao do jogador
global uniform float g_umi;
global uniform float g_t;
float mancha(vec3 p) {
	vec2 q = p.xz - g_sol.xz / max(g_sol.y, 0.2) * p.y;
	float a = texture(g_ruido, q / 46.0 + vec2(g_t * 0.004, g_t * 0.0025)).r, b = texture(g_ruido, q / 17.0 - vec2(g_t * 0.003, 0.0)).g;
	return smoothstep(0.40, 0.66, a * 0.68 + b * 0.32);
}
vec3 detalhe(vec3 p, vec3 n, float cam, float esc, out vec4 r) {
	vec3 a = abs(n); vec2 uv = a.y > a.x && a.y > a.z ? p.xz : (a.x > a.z ? p.zy : p.xy);
	r = texture(g_rel, vec3(uv * esc, cam)); float h = texture(g_cor, vec3(uv * esc, cam)).a;
	vec2 d = (r.xy * 2.0 - 1.0); vec3 t = a.y > a.x && a.y > a.z ? vec3(d.x, 0.0, d.y) : (a.x > a.z ? vec3(0.0, d.y, d.x) : vec3(d.x, d.y, 0.0));
	r.w *= 0.55 + 0.75 * h; return t;
}
