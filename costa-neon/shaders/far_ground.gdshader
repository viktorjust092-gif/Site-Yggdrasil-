shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Terreno distante em níveis de detalhe. Capital desenhada analiticamente; resto do mundo vem do mapa pré-calculado.
// COLOR.r = urbano (cidades). Pedaços já cobertos por chunks reais são descartados pela máscara toroidal 32x32.
#include "common.gdshaderinc"
#include "detail.gdshaderinc"
uniform bool detailed = true;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D map_tex : source_color, repeat_disable, filter_linear;
uniform sampler2D shore_tex : repeat_disable, filter_linear;
uniform sampler2D mask_tex : repeat_disable, filter_nearest;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 ck = mod(floor(wp.xz / 120.0 + 0.5), 32.0);
	if (distance(wp.xz, CAMERA_POSITION_WORLD.xz) < 1300.0 && texelFetch(mask_tex, ivec2(int(ck.x), int(ck.y)), 0).r > 0.5) { discard; }
	float f = texture(noise_tex, wp.xz * 0.05).r;
	float m = texture(noise_tex, wp.xz * 0.004).r;
	vec2 g = abs(fract(wp.xz / 120.0 + 0.5) - 0.5) * 120.0;
	float s = ring_s(wp.xz);
	vec3 col;
	float road = 0.0;
	if (s < 260.0) {
		vec3 grass = mix(vec3(0.09, 0.19, 0.045), vec3(0.22, 0.30, 0.09), f);
		float city = smoothstep(470.0, 360.0, max(abs(wp.x - 60.0), abs(wp.z)));
		city = max(city, smoothstep(470.0, 520.0, wp.z));
		col = mix(grass, vec3(0.36, 0.35, 0.34), city * 0.8);
		float hill = length(wp.xz - vec2(-480.0));
		road = step(min(g.x, g.y), 7.0) * step(s, 0.0) * step(330.0, hill) * step(max(abs(wp.x), abs(wp.z)), 848.0 + 200.0 * step(g.x, 7.0) * step(abs(wp.x), 848.0) + 200.0 * step(g.y, 7.0) * step(abs(wp.z), 848.0));
		road = max(road, step(abs(s), 7.5));
		col = mix(col, vec3(0.085, 0.085, 0.095), road);
		col = mix(col, vec3(0.86, 0.72, 0.5), smoothstep(12.0, 18.0, s));
	} else {
		vec2 mu = (wp.xz + vec2(20000.0, 12800.0)) / vec2(40000.0, 25600.0);
		col = texture(map_tex, mu).rgb;
		col = mix(vec3(dot(col, vec3(0.3, 0.6, 0.1))), col, 0.78) * vec3(0.92, 0.84, 0.74);
		col *= 0.36 + 0.28 * f + 0.22 * m;
		float sh = (texture(shore_tex, mu).r * 255.0 - 128.0) * 4.0;
		col = mix(col, vec3(0.62, 0.50, 0.33), smoothstep(1.0, -1.2, wp.y) * step(-3.0, wp.y) * smoothstep(-70.0, -35.0, sh));
		col = mix(col, vec3(0.05, 0.16, 0.18), smoothstep(-1.5, -5.0, wp.y));
		road = step(min(g.x, g.y), 7.0) * step(0.6, COLOR.r);
		col = mix(col, vec3(0.085, 0.085, 0.095), road);
	}
	if (detailed && road < 0.5 && wp.y > -1.0) { // copas de mata, areia e rocha vistas de longe
		float gr = smoothstep(0.02, 0.10, col.g - max(col.r, col.b * 1.3));
		vec2 uv = wp.xz / 46.0;
		float slope = 1.0 - normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
		float l = slope > 0.22 ? D_ROCHA : (gr > 0.4 ? D_FOLHAGEM : D_TERRA);
		col *= mix(1.0, det_tone(uv, l) * mix(0.75, 1.25, m), 0.8);
		vec2 d = det_xy(uv, l) * 0.8;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(d.x, 0.0, -d.y, 0.0)).xyz * (FRONT_FACING ? 1.0 : -1.0));
	}
	if (!FRONT_FACING) { NORMAL = -NORMAL; } // o avesso aparece em degraus entre níveis: mesma luz da frente
	ALBEDO = col;
	ROUGHNESS = 1.0;
	EMISSION = vec3(1.0, 0.6, 0.28) * road * 0.16 * g_night + col * vec3(0.05, 0.06, 0.13) * g_night;
}
