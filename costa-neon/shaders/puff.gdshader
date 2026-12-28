shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Fumaça/poeira/espuma: billboard macio em MultiMesh
#include "common.gdshaderinc"
varying vec4 vc;
varying float sd;
void vertex() {
	vc = COLOR;
	float s = length(MODEL_MATRIX[0].xyz);
	sd = INSTANCE_CUSTOM.x;
	float a = sd * 6.28;
	vec3 r = INV_VIEW_MATRIX[0].xyz * cos(a) + INV_VIEW_MATRIX[1].xyz * sin(a);
	vec3 u = -INV_VIEW_MATRIX[0].xyz * sin(a) + INV_VIEW_MATRIX[1].xyz * cos(a);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(r * s, 0.0), vec4(u * s, 0.0), INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	if (s < 0.001) { VERTEX = vec3(0.0); }
}
void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p) * 2.0;
	r += 0.16 * sin(atan(p.y, p.x) * 5.0 + sd * 20.0) * r;
	float a = clamp(1.0 - r, 0.0, 1.0);
	ALBEDO = vc.rgb * mix(1.0, 0.42, g_night) * (0.85 + 0.3 * (0.5 - UV.y));
	ALPHA = vc.a * a * (2.0 - a);
}
