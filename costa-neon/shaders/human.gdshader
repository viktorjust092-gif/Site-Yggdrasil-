shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Humanoide "skinned" no vertex shader (sem Skeleton3D): UV2.x = parte, UV2.y = peso do antebraço/canela, UV.x = região
#include "detail.gdshaderinc"
global uniform float g_night;
global uniform float g_time;
uniform bool detailed = true;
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
varying vec3 on;
varying flat float fem;
varying flat float seed;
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
	on = n;
	fem = COLOR.r < 0.75 ? 1.0 : 0.0;
	seed = fract(sin(dot(shirt.rgb + hair.rgb * 3.1, vec3(12.99, 78.23, 37.7))) * 4375.85);
	fpart = part;
	if (part >= 3 && UV.x > 1.5 && UV.x < 2.5 && outfit.z > 0.5 && p.y < 0.548) { // bermuda: perna de verdade abaixo da barra
		float cx = part == 3 ? -0.092 : 0.092;
		float f = p.y > 0.40 ? 0.80 : mix(0.56, 0.86, smoothstep(0.10, 0.34, p.y));
		p.x = cx + (p.x - cx) * f;
		p.z *= f;
	}
	if ((part == 1 || part == 2) && p.y > 0.90) { // regata recolhe a barra; manga longa ganha volume
		float cx = part == 1 ? -0.203 : 0.203;
		float f = 1.0;
		if (outfit.y < 0.5 && UV.x > 0.5) { f = mix(0.74, 1.0, smoothstep(1.245, 1.34, p.y)); }
		else if (outfit.y > 1.5 && UV.x < 0.5) { f = 1.22; }
		p.x = cx + (p.x - cx) * f;
		p.z *= f;
	}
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
// relevo sem tangentes: gradiente de tela da superfície já posada
vec2 grad(vec2 uv, vec2 d) {
	vec2 ux = dFdx(uv);
	vec2 uy = dFdy(uv);
	return vec2(-d.x * ux.x + d.y * ux.y, -d.x * uy.x + d.y * uy.y);
}
vec3 bump(vec3 nn, vec3 p, vec2 h, float k) {
	vec3 px = dFdx(p);
	vec3 py = dFdy(p);
	vec3 r1 = cross(py, nn);
	vec3 r2 = cross(nn, px);
	float dt = dot(px, r1);
	return normalize(abs(dt) * nn - sign(dt) * k * (h.x * r1 + h.y * r2));
}
// olhos, sobrancelhas, lábios e barba desenhados sobre a malha esculpida
vec3 face(vec3 c, out float gloss) {
	gloss = 0.0;
	// raiz do cabelo com fios irregulares; a casca 3D nasce logo acima
	float fa = abs(atan(op.x * 1.12, 0.004 - op.z));
	float hl = mix(1.763, 1.700, smoothstep(0.62, 1.02, fa));
	hl = mix(hl, mix(1.655, 1.62, fem), smoothstep(1.18, 1.34, fa));
	hl = mix(hl, 1.690, smoothstep(1.42, 1.52, fa) * smoothstep(1.95, 1.80, fa) * (1.0 - fem));
	hl = mix(hl, 1.592, smoothstep(1.85, 2.15, fa));
	float fio = sin(fa * 61.0) * 0.5 + sin(fa * 143.0) * 0.5;
	c = mix(c, hair.rgb * (0.80 + 0.2 * fio), smoothstep(-0.004, 0.006, op.y - hl + fio * 0.004) * step(1.58, op.y));
	if (op.z > -0.030 || op.y < 1.556) { return c * mix(0.72, 1.0, smoothstep(1.50, 1.562, op.y) + smoothstep(1.50, 1.45, op.y) * 0.8); }
	float ax = abs(op.x);
	c = mix(c, c * vec3(1.10, 0.84, 0.80), exp(-pow((ax - 0.046) / 0.017, 2.0) - pow((op.y - 1.650) / 0.015, 2.0)) * 0.55); // maçã do rosto
	c = mix(c, c * vec3(1.05, 0.88, 0.84), exp(-pow(op.x / 0.012, 2.0) - pow((op.y - 1.648) / 0.010, 2.0)) * 0.5);
	float beard = (1.0 - fem) * step(0.45, fract(seed * 7.7)) * (0.25 + 0.6 * step(0.75, fract(seed * 7.7)));
	float bz = smoothstep(1.634, 1.612, op.y) * smoothstep(0.0, 0.010, abs(op.y - 1.6125) + max(ax - 0.022, 0.0)) + 0.8 * exp(-pow((op.y - 1.6275) / 0.0045, 2.0)) * smoothstep(0.034, 0.024, ax);
	c = mix(c, hair.rgb * 0.8, clamp(bz, 0.0, 1.0) * beard * 0.75);
	c *= 1.0 - 0.75 * smoothstep(0.0042, 0.0022, length(vec2(ax - 0.0085, (op.y - 1.6405) * 1.4))); // narinas
	// lábios
	vec2 m = vec2(op.x / 0.0235, op.y - 1.6125);
	float w = 1.0 - m.x * m.x;
	float up = 0.0062 * w * (1.0 - 0.30 * exp(-op.x * op.x / 0.000014));
	float lo = 0.0080 * w;
	float lip = w > 0.0 ? smoothstep(0.0012, -0.0004, m.y > 0.0 ? m.y - up : -m.y - lo) : 0.0;
	vec3 lc = mix(c * vec3(0.86, 0.56, 0.54), vec3(0.62, 0.07, 0.11), fem * (0.35 + 0.5 * fract(seed * 3.3)));
	c = mix(c, lc, lip * 0.85);
	c *= 1.0 - 0.65 * smoothstep(0.0011, 0.0003, abs(m.y + 0.0006 * m.x * m.x)) * smoothstep(1.05, 0.9, abs(m.x));
	gloss = lip * 0.4;
	// sobrancelha
	float bx = ax - 0.032;
	float by = op.y - 1.7035 + bx * bx * 9.0 - bx * 0.05;
	float bt = mix(0.0042, 0.0026, fem) * smoothstep(0.022, -0.012, bx) + 0.0006;
	c = mix(c, hair.rgb * 0.55, smoothstep(bt, bt * 0.35, abs(by)) * smoothstep(0.0215, 0.0175, abs(bx)) * 0.9);
	// olho
	vec2 e = vec2(bx + 0.0005, op.y - 1.6830 - bx * 0.09);
	float t = fract(g_time * 0.21 + seed * 9.0);
	float open = 0.0074 * (1.0 - smoothstep(0.970, 0.980, t) + smoothstep(0.985, 0.998, t));
	float arc = 1.0 - pow(abs(e.x) / 0.0152, 2.0);
	float lid = max(arc, 0.0) * open;
	c *= 1.0 - 0.30 * smoothstep(0.0135, 0.004, abs(e.y - 0.0085)) * step(abs(e.x), 0.017) * smoothstep(0.017, 0.010, abs(e.x)); // pálpebra
	float iny = e.y > 0.0 ? e.y - lid : -e.y - lid * 0.82;
	if (arc > 0.0 && iny < 0.0) {
		float r = length(e - vec2(0.0, 0.0004)) / 0.0066;
		vec3 ir = seed < 0.55 ? vec3(0.13, 0.055, 0.02) : (seed < 0.8 ? vec3(0.07, 0.14, 0.05) : vec3(0.07, 0.16, 0.30));
		vec3 ey = vec3(0.60, 0.57, 0.55) * (0.62 + 0.38 * smoothstep(0.0, 0.004, -iny));
		ey = mix(ey, ir * (0.5 + 0.9 * r), smoothstep(1.04, 0.92, r));
		ey = mix(ey, vec3(0.004), smoothstep(0.52, 0.42, r) + 0.7 * smoothstep(0.10, 0.0, abs(r - 0.98)));
		ey += vec3(0.8) * smoothstep(0.0017, 0.0009, length(e - vec2(0.0018, 0.0030)));
		c = ey;
		gloss = 1.0;
	}
	float lash = mix(0.0009, 0.0021, fem);
	c = mix(c, vec3(0.012, 0.008, 0.006), smoothstep(lash, lash * 0.3, abs(e.y - lid)) * step(-0.12, arc) * step(-0.001, e.y) * 0.92);
	return c;
}
void fragment() {
	int r = int(reg + 0.5);
	bool arm = fpart == 1 || fpart == 2;
	bool leg = fpart == 3 || fpart == 4;
	bool facial = r == 7;
	if (facial) { r = 0; }
	if (arm) {
		if (r == 1 && outfit.y < 0.5) { r = 0; }
		else if (r == 0 && outfit.y > 1.5 && hy > 0.885) { r = 1; }
	}
	if (leg && r == 2 && outfit.z > 0.5 && hy < 0.56) { r = 0; }
	vec3 c = r == 0 ? skin.rgb : (r == 1 ? shirt.rgb : (r == 2 ? pants.rgb : (r == 3 ? hair.rgb : (r == 4 ? shoe.rgb : (r == 6 ? shirt.rgb * 0.6 + 0.3 : (r >= 8 ? vec3(0.62, 0.61, 0.58) : vec3(0.03)))))));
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
			c = mix(c, vec3(0.75, 0.55, 0.05), step(length(f), 0.07));
		} else if (pt == 3) { // jaqueta aberta com zíper
			float o = arm || op.z > 0.0 ? 1.0 : abs(op.x) - 0.055 - 0.02 * smoothstep(1.30, 1.45, op.y);
			c = o < 0.0 ? shirt2.rgb : (o < 0.006 ? vec3(0.45) : c);
		} else if (pt == 4) { c = mix(c, shirt2.rgb, step(1.20, op.y) * (arm ? 0.0 : 1.0)); } // bicolor
		else if (pt == 5) { c = mix(c, shirt2.rgb, step(0.5, fract(op.y * 11.0)) * 0.5 + step(0.5, fract((op.x + op.z) * 11.0)) * 0.5); } // xadrez
	}
	float ro = r == 0 ? 0.52 : 0.88;
	float sp = r == 0 ? 0.42 : 0.25;
	vec3 sss = vec3(0.0);
	if (detailed) {
		float gl = 0.0;
		if (facial) { c = face(c, gl); }
		if (r == 0) {
			ro = mix(0.50, 0.12, gl);
			sp = mix(0.42, 0.7, gl);
			sss = skin.rgb * vec3(0.24, 0.09, 0.06); // luz atravessando a pele
		} else if (r == 1 || r == 2 || r == 6) {
			// trama e dobras em duas projeções misturadas, sem costura visível
			float k = smoothstep(0.35, 0.65, abs(on.x));
			vec2 ua = vec2(op.x, -op.y);
			vec2 ub = vec2(op.z, -op.y);
			float sc = r == 2 ? 1.7 : 1.35;
			vec2 da = det_xy(ua * sc + float(fpart) * 0.37, D_TECIDO);
			vec2 db = det_xy(ub * sc + float(fpart) * 0.37 + 0.5, D_TECIDO);
			NORMAL = bump(NORMAL, VERTEX, mix(grad(ua, da), grad(ub, db), k), r == 2 ? 0.40 : 0.34);
			float tn = mix(det_tone(ua * sc, D_TECIDO), det_tone(ub * sc + 0.5, D_TECIDO), k);
			c *= mix(1.0, tn, 0.35);
			if (r == 2) { // jeans: joelho desbotado e costura lateral
				c = mix(c, c * 1.35 + 0.01, smoothstep(0.13, 0.0, abs(op.y - 0.68)) * smoothstep(-0.2, -0.9, on.z) * 0.5);
				c *= 1.0 - 0.4 * smoothstep(0.0030, 0.0010, abs(op.z)) * step(0.2, abs(on.x)) * step(op.y, 0.9);
			}
		} else if (r == 3) { // fios
			float a = atan(op.x, op.z);
			float st = sin(a * 46.0 + sin(op.y * 24.0) * 2.2) * 0.5 + sin(a * 97.0 + op.y * 31.0) * 0.5;
			c *= 0.82 + 0.34 * st;
			c += hair.rgb * 0.5 * smoothstep(0.035, 0.0, abs(op.y - 1.785 - 0.006 * st));
			NORMAL = bump(NORMAL, VERTEX, grad(op.xz, vec2(op.z, op.x) * 11.0 * cos(a * 46.0 + sin(op.y * 24.0) * 2.2)), 0.35);
			ro = 0.42;
			sp = 0.45;
		} else if (r == 4) { // faixa lateral do tênis
			float b = step(abs(op.z + 0.055 + (op.y - 0.05) * 0.8), 0.007) + step(abs(op.z + 0.080 + (op.y - 0.05) * 0.8), 0.007);
			c = mix(c, vec3(0.75) - c * 0.6, clamp(b, 0.0, 1.0) * step(op.y, 0.085));
			ro = 0.6;
		}
	}
	c = mix(c, vec3(1.0, 0.1, 0.05), look.z);
	ALBEDO = c;
	ROUGHNESS = ro;
	SPECULAR = sp;
	RIM = 0.25;
	RIM_TINT = 0.6;
	BACKLIGHT = sss;
	EMISSION = c * vec3(0.06, 0.06, 0.12) * g_night;
}
