shader_type sky;
render_mode use_half_res_pass;
#include "common.gdshaderinc"
uniform sampler2D cloud_tex : repeat_enable, filter_linear_mipmap;
uniform bool detailed = true;

void sky() {
	vec3 d = EYEDIR;
	vec3 c = sky_grad(d);
	if (!AT_CUBEMAP_PASS) {
		float up = max(d.y, 0.0);
		if (detailed && AT_HALF_RES_PASS) {
			// nuvens em meia resolução
			if (d.y > 0.015) {
				vec2 uv = d.xz / (d.y + 0.16);
				float t = g_time * 0.0012;
				float n = texture(cloud_tex, uv * 0.11 + t).r * 0.62 + texture(cloud_tex, uv * 0.31 - t * 0.6).r * 0.38;
				float m = smoothstep(0.50, 0.78, n) * smoothstep(0.015, 0.16, d.y);
				float n2 = texture(cloud_tex, uv * 0.11 + t + g_sun_dir.xz * 0.035).r;
				float lit = clamp(0.55 + (n - n2) * 2.4, 0.0, 1.0);
				vec3 cc = mix(g_sky_hor.rgb * 0.55 + g_sky_top.rgb * 0.25, g_sun_col.rgb * 0.75 + g_sky_hor.rgb * 0.45, lit);
				cc = mix(cc, vec3(0.035, 0.03, 0.07) + g_sky_hor.rgb * 0.35, g_night);
				COLOR = cc;
				ALPHA = m * 0.85;
			} else {
				COLOR = vec3(0.0);
				ALPHA = 0.0;
			}
		} else {
			float sd = dot(d, g_sun_dir);
			// disco do sol / lua
			vec3 disc = mix(g_sun_col.rgb * 2.0, vec3(0.8, 0.86, 1.0) * 1.3, g_night);
			c += disc * smoothstep(mix(0.99955, 0.9994, g_night), mix(0.9998, 0.9996, g_night), sd);
			float clear_sky = detailed ? 1.0 - HALF_RES_COLOR.a : 1.0;
			if (g_night > 0.05 && clear_sky > 0.9) {
				vec3 q = d * 190.0;
				vec3 id = floor(q);
				float h = hash2(id.xy + id.z * 37.0);
				float st = smoothstep(0.994, 1.0, h) * (1.0 - smoothstep(0.1, 0.5, length(fract(q) - 0.5)));
				c = mix(c, vec3(0.8, 0.88, 1.0), clamp(st * g_night * smoothstep(0.02, 0.3, up), 0.0, 1.0));
			}
			if (detailed) {
				c = mix(c, HALF_RES_COLOR.rgb, HALF_RES_COLOR.a);
			}
			COLOR = c;
		}
	} else {
		COLOR = c;
	}
}
