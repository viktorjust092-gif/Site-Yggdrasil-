class_name Props
## Malhas de mobiliário urbano, vegetação e feixes. Cada malha existe uma única vez na memória.

static var mesh := {}

static func init() -> void:
	if not mesh.is_empty(): return
	mesh.box = _unit_box()
	mesh.cyl = _unit_cyl()
	mesh.palm = _palm(14, 6, true)
	mesh.palm_lo = _palm(10, 3, false)
	mesh.tree = _tree(1)
	mesh.tree_lo = _tree(0)
	mesh.bush = _bush()
	mesh.lamp = _lamp()
	mesh.signal = _signal()
	mesh.bench = _bench()
	mesh.trash = _trash()
	mesh.hydrant = _hydrant()
	mesh.umbrella = _umbrella()
	mesh.cone_beam = _cone_beam(16)
	mesh.quad = _flat_quad()
	mesh.bquad = _bill_quad()
	mesh.crane = _crane()
	mesh.roof = _roof()
	mesh.rock = _rock()
	mesh.pine = _pine(8, 4)
	mesh.pine_lo = _pine(5, 2)
	mesh.cactus = _cactus()
	mesh.grass = _blades(7, 0.55, 0.5, Color(0.17, 0.30, 0.07), Color(0.50, 0.52, 0.18))
	mesh.corn = _blades(16, 2.2, 1.9, Color(0.10, 0.27, 0.05), Color(0.62, 0.58, 0.16))
	mesh.cane = _blades(18, 2.7, 1.9, Color(0.20, 0.34, 0.10), Color(0.42, 0.55, 0.22))
	mesh.hay = _hay()
	mesh.fence = _fence()

static func _pine(k: int, lv: int) -> ArrayMesh:
	var b := MB.new()
	b.col = Color(0.25, 0.17, 0.11)
	b.tube(Vector3.ZERO, Vector3(0, 2.4, 0), 0.24, 0.18, 5, false)
	b.u2 = Vector2(0.3, 0)
	for q in lv:
		var t := float(q) / lv
		var y := 1.7 + t * 6.0
		b.col = Color(0.05, 0.17, 0.08).lerp(Color(0.12, 0.29, 0.11), t)
		b.tube(Vector3(0, y, 0), Vector3(0, y + (3.4 if lv > 2 else 5.4), 0), 2.2 * (1.0 - t * 0.72), 0.04, k, true)
	return b.commit(Mats.m.foliage)

static func _cactus() -> ArrayMesh:
	var b := MB.new()
	b.col = Color(0.16, 0.34, 0.16)
	b.tube(Vector3.ZERO, Vector3(0, 3.4, 0), 0.27, 0.22, 8)
	b.ball(Vector3(0, 3.4, 0), Vector3(0.22, 0.2, 0.22), 8, 4)
	for s: float in [-1.0, 1.0]:
		var y := 1.5 + s * 0.3
		b.tube(Vector3(0, y, 0), Vector3(s * 0.8, y + 0.1, 0), 0.15, 0.15, 6)
		b.tube(Vector3(s * 0.8, y, 0), Vector3(s * 0.8, y + 1.2, 0), 0.16, 0.13, 6)
		b.ball(Vector3(s * 0.8, y + 1.2, 0), Vector3.ONE * 0.13, 6, 3)
	return _p(b)

## tufo de lâminas cruzadas; serve de capim, milho e cana
static func _blades(n: int, h: float, w: float, c0: Color, c1: Color) -> ArrayMesh:
	var b := MB.new()
	for q in n:
		var a := q * 2.39996
		var d := Vector3(cos(a), 0, sin(a))
		var o := Vector3((float(q) / n - 0.5) * w * 1.9 if h > 1.0 else d.x * w * 0.3, 0, d.z * 0.3)
		var s := Vector3(-d.z, 0, d.x) * (0.05 + h * 0.035)
		var hh := h * (0.75 + 0.25 * sin(q * 5.1))
		b.u2 = Vector2.ZERO
		b.col = c0
		var i := b.vert(o - s, Vector3(d.x, 0.8, d.z).normalized())
		b.vert(o + s, Vector3(d.x, 0.8, d.z).normalized())
		b.u2 = Vector2(0.5, 0)
		b.col = c1
		b.vert(o + d * h * 0.28 + Vector3(0, hh, 0), Vector3(d.x, 0.8, d.z).normalized())
		b.tri_i(i, i + 1, i + 2)
	return b.commit(Mats.m.foliage)

static func _hay() -> ArrayMesh:
	var b := MB.new()
	b.col = Color(0.72, 0.56, 0.22)
	b.tube(Vector3(-0.75, 0.8, 0), Vector3(0.75, 0.8, 0), 0.82, 0.82, 12)
	return _p(b)

