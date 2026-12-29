shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Peças de fachada e de rua perto da câmera (ver scripts/world/kit.gd). COLOR.a = material; UV2.x = luz própria; UV2.y = 1 usa a tinta da instância.
// UV2.x < 0: fio; o vértice fica no eixo e é aberto na tela com pelo menos um pixel, clareando quando passa da grossura real.
global uniform float g_night;
global uniform vec4 g_sky_hor : source_color;
global uniform vec3 g_cam;
#include "detail.gdshaderinc"
uniform bool detailed = true;
instance uniform float alcance = 55.0;
varying flat vec3 tinta;
varying vec2 e;
varying float fino;
varying vec3 op;
varying vec3 on;
varying flat vec3 ax;
varying flat vec3 ay;
varying flat vec3 az;
void vertex() {
	tinta = pint(INSTANCE_CUSTOM.rgb);
	e = UV2;
	fino = 1.0;
	float d = distance(MODEL_MATRIX[3].xyz, g_cam);
	if (UV2.x < 0.0) {
		vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 t = normalize(mat3(MODEL_MATRIX) * NORMAL);
		vec3 to = p - g_cam;
		float l = length(to);
		vec3 s = normalize(cross(t, to / max(l, 0.01)));
		float fade = 1.0 - smoothstep(alcance * 0.8, alcance, max(l, d - 16.0));
		float px = 1.3 * l / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y); // meia largura de 0,65 pixel
		fino = min(-UV2.x / px, 1.0);
		p += s * UV.x * max(-UV2.x, px) * fade;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
		NORMAL = vec3(0.0, 1.0, 0.0);
	} else {
		float k = 1.0 - smoothstep(alcance * 0.72, alcance * 0.98, d);
		VERTEX = k <= 0.0 ? vec3(0.0) : VERTEX * vec3(1.0, 1.0, k); // nasce achatada na parede
	}
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	op = VERTEX * s;
	on = NORMAL / max(s, vec3(0.0001));
	mat4 mv = MODELVIEW_MATRIX;
	ax = normalize(mv[0].xyz);
	ay = normalize(mv[1].xyz);
	az = normalize(mv[2].xyz);
}
void fragment() {
	vec3 c = COLOR.rgb * mix(vec3(1.0), tinta, e.y);
	int id = det_id(COLOR.a);
	ROUGHNESS = 0.5;
	SPECULAR = 0.4;
	vec3 n = normalize(on);
	if (detailed && id >= 0) {
		vec2 uv;
		vec3 t;
		vec3 b;
		det_axis(op, n, uv, t, b);
		float l = float(id);
		uv *= DET_S[id];
		c *= mix(1.0, det_tone(uv, l), 0.85);
		n = det_bend(n, t, b, det_xy(uv, l), DET_B[id]);
		ROUGHNESS = id == 17 ? 0.42 : 0.8;
	}
	if (e.x > -0.001) { NORMAL = normalize(ax * n.x + ay * n.y + az * n.z); }
	if (e.x < -0.001) { c = mix(g_sky_hor.rgb * 0.75, c, 0.25 + 0.75 * fino); }
	ALBEDO = c;
	EMISSION = c * max(e.x, 0.0) * mix(0.15, 2.4, g_night) + c * vec3(0.045, 0.045, 0.10) * g_night;
}
