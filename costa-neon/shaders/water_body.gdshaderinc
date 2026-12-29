#include "common.gdshaderinc"
uniform sampler2D wave_n : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D shore_tex : repeat_disable, filter_linear; // distância da costa do arquipélago (R8, 4 m por nível)
varying vec3 wp;
float shore_w(vec2 p) {
	float s = ring_s(p);
	float t = smoothstep(300.0, 500.0, s);
	float d = shore_d(p);
	if (t > 0.0) { d = mix(d, (textureLod(shore_tex, (p + vec2(20000.0, 12800.0)) / vec2(40000.0, 25600.0), 0.0).r * 255.0 - 128.0) * 4.0, t); }
	vec2 q = abs(p - vec2(1250.0, 750.0)) - vec2(100.0, 450.0); // aterro do aeroporto: Terra.AERO
	return min(d, length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 4.0);
}
varying float sd;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sd = shore_w(wp.xz);
	// MESMA fórmula de MapData.wave()
	float amp = 0.12 + 0.30 * smoothstep(10.0, 260.0, sd);
	float h = sin(wp.x * 0.085 + g_time * 1.1) * 0.5 + sin(wp.z * 0.11 - g_time * 0.9) * 0.35 + sin((wp.x + wp.z) * 0.043 + g_time * 0.7) * 0.6;
	VERTEX.y += h * amp;
	wp.y += h * amp;
}
void fragment() {
	float s = shore_w(wp.xz);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float dist = length(CAMERA_POSITION_WORLD - wp);
	vec2 a = texture(wave_n, wp.xz * 0.045 + g_time * vec2(0.012, 0.009)).rg;
	vec2 b = texture(wave_n, wp.xz * 0.017 - g_time * vec2(0.006, -0.008)).rg;
	vec2 nn = (a + b - 1.0);
#ifdef WET
	vec2 c = texture(wave_n, wp.xz * 0.16 + g_time * vec2(-0.03, 0.025)).rg - 0.5;
	nn += c * 0.8 / (1.0 + dist * 0.02);
#endif
	float k = mix(0.55, 0.16, smoothstep(40.0, 500.0, dist));
	vec3 n = normalize(vec3(nn.x * k, 1.0, nn.y * k));
	float depth = clamp(s / 150.0, 0.0, 1.0);
	float day = 1.0 - g_night;
	vec3 lightc = g_sun_col.rgb * max(g_sun_dir.y * 0.8 + 0.25, 0.12) + g_sky_top.rgb * 0.5;
	vec3 shallow = vec3(0.07, 0.55, 0.52);
	vec3 deep = vec3(0.008, 0.10, 0.20);
	vec3 body = mix(shallow, deep, pow(depth, 0.55)) * lightc * mix(0.16, 0.95, day);
	float nv = max(dot(n, v), 0.0);
	float f = 0.02 + 0.98 * pow(1.0 - nv, 5.0);
	vec3 r = reflect(-v, n);
	r.y = abs(r.y);
	vec3 col = mix(body, sky_grad(r), f * 0.9);
	// brilho do sol / lua
	float sp = pow(max(dot(r, g_sun_dir), 0.0), 220.0);
	col += g_sun_col.rgb * sp * mix(3.0, 0.9, g_night);
#ifdef WET
	// brilho das luzes da orla refletido no mar perto da costa
	float nr = texture(noise_tex, vec2(atan(wp.z, wp.x) * 14.0, 0.3)).r;
	col += mix(vec3(1.0, 0.15, 0.6), vec3(0.1, 0.7, 1.0), step(0.5, nr)) * g_night * g_reflect * f * exp(-max(s, 0.0) / 90.0) * (0.35 + nn.x);
#endif
	// espuma na costa: faixas que avançam
	float fn = texture(noise_tex, wp.xz * 0.06 + g_time * 0.01).r;
	float wavef = fract(s / 17.0 + g_time * 0.11 + fn * 0.55);
	float foam = smoothstep(0.80, 0.97, wavef) * smoothstep(46.0, 4.0, s) * smoothstep(0.35, 0.6, fn + 0.12);
	foam = max(foam, smoothstep(5.0, -1.0, s + (fn - 0.5) * 7.0));
	float crest = smoothstep(0.72, 0.86, fn * 0.6 + a.x * 0.5) * 0.18 * smoothstep(60.0, 200.0, s);
	col = mix(col, vec3(0.95) * (lightc * 0.7 + 0.05), clamp(foam * 0.85 + crest, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = clamp(0.5 + s / 34.0 + foam * 0.4 + f * 0.5, 0.0, 1.0) * smoothstep(-14.0, -3.0, s + (fn - 0.5) * 6.0);
}
