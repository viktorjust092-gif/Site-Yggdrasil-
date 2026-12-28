// Objetos, armas e criaturas. COLOR.a: 1 fosco, .5 metal, 0 emissivo. UV2.y: camada do material.
shader_type spatial;
render_mode cull_back;
uniform sampler2DArray mats : filter_linear_mipmap, repeat_enable; // RG normal, B tom, A brilho
uniform vec3 amb = vec3(0.4);
uniform float dyn = 0.0;
uniform float ts = 0.9;       // repeticoes por metro
uniform vec3 flash : source_color = vec3(0.0);
varying vec3 op;
varying vec3 on;
varying vec3 wn;
void vertex(){ op = VERTEX; on = NORMAL; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment(){
	vec3 c = pow(COLOR.rgb, vec3(2.0));
	float id = floor(UV2.y + 0.5);
	vec3 an = abs(on); vec2 q; vec3 T; vec3 B;
	if (an.y > an.x && an.y > an.z){ q = op.xz; T = vec3(1.0, 0.0, 0.0); B = vec3(0.0, 0.0, 1.0); }
	else if (an.x > an.z){ q = vec2(op.z, -op.y); T = vec3(0.0, 0.0, 1.0); B = vec3(0.0, -1.0, 0.0); }
	else { q = vec2(op.x, -op.y); T = vec3(1.0, 0.0, 0.0); B = vec3(0.0, -1.0, 0.0); }
	vec4 m = texture(mats, vec3(q * ts, id));
	vec2 nx = m.rg * 2.0 - 1.0;
	vec3 N = normalize(wn + (MODEL_MATRIX * vec4(T * nx.x + B * nx.y, 0.0)).xyz / max(length(MODEL_MATRIX[0].xyz), 0.001) * 1.1);
	vec3 lit = mix(vec3(UV, UV2.x) * 2.5, amb * 2.5, dyn);
	float glow = clamp(1.0 - COLOR.a * 2.5, 0.0, 1.0);
	float metal = COLOR.a < 0.62 ? 1.0 : (COLOR.a < 0.78 ? 0.55 : 0.0);
	vec3 V = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 R = reflect(-V, N);
	float f = pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 4.0);
	float key = 0.34 + 0.75 * pow(clamp(dot(N, normalize(vec3(0.45, 0.8, 0.35))) * 0.5 + 0.5, 0.0, 1.0), 1.6);
	// ambiente refletido: piso escuro, faixa clara no horizonte, luminarias no alto
	float hz = exp(-abs(R.y - 0.12) * 5.0); float up = smoothstep(0.35, 0.95, R.y); float win = smoothstep(0.55, 0.95, sin(atan(R.z, R.x + 0.0001) * 3.0) * 0.5 + 0.5);
	vec3 env = lit * (0.10 + hz * (0.45 + 0.8 * win) + up * 0.75);
	float worn = smoothstep(0.45, 0.85, m.b);
	vec3 base = c * mix(0.38, 1.22, worn);
	vec3 H = normalize(normalize(vec3(0.45, 0.8, 0.35)) + V);
	float sp = pow(max(dot(N, H), 0.0), mix(12.0, 130.0, m.a)) * m.a;
	vec3 e = base * lit * key * mix(1.65, 0.46, metal);
	e += env * mix(vec3(0.05 + f * 0.35) * m.a, base * 1.9 + f * 0.25, metal) * mix(0.6, 1.0, m.a);
	e += lit * sp * mix(vec3(0.35), base * 2.4 + 0.15, metal);
	ALBEDO = base * (1.0 - glow) * mix(1.0, 0.6, metal);
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
	ROUGHNESS = 1.0 - m.a * 0.7;
	METALLIC = metal * 0.6;
	// tecido e couro ganham contorno de luz; vidro aceso tem nucleo quente e borda escura
	e += lit * f * mix(0.42, 0.18, metal) * (0.35 + 0.65 * m.b);
	float nv = clamp(dot(N, V), 0.0, 1.0);
	vec3 hot = mix(c * 0.75, mix(c * 1.5, vec3(1.25), pow(nv, 9.0) * 0.45), pow(nv, 1.7)) * mix(0.55, 1.15, m.b);
	EMISSION = mix(e, hot, glow) + flash;
	EMISSION = clamp(EMISSION, vec3(0.0), vec3(6.0));
}
