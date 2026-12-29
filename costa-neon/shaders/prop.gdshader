shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Props em MultiMesh: COLOR.rgb = cor, COLOR.a = material (det_id); UV2.x = emissão noturna; UV2.y = luz de semáforo (1..3) ou 8 = tinta da instância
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
	on = NORMAL / max(s, vec3(0.0001));
	mat4 mv = MODELVIEW_MATRIX;
	ax = normalize(mv[0].xyz);
	ay = normalize(mv[1].xyz);
	az = normalize(mv[2].xyz);
}
void fragment() {
	vec3 c = COLOR.rgb * (e.y > 7.5 ? pint(cu.rgb) : vec3(1.0));
	vec3 no = normalize(on);
	int id = det_id(COLOR.a);
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	if (detailed && id >= 0) {
		vec2 uv;
		vec3 t;
		vec3 b;
		det_axis(op, no, uv, t, b);
		if (id == 6 && abs(no.x) > abs(no.z)) { uv = op.zx; t = vec3(0.0, 0.0, 1.0); b = vec3(-1.0, 0.0, 0.0); } // telhas correm no sentido da queda
		float l = float(id);
		uv *= DET_S[id];
		c *= mix(1.0, det_tone(uv, l), 0.85);
		no = det_bend(no, t, b, det_xy(uv, l), DET_B[id]);
		ROUGHNESS = 0.8;
	}
	NORMAL = normalize(ax * no.x + ay * no.y + az * no.z) * (FRONT_FACING ? 1.0 : -1.0);
	ALBEDO = c;
	vec3 em = e.x > 3.5 ? c * e.x * 0.28 : c * e.x * mix(0.15, 2.4, g_night);
	int sg = int(e.y + 0.5);
	if (sg > 0 && sg < 4) {
		// g_signal 0..1; cu.x = eixo (0 = N/S, 1 = L/O)
		float ph = fract(g_signal + cu.x * 0.5);
		int lit = ph < 0.42 ? 3 : (ph < 0.5 ? 2 : 1);
		em = sg == lit ? c * 2.4 : c * 0.05;
	}
	EMISSION = em + c * vec3(0.045, 0.045, 0.10) * g_night;
}
