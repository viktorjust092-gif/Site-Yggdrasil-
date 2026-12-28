// Rastro do golpe: setor de anel que varre e se desfaz em fibras de luz. CUSTOM=(progresso,semiangulo,_,forca)
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform sampler2D g_ruido : filter_linear_mipmap, repeat_enable;
varying flat vec4 K; varying flat vec3 c;
void vertex() { K = INSTANCE_CUSTOM; c = COLOR.rgb; float a = (UV.x - 0.5) * 2.0 * K.y, r = mix(0.35, 1.0, UV.y); VERTEX = vec3(sin(a) * r, 0.10 * sin(UV.x * 3.14), cos(a) * r); }
void fragment() { float h = smoothstep(0.0, 0.45, K.x) * 1.15, x = 1.0 - UV.x, d = h - x; float cauda = smoothstep(0.0, 0.05, d) * smoothstep(0.75, 0.0, d); float f = texture(g_ruido, vec2(UV.x * 0.5, UV.y * 1.6)).g; float b = smoothstep(0.1, 0.9, UV.y) * smoothstep(1.0, 0.94, UV.y); ALBEDO = (c * (0.5 + 1.6 * f) + vec3(1.0) * pow(UV.y, 9.0) * 0.7) * cauda * b * (1.0 - smoothstep(0.45, 1.0, K.x)) * 1.15 * K.w; }
