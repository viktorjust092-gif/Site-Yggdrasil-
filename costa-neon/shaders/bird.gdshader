shader_type spatial;
render_mode unshaded, cull_disabled;
// Bando inteiro em 1 draw call sem custo de CPU. INSTANCE_CUSTOM: raio, fase, velocidade, altura. UV2.x = quanto a asa bate
global uniform float g_time;
global uniform float g_night;
void vertex() {
	float a = INSTANCE_CUSTOM.y * TAU + g_time * INSTANCE_CUSTOM.z;
	float glide = smoothstep(0.1, 0.5, sin(g_time * 0.7 + INSTANCE_CUSTOM.y * 40.0));
	VERTEX.y += sin(g_time * 9.0 + INSTANCE_CUSTOM.y * 50.0) * UV2.x * 0.5 * glide + UV2.x * 0.12;
	vec3 p = VERTEX;
	float r = INSTANCE_CUSTOM.x * (1.0 + 0.25 * sin(g_time * 0.13 + INSTANCE_CUSTOM.y * 9.0));
	VERTEX = vec3(cos(a) * (r + p.x) - sin(a) * -p.z, p.y + INSTANCE_CUSTOM.w + sin(g_time * 0.4 + a) * 2.5, sin(a) * (r + p.x) + cos(a) * -p.z);
}
void fragment() { ALBEDO = COLOR.rgb * mix(1.0, 0.12, g_night); }
