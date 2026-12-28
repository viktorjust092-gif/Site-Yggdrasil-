shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Caixas/cilindros unitários em MultiMesh. INSTANCE_CUSTOM: x modo, y semente, z estilo, w emissão
// modos: 0 parede com janelas, 1 liso, 2 neon, 3 cortina de vidro, 4 metal corrugado, 5 loja, 6 água de piscina, 7 letreiro
#include "common.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D wall_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform bool detailed = true;
varying vec2 muv;
varying flat vec4 cu;
varying flat vec2 fsize;
varying vec3 wp;
varying vec3 wn;
varying float roof;
void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	cu = INSTANCE_CUSTOM;
	vec3 an = abs(NORMAL);
	roof = step(0.6, an.y);
	float w = UV2.x > 0.5 ? 3.1416 * s.x : (an.x > 0.5 ? s.z : s.x);
	fsize = roof > 0.5 ? s.xz : vec2(w, s.y);
	muv = roof > 0.5 ? (VERTEX.xz + 0.5) * s.xz : vec2(UV.x * w, (VERTEX.y + 0.5) * s.y);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL / s, 0.0)).xyz);
}
vec3 neonc(float h) {
	return h < 0.3 ? vec3(1.0, 0.07, 0.5) : (h < 0.55 ? vec3(0.04, 0.8, 1.0) : (h < 0.75 ? vec3(1.0, 0.45, 0.06) : (h < 0.9 ? vec3(0.5, 0.14, 1.0) : vec3(0.15, 1.0, 0.45))));
}
void fragment() {
	int md = int(cu.x + 0.5);
	vec3 base = COLOR.rgb;
	float n = texture(noise_tex, wp.xz * 0.05 + wp.y * 0.043).r;
	float grime = texture(noise_tex, vec2(wp.x + wp.z, wp.y * 0.18) * 0.07).r;
	vec3 col = base * (0.86 + 0.24 * n);
	float rough = 0.85;
	vec3 em = vec3(0.0);
	float nd = 0.35;
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	if (md == 2) {
		// tubo de neon: cor saturada, aceso à noite
		float fl = cu.w > 1.5 ? step(0.35, fract(g_time * 0.8 + cu.y)) : 1.0;
		col = base * 0.45 + 0.1;
		em = base * mix(0.25, 2.3, g_night) * fl;
	} else if (md == 6) {
		vec2 w = texture(noise_tex, wp.xz * 0.12 + g_time * 0.02).rr;
		col = mix(vec3(0.02, 0.45, 0.55), vec3(0.1, 0.75, 0.8), w.x);
		rough = 0.08;
		em = vec3(0.02, 0.5, 0.6) * g_night * 0.9 + sky_grad(reflect(-v, wn)) * 0.15;
	} else if (roof > 0.5) {
		col = md == 4 ? base * (0.8 + 0.2 * step(0.5, fract(muv.x * 1.4))) : mix(base * 0.55, vec3(0.42, 0.41, 0.40), 0.55) * (0.8 + 0.35 * n);
	} else if (md == 4) {
		float rib = sin(muv.x * 9.0) * clamp(1.0 - fwidth(muv.x) * 3.0, 0.0, 1.0);
		col *= 0.88 + rib * 0.12;
		col = mix(col, vec3(0.30, 0.13, 0.06), smoothstep(0.60, 0.80, grime) * 0.7);
		rough = 0.6;
	} else if (md == 7) {
		// letreiro: barras de "texto" abstratas
		vec2 c = vec2(muv.x / fsize.x, muv.y / fsize.y);
		float border = step(min(min(c.x, 1.0 - c.x) * fsize.x, min(c.y, 1.0 - c.y) * fsize.y), 0.16);
		vec2 g = vec2(c.x * floor(fsize.x * 1.3), c.y * max(floor(fsize.y * 0.6), 1.0));
		float gl = step(0.2, fract(g.x)) * step(0.28, fract(g.y)) * step(fract(g.y), 0.76) * step(0.12, c.x) * step(c.x, 0.88);
		float cut = step(0.35, hash2(floor(vec2(g.x * 3.0, g.y * 5.0)) + cu.y * 91.0));
		vec3 nc = neonc(cu.y);
		vec3 nc2 = neonc(fract(cu.y * 3.7 + 0.31));
		col = vec3(0.05, 0.04, 0.07);
		em = (nc * border + nc2 * gl * cut) * mix(0.55, 2.2, g_night);
	} else if (md == 1) {
		col *= 1.0 - smoothstep(0.55, 0.8, grime) * 0.18;
		em = base * cu.w * g_night;
	} else {
		// janelas
		float st = cu.z;
		vec2 cell = md == 3 ? vec2(1.9, 3.4) : (md == 5 ? vec2(4.2, fsize.y) : vec2(2.6 + st * 1.6, 3.2));
		vec2 cnt = max(floor(fsize / cell), vec2(1.0));
		vec2 cs = fsize / cnt;
		vec2 q = muv / cs;
		vec2 id = floor(q);
		vec2 f = fract(q);
		vec2 fw = fwidth(q);
		float far = clamp(max(fw.x, fw.y) * 1.5 - 0.35, 0.0, 1.0);
		vec2 lo = md == 3 ? vec2(0.05, 0.08) : (md == 5 ? vec2(0.06, 0.1) : vec2(0.2 - st * 0.1, 0.26));
		vec2 hi = md == 3 ? vec2(0.95, 0.97) : (md == 5 ? vec2(0.94, 0.82) : vec2(0.8 + st * 0.1, 0.84));
		vec2 e1 = smoothstep(lo - fw, lo + fw, f);
		vec2 e2 = 1.0 - smoothstep(hi - fw, hi + fw, f);
		float win = e1.x * e1.y * e2.x * e2.y;
		float cover = (hi.x - lo.x) * (hi.y - lo.y);
		win = mix(win, cover, far);
		float h = hash2(id + cu.y * 173.0);
		float lit_p = md == 5 ? 0.9 : (md == 3 ? 0.34 : 0.42);
		float lit = mix(step(1.0 - lit_p, h), lit_p, far);
		vec3 lc = mix(vec3(1.0, 0.56, 0.20), vec3(0.45, 0.62, 1.0), step(0.78, fract(h * 13.7)));
		lc = mix(lc, vec3(1.0, 0.25, 0.55), step(0.93, fract(h * 29.3)));
		float detail = 1.0;
		vec2 wq = clamp((f - lo) / (hi - lo), 0.0, 1.0);
		if (far < 0.95) {
			// caixilhos, cortinas e silhuetas internas
			float mw = max(fwidth(wq.x) * 0.6, 0.012);
			float mull = smoothstep(mw * 2.0, mw, abs(fract(wq.x * (md == 5 ? 3.0 : 2.0) + 0.5) - 0.5));
			mull = max(mull, smoothstep(0.03, 0.015, abs(wq.y - (md == 5 ? 0.78 : 0.3))));
			float cur = md == 0 ? smoothstep(0.02, 0.0, min(wq.x, 1.0 - wq.x) - 0.10 - 0.22 * fract(h * 17.0)) : 0.0;
			vec2 pg = vec2(wq.x * 7.0, wq.y * 4.0);
			float item = step(0.35, hash2(floor(pg) + id * 3.1 + cu.y * 9.0)) * step(0.15, fract(pg.x)) * step(fract(pg.y), 0.72);
			detail = md == 5 ? (0.35 + 0.65 * item * step(wq.y, 0.76)) * (0.6 + 0.6 * smoothstep(0.0, 0.8, wq.y)) : (1.0 - cur * 0.55) * (0.45 + 0.65 * smoothstep(0.0, 0.9, wq.y));
			detail *= 1.0 - mull * 0.85;
			detail = mix(detail, 0.6, far);
		} else { detail = 0.6; }
		if (md == 5) { lc = mix(lc, neonc(fract(floor(h * 3.0) * 0.31 + cu.y)), 0.62) * 1.25; }
		lc *= detail;
		// cortina / interior falso por parallax
		float shade = 0.55 + 0.45 * smoothstep(0.1, 0.9, f.y + (h - 0.5) * 0.5);
		vec3 glass = vec3(0.035, 0.05, 0.065);
		float nv = max(dot(v, wn), 0.0);
		float fr = 0.12 + 0.88 * pow(1.0 - nv, 4.0);
		vec3 r = reflect(-v, normalize(wn + vec3(h - 0.5, 0.0, fract(h * 7.0) - 0.5) * (detailed ? 0.03 : 0.0)));
		r.y = abs(r.y);
		vec3 refl = detailed ? sky_grad(r) : g_sky_hor.rgb;
		// faixas horizontais art-déco e sujeira
		float band = step(0.93, f.y) * (1.0 - far);
		col = mix(col, base * 1.12 + 0.04, band);
		col *= 1.0 - smoothstep(0.5, 0.85, grime) * 0.22;
		// sombra fina sob o caixilho
		float ao = (md == 0) ? smoothstep(hi.y + 0.1, hi.y - 0.02, f.y) * smoothstep(hi.y - 0.14, hi.y, f.y) * win * (1.0 - far) : 0.0;
		if (md == 3) { glass = base * 0.22; }
		col = mix(col, glass, win);
		col *= 1.0 - ao * 0.5;
		rough = mix(0.85, 0.22, win);
		nd = 0.35 * (1.0 - win);
		em = refl * fr * win * mix(0.75, 0.35, g_night);
		em += lc * lit * win * shade * smoothstep(0.25, 0.8, g_night) * (md == 5 ? 1.0 : 0.85);
	}
	ALBEDO = col;
	EMISSION = em + (md == 2 || md == 7 ? vec3(0.0) : col * vec3(0.045, 0.045, 0.10) * g_night);
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	METALLIC = 0.0;
	if (detailed) {
		NORMAL_MAP = texture(wall_n, vec2(wp.x + wp.z, wp.y) * 0.3).rgb;
		NORMAL_MAP_DEPTH = nd;
	}
}
