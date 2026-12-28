// Modo compativel: personagens sem esqueleto, so um balanco simples.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "luz_min.gdshaderinc"
varying vec3 wn;
uniform int rig = 0; uniform bool estudio = false; uniform bool unico = false; uniform vec4 dados = vec4(0.0); uniform vec4 aura : source_color = vec4(0.0); uniform float some = 0.0;
void vertex() { wn = mat3(MODEL_MATRIX) * NORMAL; vec4 d = unico ? dados : INSTANCE_CUSTOM; VERTEX.y += abs(cos(d.x)) * 0.10 * d.y; VERTEX.z += sin(fract(d.z) * 3.14) * 0.35 * step(0.5, d.z); if (d.w > 1.0) VERTEX.y *= max(0.05, 2.0 - d.w); }
void fragment() { if (some > 0.5) discard; ALBEDO = claro(COLOR.rgb, wn) + COLOR.rgb * COLOR.a * 4.0 + aura.rgb * aura.a * 0.3; }
