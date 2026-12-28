// Brilho das luzes: nucleo, halo e risco anamorfico, sempre virado para a camera.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform float g_t;
varying flat vec3 c;
void vertex() { float s = length(MODEL_MATRIX[0].xyz); c = COLOR.rgb * (0.88 + 0.12 * sin(g_t * 9.0 + MODEL_MATRIX[3].x * 5.0)); vec4 p = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0); p.z += 0.5; p.xy += (UV * 2.0 - 1.0) * vec2(2.6, 1.0) * s; POSITION = PROJECTION_MATRIX * p; }
void fragment() { vec2 e = (UV * 2.0 - 1.0) * vec2(2.6, 1.0); float r = length(e); float h = pow(max(0.0, 1.0 - r), 3.0) * 0.55 + 0.02 / (r * r + 0.03) * max(0.0, 1.0 - r) + exp(-abs(e.y) * 42.0) * pow(max(0.0, 1.0 - abs(e.x) / 2.6), 2.5) * 0.42; ALBEDO = c * h * 0.55; }
