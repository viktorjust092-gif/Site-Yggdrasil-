shader_type spatial;
render_mode diffuse_lambert, specular_disabled, shadows_disabled, cull_disabled;
// Árvores de rua e quintal além dos chunks. INSTANCE_CUSTOM: x 0 copa redonda / 1 palmeira, y semente.
#include "common.gdshaderinc"
global uniform vec3 g_cam;
uniform sampler2D mask_tex : repeat_disable, filter_nearest;
uniform float r_b = 0.0;
varying flat vec2 par;
varying vec3 lp;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	bool fora = distance(o, g_cam) > r_b * (0.75 + 0.25 * INSTANCE_CUSTOM.y);
	if (!fora) {
		vec2 k = mod(floor(o.xz / 120.0 + 0.5), 32.0);
		fora = texelFetch(mask_tex, ivec2(int(k.x), int(k.y)), 0).r > 0.5;
	}
	bool palma = INSTANCE_CUSTOM.x > 0.5;
	if (fora || (palma ? UV2.x < 0.5 : UV2.x > 0.5)) { VERTEX = vec3(0.0); }
	par = INSTANCE_CUSTOM.xy;
	lp = VERTEX;
}
void fragment() {
	vec3 c = mix(vec3(0.045, 0.115, 0.028), vec3(0.115, 0.205, 0.045), clamp(lp.y / 7.0 + par.y * 0.5 - 0.3, 0.0, 1.0));
	if (par.x > 0.5) { c = vec3(0.085, 0.165, 0.045); }
	if (lp.y < (par.x > 0.5 ? 6.9 : 2.6)) { c = vec3(0.13, 0.10, 0.075); }
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * vec3(0.05, 0.06, 0.13) * g_night;
}
