class_name Props
## Malhas de mobiliário urbano, vegetação e feixes. Cada malha existe uma única vez na memória.

static var mesh := {}

static func init() -> void:
	if not mesh.is_empty(): return
	mesh.box = _unit_box()
	mesh.cyl = _unit_cyl()
	mesh.casa = _casa()
	mesh.ponto = _quad_xy()
	mesh.lamp = _lamp()
	mesh.signal = _signal()
	mesh.cone_beam = _cone_beam(16)
	mesh.quad = _flat_quad()
	mesh.bquad = _bill_quad()
	mesh.crane = _crane()
	mesh.roof = _roof()
	mesh.roof4 = _roof4()
	mesh.roof1 = _roof1()
	mesh.poste = _poste()
	mesh.rock = _rock()
	mesh.cactus = _cactus()
	Flora.init(mesh)
	mesh.hay = _hay()
	mesh.fence = _fence()

static func _cactus() -> ArrayMesh:
	var b := MB.new()
	_nervura(b, PackedVector3Array([Vector3.ZERO, Vector3(0, 0.3, 0), Vector3(0, 1.6, 0), Vector3(0, 2.9, 0), Vector3(0, 3.35, 0), Vector3(0, 3.55, 0)]), [0.22, 0.27, 0.29, 0.27, 0.19, 0.03], 9)
	for s: float in [-1.0, 1.0]:
		var y := 1.5 + s * 0.3
		_nervura(b, PackedVector3Array([Vector3(s * 0.15, y - 0.05, 0), Vector3(s * 0.55, y, 0), Vector3(s * 0.80, y + 0.20, 0), Vector3(s * 0.84, y + 0.6, 0), Vector3(s * 0.84, y + 1.25, 0), Vector3(s * 0.84, y + 1.42, 0)]), [0.13, 0.15, 0.165, 0.165, 0.13, 0.02], 7)
	b.u2 = Vector2.ZERO
	b.col = Color(0.82, 0.20, 0.42)
	for q in 5: b.ball(Vector3(cos(q * 1.26) * 0.10, 3.52, sin(q * 1.26) * 0.10), Vector3(0.05, 0.09, 0.05), 5, 3)
	return _p(b)

## caule com gomos: anéis em estrela, claros na crista e escuros no sulco
static func _nervura(b: MB, eixo: PackedVector3Array, raio: Array, g: int) -> void:
	var rs := []
	for i in eixo.size():
		var d := (eixo[mini(i + 1, eixo.size() - 1)] - eixo[maxi(i - 1, 0)]).normalized()
		var s := d.cross(Vector3.BACK).normalized()
		var t := s.cross(d)
		var an := PackedVector3Array()
		for q in g * 2:
			var a := TAU * q / (g * 2)
			var r: float = raio[i] * (1.0 if q % 2 == 0 else 0.76)
			an.append(eixo[i] + (s * cos(a) + t * sin(a)) * r)
		rs.append(an)
	var i0 := b.v.size()
	b.col = Color(0.17, 0.30, 0.15)
	b.loft(rs, true, false)
	for i in range(i0, b.v.size()): b.c[i] = Color(0.27, 0.40, 0.21) if (i - i0) % 2 == 0 else Color(0.095, 0.185, 0.085)

static func _hay() -> ArrayMesh:
	var b := MB.new()
	b.col = MB.mat(Color(0.66, 0.50, 0.20), MB.FOLHAGEM)
	b.tube(Vector3(-0.75, 0.8, 0), Vector3(0.75, 0.8, 0), 0.82, 0.82, 16, false)
	for s: float in [-1.0, 1.0]: # rolo enrolado: espiral marcada na tampa
		for q in 5:
			b.col = MB.mat(Color(0.66, 0.50, 0.20) * (1.0 if q % 2 == 0 else 0.72), MB.FOLHAGEM)
			var r0 := 0.82 - q * 0.164
			var a := _disco(s * 0.75, r0)
			var c := _disco(s * (0.75 + (0.02 if q % 2 == 0 else -0.01)), maxf(r0 - 0.164, 0.004))
			for k in 16: b.quad(a[k], a[(k + 1) % 16], c[(k + 1) % 16], c[k], Vector3(s, 0, 0))
	b.col = Color(0.85, 0.80, 0.68)
	for x: float in [-0.45, 0.0, 0.45]: b.tube(Vector3(x - 0.012, 0.8, 0), Vector3(x + 0.012, 0.8, 0), 0.828, 0.828, 16, false)
	return _p(b)

