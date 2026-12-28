shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;
// Vegetação com balanço de vento. UV2.x = peso do vento, UV2.y = 1 folha solta (recorte por UV), COLOR.a = material
#include "common.gdshaderinc"
#include "detail.gdshaderinc"
uniform bool detailed = true;
varying float tint;
varying vec3 op;
varying vec3 on;
varying flat vec3 ax;
varying flat vec3 ay;
varying flat vec3 az;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	op = VERTEX;
	on = NORMAL;
	float t = g_time * 1.4 + o.x * 0.13 + o.z * 0.17;
	float w = UV2.x;
	VERTEX.x += (sin(t) * 0.16 + sin(t * 2.7 + VERTEX.z) * 0.06) * w;
	VERTEX.z += cos(t * 0.8) * 0.12 * w;
	VERTEX.y += sin(t * 3.1 + VERTEX.x * 2.0) * 0.05 * w;
	tint = INSTANCE_CUSTOM.x;
	mat4 mv = MODELVIEW_MATRIX;
	ax = normalize(mv[0].xyz);
	ay = normalize(mv[1].xyz);
	az = normalize(mv[2].xyz);
}
void fragment() {
	vec3 c = COLOR.rgb * (0.8 + tint * 0.45);
	int id = det_id(COLOR.a);
	float leaf = step(0.01, UV2.x);
	vec3 n = normalize(on);
	SPECULAR = 0.0;
	ROUGHNESS = 0.9;
	if (detailed) {
		if (id >= 0) {
			vec2 uv;
			vec3 t;
			vec3 b;
			det_axis(op, on, uv, t, b);
			float l = float(id);
			uv *= DET_S[id];
			c *= det_tone(uv, l);
			n = det_bend(n, t, b, det_xy(uv, l), DET_B[id]);
		} else if (leaf > 0.5) { // nervura e brilho ceroso de folha
			c *= 0.86 + 0.28 * abs(UV.x - 0.5) * 2.0;
			SPECULAR = 0.25;
			ROUGHNESS = 0.55;
		}
		BACKLIGHT = c * 0.55 * leaf;
	}
	NORMAL = normalize(ax * n.x + ay * n.y + az * n.z) * (FRONT_FACING || UV2.y > 0.5 ? 1.0 : -1.0);
	ALBEDO = c;
	EMISSION = c * vec3(0.05, 0.05, 0.10) * g_night;
}
