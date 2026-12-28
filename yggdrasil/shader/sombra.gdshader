// Silhueta do cenario vista pelo sol: so profundidade.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "base.gdshaderinc"
#include "sombra.gdshaderinc"
varying float z;
void vertex() { z = no_sol((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz).z; }
#include "grava.gdshaderinc"
