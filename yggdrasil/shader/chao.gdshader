// Chao: 8 materiais por bloco (pesos em CUSTOM0 e COLOR, indices empacotados em UV/UV2), mistura por altura, pocas e reflexo.
// Nada de vetor ou varying indexado em laco: compiladores de GPUs moveis podem quebrar com isso.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "comum.gdshaderinc"
uniform sampler2D reflexo : source_color, filter_linear, repeat_disable; uniform float refl = 1.0; uniform vec3 ceu : source_color; uniform float brasa = 0.0;
varying vec3 wp; varying vec3 wn; varying vec4 A; varying vec4 B; varying flat vec4 I; varying flat vec4 J;
#define CAMADA(P, L) if (P > 0.10) { c = textureGrad(g_cor, vec3(uv, L), dx, dy); w = pow(P, 1.3) * pow(0.04 + c.a, 2.4) + 0.0005; col += c.rgb * c.rgb * w; rel += textureGrad(g_rel, vec3(uv, L), dx, dy) * w; alt += c.a * w; sw += w; if (L > 7.5 && L < 8.5) lav = w * (1.0 - smoothstep(0.10, 0.26, c.a)); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; A = CUSTOM0; B = COLOR; vec4 q = vec4(UV, UV2) + 0.01; vec4 hi = floor(q / 32.0); I = floor(q - hi * 32.0); J = hi; }
void fragment() {
	vec3 gn = normalize(wn); vec2 uv = wp.xz; if (gn.y < 0.62) uv = abs(gn.x) > abs(gn.z) ? wp.zy : wp.xy; uv *= 0.235;
	vec2 dx = dFdx(uv), dy = dFdy(uv); vec4 mac = texture(g_ruido, wp.xz / 61.0);
	vec3 col = vec3(0.0); vec4 rel = vec4(0.0); float sw = 0.0, alt = 0.0, lav = 0.0, w; vec4 c;
	CAMADA(A.x, I.x)
	CAMADA(A.y, I.y)
	CAMADA(A.z, I.z)
	CAMADA(A.w, I.w)
	CAMADA(B.x, J.x)
	CAMADA(B.y, J.y)
	CAMADA(B.z, J.z)
	CAMADA(B.w, J.w)
	sw = max(sw, 0.0001); col /= sw; rel /= sw; alt /= sw; lav /= sw;
	col *= mix(0.62, 1.38, mac.r) * mix(vec3(1.08, 1.0, 0.90), vec3(0.92, 1.0, 1.10), mac.g);
	float plano = smoothstep(0.93, 0.985, gn.y), poca = texture(g_ruido, wp.xz / 19.0).b * 0.7 + mac.a * 0.3;
	float lim = 1.02 - g_umi * 0.58; poca = smoothstep(lim, lim + 0.10, poca + (0.45 - alt) * 0.30) * plano;
	float molh = clamp(g_umi * 0.75 + poca, 0.0, 1.0) * plano;
	vec3 t = vec3(rel.x * 2.0 - 1.0, 0.0, rel.y * 2.0 - 1.0);
	t *= 1.35; if (poca > 0.01) { vec2 on = textureLod(g_ruido, wp.xz * 0.21 + g_t * 0.031, 0.0).rg + textureLod(g_ruido, wp.xz * 0.27 - g_t * 0.027, 0.0).gr - 1.0; t = mix(t, vec3(on.x, 0.0, on.y) * 0.06, poca); }
	vec3 n = normalize(gn + t), v = normalize(CAMERA_POSITION_WORLD - wp); float m = mancha(wp); vec3 a = col * rel.w * mix(1.0, 0.52, molh) * mix(0.50, 1.40, m);
	float rug = mix(rel.z, mix(0.42, 0.07, poca), molh), fr = 1.0 - clamp(dot(n, v), 0.0, 1.0); fr *= fr;
	vec3 c1 = ilumina(a, n, v, rug, mix(0.35, 0.62, molh), 0.0, sombra4(wp, 0.12), pontos(wp, n));
	if (molh > 0.02) { vec2 ru = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + t.xz * vec2(0.10, 0.16); vec3 rf = mix(ceu, texture(reflexo, clamp(ru, vec2(0.002), vec2(0.998))).rgb, refl); c1 += rf * (poca * (0.30 + 0.75 * fr) + molh * (1.0 - poca) * 0.16 * (0.3 + alt)); }
	ALBEDO = neblina(c1 + vec3(1.0, 0.24, 0.03) * lav * brasa * (2.2 + 1.2 * sin(g_t * 0.9 + mac.r * 12.0)), wp, CAMERA_POSITION_WORLD);
}
