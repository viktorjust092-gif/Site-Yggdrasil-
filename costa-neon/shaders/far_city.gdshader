shader_type spatial;
render_mode diffuse_lambert, specular_disabled, shadows_disabled;
// Casas, quarteirões e torres vistos além dos chunks (scripts/world/horizonte.gd). Uma caixa com telhado por instância.
// INSTANCE_CUSTOM: x parede e y telhado em rgb de 24 bits, z modo + altura do telhado/40, w semente.
// modos: 0 janelas, 1 liso, 3 vidro, 4 metal, 5 loja, 8 fileira de casas, 9 comunidade. UV2: x parte (0 parede, 1 água do telhado, 2 oitão), y cumeeira.
#include "common.gdshaderinc"
global uniform vec3 g_cam;
uniform sampler2D mask_tex : repeat_disable, filter_nearest;
uniform float r_b = 0.0;       // até esta distância valem as casas uma a uma
uniform bool longe = false;    // quarteirões e torres
varying flat vec3 parede;
varying flat vec3 telha;
varying flat vec4 par;         // modo, semente, altura, largura da face
varying flat vec3 wt;
varying vec3 wn;
varying vec3 lp;
varying vec3 wp;
varying float dz;
vec3 cor24(float f) {
	float i = floor(f + 0.5);
	vec3 c = vec3(floor(i / 65536.0), mod(floor(i / 256.0), 256.0), mod(i, 256.0)) / 255.0;
	return c * (c * 0.62 + 0.38);   // pint() de detail.gdshaderinc
}
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float dc = distance(o, g_cam);
	float j = INSTANCE_CUSTOM.w * 60.0;
	bool fora = longe ? dc < r_b + j - 70.0 : dc > r_b + j;
	if (!fora && distance(o.xz, g_cam.xz) < 1700.0) {
		vec2 k = mod(floor(o.xz / 120.0 + 0.5), 32.0);
		fora = texelFetch(mask_tex, ivec2(int(k.x), int(k.y)), 0).r > 0.5;
	}
	if (fora) { VERTEX = vec3(0.0); }
	else {
		vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		float md = floor(INSTANCE_CUSTOM.z);
		float rh = (INSTANCE_CUSTOM.z - md) * 40.0;
		parede = cor24(INSTANCE_CUSTOM.x);
		telha = rh > 0.1 ? cor24(INSTANCE_CUSTOM.y) : (md > 3.5 && md < 4.5 ? parede : mix(parede * 0.6, vec3(0.34, 0.33, 0.32), 0.55));
		vec3 n = NORMAL;
		float w = abs(n.x) > 0.5 ? s.z : s.x;
		if (UV2.x > 0.5) {
			if (rh > 0.1 && UV2.x < 1.5) {
				VERTEX.xz *= vec2(1.0) + 0.8 / s.xz;
				n = normalize(vec3(0.0, s.z * 0.5, sign(NORMAL.z) * rh));
			}
			VERTEX.y = 1.0 + UV2.y * rh / s.y;
		}
		par = vec4(md, INSTANCE_CUSTOM.w, s.y, w);
		lp = vec3(UV2.x > 0.5 && UV2.x < 1.5 ? VERTEX.x * s.x : (UV.x - 0.5) * w, VERTEX.y * s.y, VERTEX.z * s.z);
		wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		wn = normalize(mat3(MODEL_MATRIX) * (n / s) * vec3(1.0));
		if (UV2.x > 0.5 && UV2.x < 1.5) { wn = normalize(mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)) * n); }
		dz = UV2.x;
	}
}
vec3 paleta(float h) {
	return h < 0.2 ? vec3(0.78, 0.62, 0.42) : (h < 0.38 ? vec3(0.62, 0.23, 0.13) : (h < 0.52 ? vec3(0.20, 0.42, 0.45) : (h < 0.66 ? vec3(0.80, 0.42, 0.16) : (h < 0.8 ? vec3(0.76, 0.73, 0.66) : vec3(0.42, 0.52, 0.30)))));
}
void fragment() {
	int md = int(par.x + 0.5);
	vec3 col;
	vec3 em = vec3(0.0);
	vec3 n = normalize(wn);
	if (dz > 0.5 && dz < 1.5) {
		col = telha;
		if (md == 8) { // cada casa da fileira com o seu telhado, ou laje
			float g = lp.x / 10.9;
			float h = hash2(vec2(floor(g), floor(par.y * 97.0)));
			vec3 c = h < 0.22 ? vec3(0.34, 0.32, 0.30) : telha * (0.65 + 0.7 * h);
			float w = fwidth(g);
			c = mix(c, vec3(0.10, 0.13, 0.06), smoothstep(0.36 + w, 0.40 + w * 2.0, abs(fract(g) - 0.5)) * 0.75 * (1.0 - smoothstep(0.3, 1.0, w)));
			col = mix(c, telha * 0.9, smoothstep(0.4, 1.2, w));
		} else if (md == 9) {
			vec2 g = vec2(lp.x, lp.z) / vec2(6.2, 6.8);
			float h = hash2(floor(g) + floor(par.y * 97.0));
			float w = max(fwidth(g.x), fwidth(g.y));
			vec3 c = h < 0.55 ? vec3(0.30, 0.27, 0.25) * (0.7 + h) : (h < 0.8 ? vec3(0.36, 0.17, 0.10) : vec3(0.42, 0.42, 0.42));
			vec2 e = abs(fract(g) - 0.5);
			c *= 1.0 - 0.6 * smoothstep(0.40, 0.48, max(e.x, e.y)) * (1.0 - smoothstep(0.3, 1.0, w));
			col = mix(c, vec3(0.27, 0.22, 0.19), smoothstep(0.4, 1.2, w));
		}
	} else {
		col = parede;
		vec2 c = md == 3 ? vec2(1.9, 3.4) : vec2(3.0, md == 9 ? 2.9 : 3.2);
		vec2 q = vec2(lp.x, lp.y) / c;
		vec2 fw = fwidth(q);
		float longe_k = clamp(max(fw.x, fw.y) * 1.5 - 0.35, 0.0, 1.0);
		if (md == 8 || md == 9) {
			vec2 g = md == 8 ? vec2(floor(lp.x / 10.9), 0.0) : vec2(floor(lp.x / 6.2), floor(lp.y / 2.9));
			float h = hash2(g + floor(par.y * 97.0));
			col = mix(parede, paleta(h), (md == 8 ? 0.55 : 0.7) * (1.0 - smoothstep(0.6, 2.4, fw.x)));
			if (md == 8) { col *= mix(0.55 + 0.45 * smoothstep(0.02, 0.06, 0.5 - abs(fract(lp.x / 10.9) - 0.5)), 0.9, longe_k); }
		}
		vec2 lo = md == 3 ? vec2(0.04, 0.06) : vec2(0.2, 0.28);
		vec2 hi = md == 3 ? vec2(0.96, 0.97) : vec2(0.8, 0.82);
		vec2 f = fract(q);
		vec2 a = smoothstep(lo - fw, lo + fw, f) * (1.0 - smoothstep(hi - fw, hi + fw, f));
		float win = mix(a.x * a.y, (hi.x - lo.x) * (hi.y - lo.y), longe_k);
		if (md == 1 || md == 4) { win = 0.0; }
		if (md == 5) { win = step(lp.y, par.z * 0.82) * 0.8; }
		vec3 v = normalize(wp - g_cam);
		vec3 r = reflect(v, n);
		r.y = abs(r.y);
		vec3 vid = md == 3 ? mix(parede * 0.22, sky_grad(r), 0.38) : mix(vec3(0.03, 0.04, 0.05), g_sky_hor.rgb, 0.22);
		col = mix(col, vid * mix(1.0, 0.35, g_night), win);
		// janelas acesas: a célula cresce com a distância para nunca ficar menor que o pixel
		float on = smoothstep(0.25, 0.8, g_night);
		if (on > 0.0 && win > 0.0) {
			float esc = exp2(ceil(log2(max(max(fw.x, fw.y) * 1.6, 1.0))));
			float h = hash2(floor(q / esc) + floor(par.y * 173.0));
			float lit = mix(step(0.60, h), 0.40 * (0.25 + 1.5 * h * h), clamp(esc - 1.0, 0.0, 1.0));
			vec3 lc = mix(vec3(1.0, 0.56, 0.22), vec3(0.55, 0.70, 1.0), step(0.80, fract(h * 13.7)));
			em = lc * lit * win * on * (md == 5 ? 1.3 : 0.8);
		}
		col *= mix(0.62, 1.0, smoothstep(0.0, 6.0, lp.y));   // encosta no chão: mais escuro
	}
	ALBEDO = col;
	EMISSION = em + col * vec3(0.045, 0.045, 0.10) * g_night;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
