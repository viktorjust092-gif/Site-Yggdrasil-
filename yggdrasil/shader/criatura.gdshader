// Personagens: todo o esqueleto e animado no vertex shader. UV2=(parte,camada). dados: x=fase y=corrida z=golpe(tipo+progresso) w=clarao(0-1) ou morte(1-2)
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "comum.gdshaderinc"
uniform bool estudio = false; // boneco dos menus: luz de retrato
varying float mc;
#define FIM mc = mancha(wp);
#include "bicho.gdshaderinc"
void fragment() {
	if (some > 0.0 && some > fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) discard;
	vec3 brasa = vec3(0.0); if (D.w > 1.0) { float q = texture(g_ruido, op.xy * 0.45 + op.z * 0.3).b, lim = smoothstep(0.35, 1.0, D.w - 1.0) * 1.1; if (q < lim - 0.06) discard; brasa = vec3(1.0, 0.32, 0.06) * smoothstep(0.10, 0.0, q - lim) * step(0.01, lim) * 5.0; }
	vec4 r; vec3 t = detalhe(op, on, cam, cam > 17.5 && cam < 18.5 ? 0.9 : 1.1, r); vec3 n = normalize(wn); if (!FRONT_FACING) n = -n;
	n = normalize(n + mat3(MODEL_MATRIX) * t * 0.7 / max(0.001, length(MODEL_MATRIX[1].xyz))); vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 a = COLOR.rgb * r.w; float rug = clamp(UV.y * (0.45 + 0.7 * r.z), 0.12, 1.0), fr = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.6), fl = D.w <= 1.0 ? D.w : 0.0; vec3 c;
	if (estudio) { vec3 l1 = normalize(vec3(0.6, 0.5, 0.7)), l2 = normalize(vec3(-0.8, 0.2, -0.6)); vec3 f0 = mix(vec3(0.04), a, UV.x); float ex = exp2(9.0 - 8.0 * rug), e1 = pow(max(dot(n, normalize(v + l1)), 0.0), ex) * (ex + 8.0) * 0.045;
		vec3 k1 = vec3(1.0, 0.82, 0.6) * 1.7 * max(dot(n, l1), 0.0), k2 = vec3(0.45, 0.6, 1.0) * 1.5 * max(dot(n, l2), 0.0); c = a * (1.0 - 0.8 * UV.x) * (vec3(0.34, 0.35, 0.46) + k1 + k2) + f0 * (k1 * min(e1, 5.0) + k2 + 0.3) + vec3(1.0, 0.8, 0.6) * fr * 0.30; }
	else { c = ilumina(a * mix(1.0, 1.5, mc), n, v, rug, 0.5, UV.x, sombra1(wp + n * 0.12, 0.25), pontos(wp, n)) + mix(g_solcor, vec3(0.8), 0.35) * fr * 0.42; c = neblina(c, wp, CAMERA_POSITION_WORLD); }
	ALBEDO = c + COLOR.rgb * COLOR.a * 5.0 + aura.rgb * aura.a * (fr * 2.2 + 0.05) + brasa + vec3(1.0, 0.85, 0.7) * fl * 0.9;
}