static func _disco(x: float, r: float) -> PackedVector3Array:
	var o := PackedVector3Array()
	for q in 16: o.append(Vector3(x, 0.8 + sin(TAU * q / 16.0) * r, cos(TAU * q / 16.0) * r))
	return o

static func _fence() -> ArrayMesh:
	var b := MB.new()
	b.col = MB.mat(Color(0.42, 0.31, 0.21), MB.MADEIRA)
	for x: float in [-3.0, 0.0, 3.0]:
		b.box(Vector3(x, 0.6, 0), Vector3(0.15, 1.3, 0.15))
		b.box(Vector3(x, 1.27, 0), Vector3(0.18, 0.05, 0.18))
	for y: float in [0.38, 0.72, 1.06]: b.box(Vector3(0, y, 0.09), Vector3(8.0, 0.13, 0.04))
	return _p(b)

static func _p(b: MB) -> ArrayMesh: return b.commit(Mats.m.prop)

static func _unit_box() -> ArrayMesh:
	var b := MB.new()
	for ax in 3:
		for sg: float in [-1.0, 1.0]:
			var nn := Vector3.ZERO; nn[ax] = sg
			var h := Vector3.RIGHT if ax != 0 else Vector3.BACK
			var w := Vector3.UP if ax != 1 else Vector3.BACK
			var o := nn * 0.5
			b.quad(o - h * 0.5 - w * 0.5, o + h * 0.5 - w * 0.5, o + h * 0.5 + w * 0.5, o - h * 0.5 + w * 0.5, nn, true)
	return b.commit(Mats.m.facade)

## caixa unitária com base em y = 0 e telhado de duas águas que o shader levanta; UV2: parte e cumeeira (far_city.gdshader)
static func _casa() -> ArrayMesh:
	var b := MB.new()
	for q: Array in [[Vector3.RIGHT, Vector3.BACK], [Vector3.LEFT, Vector3.BACK], [Vector3.BACK, Vector3.RIGHT], [Vector3.FORWARD, Vector3.RIGHT]]:
		var o: Vector3 = q[0] * 0.5
		var h: Vector3 = q[1] * 0.5
		b.u2 = Vector2.ZERO
		b.quad(o - h, o + h, o + h + Vector3.UP, o - h + Vector3.UP, q[0], true)
	for s: float in [-1.0, 1.0]:
		b.u2 = Vector2(1, 0)
		var nn := Vector3(0, 0.8, s * 0.6)
		var i := b.vert(Vector3(-0.5, 1, s * 0.5), nn, Vector2(0, 0))
		b.vert(Vector3(0.5, 1, s * 0.5), nn, Vector2(1, 0))
		b.u2 = Vector2(1, 1)
		b.vert(Vector3(0.5, 1.3, 0), nn, Vector2(1, 1))
		b.vert(Vector3(-0.5, 1.3, 0), nn, Vector2(0, 1))
		b.tri_i(i, i + 1, i + 2)
		b.tri_i(i, i + 2, i + 3)
		b.u2 = Vector2(2, 0)
		i = b.vert(Vector3(s * 0.5, 1, -0.5), Vector3(s, 0, 0), Vector2(0, 1))
		b.vert(Vector3(s * 0.5, 1, 0.5), Vector3(s, 0, 0), Vector2(1, 1))
		b.u2 = Vector2(2, 1)
		b.vert(Vector3(s * 0.5, 1.3, 0), Vector3(s, 0, 0), Vector2(0.5, 1))
		b.tri_i(i, i + 1, i + 2)
	return b.commit(null)

