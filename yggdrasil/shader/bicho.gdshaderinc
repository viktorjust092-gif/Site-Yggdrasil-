// Esqueleto procedural das criaturas (vertices), compartilhado com o contorno do heroi.
// Quem inclui traz base.gdshaderinc (ou comum) e pode definir FIM.
uniform int rig = 0; uniform bool unico = false; uniform vec4 dados = vec4(0.0); uniform vec4 aura : source_color = vec4(0.0); uniform float some = 0.0;
varying vec3 op; varying vec3 on; varying vec3 wp; varying vec3 wn; varying flat float cam; varying flat vec4 D;
mat3 rx(float a){float s=sin(a),c=cos(a);return mat3(vec3(1,0,0),vec3(0,c,s),vec3(0,-s,c));}
mat3 ry(float a){float s=sin(a),c=cos(a);return mat3(vec3(c,0,-s),vec3(0,1,0),vec3(s,0,c));}
mat3 rz(float a){float s=sin(a),c=cos(a);return mat3(vec3(c,s,0),vec3(-s,c,0),vec3(0,0,1));}
void gira(inout vec3 v, inout vec3 n, vec3 p, mat3 m){v=m*(v-p)+p;n=m*n;}
void vertex() {
	D = unico ? dados : INSTANCE_CUSTOM; int p = int(UV2.x + 0.5); cam = UV2.y; vec3 v = VERTEX, n = NORMAL; op = v; on = n;
	float ph = D.x, mv = D.y, k = floor(D.z), pr = fract(D.z), s = sin(ph), c = cos(ph), T = g_t + ph * 0.13;
	float st = smoothstep(0.28, 0.5, pr), e = smoothstep(0.0, 0.14, pr) * (1.0 - smoothstep(0.66, 1.0, pr)); if (k < 0.5) e = 0.0;
	float resp = sin(T * 1.7) * 0.03;
	if (rig == 0) {
		float aR = s * 0.75 * mv + resp, aL = -s * 0.75 * mv + resp, cR = -(0.3 + 0.7 * mv), cL = cR, sy = s * 0.16 * mv, sx = 0.20 * mv + resp * 0.5, zR = -0.10, zL = 0.10;
		if (k == 1.0) { sy = mix(sy, mix(-1.15, 1.2, st), e); aR = mix(aR, -1.4, e); cR = mix(cR, -0.25, e); aL = mix(aL, -0.8, e); sx = mix(sx, 0.18, e); }
		if (k == 2.0) { aR = mix(aR, mix(-3.0, -0.75, st), e); aL = mix(aL, mix(-3.0, -0.75, st), e); cR = mix(cR, mix(-0.9, -0.1, st), e); cL = cR; sx = mix(sx, mix(-0.4, 0.62, st), e); zL = mix(zL, -0.35, e); }
		if (k == 3.0) { aR = mix(aR, -1.45, e); cR = mix(cR, mix(-2.1, -0.05, st), e); sy = mix(sy, mix(-0.7, 0.6, st), e); }
		if (k == 4.0) { float rc = (1.0 - st) * 0.0 + st * (1.0 - smoothstep(0.5, 0.8, pr)) * 0.35; aR = mix(aR, -1.5 - rc, e); aL = mix(aL, -1.45 - rc * 0.5, e); cR = mix(cR, -0.12, e); cL = mix(cL, -0.25, e); zL = mix(zL, -0.4, e); }
		if (k == 5.0) { aR = mix(aR, mix(-2.9, -1.3, st), e); cR = mix(cR, mix(-1.0, -0.1, st), e); aL = mix(aL, -1.0, e); sy = mix(sy, mix(-0.5, 0.4, st), e); }
		if (k == 6.0) { aR = -1.45; cR = -0.1; aL = -1.2; zL = 0.9; }
		vec3 sp = vec3(0, 0.98, 0);
		if (p == 8) { gira(v, n, vec3(-0.13, 0.5, 0.02), rx(max(0.0, c) * 1.25 * mv + 0.08)); p = 7; } if (p == 10) { gira(v, n, vec3(0.13, 0.5, 0.02), rx(max(0.0, -c) * 1.25 * mv + 0.08)); p = 9; }
		if (p == 7) gira(v, n, vec3(-0.13, 0.95, 0), rx(-s * 0.85 * mv) * rz(-0.05)); if (p == 9) gira(v, n, vec3(0.13, 0.95, 0), rx(s * 0.85 * mv) * rz(0.05));
		if (p == 4) { gira(v, n, vec3(-0.31, 1.16, 0), rx(cR)); p = 3; } if (p == 6) { gira(v, n, vec3(0.31, 1.16, 0), rx(cL)); p = 5; }
		if (p == 3) gira(v, n, vec3(-0.29, 1.46, 0), rx(aR) * rz(zR)); if (p == 5) gira(v, n, vec3(0.29, 1.46, 0), rx(aL) * rz(zL));
		if (p == 2) gira(v, n, vec3(0, 1.55, 0), rx(-sx * 0.6 + resp) * ry(-sy * 0.7));
		if (p == 11) { float q = clamp((1.5 - v.y) / 1.3, 0.0, 1.0); gira(v, n, vec3(0, 1.5, -0.16), rx((0.10 + 0.75 * mv + 0.07 * sin(T * 3.1 + v.y * 4.0 + v.x * 3.0) + 0.12 * mv * sin(T * 11.0 + v.y * 5.0)) * (0.4 + 0.6 * q))); }
		if (p >= 1 && p <= 6 || p == 11) gira(v, n, sp, ry(sy) * rx(sx));
		v.y += abs(c) * 0.07 * mv; if (k == 6.0) gira(v, n, vec3(0), ry(pr * 12.566));
	} else if (rig == 1) {
		float g = 0.75 * mv; float a = 0.0; vec3 pv = vec3(0);
		if (p >= 3 && p <= 6) { bool fr = p < 5; float o = ph + (p == 4 || p == 5 ? 0.5 : 0.0) + (fr ? 0.0 : 3.1); a = sin(o) * g; pv = vec3(v.x > 0.0 ? 0.2 : -0.2, 0.8, fr ? 0.45 : -0.45); if (v.y < 0.4) gira(v, n, vec3(pv.x, 0.4, pv.z), rx(max(0.0, cos(o)) * 1.1 * mv)); gira(v, n, pv, rx(-a)); }
		if (p == 1) gira(v, n, vec3(0, 0.95, 0.55), rx(0.12 * s * mv + resp + e * mix(-0.5, 0.6, st)) * ry(sin(T * 0.7) * 0.2 * (1.0 - mv))); if (p == 7) gira(v, n, vec3(0, 0.9, -0.6), ry(sin(T * 3.0) * 0.4) * rx(0.3 * mv));
		if (p == 8) gira(v, n, vec3(0.15, 1.1, 0.1), rz(sin(T * 4.0) * 0.5)); if (p == 9) gira(v, n, vec3(-0.15, 1.1, 0.1), rz(-sin(T * 4.0) * 0.5));
		gira(v, n, vec3(0, 0.7, 0), rx(s * 0.10 * mv + e * mix(-0.5, 0.25, st))); v.y += abs(c) * 0.10 * mv + e * sin(st * 3.14) * 0.5; v.z += e * st * 0.5;
	} else if (rig == 2) {
		if (p >= 3) { int i = p - 3; float o = ph * 1.4 + float(i) * 2.4, sd = v.x > 0.0 ? 1.0 : -1.0; vec3 pv = vec3(sd * 0.18, 0.5, 0.0); gira(v, n, pv, ry(sin(o) * 0.35 * mv * sd) * rz(max(0.0, cos(o)) * 0.3 * mv * sd)); if (i < 2 || i == 4 || i == 5) gira(v, n, pv, rx(-e * mix(1.0, -0.3, st) * (p < 5 || p == 7 ? 1.0 : 0.0))); }
		v.y += resp + abs(s) * 0.04 * mv; v.z += e * st * 0.45; if (p < 3) gira(v, n, vec3(0, 0.5, 0), rx(-e * mix(0.5, -0.3, st)));
	} else if (rig == 3) {
		float q = clamp(1.25 - v.y, 0.0, 1.5); v.x += sin(T * 2.2 + v.y * 3.5) * 0.12 * q; v.z += (cos(T * 1.8 + v.y * 3.0) * 0.10 - 0.45 * mv) * q;
		if (p == 3) gira(v, n, vec3(-0.25, 1.4, 0), rx(-0.9 - e * mix(1.6, 0.4, st) + 0.15 * sin(T * 1.9))); if (p == 5) gira(v, n, vec3(0.25, 1.4, 0), rx(-0.9 - e * mix(1.6, 0.4, st) + 0.15 * sin(T * 1.6 + 1.0)));
		v.y += 0.22 + 0.12 * sin(T * 1.6);
	} else if (rig == 4) {
		float f = sin(T * 11.0) * 0.75; if (p == 3) gira(v, n, vec3(-0.12, 1.2, 0), rz(f + 0.2)); if (p == 5) gira(v, n, vec3(0.12, 1.2, 0), rz(-f - 0.2));
		v.y += 0.35 - f * 0.10 - e * sin(st * 3.14) * 0.6; gira(v, n, vec3(0, 1.2, 0), rx(0.35 * mv));
	} else if (rig == 5) { float q = sin(ph * 0.8) * 0.18 * mv + resp * 1.5 + e * mix(-0.25, 0.4, st); v.y *= 1.0 + q; v.xz *= 1.0 - q * 0.5; v.x += sin(T * 5.0 + v.y * 5.0) * 0.02;
	} else if (rig == 6) { float q = smoothstep(0.9, -1.6, v.z); v.x += sin(v.z * 3.2 - ph * 0.9 - T * 1.5) * 0.28 * q; if (p == 1) gira(v, n, vec3(0, 0.5, 0.2), rx(e * mix(-0.6, 0.7, st) + resp)); v.z += e * st * 0.7 * (1.0 - q);
	} else if (rig == 7) { v.y += 0.25 + 0.14 * sin(T * 1.8); if (p == 3) { float q = clamp(1.0 - v.y, 0.0, 1.2); v.x += sin(T * 2.6 + v.y * 5.0 + v.z * 4.0) * 0.16 * q; v.z += cos(T * 2.1 + v.y * 4.0 + v.x * 5.0) * 0.16 * q; } }
	if (D.w > 1.0) { float m = D.w - 1.0, q = smoothstep(0.0, 0.45, m); if (rig < 3) gira(v, n, vec3(0), rx(-1.35 * q)); v.y += 0.12 * q; }
	VERTEX = v; NORMAL = n; wp = (MODEL_MATRIX * vec4(v, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * n;
#ifdef FIM
	FIM
#endif
}
