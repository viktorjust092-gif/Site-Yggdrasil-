shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;
// Vegetação (scripts/world/flora.gd). UV2.x = peso do vento; UV2.y = 0 madeira com COLOR.a = material, 1 folha do atlas, 2 folha que vira flor.
// INSTANCE_CUSTOM: x tom, y florada (índice/8). Cada planta aparece dentro da sua faixa de distância; na faixa de troca os níveis se misturam por pontilhado.
#include "common.gdshaderinc"
#include "detail.gdshaderinc"
global uniform vec3 g_cam;
uniform sampler2DArray leaf_tex : repeat_disable, filter_linear_mipmap;
uniform bool detailed = true;
uniform float r_m = 130.0;            // até onde vai a malha média
instance uniform vec2 faixa = vec2(0.0); // aparece de x a y metros; y negativo = r_m, zero = sem limite
varying float tint;
varying vec3 op;
varying vec3 on;
varying flat vec3 ax;
varying flat vec3 ay;
varying flat vec3 az;
varying flat vec2 troca;
varying flat vec3 tinta;
#include "florada.gdshaderinc"
varying float fol;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float d = distance(o, g_cam);
	bool sombra = PROJECTION_MATRIX[3][3] > 0.5; // projeção ortogonal = mapa de sombra: ali vale sempre a malha média
	float dmin = detailed ? faixa.x : 0.0;
	float dmax = faixa.y < 0.0 ? r_m : faixa.y;
	troca = vec2(dmin > 0.0 && !sombra ? smoothstep(dmin - 1.0, dmin + 1.0, d) : 1.0, dmax > 0.0 ? smoothstep(dmax - (dmax > 60.0 ? 6.0 : 1.0), dmax + 1.0, d) : 0.0);
	if (troca.x <= 0.0 || troca.y >= 1.0) { VERTEX = vec3(0.0); }
	else {
		op = VERTEX;
		on = NORMAL;
		float t = g_time * 1.4 + o.x * 0.13 + o.z * 0.17;
		float w = UV2.x;
		VERTEX.x += (sin(t) * 0.16 + sin(t * 2.7 + VERTEX.z) * 0.06) * w;
		VERTEX.z += cos(t * 0.8) * 0.12 * w;
		VERTEX.y += sin(t * 3.1 + VERTEX.x * 2.0) * 0.05 * w;
	}
	tint = INSTANCE_CUSTOM.x;
	fol = UV2.y > 0.5 ? 1.0 : 0.0;
	tinta = vec3(1.0);
	int fl = int(INSTANCE_CUSTOM.y * 8.0 + 0.5);
	if (UV2.y > 1.5 && fl > 0) {
		tinta = -florada(fl);
		if (faixa.x > 0.0 || faixa.y < 0.0) { }                                     // de longe basta a cor na folhagem comum
		else if (UV.x < 0.5 && UV.y < 0.55) { UV = vec2(0.75, 0.0) + UV * 0.5; }        // FOLHA -> FLOR
		else if (UV.y < 0.25) { UV.x += 0.25; }                                     // MIUDA -> FLOR
	}
	mat4 mv = MODELVIEW_MATRIX;
	ax = normalize(mv[0].xyz);
	ay = normalize(mv[1].xyz);
	az = normalize(mv[2].xyz);
}
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
void fragment() {
	if (troca.x < 1.0 || troca.y > 0.0) {
		float g = ign(FRAGCOORD.xy);
		if (g >= troca.x || g < troca.y) { discard; }
	}
	vec3 c = COLOR.rgb;
	vec3 n = normalize(on);
	SPECULAR = 0.0;
	ROUGHNESS = 0.9;
	if (UV2.y > 0.5) {
		float lay = step(1.0, UV.y);
		vec4 f = texture(leaf_tex, vec3(UV.x, UV.y - lay, lay));
		vec2 px = fwidth(UV) * 1024.0;
		float lod = max(0.5 * log2(max(dot(px, px), 1.0)), 0.0);
		if (f.a * (1.0 + min(lod, 3.0) * 0.24) < 0.5) { discard; }
		if (UV2.y > 1.5) { // carta de copa vista de perfil viraria uma tábua: some antes
			vec3 gn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
			if (abs(dot(gn, VIEW)) < 0.14 + 0.16 * ign(FRAGCOORD.xy)) { discard; }
		}
		if (tinta.x < 0.0) { c = -tinta * clamp(c.g * 4.2, 0.30, 1.15); }
		c *= mix(f.b * 2.0, f.b * f.b * 4.0, tinta.x < 0.0 ? 0.85 : 0.0) * (0.8 + tint * 0.45);
		vec3 nv = normalize(ax * n.x + ay * n.y + az * n.z);
		if (detailed) { // relevo das folhas do atlas
			vec3 d1 = dFdx(VERTEX);
			vec3 d2 = dFdy(VERTEX);
			vec2 u1 = dFdx(UV);
			vec2 u2 = dFdy(UV);
			vec3 p1 = cross(nv, d1);
			vec3 p2 = cross(d2, nv);
			vec3 t = p2 * u1.x + p1 * u2.x;
			vec3 b = p2 * u1.y + p1 * u2.y;
			float k = inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-12));
			vec2 q = (f.rg * 2.0 - 1.0) * 0.85;
			nv = normalize(nv + (t * q.x - b * q.y) * k);
			ROUGHNESS = 0.55;
		}
		NORMAL = nv;
	} else {
		c *= 0.8 + tint * 0.45;
		int id = det_id(COLOR.a);
		if (detailed && id >= 0) {
			vec2 uv;
			vec3 t;
			vec3 b;
			det_axis(op, on, uv, t, b);
			float l = float(id);
			uv *= DET_S[id];
			c *= det_tone(uv, l);
			n = det_bend(n, t, b, det_xy(uv, l), DET_B[id]);
		}
		NORMAL = normalize(ax * n.x + ay * n.y + az * n.z) * (FRONT_FACING ? 1.0 : -1.0);
	}
	ALBEDO = c;
	EMISSION = c * vec3(0.05, 0.05, 0.10) * g_night;
}
// folha: luz envolvente, transparência quando o sol está do outro lado e sombra que nunca fecha de todo dentro da copa
void light() {
	float nl = dot(NORMAL, LIGHT);
	if (fol < 0.5) { DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * max(nl, 0.0) / PI; }
	else {
		float at = LIGHT_IS_DIRECTIONAL ? mix(ATTENUATION, 1.0, 0.22) : ATTENUATION;
		float vl = pow(clamp(dot(VIEW, -LIGHT) * 0.5 + 0.5, 0.0, 1.0), 3.0);
		vec3 l = LIGHT_COLOR * at / PI;
		DIFFUSE_LIGHT += l * (clamp(nl * 0.8 + 0.2, 0.0, 1.0) + vec3(0.95, 1.05, 0.55) * clamp(0.55 - nl * 0.5, 0.0, 1.0) * (0.30 + 0.75 * vl));
		if (detailed) {
			vec3 h = normalize(VIEW + LIGHT);
			SPECULAR_LIGHT += l * ATTENUATION * pow(max(dot(NORMAL, h), 0.0), 26.0) * 0.10 * step(0.0, nl);
		}
	}
}
