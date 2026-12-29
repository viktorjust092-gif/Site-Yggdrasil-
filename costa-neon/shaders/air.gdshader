shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Aeronave inteira em 1 draw call. As peças móveis giram em torno do eixo gravado nos vértices:
// CUSTOM0 = ponto do eixo e número da peça, CUSTOM1 = direção do eixo e ganho.
// 1 aileron 2 profundor 3 leme 4 flape 5 trem de pouso 6 hélice/rotor (state.x) 7 bequilha que esterça 8 rotor de cauda
#define AERO
#include "car_body.gdshaderinc"
vec3 gira(vec3 v, vec3 k, float a) { return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a)); }
void vertex() {
	reg = int(UV2.x + 0.5);
	lp = VERTEX;
	ctr = UV;
	vcol = COLOR;
	vec3 rel = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	lcam = vec3(dot(MODEL_MATRIX[0].xyz, rel), dot(MODEL_MATRIX[1].xyz, rel), dot(MODEL_MATRIX[2].xyz, rel));
	int peca = int(CUSTOM0.w + 0.5);
	if (peca > 0) {
		vec3 o = CUSTOM0.xyz;
		vec3 k = CUSTOM1.xyz;
		float g = CUSTOM1.w;
		vec3 p = VERTEX - o;
		float a = 0.0;
		if (peca == 1) { a = tilt.x * g; }
		else if (peca == 2) { a = tilt.y * g; }
		else if (peca == 3) { a = tilt.z * g; }
		else if (peca == 4) { a = whl.y * g; }
		else if (peca == 5) { a = smoothstep(0.0, 0.9, whl.x) * g; p *= 1.0 - smoothstep(0.86, 1.0, whl.x); }
		else if (peca == 6) { a = state.x * g; p *= whl.z > 0.55 && UV2.y > 0.5 ? 0.0 : 1.0; }
		else if (peca == 7) { p = gira(p, vec3(0.0, 1.0, 0.0), state.y); a = smoothstep(0.0, 0.9, whl.x) * g; p *= 1.0 - smoothstep(0.86, 1.0, whl.x); }
		else { a = state.x * g; }
		VERTEX = o + gira(p, k, a);
		NORMAL = gira(NORMAL, k, a);
	} else {
		vec3 a = VERTEX * 1.7;
		VERTEX += vec3(sin(a.z * 2.3 + a.y) * cos(a.y * 1.7), sin(a.x * 2.9 + a.z * 1.9) * 0.7, cos(a.x * 2.1 - a.z)) * 0.10 * fx.y;
	}
	ln = NORMAL;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
