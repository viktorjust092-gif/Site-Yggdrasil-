shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "base.gdshaderinc"
#include "sombra.gdshaderinc"
varying float z;
#define FIM z = no_sol(wp).z;
#include "bicho.gdshaderinc"
#include "grava.gdshaderinc"
