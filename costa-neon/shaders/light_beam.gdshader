shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// Luz volumétrica analítica. O olhar entra num cone (postes, faróis, farol da ilha, disco voador, marcadores), o shader
// acha onde ele sai, soma a luz espalhada em 5 pontos do caminho e modula com poeira em movimento. Sem névoa 3D.
// kind 0: cone unitário apontando para -Y. kind 1: par de faróis para -Z (UV.x = lado).
global uniform float g_beams;
global uniform float g_time;
global uniform float g_night;
instance uniform vec4 beam_color : source_color = vec4(1.0, 0.8, 0.5, 1.0);
instance uniform float strength = 1.0;
instance uniform float night_only = 0.0;
instance uniform float floor_h = 9999.0; // altura da origem acima do chão: a luz para no piso
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform int kind = 0;
uniform float edge_power = 1.3;
uniform float length_power = 1.4;
uniform float near_fade = 1.2;
uniform float far_fade = 420.0;
uniform float pulse = 0.0;
uniform float dust = 0.8;
uniform float dust_scale = 0.11;
uniform bool use_mm_color = false;
uniform bool mm_night = false;
const float R0 = 0.04;
varying vec4 vc;
varying float cam_fade;
varying vec3 lp;
varying vec3 lc;
varying vec3 wp;
varying flat vec2 siz; // raio da base e altura do piso, em metros

vec3 unit_space(vec3 p, float side) {
	if (kind == 0) { return p; }
	float a = -p.z / 11.0;
	return vec3((p.x - side * 0.62 * (1.0 + a)) / 1.7, -a, (p.y + 0.5 * a) / 1.02);
}
void vertex() {
	vc = use_mm_color ? COLOR : vec4(1.0);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 o = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 s2 = vec3(dot(MODEL_MATRIX[0], MODEL_MATRIX[0]), dot(MODEL_MATRIX[1], MODEL_MATRIX[1]), dot(MODEL_MATRIX[2], MODEL_MATRIX[2]));
	vec3 cl = vec3(dot(MODEL_MATRIX[0].xyz, o), dot(MODEL_MATRIX[1].xyz, o), dot(MODEL_MATRIX[2].xyz, o)) / s2;
	lp = unit_space(VERTEX, UV.x);
	lc = unit_space(cl, UV.x);
	float len = kind == 0 ? sqrt(s2.y) : 11.0;
	siz = vec2(kind == 0 ? sqrt(s2.x) : 1.7, MODEL_MATRIX[3].y - floor_h);
	// some quando a câmera encosta no cone; o interior não é desenhado
	float lat = (length(lc.xz) - (R0 + (1.0 - R0) * clamp(-lc.y, 0.0, 1.0))) * siz.x;
	float od = max(lat, max(lc.y, -1.0 - lc.y) * len);
	cam_fade = smoothstep(0.0, near_fade, od) * (1.0 - smoothstep(far_fade * 0.6, far_fade, length(o)));
	float nk = smoothstep(0.25, 0.8, g_night);
	cam_fade *= g_beams * strength * mix(1.0, nk, night_only) * (mm_night ? nk : 1.0);
	if (cam_fade <= 0.002) { VERTEX = vec3(0.0); } // colapsa: nenhum fragmento gerado
}
void fragment() {
	vec3 d = lp - lc;
	float k = 1.0 - R0;
	float y0 = -lp.y;
	float r = R0 + k * y0;
	float a = dot(d.xz, d.xz) - k * k * d.y * d.y;
	float b = dot(lp.xz, d.xz) + r * k * d.y;
	float c = min(dot(lp.xz, lp.xz) - r * r, 0.0);
	float q = b * b - a * c;
	float s = 1000.0;
	if (q > 0.0) {
		float sq = sqrt(q);
		if (a > 0.0) { s = (sq - b) / a; }
		else if (a < 0.0) {
			float s1 = (sq - b) / a;
			float s2 = (-sq - b) / a;
			s = s1 > 0.0001 ? s1 : (s2 > 0.0001 ? s2 : 1000.0);
		}
	}
	if (d.y < -0.00001) { s = min(s, (1.0 - y0) / -d.y); }
	else if (d.y > 0.00001) { s = min(s, y0 / d.y); }
	vec3 wd = wp - CAMERA_POSITION_WORLD;
	if (wd.y < -0.0001) { s = min(s, (wp.y - siz.y) / -wd.y); }
	s = max(s, 0.0);
	float j = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float acc = 0.0;
	for (int i = 0; i < 5; i++) {
		vec3 p = lp + d * (s * (float(i) + j) * 0.2);
		float y = clamp(-p.y, 0.0, 1.0);
		float rr = R0 + k * y;
		float e = max(1.0 - dot(p.xz, p.xz) / (rr * rr), 0.0);
		float fall = pow(1.0 - y, length_power) * (1.0 + 3.0 * exp(-y * 11.0));
		fall *= 1.0 - pulse * (0.5 + 0.5 * sin(y * 22.0 - g_time * 5.0)) * 0.6;
		acc += pow(e, edge_power) * fall / rr;
	}
	acc *= length(wd) * s / siz.x * 0.2;
	vec3 m = wp + wd * s * 0.5;
	float n = texture(noise_tex, vec2(m.x + m.z * 0.6, m.y * 0.8 + m.z * 0.35) * dust_scale + g_time * vec2(0.011, -0.017)).r;
	acc *= mix(1.0, smoothstep(0.22, 0.78, n) * 1.8, dust);
	ALBEDO = beam_color.rgb * vc.rgb * (1.0 - exp(-acc)) * cam_fade * beam_color.a * vc.a;
}
