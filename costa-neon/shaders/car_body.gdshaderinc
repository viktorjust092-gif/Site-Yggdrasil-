// Carro inteiro em 1 draw call. UV2.x = região, UV = centro da roda (z,y), UV2.y = roda dianteira
// 0 pintura 1 vidro 2 plástico 3 cromado 4 farol 5 lanterna 6 pneu 7 aro 8 interior 9 sirene A 10 sirene B 11 faixa
// 12 rotor 13 hélice 14 placa 15 disco de freio 16 pinça 17 vão 18 seta 20 colmeia 21 adesivo (atlas de letreiros)
#include "common.gdshaderinc"
#include "detail.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D sign_tex : repeat_disable, filter_linear_mipmap;
uniform bool detailed = true;
instance uniform vec4 paint : source_color = vec4(0.8, 0.1, 0.2, 1.0);
instance uniform vec4 paint2 : source_color = vec4(0.9, 0.9, 0.9, 1.0);
instance uniform vec4 state = vec4(0.0); // giro, esterço, farol, freio
instance uniform vec4 fx = vec4(0.0); // sirene, dano, -, ocupado
instance uniform vec4 whl = vec4(0.0); // curso da suspensão: dianteira dir/esq, traseira dir/esq
instance uniform vec4 tilt = vec4(0.0); // arfagem, altura do eixo, rolagem (a roda desfaz)
varying flat int reg;
varying vec3 wp;
varying vec3 wn;
varying vec3 lp;
varying flat vec3 lcam;
varying flat vec2 ctr;
varying flat vec4 vcol;
#ifdef AERO
varying vec3 ln;
#endif
float nz(float x) { return abs(x) < 0.0001 ? 0.0001 : x; }
// cabine simulada: segue o olhar através do vidro até bancos, volante, motorista ou a janela oposta
vec3 cabin(vec3 p, vec3 d, vec3 sz, vec2 rows, vec3 wd) {
	float roof = sz.x * 3.0;
	float belt = sz.y * 3.0;
	float hw = sz.z * 2.0;
	float sx = hw - 0.42;
	float amb = mix(1.0, 0.16, g_night);
	float best = min((d.x > 0.0 ? hw - p.x : -hw - p.x) / nz(d.x), (d.y > 0.0 ? roof - 0.07 - p.y : belt - 0.62 - p.y) / nz(d.y));
	best = clamp(best, 0.0, 3.6);
	vec3 q = p + d * best;
	bool out_ = q.y > belt && q.y < roof - 0.10;
	vec3 c = out_ ? (wd.y > -0.02 ? sky_grad(wd) * 0.60 : g_sky_hor.rgb * 0.20) : (q.y > belt ? vec3(0.11, 0.105, 0.10) * amb : vec3(0.030) * amb);
	for (int i = 0; i < 2; i++) {
		float t = ((i == 0 ? rows.x : rows.y) - p.z) / nz(d.z);
		if (t > 0.0 && t < best) {
			vec2 s = (p + d * t).xy;
			float ax = abs(abs(s.x) - sx) / 0.25;
			float top = belt + 0.11;
			bool seat = ax < 1.0 && s.y < top - ax * ax * ax * ax * 0.06;
			seat = seat || (ax < 0.52 && s.y > top + 0.03 && s.y < top + 0.23 - ax * ax * 0.06) || (abs(ax - 0.3) < 0.06 && s.y > top && s.y < top + 0.05);
			if (seat) { best = t; c = vec3(0.060, 0.052, 0.048) * (0.75 + 0.5 * (s.y - belt) + 0.25 * step(0.86, ax)) * amb * 1.6; }
		}
	}
	float t = (rows.x - 0.60 - p.z) / nz(d.z);
	if (t > 0.0 && t < best) {
		vec2 s = (p + d * t).xy - vec2(-sx, belt + 0.03);
		float r = length(s);
		if (abs(r - 0.175) < 0.017 || (r < 0.17 && abs(s.y + 0.01) < 0.016) || r < 0.045) { best = t; c = vec3(0.022) * amb; }
		else if (s.y < -0.02 + 0.05 * exp(-s.x * s.x * 30.0)) { best = t; c = vec3(0.028, 0.028, 0.030) * amb + vec3(0.0, 0.10, 0.12) * g_night * state.z * step(abs(s.x), 0.11) * step(-0.05, s.y); }
	}
	if (fx.w > 0.5) {
		t = (rows.x - 0.20 - p.z) / nz(d.z);
		if (t > 0.0 && t < best) {
			vec2 s = (p + d * t).xy - vec2(-sx, belt + 0.25);
			vec2 e = s / vec2(0.090, 0.125);
			float h = hash2(paint.rg * 91.0 + paint.b);
			vec3 skin = mix(vec3(0.60, 0.38, 0.26), vec3(0.20, 0.11, 0.07), h);
			if (dot(e, e) < 1.0) { c = (s.y > 0.045 || abs(s.x) > 0.075 ? vec3(0.03, 0.02, 0.015) : skin * 0.8) * amb; }
			else if (s.y < -0.10 && abs(s.x) < 0.215 - 0.9 * max(s.y + 0.20, 0.0) || (abs(s.x) < 0.05 && s.y < 0.0)) { c = mix(vec3(0.5, 0.45, 0.4), vec3(fract(h * 7.3), fract(h * 13.7), fract(h * 29.1)), 0.7) * 0.55 * amb; }
		}
	}
	return c;
}
#ifdef AERO
// ---- pinturas de aeronave: vcol.r escolhe o desenho, vcol.g o brilho, vcol.b um parâmetro do desenho
float aa_step(float d) { float w = fwidth(d) + 0.004; return smoothstep(-w, w, d); }
vec3 aero_tinta(vec3 c, inout float linha) {
	int m = int(vcol.r * 15.0 + 0.5);
	float k = vcol.b;
	vec3 a = reg != 11 ? paint.rgb : paint2.rgb;
	vec3 b = reg != 11 ? paint2.rgb : paint.rgb;
	c = a;
	if (m == 1) { // faixa que sobe para a cauda
		float y = lp.y - (k * 6.0 + 0.10 * lp.z + 0.022 * max(lp.z, 0.0) * lp.z);
		c = mix(b, a, aa_step(0.17 - abs(y)));
		c = mix(c, a * 0.45, aa_step(0.035 - abs(y - 0.27)));
	} else if (m == 2) { // cauda e barriga na cor
		float y = lp.z * 0.62 + (lp.y - k * 6.0) * 0.55;
		c = mix(b, a, aa_step(y - 1.0 - k * 4.0));
		c = mix(c, a * 0.6, aa_step(0.12 - abs(y - 0.55 - k * 4.0)));
	} else if (m == 3) { // sol nascente nas asas
		vec2 q = vec2(abs(lp.x) + 0.2, lp.z - 1.6);
		float an = atan(q.y, q.x) * 6.5;
		c = mix(b, a, aa_step(abs(fract(an) - 0.5) - 0.25));
	} else if (m == 4) { // camuflagem em três tons
		vec2 q = lp.xz + vec2(0.35, 0.8) * lp.y;
		float n1 = texture(noise_tex, q * 0.050 + 0.3).r;
		float n2 = texture(noise_tex, q.yx * 0.070 + 0.7).r;
		c = mix(a * 0.60, a * 1.10, smoothstep(0.49, 0.51, n1));
		c = mix(c, a * 0.24, smoothstep(0.57, 0.59, n2));
		c = mix(c, vec3(0.36, 0.40, 0.44), smoothstep(-0.30, -0.45, ln.y));
	} else if (m == 5) { // lona sobre nervuras
		float rb = abs(fract(lp.x / 0.42) - 0.5);
		c = mix(a, b, k);
		c *= 0.86 + 0.14 * smoothstep(0.02, 0.10, 0.5 - rb) + 0.05 * sin(lp.z * 40.0) * 0.5;
	} else if (m == 6) { // gomos coloridos da asa-delta
		float g = floor(abs(lp.x) / 0.95 + 0.15);
		c = mod(g, 3.0) < 0.5 ? a : (mod(g, 3.0) < 1.5 ? vec3(0.95, 0.72, 0.06) : b);
	} else if (m == 7) { // só a cor secundária
		c = b;
	} else if (m == 8) { // cinza furtivo com bordas dentadas
		c = mix(vec3(0.040, 0.043, 0.050), vec3(0.060, 0.064, 0.072), texture(noise_tex, lp.xz * 0.11).r);
	} else if (m == 9) { // boeing: fuselagem clara, cauda e motores na cor
		float y = lp.z - 7.2 + (lp.y - 5.0) * 1.1;
		c = mix(b, a, aa_step(y));
		c = mix(c, vec3(0.95, 0.70, 0.10), aa_step(0.20 - abs(y + 0.55)));
		c = mix(c, vec3(0.42, 0.45, 0.48), aa_step(k * 6.0 - lp.y));
	}
	if (detailed && m != 5 && m != 6) { // chapas rebitadas
		vec2 q = abs(ln.y) > 0.75 ? lp.xz : lp.yz;
		vec2 p = q / vec2(0.78, 1.15);
		vec2 f = abs(fract(p) - 0.5) * vec2(0.78, 1.15);
		vec2 w = max(fwidth(q), vec2(0.0008));
		vec2 l = smoothstep(vec2(0.007) + w, vec2(0.003), vec2(0.39, 0.575) - f) * clamp(0.018 / w, vec2(0.0), vec2(1.0));
		linha = max(l.x, l.y);
		vec2 r = abs(fract(q * 14.0) - 0.5);
		float rv = smoothstep(0.16, 0.08, length(r)) * step(min(0.39 - f.x, 0.575 - f.y), 0.045) * clamp(0.008 / max(w.x, w.y), 0.0, 1.0);
		linha = max(linha, rv * 0.5);
	}
	return c;
}
// mostrador redondo: devolve cor em função do ponto p (-1..1) e do ângulo do ponteiro
vec3 relogio(vec2 p, float an, vec3 cor) {
	float r = length(p);
	float a = atan(p.x, p.y);
	vec3 c = mix(vec3(0.012), vec3(0.05), smoothstep(0.98, 0.92, r) * smoothstep(0.84, 0.90, r));
	float tk = smoothstep(0.30, 0.12, abs(fract(a / 6.28318 * 20.0) - 0.5) * 2.0 - 0.55) * step(0.68, r) * step(r, 0.82);
	c += cor * tk * 0.55;
	vec2 d = vec2(sin(an), cos(an));
	float pt = dot(p, d);
	float nd = smoothstep(0.055, 0.025, abs(dot(p, vec2(d.y, -d.x))) + max(pt - 0.55, 0.0) * 0.12) * step(-0.12, pt) * step(pt, 0.76);
	c = mix(c, cor * 1.4, nd);
	return mix(c, vec3(0.03), smoothstep(0.12, 0.09, r));
}
vec3 painel(vec2 uv, mat4 mm) { // três colunas por duas linhas de instrumentos, lidos da própria posição da aeronave
	vec3 fw = -normalize(mm[2].xyz);
	vec3 rt = normalize(mm[0].xyz);
	float roll = asin(clamp(rt.y, -1.0, 1.0));
	float pit = asin(clamp(fw.y, -1.0, 1.0));
	float alt = max(mm[3].y, 0.0) * 3.281;
	vec2 g = vec2(uv.x * 3.0, (1.0 - uv.y) * 2.0);
	ivec2 id = ivec2(floor(g));
	vec2 p = (fract(g) - 0.5) * 2.25;
	vec3 lz = mix(vec3(0.85, 0.88, 0.80), vec3(0.35, 0.95, 0.55), g_night);
	vec3 c = vec3(0.020, 0.021, 0.024);
	if (length(p) < 1.0) {
		if (id.y == 0 && id.x == 1) { // horizonte artificial
			vec2 q = vec2(p.x * cos(roll) + p.y * sin(roll), -p.x * sin(roll) + p.y * cos(roll));
			float h = q.y + pit * 1.5;
			c = h > 0.0 ? vec3(0.06, 0.30, 0.62) : vec3(0.32, 0.17, 0.05);
			c = mix(c, vec3(0.9), step(abs(h), 0.022));
			c = mix(c, vec3(0.8), step(abs(fract(h * 4.0) - 0.5), 0.05) * step(abs(q.x), 0.22));
			c = mix(c, vec3(1.0, 0.62, 0.05), step(abs(p.y), 0.045) * step(0.25, abs(p.x)) * step(abs(p.x), 0.62) + step(length(p), 0.06));
			c = mix(c, vec3(0.03), smoothstep(0.86, 0.92, length(p)));
		}
		else if (id.y == 0 && id.x == 0) { c = relogio(p, state.w * 5.2 - 2.4, lz); }
		else if (id.y == 0) { c = relogio(p, alt / 1000.0 * 6.28318, lz); c = mix(c, vec3(1.0, 0.6, 0.1), step(abs(dot(p, vec2(cos(alt / 1591.5), -sin(alt / 1591.5)))), 0.05) * step(0.0, dot(p, vec2(sin(alt / 1591.5), cos(alt / 1591.5)))) * step(length(p), 0.45)); }
		else if (id.x == 0) { c = relogio(p, roll * 1.2, lz); }
		else if (id.x == 1) { c = relogio(p, atan(fw.x, -fw.z), vec3(1.0, 0.75, 0.2)); }
		else { c = relogio(p, clamp(pit * 3.0, -2.3, 2.3) - 1.57, lz); }
	}
	return c;
}
void aero_regiao(inout vec3 c, inout vec3 em, inout float ro, inout float sp, vec3 sk, float nv, vec2 uv, mat4 mm) {
	if (reg == 30) { // luzes de navegação: alfa 1 fixa, 0,5 estroboscópio, 0,25 farol anticolisão
		float t = fract(g_time * 0.85);
		float l = vcol.a > 0.75 ? 1.0 : (vcol.a > 0.4 ? step(t, 0.04) + step(abs(t - 0.13), 0.02) : smoothstep(0.35, 0.0, abs(fract(g_time * 0.6) - 0.5)));
		c = vcol.rgb * 0.4;
		em = vcol.rgb * l * mix(0.9, 2.0, g_night) + sk * 0.05;
		ro = 0.2;
	} else if (reg == 31) { // painel de instrumentos
		vec3 q = painel(uv, mm);
		c = q * 0.6;
		em = q * mix(0.25, 0.85, g_night);
		ro = 0.35;
	} else if (reg == 32) { // ventoinha do turbofan
		vec2 p = lp.xy - ctr;
		float r = length(p);
		float a = atan(p.y, p.x) + state.x * 1.0;
		float bl = abs(fract(a / 6.28318 * 22.0 + r * 1.2) - 0.5);
		float sw = smoothstep(0.35, 0.8, whl.z);
		c = mix(vec3(0.06, 0.065, 0.07) * smoothstep(0.08, 0.30, bl), vec3(0.028), sw);
		c = mix(c, vec3(0.5), step(r, vcol.r * 1.28) * step(0.0, sin(a - r * 9.0)));
		em = sk * 0.06;
		ro = 0.4;
	} else if (reg == 33) { // bocal quente
		float q = whl.w;
		c = mix(vec3(0.10, 0.085, 0.075), vec3(0.03), smoothstep(0.2, 0.9, texture(noise_tex, lp.xz * 0.8).r));
		em = sk * 0.10 + mix(vec3(0.0), vec3(1.6, 0.55, 0.14), q * vcol.r) ;
		ro = 0.42;
	} else if (reg == 34) { // janelas de passageiros, acesas à noite
		float x = lp.z / 0.54;
		float h = hash2(floor(vec2(x, x)) + paint.rg * 31.0);
		vec2 q = vec2(abs(fract(x) - 0.5) * 0.54, abs(uv.y - 0.5) * 0.50);
		float d = length(max(q - vec2(0.045, 0.085), 0.0)) - 0.075;
		float w = fwidth(lp.z) + 0.003;
		float win = mix(smoothstep(w, -w, d), 0.34, smoothstep(0.10, 0.42, w));
		float mo = smoothstep(0.035 + w, 0.030, abs(d)) * (1.0 - win);
		c = mix(paint2.rgb * (1.0 - mo * 0.25), vec3(0.012, 0.014, 0.018), win);
		em = sk * mix(0.045 + 0.7 * pow(1.0 - nv, 5.0), 0.10 + 0.6 * pow(1.0 - nv, 4.0), win) + vec3(1.0, 0.80, 0.52) * g_night * step(0.25, h) * 0.8 * win;
		ro = mix(0.24, 0.08, win);
	} else if (reg == 35) { // metal polido escovado (bordas de ataque, carenagens de motor)
		c = vec3(0.45, 0.46, 0.48) * vcol.rgb;
		em = sk * mix(0.30, 0.8, pow(1.0 - nv, 3.0)) * vcol.rgb;
		ro = 0.25;
		sp = 0.8;
	} else { // vime e madeira
		float g = texture(noise_tex, lp.zy * vec2(2.5, 9.0)).r;
		c = vcol.rgb * (0.65 + 0.7 * g);
		ro = 0.8;
	}
}
#endif
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	float nv = max(dot(n, v), 0.0);
	vec3 r = reflect(-v, n);
	vec3 sk = r.y > 0.0 ? sky_grad(r) : mix(g_sky_hor.rgb * 0.75, vec3(0.03), smoothstep(0.0, -0.25, r.y));
	if (detailed) {
		// silhueta de cidade + neon passando no reflexo
		float az = atan(r.z, r.x) * 5.0 + (wp.x + wp.z) * 0.05;
		float bh = hash1(floor(az * 1.7)) * 0.42;
		float b = smoothstep(bh + 0.10, bh - 0.10, r.y) * smoothstep(-0.06, 0.02, r.y) * mix(0.45, 1.0, g_night);
		vec3 nc = mix(vec3(1.0, 0.1, 0.5), vec3(0.05, 0.7, 1.0), step(0.5, hash1(floor(az * 1.7) + 3.0)));
		sk = mix(sk, mix(g_sky_hor.rgb * 0.3, nc * 0.9 * step(0.5, hash1(floor(az * 1.7) + 9.0)), g_night), b * 0.8);
	}
	vec3 c = vcol.rgb;
	vec3 em = vec3(0.0);
	float ro = 0.6;
	float sp = 0.5;
