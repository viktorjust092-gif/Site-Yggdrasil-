shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Desfoque de movimento por pixel: reconstrói a posição pela profundidade, reprojeta no quadro anterior e
// junta amostras HDR ao longo do caminho percorrido. O veículo (ou a pessoa) do jogador fica nítido.
// Desenhado antes dos outros transparentes; só existe na cena quando há velocidade.
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D dep : hint_depth_texture, repeat_disable, filter_nearest;
uniform mat4 prev_from_cur;      // espaço da câmera atual -> câmera do quadro anterior
uniform mat4 hero_from_view;     // espaço da câmera -> caixa do jogador
uniform vec3 hero_c = vec3(0.0);
uniform vec3 hero_h = vec3(0.0);
uniform vec4 hero_uv = vec4(0.0); // retângulo do jogador na tela: só ali vale testar cada amostra
uniform float shutter = 1.0;
uniform float max_len = 0.055;

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

vec3 view_at(vec2 uv, float d, mat4 inv_p) {
	vec4 v = inv_p * vec4(uv * 2.0 - 1.0, d, 1.0);
	return v.xyz / v.w;
}
bool is_hero(vec3 v) {
	vec3 l = (hero_from_view * vec4(v, 1.0)).xyz - hero_c;
	return all(lessThan(abs(l), hero_h));
}
void fragment() {
	vec2 uv = SCREEN_UV;
	float d = max(textureLod(dep, uv, 0.0).r, 0.0000012); // céu = muito longe
	vec3 v = view_at(uv, d, INV_PROJECTION_MATRIX);
	vec3 c0 = textureLod(scr, uv, 0.0).rgb;
	bool near_hero = all(greaterThan(uv, hero_uv.xy)) && all(lessThan(uv, hero_uv.zw));
	if (near_hero && is_hero(v)) {
		ALBEDO = c0;
	} else {
		vec4 p = PROJECTION_MATRIX * vec4((prev_from_cur * vec4(v, 1.0)).xyz, 1.0);
		vec2 vel = p.w > 0.01 ? (uv - (p.xy / p.w * 0.5 + 0.5)) * shutter : vec2(0.0);
		float asp = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
		float l = length(vel * vec2(asp, 1.0));
		if (l < 0.0016) {
			ALBEDO = c0;
		} else {
			vel *= min(1.0, max_len * asp / l);
			// ruído em gradiente intercalado: troca faixas por grão fino
			float j = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
			vec3 acc = c0;
			vec3 w = vec3(1.0);
			for (int i = 0; i < 8; i++) {
				float t = (float(i) + 0.5 + j) / 8.0 - 0.5;
				vec2 q = clamp(uv + vel * t, vec2(0.001), vec2(0.999));
				if (near_hero || (all(greaterThan(q, hero_uv.xy)) && all(lessThan(q, hero_uv.zw)))) {
					if (is_hero(view_at(q, max(textureLod(dep, q, 0.0).r, 0.0000012), INV_PROJECTION_MATRIX))) { continue; }
				}
				// leve separação de cores nas pontas do rastro, como numa lente real
				vec3 k = vec3(1.0 + t * 0.55, 1.0, 1.0 - t * 0.55);
				acc += textureLod(scr, q, 0.0).rgb * k;
				w += k;
			}
			ALBEDO = acc / w;
		}
	}
}