static func _quad_xy() -> ArrayMesh:
	var b := MB.new()
	b.quad(Vector3(-0.5, -0.5, 0), Vector3(0.5, -0.5, 0), Vector3(0.5, 0.5, 0), Vector3(-0.5, 0.5, 0), Vector3.BACK, true)
	return b.commit(null)

static func _unit_cyl() -> ArrayMesh:
	var b := MB.new()
	b.u2 = Vector2(1, 0)
	var k := 20
	for q in k:
		var a0 := TAU * q / k; var a1 := TAU * (q + 1) / k
		var d0 := Vector3(cos(a0), 0, sin(a0)); var d1 := Vector3(cos(a1), 0, sin(a1))
		var i := b.vert(d0 * 0.5 + Vector3(0, -0.5, 0), d0, Vector2(float(q) / k, 0))
		b.vert(d1 * 0.5 + Vector3(0, -0.5, 0), d1, Vector2(float(q + 1) / k, 0))
		b.vert(d1 * 0.5 + Vector3(0, 0.5, 0), d1, Vector2(float(q + 1) / k, 1))
		b.vert(d0 * 0.5 + Vector3(0, 0.5, 0), d0, Vector2(float(q) / k, 1))
		b.tri_i(i, i + 1, i + 2); b.tri_i(i, i + 2, i + 3)
		b.tri(Vector3(0, 0.5, 0), d0 * 0.5 + Vector3(0, 0.5, 0), d1 * 0.5 + Vector3(0, 0.5, 0), Vector3.UP)
	return b.commit(Mats.m.facade)

static func _blob(b: MB, ce: Vector3, r: float, k: int, m: int, sd: float) -> void:
	var rs := []
	for i in m + 1:
		var a := PI * i / m
		var rr := MB.ring(ce + Vector3(0, -cos(a) * r * 0.8, 0), maxf(sin(a), 0.03) * r, maxf(sin(a), 0.03) * r, k, i * 0.35)
		for q in rr.size():
			var o := rr[q] - ce
			rr[q] = ce + o * (1.0 + 0.24 * sin(o.x * 3.1 + sd) * cos(o.z * 2.7 + sd * 2.0) + 0.12 * sin(o.y * 5.0 + sd))
		rs.append(rr)
	b.loft(rs, true, false)

static func _lamp() -> ArrayMesh:
	var b := MB.new() # braço aponta para -Z
	b.col = Color(0.115, 0.125, 0.145)
	var rs := []
	for q: Array in [[0.0, 0.21], [0.05, 0.21], [0.07, 0.165], [0.85, 0.145], [0.92, 0.10], [3.2, 0.085], [3.24, 0.10], [3.34, 0.10], [3.38, 0.082], [6.6, 0.062]]: rs.append(MB.ring(Vector3(0, q[0], 0), q[1], q[1], 8))
	b.loft(rs, true, false)
	var p := Vector3(0, 6.55, 0)
	for q in 5: # pescoço de ganso
		var t := (q + 1) / 5.0
		var z := Vector3(0, 6.55 + 1.02 * sin(t * PI * 0.5), -2.2 * (1.0 - cos(t * PI * 0.5)) - 0.1 * t)
		b.tube(p, z, 0.058 - 0.004 * q, 0.054 - 0.004 * q, 6, false)
		p = z
	b.tube(Vector3(0, 6.0, 0), Vector3(0, 7.15, -0.62), 0.018, 0.018, 4, false)
	b.box(Vector3(0, 0.50, 0.150), Vector3(0.13, 0.30, 0.03))
	b.loft([_casco(7.62, 0.10, 0.36), _casco(7.58, 0.15, 0.44), _casco(7.49, 0.17, 0.46)], true, true)
	b.u2 = Vector2(1.6, 0)
	b.col = Color(1.0, 0.78, 0.46)
	b.loft([_casco(7.49, 0.13, 0.38), _casco(7.445, 0.10, 0.33)], true, true)
	return _p(b)

## contorno da luminária na altura y
static func _casco(y: float, rx: float, rz: float) -> PackedVector3Array: return MB.ring(Vector3(0, y, -2.48), rx, rz, 10)

