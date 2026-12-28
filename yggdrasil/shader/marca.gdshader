// Marcas no chao: anel, circulo runico, aviso de ataque (circulo/cone/linha), rachadura. COLOR=cor, CUSTOM=(tipo,progresso,forca,angulo)
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "comum.gdshaderinc"
varying flat vec4 K; varying flat vec3 c;
void vertex() { K = INSTANCE_CUSTOM; c = COLOR.rgb; }
float ln(float x, float w) { return smoothstep(w, 0.0, abs(x)); }
void fragment() {
	vec2 e = UV * 2.0 - 1.0; float r = length(e), g = atan(e.x, e.y), m = 0.0, esc = 0.0; int t = int(K.x + 0.5); float p = K.y; if (r > 1.0 && t != 4) discard;
	float n = texture(g_ruido, UV * 0.8 + g_t * 0.05).r;
	if (t == 0) { m = ln(r - p * 0.92, 0.10) * (1.0 - p) * 1.6 + smoothstep(p, p * 0.2, r) * 0.12 * (1.0 - p); }
	else if (t == 1) { float q = g + g_t * 0.5; m = ln(r - 0.95, 0.035) + ln(r - 0.72, 0.02) + ln(r - 0.84, 0.05) * step(0.5, fract(q * 3.82)) * step(0.3, fract(q * 9.55)); vec2 z = vec2(cos(g_t * 0.3), sin(g_t * 0.3)); vec2 w = vec2(e.x * z.x - e.y * z.y, e.x * z.y + e.y * z.x); float tr = max(abs(w.x) * 0.866 + w.y * 0.5, -w.y), t2 = max(abs(w.x) * 0.866 - w.y * 0.5, w.y); m += ln(tr - 0.36, 0.02) + ln(t2 - 0.36, 0.02); m = m * 0.8 + (n * 0.35 * (1.0 - r)) ; }
	else if (t == 2) { m = ln(r - 0.97, 0.04) * 1.2 + smoothstep(0.0, 0.03, p - r) * 0.42 + 0.12; esc = 0.18; }
	else if (t == 3) { float an = step(abs(g), K.w); m = an * (smoothstep(0.0, 0.03, p - r) * 0.45 + 0.14 + ln(r - 0.97, 0.04)); esc = an * 0.18; }
	else if (t == 4) { float bx = step(abs(e.x), 1.0); m = bx * (step(UV.y, p) * 0.4 + 0.13 + ln(abs(e.x) - 0.94, 0.1)); esc = 0.15; }
	else if (t == 5) { float f = texture(g_ruido, UV * 0.55 + K.w).g; float k = ln(f - 0.5, 0.035) * smoothstep(1.0, 0.3, r); m = k * (1.0 - p) * 2.4; esc = smoothstep(1.0, 0.2, r + n * 0.4) * 0.55 * (1.0 - p); }
	else { m = (smoothstep(0.35, 0.75, n + 0.25 * sin(g * 3.0 + r * 9.0 - g_t * 2.5)) * smoothstep(1.0, 0.75, r) * 0.55 + ln(r - 0.96, 0.05) * 0.7) ; esc = 0.22 * smoothstep(1.0, 0.8, r); }
	m *= K.z; esc *= K.z; ALBEDO = c * m; ALPHA = esc;
}
