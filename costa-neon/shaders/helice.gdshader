shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Disco de hélice em rotação: véu quase transparente com rastro das pás. COLOR.r = raio/8, COLOR.g = 1 no rotor de helicóptero.
#include "common.gdshaderinc"
instance uniform float forca = 1.0;
varying flat vec2 tipo;
void vertex() { tipo = COLOR.rg; }
void fragment() {
	float r = length(UV);
	float a = atan(UV.y, UV.x);
	float ro = tipo.y;
	float g = g_time * mix(7.3, 5.1, ro);
	float n = mix(3.0, 4.0, ro);
	// rastro: as pás aparecem como leque girando devagar (efeito estroboscópico)
	float leque = pow(0.5 + 0.5 * cos(a * n + g), mix(5.0, 9.0, ro));
	float borda = smoothstep(1.0, 0.985, r) * smoothstep(0.05, 0.16, r);
	float ponta = smoothstep(0.86, 0.90, r) * smoothstep(1.0, 0.985, r) * (1.0 - ro);
	vec3 c = mix(vec3(0.035), g_sky_hor.rgb * 0.55, 0.35);
	c = mix(c, vec3(0.75, 0.56, 0.06) * mix(0.8, 0.12, g_night), ponta * 0.8);
	ALBEDO = c;
	ALPHA = borda * (0.055 + 0.17 * leque + 0.10 * ponta) * mix(1.0, 0.85, ro) * forca;
}
