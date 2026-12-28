// Cor de cinema: curva, sombras e luzes separadas por reino, risco anamorfico, vinheta, aberracao e grao.
shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear;
uniform vec3 sombra = vec3(0.4, 0.46, 0.62); uniform vec3 luz = vec3(0.66, 0.52, 0.36); uniform float sat = 1.05; uniform float dor = 0.0; uniform float barra = 0.0; uniform float preto = 0.0; uniform float clar = 0.0; uniform bool rico = true;
void fragment() {
	vec2 uv = SCREEN_UV, d = uv - 0.5; float r2 = dot(d, d); vec3 c;
	if (rico) { c = vec3(texture(tela, uv - d * r2 * 0.010).r, texture(tela, uv).g, texture(tela, uv + d * r2 * 0.010).b); vec3 s = vec3(0.0); for (int i = -6; i <= 6; i++) { if (i == 0) continue; vec3 q = texture(tela, uv + vec2(float(i) * 0.013, 0.0)).rgb; s += q * smoothstep(0.80, 1.0, max(q.r, max(q.g, q.b))) * (1.0 - abs(float(i)) / 7.0); } c += s * vec3(0.05, 0.055, 0.075); }
	else c = texture(tela, uv).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114)); vec3 g = mix(vec3(l), c, sat * 0.80);
	g += (sombra - 0.45) * 0.34 * (1.0 - smoothstep(0.0, 0.5, l)) * smoothstep(0.0, 0.08, l); g += (luz - 0.5) * 0.30 * smoothstep(0.28, 0.9, l);
	g = clamp(g, 0.0, 1.0); g = mix(g, g * g * (3.0 - 2.0 * g), 0.30); g = g * 0.975 + vec3(0.010, 0.011, 0.016);
	g *= 1.0 - smoothstep(0.12, 0.62, r2) * 0.62; g = mix(g, vec3(g.r * 0.9 + 0.10, g.g * 0.25, g.b * 0.25), dor * smoothstep(0.04, 0.42, r2));
	if (rico) g += (fract(sin(dot(uv * 913.0 + fract(TIME) * 71.0, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 0.030;
	g += clar; g *= 1.0 - preto; if (min(uv.y, 1.0 - uv.y) < barra * 0.11) g = vec3(0.0); COLOR = vec4(g, 1.0);
}
