shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Carro inteiro em 1 draw call. UV2.x = região, UV = centro da roda (z,y), UV2.y = roda dianteira
// 0 pintura 1 vidro 2 preto 3 cromado 4 farol 5 lanterna 6 pneu 7 aro 8 interior 9 sirene A 10 sirene B 11 faixa
#include "common.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform bool detailed = true;
instance uniform vec4 paint : source_color = vec4(0.8, 0.1, 0.2, 1.0);
instance uniform vec4 paint2 : source_color = vec4(0.9, 0.9, 0.9, 1.0);
instance uniform vec4 state = vec4(0.0); // giro, esterço, farol, freio
instance uniform vec4 fx = vec4(0.0); // sirene, dano, suspensão, -
varying flat int reg;
varying vec3 wp;
varying vec3 wn;
varying vec3 lp;
void vertex() {
	reg = int(UV2.x + 0.5);
	lp = VERTEX;
	if (reg == 6 || reg == 7) {
		vec3 c = vec3(VERTEX.x, UV.y, UV.x);
		vec3 p = VERTEX - c;
		float s = sin(state.x);
		float k = cos(state.x);
		p = vec3(p.x, p.y * k - p.z * s, p.y * s + p.z * k);
		NORMAL = vec3(NORMAL.x, NORMAL.y * k - NORMAL.z * s, NORMAL.y * s + NORMAL.z * k);
		if (UV2.y > 0.5) {
			float cx = sign(VERTEX.x) * COLOR.a * 2.0;
			vec3 q = vec3(c.x - cx, 0.0, 0.0) + p;
			float a = state.y;
			q = vec3(q.x * cos(a) + q.z * sin(a), q.y, -q.x * sin(a) + q.z * cos(a));
			NORMAL = vec3(NORMAL.x * cos(a) + NORMAL.z * sin(a), NORMAL.y, -NORMAL.x * sin(a) + NORMAL.z * cos(a));
			VERTEX = vec3(cx, c.y, c.z) + q;
		} else {
			VERTEX = c + p;
		}
	} else if (reg == 12) { // rotor principal
		float s = sin(state.x);
		float k = cos(state.x);
		vec2 p = vec2(VERTEX.x, VERTEX.z - UV.x);
		VERTEX = vec3(p.x * k + p.y * s, VERTEX.y, UV.x - p.x * s + p.y * k);
		NORMAL = vec3(NORMAL.x * k + NORMAL.z * s, NORMAL.y, -NORMAL.x * s + NORMAL.z * k);
	} else if (reg == 13) { // hélice
		float s = sin(state.x);
		float k = cos(state.x);
		vec2 p = VERTEX.xy - UV;
		VERTEX.xy = UV + vec2(p.x * k - p.y * s, p.x * s + p.y * k);
	} else {
		VERTEX.y += fx.z;
		// amassado
		VERTEX += (vec3(hash2(VERTEX.xz * 7.0), hash2(VERTEX.zy * 5.0), hash2(VERTEX.xy * 6.0)) - 0.5) * 0.16 * fx.y;
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	float nv = max(dot(n, v), 0.0);
	vec3 r = reflect(-v, n);
	vec3 sk = r.y > 0.0 ? sky_grad(r) : mix(g_sky_hor.rgb, vec3(0.03), smoothstep(0.0, -0.25, r.y));
	if (detailed) {
		// silhueta de cidade + neon passando no reflexo
		float az = atan(r.z, r.x) * 5.0 + (wp.x + wp.z) * 0.05;
		float bh = hash1(floor(az * 1.7)) * 0.42;
		float b = smoothstep(bh + 0.05, bh - 0.05, r.y) * step(-0.05, r.y);
		vec3 nc = mix(vec3(1.0, 0.1, 0.5), vec3(0.05, 0.7, 1.0), step(0.5, hash1(floor(az * 1.7) + 3.0)));
		sk = mix(sk, mix(g_sky_hor.rgb * 0.3, nc * 0.9 * step(0.5, hash1(floor(az * 1.7) + 9.0)), g_night), b * 0.8);
	}
	vec3 c = COLOR.rgb;
	vec3 em = vec3(0.0);
	float ro = 0.6;
	float me = 0.0;
	if (reg == 0 || reg == 11) {
		c = reg == 0 ? paint.rgb : paint2.rgb;
		float fr = 0.05 + 0.75 * pow(1.0 - nv, 4.0);
		c = mix(c, c * 0.55, pow(1.0 - nv, 2.0) * 0.5);
		float dirt = texture(noise_tex, lp.zy * 0.4 + lp.x).r;
		c = mix(c, vec3(0.05), fx.y * smoothstep(0.35, 0.65, dirt) * 0.85);
		em = sk * fr * (1.0 - fx.y * 0.8);
		ro = 0.28;
	} else if (reg == 1) {
		c = vec3(0.015, 0.02, 0.025);
		em = sk * (0.16 + 0.7 * pow(1.0 - nv, 4.0));
		ro = 0.1;
	} else if (reg == 2 || reg == 6 || reg >= 12) {
		c = reg == 2 ? vec3(0.022) : vec3(0.014);
		em = sk * 0.03;
		ro = 0.7;
	} else if (reg == 3 || reg == 7) {
		c = vec3(0.55);
		em = sk * 0.45;
		ro = 0.25;
	} else if (reg == 4) {
		c = vec3(0.8);
		em = vec3(1.0, 0.93, 0.78) * (0.12 + state.z * 3.0);
	} else if (reg == 5) {
		c = vec3(0.35, 0.01, 0.01);
		em = vec3(1.0, 0.03, 0.02) * (0.08 + state.z * 0.9 + state.w * 2.2);
	} else if (reg == 9) {
		c = vec3(0.4, 0.02, 0.02);
		em = vec3(1.0, 0.04, 0.05) * fx.x * 4.0 * step(0.5, fract(g_time * 2.6));
	} else if (reg == 10) {
		c = vec3(0.02, 0.05, 0.4);
		em = vec3(0.05, 0.2, 1.0) * fx.x * 4.0 * step(0.5, fract(g_time * 2.6 + 0.5));
	}
	ALBEDO = c;
	EMISSION = em + c * vec3(0.04, 0.04, 0.09) * g_night;
	ROUGHNESS = ro;
	METALLIC = me;
	SPECULAR = 0.5;
}