static func _signal() -> ArrayMesh:
	var b := MB.new()
	b.col = Color(0.135, 0.14, 0.16)
	var rs := []
	for q: Array in [[0.0, 0.20], [0.04, 0.20], [0.06, 0.13], [0.9, 0.12], [0.94, 0.10], [5.6, 0.075]]: rs.append(MB.ring(Vector3(0, q[0], 0), q[1], q[1], 8))
	b.loft(rs)
	b.tube(Vector3(0, 5.35, 0), Vector3(0, 5.72, -1.4), 0.065, 0.058, 6, false)
	b.tube(Vector3(0, 5.72, -1.4), Vector3(0, 5.80, -4.75), 0.058, 0.045, 6)
	for z: float in [-4.4, -0.4]:
		var y := 5.02 if z < -1.0 else 3.4
		b.u2 = Vector2.ZERO
		b.col = Color(0.04, 0.04, 0.045)
		b.box(Vector3(0, y, z), Vector3(0.24, 1.04, 0.33))
		b.box(Vector3(0, y, z), Vector3(0.03, 1.30, 0.58))                         # anteparo com borda clara
		b.col = Color(0.78, 0.74, 0.62)
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(0, y, z + s * 0.285), Vector3(0.036, 1.30, 0.02))
			b.box(Vector3(0, y + s * 0.645, z), Vector3(0.036, 0.02, 0.58))
		b.col = Color(0.135, 0.14, 0.16)
		if z < -1.0: b.tube(Vector3(0, y + 0.5, z), Vector3(0, 5.8, z), 0.03, 0.03, 5)
		else: for s: float in [-0.38, 0.38]: b.box(Vector3(0, y + s, z * 0.45), Vector3(0.05, 0.05, 0.34))
		var cs := [Color(1, 0.06, 0.04), Color(1, 0.62, 0.05), Color(0.08, 1, 0.35)]
		for k in 3:
			var o := Vector3(0, y + 0.32 - k * 0.32, z)
			for x: float in [-1.0, 1.0]:
				b.u2 = Vector2.ZERO
				b.col = Color(0.03, 0.03, 0.035)
				var l := Vector3(x * 0.20, 0, 0)
				var m := o + Vector3(x * 0.12, 0, 0)
				for q in 6: # pala
					var a0 := lerpf(-0.15, PI + 0.15, q / 6.0)
					var a1 := lerpf(-0.15, PI + 0.15, (q + 1) / 6.0)
					var p0 := Vector3(0, sin(a0), cos(a0)) * 0.142
					var p1 := Vector3(0, sin(a1), cos(a1)) * 0.142
					var nn := Vector3(0, sin((a0 + a1) * 0.5), cos((a0 + a1) * 0.5))
					for f: float in [-1.0, 1.0]: b.quad(m + p0, m + p1, m + p1 + l, m + p0 + l, nn * f)
				b.col = cs[k]
				b.u2 = Vector2(0, k + 1)
				b.ball(o + Vector3(x * 0.122, 0, 0), Vector3(0.035, 0.122, 0.122), 10, 5)
	return _p(b)

## cone unitário: origem em 0, aponta para -Y, raio 1 e altura 1, com a base fechada
static func _cone_beam(k: int) -> ArrayMesh:
	var b := MB.new()
	for q in k:
		var a0 := TAU * q / k; var a1 := TAU * (q + 1) / k
		var d0 := Vector3(cos(a0), 0, sin(a0)); var d1 := Vector3(cos(a1), 0, sin(a1))
		var i := b.vert(d0 * 0.04, d0); b.vert(d1 * 0.04, d1)
		b.vert(d1 - Vector3.UP, d1); b.vert(d0 - Vector3.UP, d0)
		b.tri_i(i, i + 1, i + 2); b.tri_i(i, i + 2, i + 3)
		b.tri(-Vector3.UP, d0 - Vector3.UP, d1 - Vector3.UP, Vector3.DOWN)
	return b.commit(Mats.m.beam)

static func _flat_quad() -> ArrayMesh:
	var b := MB.new()
	b.quad(Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5), Vector3.UP, true)
	return b.commit(Mats.m.pool)

