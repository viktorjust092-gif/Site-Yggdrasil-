shader_type spatial;
render_mode diffuse_lambert, specular_disabled, shadows_disabled, cull_disabled;
// Rodovias, pontes e pistas de pouso vistas de longe. COLOR.r: 0 asfalto, 0.25 pátio, 0.5 concreto, 0.75 torre estaiada, 1 pista.
#include "common.gdshaderinc"
global uniform vec3 g_cam;
uniform sampler2D mask_tex : repeat_disable, filter_nearest;
varying vec3 wp;
void vertex() {
	vec3 o = VERTEX;
	float d = distance(o, g_cam);
	if (distance(o.xz, g_cam.xz) < 1700.0) {
		if (texelFetch(mask_tex, ivec2(UV2 + 0.5), 0).r > 0.5) { VERTEX = vec3(0.0, -900.0, 0.0); }
	}
	if (COLOR.r < 0.4 || COLOR.r > 0.9) { // acima do relevo simplificado: sobe um pouco e avança para a câmera sem sair do lugar na tela
		VERTEX.y += min(d * 0.0007, 4.0);
		VERTEX += (g_cam - VERTEX) * smoothstep(300.0, 1500.0, d) * 0.009;
	}
	wp = VERTEX;
}
void fragment() {
	float r = COLOR.r;
	vec3 col = vec3(0.066, 0.067, 0.074) + g_sky_hor.rgb * 0.02 * g_wet;
	if (r > 0.4 && r < 0.9) { col = r > 0.6 ? vec3(0.62, 0.60, 0.65) : vec3(0.40, 0.39, 0.38); }
	else {
		float w = fwidth(UV.x);
		float v = fwidth(UV.y);
		float x = abs(UV.x);
		if (r < 0.1) {
			col = mix(col, vec3(0.42, 0.40, 0.38), smoothstep(0.80 - w, 0.80 + w, x));
			float lin = (1.0 - smoothstep(0.012, 0.012 + w, x)) * (1.0 - smoothstep(0.15, 0.5, w));
			col = mix(col, vec3(0.75, 0.55, 0.12), lin * 0.8);
		} else if (r > 0.9) {
			float cab = (1.0 - smoothstep(0.05, 0.05 + w, x)) * min(1.0, 0.1 / w);
			float tr = mix(step(0.45, fract(UV.y / 40.0)), 0.55, clamp(v / 20.0, 0.0, 1.0));
			col = mix(col, vec3(0.85), cab * tr * 0.9);
			col = mix(col, vec3(0.85), smoothstep(0.93 - w, 0.93, x) * 0.6 * min(1.0, 0.14 / w));
		}
	}
	vec3 n = normalize(cross(dFdy(wp), dFdx(wp)));
	if (dot(n, g_cam - wp) < 0.0) { n = -n; }
	ALBEDO = col;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION = vec3(1.0, 0.55, 0.22) * (r < 0.1 ? 0.10 : 0.0) * g_night + col * vec3(0.05, 0.06, 0.13) * g_night;
}