#ifdef AERO
	if (reg == 0 || reg == 11 || reg == 21) {
		float linha = 0.0;
		c = aero_tinta(c, linha);
		if (reg == 21) { // letras pintadas direto na chapa
			float t = texture(sign_tex, UV).r;
			float w = fwidth(t) + 0.02;
			vec3 tk = vcol.a > 0.75 ? vec3(0.02, 0.022, 0.03) : (vcol.a > 0.4 ? vec3(0.92) : paint.rgb);
			c = mix(c, tk, mix(smoothstep(0.5 - w, 0.5 + w, t), 0.22, smoothstep(0.25, 0.60, w)));
		}
#else
	if (reg == 0 || reg == 11) {
		c = reg == 0 ? paint.rgb : paint2.rgb;
		if (reg == 0 && vcol.a < 0.9) { // faixa de outra cor: portas da polícia, saia-e-blusa, madeira
			bool in_ = lp.z > vcol.r * 8.0 - 4.0 && lp.z < vcol.g * 8.0 - 4.0;
			float yl = lp.y - vcol.b * 3.0;
			if (vcol.a < 0.4) { c = yl > 0.0 ? paint2.rgb : c; }
			else if (vcol.a < 0.6) { c = in_ && yl < 0.0 ? paint2.rgb : c; }
			else if (in_ && yl < 0.0 && lp.y > 0.42) {
				float g = texture(noise_tex, lp.zy * vec2(0.25, 3.5)).r;
				float fr_ = step(0.44, abs(fract(lp.z * 1.25) - 0.5)) + step(-0.05, yl) + step(lp.y, 0.47);
				c = mix(vec3(0.20, 0.075, 0.025), vec3(0.42, 0.20, 0.07), g) * (fr_ > 0.5 ? 1.7 : 0.8);
			}
		}
#endif
		float fr = 0.045 + 0.80 * pow(1.0 - nv, 5.0);
		// metálico: mais claro de frente, mais fundo de lado; poeira junto ao chão
		c = mix(c * 1.12, c * 0.50, pow(1.0 - nv, 1.6) * 0.75);
#ifdef AERO
		fr *= 0.55 + 0.45 * vcol.g;
		c *= 1.0 - linha * 0.42;
		fr *= 1.0 - linha * 0.8;
		if (detailed) {
			float dirt = texture(noise_tex, lp.zy * vec2(0.35, 0.5) + lp.x * 0.3).r;
			float dust_ = smoothstep(0.35, 0.75, dirt) * 0.10;
#else
		if (detailed) {
			float dirt = texture(noise_tex, lp.zy * vec2(0.35, 0.5) + lp.x * 0.3).r;
			float dust_ = smoothstep(0.62, 0.20, lp.y) * smoothstep(0.25, 0.75, dirt + 0.15) * 0.55;
#endif
			c = mix(c, vec3(0.16, 0.13, 0.10), dust_);
			fr *= 1.0 - dust_;
			c = mix(c, vec3(0.045, 0.04, 0.035), fx.y * smoothstep(0.35, 0.65, dirt) * 0.85);
		}
		em = sk * fr * (1.0 - fx.y * 0.8);
		ro = 0.24;
		sp = 0.6;
	} else if (reg == 1) {
		c = vec3(0.010, 0.012, 0.014);
		float fr = 0.09 + 0.86 * pow(1.0 - nv, 4.0);
		if (detailed && vcol.a < 0.9) {
			vec3 ld = normalize(lp - lcam);
			em = cabin(lp, ld, vcol.rgb, ctr, -v) * vec3(0.66, 0.72, 0.70) * (1.0 - fr) + sk * fr;
		} else {
			em = sk * (0.13 + 0.75 * pow(1.0 - nv, 4.0));
		}
		// trinca com dano
		em += vec3(0.35) * step(0.93, fract(texture(noise_tex, lp.zy * 0.9 + lp.x).r * 9.0)) * step(0.35, fx.y);
		ro = 0.06;
	} else if (reg == 2 || reg >= 12 && reg <= 13) {
		c = reg == 2 ? vec3(0.026) : vec3(0.014);
		em = sk * (0.02 + 0.16 * pow(1.0 - nv, 4.0));
		ro = 0.55;
	} else if (reg == 6) {
		c = vec3(0.020);
		if (detailed) {
			vec2 p = lp.yz - ctr.yx;
			float rad = length(p) / max(ctr.y, 0.1);
			float an = atan(p.x, p.y) * 9.0;
			float tread = smoothstep(0.945, 0.965, rad);
			float gx = abs(fract(lp.x * 17.0) - 0.5);
			float groove = max(step(0.41, gx), step(0.40, abs(fract(an + abs(gx) * 0.8 * sign(lp.x)) - 0.5)));
			c = mix(c * (1.0 + 0.8 * step(0.45, abs(fract(rad * 26.0) - 0.5))), mix(vec3(0.030), vec3(0.004), groove), tread);
			c = mix(c, vec3(0.10, 0.085, 0.07), 0.16 * texture(noise_tex, p * 0.7).r);
		}
		ro = 0.88;
		sp = 0.2;
	} else if (reg == 3) {
		c = vec3(0.42) * vcol.rgb;
		em = sk * mix(0.62, 0.95, pow(1.0 - nv, 3.0)) * vcol.rgb;
		ro = 0.14;
		sp = 0.8;
	} else if (reg == 7) {
		c = vec3(0.50) * vcol.rgb;
		em = sk * mix(0.36, 0.7, pow(1.0 - nv, 3.0)) * vcol.rgb;
		ro = 0.26;
		sp = 0.7;
	} else if (reg == 15) {
		vec2 p = lp.yz - ctr.yx;
		float rad = length(p) * 90.0;
		float hole = step(0.80, abs(fract(atan(p.x, p.y) * 2.865 + rad * 0.09) * 2.0 - 1.0)) * step(0.55, abs(fract(rad * 0.24) * 2.0 - 1.0));
		c = mix(vec3(0.22, 0.21, 0.20) * (0.85 + 0.3 * fract(rad)), vec3(0.01), hole);
		em = sk * 0.10 * (1.0 - hole);
		ro = 0.35;
	} else if (reg == 16) {
		em = sk * 0.06;
		ro = 0.35;
	} else if (reg == 17) {
		c = vec3(0.004);
		ro = 0.95;
		sp = 0.05;
	} else if (reg == 4) {
		c = vec3(0.55);
		em = vec3(1.0, 0.93, 0.80) * state.z * 2.1 + sk * 0.42 + 0.04;
		ro = 0.1;
	} else if (reg == 5) {
		float cell = 0.72 + 0.28 * step(0.18, fract(lp.x * 42.0)) * step(0.18, fract(lp.y * 42.0));
		c = vec3(0.34, 0.008, 0.010) * cell;
		em = vec3(1.0, 0.035, 0.02) * (0.05 + state.z * 0.85 + state.w * 1.9) * cell + sk * (0.05 + 0.5 * pow(1.0 - nv, 4.0));
		ro = 0.15;
	} else if (reg == 18) {
		c = vec3(0.55, 0.20, 0.01);
		em = vec3(1.0, 0.42, 0.04) * (0.05 + state.z * 0.55) + sk * 0.06;
		ro = 0.2;
	} else if (reg == 9) {
		c = vec3(0.4, 0.02, 0.02);
		em = vec3(1.0, 0.04, 0.05) * fx.x * 2.0 * step(0.5, fract(g_time * 2.6)) + sk * 0.08;
	} else if (reg == 10) {
		c = vec3(0.02, 0.05, 0.4);
		em = vec3(0.05, 0.2, 1.0) * fx.x * 2.0 * step(0.5, fract(g_time * 2.6 + 0.5)) + sk * 0.08;
	} else if (reg == 14) { // placa padrão Mercosul: 7 caracteres do atlas, tarja azul
		float id = 48.0 + floor(hash2(paint.rb * 57.0 + paint.g * 13.0) * 15.99);
		float t = UV.y > 0.24 ? texture(sign_tex, (vec2(mod(id, 4.0), floor(id / 4.0)) + clamp(vec2(UV.x * 0.92 + 0.04, (UV.y - 0.24) / 0.76), 0.02, 0.98)) / vec2(4.0, 16.0)).r : 0.0;
		float w = fwidth(t) + 0.03;
		c = mix(vec3(0.62), vec3(0.015), smoothstep(0.5 - w, 0.5 + w, t));
		c = UV.y < 0.22 ? vec3(0.01, 0.05, 0.32) : c;
		em = c * 0.35 * state.z * g_night;
		ro = 0.45;
	} else if (reg == 20) {
		vec2 p = (abs(n.y) > 0.7 ? lp.xz : lp.xy) * vec2(34.0, 34.0);
		p.x += step(1.0, mod(p.y, 2.0)) * 0.5;
		vec2 f = abs(fract(p) - 0.5);
		float fw = clamp(fwidth(p.y) * 1.5, 0.0, 1.0);
		float bar = mix(smoothstep(0.30, 0.38, max(f.x, f.y)), 0.4, fw);
		c = mix(vec3(0.004), vec3(0.045), bar);
		em = sk * 0.07 * bar;
		ro = 0.45;
	} else if (reg == 21) { // adesivo
		float t = texture(sign_tex, UV).r;
		float w = fwidth(t) + 0.02;
		float k = smoothstep(0.5 - w, 0.5 + w, t);
		vec3 ink = vcol.rgb;
		if (vcol.a < 0.15) { c = vec3(0.01); em = ink * k * 1.4; }
		else if (vcol.a < 0.3) { c = mix(vec3(0.85, 0.80, 0.55), ink, k); em = c * (1.0 - k) * (0.1 + 0.9 * state.z); }
		else {
			c = mix(vcol.a < 0.55 ? paint.rgb : paint2.rgb, ink, k);
			em = sk * (0.04 + 0.6 * pow(1.0 - nv, 5.0));
			ro = 0.28;
		}
#ifdef AERO
	} else if (reg >= 30) {
		aero_regiao(c, em, ro, sp, sk, nv, UV, MODEL_MATRIX);
#endif
	} else if (reg == 8) {
		int id = det_id(vcol.a);
		if (detailed && id >= 0) {
			vec2 uv;
			vec3 t;
			vec3 b;
			det_axis(lp, wn, uv, t, b);
			uv *= DET_S[id] * 2.0;
			c *= det_tone(uv, float(id));
			n = det_bend(n, t, b, det_xy(uv, float(id)), 0.16);
			NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
		}
#ifdef AERO
		em = c * mix(g_sky_hor.rgb * 0.34, vec3(0.16, 0.11, 0.07), g_night);
#endif
		ro = 0.7;
		sp = 0.3;
	}
	ALBEDO = c;
	EMISSION = em + c * vec3(0.04, 0.04, 0.09) * g_night;
	ROUGHNESS = ro;
	METALLIC = 0.0;
	SPECULAR = sp;
}
