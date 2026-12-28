// Modo compativel: agua lisa, sem texturas nem reflexo.
shader_type spatial;
uniform vec3 ceu : source_color; uniform vec3 cor; uniform float lava = 0.0; uniform float refl = 0.0;
void fragment() { ALBEDO = mix(cor, vec3(0.9, 0.2, 0.03), lava); EMISSION = ALBEDO * lava; ROUGHNESS = 0.3; }
