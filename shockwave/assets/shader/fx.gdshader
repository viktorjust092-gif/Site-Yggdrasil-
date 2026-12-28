shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 col : source_color = vec4(0.4, 0.9, 1.0, 1.0);
uniform float fade = 1.0;
void fragment(){
	float f = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = col.rgb * fade * (0.25 + f);
	ALPHA = clamp(fade, 0.0, 1.0);
}
