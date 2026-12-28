shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Vegetação com balanço de vento. UV2.x = peso do vento, INSTANCE_CUSTOM.x = semente
#include "common.gdshaderinc"
uniform bool detailed = true;
varying float tint;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float t = g_time * 1.4 + o.x * 0.13 + o.z * 0.17;
	float w = UV2.x;
	VERTEX.x += (sin(t) * 0.16 + sin(t * 2.7 + VERTEX.z) * 0.06) * w;
	VERTEX.z += cos(t * 0.8) * 0.12 * w;
	VERTEX.y += sin(t * 3.1 + VERTEX.x * 2.0) * 0.05 * w;
	tint = INSTANCE_CUSTOM.x;
}
void fragment() {
	vec3 c = COLOR.rgb * (0.8 + tint * 0.45);
	ALBEDO = c;
	ROUGHNESS = 0.9;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	if (detailed) {
		BACKLIGHT = c * 0.55 * step(0.01, UV2.x);
	}
	EMISSION = c * vec3(0.05, 0.05, 0.10) * g_night;
}
