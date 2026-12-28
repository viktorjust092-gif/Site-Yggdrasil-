// Modo compativel: agua lisa, sem texturas nem reflexo.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "luz_min.gdshaderinc"
varying vec3 wn;
uniform vec3 ceu : source_color; uniform vec3 cor; uniform float lava = 0.0; uniform float refl = 0.0;
void fragment() { ALBEDO = mix(cor * (g_amb + 0.2), vec3(1.6, 0.4, 0.05), lava); }
