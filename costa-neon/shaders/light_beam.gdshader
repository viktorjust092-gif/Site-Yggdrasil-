shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Feixe de luz falso e reutilizável (sol, postes, faróis, marcadores, disco voador).
// UV.y: 0 = origem da luz, 1 = ponta. Fade por ângulo de visão, comprimento, proximidade da câmera e distância.
global uniform float g_beams;
global uniform float g_time;
global uniform float g_night;
instance uniform vec4 beam_color : source_color = vec4(1.0, 0.8, 0.5, 1.0);
instance uniform float strength = 1.0;
instance uniform float night_only = 0.0;
uniform float edge_power = 1.8;
uniform float length_power = 1.4;
uniform float near_fade = 5.0;
uniform float far_fade = 420.0;
uniform float pulse = 0.0;
uniform bool use_mm_color = false;
varying vec4 vc;
varying float cam_fade;
void vertex() {
	vc = use_mm_color ? COLOR : vec4(1.0);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = length(w - CAMERA_POSITION_WORLD);
	cam_fade = smoothstep(near_fade * 0.25, near_fade, d) * (1.0 - smoothstep(far_fade * 0.6, far_fade, d));
	cam_fade *= g_beams * strength * mix(1.0, smoothstep(0.25, 0.8, g_night), night_only);
	if (cam_fade <= 0.002) {
		VERTEX = vec3(0.0); // colapsa: nenhum fragmento gerado
	}
}
void fragment() {
	vec3 n = normalize(NORMAL);
	float fr = pow(abs(dot(n, normalize(VIEW))), edge_power);
	float l = pow(1.0 - UV.y, length_power) * smoothstep(0.0, 0.03, UV.y);
	float p = 1.0 - pulse * (0.5 + 0.5 * sin(UV.y * 22.0 - g_time * 5.0)) * 0.5;
	ALBEDO = beam_color.rgb * vc.rgb * fr * l * p * cam_fade * beam_color.a * vc.a;
}
