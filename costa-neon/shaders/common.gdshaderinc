// Funções compartilhadas: céu analítico (substitui radiance map em tempo real) e costa da ilha.
global uniform float g_time;
global uniform float g_night;
global uniform float g_wet;
global uniform float g_reflect;
global uniform float g_beams;
global uniform vec3 g_sun_dir;
global uniform vec4 g_sun_col : source_color;
global uniform vec4 g_sky_top : source_color;
global uniform vec4 g_sky_hor : source_color;

const float RING = 980.0;

float hash1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec3 sky_grad(vec3 d) {
	float h = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(g_sky_hor.rgb, g_sky_top.rgb, 1.0 - pow(1.0 - h, 3.2));
	float s = max(dot(d, g_sun_dir), 0.0);
	c += g_sun_col.rgb * (pow(s, 6.0) * 0.22 + pow(s, 48.0) * 0.35) * (1.0 - g_night * 0.75);
	return c;
}

// distância aproximada até a avenida costeira (positivo = lado do mar)
float ring_s(vec2 p) {
	vec2 a = abs(p) / RING;
	a *= a;
	a *= a;
	return (sqrt(sqrt(a.x + a.y)) - 1.0) * RING;
}
float beach_w(vec2 p) {
	float e = smoothstep(0.45, 0.9, p.x / max(length(p), 1.0));
	return mix(42.0, 98.0, e);
}
// > 0 : metros além da linha d'água
float shore_d(vec2 p) {
	return ring_s(p) - 16.0 - beach_w(p);
}
