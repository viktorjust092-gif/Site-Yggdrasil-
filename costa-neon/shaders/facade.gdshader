shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Caixas/cilindros unitários em MultiMesh. INSTANCE_CUSTOM: x modo, y semente, z estilo, w emissão
// modos: 0 parede com janelas, 1 liso, 2 neon, 3 cortina de vidro, 4 metal corrugado, 5 loja, 6 água de piscina, 7 letreiro, 9 gramado de campo
// no modo 0, w >= 1 traz a face da rua, a célula da porta e as células cegas do térreo (Casas.furos)
// Perto da câmera cada janela tem vão recuado e um cômodo 3D atrás do vidro (interseção raio-caixa, sem geometria extra).
#include "common.gdshaderinc"
#include "detail.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D sign_tex : repeat_disable, filter_linear_mipmap;
uniform bool detailed = true;
varying vec2 muv;
varying flat vec4 cu;
varying flat vec2 fsize;
varying vec3 wp;
varying vec3 wn;
varying vec3 wt;
varying float roof;
varying flat float face;
void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	cu = INSTANCE_CUSTOM;
	vec3 an = abs(NORMAL);
	roof = step(0.6, an.y);
	face = NORMAL.x > 0.5 ? 0.0 : (NORMAL.x < -0.5 ? 1.0 : (NORMAL.z > 0.5 ? 2.0 : 3.0));
	float w = UV2.x > 0.5 ? 3.1416 * s.x : (an.x > 0.5 ? s.z : s.x);
	fsize = roof > 0.5 ? s.xz : vec2(w, s.y);
	muv = roof > 0.5 ? (VERTEX.xz + 0.5) * s.xz : vec2(UV.x * w, (VERTEX.y + 0.5) * s.y);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL / s, 0.0)).xyz);
	vec3 lt = roof > 0.5 ? vec3(1.0, 0.0, 0.0) : (UV2.x > 0.5 ? cross(NORMAL, vec3(0.0, 1.0, 0.0)) : (an.x > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)));
	wt = normalize((MODEL_MATRIX * vec4(lt / s, 0.0)).xyz);
}
vec3 neonc(float h) {
	return h < 0.3 ? vec3(1.0, 0.07, 0.5) : (h < 0.55 ? vec3(0.04, 0.8, 1.0) : (h < 0.75 ? vec3(1.0, 0.45, 0.06) : (h < 0.9 ? vec3(0.5, 0.14, 1.0) : vec3(0.15, 1.0, 0.45))));
}
// cômodo visto pela janela. p = ponto no vidro (m), d = direção (x lateral, y cima, z para dentro), rm = tamanho
vec3 room(vec2 p, vec3 d, vec3 rm, float h, bool shop, vec3 lamp) {
	vec3 t3 = vec3((d.x > 0.0 ? rm.x - p.x : -p.x) / (abs(d.x) < 0.001 ? 0.001 : d.x), (d.y > 0.0 ? rm.y - p.y : -p.y) / (abs(d.y) < 0.001 ? 0.001 : d.y), rm.z / d.z);
	float t = min(t3.x, min(t3.y, t3.z));
	vec3 q = vec3(p, 0.0) + d * t;
	vec3 wallc = mix(vec3(0.62, 0.56, 0.48), vec3(fract(h * 5.1), fract(h * 9.7), fract(h * 17.3)), shop ? 0.42 : 0.28);
	vec3 c;
	if (t == t3.y) {
		if (d.y > 0.0) { // teto com luminária
			vec2 l = abs(q.xz - rm.xz * vec2(0.5, 0.42)) / rm.xz;
			c = vec3(0.66) + lamp * 2.6 * (1.0 - smoothstep(shop ? 0.30 : 0.12, shop ? 0.34 : 0.15, max(l.x, l.y * (shop ? 4.0 : 1.0))));
		} else {
			c = mix(vec3(0.30, 0.17, 0.09), vec3(0.42, 0.40, 0.38), step(0.55, fract(h * 23.0))) * (0.85 + 0.15 * step(0.5, fract(q.z * 1.6)));
		}
	} else if (t == t3.z) { // fundo: quadros, estantes ou prateleiras
		c = wallc;
		vec2 g = shop ? vec2(q.x * 1.1, q.y * 2.0) : vec2(q.x / rm.x * 3.0, q.y / rm.y * 2.0);
		vec2 gi = floor(g);
		vec2 gf = fract(g);
		float hh = hash2(gi + h * 37.0);
		float inb = step(0.16, gf.x) * step(gf.x, 0.84) * step(shop ? 0.10 : 0.2, gf.y) * step(gf.y, shop ? 0.78 : 0.86);
		vec3 ic = 0.15 + 0.85 * vec3(fract(hh * 7.3), fract(hh * 13.1), fract(hh * 29.7));
		c = mix(c, shop ? ic : ic * 0.7, inb * step(shop ? 0.15 : 0.55, hh) * (shop ? step(q.y, rm.y * 0.72) : step(0.5, gi.y)));
		if (shop) { c *= 0.75 + 0.25 * step(0.06, gf.y); }
	} else { c = wallc * 0.82; }
	// queda de luz a partir da lâmpada no centro do teto
	vec3 e = (q - vec3(rm.x * 0.5, rm.y * 0.92, rm.z * 0.42)) / rm;
	c *= 0.42 + 0.95 * exp(-dot(e, e) * 2.6);
	// móvel, vitrine ou alguém parado a meia distância
	float zf = shop ? 1.3 : 1.9;
	if (d.z * t > zf) {
		vec2 f = p + d.xy * (zf / d.z);
		float hx = fract(h * 41.0);
		if (shop) {
			float ci = floor(f.x / 0.9);
			float cf = abs(fract(f.x / 0.9) - 0.5) * 0.9;
			float hh = hash2(vec2(ci, h * 91.0));
			float man = step(cf, 0.16 * smoothstep(1.62, 1.30, f.y) + 0.03) * step(f.y, 1.45) + step(length(vec2(cf, f.y - 1.58)), 0.11);
			float box_ = step(cf, 0.36) * step(f.y, 0.95);
			c = mix(c, 0.10 + 0.8 * vec3(fract(hh * 3.7), fract(hh * 11.9), fract(hh * 23.3)), (hh < 0.45 ? min(man, 1.0) : box_ * step(hh, 0.85)) * 0.95);
		} else {
			float sofa = step(abs(f.x - rm.x * (0.3 + 0.4 * hx)), 0.62) * step(f.y, 0.92);
			float per = step(abs(f.x - rm.x * (0.25 + 0.5 * hx)), 0.19 * smoothstep(1.62, 1.35, f.y)) * step(f.y, 1.60);
			per = max(per, step(length(f - vec2(rm.x * (0.25 + 0.5 * hx), 1.68)), 0.115)) * step(0.82, fract(h * 53.0));
			c = mix(c, vec3(0.05, 0.04, 0.06) + 0.25 * vec3(hx, fract(hx * 3.0), fract(hx * 7.0)), max(sofa * step(fract(h * 67.0), 0.5), per));
		}
	}
	return c * lamp;
}
void fragment() {
	int md = int(cu.x + 0.5);
	vec3 base = md == 2 ? COLOR.rgb : pint(COLOR.rgb);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float dist = distance(CAMERA_POSITION_WORLD, wp);
	float n = texture(noise_tex, wp.xz * 0.05 + wp.y * 0.043).r;
	vec3 col = base * (0.86 + 0.24 * n);
	float rough = 0.85;
	float spec = 0.3;
	vec3 em = vec3(0.0);
	vec3 nw = normalize(wn);
	vec3 wb = roof > 0.5 ? vec3(0.0, 0.0, -1.0) : normalize(cross(wt, wn) * (dot(cross(wt, wn), vec3(0.0, 1.0, 0.0)) < 0.0 ? -1.0 : 1.0));
	float hs = fract(cu.y * 7.77);
	// material da parede
	float lay = D_REBOCO;
	float sc = 0.42;
	float ns = 0.55;
	float tk = 0.75;
	if (roof > 0.5) { lay = D_ASFALTO; sc = 0.35; ns = 0.5; if (md == 4) { lay = D_CORRUGADO; sc = 0.8; ns = 1.1; } }
	else if (md == 4) { lay = D_CORRUGADO; sc = 0.72; ns = 1.35; }
	else if (md == 0) {
		if (hs > 0.90) { lay = D_PEDRA; sc = 0.42; ns = 0.9; }
		else if (hs > 0.78) { lay = D_CONCRETO; sc = 0.31; ns = 0.9; }
		else if (hs > 0.62) { lay = D_TIJOLO; sc = 0.5; ns = 0.95; col = mix(col, vec3(0.46, 0.21, 0.13), 0.62); }
		else if (hs > 0.42) { lay = D_PASTILHA; sc = 0.8; ns = 0.6; rough = 0.38; spec = 0.5; }
	} else if (md == 5) {
		if (hs > 0.66) { lay = D_PEDRA; sc = 0.45; ns = 0.9; }
		else if (hs > 0.33) { lay = D_PASTILHA; sc = 0.9; ns = 0.6; rough = 0.35; }
		else { lay = D_CONCRETO; sc = 0.33; ns = 0.8; }
	} else if (md == 3) { lay = D_CHAPA; sc = 0.30; ns = 0.7; rough = 0.42; spec = 0.5; }
	else if (md == 1) { lay = hs > 0.6 ? D_CONCRETO : D_REBOCO; sc = 0.36; ns = 0.6; }
	vec2 duv = roof > 0.5 ? wp.xz * sc : vec2(muv.x, -wp.y) * sc;
	float grime = texture(noise_tex, vec2(wp.x + wp.z, wp.y * 0.18) * 0.07).r;
	float wall = 1.0; // 1 parede, 0 vidro
	if (md == 2) {
		// tubo de neon: cor saturada, aceso à noite
		float fl = cu.w > 1.5 ? step(0.35, fract(g_time * 0.8 + cu.y)) : 1.0;
		col = base * 0.45 + 0.1;
		em = base * mix(0.25, 2.6, g_night) * fl;
		wall = 0.0;
	} else if (md == 6) {
		vec2 w = texture(noise_tex, wp.xz * 0.12 + g_time * 0.02).rr;
		col = mix(vec3(0.02, 0.45, 0.55), vec3(0.1, 0.75, 0.8), w.x);
		rough = 0.08;
		em = vec3(0.02, 0.5, 0.6) * g_night * 0.9 + sky_grad(reflect(-v, wn)) * 0.15;
		wall = 0.0;
	} else if (md == 9) {
		// faixas de corte e barro onde se joga mais
		vec2 c = abs(muv / fsize - 0.5);
		float worn = smoothstep(0.30, 0.0, min(length(c * vec2(1.4, 1.0)), abs(c.y - 0.42) + c.x * 1.2)) * smoothstep(0.35, 0.65, n);
		col = base * (0.85 + 0.30 * step(0.5, fract(muv.y / 9.0))) * (0.75 + 0.5 * n);
		col = mix(col, vec3(0.34, 0.20, 0.10), worn * 0.7);
		lay = D_TERRA; ns = 0.8; rough = 0.95;
	} else if (roof > 0.5) {
		col = md == 4 ? base : mix(base * 0.6, vec3(0.34, 0.33, 0.32), 0.55) * (0.8 + 0.35 * n);
	} else if (md == 4) {
		col = mix(col, vec3(0.30, 0.13, 0.06), smoothstep(0.60, 0.80, grime) * 0.7);
		rough = 0.55;
	} else if (md == 7) {
		// letreiro com palavra do atlas (as 32 primeiras células 4:1), moldura e brilho em volta das letras
		vec2 c = vec2(muv.x / fsize.x, muv.y / fsize.y);
		float edge = min(min(c.x, 1.0 - c.x) * fsize.x, min(c.y, 1.0 - c.y) * fsize.y);
		float fwe = fwidth(edge) + 0.01;
		float border = smoothstep(0.05 - fwe, 0.05 + fwe, edge) * (1.0 - smoothstep(0.13 - fwe, 0.13 + fwe, edge));
		vec2 sz = fsize - 0.5;
		// lado do prédio: evita texto espelhado
		float flip = dot(cross(wt, vec3(0.0, 1.0, 0.0)), wn) > 0.0 ? 1.0 : -1.0;
		vec2 p = (c - 0.5) * fsize * vec2(flip, 1.0);
		if (fsize.y > fsize.x * 1.3) { p = vec2(p.y, -p.x); sz = sz.yx; }
		float hgt = min(sz.y, sz.x * 0.25);
		vec2 q = p / vec2(hgt * 4.0, hgt);
		float id = floor(cu.y * 31.99);
		vec2 cell = vec2(mod(id, 4.0), floor(id * 0.25));
		float tx = 0.0;
		if (abs(q.x) < 0.5 && abs(q.y) < 0.5) { tx = texture(sign_tex, (cell + vec2(q.x + 0.5, 0.5 - q.y)) / vec2(4.0, 16.0)).r; }
		float fwt = fwidth(tx) + 0.02;
		float letter = smoothstep(0.5 - fwt, 0.5 + fwt, tx);
		vec3 nc = neonc(cu.y);
		vec3 nc2 = neonc(fract(cu.y * 3.7 + 0.31));
		float blink = fract(cu.y * 91.0) > 0.86 ? step(0.12, fract(g_time * 0.55 + cu.y)) : 1.0;
		col = vec3(0.045, 0.035, 0.065) + 0.05 * step(0.5, fract(c.y * fsize.y * 5.0));
		em = nc * border * mix(0.6, 2.3, g_night) + mix(nc2, vec3(1.0), letter * 0.35) * (letter * mix(0.8, 2.5, g_night) + smoothstep(0.05, 0.5, tx) * 0.30 * g_night) * blink;
		wall = 0.0;
	} else if (md == 1) {
		col *= 1.0 - smoothstep(0.55, 0.8, grime) * 0.18;
		em = base * cu.w * g_night;
	} else {
		// janelas
		float st = cu.z;
		float furo = 0.0;
		vec2 cell = md == 3 ? vec2(1.9, 3.4) : (md == 5 ? vec2(4.2, fsize.y) : vec2(2.6 + st * 1.6, 3.2));
		vec2 cnt = max(floor(fsize / cell), vec2(1.0));
		vec2 cs = fsize / cnt;
		vec2 q = muv / cs;
		vec2 id = floor(q);
		vec2 f = fract(q);
		vec2 fw = fwidth(q);
		float far = clamp(max(fw.x, fw.y) * 1.5 - 0.35, 0.0, 1.0);
		vec2 lo = md == 3 ? vec2(0.04, 0.06) : (md == 5 ? vec2(0.06, 0.1) : vec2(0.2 - st * 0.1, 0.26));
		vec2 hi = md == 3 ? vec2(0.96, 0.97) : (md == 5 ? vec2(0.94, 0.82) : vec2(0.8 + st * 0.1, 0.84));
		vec2 e1 = smoothstep(lo - fw, lo + fw, f);
		vec2 e2 = 1.0 - smoothstep(hi - fw, hi + fw, f);
		float win = e1.x * e1.y * e2.x * e2.y;
		float cover = (hi.x - lo.x) * (hi.y - lo.y);
		win = mix(win, cover, far);
		if (md == 0 && cu.w > 0.5) {
			float q0 = cu.w - 1.0;
			if (abs(mod(q0, 4.0) - face) < 0.5 && id.y < 0.5) {
				float cega = step(abs(id.x - mod(floor(q0 / 4.0), 8.0)), 0.5);
				cega = max(cega, mod(floor(floor(q0 / 32.0) / exp2(id.x)), 2.0));
				win *= 1.0 - cega;
				furo = cega;
			}
		}
		float h = hash2(id + cu.y * 173.0);
		float lit_p = md == 5 ? 0.9 : (md == 3 ? 0.34 : 0.42);
		float lit = mix(step(1.0 - lit_p, h), lit_p, far);
		vec3 lc = mix(vec3(1.0, 0.56, 0.20), vec3(0.45, 0.62, 1.0), step(0.78, fract(h * 13.7)));
		lc = mix(lc, vec3(1.0, 0.25, 0.55), step(0.93, fract(h * 29.3)));
		if (md == 5) { lc = mix(lc, neonc(fract(floor(h * 3.0) * 0.31 + cu.y)), 0.55) * 1.15; }
		float on = smoothstep(0.25, 0.8, g_night);
		vec3 inside = lc * 0.55 * lit * on; // média vista de longe
		float near_k = detailed ? 1.0 - smoothstep(48.0, 78.0, dist) : 0.0;
		float reveal = 0.0;
		vec2 wq = clamp((f - lo) / (hi - lo), 0.0, 1.0);
		float frame = 0.0;
		if (near_k > 0.0 && win > 0.01) {
			vec3 dr = vec3(dot(-v, wt), dot(-v, wb), max(dot(v, wn), 0.05));
			float rec = (md == 0 ? 0.24 : (md == 5 ? 0.30 : 0.09)) * near_k;
			vec2 pm = f * cs;
			vec2 gp = pm + dr.xy / dr.z * rec;
			vec2 a = lo * cs;
			vec2 b = hi * cs;
			vec2 out_ = max(a - gp, gp - b);
			if (max(out_.x, out_.y) > 0.0) {
				// parede interna do vão: muda a normal para receber a luz certa
				reveal = 1.0;
				if (out_.x / max(abs(dr.x), 0.001) > out_.y / max(abs(dr.y), 0.001)) { nw = gp.x < a.x ? wt : -wt; }
				else { nw = gp.y < a.y ? wb : -wb; }
				col = col * (nw.y < -0.5 ? 0.55 : 0.88) + 0.02;
				win = 0.0;
			} else {
				wq = (gp - a) / (b - a);
				vec2 wm = (gp - a);
				vec2 ws = b - a;
				vec2 fwq = fwidth(wm) + 0.002;
				// caixilhos na profundidade do vidro
				float bar = md == 5 ? 3.0 : (md == 3 ? 1.0 : 2.0);
				float mx = abs(fract(wm.x / ws.x * bar + 0.5) - 0.5) * ws.x / bar;
				float my = min(min(wm.y, ws.y - wm.y), abs(wm.y - ws.y * (md == 5 ? 0.80 : 0.32)));
				mx = min(mx, min(wm.x, ws.x - wm.x));
				frame = 1.0 - smoothstep(0.028, 0.028 + max(fwq.x, fwq.y), min(mx, my));
				vec3 rm = vec3(cs, md == 5 ? 6.5 : 4.2);
				bool shop = md == 5;
				vec3 r0 = room(gp, dr, rm, h, shop, vec3(1.0));
				// cortina e persiana
				float cur = 0.0;
				if (md == 0) {
					float side = min(wq.x, 1.0 - wq.x);
					cur = step(side, 0.10 + 0.24 * fract(h * 17.0));
					float bl = step(0.72, fract(h * 37.0)) * step(1.0 - 0.9 * fract(h * 71.0), wq.y);
					vec3 cc = mix(vec3(0.62, 0.58, 0.52), vec3(fract(h * 3.3), fract(h * 7.1), fract(h * 11.3)), 0.35);
					cc *= 0.62 + 0.38 * sin(wm.x * 46.0);
					r0 = mix(r0, cc * 0.8, max(cur, 0.0));
					r0 = mix(r0, vec3(0.66, 0.64, 0.60) * (0.65 + 0.35 * step(0.35, fract(wm.y * 16.0))), bl);
				}
				vec3 lampc = mix(lc, vec3(1.0, 0.86, 0.68), 0.45);
				vec3 day = r0 * (g_sky_hor.rgb * 0.10 + 0.02) * (1.0 - on);
				vec3 ngt = r0 * lampc * (shop ? 1.35 : 1.0) * lit * on;
				inside = mix(inside, day + ngt, near_k);
			}
		}
		float nv = max(dot(v, wn), 0.0);
		float fr = 0.10 + 0.90 * pow(1.0 - nv, 4.0);
		vec3 r = reflect(-v, normalize(wn + vec3(h - 0.5, 0.0, fract(h * 7.0) - 0.5) * (detailed ? 0.03 : 0.0)));
		r.y = abs(r.y);
		vec3 refl = detailed ? sky_grad(r) : g_sky_hor.rgb;
		if (detailed && near_k > 0.0) { // prédio do outro lado da rua no reflexo
			float az = atan(r.z, r.x) * 7.0 + (wp.x + wp.z) * 0.06;
			float bh = 0.12 + 0.42 * hash1(floor(az));
			refl = mix(refl, g_sky_hor.rgb * (0.26 + 0.12 * hash1(floor(az) + 5.0)), smoothstep(bh + 0.03, bh - 0.03, r.y) * 0.85);
		}
		// faixas horizontais art-déco e sujeira
		float band = step(0.93, f.y) * (1.0 - far);
		col = mix(col, base * 1.12 + 0.04, band * (1.0 - reveal));
		col *= 1.0 - smoothstep(0.5, 0.85, grime) * 0.22;
		// escorrido abaixo do peitoril
		if (md == 0) { col *= 1.0 - 0.20 * smoothstep(lo.y - 0.20, lo.y, f.y) * step(f.y, lo.y) * step(lo.x, f.x) * step(f.x, hi.x) * smoothstep(0.35, 0.7, grime) * (1.0 - far) * (1.0 - furo); }
		vec3 fc = md == 3 ? base * 0.35 : mix(vec3(0.62), vec3(0.06, 0.06, 0.07), step(0.5, fract(hs * 5.0)));
		vec3 glass = md == 3 ? base * 0.16 : vec3(0.02, 0.028, 0.036);
		glass = mix(glass, fc, frame);
		col = mix(col, glass, win);
		wall = (1.0 - win) * (1.0 - reveal * 0.6);
		rough = mix(rough, 0.16, win * (1.0 - frame));
		float g = win * (1.0 - frame);
		em = refl * fr * g * mix(0.95, 0.40, g_night) + inside * g * (1.0 - fr * 0.6);
	}
	if (detailed && dist < 150.0 && wall > 0.05) {
		float t = det_tone(duv, lay);
		vec2 dn = det_xy(duv, lay);
		col *= mix(1.0, t, tk * wall);
		nw = det_bend(nw, wt, wb, dn, ns * wall);
	}
	ALBEDO = col;
	EMISSION = em + (md == 2 || md == 7 ? vec3(0.0) : col * vec3(0.045, 0.045, 0.10) * g_night);
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
