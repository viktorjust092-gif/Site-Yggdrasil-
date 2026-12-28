// Particulas na GPU: MODEL_MATRIX guarda velocidade, (nascimento, vida, tam0), (tam1, gravidade, arrasto). COLOR.a: 1=aditiva. CUSTOM.x: forma
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;
global uniform float g_t; global uniform sampler2D g_ruido : filter_linear_mipmap, repeat_enable;
varying float a; varying flat vec4 K; varying flat vec4 cr;
void vertex() {
	vec3 vel = MODEL_MATRIX[0].xyz, q = MODEL_MATRIX[1].xyz, w = MODEL_MATRIX[2].xyz, p = MODEL_MATRIX[3].xyz; float id = g_t - q.x; a = id / max(q.y, 0.001); K = INSTANCE_CUSTOM; cr = COLOR;
	if (a < 0.0 || a >= 1.0) { POSITION = vec4(2.0, 2.0, 2.0, 1.0); } else {
		float dg = max(w.z, 0.001); p += vel * (1.0 - exp(-dg * id)) / dg + vec3(0.0, 0.5 * w.y * id * id, 0.0); p.y = max(p.y, 0.05); float tm = mix(q.z, w.x, a);
		vec3 c = (VIEW_MATRIX * vec4(p, 1.0)).xyz; vec2 e = UV * 2.0 - 1.0; e.y = -e.y;
		if (K.x > 4.5) { vec3 a1 = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz, b1 = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + vel, 1.0)).xyz; vec2 u = normalize(b1.xy - a1.xy + vec2(0.0001)); c = mix(a1, b1, UV.y); c.xy += vec2(-u.y, u.x) * e.x * tm; }
		else if (K.x > 0.5 && K.x < 1.5) { vec3 vv = (VIEW_MATRIX * vec4(vel * exp(-dg * id) + vec3(0.0, w.y * id, 0.0), 0.0)).xyz; float l = length(vv.xy) + 0.001; vec2 u = vv.xy / l; c.xy += u * e.y * tm * (1.0 + min(l * 0.22, 5.0)) + vec2(-u.y, u.x) * e.x * tm * 0.45; }
		else { float g = K.y + K.z * id; c.xy += mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * e * tm; }
		POSITION = PROJECTION_MATRIX * vec4(c, 1.0); VERTEX = c;
	}
}
void fragment() {
	vec2 e = UV * 2.0 - 1.0; float r = length(e), m = 0.0, f = 1.0 - a;
	if (K.x < 1.5) { m = pow(max(0.0, 1.0 - r), 2.2) * 1.4 * f; }
	else if (K.x < 2.5) { float n = texture(g_ruido, UV * 0.45 + K.y).r; m = smoothstep(1.0, 0.25, r + (0.5 - n) * 0.9) * f * smoothstep(0.0, 0.12, a) * 0.75; }
	else if (K.x < 3.5) { m = step(abs(e.x) * 1.6 + abs(e.y), 0.95) * min(1.0, f * 3.0); }
	else if (K.x > 4.5) { float x = abs(e.x); m = (pow(1.0 - x, 3.0) + smoothstep(0.25, 0.0, x) * 1.5) * f; }
	else { m = (pow(max(0.0, 1.0 - r), 3.0) + max(0.0, 1.0 - abs(e.x) * 16.0) * max(0.0, 1.0 - abs(e.y)) * 0.8 + max(0.0, 1.0 - abs(e.y) * 16.0) * max(0.0, 1.0 - abs(e.x)) * 0.8) * f; }
	ALBEDO = cr.rgb * m * (cr.a > 0.5 ? K.w : 1.0); ALPHA = cr.a > 0.5 ? 0.0 : clamp(m, 0.0, 1.0);
}
