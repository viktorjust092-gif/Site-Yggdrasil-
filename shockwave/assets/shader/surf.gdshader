// Cenario: textura + relevo + luz assada + brilho das lampadas proximas + espelho planar no piso.
shader_type spatial;
render_mode cull_back;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : filter_linear_mipmap_anisotropic, repeat_enable; // RG normal, B brilho
uniform vec3 tint : source_color = vec3(1.0);
uniform float wet = 0.0;      // 0 parede/teto, >0 piso
uniform vec4 lp[6];           // xyz posicao, w intensidade
uniform vec3 lc[6];
uniform sampler2D mirror : filter_linear, repeat_disable;
uniform float mirror_on = 0.0;
uniform float mirror_y = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment(){
	vec4 t = texture(tex, UV);
	vec3 m = texture(nrm, UV).rgb;
	float big = texture(nrm, UV * 0.11).b;             // manchas grandes quebram a repeticao
	vec3 a = t.rgb * tint * (0.72 + big * 0.55);
	vec3 g = normalize(wn);
	vec3 T = abs(g.x) > 0.7 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 B = abs(g.y) > 0.6 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, -1.0, 0.0);
	float puddle = wet > 0.0 ? smoothstep(0.50, 0.72, big * 0.6 + texture(nrm, UV * 0.037 + 0.3).b * 0.75) * min(wet, 1.0) : 0.0;
	vec2 nx = (m.rg * 2.0 - 1.0) * (1.0 - puddle * 0.88);
	vec3 N = normalize(g + (T * nx.x + B * nx.y) * 1.25);
	float gloss = clamp(m.b + puddle * 0.9, 0.0, 1.0);
	vec3 baked = COLOR.rgb * 2.6;
	vec3 V = (CAMERA_POSITION_WORLD - wp) / max(distance(CAMERA_POSITION_WORLD, wp), 0.001);
	float relief = abs(g.y) > 0.6 ? 1.0 : 1.0 + (N.y - g.y) * 0.9;
	vec3 spec = vec3(0.0); vec3 diff = vec3(0.0);
	float sh = mix(10.0, 260.0, gloss * gloss);
	for (int i = 0; i < 6; i++){
		vec3 L = lp[i].xyz - wp; float d = length(L); L /= max(d, 0.01);
		float at = lp[i].w * clamp(1.0 - d / 17.0, 0.0, 1.0); at *= at;
		vec3 H = L + V; H /= max(length(H), 0.001);
		spec += lc[i] * at * pow(max(dot(N, H), 0.0), sh) * (0.3 + sh * 0.012);
		diff += lc[i] * at * (max(dot(N, L), 0.0) - max(dot(g, L), 0.0));
	}
	float f = 0.05 + 0.95 * pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 4.0);
	vec3 refl = spec * gloss * (0.25 + f * 1.6);
	a *= 1.0 - puddle * 0.45;
	if (wet > 0.0){
		vec3 env = min(baked, vec3(1.2)) * a * 0.9;
		if (mirror_on > 0.5 && abs(wp.y - mirror_y) < 0.12){
			vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + nx * vec2(0.05, 0.09) * (1.0 - puddle * 0.6);
			float bl = (1.0 - gloss) * 0.012;
			env = (texture(mirror, uv).rgb * 2.0 + texture(mirror, uv + vec2(0.0, bl)).rgb + texture(mirror, uv - vec2(0.0, bl)).rgb) * 0.25;
			env = pow(env, vec3(2.0)) * 1.5;
		}
		refl += env * gloss * wet * (0.10 + f * 0.9);
	}
	ALBEDO = a;
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
	ROUGHNESS = 1.0 - gloss * 0.75;
	SPECULAR = 0.4;
	EMISSION = a * max(baked * relief + diff * 0.55, vec3(0.0)) + refl;
	EMISSION = clamp(EMISSION, vec3(0.0), vec3(6.0));
}
