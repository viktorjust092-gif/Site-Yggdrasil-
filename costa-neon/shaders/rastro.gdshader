shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
// Fita de vapor ou fumaça: UV.x = índice do ponto (0 = mais novo), UV.y = lado. pts.w = opacidade no nascimento.
#include "common.gdshaderinc"
uniform vec4 pts[64];
uniform vec3 cor : source_color = vec3(1.0);
uniform vec2 larg = vec2(0.1, 1.0);
uniform float frac = 0.0;
varying float al;
varying float lado;
varying float comp;
void vertex() {
	int i = int(UV.x + 0.5);
	vec3 p = pts[i].xyz;
	vec3 t = pts[max(i - 1, 0)].xyz - pts[min(i + 1, 63)].xyz;
	float id = (float(i) + frac) / 64.0;
	vec3 vv = CAMERA_POSITION_WORLD - p;
	vec3 sd = cross(t, vv);
	float l = length(sd);
	sd = l > 0.0001 ? sd / l : vec3(0.0);
	p += sd * UV.y * mix(larg.x, larg.y, sqrt(id));
	p.y += id * 1.2;
	al = pts[i].w * pow(1.0 - id, 1.3) * smoothstep(0.0, 0.5, length(t)) * smoothstep(1.5, 6.0, length(vv));
	lado = UV.y;
	comp = float(i) - frac;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float n = 0.75 + 0.25 * sin(comp * 0.9) * sin(comp * 0.37 + 1.0);
	vec3 luz = mix(g_sun_col.rgb * 0.75 + g_sky_hor.rgb * 0.35, vec3(0.10, 0.11, 0.16), g_night);
	ALBEDO = cor * luz;
	ALPHA = al * pow(1.0 - lado * lado, 1.4) * n;
}
