// Modo compativel: chao so com a cor media de cada material.
shader_type spatial;
uniform vec3 ceu : source_color; uniform float refl = 0.0; uniform float brasa = 0.0;
void fragment() { ALBEDO = COLOR.rgb * COLOR.rgb; ROUGHNESS = 0.9; }
