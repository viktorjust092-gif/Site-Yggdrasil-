class_name Malha
## Construtor de malhas: primitivas com cor, metal, brilho, camada de textura e parte do corpo.
var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var u := PackedVector2Array(); var w := PackedVector2Array(); var ix := PackedInt32Array()
var cor := Color(.5,.5,.5); var emi := 0.0; var met := 0.0; var rug := .8; var cam := 17.0; var pt := 0.0; var t := Transform3D.IDENTITY
func m(co: Color, camada := 17.0, metal := 0.0, rugo := .8, brilho := 0.0) -> Malha: cor = co; cam = camada; met = metal; rug = rugo; emi = brilho; return self
func p(parte: float) -> Malha: pt = parte; return self
func vt(a: Vector3, b: Vector3, k := 1.0) -> int:
	v.append(t * a); n.append((t.basis * b).normalized()); c.append(Color(cor.r * k, cor.g * k, cor.b * k, emi)); u.append(Vector2(met, rug)); w.append(Vector2(pt, cam)); return v.size() - 1
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, k := 1.0) -> void:
	var nn := (b - a).cross(d - a).normalized(); var i := vt(a, nn, k); vt(b, nn, k); vt(d, nn, k); vt(e, nn, k)
	ix.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
func tri(a: Vector3, b: Vector3, d: Vector3, k := 1.0) -> void:
	var nn := (b - a).cross(d - a).normalized(); var i := vt(a, nn, k); vt(b, nn, k); vt(d, nn, k); ix.append_array([i, i + 2, i + 1])
## caixa com topo afunilado (tx, tz) e chanfro barato
func caixa(o: Vector3, s: Vector3, tx := 1.0, tz := 1.0, inc := Vector2.ZERO) -> void:
	var h := s * .5; var a: Array[Vector3] = []
	for y in [-1, 1]:
		var fx: float = h.x * (tx if y > 0 else 1.0); var fz: float = h.z * (tz if y > 0 else 1.0); var d := Vector3(inc.x, 0, inc.y) if y > 0 else Vector3.ZERO
		a.append(o + d + Vector3(-fx, y * h.y, -fz)); a.append(o + d + Vector3(fx, y * h.y, -fz)); a.append(o + d + Vector3(fx, y * h.y, fz)); a.append(o + d + Vector3(-fx, y * h.y, fz))
	quad(a[3], a[2], a[6], a[7]); quad(a[1], a[0], a[4], a[5]); quad(a[2], a[1], a[5], a[6]); quad(a[0], a[3], a[7], a[4]); quad(a[7], a[6], a[5], a[4], 1.12); quad(a[0], a[1], a[2], a[3], .7)
func _base(d: Vector3) -> Basis:
	d = d.normalized(); var x := (Vector3.RIGHT if absf(d.y) > .9 else Vector3.UP).cross(d).normalized(); return Basis(x, d, x.cross(d))
func tubo(a: Vector3, b: Vector3, r0: float, r1: float, s := 8, tampa := true) -> void:
	var B := _base(b - a); var i0 := v.size(); var sl := (r0 - r1) / maxf(.001, a.distance_to(b))
	for i in s + 1:
		var g := TAU * i / s; var d := B * Vector3(cos(g), 0, sin(g)); var nn := (d + B.y * sl); vt(a + d * r0, nn, .9); vt(b + d * r1, nn, 1.05)
	for i in s: var q := i0 + i * 2; ix.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
	if tampa:
		for e in [[a, r0, -B.y], [b, r1, B.y]]:
			if e[1] < .012: continue
			var k := vt(e[0], e[2])
			for i in s + 1: var g := TAU * i / s; vt(e[0] + B * Vector3(cos(g), 0, sin(g)) * e[1], e[2])
			for i in s: ix.append_array([k, k + 1 + i, k + 2 + i] if e[2] == B.y else [k, k + 2 + i, k + 1 + i])
## torno: perfil [raio, y]
func torno(pf: Array, s := 10, o := Vector3.ZERO, ex := 1.0, ez := 1.0) -> void:
	var i0 := v.size(); var L := pf.size()
	for j in L:
		var a: Array = pf[maxi(0, j - 1)]; var b: Array = pf[mini(L - 1, j + 1)]; var dn := Vector2(b[1] - a[1], a[0] - b[0]).normalized()
		for i in s + 1: var g := TAU * i / s; vt(o + Vector3(cos(g) * pf[j][0] * ex, pf[j][1], sin(g) * pf[j][0] * ez), Vector3(cos(g) * dn.x / ex, dn.y, sin(g) * dn.x / ez))
	for j in L - 1:
		for i in s: var q := i0 + j * (s + 1) + i; ix.append_array([q, q + s + 1, q + 1, q + 1, q + s + 1, q + s + 2])
func esf(o: Vector3, r: Vector3, s := 10, an := 6) -> void:
	var i0 := v.size()
	for j in an + 1:
		var f := PI * j / an
		for i in s + 1: var g := TAU * i / s; var d := Vector3(sin(f) * cos(g), cos(f), sin(f) * sin(g)); vt(o + d * r, d / r)
	for j in an:
		for i in s: var q := i0 + j * (s + 1) + i; ix.append_array([q, q + 1, q + s + 1, q + 1, q + s + 2, q + s + 1])
