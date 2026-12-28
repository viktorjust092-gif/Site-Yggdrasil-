// Cor de cinema: curva em S, sombras frias, luzes quentes, vinheta, grao e leve aberracao.
shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear;
uniform vec3 shadow : source_color = vec3(0.36, 0.52, 0.56);
uniform vec3 high : source_color = vec3(0.60, 0.50, 0.40);
uniform float amount = 1.0;
void fragment(){
	vec2 uv = SCREEN_UV; vec2 d = uv - 0.5; float r2 = dot(d, d);
	vec3 c = vec3(texture(scr, uv - d * r2 * 0.006).r, texture(scr, uv).g, texture(scr, uv + d * r2 * 0.006).b);
	c = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(0.80)) * 1.10; c = min(c, mix(c, 1.0 - exp(-c * 1.9), 0.35) + 0.25);
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 g = mix(vec3(l), c, 0.80);
	g += (shadow - 0.5) * 0.30 * (1.0 - smoothstep(0.0, 0.55, l)) * smoothstep(0.0, 0.10, l);
	g += (high - 0.5) * 0.42 * smoothstep(0.35, 0.95, l);
	g = clamp(g, 0.0, 1.0); g = mix(g, g * g * (3.0 - 2.0 * g), 0.42);
	g = g * 0.965 + 0.018;
	g *= 1.0 - smoothstep(0.16, 0.62, r2) * 0.55;
	float n = fract(sin(dot(uv * 913.0 + fract(TIME) * 71.0, vec2(12.9898, 78.233))) * 43758.5453);
	g += (n - 0.5) * 0.028;
	COLOR = vec4(mix(c, g, amount), 1.0);
}
