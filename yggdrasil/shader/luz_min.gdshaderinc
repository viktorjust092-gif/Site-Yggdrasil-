global uniform vec3 g_sol; global uniform vec4 g_luz; global uniform vec3 g_amb;
vec3 claro(vec3 a, vec3 n) { return a * (g_amb + g_luz.rgb * max(dot(normalize(n), g_sol), 0.0)); }
