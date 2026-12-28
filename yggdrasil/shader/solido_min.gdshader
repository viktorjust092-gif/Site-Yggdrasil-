// Modo compativel: cenario sem texturas.
shader_type spatial;
render_mode cull_disabled;
void vertex() { if (UV2.x > 0.01) COLOR.rgb = INSTANCE_CUSTOM.rgb * (0.55 + 0.9 * COLOR.r); }
void fragment() { ALBEDO = COLOR.rgb; METALLIC = UV.x; ROUGHNESS = UV.y; EMISSION = COLOR.rgb * COLOR.a * 2.6; }