static func _fence() -> ArrayMesh:
	var b := MB.new()
	b.col = Color(0.42, 0.30, 0.20)
	for x: float in [-3.0, 0.0, 3.0]: b.box(Vector3(x, 0.6, 0), Vector3(0.15, 1.3, 0.15))
	for y: float in [0.55, 1.0]: b.box(Vector3(0, y, 0), Vector3(8.0, 0.11, 0.06))
	return _p(b)

static func _p(b: MB) -> ArrayMesh: return b.commit(Mats.m.prop)

static func _unit_box() -> ArrayMesh:
	var b := MB.new()
	for ax in 3:
		for sg: float in [-1.0, 1.0]:
			if ax == 1 and sg < 0.0: continue # face de baixo nunca é vista
			var nn := Vector3.ZERO; nn[ax] = sg
			var h := Vector3.RIGHT if ax != 0 else Vector3.BACK
			var w := Vector3.UP if ax != 1 else Vector3.BACK
			var o := nn * 0.5
			b.quad(o - h * 0.5 - w * 0.5, o + h * 0.5 - w * 0.5, o + h * 0.5 + w * 0.5, o - h * 0.5 + w * 0.5, nn, true)
	return b.commit(Mats.m.facade)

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

static func _palm(fronds: int, seg: int, leaflets: bool) -> ArrayMesh:
	var b := MB.new()
	var H := 7.4
	var bend := 1.1
	var rs := []
	var kk := 6 if leaflets else 4
	var trn := 7 if leaflets else 4
	for i in trn:
		var t := float(i) / (trn - 1)
		var r := lerpf(0.25, 0.13, t) * (1.35 if i == 0 else 1.0) + (0.02 if i % 2 == 0 else 0.0)
		rs.append(MB.ring(Vector3(bend * t * t, H * t, 0), r, r, kk))
	b.col = Color(0.36, 0.28, 0.20)
	b.loft(rs, true, false)
	var top := Vector3(bend, H, 0)
	if leaflets:
		b.col = Color(0.32, 0.20, 0.08)
		for q in 4:
			var a := TAU * q / 4.0 + 0.4
			b.ball(top + Vector3(cos(a) * 0.24, -0.28, sin(a) * 0.24), Vector3(0.15, 0.17, 0.15), 5, 3)
	for f in fronds:
		var a := TAU * f / fronds + (f % 3) * 0.13
		var up := 0.75 if f % 3 == 0 else (0.35 if f % 3 == 1 else -0.05)
		var L := 4.3 - (f % 3) * 0.3
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		var prev := top
		var pw := 0.12
		for s in range(1, seg + 1):
			var t := float(s) / seg
			var pt := top + d * L * t * (1.0 - 0.12 * t) + Vector3.UP * (up * 2.6 * t - (1.7 + up * 0.9) * t * t * 1.35)
			var w := sin(minf(t * 1.15 + 0.12, 1.0) * PI) * 0.80 + 0.06
			var droop := Vector3.UP * -0.34 * w
			var g := lerpf(0.0, 1.0, t)
			b.col = Color(0.10, 0.27, 0.07).lerp(Color(0.33, 0.47, 0.13), g)
			var nn := ((pt - prev).cross(side)).normalized()
			if nn.y < 0.0: nn = -nn
			if leaflets:
				# folíolos: dois triângulos por lado e segmento, recorte geométrico sem alpha
				for sg: float in [-1.0, 1.0]:
					for e in 2:
						var p0 := prev.lerp(pt, e * 0.5)
						var p1 := prev.lerp(pt, e * 0.5 + 0.56)
						var tip := p0.lerp(p1, 1.0) + side * sg * w * 1.25 + droop + (pt - prev) * 0.55
						b.u2 = Vector2(t * 0.6, 0); var i := b.vert(p0, nn); b.vert(p1, nn)
						b.u2 = Vector2(t, 0); b.vert(tip, (nn + side * sg * 0.4).normalized())
						b.tri_i(i, i + 1, i + 2)
			else:
				b.u2 = Vector2(t, 0)
				for sg: float in [-1.0, 1.0]:
					b.quad(prev, pt, pt + side * sg * w * 0.85 + droop * 0.8, prev + side * sg * pw * 0.85 + droop * 0.6, nn)
			prev = pt
			pw = w
	b.u2 = Vector2.ZERO
	return b.commit(Mats.m.foliage)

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

