shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec4 col : source_color = vec4(0.1, 0.3, 0.4, 0.6);
uniform float hot = 0.0;
void fragment(){
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float r = length(p) + sin(a * 5.0) * 0.06 + sin(a * 3.0 + 1.0) * 0.08;
	float w = sin(p.x * 14.0 + TIME * 2.0) * sin(p.y * 12.0 - TIME * 1.6);
	ALBEDO = col.rgb + vec3(0.10) * smoothstep(0.7, 1.0, w) + hot * vec3(0.3, 0.7, 1.0) * step(0.8, fract(w * 3.0 + TIME * 7.0));
	ALPHA = col.a * smoothstep(0.9, 0.8, r);
}
