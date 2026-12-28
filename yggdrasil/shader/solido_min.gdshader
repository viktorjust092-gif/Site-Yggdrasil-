// Modo compativel: cenario sem texturas.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "luz_min.gdshaderinc"
varying vec3 wn;
void vertex() { wn = mat3(MODEL_MATRIX) * NORMAL; if (UV2.x > 0.01) COLOR.rgb = INSTANCE_CUSTOM.rgb * (0.55 + 0.9 * COLOR.r); }
void fragment() { ALBEDO = claro(COLOR.rgb, wn) + COLOR.rgb * COLOR.a * 2.6; }
