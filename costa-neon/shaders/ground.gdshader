shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// COLOR: r areia, g grama, b concreto, a terra/rocha. Mistura as duas superfícies mais fortes pela altura do relevo.
#include "common.gdshaderinc"
#include "detail.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform bool detailed = true;
varying vec3 wp;
varying vec3 wn;
varying vec4 wgt;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
	wgt = COLOR;
}
void fragment() {
	float m = texture(noise_tex, wp.xz * 0.017).r;
	float f = texture(noise_tex, wp.xz * 0.23).r;
	vec3 nw = normalize(wn);
	vec4 w = wgt;
	w.g *= 0.55 + f;
	float sombra = min(wgt.r + wgt.g + wgt.b + wgt.a, 1.0); // pesos somando menos que 1: chão de mata
	w /= max(w.r + w.g + w.b + w.a, 0.001);
	float wet = smoothstep(0.15, -1.3, wp.y - 0.25 * sin(g_time * 0.5 + m * 6.0));
	vec3 col[4];
	col[0] = mix(vec3(0.70, 0.55, 0.36), vec3(0.86, 0.72, 0.51), m * 0.7 + f * 0.3) * mix(1.0, 0.50, wet);
	col[1] = mix(mix(vec3(0.075, 0.140, 0.032), vec3(0.172, 0.235, 0.062), f), vec3(0.33, 0.31, 0.12), smoothstep(0.52, 0.76, m) * 0.55);
	// calçadão de pedra portuguesa na orla e em alguns quarteirões do centro
	float rs = ring_s(wp.xz);
	bool port = (rs > 6.0 && rs < 60.0) || (rs < 0.0 && hash2(floor(wp.xz / 240.0 + 0.5) + 7.0) > 0.72);
	col[2] = port ? vec3(0.47, 0.455, 0.43) : mix(vec3(0.385, 0.37, 0.355), vec3(0.50, 0.48, 0.45), m * 0.5 + hash2(floor(wp.xz / 1.5)) * 0.3);
	col[2] *= 1.0 - smoothstep(0.62, 0.8, m) * 0.28 * g_wet;
	col[3] = mix(vec3(0.21, 0.16, 0.115), vec3(0.37, 0.295, 0.22), f * 0.6 + m * 0.4);
	float rough = mix(0.92, 0.35, wet * w.r) - w.b * 0.15 * g_wet;
	vec3 alb;
	if (detailed) {
		vec4 lay = vec4(D_AREIA, D_GRAMA, port ? D_PORTUGUESA : D_PLACAS, nw.y > 0.86 ? D_TERRA : D_ROCHA);
		int a = 0;
		for (int i = 1; i < 4; i++) { if (w[i] > w[a]) { a = i; } }
		int b = a == 0 ? 1 : 0;
		for (int i = 0; i < 4; i++) { if (i != a && w[i] > w[b]) { b = i; } }
		vec2 uv = wp.xz;
		vec3 t = vec3(1.0, 0.0, 0.0);
		vec3 bt = vec3(0.0, 0.0, -1.0);
		if (nw.y < 0.6) {
			bt = vec3(0.0, 1.0, 0.0);
			if (abs(nw.x) > abs(nw.z)) { uv = vec2(wp.z, -wp.y); t = vec3(0.0, 0.0, 1.0); }
			else { uv = vec2(wp.x, -wp.y); }
		}
		uv /= 3.0;
		float ta = det_tone(uv, lay[a]);
		float tb = det_tone(uv, lay[b]);
		// na grama o volume vem do capim 3D: a textura entra mais suave
		if (a == 1) { ta = mix(1.0, ta, 0.55); }
		if (b == 1) { tb = mix(1.0, tb, 0.55); }
		float k = w[b] / (w[a] + w[b]);
		float ha = port && a == 2 ? 1.0 : ta; // ali o tom é desenho, não relevo
		float hb = port && b == 2 ? 1.0 : tb;
		k = clamp(k + (hb - ha) * 0.55 * min(k * 3.0, 1.0), 0.0, 1.0);
		k *= port ? smoothstep(0.18, 0.40, k) : 1.0;
		vec2 d = mix(det_xy(uv, lay[a]), det_xy(uv, lay[b]), k);
		alb = mix(col[a] * ta, col[b] * tb, k);
		nw = det_bend(nw, t, bt, d, (a == 1 ? 0.45 : 0.85) * (1.0 - wet * 0.8));
		rough -= (1.0 - min(ta, 1.0)) * 0.1;
	} else {
		alb = col[0] * w.r + col[1] * w.g + col[2] * w.b + col[3] * w.a;
	}
	alb *= sombra;
	ALBEDO = alb;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ROUGHNESS = rough;
	SPECULAR = 0.25;
	// leve realce azul à noite para não ficar preto
	EMISSION = ALBEDO * vec3(0.05, 0.06, 0.13) * g_night;
}
