shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Capim 3D (scripts/systems/relva.gd). A cor é calculada igual à do chão (ground.gdshader) no pé de cada tufo.
// INSTANCE_CUSTOM: x semente, y flor, z campo aberto (0 = gramado), w giro
#include "common.gdshaderinc"
global uniform vec3 g_cam;
global uniform vec3 g_pe;               // pés do jogador: o capim abre passagem
uniform sampler2DArray leaf_tex : repeat_disable, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float alcance = 28.0;
varying flat vec3 cor;
varying flat vec3 flor;
varying float alt;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	// metade dos tufos fica só bem perto; os outros vão rareando até o alcance
	float d = distance(o.xz, g_cam.xz);
	float ate = mix(alcance * 0.42, alcance, fract(INSTANCE_CUSTOM.x * 5.0));
	float k = 1.0 - smoothstep(ate * 0.68, ate, d);
	if (k <= 0.02) { VERTEX = vec3(0.0); }
	else {
		float h = MODEL_MATRIX[1].y;
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		alt = VERTEX.y;
		w.y = o.y + (w.y - o.y) * k;
		// rajadas que correm pelo campo
		float r = texture(noise_tex, o.xz * 0.013 + g_time * vec2(0.031, 0.019)).r;
		float s = (0.12 + smoothstep(0.35, 0.75, r) * 0.75) * h * alt * alt;
		w.xz += vec2(0.85, 0.52) * s * (0.75 + 0.25 * sin(g_time * 5.0 + INSTANCE_CUSTOM.w * 3.0 + o.x));
		w.y -= s * s * 0.35 / max(h, 0.1);
		vec2 q = w.xz - g_pe.xz;
		float e = (1.0 - smoothstep(0.15, 0.85, length(q))) * step(abs(o.y - g_pe.y), 1.2);
		w.xz += normalize(q + 0.001) * e * 0.45 * alt;
		w.y -= e * alt * h * 0.55;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
		float m = texture(noise_tex, o.xz * 0.017).r;
		float f = texture(noise_tex, o.xz * 0.23).r;
		cor = mix(mix(vec3(0.075, 0.140, 0.032), vec3(0.172, 0.235, 0.062), f), vec3(0.33, 0.31, 0.12), smoothstep(0.52, 0.76, m) * 0.55) * (0.88 + 0.30 * INSTANCE_CUSTOM.x);
		flor = vec3(0.0);
		if (INSTANCE_CUSTOM.y > 0.5) {
			UV = vec2(UV.x + 0.25, UV.y - 0.25 + 1.5);
			float c = fract(m * 31.0 + floor(o.x / 9.0) * 0.37);
			flor = c < 0.3 ? vec3(0.80, 0.62, 0.05) : (c < 0.55 ? vec3(0.72, 0.68, 0.66) : (c < 0.8 ? vec3(0.62, 0.16, 0.36) : vec3(0.42, 0.24, 0.62)));
		}
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	float lay = step(1.0, UV.y);
	vec4 f = texture(leaf_tex, vec3(UV.x, UV.y - lay, lay));
	vec2 px = fwidth(UV) * 1024.0;
	float lod = max(0.5 * log2(max(dot(px, px), 1.0)), 0.0);
	if (f.a * (1.0 + lod * 0.24) < 0.5) { discard; }
	vec3 c = (flor.x > 0.0 ? mix(cor, flor, smoothstep(0.3, 0.5, alt)) : cor * mix(0.62, 1.42, alt)) * mix(1.0, f.b * 2.0, 0.75);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4((f.r - 0.5) * 0.7, 1.0, (f.g - 0.5) * 0.5, 0.0)).xyz);
	BACKLIGHT = c * 0.35;
	EMISSION = c * vec3(0.05, 0.06, 0.13) * g_night;
}