static func _tree(d: int) -> ArrayMesh:
	var b := MB.new()
	b.col = Color(0.27, 0.19, 0.13)
	b.tube(Vector3.ZERO, Vector3(0.15, 3.2, 0), 0.24, 0.14, 6 if d else 4, false)
	b.u2 = Vector2(0.45, 0)
	b.col = Color(0.12, 0.28, 0.07)
	_blob(b, Vector3(0.2, 4.6, 0), 2.1, 9 if d else 6, 6 if d else 4, 1.0)
	b.col = Color(0.18, 0.36, 0.09)
	_blob(b, Vector3(1.2, 5.3, 0.6), 1.35, 8 if d else 5, 5 if d else 3, 2.3)
	if d:
		b.col = Color(0.15, 0.33, 0.08)
		_blob(b, Vector3(-0.9, 4.2, 0.9), 1.3, 7, 5, 4.0)
		_blob(b, Vector3(-0.3, 5.7, -0.7), 1.2, 7, 5, 5.0)
	return b.commit(Mats.m.foliage)

static func _bush() -> ArrayMesh:
	var b := MB.new()
	b.u2 = Vector2(0.2, 0)
	b.col = Color(0.13, 0.31, 0.08)
	_blob(b, Vector3(0, 0.35, 0), 0.75, 7, 4, 0.7)
	b.col = Color(0.85, 0.14, 0.42)
	for q in 6:
		var a := TAU * q / 6.0
		b.ball(Vector3(cos(a) * 0.6, 0.55 + 0.2 * sin(q * 2.0), sin(a) * 0.6), Vector3.ONE * 0.10, 4, 2)
	return b.commit(Mats.m.foliage)

static func _lamp() -> ArrayMesh:
	var b := MB.new() # braço aponta para -Z
	b.col = Color(0.10, 0.11, 0.13)
	b.tube(Vector3.ZERO, Vector3(0, 0.5, 0), 0.16, 0.12, 6)
	b.tube(Vector3(0, 0.5, 0), Vector3(0, 7.0, 0), 0.085, 0.06, 5, false)
	b.tube(Vector3(0, 7.0, 0), Vector3(0, 7.5, -1.0), 0.055, 0.05, 5, false)
	b.tube(Vector3(0, 7.5, -1.0), Vector3(0, 7.45, -2.3), 0.05, 0.05, 5, false)
	b.box(Vector3(0, 7.45, -2.4), Vector3(0.34, 0.12, 0.8))
	b.u2 = Vector2(1.6, 0); b.col = Color(1.0, 0.78, 0.46)
	b.box(Vector3(0, 7.37, -2.4), Vector3(0.26, 0.06, 0.66))
	return _p(b)

static func _signal() -> ArrayMesh:
	var b := MB.new()
	b.col = Color(0.12, 0.12, 0.14)
	b.tube(Vector3.ZERO, Vector3(0, 5.6, 0), 0.11, 0.08, 6)
	b.tube(Vector3(0, 5.5, 0), Vector3(0, 5.7, -4.6), 0.07, 0.05, 5)
	for z: float in [-4.4, -0.4]:
		var y := 5.1 if z < -1.0 else 3.4
		b.u2 = Vector2.ZERO; b.col = Color(0.05, 0.05, 0.055)
		b.box(Vector3(0, y, z), Vector3(0.28, 1.05, 0.34))
		var cs := [Color(1, 0.06, 0.04), Color(1, 0.62, 0.05), Color(0.08, 1, 0.35)]
		for k in 3:
			b.col = cs[k]; b.u2 = Vector2(0, k + 1)
			for x: float in [-0.15, 0.15]: b.ball(Vector3(x, y + 0.32 - k * 0.32, z), Vector3(0.05, 0.12, 0.12), 6, 3)
	return _p(b)

static func _bench() -> ArrayMesh:
	var b := MB.new()
	b.col = Color(0.42, 0.24, 0.12)
	for k in 3: b.box(Vector3(0, 0.46, -0.16 + k * 0.17), Vector3(1.8, 0.05, 0.14))
	for k in 2: b.box(Vector3(0, 0.68 + k * 0.2, 0.28), Vector3(1.8, 0.14, 0.05))
	b.col = Color(0.1, 0.1, 0.12)
	for x: float in [-0.75, 0.75]:
		b.box(Vector3(x, 0.22, 0), Vector3(0.07, 0.45, 0.45)); b.box(Vector3(x, 0.68, 0.3), Vector3(0.06, 0.5, 0.05))
	return _p(b)

static func _trash() -> ArrayMesh:
	var b := MB.new()
	b.col = Color(0.06, 0.36, 0.34); b.tube(Vector3.ZERO, Vector3(0, 0.85, 0), 0.26, 0.3, 8)
	b.col = Color(0.12, 0.12, 0.13); b.tube(Vector3(0, 0.85, 0), Vector3(0, 0.98, 0), 0.32, 0.2, 8)
	return _p(b)

