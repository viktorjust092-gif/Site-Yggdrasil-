// Modo compativel: chao so com a cor media de cada material.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "luz_min.gdshaderinc"
varying vec3 wn;
uniform vec3 ceu : source_color; uniform float refl = 0.0; uniform float brasa = 0.0;
void vertex() { wn = NORMAL; }
void fragment() { ALBEDO = claro(COLOR.rgb * COLOR.rgb, wn); }
