shader_type canvas_item;
uniform sampler2D map_tex : filter_linear, repeat_disable;
uniform vec2 center = vec2(0.5);
uniform float rot = 0.0;
uniform float zoom = 0.1;
void fragment() {
	vec2 d = UV - 0.5;
	float r = length(d) * 2.0;
	float c = cos(rot);
	float s = sin(rot);
	vec2 p = center + vec2(d.x * c - d.y * s, d.x * s + d.y * c) * zoom;
	vec3 col = texture(map_tex, p).rgb;
	float ring = smoothstep(0.93, 0.95, r) * smoothstep(1.0, 0.98, r);
	col = mix(col * 0.95, vec3(1.0, 0.25, 0.6), ring);
	COLOR = vec4(col, 0.92 * smoothstep(1.0, 0.985, r));
}
