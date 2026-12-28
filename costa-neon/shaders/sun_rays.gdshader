shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Raios de sol volumétricos: espalha a luz do céu em direção à câmera, recortada por prédios, palmeiras e pessoas.
// Lê níveis borrados da própria imagem HDR, então poucas amostras bastam.
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec2 sun_uv = vec2(0.5);
uniform vec3 sun_col = vec3(1.0, 0.7, 0.4);
uniform float power = 0.0;
uniform float cut = 0.62;        // luminosidade a partir da qual o céu "vaza"
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	float asp = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 d = sun_uv - SCREEN_UV;
	float r = length(d * vec2(asp, 1.0));
	float fall = exp(-r * 1.1);
	vec3 acc = vec3(0.0);
	if (fall * power > 0.004) {
		vec2 st = d * (0.97 / 14.0);
		float j = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		vec2 q = SCREEN_UV + st * j;
		float w = 1.0;
		for (int i = 0; i < 14; i++) {
			vec3 c = textureLod(scr, clamp(q, vec2(0.002), vec2(0.998)), 2.5).rgb;
			vec2 e = (sun_uv - q) * vec2(asp, 1.0);
			float near_sun = exp(-dot(e, e) * 16.0);
			acc += c * smoothstep(cut, cut + 0.5, dot(c, vec3(0.45, 0.45, 0.1))) * near_sun * w;
			w *= 0.94;
			q += st;
		}
		acc *= fall / 5.0;
	}
	ALBEDO = acc * sun_col * power;
}