static func _bill_quad() -> ArrayMesh:
	var b := MB.new()
	b.quad(Vector3(-0.5, -0.5, 0), Vector3(0.5, -0.5, 0), Vector3(0.5, 0.5, 0), Vector3(-0.5, 0.5, 0), Vector3.BACK, true)
	return b.commit(Mats.m.halo)

static func _crane() -> ArrayMesh:
	var b := MB.new() # pórtico de porto, lança para +Z (mar)
	var o := Color(0.92, 0.36, 0.08)
	b.col = o
	for x: float in [-7.0, 7.0]:
		for z: float in [-8.0, 8.0]: b.box(Vector3(x, 14, z), Vector3(1.0, 28, 1.0))
		b.box(Vector3(x, 28, 0), Vector3(1.2, 1.4, 18)); b.box(Vector3(x, 12, 0), Vector3(0.8, 0.8, 16))
		b.tube(Vector3(x, 12, -8), Vector3(x, 28, 8), 0.3, 0.3, 4)
	b.box(Vector3(0, 28, -8), Vector3(14, 1.4, 1.2)); b.box(Vector3(0, 28, 8), Vector3(14, 1.4, 1.2))
	for x: float in [-1.6, 1.6]: b.box(Vector3(x, 30, 12), Vector3(0.8, 1.4, 62))
	b.box(Vector3(0, 38, 0), Vector3(1.0, 16, 1.0))
	b.tube(Vector3(0, 46, 0), Vector3(0, 30.5, 42), 0.18, 0.18, 4); b.tube(Vector3(0, 46, 0), Vector3(0, 30.5, -18), 0.18, 0.18, 4)
	b.col = Color(0.85, 0.85, 0.82); b.box(Vector3(0, 27.4, 24), Vector3(3, 2.4, 3.4))
	b.col = Color(0.1, 0.1, 0.12); b.tube(Vector3(0, 27, 24), Vector3(0, 14, 24), 0.08, 0.08, 4); b.box(Vector3(0, 13.6, 24), Vector3(2.6, 0.5, 6))
	b.col = Color(1, 0.1, 0.06); b.u2 = Vector2(2.0, 0)
	b.ball(Vector3(0, 46.6, 0), Vector3.ONE * 0.5, 6, 4); b.ball(Vector3(0, 31.4, 42.6), Vector3.ONE * 0.4, 6, 4)
	return _p(b)

const TINTA := Vector2(0, 8)      ## UV2.y = 8: cor da instância (ver prop.gdshader)
const BEIRAL := 0.56             ## meia largura do telhado unitário, com o beiral

