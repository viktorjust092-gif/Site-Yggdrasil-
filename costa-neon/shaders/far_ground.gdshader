shader_type spatial;
render_mode diffuse_lambert, specular_disabled, shadows_disabled;
// Terreno além dos chunks. "fina" = 1: grade de 30 m em volta do jogador, em pedaços de uma quadra que somem quando o chunk real entra.
// "fina" = 0: ladrilhos fixos do arquipélago inteiro, rebaixados embaixo da grade fina. Cor, normal e ruas vêm de assets/far.bin.
#include "common.gdshaderinc"
#include "detail.gdshaderinc"
global uniform vec3 g_cam;
uniform bool detailed = true;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D chao_tex : repeat_disable, filter_linear_mipmap;   // areia, mata, terra, lavoura (40 m por texel)
uniform sampler2D rel_tex : repeat_disable, filter_linear_mipmap;    // normal xz, sertão, altura junto ao mar
uniform sampler2D cel_tex : repeat_disable, filter_nearest;          // por quadra: tipo, ruas, altura média, luz
uniform sampler2D mask_tex : repeat_disable, filter_nearest;
uniform vec3 perto = vec3(0.0);                                      // centro e meia largura da grade fina
instance uniform float fina = 0.0;
varying vec3 wp;
void vertex() {
	if (fina > 0.5) {
		if (texelFetch(mask_tex, ivec2(int(UV.x), int(UV.y)), 0).r > 0.5) { VERTEX = vec3(0.0); }
	} else {
		vec2 e = perto.z - abs(VERTEX.xz - perto.xy);
		VERTEX.y -= clamp(min(e.x, e.y) - 25.0, 0.0, 40.0) * 2.0;
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float faixa(float d, float l, float w) { return 1.0 - smoothstep(l - w * 0.5, l + w * 0.5, d); }
void fragment() {
	vec2 mu = (wp.xz + vec2(20000.0, 12800.0)) / vec2(40000.0, 25600.0);
	vec4 ch = texture(chao_tex, mu);
	vec4 rl = texture(rel_tex, mu);
	float dist = distance(g_cam, wp);
	float f = texture(noise_tex, wp.xz * 0.05).r;
	float m = texture(noise_tex, wp.xz * 0.004).r;
	float g2 = texture(noise_tex, wp.xz * 0.0007).r;
	vec3 nw = vec3(rl.r * 2.0 - 1.0, 0.0, rl.g * 2.0 - 1.0);
	nw.y = sqrt(max(1.0 - dot(nw.xz, nw.xz), 0.03));
	// mesmas cores do chão de perto (ground.gdshader)
	vec3 col = mix(mix(vec3(0.075, 0.140, 0.032), vec3(0.172, 0.235, 0.062), f), vec3(0.33, 0.31, 0.12), smoothstep(0.50, 0.76, m * 0.6 + g2 * 0.4) * 0.55);
	vec2 cel = floor(wp.xz / 120.0 + 0.5);
	vec2 aa = max(fwidth(wp.xz), vec2(0.4));
	if (ch.a > 0.02) { // talhões de lavoura
		float par = mod(cel.x + cel.y, 2.0);
		float vazio = step(mod(cel.x * 5.0 + cel.y * 3.0, 4.0), 0.5);
		vec3 lv = mix(vec3(0.135, 0.20, 0.045), vec3(0.24, 0.30, 0.075), par);
		lv = mix(lv, vec3(0.36, 0.27, 0.15), max(vazio, smoothstep(0.55, 0.7, hash2(cel + 3.0)) * 0.6));
		lv *= 0.82 + 0.36 * mix(0.5, step(0.5, fract(wp.x / 8.6)), 1.0 - smoothstep(2.0, 6.0, aa.x)) + 0.2 * (f - 0.5);
		vec2 bd = 60.0 - abs(wp.xz - cel * 120.0);
		lv = mix(lv, vec3(0.38, 0.27, 0.17), faixa(min(bd.x, bd.y), 2.5, max(aa.x, aa.y)) * 0.8);
		col = mix(col, lv, ch.a);
	}
	float campo = clamp(1.0 - ch.r - ch.g - ch.a - ch.b * 1.6, 0.0, 1.0);
	vec3 terra = mix(vec3(0.21, 0.16, 0.115), vec3(0.37, 0.295, 0.22), f * 0.6 + m * 0.4);
	terra = mix(terra, terra * vec3(1.35, 0.78, 0.55), rl.b);
	col = mix(col, mix(vec3(0.034, 0.088, 0.022), vec3(0.092, 0.175, 0.040), clamp(f * 0.6 + m * 0.7 - 0.15, 0.0, 1.0)), ch.g);
	col = mix(col, terra, ch.b);
	col = mix(col, mix(vec3(0.70, 0.55, 0.36), vec3(0.86, 0.72, 0.51), m * 0.7 + f * 0.3) * mix(vec3(1.0), vec3(0.86, 0.60, 0.42), rl.b), ch.r);
	col *= mix(1.0, 0.5, smoothstep(0.15, -1.3, wp.y) * (1.0 - ch.g));
	float rua = 0.0;
	float poste = 0.0;
	float relevo = 1.0;
	vec4 ce = texelFetch(cel_tex, ivec2(clamp(cel + vec2(166.0, 106.0), vec2(0.0), vec2(332.0, 212.0))), 0) * 255.0;
	int tipo = int(ce.r + 0.5);
	if (tipo > 0) {
		int b = int(ce.g + 0.5);
		vec2 p = wp.xz - cel * 120.0;
		vec2 a = abs(p);
		vec3 conc = mix(vec3(0.385, 0.37, 0.355), vec3(0.50, 0.48, 0.45), m);
		float lote = tipo == 1 ? 0.20 : (tipo == 2 ? 0.95 : (tipo == 3 ? 0.45 : (tipo == 4 ? 0.85 : (tipo == 5 ? 0.05 : (tipo == 6 ? 0.75 : 0.0)))));
		vec3 lc = tipo == 6 ? mix(terra, conc * 0.75, 0.45) : conc * 0.8;
		col = mix(col, lc, lote * (0.75 + 0.5 * f));
		// de muito longe os telhados viram a cor média do bairro
		if (tipo != 5 && tipo != 7) { col = mix(col, tipo == 6 ? vec3(0.30, 0.22, 0.18) : vec3(0.36, 0.25, 0.19), 0.5 * smoothstep(6500.0, 9500.0, dist)); }
		if (tipo < 6 && b > 0) {
			bool ax = (b & (p.x > 0.0 ? 1 : 2)) != 0;
			bool az = (b & (p.y > 0.0 ? 4 : 8)) != 0;
			bool sx = (b & (p.x > 0.0 ? 16 : 32)) != 0;
			bool sz = (b & (p.y > 0.0 ? 64 : 128)) != 0;
			float calc = max(ax ? faixa(a.y, 10.6, aa.y) : 0.0, az ? faixa(a.x, 10.6, aa.x) : 0.0);
			calc = max(calc, max(sx ? faixa(60.0 - a.x, 5.5, aa.x) : 0.0, sz ? faixa(60.0 - a.y, 5.5, aa.y) : 0.0));
			rua = max(ax ? faixa(a.y, 7.0, aa.y) : 0.0, az ? faixa(a.x, 7.0, aa.x) : 0.0);
			rua = max(rua, max(sx ? faixa(60.0 - a.x, 3.5, aa.x) : 0.0, sz ? faixa(60.0 - a.y, 3.5, aa.y) : 0.0));
			// clarão dos postes: um a cada 30 m na avenida, um no meio da rua
			vec2 pl = abs(mod(a + 15.0, 30.0) - 15.0);
			pl = mix(exp(-pl * pl / 50.0), vec2(0.42), smoothstep(5.0, 16.0, aa));
			poste = max(ax && a.y < 11.0 ? pl.x : 0.0, az && a.x < 11.0 ? pl.y : 0.0);
			poste = max(poste, max(sx && a.x > 54.0 ? pl.y : 0.0, sz && a.y > 54.0 ? pl.x : 0.0) * 0.6);
			col = mix(col, conc, calc);
			if (tipo == 4 && max(a.x, a.y) < 53.0 && min(a.x, a.y) > 13.0) { // pilhas de contêiner no pátio do porto
				vec2 t = p / vec2(6.4, 13.4);
				vec2 id = floor(t);
				float h = hash2(id + cel * 17.0);
				vec2 e = abs(fract(t) - 0.5);
				float w = max(aa.x / 6.4, aa.y / 13.4);
				float tem = step(0.45, h) * (1.0 - smoothstep(0.40, 0.44 + w, max(e.x, e.y))) * step(hash2(cel + 5.0), 0.7);
				col = mix(col, vec3(0.12) + 0.5 * vec3(fract(h * 7.3), fract(h * 13.1) * 0.7, fract(h * 29.7)), tem * (1.0 - smoothstep(0.3, 1.0, w)));
			}
		}
		relevo = 1.0 - lote;
	}
	float s = ring_s(wp.xz);
	if (abs(s) < 40.0) { rua = max(rua, faixa(abs(s), 7.5, max(aa.x, aa.y))); }
	col = mix(col, vec3(0.060, 0.061, 0.068) + g_sky_hor.rgb * 0.02 * g_wet, rua);
	col = mix(col, vec3(0.05, 0.16, 0.18), smoothstep(-1.5, -5.0, wp.y));
	if (campo > 0.05 && tipo == 0 && wp.y > 0.5) { // árvores soltas no pasto, com a sombra do lado oposto ao sol
		vec2 t = wp.xz / 27.0;
		vec2 id = floor(t);
		float h = hash2(id);
		vec2 c = (fract(t) - 0.5 - (vec2(hash2(id + 7.0), hash2(id + 19.0)) - 0.5) * 0.55) * 27.0;
		float r = 1.8 + 3.4 * hash2(id + 31.0);
		float px = max(aa.x, aa.y);
		float tem = step(h, 0.22 + 0.5 * smoothstep(0.45, 0.62, g2)) * campo * (1.0 - smoothstep(9.0, 24.0, px));
		col = mix(col, col * 0.45, faixa(length(c + g_sun_dir.xz * r * 0.9), r, px + 0.8) * tem * (1.0 - g_night));
		col = mix(col, mix(vec3(0.040, 0.100, 0.026), vec3(0.095, 0.180, 0.040), f), faixa(length(c), r, px + 0.8) * tem);
		col *= 1.0 - 0.10 * campo * smoothstep(9.0, 24.0, px);
	}
	if (detailed && rua < 0.5 && wp.y > -1.0) { // copas de mata, pasto e rocha; duas escalas tortas para não virar grade
		float l = nw.y < 0.80 && ch.g < 0.5 ? D_ROCHA : (ch.g > 0.35 ? D_FOLHAGEM : D_TERRA);
		vec2 uv = wp.xz / 46.0 + vec2(m, g2) * 1.7;
		vec2 u2 = vec2(wp.x * 0.8 - wp.z * 0.6, wp.x * 0.6 + wp.z * 0.8) / 131.0 + vec2(g2, m) * 1.3;
		float q = smoothstep(1500.0, 5000.0, dist) * 0.6 + 0.2;
		col *= mix(1.0, mix(det_tone(uv, l), det_tone(u2, l), q) * mix(0.75, 1.25, m), 0.8 * relevo);
		vec2 dn = mix(det_xy(uv, l), det_xy(u2, l), q) * mix(0.55, 1.5, ch.g) * relevo;
		nw = normalize(nw + vec3(dn.x, 0.0, -dn.y));
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	EMISSION = vec3(1.0, 0.52, 0.20) * (poste * 0.17 + rua * 0.015) * g_night + col * vec3(0.05, 0.06, 0.13) * g_night;
}
