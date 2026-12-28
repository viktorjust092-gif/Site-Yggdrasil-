// Contorno do heroi: atravessa penhascos e copas para nunca o perder de vista.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, blend_add, cull_back, shadows_disabled, fog_disabled;
#include "base.gdshaderinc"
#include "bicho.gdshaderinc"
void fragment() { float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); ALBEDO = (g_solcor * 0.5 + vec3(0.30, 0.42, 0.55)) * fr; ALPHA = 0.15; }
