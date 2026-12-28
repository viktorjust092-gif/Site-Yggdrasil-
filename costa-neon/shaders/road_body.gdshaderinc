// Asfalto: UV.x = lateral (m), UV.y = longitudinal (m), UV2.x = distância ao cruzamento, UV2.y = densidade urbana
// COLOR.r: 1 avenida com faixas; 0.4 rua secundária; 0.3 rua de paralelepípedo; 0.22 cruzamento de paralelepípedo; 0 liso
// COLOR.g = meia largura/10, COLOR.ba = direção da via
#include "common.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
#include "detail.gdshaderinc"
uniform bool detailed = true;
varying vec3 wp;
varying flat vec2 rdir;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rdir = COLOR.ba * 2.0 - 1.0;
}

float line_aa(float d, float hw) {
	float w = fwidth(d) + 0.004;
	return clamp((hw - abs(d)) / w + 0.5, 0.0, 1.0) * clamp(hw * 2.0 / w, 0.0, 1.0);
}

#ifdef WET
vec3 neon_col(float h) {
	vec3 a = vec3(1.0, 0.08, 0.55);
	vec3 b = vec3(0.05, 0.85, 1.0);
	vec3 c = vec3(1.0, 0.5, 0.08);
	vec3 d = vec3(0.45, 0.15, 1.0);
	return h < 0.3 ? a : (h < 0.58 ? b : (h < 0.8 ? c : d));
}
// reflexo "box-projected": intersecta o raio com o plano das fachadas e avalia letreiros/janelas procedurais
vec3 street_reflection(vec3 r, float lat, float along, float urban, vec3 base_sky) {
	vec2 rlat2 = vec2(-rdir.y, rdir.x);
	float rl = dot(r.xz, rlat2);
	float rt = dot(r.xz, rdir);
	float side = rl > 0.0 ? 1.0 : -1.0;
	float t = max(12.5 - side * lat, 1.0) / max(abs(rl), 0.04);
	float hy = t * r.y;
	float hz = along + t * rt;
	float cell = floor(hz / 11.0);
	float h = hash2(vec2(cell, side * 7.0 + floor(wp.x / 480.0) + floor(wp.z / 480.0) * 3.0));
	float top = (6.0 + h * 26.0) * urban;
	float wall = smoothstep(top + 2.0, top - 2.0, hy) * step(0.12, urban) * smoothstep(140.0, 60.0, t);
	float fz = fract(hz / 11.0);
	vec3 wallc = mix(g_sky_hor.rgb * 0.32, vec3(0.02, 0.018, 0.035), g_night);
	float sign_m = smoothstep(0.08, 0.2, fz) * smoothstep(0.92, 0.75, fz) * smoothstep(1.4, 2.6, hy) * smoothstep(6.5, 4.0, hy);
	wallc += neon_col(fract(h * 7.3)) * sign_m * 2.6 * g_night * step(0.3, h);
	float win = step(0.5, fract(hz * 0.31)) * step(0.45, fract(hy * 0.3)) * step(0.62, hash2(floor(vec2(hz * 0.31, hy * 0.3)) + side));
	wallc += vec3(1.0, 0.72, 0.38) * win * 0.5 * g_night * step(6.0, hy);
	// lâmpadas dos postes (a cada 30 m)
	float lz = fract(along / 30.0 + t * rt / 30.0) - 0.5;
	float lamp = exp(-lz * lz * 900.0) * exp(-pow((hy - 7.2) * 0.45, 2.0));
	wallc += vec3(1.0, 0.75, 0.42) * lamp * 5.0 * g_night;
	return mix(base_sky, wallc, wall);
}
#endif

