// Personagens: todo o esqueleto e animado no vertex shader. UV2=(parte,camada). dados: x=fase y=corrida z=golpe(tipo+progresso) w=clarao(0-1) ou morte(1-2)
shader_type spatial;
render_mode cull_disabled;
#include "bicho.gdshaderinc"
void fragment() {
	vec4 r; vec3 t = detalhe(op, on, cam, cam > 17.5 && cam < 18.5 ? 0.9 : 1.1, r); float m = mancha(wp);
	float dz = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))); if (some > dz) discard;
	vec3 brasa = vec3(0.0); if (D.w > 1.0) { float q = texture(g_ruido, op.xy * 0.45 + op.z * 0.3).b, lim = smoothstep(0.35, 1.0, D.w - 1.0) * 1.1; if (q < lim - 0.06) discard; brasa = vec3(1.0, 0.32, 0.06) * smoothstep(0.10, 0.0, q - lim) * step(0.01, lim) * 5.0; }
	ALBEDO = COLOR.rgb * r.w * mix(1.0, 1.5, m);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(t, 0.0)).xyz * 0.7 / max(0.001, length(MODEL_MATRIX[1].xyz)));
	METALLIC = UV.x; ROUGHNESS = clamp(UV.y * (0.45 + 0.7 * r.z), 0.12, 1.0); SPECULAR = 0.5;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6); float fl = D.w <= 1.0 ? D.w : 0.0;
	EMISSION = COLOR.rgb * COLOR.a * 5.0 + mix(g_solcor, vec3(0.8), 0.35) * fr * 0.42 + aura.rgb * aura.a * (fr * 2.2 + 0.05) + brasa + vec3(1.0, 0.85, 0.7) * fl * 0.9;
}
