shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Humanoide "skinned" no vertex shader (sem Skeleton3D): UV2.x = parte, UV2.y = peso do antebraço/canela, UV.x = região
global uniform float g_night;
instance uniform vec4 skin : source_color = vec4(0.72, 0.48, 0.34, 1.0);
instance uniform vec4 shirt : source_color = vec4(0.9, 0.3, 0.5, 1.0);
instance uniform vec4 pants : source_color = vec4(0.15, 0.2, 0.35, 1.0);
instance uniform vec4 hair : source_color = vec4(0.08, 0.05, 0.03, 1.0);
instance uniform vec4 shirt2 : source_color = vec4(0.95, 0.93, 0.88, 1.0);
instance uniform vec4 shoe : source_color = vec4(0.85, 0.84, 0.82, 1.0);
instance uniform vec4 outfit = vec4(0.0, 1.0, 0.0, 0.0); // estampa, manga (0 regata 1 curta 2 longa), perna (0 calça 1 bermuda), porte
instance uniform vec4 upper = vec4(0.0); // braçoE, braçoD, pernaE, pernaD (rad, + = frente)
instance uniform vec4 lower = vec4(0.0); // cotoveloE, cotoveloD, joelhoE, joelhoD
instance uniform vec4 body = vec4(0.0); // inclinação, balanço lateral, altura, abertura dos braços
instance uniform vec4 look = vec4(0.0); // giro do tronco, cabeça pitch, flash de dano, abertura das pernas
varying flat float reg;
varying float hy;
varying vec3 op;
varying flat int fpart;
vec3 rx(vec3 p, float a) { float s = sin(a); float c = cos(a); return vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c); }
vec3 rz(vec3 p, float a) { float s = sin(a); float c = cos(a); return vec3(p.x * c - p.y * s, p.x * s + p.y * c, p.z); }
vec3 ry(vec3 p, float a) { float s = sin(a); float c = cos(a); return vec3(p.x * c + p.z * s, p.y, -p.x * s + p.z * c); }
void vertex() {
	int part = int(UV2.x + 0.5);
	float w = UV2.y;
	reg = UV.x;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	hy = p.y;
	op = p;
	fpart = part;
	if (part == 0 && UV.x < 2.5) { p.xz *= 1.0 + outfit.w * 0.16; }
	if (part == 1 || part == 2) { p.x += (part == 1 ? -1.0 : 1.0) * outfit.w * 0.022; }
	if (part == 1 || part == 2) {
		float sd = part == 1 ? -1.0 : 1.0;
		float a = part == 1 ? upper.x : upper.y;
		float e = part == 1 ? lower.x : lower.y;
		vec3 el = vec3(sd * 0.215, 1.13, 0.0);
		p = rx(p - el, e * w) + el;
		n = rx(n, e * w);
		vec3 sh = vec3(sd * 0.195, 1.42, 0.0);
		p = rx(rz(p - sh, sd * body.w), a) + sh;
		n = rx(rz(n, sd * body.w), a);
	} else if (part == 3 || part == 4) {
		float sd = part == 3 ? -1.0 : 1.0;
		float a = part == 3 ? upper.z : upper.w;
		float k = part == 3 ? lower.z : lower.w;
		vec3 kn = vec3(sd * 0.095, 0.5, 0.0);
		p = rx(p - kn, -k * w) + kn;
		n = rx(n, -k * w);
		vec3 hp = vec3(sd * 0.095, 0.94, 0.0);
		p = rx(rz(p - hp, sd * look.w), a) + hp;
		n = rx(rz(n, sd * look.w), a);
	} else if (part == 5) {
		vec3 nk = vec3(0.0, 1.5, 0.0);
		p = rx(p - nk, look.y) + nk;
		n = rx(n, look.y);
	}
	if (part != 3 && part != 4) {
		vec3 hc = vec3(0.0, 0.94, 0.0);
		float tw = look.x * smoothstep(0.9, 1.3, VERTEX.y);
		p = ry(p - hc, tw);
		n = ry(n, tw);
		p = rz(rx(p, -body.x), body.y) + hc;
		n = rz(rx(n, -body.x), body.y);
	}
	p.y += body.z;
	VERTEX = p;
	NORMAL = n;
}
void fragment() {
	int r = int(reg + 0.5);
	bool arm = fpart == 1 || fpart == 2;
	bool leg = fpart == 3 || fpart == 4;
	if (arm) {
		if (r == 1 && outfit.y < 0.5) { r = 0; }
		else if (r == 0 && outfit.y > 1.5 && hy > 0.91) { r = 1; }
	}
	if (leg && r == 2 && outfit.z > 0.5 && hy < 0.56) { r = 0; }
	vec3 c = r == 0 ? skin.rgb : (r == 1 ? shirt.rgb : (r == 2 ? pants.rgb : (r == 3 ? hair.rgb : (r == 4 ? shoe.rgb : (r == 6 ? shirt.rgb * 0.6 + 0.3 : vec3(0.03))))));
	if (r == 1) {
		int pt = int(outfit.x + 0.5);
		if (pt == 1) { c = mix(c, shirt2.rgb, step(0.5, fract(op.y * 14.0))); } // listras
		else if (pt == 2) { // florida
			vec2 q = vec2(op.x + op.z * 0.7, op.y) * 13.0;
			vec2 id = floor(q);
			vec2 f = fract(q) - 0.5;
			f += (fract(sin(vec2(dot(id, vec2(12.9, 78.2)), dot(id, vec2(39.3, 11.1)))) * 437.5) - 0.5) * 0.5;
			float a = atan(f.y, f.x);
			c = mix(c, shirt2.rgb, step(length(f), 0.26 + 0.12 * cos(a * 5.0)));
		} else if (pt == 3) { c = mix(c, shirt2.rgb, step(abs(op.x), 0.055) * step(op.z, 0.0) * (arm ? 0.0 : 1.0)); } // jaqueta aberta
		else if (pt == 4) { c = mix(c, shirt2.rgb, step(1.20, op.y) * (arm ? 0.0 : 1.0)); } // bicolor
		else if (pt == 5) { c = mix(c, shirt2.rgb, step(0.5, fract(op.y * 11.0)) * 0.5 + step(0.5, fract((op.x + op.z) * 11.0)) * 0.5); } // xadrez
	}
	c = mix(c, vec3(1.0, 0.1, 0.05), look.z);
	ALBEDO = c;
	ROUGHNESS = r == 0 ? 0.6 : 0.85;
	SPECULAR = 0.3;
	RIM = 0.25;
	RIM_TINT = 0.6;
	EMISSION = c * vec3(0.06, 0.06, 0.12) * g_night;
}
