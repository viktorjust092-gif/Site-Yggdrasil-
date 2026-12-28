shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Props em MultiMesh: COLOR.rgb = cor, COLOR.a = material (det_id); UV2.x = emissão noturna; UV2.y = luz de semáforo
global uniform float g_night;
global uniform float g_signal;
#include "detail.gdshaderinc"
uniform bool detailed = true;
varying flat vec4 cu;
varying vec2 e;
varying vec3 op;
varying vec3 on;
varying flat vec3 ax;
varying flat vec3 ay;
varying flat vec3 az;
void vertex() {
	cu = INSTANCE_CUSTOM;
	e = UV2;
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	op = VERTEX * s;
	on = NORMAL;
	mat4 mv = MODELVIEW_MATRIX;
	ax = normalize(mv[0].xyz);
	ay = normalize(mv[1].xyz);
	az = normalize(mv[2].xyz);
}
void fragment() {
	vec3 c = COLOR.rgb;
	int id = det_id(COLOR.a);
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	if (detailed && id >= 0) {
		vec2 uv;
		vec3 t;
		vec3 b;
		det_axis(op, on, uv, t, b);
		float l = float(id);
		uv *= DET_S[id];
		c *= mix(1.0, det_tone(uv, l), 0.85);
		vec3 n = det_bend(normalize(on), t, b, det_xy(uv, l), DET_B[id]);
		NORMAL = normalize(ax * n.x + ay * n.y + az * n.z) * (FRONT_FACING ? 1.0 : -1.0);
		ROUGHNESS = 0.8;
	}
	ALBEDO = c;
	vec3 em = e.x > 3.5 ? c * e.x * 0.28 : c * e.x * mix(0.15, 2.4, g_night);
	int sg = int(e.y + 0.5);
	if (sg > 0) {
		// g_signal 0..1; cu.x = eixo (0 = N/S, 1 = L/O)
		float ph = fract(g_signal + cu.x * 0.5);
		int lit = ph < 0.42 ? 3 : (ph < 0.5 ? 2 : 1);
		em = sg == lit ? c * 2.4 : c * 0.05;
	}
	EMISSION = em + c * vec3(0.045, 0.045, 0.10) * g_night;
}
