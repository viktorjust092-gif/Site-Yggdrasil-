// Feixe volumetrico falso: cone aditivo com poeira em movimento e bordas suaves.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
varying float hy; varying vec3 wp; varying float far; varying vec3 k;
void vertex(){
	hy = 0.5 - VERTEX.y; k = COLOR.rgb;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = distance(CAMERA_POSITION_WORLD.xz, MODEL_MATRIX[3].xz);
	far = (1.0 - smoothstep(22.0, 38.0, d)) * smoothstep(0.6, 3.0, d);
	if (far <= 0.001) VERTEX = vec3(0.0);
}
void fragment(){
	float e = abs(dot(normalize(NORMAL), VIEW)); e = smoothstep(0.05, 0.95, e); e = pow(e, 1.4);
	float n = sin(wp.x * 2.1 + TIME * 0.35) * sin(wp.y * 1.7 - TIME * 0.22) * sin(wp.z * 2.3 + TIME * 0.27);
	float fall = (1.0 - hy) * (1.35 - 0.7 * hy) * smoothstep(0.0, 0.05, hy);
	ALBEDO = k * e * fall * far * 2.6 * (0.8 + 0.45 * n);
}
