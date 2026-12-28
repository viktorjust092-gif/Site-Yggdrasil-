shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Terreno distante de baixa resolução: ruas e bairros desenhados analiticamente.
#include "common.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float s = ring_s(wp.xz);
	float m = texture(noise_tex, wp.xz * 0.006).r;
	float f = texture(noise_tex, wp.xz * 0.05).r;
	vec3 grass = mix(vec3(0.09, 0.19, 0.045), vec3(0.22, 0.30, 0.09), f);
	float city = smoothstep(470.0, 360.0, max(abs(wp.x - 60.0), abs(wp.z)));
	city = max(city, smoothstep(470.0, 520.0, wp.z));
	vec3 col = mix(grass, vec3(0.36, 0.35, 0.34), city * 0.8);
	vec2 g = abs(fract(wp.xz / 120.0 + 0.5) - 0.5) * 120.0;
	float hill = length(wp.xz - vec2(-480.0));
	float road = step(min(g.x, g.y), 7.0) * step(s, 0.0) * step(330.0, hill) * step(max(abs(wp.x), abs(wp.z)), 848.0 + 200.0 * step(g.x, 7.0) * step(abs(wp.x), 848.0) + 200.0 * step(g.y, 7.0) * step(abs(wp.z), 848.0));
	road = max(road, step(abs(s), 7.5));
	col = mix(col, vec3(0.085, 0.085, 0.095), road);
	col = mix(col, vec3(0.86, 0.72, 0.5), smoothstep(12.0, 18.0, s));
	ALBEDO = col;
	ROUGHNESS = 1.0;
	EMISSION = vec3(1.0, 0.6, 0.28) * road * 0.16 * g_night + col * vec3(0.05, 0.06, 0.13) * g_night;
}
