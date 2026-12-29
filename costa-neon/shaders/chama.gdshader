shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Pós-combustão: núcleo azul-claro com losangos de choque que vira laranja na ponta.
#include "common.gdshaderinc"
instance uniform float forca = 1.0;
varying float t;
varying vec3 vn;
void vertex() {
	t = UV.y;
	VERTEX.z += (forca - 1.0) * t * 2.2 + sin(g_time * 90.0 + UV.y * 9.0) * 0.05 * t;
	vn = NORMAL;
}
void fragment() {
	float nv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float nuc = pow(nv, 1.6);
	float los = 0.55 + 0.45 * cos(t * 34.0);
	vec3 c = mix(vec3(0.42, 0.62, 1.6), vec3(1.7, 0.62, 0.16), smoothstep(0.05, 0.75, t));
	c += vec3(1.2, 1.1, 1.3) * los * exp(-t * 4.0);
	float k = nuc * pow(1.0 - t, 1.5) * forca;
	ALBEDO = c * k * mix(0.85, 1.25, g_night);
	ALPHA = clamp(k, 0.0, 1.0);
}
