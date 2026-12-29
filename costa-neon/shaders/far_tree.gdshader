shader_type spatial;
render_mode diffuse_lambert, specular_disabled, shadows_disabled, cull_disabled;
// Árvores além da malha média: um cartão por planta, sempre virado para a câmera, com a normal gravada no atlas.
// INSTANCE_CUSTOM: x espécie (Flora.LONGE), y semente, z florada (índice/8).
#include "common.gdshaderinc"
global uniform vec3 g_cam;
uniform sampler2DArray leaf_tex : repeat_disable, filter_linear_mipmap;
uniform sampler2D mask_tex : repeat_disable, filter_nearest;
uniform bool mascara = false;  // lista do horizonte: some onde o chunk já trouxe as próprias árvores
uniform float r_b = 0.0;       // até onde há árvores uma a uma
uniform float r_m = 130.0;     // fim da malha média
varying flat vec4 cel;         // canto e tamanho no atlas
varying flat vec4 tr;          // tronco: topo, meia largura; base e altura da copa
varying flat vec3 cor;
varying flat float entra;
varying flat float esp;
varying vec2 q;
varying vec3 vt;
varying vec3 vb;
#include "florada.gdshaderinc"
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float s = MODEL_MATRIX[1].y;
	int k = int(INSTANCE_CUSTOM.x + 0.5);
	float sd = INSTANCE_CUSTOM.y;
	float d = distance(o, g_cam);
	entra = smoothstep(r_m - 6.0, r_m + 1.0, d);
	float t = smoothstep(r_b * 0.35, r_b, d);
	float fim = k == 4 ? min(r_b, 420.0) : r_b;
	if (mascara && d < fim) {
		vec2 c = mod(floor(o.xz / 120.0 + 0.5), 32.0);
		if (texelFetch(mask_tex, ivec2(int(c.x), int(c.y)), 0).r > 0.5) { entra = 0.0; }
	}
	if (entra <= 0.0 || d > fim || sd > 1.0 - 0.55 * t) { VERTEX = vec3(0.0); }
	else {
		// largura, base e altura do cartão; base e altura da copa dentro dele
		vec4 m = k == 0 ? vec4(6.4, 0.0, 8.1, 1.7) : (k == 1 ? vec4(8.8, 0.0, 10.74, 1.94) : (k == 2 ? vec4(4.7, -0.19, 9.4, -0.19) : (k == 3 ? vec4(7.6, 0.0, 11.5, 3.9) : vec4(1.8, -0.45, 1.8, -0.45))));
		cel = k == 0 ? vec4(0.0, 768.0, 256.0, 256.0) : (k == 1 ? vec4(512.0, 768.0, 256.0, 256.0) : (k == 2 ? vec4(512.0, 1024.0, 256.0, 512.0) : (k == 3 ? vec4(0.0, 1792.0, 256.0, 256.0) : vec4(768.0, 1792.0, 256.0, 256.0))));
		tr = k == 0 ? vec4(3.6, 0.20, 0.0, 0.0) : (k == 1 ? vec4(7.5, 0.17, 0.0, 0.0) : (k == 3 ? vec4(8.6, 0.24, 0.0, 0.0) : vec4(-9.0, 0.0, 0.0, 0.0)));
		vec3 v = normalize(g_cam - o);
		vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), v));
		vec3 u = cross(v, r);
		s *= 1.0 + 0.32 * t;
		vec3 p;
		q = VERTEX.xy;
		esp = 1.0;
		if (v.y > 0.70 && k != 4) { // do alto: a copa vista de cima
			cel = k == 0 ? vec4(256.0, 768.0, 256.0, 256.0) : (k == 1 ? vec4(768.0, 768.0, 256.0, 256.0) : vec4(512.0, 1792.0, 256.0, 256.0));
			float w = k == 2 ? 5.2 : m.x;
			p = o + (vec3(0.0, k == 0 ? 4.9 : (k == 1 ? 7.4 : (k == 2 ? 3.5 : 9.0)), 0.0) + (r * q.x + u * q.y) * w) * s;
			q += 0.5;
			tr = vec4(-9.0, 0.0, 0.0, 1.0);
		} else {
			u = normalize(mix(vec3(0.0, 1.0, 0.0), u, 0.6));
			float y = m.y + (q.y + 0.5) * m.z;
			vec2 jeito = vec2(0.86 + 0.30 * fract(sd * 7.3), 0.90 + 0.24 * fract(sd * 13.7));
			p = o + (r * q.x * m.x * jeito.x + u * y * jeito.y) * s;
			tr.z = m.w;
			tr.w = k == 2 ? 9.4 : m.x;
			esp = fract(sd * 29.0) < 0.5 ? -1.0 : 1.0;
			q = vec2(q.x * m.x * esp, y);
		}
		VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
		vt = (VIEW_MATRIX * vec4(r, 0.0)).xyz;
		vb = (VIEW_MATRIX * vec4(u, 0.0)).xyz;
		int fl = int(INSTANCE_CUSTOM.z * 8.0 + 0.5);
		cor = k == 0 ? vec3(0.150, 0.245, 0.060) : (k == 1 ? vec3(0.150, 0.235, 0.058) : (k == 2 ? vec3(0.080, 0.150, 0.052) : (k == 3 ? vec3(0.072, 0.142, 0.053) : vec3(0.125, 0.220, 0.058))));
		cor *= 0.8 + sd * 0.45;
		if (fl > 0 && k != 1) { cor = florada(fl) * (0.85 + sd * 0.3); }
	}
}
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
void fragment() {
	if (entra < 1.0 && ign(FRAGCOORD.xy) >= entra) { discard; }
	vec2 uv = q;
	bool tronco = false;
	if (tr.w > 1.5) { // cartão lateral: metros -> célula da copa
		uv = vec2(q.x / (cel.z / cel.w * tr.w) + 0.5, (q.y - tr.z) / tr.w);
		tronco = q.y < tr.x && abs(q.x) < tr.y * 1.0 + fwidth(q.x) * 0.25;
	}
	vec4 f = vec4(0.5, 0.5, 0.5, 0.0);
	vec2 a = (cel.xy + 1.0 + vec2(uv.x, 1.0 - uv.y) * (cel.zw - 2.0)) / 1024.0;
	float lay = step(1024.0, cel.y);
	vec2 px = fwidth(a) * 1024.0;
	float lod = max(0.5 * log2(max(dot(px, px), 1.0)), 0.0);
	if (uv.y > 0.0) { f = textureLod(leaf_tex, vec3(a.x, a.y - lay, lay), min(lod, 4.5)); }
	vec3 c = cor * f.b * 2.0;
	vec2 nn = (f.rg * 2.0 - 1.0) * vec2(esp, 1.0);
	if (f.a * (1.0 + lod * 0.24) < 0.5) {
		if (!tronco) { discard; }
		c = vec3(0.17, 0.135, 0.105);
		nn = vec2(0.0);
	}
	vec3 vz = cross(vt, vb);
	NORMAL = normalize(vt * nn.x + vb * nn.y + vz * sqrt(max(1.0 - dot(nn, nn), 0.05)));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * vec3(0.05, 0.06, 0.13) * g_night;
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION / PI * (clamp(nl * 0.8 + 0.2, 0.0, 1.0) + vec3(0.95, 1.05, 0.55) * clamp(0.55 - nl * 0.5, 0.0, 1.0) * 0.32);
}