static func _hydrant() -> ArrayMesh:
	var b := MB.new()
	b.col = Color(0.85, 0.2, 0.08)
	b.tube(Vector3.ZERO, Vector3(0, 0.6, 0), 0.15, 0.13, 7)
	b.ball(Vector3(0, 0.62, 0), Vector3(0.15, 0.15, 0.15), 7, 4)
	b.tube(Vector3(-0.24, 0.42, 0), Vector3(0.24, 0.42, 0), 0.07, 0.07, 6)
	return _p(b)

static func _umbrella() -> ArrayMesh:
	var b := MB.new()
	b.col = Color(0.85, 0.82, 0.75)
	b.tube(Vector3.ZERO, Vector3(0, 2.3, 0), 0.03, 0.03, 5)
	for q in 8:
		b.col = Color(0.95, 0.22, 0.42) if q % 2 == 0 else Color(0.97, 0.93, 0.86)
		var a0 := TAU * q / 8.0; var a1 := TAU * (q + 1) / 8.0
		var p0 := Vector3(cos(a0) * 1.5, 1.85, sin(a0) * 1.5); var p1 := Vector3(cos(a1) * 1.5, 1.85, sin(a1) * 1.5)
		b.tri(Vector3(0, 2.4, 0), p0, p1, ((p0 + p1) * 0.5 - Vector3(0, 0.6, 0)).normalized())
		b.tri(Vector3(0, 2.38, 0), p0, p1, Vector3.DOWN)
	b.col = Color(0.15, 0.65, 0.75) # espreguiçadeira
	b.box(Vector3(1.4, 0.3, 0.2), Vector3(0.65, 0.08, 1.3)); b.quad(Vector3(1.08, 0.34, -0.4), Vector3(1.72, 0.34, -0.4), Vector3(1.72, 0.85, -0.95), Vector3(1.08, 0.85, -0.95), Vector3(0, 0.7, 0.7))
	b.quad(Vector3(1.08, 0.32, -0.42), Vector3(1.72, 0.32, -0.42), Vector3(1.72, 0.83, -0.97), Vector3(1.08, 0.83, -0.97), Vector3(0, -0.7, -0.7))
	return _p(b)

## cone unitário aberto: origem em 0, aponta para -Y, raio 1 e altura 1
static func _cone_beam(k: int) -> ArrayMesh:
	var b := MB.new()
	for q in k:
		var a0 := TAU * q / k; var a1 := TAU * (q + 1) / k
		var d0 := Vector3(cos(a0), 0, sin(a0)); var d1 := Vector3(cos(a1), 0, sin(a1))
		var i := b.vert(d0 * 0.04, d0, Vector2(0, 0)); b.vert(d1 * 0.04, d1, Vector2(0, 0))
		b.vert(d1 - Vector3.UP * 0.5 - d1 * 0.48, d1, Vector2(0, 0.5)); b.vert(d0 - Vector3.UP * 0.5 - d0 * 0.48, d0, Vector2(0, 0.5))
		b.vert(d1 - Vector3.UP, d1, Vector2(0, 1)); b.vert(d0 - Vector3.UP, d0, Vector2(0, 1))
		b.tri_i(i, i + 1, i + 2); b.tri_i(i, i + 2, i + 3); b.tri_i(i + 3, i + 2, i + 4); b.tri_i(i + 3, i + 4, i + 5)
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

static func _roof() -> ArrayMesh:
	var b := MB.new() # telhado de duas águas unitário
	b.col = Color(0.55, 0.20, 0.12)
	var h := 1.0
	b.quad(Vector3(-0.55, 0, -0.55), Vector3(0.55, 0, -0.55), Vector3(0.55, h, 0), Vector3(-0.55, h, 0), Vector3(0, 0.8, -0.6))
	b.quad(Vector3(-0.55, 0, 0.55), Vector3(0.55, 0, 0.55), Vector3(0.55, h, 0), Vector3(-0.55, h, 0), Vector3(0, 0.8, 0.6))
	b.col = Color(0.82, 0.76, 0.66)
	b.tri(Vector3(-0.5, 0, -0.5), Vector3(-0.5, 0, 0.5), Vector3(-0.5, h, 0), Vector3.LEFT)
	b.tri(Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(0.5, h, 0), Vector3.RIGHT)
	return _p(b)

static func _rock() -> ArrayMesh:
	var b := MB.new()
	b.col = Color(0.30, 0.27, 0.24)
	_blob(b, Vector3(0, 0.2, 0), 1.0, 7, 4, 3.0)
	return _p(b)
