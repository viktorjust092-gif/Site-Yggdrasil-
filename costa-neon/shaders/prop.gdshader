shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Props em MultiMesh: COLOR do vértice = cor; UV2.x = emissão noturna; UV2.y = luz de semáforo (1 verm,2 amar,3 verde)
global uniform float g_night;
global uniform float g_signal;
uniform float use_tint = 0.0;
varying flat vec4 cu;
varying vec2 e;
void vertex() { cu = INSTANCE_CUSTOM; e = UV2; }
void fragment() {
	vec3 c = COLOR.rgb;
	ALBEDO = c;
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
	vec3 em = e.x > 3.5 ? c * e.x * 0.28 : c * e.x * mix(0.15, 2.4, g_night);
	int sg = int(e.y + 0.5);
	if (sg > 0) {
		// g_signal 0..1; cu.x = eixo (0 = N/S, 1 = L/O)
		float ph = fract(g_signal + cu.x * 0.5);
		int on = ph < 0.42 ? 3 : (ph < 0.5 ? 2 : 1);
		em = sg == on ? c * 2.4 : c * 0.05;
	}
	EMISSION = em + c * vec3(0.045, 0.045, 0.10) * g_night;
}
