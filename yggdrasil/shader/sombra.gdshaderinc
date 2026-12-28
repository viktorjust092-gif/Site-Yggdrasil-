// Camera do sol: tres produtos escalares levam um ponto do mundo ao mapa de sombra (0..1). Profundidade em 16 bits (RG).
global uniform vec4 g_sx; global uniform vec4 g_sy; global uniform vec4 g_sz;
vec3 no_sol(vec3 p) { vec4 q = vec4(p - g_jog, 1.0); return vec3(dot(g_sx, q), dot(g_sy, q), dot(g_sz, q)); }