## água do telhado: face de cima com telhas, forro embaixo e testeira na borda (pontos no sentido borda, borda, topo, topo)
static func _agua(b: MB, p: PackedVector3Array) -> void:
	b.u2 = TINTA
	b.col = MB.mat(Color(1, 1, 1), MB.TELHA)
	var n := (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	if n.y < 0.0: n = -n
	if p.size() == 4: b.quad(p[0], p[1], p[2], p[3], n)
	else: b.tri(p[0], p[1], p[2], n)
	b.u2 = Vector2.ZERO
	b.col = MB.mat(Color(0.33, 0.22, 0.14), MB.MADEIRA)
	var e := Vector3(0, -0.07, 0)
	if p.size() == 4: b.quad(p[0] + e, p[1] + e, p[2] + e, p[3] + e, -n)
	else: b.tri(p[0] + e, p[1] + e, p[2] + e, -n)
	b.col = MB.mat(Color(0.86, 0.82, 0.74), MB.MADEIRA)
	b.quad(p[0] + e, p[1] + e, p[1], p[0], Vector3(n.x, 0, n.z).normalized())

## duas águas; cumeeira ao longo de X
static func _roof() -> ArrayMesh:
	var b := MB.new()
	var q := BEIRAL
	for s: float in [-1.0, 1.0]:
		_agua(b, PackedVector3Array([Vector3(-q, 0, s * q), Vector3(q, 0, s * q), Vector3(q, 1, 0), Vector3(-q, 1, 0)]))
		b.u2 = Vector2.ZERO
		b.col = MB.mat(Color(0.86, 0.81, 0.72), MB.REBOCO)
		b.tri(Vector3(s * 0.5, 0, -0.5), Vector3(s * 0.5, 0, 0.5), Vector3(s * 0.5, 0.9, 0), Vector3(s, 0, 0))
		b.col = MB.mat(Color(0.86, 0.82, 0.74), MB.MADEIRA)
		for z: float in [-1.0, 1.0]: b.quad(Vector3(s * q, -0.07, z * q), Vector3(s * q, 0, z * q), Vector3(s * q, 1, 0), Vector3(s * q, 0.93, 0), Vector3(s, 0, 0))
	_cumeeira(b, Vector3(-q, 1, 0), Vector3(q, 1, 0))
	return _p(b)

static func _cumeeira(b: MB, a: Vector3, c: Vector3) -> void:
	b.u2 = TINTA
	b.col = Color(0.82, 0.82, 0.82)
	for s: float in [-1.0, 1.0]:
		b.quad(a + Vector3(0, 0.05, 0), c + Vector3(0, 0.05, 0), c + Vector3(0, -0.03, s * 0.022), a + Vector3(0, -0.03, s * 0.022), Vector3(0, 0.6, s))

static func _roof4() -> ArrayMesh:
	var b := MB.new()
	var q := BEIRAL
	var r := 0.22
	for s: float in [-1.0, 1.0]:
		_agua(b, PackedVector3Array([Vector3(-q, 0, s * q), Vector3(q, 0, s * q), Vector3(r, 1, 0), Vector3(-r, 1, 0)]))
		_agua(b, PackedVector3Array([Vector3(s * q, 0, -q), Vector3(s * q, 0, q), Vector3(s * r, 1, 0)]))
	_cumeeira(b, Vector3(-r, 1, 0), Vector3(r, 1, 0))
	return _p(b)

## uma água caindo para +Z
static func _roof1() -> ArrayMesh:
	var b := MB.new()
	var q := BEIRAL
	_agua(b, PackedVector3Array([Vector3(-q, 0, q), Vector3(q, 0, q), Vector3(q, 1, -0.5), Vector3(-q, 1, -0.5)]))
	return _p(b)

## poste de concreto com cruzeta, transformador e braço de luz para -Z; a fiação é a peça "fios" do Kit
static func _poste() -> ArrayMesh:
	var b := MB.new()
	b.col = MB.mat(Color(0.52, 0.50, 0.47), MB.CONCRETO)
	b.tube(Vector3.ZERO, Vector3(0, 8.3, 0), 0.17, 0.10, 7)
	b.col = MB.mat(Color(0.30, 0.22, 0.15), MB.MADEIRA)
	b.box(Vector3(0, 7.70, 0), Vector3(0.11, 0.13, 2.0))
	b.box(Vector3(0, 6.95, 0), Vector3(0.09, 0.11, 0.9))
	b.col = Color(0.42, 0.24, 0.16)
	for z: float in [-0.85, -0.30, 0.30, 0.85]: b.tube(Vector3(0, 7.76, z), Vector3(0, 7.90, z), 0.05, 0.035, 5)
	b.col = Color(0.40, 0.41, 0.43)
	b.tube(Vector3(0, 6.02, 0), Vector3(0, 6.40, -1.45), 0.035, 0.03, 5, false)
	b.box(Vector3(0, 6.40, -1.68), Vector3(0.24, 0.10, 0.56))
	b.u2 = Vector2(1.6, 0)
	b.col = Color(1.0, 0.84, 0.62)
	b.box(Vector3(0, 6.335, -1.68), Vector3(0.18, 0.05, 0.44))
	return _p(b)

static func _rock() -> ArrayMesh:
	var b := MB.new()
	b.col = MB.mat(Color(0.36, 0.325, 0.29), MB.ROCHA)
	_blob(b, Vector3(0, 0.2, 0), 1.0, 11, 7, 3.0)
	_blob(b, Vector3(0.78, 0.02, 0.35), 0.48, 8, 5, 5.0)
	return _p(b)