void fragment() {
	float lat = UV.x;
	float hw = COLOR.g * 10.0;
	float n1 = texture(noise_tex, wp.xz * 0.013).r;
	float n2 = texture(noise_tex, wp.xz * 0.11 + 0.37).r;
	vec2 duv = wp.xz * 0.4;
	float tone = detailed ? det_tone(duv, D_ASFALTO) : 1.0;
	vec2 dn = detailed ? det_xy(duv, D_ASFALTO) : vec2(0.0);
	float fine = clamp(tone * 0.5, 0.0, 1.0);
	bool pedra = COLOR.r > 0.15 && COLOR.r < 0.35;
	bool rua = COLOR.r > 0.25 && COLOR.r < 0.5;
	if (pedra) { // paralelepípedos atravessados na pista
		vec2 pv = vec2(UV.x, UV.y) * 0.9;
		tone = detailed ? det_tone(pv, D_PEDRA) : 1.0;
		vec2 pn = detailed ? det_xy(pv, D_PEDRA) : vec2(0.0);
		dn = COLOR.b > 0.75 ? vec2(-pn.y, pn.x) : pn;
		fine = clamp(tone * 0.6, 0.0, 1.0);
	}
	vec3 col = mix(vec3(0.072, 0.073, 0.080), vec3(0.150, 0.146, 0.146), n2) * tone;
	if (pedra) { col = mix(vec3(0.17, 0.155, 0.145), vec3(0.29, 0.27, 0.25), n2) * tone; }
	// remendos retangulares
	vec2 pc = floor(vec2(UV.x / 3.5, UV.y / 9.0));
	float ph = hash2(pc + floor(wp.xz / 240.0));
	vec2 pf = fract(vec2(UV.x / 3.5, UV.y / 9.0));
	float patch_m = (pedra ? 0.0 : step(0.84, ph)) * step(0.12, pf.x) * step(pf.x, 0.85) * step(0.2, pf.y) * step(pf.y, 0.62 + ph * 0.2);
	col *= mix(1.0, 0.68, patch_m);
	// desgaste das trilhas de pneu
	float track = exp(-pow(abs(abs(abs(lat) - 3.5) - 1.75) - 0.75, 2.0) * 9.0);
	col *= 1.0 - track * 0.16;
	float paint = 0.0;
	vec3 pcol = vec3(0.72);
	float dcross = UV2.x;
	if (COLOR.r > 0.5) {
		float after = step(6.2, dcross);
		float dash = step(fract(UV.y / 6.0), 0.5);
		float yel = max(line_aa(lat - 0.16, 0.06), line_aa(lat + 0.16, 0.06)) * after;
		float wh = line_aa(abs(lat) - 3.5, 0.06) * dash * after + line_aa(abs(lat) - (hw - 0.35), 0.06) * after;
		float zebra = step(1.0, dcross) * step(dcross, 4.0) * step(fract(lat / 1.1), 0.52) * step(abs(lat), hw - 0.4);
		float stopl = step(4.9, dcross) * step(dcross, 5.35) * step(abs(lat), hw - 0.4);
		paint = max(max(yel, wh), max(zebra, stopl * 0.9));
		pcol = mix(vec3(0.70, 0.70, 0.68), vec3(0.78, 0.52, 0.07), step(0.5, yel));
	}
	else if (rua) { // faixa de pedestre e retenção na boca da rua
		paint = step(0.9, dcross) * step(dcross, 3.1) * step(fract(lat / 1.0 + 0.24), 0.52) * step(abs(lat), hw - 0.2);
		paint = max(paint, step(3.9, dcross) * step(dcross, 4.25) * step(abs(lat), hw - 0.3) * 0.9);
	}
	paint *= 0.6 + 0.4 * smoothstep(0.25, 0.6, n2);
	paint *= smoothstep(0.42, 0.62, tone); // a tinta falha nas trincas e entre a brita
	col = mix(col, pcol, paint);
	float bump = mix(0.75, 0.40, paint);
	// tampas de bueiro no eixo das faixas e grelhas junto ao meio-fio
	if (COLOR.r > 0.5) {
		float row = floor(UV.y / 34.0);
		float hh = hash2(vec2(row, floor(wp.x / 480.0) * 3.0 + floor(wp.z / 480.0)));
		vec2 mp = vec2(abs(lat) - 1.8, (fract(UV.y / 34.0) - 0.3 - 0.4 * hh) * 34.0);
		float mr = length(mp);
		if (mr < 0.46 && sign(lat) == sign(hh - 0.5) && dcross > 8.0) {
			vec2 q = abs(fract(mp * 9.0) - 0.5);
			float plate = smoothstep(0.40, 0.385, mr);
			float grid = step(0.32, max(q.x, q.y)) * smoothstep(0.34, 0.33, mr);
			col = mix(vec3(0.02), vec3(0.17, 0.155, 0.14) * (0.65 + 0.5 * grid) * (0.7 + 0.5 * n2), plate);
			dn = mix(normalize(mp + 0.0001) * smoothstep(0.03, 0.0, abs(mr - 0.42)), (fract(mp * 9.0) - 0.5) * grid * 0.6, plate);
			bump = 1.0;
		}
		vec2 gp = vec2(abs(lat) - (hw - 0.28), (fract(UV.y / 27.0) - 0.5) * 27.0);
		if (abs(gp.x) < 0.24 && abs(gp.y) < 0.45 && dcross > 8.0) {
			float bar = step(0.42, fract(gp.y * 9.0));
			col = mix(vec3(0.004), vec3(0.13, 0.12, 0.115), max(bar, step(0.19, abs(gp.x)) + step(0.41, abs(gp.y))));
			dn = vec2(0.0);
		}
	}
	ROUGHNESS = mix(0.84, 0.62, fine);
	SPECULAR = 0.35;
#ifdef WET
	float gutter = smoothstep(hw - 2.2, hw, abs(lat)) * 0.14 * step(0.25, COLOR.r);
	float wt = g_wet * mix(0.22, 1.0, smoothstep(0.06, 0.2, UV2.y)); // rodovia e pista drenam melhor
	float pud = smoothstep(0.60, 0.68, n1 * 0.72 + n2 * 0.26 + gutter + wt * 0.14) * step(0.05, g_wet) * mix(0.35, 1.0, smoothstep(0.06, 0.2, UV2.y));
	float damp = wt * smoothstep(0.32, 0.66, n1 + n2 * 0.3);
	col *= mix(1.0, 0.60, max(damp, pud));
	vec3 view_w = normalize(CAMERA_POSITION_WORLD - wp);
	vec2 rp = wp.xz * 0.9 + n2 * 2.0;
	vec2 rip = vec2(sin(rp.x * 3.1 + g_time * 1.3) + sin(rp.y * 4.3 - g_time), cos(rp.y * 2.9 + g_time * 1.1) + sin(rp.x * 5.1 + g_time * 0.7)) * 0.5;
	float dist = length(CAMERA_POSITION_WORLD - wp);
	float nk = 1.0 / (1.0 + dist * 0.05);
	vec3 nrm = normalize(vec3(mix(vec2(dn.x, -dn.y) * 0.20 * nk, rip * 0.016, pud), 1.0)).xzy;
	vec3 r = reflect(-view_w, nrm);
	r.y = abs(r.y);
	float nv = clamp(view_w.y, 0.0, 1.0);
	float fres = 0.035 + 0.965 * pow(1.0 - nv, 5.0);
	vec3 refl = street_reflection(r, lat, UV.y, UV2.y, sky_grad(r));
	float k = max(pud * 0.95, damp * 0.36) * g_reflect;
	EMISSION = refl * fres * k;
	ROUGHNESS = mix(ROUGHNESS, 0.12, pud * g_reflect);
	bump *= 1.0 - pud * 0.96;
#endif
	// dn.y aponta para -Z do mundo
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(dn.x * bump, 1.0, -dn.y * bump)), 0.0)).xyz);
	ALBEDO = col;
}
