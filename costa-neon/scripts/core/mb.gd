class_name MB
## MeshBuilder: monta malhas low-poly por código (loft, caixa, tubo, triângulos) com winding automático.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var ix := PackedInt32Array()
var col := Color.WHITE
var u := Vector2.ZERO
var u2 := Vector2.ZERO
var xf := Transform3D.IDENTITY

## superfície da biblioteca de detalhes gravada no alfa da cor (-1 = lisa); a ordem é a de shaders/detail.gdshaderinc
enum {REBOCO, TIJOLO, CONCRETO, PASTILHA, PEDRA, CORRUGADO, TELHA, PORTUGUESA, PLACAS, GRAMA, AREIA, ROCHA, ASFALTO, TECIDO, CASCA, FOLHAGEM, MADEIRA, CHAPA, COBOGO, TERRA}
static func mat(k: Color, layer: int) -> Color:
	return Color(k.r, k.g, k.b, 1.0 - (layer + 1) * 0.02)

func vert(p: Vector3, nn: Vector3, uv_: Variant = null) -> int:
	v.append(xf * p)
	n.append((xf.basis * nn).normalized())
	c.append(col)
	uv.append(u if uv_ == null else uv_)
	uv2.append(u2)
	return v.size() - 1

## Godot: frente = horário. Corrige a ordem conforme a normal desejada.
func tri_i(a: int, b: int, d: int) -> void:
	var fn := (v[b] - v[a]).cross(v[d] - v[a])
	if fn.dot(n[a] + n[b] + n[d]) > 0.0:
		ix.append_array([a, d, b])
	else:
		ix.append_array([a, b, d])

func tri(a: Vector3, b: Vector3, d: Vector3, nn := Vector3.ZERO) -> void:
	if nn == Vector3.ZERO: nn = (b - a).cross(d - a).normalized()
	var i := vert(a, nn); vert(b, nn); vert(d, nn)
	tri_i(i, i + 1, i + 2)

func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, nn := Vector3.ZERO, uvr := false) -> void:
	if nn == Vector3.ZERO: nn = (b - a).cross(d - a).normalized()
	var i := vert(a, nn, Vector2(0, 0) if uvr else null)
	vert(b, nn, Vector2(1, 0) if uvr else null)
	vert(d, nn, Vector2(1, 1) if uvr else null)
	vert(e, nn, Vector2(0, 1) if uvr else null)
	tri_i(i, i + 1, i + 2)
	tri_i(i, i + 2, i + 3)

func box(ce: Vector3, s: Vector3, uvr := false) -> void:
	var h := s * 0.5
	for ax in 3:
		for sg: float in [-1.0, 1.0]:
			var nn := Vector3.ZERO; nn[ax] = sg
			var a := Vector3.ZERO; a[(ax + 1) % 3] = 1.0
			var b := Vector3.ZERO; b[(ax + 2) % 3] = 1.0
			if ax == 0: # garante UV.x horizontal nas laterais
				var t := a; a = b; b = t
			elif ax == 1:
				var t := a; a = b; b = t
			var o := ce + nn * h
			var pa := a * h; var pb := b * h
			quad(o - pa - pb, o + pa - pb, o + pa + pb, o - pa + pb, nn, uvr)

## liga anéis de mesmo tamanho com normais suaves; caps fecha as pontas
func loft(rings: Array, closed := true, caps := true) -> void:
	var k: int = (rings[0] as PackedVector3Array).size()
	var nr := rings.size()
	var acc: Array[PackedVector3Array] = []
	for r in nr:
		var z := PackedVector3Array(); z.resize(k)
		acc.append(z)
	var sgn := 0.0
	var cen := []
	for r in nr:
		var m := Vector3.ZERO
		for p: Vector3 in rings[r]: m += p
		cen.append(m / k)
	var lim := k if closed else k - 1
	for r in nr - 1:
		for q in lim:
			var q2 := (q + 1) % k
			var a: Vector3 = rings[r][q]; var b: Vector3 = rings[r][q2]
			var d: Vector3 = rings[r + 1][q2]; var e: Vector3 = rings[r + 1][q]
			var fn := (d - a).cross(e - b)
			sgn += fn.dot((a + b + d + e) * 0.25 - (cen[r] + cen[r + 1]) * 0.5)
			acc[r][q] += fn; acc[r][q2] += fn; acc[r + 1][q2] += fn; acc[r + 1][q] += fn
	var g := 1.0 if sgn >= 0.0 else -1.0
	var base := v.size()
	for r in nr:
		for q in k:
			vert(rings[r][q], (acc[r][q] * g).normalized() if acc[r][q].length_squared() > 1e-12 else Vector3.UP)
	for r in nr - 1:
		for q in lim:
			var q2 := (q + 1) % k
			var a := base + r * k + q; var b := base + r * k + q2
			tri_i(a, b, b + k)
			tri_i(a, b + k, a + k)
	if caps and closed:
		for r: int in [0, nr - 1]:
			var other: int = 1 if r == 0 else nr - 2
			var nn: Vector3 = (cen[r] - cen[other]).normalized()
			var ci := vert(cen[r], nn)
			for q in k: vert(rings[r][q], nn)
			for q in k: tri_i(ci, ci + 1 + q, ci + 1 + (q + 1) % k)

static func ring(ce: Vector3, rx: float, rz: float, k := 8, rot := 0.0) -> PackedVector3Array:
	var o := PackedVector3Array()
	for q in k:
		var a := TAU * q / k + rot
		o.append(ce + Vector3(cos(a) * rx, 0, sin(a) * rz))
	return o

func tube(a: Vector3, b: Vector3, r0: float, r1: float, k := 6, caps := true) -> void:
	var d := (b - a).normalized()
	var s := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
	var t := s.cross(d)
	var ra := PackedVector3Array(); var rb := PackedVector3Array()
	for q in k:
		var an := TAU * q / k
		var o := s * cos(an) + t * sin(an)
		ra.append(a + o * r0); rb.append(b + o * r1)
	loft([ra, rb], true, caps)

func ball(ce: Vector3, r: Vector3, k := 8, m := 5) -> void:
	var rs := []
	for i in m + 1:
		var a := PI * i / m
		rs.append(ring(ce + Vector3(0, -cos(a) * r.y, 0), maxf(sin(a), 0.02) * r.x, maxf(sin(a), 0.02) * r.z, k))
	loft(rs, true, false)

func arrays() -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = ix
	return a

func commit(mat: Material = null) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays())
	if mat: m.surface_set_material(0, mat)
	return m
