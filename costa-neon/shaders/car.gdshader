shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "car_body.gdshaderinc"
void vertex() {
	reg = int(UV2.x + 0.5);
	lp = VERTEX;
	ctr = UV;
	vcol = COLOR;
	vec3 rel = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	lcam = vec3(dot(MODEL_MATRIX[0].xyz, rel), dot(MODEL_MATRIX[1].xyz, rel), dot(MODEL_MATRIX[2].xyz, rel));
	if (reg == 6 || reg == 7 || reg == 15 || reg == 16) {
		vec3 c = vec3(VERTEX.x, UV.y, UV.x);
		vec3 p = VERTEX - c;
		if (reg != 16) {
			float s = sin(state.x);
			float k = cos(state.x);
			p = vec3(p.x, p.y * k - p.z * s, p.y * s + p.z * k);
			NORMAL = vec3(NORMAL.x, NORMAL.y * k - NORMAL.z * s, NORMAL.y * s + NORMAL.z * k);
		}
		if (UV2.y > 0.5) {
			float cx = sign(VERTEX.x) * COLOR.a * 2.0;
			vec3 q = vec3(c.x - cx, 0.0, 0.0) + p;
			float a = state.y;
			q = vec3(q.x * cos(a) + q.z * sin(a), q.y, -q.x * sin(a) + q.z * cos(a));
			NORMAL = vec3(NORMAL.x * cos(a) + NORMAL.z * sin(a), NORMAL.y, -NORMAL.x * sin(a) + NORMAL.z * cos(a));
			VERTEX = vec3(cx, c.y, c.z) + q;
		} else {
			VERTEX = c + p;
		}
		VERTEX.y += UV.x < 0.0 ? (c.x > 0.0 ? whl.x : whl.y) : (c.x > 0.0 ? whl.z : whl.w);
		VERTEX -= cross(vec3(tilt.x, 0.0, tilt.z), VERTEX - vec3(0.0, tilt.y, 0.0));
	} else if (reg == 12) { // rotor principal
		float s = sin(state.x);
		float k = cos(state.x);
		vec2 p = vec2(VERTEX.x, VERTEX.z - UV.x);
		VERTEX = vec3(p.x * k + p.y * s, VERTEX.y, UV.x - p.x * s + p.y * k);
		NORMAL = vec3(NORMAL.x * k + NORMAL.z * s, NORMAL.y, -NORMAL.x * s + NORMAL.z * k);
	} else if (reg == 13) { // hélice
		float s = sin(state.x);
		float k = cos(state.x);
		vec2 p = VERTEX.xy - UV;
		VERTEX.xy = UV + vec2(p.x * k - p.y * s, p.x * s + p.y * k);
	} else if (UV2.y > 0.5) { // garfo e guidão
		float zp = UV.x + UV.y * VERTEX.y;
		float s = sin(state.y);
		float k = cos(state.y);
		VERTEX = vec3(VERTEX.x * k + (VERTEX.z - zp) * s, VERTEX.y, zp - VERTEX.x * s + (VERTEX.z - zp) * k);
		NORMAL = vec3(NORMAL.x * k + NORMAL.z * s, NORMAL.y, -NORMAL.x * s + NORMAL.z * k);
	} else {
		// amassado: ondas largas para a malha densa não virar ruído
		vec3 a = VERTEX * 3.1;
		VERTEX += vec3(sin(a.z * 2.3 + a.y) * cos(a.y * 1.7), sin(a.x * 2.9 + a.z * 1.9) * 0.7, cos(a.x * 2.1 - a.z)) * 0.075 * fx.y;
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