## pedra facetada
func pedra(o: Vector3, r: Vector3, sd: int, s := 9, an := 6, ru := .35) -> void:
	var g := []; var R := RandomNumberGenerator.new(); R.seed = sd
	for j in an + 1:
		var l := []; var top := R.randf_range(1.0 - ru, 1.0)
		for i in s: var f := PI * j / an; var a := TAU * (i + .5 * (j % 2)) / s; var k := R.randf_range(1.0 - ru, 1.0) if j > 0 and j < an else top; l.append(o + Vector3(sin(f) * cos(a), cos(f), sin(f) * sin(a)) * r * k)
		g.append(l)
	for j in an:
		for i in s:
			var a: Vector3 = g[j][i]; var b: Vector3 = g[j][(i + 1) % s]; var d: Vector3 = g[j + 1][i]; var e: Vector3 = g[j + 1][(i + 1) % s]; var k := R.randf_range(.82, 1.12)
			if j > 0: tri(a, b, d, k)
			if j < an - 1: tri(b, e, d, k * .97)
## cristal/espinho facetado
func cristal(a: Vector3, d: Vector3, r: float, s := 6) -> void:
	var B := _base(d); var h := d.length(); var i0 := []; var i1 := []
	for i in s: var g := TAU * i / s; var q := B * Vector3(cos(g), 0, sin(g)); i0.append(a + q * r * .75); i1.append(a + q * r + d * .68)
	for i in s: var j := (i + 1) % s; var k := .75 + .35 * (i % 3) / 2.0; quad(i0[j], i0[i], i1[i], i1[j], k); tri(i1[j], i1[i], a + d, k * 1.25)
## lamina: contorno 2D (x,y) extrudado em z com fio
func lamina(pts: Array, esp: float) -> void:
	var q := PackedVector2Array(); for z in pts: q.append(Vector2(z[0], z[1]))
	var ct := Vector2.ZERO; for z in q: ct += z / q.size()
	var tr := Geometry2D.triangulate_polygon(q)
	for i in range(0, tr.size(), 3):
		var a := q[tr[i]]; var b := q[tr[i + 1]]; var d := q[tr[i + 2]]
		for z in [1.0, -1.0]:
			var f := func(k: Vector2) -> Vector3: return Vector3(k.x, k.y, z * esp * (.35 if k.distance_to(ct) > .1 else 1.0))
			var i0 := v.size()
			for k in [a, b, d]: var pp: Vector3 = f.call(k); vt(pp, Vector3((k.x - ct.x) * 1.5, 0, z).normalized(), 1.1)
			ix.append_array([i0, i0 + 1, i0 + 2])
	for i in q.size(): var a := q[i]; var b := q[(i + 1) % q.size()]; var e := esp * .35; quad(Vector3(a.x, a.y, e), Vector3(b.x, b.y, e), Vector3(b.x, b.y, -e), Vector3(a.x, a.y, -e), 1.3)
func aro(o: Vector3, R: float, r: float, B := Basis.IDENTITY, s := 14, de := 0.0, ate := TAU) -> void:
	for i in s: var a := lerpf(de, ate, float(i) / s); var b := lerpf(de, ate, float(i + 1) / s); tubo(o + B * Vector3(cos(a), sin(a), 0) * R, o + B * Vector3(cos(b), sin(b), 0) * R, r, r, 5, false)
## nuvem de folhas com normal macia
func folhas(o: Vector3, R: Vector3, q: int, tam: float, rn: RandomNumberGenerator, vento := 1.0) -> void:
	var g := pt; pt = vento
	for i in q:
		var d := Vector3(rn.randfn(), rn.randfn(), rn.randfn()).normalized(); var ps := o + d * R * pow(rn.randf(), .4); var B := _base(Vector3(rn.randfn(), rn.randfn() + .6, rn.randfn())); var s := tam * rn.randf_range(.6, 1.25); var k := rn.randf_range(.25, 1.0) * (.55 + .45 * clampf((d.y + 1.0) * .6, 0, 1)); var nn := (d + Vector3.UP * .5).normalized()
		var i0 := vt(ps - B.x * s, nn, 1); vt(ps + B.z * s * .55, nn, 1); vt(ps + B.x * s, nn, 1); vt(ps - B.z * s * .55, nn, 1)
		for j in 4: c[i0 + j] = Color(k, k, k, 0)
		ix.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
	pt = g
## Godot usa face frontal horaria: acerta a ordem de cada triangulo pela normal
func _ordem() -> void:
	for k in range(0, ix.size(), 3):
		var a := ix[k]; var b := ix[k + 1]; var d := ix[k + 2]
		if (v[b] - v[a]).cross(v[d] - v[a]).dot(n[a] + n[b] + n[d]) > 0.0: ix[k + 1] = d; ix[k + 2] = b
func arrs() -> Array:
	_ordem()
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = w; a[Mesh.ARRAY_INDEX] = ix; return a
func fim(mat: Material = null) -> ArrayMesh:
	var x := ArrayMesh.new(); x.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs()); if mat: x.surface_set_material(0, mat)
	return x
