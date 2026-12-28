shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Halo/poça de luz radial aditiva. mode 0 = deitado no chão, 1 = billboard.
global uniform float g_night;
global uniform float g_beams;
uniform int mode = 0;
uniform bool use_mm_color = false;
uniform bool night_only = true;
uniform bool swap_near = false; // perto da câmera uma luz de verdade assume o lugar da poça
uniform float far_fade = 260.0;
instance uniform vec4 glow_color : source_color = vec4(1.0, 0.7, 0.35, 1.0);
varying vec4 vc;
void vertex() {
	vc = glow_color * (use_mm_color ? COLOR : vec4(1.0));
	vec3 o = MODEL_MATRIX[3].xyz;
	float d = length(o - CAMERA_POSITION_WORLD);
	vc *= 1.0 - smoothstep(far_fade * 0.6, far_fade, d);
	if (night_only) { vc *= smoothstep(0.2, 0.75, g_night); }
	if (swap_near) { vc *= mix(1.0, 0.30 + 0.70 * smoothstep(20.0, 40.0, d), g_beams); }
	if (mode == 1) {
		float s = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
		vc *= g_beams;
	}
	if (vc.r + vc.g + vc.b < 0.004) { VERTEX = vec3(0.0); }
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = max(1.0 - r, 0.0);
	// núcleo intenso (passa do branco e floresce) + véu largo
	float g = mode == 1 ? a * a * (0.55 + 2.2 * exp(-r * 11.0)) : a * a;
	ALBEDO = vc.rgb * g * vc.a;
}
