shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Bicho inteiro em 1 draw call. UV2.x: 0 corpo, 1..4 patas (UV.y = altura do quadril), 5 cabeça, 6 rabo
global uniform float g_night;
instance uniform vec4 pose = vec4(0.0); // fase, amplitude, cabeça baixa, tombado
instance uniform vec4 tint : source_color = vec4(1.0);
void vertex() {
	int r = int(UV2.x + 0.5);
	if (r >= 1 && r <= 4) {
		float ph = pose.x + ((r == 1 || r == 4) ? 0.0 : PI);
		float a = sin(ph) * pose.y;
		vec2 p = VERTEX.yz - UV.yx;
		VERTEX.yz = UV.yx + vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
	} else if (r == 5) {
		float a = -pose.z * 0.9 + sin(pose.x * 2.0) * 0.05 * pose.y;
		vec2 p = VERTEX.yz - UV.yx;
		VERTEX.yz = UV.yx + vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
	} else if (r == 6) { VERTEX.x += sin(TIME * 3.0) * 0.06 * UV2.y; }
	VERTEX.y += abs(sin(pose.x)) * 0.08 * pose.y;
	float t = pose.w * 1.5;
	VERTEX.xy = vec2(VERTEX.x * cos(t) - VERTEX.y * sin(t), VERTEX.x * sin(t) + VERTEX.y * cos(t));
	VERTEX.y += pose.w * 0.25;
	NORMAL.xy = vec2(NORMAL.x * cos(t) - NORMAL.y * sin(t), NORMAL.x * sin(t) + NORMAL.y * cos(t));
}
void fragment() {
	ALBEDO = COLOR.rgb * tint.rgb;
	ROUGHNESS = 0.95;
	EMISSION = ALBEDO * vec3(0.04, 0.045, 0.09) * g_night;
}
