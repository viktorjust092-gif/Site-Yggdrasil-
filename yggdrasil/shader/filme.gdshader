// Passada final: amplia a cena, alisa serrilhado (FXAA), soma os feixes de luz e aplica a cor de cinema. Le texturas prontas, sem copiar a tela.
shader_type canvas_item;
uniform sampler2D tela : repeat_disable, filter_linear; uniform sampler2D ar : repeat_disable, filter_linear; uniform vec2 px = vec2(0.001); uniform float com_ar = 1.0;
uniform vec3 sombra = vec3(0.4, 0.46, 0.62); uniform vec3 luz = vec3(0.66, 0.52, 0.36); uniform float sat = 1.05; uniform float dor = 0.0; uniform float barra = 0.0; uniform float preto = 0.0; uniform float clar = 0.0; uniform bool rico = true;
vec3 liso(vec2 u) {
	const vec3 L = vec3(0.299, 0.587, 0.114); vec3 m = textureLod(tela, u, 0.0).rgb; vec4 q = vec4(dot(textureLod(tela, u - px, 0.0).rgb, L), dot(textureLod(tela, u + vec2(px.x, -px.y), 0.0).rgb, L), dot(textureLod(tela, u + vec2(-px.x, px.y), 0.0).rgb, L), dot(textureLod(tela, u + px, 0.0).rgb, L));
	float lm = dot(m, L), mn = min(lm, min(min(q.x, q.y), min(q.z, q.w))), mx = max(lm, max(max(q.x, q.y), max(q.z, q.w))); if (mx - mn < max(0.04, mx * 0.12)) return m;
	vec2 d = vec2(-((q.x + q.y) - (q.z + q.w)), (q.x + q.z) - (q.y + q.w)); d = clamp(d / (min(abs(d.x), abs(d.y)) + max((q.x + q.y + q.z + q.w) * 0.03125, 0.0078)), vec2(-6.0), vec2(6.0)) * px;
	vec3 a = 0.5 * (textureLod(tela, u - d * 0.1667, 0.0).rgb + textureLod(tela, u + d * 0.1667, 0.0).rgb), b = a * 0.5 + 0.25 * (textureLod(tela, u - d * 0.5, 0.0).rgb + textureLod(tela, u + d * 0.5, 0.0).rgb); float lb = dot(b, L); return lb < mn || lb > mx ? a : b;
}
void fragment() {
	vec2 uv = UV, d = uv - 0.5; float r2 = dot(d, d); vec3 c = liso(uv);
	if (rico) { c.r = textureLod(tela, uv - d * r2 * 0.010, 0.0).r; c.b = textureLod(tela, uv + d * r2 * 0.010, 0.0).b; }
	if (com_ar > 0.5) { vec4 h = textureLod(ar, uv, 0.0); c = c * (1.0 - h.a) + h.rgb; }
	float l = dot(c, vec3(0.299, 0.587, 0.114)); vec3 g = mix(vec3(l), c, sat * 0.80);
	g += (sombra - 0.45) * 0.34 * (1.0 - smoothstep(0.0, 0.5, l)) * smoothstep(0.0, 0.08, l); g += (luz - 0.5) * 0.30 * smoothstep(0.28, 0.9, l);
	g = clamp(g, 0.0, 1.0); g = mix(g, g * g * (3.0 - 2.0 * g), 0.30); g = g * 0.975 + vec3(0.010, 0.011, 0.016);
	g *= 1.0 - smoothstep(0.12, 0.62, r2) * 0.62; g = mix(g, vec3(g.r * 0.9 + 0.10, g.g * 0.25, g.b * 0.25), dor * smoothstep(0.04, 0.42, r2));
	g += (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)) + fract(TIME * 7.0))) - 0.5) * (rico ? 0.022 : 0.008);
	g += clar; g *= 1.0 - preto; if (min(uv.y, 1.0 - uv.y) < barra * 0.11) g = vec3(0.0); COLOR = vec4(g, 1.0);
}
