shader_type sky;
uniform vec3 low : source_color = vec3(0.10, 0.16, 0.20);
uniform vec3 high : source_color = vec3(0.02, 0.03, 0.06);
uniform vec3 accent : source_color = vec3(0.2, 0.8, 0.9);
float h2(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void sky(){
	vec3 d = EYEDIR;
	vec2 p = d.xz / (abs(d.y) + 0.25);
	float c = n2(p * 2.0 + TIME * 0.03) * 0.6 + n2(p * 5.0 - TIME * 0.05) * 0.4;
	vec3 col = mix(low, high, clamp(d.y * 1.4, 0.0, 1.0));
	col += accent * 0.22 * pow(c, 3.0) + low * c * 0.5;
	float s = step(0.985, h2(vec2(floor(TIME * 6.0), 3.0)));
	col += accent * s * 0.35 * c;
	COLOR = col;
}
