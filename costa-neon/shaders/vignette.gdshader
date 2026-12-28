shader_type canvas_item;
render_mode unshaded;
uniform float amount = 0.42;
uniform float hurt = 0.0;
void fragment() {
	vec2 d = (UV - 0.5) * vec2(1.05, 1.0);
	float r = dot(d, d) * 2.0;
	float a = smoothstep(0.35, 1.05, r);
	COLOR = vec4(mix(vec3(0.02, 0.0, 0.04), vec3(0.7, 0.0, 0.03), hurt), a * max(amount, hurt));
}
