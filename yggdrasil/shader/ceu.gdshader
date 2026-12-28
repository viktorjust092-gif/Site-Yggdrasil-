// Ceu da tela de titulo: sol preso no horizonte e o que sobrou de Yggdrasil.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 sol = vec3(-0.905, 0.06, -0.425); uniform float t = 0.0;
float seg(vec2 p, vec2 a, vec2 b, float ra, float rb) { vec2 q = b - a; float h = clamp(dot(p - a, q) / dot(q, q), 0.0, 1.0); return length(p - a - q * h) - mix(ra, rb, h); }
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(wp - CAMERA_POSITION_WORLD), s = normalize(sol), lado = normalize(cross(vec3(0, 1, 0), s)); float az = atan(dot(d, lado), dot(d, vec3(s.x, 0, s.z))), y = asin(clamp(d.y, -1.0, 1.0));
	vec2 q = vec2(az, y); float h = clamp(y / 0.95, 0.0, 1.0), ds = length((q - vec2(0.0, 0.10)) * vec2(1.0, 1.05));
	vec3 c = mix(vec3(0.80, 0.27, 0.07), vec3(0.16, 0.055, 0.075), smoothstep(0.0, 0.38, h)); c = mix(c, vec3(0.022, 0.018, 0.040), smoothstep(0.25, 0.95, h)); c *= mix(1.0, 0.30, smoothstep(0.2, 1.7, abs(az)));
	float n1 = texture(ruido, vec2(az * 0.42 + t * 0.0012, y * 1.5)).r, n2 = texture(ruido, vec2(az * 0.9 - t * 0.002, y * 3.4 + 0.3)).g, nu = smoothstep(0.42, 0.75, n1 * 0.65 + n2 * 0.35);
	c = mix(c, c * 0.28 + vec3(0.62, 0.20, 0.06) * exp(-ds * 3.2) * 0.55, nu * 0.85);
	c += vec3(1.0, 0.42, 0.12) * exp(-ds * 5.0) * 0.85 + vec3(1.0, 0.75, 0.42) * smoothstep(0.115, 0.105, ds) * 1.9 * (1.0 - 0.45 * nu);
	// tronco queimado, galhos partidos, brasas na casca
	vec2 p = q - vec2(0.17, -0.03); p.x += (texture(ruido, vec2(y * 0.9, 0.2)).r - 0.5) * 0.05; float w = 0.075 + 0.13 * exp(-max(p.y, 0.0) * 7.5) + 0.03 * smoothstep(0.35, 0.62, p.y), f = max(abs(p.x) - w, p.y - 0.60);
	f = min(f, seg(p, vec2(0.02, 0.50), vec2(-0.26, 0.72), 0.045, 0.018)); f = min(f, seg(p, vec2(-0.26, 0.72), vec2(-0.44, 0.76), 0.018, 0.003)); f = min(f, seg(p, vec2(-0.24, 0.70), vec2(-0.31, 0.90), 0.014, 0.002));
	f = min(f, seg(p, vec2(0.03, 0.54), vec2(0.17, 0.82), 0.042, 0.017)); f = min(f, seg(p, vec2(0.17, 0.82), vec2(0.38, 0.93), 0.017, 0.003)); f = min(f, seg(p, vec2(0.15, 0.78), vec2(0.33, 0.77), 0.013, 0.002));
	f = min(f, seg(p, vec2(-0.02, 0.56), vec2(-0.05, 0.92), 0.034, 0.004)); f = min(f, seg(p, vec2(0.05, 0.36), vec2(0.30, 0.52), 0.022, 0.003)); f = min(f, seg(p, vec2(-0.05, 0.30), vec2(-0.24, 0.42), 0.018, 0.002));
	f += (texture(ruido, p * vec2(6.0, 1.6)).g - 0.5) * 0.022; float a = smoothstep(0.006, -0.003, f);
	vec3 k = mix(vec3(0.030, 0.016, 0.022), vec3(0.42, 0.14, 0.05), exp(-max(p.y, 0.0) * 5.0) * 0.75); float v = texture(ruido, p * vec2(9.0, 1.3) + 0.4).b; k += vec3(1.0, 0.25, 0.04) * smoothstep(0.035, 0.0, abs(v - 0.5)) * 0.55 * (0.6 + 0.4 * sin(t * 0.8 + p.y * 20.0)); k += vec3(1.0, 0.45, 0.15) * smoothstep(-0.020, 0.0, f) * 0.55 * smoothstep(0.75, 0.0, ds);
	c = mix(c, k, a); c = mix(c, vec3(0.80, 0.30, 0.09), exp(-max(y, 0.0) * 22.0) * 0.55 * exp(-abs(az) * 0.9)); if (y < 0.0) c = vec3(0.55, 0.20, 0.07) * exp(-abs(az) * 0.9);
	ALBEDO = c;
}
