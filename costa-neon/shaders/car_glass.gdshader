shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Para-brisa de conversíveis e bolhas de moto: transparente de frente, espelhado de lado. Só na malha de perto.
#include "common.gdshaderinc"
// mesma ordem de car.gdshader: a instância compartilha os parâmetros
instance uniform vec4 paint : source_color = vec4(0.8, 0.1, 0.2, 1.0);
instance uniform vec4 paint2 : source_color = vec4(0.9, 0.9, 0.9, 1.0);
instance uniform vec4 state = vec4(0.0);
instance uniform vec4 fx = vec4(0.0);
instance uniform vec4 whl = vec4(0.0);
instance uniform vec4 tilt = vec4(0.0);
varying vec3 wp;
varying vec3 wn;
void vertex() {
	VERTEX.y += 0.0 * (paint.r + paint2.r + state.x + fx.x + whl.x + tilt.x);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	n *= dot(n, v) < 0.0 ? -1.0 : 1.0;
	float nv = dot(n, v);
	vec3 r = reflect(-v, n);
	vec3 sk = mix(g_sky_hor.rgb * 0.4, sky_grad(vec3(r.x, max(r.y, 0.0), r.z)), smoothstep(-0.25, 0.15, r.y));
	float s = max(dot(r, g_sun_dir), 0.0);
	float fr = 0.08 + 0.85 * pow(1.0 - nv, 3.5);
	ALBEDO = mix(vec3(0.02, 0.05, 0.05), sk, clamp(fr * 2.2, 0.0, 1.0)) + g_sun_col.rgb * pow(s, 420.0) * 1.6 * (1.0 - g_night);
	ALPHA = clamp(0.16 + fr + pow(s, 420.0), 0.0, 0.95);
}
