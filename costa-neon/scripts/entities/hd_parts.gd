class_name HDParts
## Peças detalhadas compartilhadas: rodas completas, motos, caminhões e ônibus. Usadas só por CarHD (em thread).

const RF := {"sport": 0.73, "coupe": 0.68, "sedan": 0.66, "hatch": 0.64, "wagon": 0.66, "suv": 0.62, "pickup": 0.61, "van": 0.60}

# ---------------------------------------------------------------- rodas
static func wheels(c: CarHD, ax: Array, wd := 0.23) -> void:
	var s := c.s
	var st := c.pick(4, 9)
	if c.old: st = 6
	elif s.price < 6500 or c.kind == "van" and s.price < 22000: st = 4
	elif c.clad or c.kind == "pickup": st = 5
	if c.kind == "sport": wd = 0.27
	var cal := Color(0.75, 0.06, 0.04) if s.acc > 9.5 else Color(0.30, 0.30, 0.31)
	for zz: float in ax:
		for sg: float in [-1.0, 1.0]: wheel(c, Vector3(sg * (c.w - wd * 0.5 - 0.016), c.r, zz), sg, wd, RF[c.kind], st, cal)
	c.b.u = Vector2.ZERO

static func _r(c: CarHD, k: int, col: Color, p: Vector3) -> void: ## região presa à roda: UV = centro, alfa = |x|/2, UV2.y = esterça
	c.b.u2 = Vector2(k, 1.0 if p.z < 0.0 and not c.s.has("twin_rear") else 0.0)
	c.b.u = Vector2(p.z, p.y)
	c.b.col = Color(col.r, col.g, col.b, absf(p.x) * 0.5)

static func _circ(p: Vector3, x: float, rad: float, k: int) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in k: o.append(Vector3(p.x + x, p.y + sin(TAU * i / k) * rad, p.z + cos(TAU * i / k) * rad))
	return o

static func wheel(c: CarHD, p: Vector3, sg: float, wd: float, rf: float, st: int, cal: Color, k := 28) -> void:
	var b := c.b
	var r := p.y
	var W := Color(0.72, 0.73, 0.75)
	_r(c, 6, Color.WHITE, p)
	var rs := []
	var mid := lerpf(rf, 1.0, 0.5)
	for q: Array in [[-0.44, rf], [-0.51, rf + 0.03], [-0.54, mid], [-0.48, 0.955], [-0.37, 0.995], [0.37, 0.995], [0.48, 0.955], [0.54, mid], [0.51, rf + 0.03], [0.45, rf]]:
		rs.append(_circ(p, sg * wd * q[0], r * q[1], k))
	b.loft(rs, true, false)
	var ro := r * rf
	for i in k: # tambor interno
		var a0 := TAU * i / k
		var a1 := TAU * (i + 1) / k
		var d0 := Vector3(0, sin(a0), cos(a0))
		var d1 := Vector3(0, sin(a1), cos(a1))
		_r(c, 7, W * 0.35, p)
		var xi := Vector3(sg * wd * -0.30, 0, 0)
		var xo := Vector3(sg * wd * 0.45, 0, 0)
		var j := b.vert(p + xi + d0 * ro, -d0); b.vert(p + xi + d1 * ro, -d1); b.vert(p + xo + d1 * ro, -d1); b.vert(p + xo + d0 * ro, -d0)
		b.tri_i(j, j + 1, j + 2); b.tri_i(j, j + 2, j + 3)
		_r(c, 7, W, p) # lábio polido
		var n := Vector3(sg, 0, 0)
		b.quad(p + xo * 1.06 + d0 * ro * 1.03, p + xo * 1.06 + d1 * ro * 1.03, p + xo + d1 * ro * 0.93, p + xo + d0 * ro * 0.93, (n * 2.0 - d0).normalized())
	_r(c, 6, Color.WHITE, p)
	disc(c, p + Vector3(sg * wd * -0.30, 0, 0), sg, 0.0, ro, 16)
	_r(c, 15, Color.WHITE, p)
	disc(c, p + Vector3(sg * wd * 0.02, 0, 0), sg, ro * 0.24, ro * 0.84, 24)
	_r(c, 16, cal, p)
	for i in 5: # pinça
		var a0 := lerpf(PI * 0.80, PI * 1.12, i / 5.0)
		var a1 := lerpf(PI * 0.80, PI * 1.12, (i + 1) / 5.0)
		var d0 := Vector3(0, sin(a0), cos(a0))
		var d1 := Vector3(0, sin(a1), cos(a1))
		var x := Vector3(sg * wd * 0.14, 0, 0)
		b.quad(p + x + d0 * ro * 0.56, p + x + d1 * ro * 0.56, p + x + d1 * ro * 0.88, p + x + d0 * ro * 0.88, Vector3(sg, 0, 0))
		b.quad(p + x + d0 * ro * 0.88, p + x + d1 * ro * 0.88, p - x * 0.3 + d1 * ro * 0.90, p - x * 0.3 + d0 * ro * 0.90, d0)
	var xf := sg * wd * 0.40
	var hub := p + Vector3(sg * wd * 0.30, 0, 0)
	match st:
		0:
			for i in 5:
				for e: float in [-0.17, 0.17]: spoke(c, p, sg, xf, TAU * i / 5.0 + e, e * 0.5, ro, 0.030, 0.024, wd, W)
		1:
			for i in 10: spoke(c, p, sg, xf, TAU * i / 10.0, 0.0, ro, 0.034, 0.026, wd, W)
		2:
			for i in 7:
				spoke(c, p, sg, xf, TAU * i / 7.0, 0.24, ro, 0.030, 0.020, wd, W * 0.45)
				spoke(c, p, sg, xf, TAU * i / 7.0, -0.24, ro, 0.030, 0.020, wd, W * 0.45)
		3:
			for i in 12: spoke(c, p, sg, xf, TAU * i / 12.0, 0.42, ro, 0.020, 0.040, wd, W)
		4: # aço estampado com furos
			_r(c, 7, W * 0.55, p)
			disc(c, p + Vector3(xf * 0.80, 0, 0), sg, 0.0, ro * 0.96, 24, 0.02)
			_r(c, 6, Color.WHITE, p)
			for i in 9:
				var a := TAU * i / 9.0
				disc(c, p + Vector3(xf * 0.80 + sg * 0.008, sin(a) * ro * 0.72, cos(a) * ro * 0.72), sg, 0.0, ro * 0.115, 8)
		5:
			for i in 6: spoke(c, p, sg, xf, TAU * i / 6.0, 0.0, ro, 0.060, 0.075, wd, W * (0.30 if c.clad else 0.9))
		6: # calota cromada e faixa branca
			_r(c, 7, Color(1.25, 1.22, 1.15), p)
			disc(c, p + Vector3(sg * wd * 0.545, 0, 0), sg, r * (mid - 0.05), r * (mid + 0.05), 28)
			_r(c, 7, W, p)
			var g := []
			for q: Array in [[0.96, 0.0], [0.80, 0.030], [0.55, 0.020], [0.42, 0.045], [0.0, 0.060]]:
				var row := _circ(p, xf + sg * q[1], ro * q[0], 24)
				row.append(row[0])
				g.append(row)
			c.patch(g, Vector3(sg, 0, 0))
			hub = p + Vector3(sg * wd * 0.42, 0, 0)
		7: # caminhão
			_r(c, 7, W * 0.85, p)
			disc(c, p + Vector3(xf * 0.45, 0, 0), sg, 0.0, ro * 0.97, 24, 0.03)
			_r(c, 6, Color.WHITE, p)
			for i in 10: disc(c, p + Vector3(xf * 0.45 + sg * 0.010, sin(TAU * i / 10.0) * ro * 0.70, cos(TAU * i / 10.0) * ro * 0.70), sg, 0.0, ro * 0.085, 8)
			hub = p + Vector3(xf * 0.45, 0, 0)
	if st == 6: return
	_r(c, 7, W, p) # cubo, tampa e porcas
	b.loft([_circ(hub, 0.0, ro * 0.25, 14), _circ(hub, sg * 0.022, ro * 0.23, 14), _circ(hub, sg * 0.030, ro * 0.12, 14), _circ(hub, sg * 0.030, ro * 0.02, 14)], true, false)
	_r(c, 7, W * 0.6, p)
	var nb := 5 if st != 7 else 8
	for i in nb:
		var a := TAU * (i + 0.5) / nb
		var o := hub + Vector3(sg * 0.012, sin(a) * ro * 0.185, cos(a) * ro * 0.185)
		b.loft([_circ(o, 0.0, ro * 0.036, 6), _circ(o, sg * 0.020, ro * 0.034, 6), _circ(o, sg * 0.021, ro * 0.004, 6)], true, false)

static func disc(c: CarHD, p: Vector3, sg: float, r0: float, r1: float, k: int, dome := 0.0) -> void:
	var g := []
	for q: float in [1.0, 0.0]:
		var row := PackedVector3Array()
		for i in k + 1:
			var a := TAU * i / k
			var rad := lerpf(r0, r1, q)
			row.append(p + Vector3(sg * dome * (1.0 - q), sin(a) * rad, cos(a) * rad))
		g.append(row)
	c.patch(g, Vector3(sg, 0, 0))

static func spoke(c: CarHD, p: Vector3, sg: float, xf: float, a: float, sweep: float, ro: float, w0: float, w1: float, wd: float, col: Color) -> void:
	_r(c, 7, col, p)
	var rs := []
	for q: Array in [[0.18, 0.72, 0.0], [0.45, 0.80, 0.35], [0.75, 0.95, 0.75], [0.97, 1.08, 1.0]]:
		var an: float = a + sweep * q[2]
		var d := Vector3(0, sin(an), cos(an))
		var t := Vector3(0, cos(an), -sin(an))
		var hw := lerpf(w0, w1, q[2]) * 0.5
		var o: Vector3 = p + d * ro * q[0]
		var x1: float = xf * q[1]
		rs.append(PackedVector3Array([o - t * hw * 1.2 + Vector3(x1 - sg * wd * 0.16, 0, 0), o - t * hw + Vector3(x1 - sg * 0.006, 0, 0), o - t * hw * 0.5 + Vector3(x1, 0, 0), o + t * hw * 0.5 + Vector3(x1, 0, 0), o + t * hw + Vector3(x1 - sg * 0.006, 0, 0), o + t * hw * 1.2 + Vector3(x1 - sg * wd * 0.16, 0, 0)]))
	c.b.loft(rs, true, false)

static func bend(b: MB, p: Array, rad: float, k := 8) -> void: ## tubo por pontos
	for i in p.size() - 1:
		b.tube(p[i], p[i + 1], rad, rad, k, false)
		if i > 0: b.ball(p[i], Vector3.ONE * rad * 0.99, k, 4)

# ---------------------------------------------------------------- motos
static func moto(c: CarHD) -> void:
	var b := c.b
	var s := c.s
	var fl: PackedStringArray = s.fl
	var h := c.h
	var r := c.r
	var scooter := "scooter" in fl
	var ch := "chopper" in fl
	var dirt := "dirt" in fl
	var fair := "fairing" in fl
	var wire: bool = ch or dirt or s.id in ["cafe", "entregador"]
	var ev: bool = s.id == "eletrica"
	for zz: float in [s.zf, s.zr]:
		var p := Vector3(0, r, zz)
		var tw := 0.060 if zz < 0.0 else (0.085 if not ch else 0.11)
		_r(c, 6, Color.WHITE, p)
		var rs := []
		for q: Array in [[-0.80, 0.72], [-1.0, 0.80], [-0.92, 0.90], [-0.55, 0.975], [0.0, 1.0], [0.55, 0.975], [0.92, 0.90], [1.0, 0.80], [0.80, 0.72]]: rs.append(_circ(p, tw * q[0], r * q[1], 30))
		b.loft(rs, true, false)
		var W := Color(0.72, 0.73, 0.75) if wire or not fair else Color(0.12, 0.12, 0.13)
		for sg: float in [-1.0, 1.0]:
			_r(c, 7, W, p)
			var g := []
			for q: Array in [[tw * 0.80, 0.735], [tw * 0.86, 0.70], [tw * 0.45, 0.665], [0.0, 0.655]]:
				var row := _circ(p, sg * q[0], r * q[1], 30)
				row.append(row[0])
				g.append(row)
			c.patch(g, Vector3(sg, 0, 0))
			if zz < 0.0 or sg > 0.0:
				_r(c, 15, Color.WHITE, p); disc(c, p + Vector3(sg * 0.068, 0, 0), sg, r * 0.24, r * 0.44, 24); disc(c, p + Vector3(sg * 0.064, 0, 0), -sg, r * 0.24, r * 0.44, 24)
				_r(c, 16, Color(0.65, 0.10, 0.05) if s.acc > 14.0 else Color(0.2, 0.2, 0.21), p)
				b.box(p + Vector3(sg * 0.068, r * 0.30, r * 0.26), Vector3(0.034, 0.085, 0.055))
		_r(c, 7, W, p)
		if wire:
			for i in 28:
				var a := TAU * i / 28.0
				var a2 := a + (0.30 if i % 2 == 0 else -0.30)
				var sx := 0.045 if i % 4 < 2 else -0.045
				b.tube(p + Vector3(sx, sin(a2) * 0.035, cos(a2) * 0.035), p + Vector3(0, sin(a) * r * 0.66, cos(a) * r * 0.66), 0.0022, 0.0022, 3, false)
		else:
			for i in 5 if not scooter else 3:
				for e: float in [-0.14, 0.14]:
					var a := TAU * i / (5.0 if not scooter else 3.0)
					var d := Vector3(0, sin(a + e), cos(a + e))
					var d0 := Vector3(0, sin(a), cos(a))
					b.tube(p + d0 * 0.030, p + d * r * 0.66, 0.017, 0.011, 6, false)
		b.tube(p - Vector3(0.095, 0, 0), p + Vector3(0.095, 0, 0), 0.030, 0.030, 12)
		b.tube(p - Vector3(0.055, 0, 0), p + Vector3(0.055, 0, 0), 0.048, 0.048, 12)
	b.u = Vector2.ZERO
	var zf: float = s.zf
	var zr: float = s.zr
	var bar := bar_pos(s)
	c.fork(Vector2(zf - (bar.z - zf) / (bar.y - r) * r, (bar.z - zf) / (bar.y - r)))
	# garfo: canelas, bengalas e mesas
	var ax := Vector3(0, r, zf)
	var hd := Vector3(0, bar.y - 0.06, bar.z)
	for sg: float in [-1.0, 1.0]:
		var o := Vector3(0.098 * sg, 0, 0)
		c.reg(3 if not scooter else 0, Color(0.95, 0.72, 0.30) if s.acc > 14.0 else Color.WHITE)
		b.tube(ax.lerp(hd, 0.42) + o, hd + o, 0.021, 0.021, 10, false)
		c.reg(2); b.tube(ax + o, ax.lerp(hd, 0.45) + o, 0.030, 0.029, 10)
	c.reg(2)
	for t: float in [0.80, 0.97]: b.box(ax.lerp(hd, t), Vector3(0.26, 0.035, 0.075))
	# guidão, manoplas, manetes, espelhos
	c.reg(3 if ch or s.id == "cafe" else 2)
	var rise := 0.10 if ch or dirt else (0.03 if not s.id in ["ninja", "hyper", "cafe"] else -0.05)
	var lx := 0.30
	bend(b, [bar + Vector3(-lx, 0.03, 0.10), bar + Vector3(-lx * 0.55, rise, 0.03), bar + Vector3(-0.05, rise * 0.6, 0.0), bar + Vector3(0.05, rise * 0.6, 0.0), bar + Vector3(lx * 0.55, rise, 0.03), bar + Vector3(lx, 0.03, 0.10)], 0.013)
	for sg: float in [-1.0, 1.0]:
		var g0 := bar + Vector3(sg * (lx - 0.06), 0.03 + (rise - 0.03) * 0.25, 0.088)
		var g1 := bar + Vector3(sg * (lx + 0.075), 0.03, 0.118)
		c.reg(2); b.tube(g0, g1, 0.020, 0.021, 10); b.tube(g1, g1 + Vector3(sg * 0.012, 0, 0.002), 0.026, 0.022, 10)
		c.reg(3); b.tube(g0 + Vector3(0, 0, -0.03), g1 + Vector3(sg * -0.02, -0.005, -0.055), 0.006, 0.004, 5)
		c.reg(2); bend(b, [g0, g0 + Vector3(sg * 0.02, 0.10, -0.02), g0 + Vector3(sg * 0.07, 0.17, 0.0)], 0.006, 5)
		var m := g0 + Vector3(sg * 0.10, 0.18, 0.0)
		b.ball(m, Vector3(0.062, 0.040, 0.016), 12, 6)
		c.reg(3); disc_z(c, m + Vector3(0, 0, 0.017), 0.055, 0.034, 1.0)
		c.reg(18); b.ball(ax.lerp(hd, 0.86) + Vector3(sg * 0.17, 0, -0.01), Vector3(0.030, 0.022, 0.026), 8, 5)
	# para-lama dianteiro em arco
	c.reg(0)
	var fr := r * (1.14 if not dirt else 1.55)
	var g := []
	for i in 11:
		var a := lerpf(PI * 0.14, PI * (0.86 if not dirt else 0.74), i / 10.0)
		var row := PackedVector3Array()
		for e: float in [-1.0, -0.8, 0.0, 0.8, 1.0]:
			var wd := 0.070 * sin(clampf(i / 10.0, 0.12, 0.88) * PI) ** 0.4
			row.append(ax + Vector3(e * wd, sin(a) * (fr - 0.035 * e * e), cos(a) * (fr - 0.035 * e * e)))
		g.append(row)
	c.patch(g, Vector3.UP)
	# farol
	var lp := ax.lerp(hd, 0.86) + Vector3(0, 0, -0.17)
	if scooter: lp = bar + Vector3(0, -0.045, -0.13)
	if fair: lp = Vector3(0, 0.80, -0.815)
	var dv := Vector3(0, -0.05, -1).normalized()
	if fair:
		c.fork_off()
		for sg: float in [-1.0, 1.0]: c.lens(Vector3(0.060 * sg, lp.y, lp.z + 0.028), 0.040, Vector3(sg * 0.35, 0.05, -1).normalized())
	else:
		c.reg(3 if wire else 2); b.loft([_zring(lp + Vector3(0, 0, 0.13), 0.030), _zring(lp + Vector3(0, 0, 0.08), 0.072), _zring(lp + Vector3(0, 0, 0.0), 0.088), _zring(lp + Vector3(0, 0, -0.035), 0.086)])
		c.lens(lp + Vector3(0, 0, -0.036), 0.084, dv)
	c.reg(2); b.box(bar + Vector3(0, 0.04, -0.03), Vector3(0.15, 0.03, 0.09)) # painel
	c.reg(4); b.box(bar + Vector3(0, 0.056, -0.028), Vector3(0.12, 0.004, 0.065))
	c.fork_off()
	if scooter: _scooter(c, bar)
	else: _bike_body(c, bar, ch, dirt, fair, ev)
	if "box" in fl:
		c.reg(8, Color(0.62, 0.030, 0.025)); b.loft([PackedVector3Array([Vector3(-0.24, 0.88, 0.58), Vector3(0.24, 0.88, 0.58), Vector3(0.24, 0.88, 1.04), Vector3(-0.24, 0.88, 1.04)]), PackedVector3Array([Vector3(-0.25, 1.28, 0.56), Vector3(0.25, 1.28, 0.56), Vector3(0.25, 1.28, 1.06), Vector3(-0.25, 1.28, 1.06)]), PackedVector3Array([Vector3(-0.20, 1.33, 0.61), Vector3(0.20, 1.33, 0.61), Vector3(0.20, 1.33, 1.01), Vector3(-0.20, 1.33, 1.01)])])
		for q: Array in [[Vector3(0, 1.08, 1.056), Vector3(0.20, 0, 0)], [Vector3(0.250, 1.08, 0.81), Vector3(0, 0, -0.20)], [Vector3(-0.250, 1.08, 0.81), Vector3(0, 0, 0.20)]]: c.decal(q[0], q[1], Vector3(0, 0.05, 0), 38, Color(0.95, 0.95, 0.95, 0.2))
	if "siren" in fl:
		c.reg(2); b.tube(Vector3(0, 0.75, 0.86), Vector3(0, 1.20, 0.90), 0.012, 0.012, 6)
		for sg: float in [-1.0, 1.0]: c.reg(9 if sg < 0.0 else 10); b.ball(Vector3(0.07 * sg, 1.20, 0.90), Vector3(0.055, 0.065, 0.055), 10, 6)
	c.b.u = Vector2.ZERO

static func bar_pos(s: Dictionary) -> Vector3: ## centro do guidão
	var ch: bool = "chopper" in s.fl
	return Vector3(0, 1.02 if not ch else 1.16, s.zf + (0.26 if not ch else 0.62))

static func _zring(p: Vector3, rad: float, k := 14) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in k: o.append(p + Vector3(cos(TAU * i / k) * rad, sin(TAU * i / k) * rad, 0))
	return o

static func disc_z(c: CarHD, p: Vector3, rx: float, ry: float, dir: float) -> void:
	var g := []
	for q: float in [1.0, 0.02]:
		var row := PackedVector3Array()
		for i in 13: row.append(p + Vector3(cos(TAU * i / 12.0) * rx * q, sin(TAU * i / 12.0) * ry * q, 0))
		g.append(row)
	c.patch(g, Vector3(0, 0, dir))

static func _oval(p: Vector3, rx: float, ry: float, k := 14, pw := 1.0) -> PackedVector3Array: ## anel no plano XY
	var o := PackedVector3Array()
	for i in k:
		var a := TAU * i / k
		o.append(p + Vector3(signf(cos(a)) * pow(absf(cos(a)), pw) * rx, signf(sin(a)) * pow(absf(sin(a)), pw) * ry, 0))
	return o

static func _bike_body(c: CarHD, bar: Vector3, ch: bool, dirt: bool, fair: bool, ev: bool) -> void:
	var b := c.b
	var s := c.s
	var r := c.r
	var zr: float = s.zr
	var sy := 0.80 if not ch else 0.66
	# quadro
	c.reg(2 if not dirt else 0)
	var neck := Vector3(0, bar.y - 0.16, bar.z + 0.03)
	for sg: float in [-1.0, 1.0]:
		var o := Vector3(0.095 * sg, 0, 0)
		bend(b, [neck, Vector3(0.10 * sg, 0.76, -0.10), Vector3(0.12 * sg, 0.62, 0.20), Vector3(0.11 * sg, 0.40, 0.27)], 0.020)
		bend(b, [neck - Vector3(0, 0.06, 0), Vector3(0.08 * sg, 0.44, -0.30), Vector3(0.10 * sg, 0.20, -0.18), Vector3(0.10 * sg, 0.20, 0.18), Vector3(0.11 * sg, 0.40, 0.27)], 0.016)
		c.reg(2 if s.acc < 14.0 else 3); b.tube(Vector3(0.10 * sg, 0.40, 0.27), Vector3(0.10 * sg, r, zr), 0.034, 0.024, 8) # balança
		c.reg(0 if s.acc > 14.0 else 3)
		if ch or s.id in ["cafe", "entregador"]: # dois amortecedores
			b.tube(Vector3(0.13 * sg, r + 0.03, zr - 0.02), Vector3(0.12 * sg, sy - 0.05, zr - 0.18), 0.014, 0.014, 6)
			for i in 9: b.tube(Vector3(0.13 * sg, r + 0.03, zr - 0.02).lerp(Vector3(0.12 * sg, sy - 0.05, zr - 0.18), 0.25 + i * 0.07), Vector3(0.13 * sg, r + 0.03, zr - 0.02).lerp(Vector3(0.12 * sg, sy - 0.05, zr - 0.18), 0.275 + i * 0.07), 0.030, 0.030, 9)
		c.reg(2)
		b.tube(Vector3(0.11 * sg, 0.34, 0.20), Vector3(0.24 * sg, 0.33, 0.21), 0.013, 0.015, 7) # pedaleira
	c.reg(17) # corrente
	b.box(Vector3(-0.085, (0.40 + r) * 0.5 + 0.035, (0.22 + zr) * 0.5), Vector3(0.012, 0.018, zr - 0.22)); b.box(Vector3(-0.085, (0.40 + r) * 0.5 - 0.045, (0.22 + zr) * 0.5), Vector3(0.012, 0.018, zr - 0.22))
	# motor
	if ev:
		c.reg(2); b.box(Vector3(0, 0.47, -0.02), Vector3(0.23, 0.36, 0.40))
		c.reg(20); for sg: float in [-1.0, 1.0]: b.box(Vector3(0.118 * sg, 0.48, -0.02), Vector3(0.008, 0.28, 0.32))
		c.reg(4); for sg: float in [-1.0, 1.0]: b.box(Vector3(0.124 * sg, 0.62, -0.02), Vector3(0.006, 0.014, 0.30))
	else:
		c.reg(3)
		var twin := ch
		for q: float in ([-0.52, 0.42] if twin else [-0.38]): # cilindros aletados
			var bs := Basis(Vector3.RIGHT, q)
			for i in 8 if not fair else 5:
				b.xf = Transform3D(bs, Vector3(0, 0.40, 0.02))
				b.box(Vector3(0, 0.12 + i * 0.026, 0), Vector3((0.20 if twin else 0.25) - 0.004 * i, 0.011, 0.19 if not twin else 0.17))
			c.reg(2); b.box(Vector3(0, 0.21, 0), Vector3(0.17 if twin else 0.21, 0.22, 0.14)); c.reg(3)
			b.box(Vector3(0, 0.345, 0), Vector3(0.19, 0.045, 0.17))
			b.xf = Transform3D.IDENTITY
		c.reg(3)
		b.tube(Vector3(-0.155, 0.36, 0.08), Vector3(0.155, 0.36, 0.08), 0.135, 0.135, 18); b.tube(Vector3(-0.135, 0.33, -0.08), Vector3(0.135, 0.33, -0.08), 0.105, 0.105, 16)
		c.reg(2)
		for sg: float in [-1.0, 1.0]: b.tube(Vector3(0.150 * sg, 0.36, 0.08), Vector3(0.166 * sg, 0.36, 0.08), 0.098, 0.082, 16)
		c.reg(20); b.box(Vector3(0, 0.56, -0.285), Vector3(0.24, 0.20, 0.035)) # radiador
		c.reg(3) # escapamento: curva e ponteira
		var up := 0.10 if dirt or s.id in ["ninja", "hyper"] else 0.0
		bend(b, [Vector3(0.07, 0.56, -0.19), Vector3(0.09, 0.44, -0.33), Vector3(0.12, 0.25, -0.26), Vector3(0.14, 0.20, -0.02), Vector3(0.16, 0.26 + up, 0.30)], 0.024, 10)
		if not ch: bend(b, [Vector3(-0.07, 0.56, -0.19), Vector3(-0.07, 0.42, -0.33), Vector3(-0.02, 0.23, -0.26), Vector3(0.13, 0.20, -0.02)], 0.022, 10)
		var m0 := Vector3(0.165, 0.28 + up, 0.32)
		var m1 := Vector3(0.185, 0.36 + up * 2.6, zr + 0.16) if not ch else Vector3(0.175, 0.27, zr + 0.28)
		b.tube(m0, m0.lerp(m1, 0.15), 0.026, 0.052, 14, false); b.tube(m0.lerp(m1, 0.15), m1, 0.052, 0.054, 14)
		c.reg(17); b.tube(m1, m1 + (m1 - m0).normalized() * 0.004, 0.036, 0.036, 12)
		if ch: c.reg(3); b.tube(m0 + Vector3(0, 0.12, 0.05), m1 + Vector3(0, 0.12, -0.10), 0.045, 0.047, 14)
	# tanque
	c.reg(0)
	var tk := Vector3(0, 0.84 if not ch else 0.82, -0.14)
	var tl := 0.32 if not dirt else 0.24
	var rs := []
	for q: Array in [[-1.0, 0.25, 0.30, 0.02], [-0.86, 0.62, 0.70, 0.02], [-0.55, 0.95, 0.98, 0.02], [-0.10, 1.0, 1.0, 0.0], [0.35, 0.80, 0.86, -0.02], [0.75, 0.52, 0.62, -0.045], [1.0, 0.32, 0.38, -0.06]]:
		rs.append(_oval(tk + Vector3(0, q[3], q[0] * tl), 0.165 * q[1], 0.140 * q[2], 18, 0.86))
	b.loft(rs)
	c.reg(3); b.tube(tk + Vector3(0, 0.132, -0.06), tk + Vector3(0, 0.150, -0.06), 0.036, 0.033, 14)
	c.reg(11)
	for sg: float in [-1.0, 1.0]: # faixa lateral
		var g := []
		for i in 7:
			var t := lerpf(-0.55, 0.30, i / 6.0)
			var x := 0.165 * (0.95 if t < -0.3 else 0.97) + 0.003
			g.append(PackedVector3Array([tk + Vector3(sg * x, -0.018, t * tl), tk + Vector3(sg * x, 0.022, t * tl)]))
		c.patch(g, Vector3(sg, 0, 0))
	# banco e rabeta
	c.reg(8, MB.mat(Color(0.035, 0.034, 0.036) if s.id != "cafe" else Color(0.30, 0.16, 0.08), MB.TECIDO))
	rs = []
	for q: Array in [[0.10, 0.070, 0.035, 0.015], [0.16, 0.105, 0.048, 0.0], [0.34, 0.140, 0.050, -0.012], [0.50, 0.130, 0.052, 0.005], [0.60, 0.115, 0.050, 0.04 if not ch else 0.10], [0.80, 0.085, 0.040, 0.06 if not ch else 0.13], [0.86, 0.055, 0.024, 0.062 if not ch else 0.14]]:
		rs.append(_oval(Vector3(0, sy + 0.012 + q[3], q[0]), q[1], q[2], 14, 0.7))
	b.loft(rs)
	c.reg(0)
	if ch: # para-lama traseiro largo
		var g := []
		for i in 13:
			var a := lerpf(PI * 0.98, PI * 0.02, i / 12.0)
			var row := PackedVector3Array()
			for e: float in [-1.0, -0.85, 0.0, 0.85, 1.0]: row.append(Vector3(e * 0.125, r + sin(a) * (r * 1.16 - 0.05 * e * e), zr - cos(a) * (r * 1.16 - 0.05 * e * e)))
			g.append(row)
		c.patch(g, Vector3.UP)
	else:
		rs = []
		for q: Array in [[0.18, 0.115, 0.030, -0.075], [0.40, 0.130, 0.050, -0.055], [0.62, 0.105, 0.055, -0.020], [0.84, 0.070, 0.038, 0.020], [0.98, 0.040, 0.020, 0.045]]: rs.append(_oval(Vector3(0, sy + q[3], q[0]), q[1], q[2], 14, 0.8))
		b.loft(rs)
		c.reg(2) # suporte da placa
		b.tube(Vector3(0, sy - 0.04, 0.80), Vector3(0, sy - 0.20, minf(zr + r * 0.95, 1.06)), 0.020, 0.012, 6)
	var tz := 0.985 if not ch else zr + r * 0.92
	var ty := sy + 0.045 if not ch else r + 0.36
	c.reg(5); b.box(Vector3(0, ty - 0.012, tz - 0.004), Vector3(0.10 if not ch else 0.13, 0.034, 0.030))
	for sg: float in [-1.0, 1.0]: c.reg(18); b.ball(Vector3(sg * 0.11, ty - 0.05, tz - 0.05), Vector3(0.026, 0.018, 0.022), 8, 5)
	plate_z(c, Vector3(0, ty - 0.16, minf(zr + r * 0.98, 1.075) if not ch else tz + 0.05), 0.095, 0.070)
	if fair: _fairing(c, bar)
	elif not ch and not dirt and s.id != "cafe" and not ev: # carenagem lateral do radiador
		c.reg(0)
		for sg: float in [-1.0, 1.0]:
			var g := []
			for q: Array in [[0.78, -0.40, -0.12], [0.68, -0.42, -0.16], [0.56, -0.38, -0.20], [0.48, -0.30, -0.22]]: g.append(PackedVector3Array([Vector3(sg * 0.115, q[0], q[1]), Vector3(sg * 0.165, q[0], lerpf(q[1], q[2], 0.4)), Vector3(sg * 0.150, q[0], q[2])]))
			c.patch(g, Vector3(sg, 0, 0))

static func plate_z(c: CarHD, p: Vector3, hx: float, hy: float) -> void:
	c.reg(17); c.b.box(p - Vector3(0, 0, 0.008), Vector3(hx * 2.1, hy * 2.1, 0.008))
	c.reg(14)
	var i := c.b.v.size()
	c.b.quad(p + Vector3(-hx, -hy, 0), p + Vector3(hx, -hy, 0), p + Vector3(hx, hy, 0), p + Vector3(-hx, hy, 0), Vector3.BACK)
	for k in 4: c.b.uv[i + k] = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)][k]

static func _fairing(c: CarHD, bar: Vector3) -> void:
	var b := c.b
	var tour: bool = c.s.id in ["turismo", "policial"]
	c.reg(0)
	var rs := []
	for q: Array in [[-0.855, 0.020, 0.80, 0.020], [-0.82, 0.095, 0.80, 0.075], [-0.74, 0.150, 0.80, 0.130], [-0.62, 0.185, 0.80, 0.175]]: rs.append(_oval(Vector3(0, q[2], q[0]), q[1], q[3], 20, 0.85))
	b.loft(rs, true, false)
	for sg: float in [-1.0, 1.0]: # laterais com recorte de ventilação
		var g := []
		for q: Array in [[0.955, -0.60, -0.36, 0.105], [0.86, -0.66, -0.22, 0.190], [0.74, -0.64, -0.10, 0.225], [0.62, -0.56, -0.04, 0.225], [0.48, -0.44, 0.06, 0.205], [0.34, -0.34, 0.16, 0.165], [0.23, -0.26, 0.22, 0.100]]:
			var row := PackedVector3Array()
			for i in 8:
				var t := i / 7.0
				row.append(Vector3(sg * (q[3] * (0.80 + 0.26 * sin(PI * lerpf(0.12, 0.86, t)))), q[0], lerpf(q[1], q[2], t)))
			g.append(row)
		c.patch(g, Vector3(sg, 0, 0))
		c.reg(17) # guelras
		for k in 3:
			var z := -0.30 + k * 0.075
			var gg := []
			for i in 5:
				var t := i / 4.0
				gg.append(PackedVector3Array([Vector3(sg * (0.236 - 0.02 * t), 0.66 - t * 0.13, z + t * 0.05), Vector3(sg * (0.236 - 0.02 * t), 0.66 - t * 0.13, z + 0.030 + t * 0.05)]))
			c.patch(gg, Vector3(sg, 0, 0), 0.004)
		c.reg(11)
		var gs := []
		for i in 7:
			var t := i / 6.0
			gs.append(PackedVector3Array([Vector3(sg * (0.221 + 0.016 * sin(PI * t)), 0.80 - t * 0.02, lerpf(-0.60, -0.24, t)), Vector3(sg * (0.226 + 0.016 * sin(PI * t)), 0.765 - t * 0.02, lerpf(-0.60, -0.22, t))]))
		c.patch(gs, Vector3(sg, 0, 0), 0.006)
		if tour: # malas laterais
			c.reg(0); b.loft([_oval(Vector3(sg * 0.27, 0.60, 0.42), 0.075, 0.13, 14, 0.6), _oval(Vector3(sg * 0.29, 0.60, 0.50), 0.105, 0.165, 14, 0.6), _oval(Vector3(sg * 0.29, 0.60, 0.92), 0.105, 0.165, 14, 0.6), _oval(Vector3(sg * 0.27, 0.60, 0.99), 0.075, 0.13, 14, 0.6)])
		c.reg(0)
	# bolha
	var ht := 0.30 if not tour else 0.46
	var g := []
	for j in 6:
		var t := j / 5.0
		var row := PackedVector3Array()
		for i in 9:
			var q := i / 4.0 - 1.0
			row.append(Vector3(q * lerpf(0.150, 0.105, t), 0.93 + t * ht - 0.05 * q * q, -0.70 + t * ht * 0.78 + 0.10 * q * q))
		g.append(row)
	c.b = c.tb
	c.patch(g, Vector3(0, 0.5, -0.8))
	c.b = b

static func _scooter(c: CarHD, bar: Vector3) -> void:
	var b := c.b
	var s := c.s
	var zf: float = s.zf
	var zr: float = s.zr
	c.reg(0) # escudo frontal
	for f: float in [1.0, -1.0]:
		var g := []
		for q: Array in [[0.98, 0.07, 0.24], [0.88, 0.15, 0.26], [0.72, 0.205, 0.28], [0.54, 0.215, 0.29], [0.38, 0.19, 0.30], [0.30, 0.16, 0.36]]:
			var row := PackedVector3Array()
			for i in 9:
				var x := i / 4.0 - 1.0
				row.append(Vector3(x * q[1], q[0], zf + q[2] + 0.10 * x * x + (0.0 if f > 0.0 else 0.020)))
			g.append(row)
		c.reg(0 if f > 0.0 else 2); c.patch(g, Vector3(0, 0, -f))
	c.reg(2); b.box(Vector3(0, 0.285, -0.02), Vector3(0.34, 0.035, 0.52)) # piso
	for i in 5: b.box(Vector3(-0.12 + i * 0.06, 0.307, -0.02), Vector3(0.018, 0.010, 0.46))
	c.reg(0) # corpo traseiro
	var rs := []
	for q: Array in [[0.16, 0.13, 0.15, 0.50], [0.26, 0.185, 0.21, 0.52], [0.46, 0.205, 0.225, 0.54], [0.70, 0.185, 0.175, 0.585], [0.88, 0.110, 0.095, 0.64], [0.95, 0.040, 0.035, 0.66]]: rs.append(_oval(Vector3(0, q[3], q[0]), q[1], q[2], 18, 0.85))
	b.loft(rs)
	c.reg(3)
	for sg: float in [-1.0, 1.0]: c.line(PackedVector3Array([Vector3(sg * 0.202, 0.50, 0.30), Vector3(sg * 0.212, 0.53, 0.46), Vector3(sg * 0.196, 0.57, 0.68)]), Vector3(sg, 0, 0), 0.018, 0.004)
	c.reg(8, MB.mat(Color(0.28, 0.13, 0.07), MB.TECIDO)); rs = []
	for q: Array in [[0.10, 0.06, 0.03, 0.76], [0.18, 0.12, 0.045, 0.765], [0.42, 0.150, 0.050, 0.765], [0.72, 0.135, 0.050, 0.785], [0.84, 0.07, 0.030, 0.79]]: rs.append(_oval(Vector3(0, q[3], q[0]), q[1], q[2], 14, 0.7))
	b.loft(rs)
	c.reg(5); b.ball(Vector3(0, 0.66, 0.945), Vector3(0.055, 0.035, 0.020), 12, 6)
	c.reg(3); b.tube(Vector3(0.16, 0.24, 0.45), Vector3(0.18, 0.26, zr + 0.16), 0.045, 0.048, 12)
	bend(b, [Vector3(-0.12, 0.80, 0.88), Vector3(-0.10, 0.84, 1.00), Vector3(0.10, 0.84, 1.00), Vector3(0.12, 0.80, 0.88)], 0.010, 6)
	plate_z(c, Vector3(0, 0.50, 0.935), 0.090, 0.065)

# ---------------------------------------------------------------- caminhões e ônibus
static func _low(c: CarHD, z: float, yb: float, axs: Array, ar: float) -> float:
	var y := yb
	for q: float in axs:
		var d := absf(z - q)
		if d < ar: y = maxf(y, c.r + sqrt(ar * ar - d * d))
	return y

## casco com paredes retas, cantos arredondados e recorte das rodas. pf = meia seção [x, y] da base ao centro do teto
static func hull(c: CarHD, z0: float, z1: float, pf: Array, axs: Array, ar: float, rf := 0.16, rb := 0.06) -> void:
	var zs: Array[float] = []
	for q: float in [0.0, 0.04, 0.13, 0.30, 0.55, 1.0]: zs.append(z0 + rf * q); zs.append(z1 - rb * q)
	var z := z0 + rf
	while z < z1 - rb: zs.append(z); z += 0.45
	for q: float in axs:
		for i in 17:
			var zz := q + cos(PI * i / 16.0) * (ar - 0.0015)
			if zz > z0 and zz < z1: zs.append(zz)
		for e: float in [-ar, ar]: if q + e > z0 and q + e < z1: zs.append(q + e)
	zs.sort()
	var g := []
	var last := -1e9
	for q in zs:
		if q - last < 0.0010: continue
		last = q
		var row := PackedVector3Array()
		var lo := _low(c, q, pf[0].y, axs, ar)
		var hr: Array = []
		for e: Vector2 in pf: hr.append(_hp(q, z0, z1, rf, rb, Vector2(e.x, maxf(e.y, lo)), pf))
		for e: Vector3 in hr: row.append(Vector3(-e.x, e.y, e.z))
		for i in range(hr.size() - 2, -1, -1): row.append(hr[i])
		g.append(row)
	var nc: int = g[0].size()
	var base := c.patch(g)
	for f: bool in [true, false]:
		var row: PackedVector3Array = g[0] if f else g[-1]
		var cap := []
		var n := pf.size()
		for i in n:
			var rr := PackedVector3Array()
			for j in 11:
				var t := j / 5.0 - 1.0
				var x := absf(row[i].x) * t
				rr.append(Vector3(x, row[i].y, row[i].z + (-0.05 if f else 0.0) * (1.0 - t * t)))
			cap.append(rr)
		var cb := c.patch(cap, Vector3(0, 0.05, -1 if f else 1))
		var ro := base + (0 if f else (g.size() - 1) * nc)
		for i in n:
			c._weld(ro + i, cb + i * 11)
			c._weld(ro + nc - 1 - i, cb + i * 11 + 10)

static func _hp(z: float, z0: float, z1: float, rf: float, rb: float, e: Vector2, pf: Array) -> Vector3:
	var a := clampf(1.0 - (z - z0) / rf, 0.0, 1.0)
	var d := clampf(1.0 - (z1 - z) / rb, 0.0, 1.0)
	var k := rf * (1.0 - sqrt(1.0 - a * a)) + rb * (1.0 - sqrt(1.0 - d * d))
	var t: float = pf[-1].y
	return Vector3(maxf(e.x - k * (1.0 if e.x > 0.01 else 0.0), 0.0), e.y - (k * 0.8 if e.y > t - 0.35 else 0.0), z)

static func _slab(c: CarHD, x: float, z0: float, z1: float, y0_: float, y1_: float, sg: float) -> void: ## painel lateral plano
	c.b.quad(Vector3(sg * x, y0_, z0), Vector3(sg * x, y0_, z1), Vector3(sg * x, y1_, z1), Vector3(sg * x, y1_, z0), Vector3(sg, 0, 0))

static func _vgap(c: CarHD, x: float, z: float, y0_: float, y1_: float) -> void:
	c.reg(17); c.line2(PackedVector3Array([Vector3(x, y0_, z), Vector3(x, (y0_ + y1_) * 0.5, z), Vector3(x, y1_, z)]), Vector3.RIGHT, 0.012, 0.003)

static func _hgap(c: CarHD, x: float, y: float, z0: float, z1: float) -> void:
	c.reg(17); c.line2(PackedVector3Array([Vector3(x, y, z0), Vector3(x, y, z1)]), Vector3.RIGHT, 0.012, 0.003)

static func truck(c: CarHD) -> void:
	var b := c.b
	var s := c.s
	var h := c.h
	var w := c.w
	var r := c.r
	var H: float = s.roof
	var fl: PackedStringArray = s.fl
	var bus: bool = s.fam == "bus"
	var ar := r + 0.10
	var axs: Array = [s.zf, s.zr]
	if "axle" in fl: axs.append(s.zr - r * 2.25)
	var cl: float = s.l if bus else (2.7 if "tractor" in fl else 2.1)
	var ch := H if bus else minf(H, 2.75)
	var z0 := -h
	var z1 := -h + cl
	var yb := 0.42 if bus else 0.52
	# chassi
	c.reg(17)
	for sg: float in [-1.0, 1.0]: b.box(Vector3(sg * 0.42, 0.66, 0.1), Vector3(0.10, 0.22, s.l - 0.5))
	for i in 6: b.box(Vector3(0, 0.66, lerpf(-h + 0.6, h - 0.4, i / 5.0)), Vector3(0.84, 0.14, 0.10))
	for q: float in axs: b.tube(Vector3(-w + 0.3, r, q), Vector3(w - 0.3, r, q), 0.09, 0.09, 8); b.ball(Vector3(0, r, q), Vector3(0.20, 0.19, 0.22), 10, 6)
	b.box(Vector3(0, 0.95, -h + cl * 0.5), Vector3((w - 0.45) * 2.0, 0.6, cl - 0.3))
	for q: float in axs: # caixas de roda
		for sg: float in [-1.0, 1.0]:
			var g := []
			for i in 13:
				var a := lerpf(-0.25, PI + 0.25, i / 12.0)
				g.append(PackedVector3Array([Vector3(sg * (w - 0.01), r + sin(a) * ar, q + cos(a) * ar), Vector3(sg * (w - 0.48), r + sin(a) * ar, q + cos(a) * ar)]))
			if bus or q < z1: c.patch_in(g, Vector3(0, r, q))
	c.reg(0)
	var pf: Array = [Vector2(w - 0.02, yb), Vector2(w, yb + 0.08), Vector2(w, 1.05), Vector2(w, 1.12), Vector2(w, 1.9), Vector2(w * 0.985, ch - 0.30), Vector2(w * 0.965, ch - 0.14), Vector2(w * 0.90, ch - 0.03), Vector2(w * 0.60, ch + 0.015), Vector2(0, ch + 0.03)]
	hull(c, z0, z1, pf, axs, ar, 0.20 if not bus else 0.24, 0.05 if not bus else 0.12)
	# para-brisa inteiriço com moldura
	var gy0 := 1.42 if not bus else 1.18
	var gy1 := ch - (0.30 if not bus else 0.42)
	for q: Array in [[2, 0.03, 0.004], [1, 0.0, 0.012]]:
		c.reg(q[0])
		if q[0] == 1: _glass(c, z0 + 0.95)
		var g := []
		for j in 5:
			var row := PackedVector3Array()
			var y := lerpf(gy0 - q[1], gy1 + q[1], j / 4.0)
			for i in 15:
				var t := i / 7.0 - 1.0
				var x: float = t * (w * 0.985 + q[1] * 0.3)
				var k := maxf(absf(x) - (w - 0.20), 0.0)
				row.append(Vector3(x, y, z0 - 0.05 * (1.0 - pow(minf(absf(x) / (w - 0.20), 1.0), 2.0)) + 0.20 - sqrt(maxf(0.04 - k * k, 0.0)) - q[2]))
			g.append(row)
		c.patch(g, Vector3.FORWARD)
	c.reg(2)
	for sg: float in [-0.75, 0.05]: b.tube(Vector3(sg * w * 0.8, gy0 - 0.02, z0 - 0.075), Vector3(sg * w * 0.8 + w * 0.60, gy0 + 0.16, z0 - 0.070), 0.012, 0.008, 5)
	# janelas laterais e portas
	if bus: _bus(c, gy0, gy1, ch, yb)
	else:
		var d0 := z0 + 0.28
		var d1 := z0 + (1.42 if "tractor" in fl else 1.36)
		for sg: float in [-1.0, 1.0]:
			c.reg(2); _slab(c, w + 0.003, d0 + 0.03, d1 - 0.03, gy0 - 0.09, gy1 + 0.02, sg)
			_glass(c, z0 + 0.95); _slab(c, w + 0.008, d0 + 0.10, d1 - 0.09, gy0 - 0.03, gy1 - 0.03, sg)
			if "tractor" in fl: c.reg(2); _slab(c, w + 0.003, d1 + 0.40, z1 - 0.25, 1.75, 2.25, sg); _glass(c, z0 + 0.95); _slab(c, w + 0.006, d1 + 0.44, z1 - 0.29, 1.79, 2.21, sg)
			c.reg(3); b.tube(Vector3(sg * (w + 0.035), 1.18, d1 - 0.10), Vector3(sg * (w + 0.035), 1.18, d1 - 0.28), 0.014, 0.014, 6)
			b.tube(Vector3(sg * (w + 0.045), 1.0, d1 + 0.05), Vector3(sg * (w + 0.045), 1.9, d1 + 0.05), 0.016, 0.016, 7)
			c.reg(2) # degraus
			for y: float in [0.46, 0.74]: b.box(Vector3(sg * (w - 0.08), y, z0 + 0.47), Vector3(0.20, 0.04, 0.42))
		_vgap(c, w, d0, maxf(_low(c, d0, yb, axs, ar), 0.8), gy1 + 0.06); _vgap(c, w, d1, maxf(_low(c, d1, yb, axs, ar), 0.8) + 0.01, gy1 + 0.06); _hgap(c, w, gy1 + 0.06, d0, d1)
	# frente: grade, faróis, para-choque
	var fz_ := func(x: float) -> float: return z0 - 0.05 * (1.0 - pow(minf(absf(x) / (w - 0.2), 1.0), 2.0))
	c.reg(17); _fgrid(c, -w * 0.60, w * 0.60, 0.80, gy0 - 0.10, fz_, 0.004)
	if not bus:
		c.reg(3)
		for i in 6: _fgrid(c, -w * 0.58, w * 0.58, 0.84 + i * 0.085, 0.865 + i * 0.085, fz_, 0.018)
		_fgrid(c, -w * 0.63, w * 0.63, gy0 - 0.115, gy0 - 0.085, fz_, 0.020)
	else:
		c.reg(2); _fgrid(c, -w * 0.60, w * 0.60, 0.80, 0.98, fz_, 0.012)
		c.reg(11); _fgrid(c, -w * 0.78, w * 0.78, 1.00, 1.10, fz_, 0.010)
	c.reg(3); b.ball(Vector3(0, gy0 - 0.17, z0 - 0.065), Vector3(0.075, 0.06, 0.016), 12, 6)
	c.reg(2) # para-choque
	var gb := []
	for q: Array in [[0.36, 0.05], [0.38, 0.13], [0.62, 0.14], [0.74, 0.10], [0.76, 0.02]]:
		var row := PackedVector3Array()
		for i in 15:
			var t := i / 7.0 - 1.0
			row.append(Vector3(t * (w + 0.01), q[0], z0 - q[1] - 0.05 * (1.0 - t * t) + 0.20 * pow(absf(t), 8.0)))
		gb.append(row)
	c.patch(gb, Vector3.FORWARD)
	for sg: float in [-1.0, 1.0]:
		var o := Vector3(sg * w * 0.76, 0.88 if not bus else 0.86, z0 + 0.012)
		c.reg(17); b.box(o + Vector3(0, 0, 0.02), Vector3(0.44, 0.22, 0.10))
		c.lens(o + Vector3(-sg * 0.09, 0, -0.036), 0.075, Vector3.FORWARD); c.lens(o + Vector3(sg * 0.075, 0, -0.034), 0.060, Vector3.FORWARD)
		c.reg(18); b.box(o + Vector3(sg * 0.175, 0, -0.030), Vector3(0.055, 0.17, 0.02))
		c.lens(Vector3(sg * w * 0.62, 0.54, z0 - 0.155), 0.050, Vector3.FORWARD) # neblina
		# espelhos em haste
		var m := Vector3(sg * (w + 0.20), 2.02 if not bus else 2.1, z0 + 0.08)
		c.reg(2); b.tube(Vector3(sg * (w - 0.02), m.y + 0.26, z0 + 0.24), m + Vector3(0, 0.24, 0), 0.016, 0.016, 6); b.tube(Vector3(sg * (w - 0.01), m.y - 0.20, z0 + 0.24), m - Vector3(0, 0.18, 0), 0.016, 0.016, 6)
		b.loft([_oval(m + Vector3(0, 0, -0.045), 0.055, 0.17, 12, 0.5), _oval(m + Vector3(0, 0, -0.01), 0.085, 0.22, 12, 0.5), _oval(m + Vector3(0, 0, 0.035), 0.080, 0.215, 12, 0.5)])
		c.reg(3); b.quad(m + Vector3(-0.062, -0.18, 0.038), m + Vector3(0.062, -0.18, 0.038), m + Vector3(0.062, 0.18, 0.038), m + Vector3(-0.062, 0.18, 0.038), Vector3.BACK)
	if not bus: # quebra-sol e luzes de teto
		c.reg(2)
		var gv := []
		for q: Array in [[0.0, 0.0], [0.02, 0.20], [-0.10, 0.30]]:
			var row := PackedVector3Array()
			for i in 11: row.append(Vector3((i / 5.0 - 1.0) * w * 0.86, gy1 + 0.10 + q[0], z0 + 0.05 - q[1] - 0.05 * (1.0 - pow(i / 5.0 - 1.0, 2.0))))
			gv.append(row)
		c.patch(gv, Vector3(0, 1, -0.3)); c.patch(gv, Vector3(0, -1, 0.3), 0.004)
		c.reg(18); for i in 5: b.ball(Vector3(lerpf(-0.8, 0.8, i / 4.0) * w, ch + 0.02 - 0.05 * absf(i - 2.0) * 0.5, z0 + 0.36), Vector3(0.05, 0.030, 0.035), 8, 5)
	_plate_f(c, z0 - 0.196)
	if not bus: _payload(c, fl, z1, axs, ar)
	if "siren" in fl:
		c.reg(2); b.box(Vector3(0, ch + 0.05, z0 + 0.75), Vector3(1.9, 0.07, 0.30))
		for sg: float in [-1.0, 1.0]: c.reg(9 if sg < 0.0 else 10); b.loft([MB.ring(Vector3(0.52 * sg, ch + 0.08, z0 + 0.75), 0.42, 0.14, 14), MB.ring(Vector3(0.52 * sg, ch + 0.20, z0 + 0.75), 0.40, 0.12, 14), MB.ring(Vector3(0.52 * sg, ch + 0.22, z0 + 0.75), 0.3, 0.07, 14)])
	# traseira
	for sg: float in [-1.0, 1.0]:
		var o := Vector3(sg * w * 0.80, 0.80 if not bus else 1.0, h + 0.012)
		c.reg(17); b.box(o, Vector3(0.30, 0.20 if not bus else 0.46, 0.05))
		c.reg(5); b.box(o + Vector3(-sg * 0.055, 0.0 if not bus else 0.09, 0.022), Vector3(0.15, 0.15 if not bus else 0.24, 0.025))
		c.reg(18); b.box(o + Vector3(sg * 0.080, 0.0 if not bus else 0.09, 0.022), Vector3(0.09, 0.15 if not bus else 0.24, 0.025))
		if bus: c.reg(3); b.box(o + Vector3(0, -0.13, 0.022), Vector3(0.24, 0.10, 0.02))
		c.reg(2)
		for q: float in axs: # para-barros
			if q > z1 or bus: b.box(Vector3(sg * (w - 0.22), 0.42, q + ar + 0.03), Vector3(0.40, 0.50, 0.015))
	c.reg(2); b.box(Vector3(0, 0.56, h - 0.02), Vector3(w * 1.9, 0.12, 0.12))
	plate_z(c, Vector3(0, 0.76 if not bus else 0.78, h + 0.05), 0.20, 0.065)
	for q: float in axs:
		for sg: float in [-1.0, 1.0]: wheel(c, Vector3(sg * (w - 0.17), r, q), sg, 0.30, 0.60, 7, Color(0.2, 0.2, 0.2), 26)
	b.u = Vector2.ZERO

static func _glass(c: CarHD, seat_z: float) -> void:
	c.b.u2 = Vector2(1, 0)
	c.b.u = Vector2(seat_z, 99.0)
	c.b.col = Color(minf(c.s.roof, 3.0) / 3.0, 1.35 / 3.0, c.w * 0.5, 0.5)

static func _fgrid(c: CarHD, x0: float, x1: float, a: float, d: float, fz_: Callable, off: float) -> void:
	var g := []
	for j in 2:
		var row := PackedVector3Array()
		for i in 11:
			var x := lerpf(x0, x1, i / 10.0)
			row.append(Vector3(x, a if j == 0 else d, float(fz_.call(x)) - off))
		g.append(row)
	c.patch(g, Vector3.FORWARD)

static func _plate_f(c: CarHD, z: float) -> void:
	c.reg(14)
	var i := c.b.v.size()
	c.b.quad(Vector3(-0.20, 0.43, z), Vector3(0.20, 0.43, z), Vector3(0.20, 0.56, z), Vector3(-0.20, 0.56, z), Vector3.FORWARD)
	for k in 4: c.b.uv[i + k] = [Vector2(1, 1), Vector2(0, 1), Vector2(0, 0), Vector2(1, 0)][k]

static func _bus(c: CarHD, gy0: float, gy1: float, ch: float, yb: float) -> void:
	var b := c.b
	var h := c.h
	var w := c.w
	var n := int(floorf((c.s.l - 1.5) / 1.42))
	var pit: float = (c.s.l - 1.35) / n
	for sg: float in [-1.0, 1.0]:
		c.reg(2); _slab(c, w + 0.003, -h + 0.42, h - 0.30, gy0 - 0.03, gy1 + 0.03, sg)
		for i in n:
			var a := -h + 0.55 + i * pit
			if sg > 0.0 and (i == 0 or i == n / 2 + 1): # portas do lado da calçada
				c.reg(2); _slab(c, w + 0.005, a, a + 1.10, yb + 0.02, gy1 + 0.02, sg)
				for k in 2:
					c.reg(1); _slab(c, w + 0.010, a + 0.04 + k * 0.53, a + 0.51 + k * 0.53, yb + 0.12, gy1 - 0.02, sg)
					c.reg(3); b.tube(Vector3(sg * (w + 0.03), 1.0, a + 0.50 + k * 0.10), Vector3(sg * (w + 0.03), 1.7, a + 0.50 + k * 0.10), 0.010, 0.010, 5)
				continue
			_glass(c, a + pit * 0.45); _slab(c, w + 0.008, a + 0.02, a + pit - 0.07, gy0, gy1, sg)
			c.reg(17); _slab(c, w + 0.010, a + 0.02, a + pit - 0.07, gy1 - 0.24, gy1 - 0.225, sg)
		c.reg(11) # faixa da empresa
		_slab(c, w + 0.004, -h + 0.26, h - 0.14, 1.02, 1.12, sg)
		c._side_decal_flat(sg, w + 0.007, 39, c.s.zf + 0.9, c.s.zf + 3.0, 0.80)
		for i in 6: c.reg(18); b.box(Vector3(sg * w, 0.62, lerpf(-h + 0.5, h - 0.5, i / 5.0)), Vector3(0.02, 0.035, 0.09))
		_hgap(c, w, 0.60, -h + 0.3, c.s.zf - c.r - 0.12); _hgap(c, w, 0.60, c.s.zf + c.r + 0.12, c.s.zr - c.r - 0.12)
	c.reg(17); b.box(Vector3(0, ch - 0.235, -h - 0.030), Vector3(w * 1.45, 0.24, 0.05)) # letreiro de destino
	c.decal(Vector3(0, ch - 0.235, -h - 0.058), Vector3(-0.44, 0, 0), Vector3(0, 0.11, 0), 40, Color(1.0, 0.55, 0.08, 0.1))
	c.reg(0); b.loft([MB.ring(Vector3(0, ch + 0.01, 0.4), 0.85, 1.5, 20), MB.ring(Vector3(0, ch + 0.17, 0.4), 0.82, 1.45, 20), MB.ring(Vector3(0, ch + 0.21, 0.4), 0.70, 1.30, 20)])
	c.reg(20); b.box(Vector3(0, ch + 0.10, -0.96), Vector3(0.9, 0.09, 0.10))
	c.reg(2); b.quad(Vector3(-w * 0.80, gy0 + 0.1, h + 0.012), Vector3(w * 0.80, gy0 + 0.1, h + 0.012), Vector3(w * 0.78, gy1, h + 0.006), Vector3(-w * 0.78, gy1, h + 0.006), Vector3.BACK)
	c.reg(1); b.quad(Vector3(-w * 0.76, gy0 + 0.15, h + 0.018), Vector3(w * 0.76, gy0 + 0.15, h + 0.018), Vector3(w * 0.74, gy1 - 0.05, h + 0.012), Vector3(-w * 0.74, gy1 - 0.05, h + 0.012), Vector3.BACK)
	c.reg(20); b.quad(Vector3(-w * 0.55, 0.86, h + 0.012), Vector3(w * 0.55, 0.86, h + 0.012), Vector3(w * 0.55, gy0 - 0.05, h + 0.012), Vector3(-w * 0.55, gy0 - 0.05, h + 0.012), Vector3.BACK)

static func _payload(c: CarHD, fl: PackedStringArray, zc1: float, axs: Array, ar: float) -> void:
	var b := c.b
	var s := c.s
	var h := c.h
	var w := c.w
	var H: float = s.roof
	var z0 := zc1 + 0.12
	var ln := h - z0
	var zc := (z0 + h) * 0.5
	c.reg(3)
	for sg: float in [-1.0, 1.0]:
		b.tube(Vector3(sg * (w - 0.30), 0.66, z0 + 0.25), Vector3(sg * (w - 0.30), 0.66, minf(z0 + 1.35, c.s.zr - ar - 0.9)), 0.27, 0.27, 16) # tanques
		c.reg(2)
		for i in 2: b.tube(Vector3(sg * (w - 0.30), 0.66, z0 + 0.42 + i * 0.5), Vector3(sg * (w - 0.30), 0.66, z0 + 0.47 + i * 0.5), 0.28, 0.28, 16)
		c.reg(3)
	if "box" in fl:
		var top := H
		c.reg(11 if not ("siren" in fl) and s.id != "blindex" else 0)
		b.box(Vector3(0, (0.92 + top) * 0.5, zc), Vector3(w * 2, top - 0.92, ln))
		c.reg(3) # cantoneiras e nervuras
		for sg: float in [-1.0, 1.0]:
			for z: float in [z0, h]: b.box(Vector3(sg * w, (0.92 + top) * 0.5, z), Vector3(0.07, top - 0.90, 0.07))
			for y: float in [0.92, top]: b.box(Vector3(sg * w, y, zc), Vector3(0.07, 0.07, ln))
			if s.id != "blindex" and not "siren" in fl:
				for i in int(ln / 0.55): b.box(Vector3(sg * (w + 0.006), (0.92 + top) * 0.5, z0 + 0.45 + i * 0.55), Vector3(0.020, top - 1.05, 0.05))
			c.reg(18); for i in 5: b.box(Vector3(sg * (w + 0.03), 0.98, lerpf(z0 + 0.2, h - 0.2, i / 4.0)), Vector3(0.015, 0.035, 0.08))
			c.reg(3)
		if "siren" in fl:
			for sg: float in [-1.0, 1.0]:
				for i in 3: # portas de enrolar
					c.reg(3); _slab(c, w + 0.008, z0 + 0.20 + i * (ln - 0.3) / 3.0, z0 + 0.08 + (i + 1) * (ln - 0.3) / 3.0, 1.05, 1.95, sg)
					for k in 9: _hgap(c, w + 0.009, 1.12 + k * 0.095, z0 + 0.20 + i * (ln - 0.3) / 3.0, z0 + 0.08 + (i + 1) * (ln - 0.3) / 3.0)
				c._side_decal_flat(sg, w + 0.010, 34, zc - 1.2, zc + 1.2, 2.30)
			c.reg(3) # escada
			for x: float in [-0.25, 0.25]: b.tube(Vector3(x, top + 0.12, z0 + 0.1), Vector3(x, top + 0.12, h - 0.1), 0.030, 0.030, 7)
			for i in 14: b.tube(Vector3(-0.25, top + 0.12, lerpf(z0 + 0.2, h - 0.2, i / 13.0)), Vector3(0.25, top + 0.12, lerpf(z0 + 0.2, h - 0.2, i / 13.0)), 0.016, 0.016, 5)
		elif s.id != "blindex":
			for sg: float in [-1.0, 1.0]: c._side_decal_flat(sg, w + 0.034, 37, zc - minf(ln * 0.36, 1.9), zc + minf(ln * 0.36, 1.9), 1.95)
		# portas traseiras
		c.reg(17); c.line(PackedVector3Array([Vector3(0, 1.0, h), Vector3(0, top - 0.06, h)]), Vector3.BACK, 0.016, 0.004)
		c.reg(3)
		for x: float in [-0.16, 0.16]:
			b.tube(Vector3(x, 0.98, h + 0.035), Vector3(x, top - 0.08, h + 0.035), 0.016, 0.016, 7)
			b.box(Vector3(x * 1.6, 1.45, h + 0.040), Vector3(0.22, 0.035, 0.02))
		for sg: float in [-1.0, 1.0]: for i in 4: b.box(Vector3(sg * (w - 0.06), lerpf(1.15, top - 0.25, i / 3.0), h + 0.012), Vector3(0.12, 0.07, 0.03))
	elif "tank" in fl:
		var rs := []
		for q: Array in [[0.0, 0.05], [0.02, 0.62], [0.08, 0.90], [0.18, 1.0], [ln - 0.28, 1.0], [ln - 0.18, 0.90], [ln - 0.12, 0.62], [ln - 0.10, 0.05]]: rs.append(_oval(Vector3(0, 1.95, z0 + 0.05 + q[0]), 1.16 * q[1], 1.02 * q[1], 26))
		c.reg(3); b.loft(rs)
		c.reg(11); b.loft([_oval(Vector3(0, 1.95, zc - 0.35), 1.166, 1.026, 26), _oval(Vector3(0, 1.95, zc + 0.35), 1.166, 1.026, 26)], true, false)
		c.reg(2)
		for i in 5: b.loft([_oval(Vector3(0, 1.95, lerpf(z0 + 0.35, h - 0.45, i / 4.0) - 0.03), 1.172, 1.032, 26), _oval(Vector3(0, 1.95, lerpf(z0 + 0.35, h - 0.45, i / 4.0) + 0.03), 1.172, 1.032, 26)], true, false)
		b.box(Vector3(0, 2.99, zc), Vector3(0.62, 0.04, ln - 0.8))
		c.reg(3); for i in 3: b.tube(Vector3(0, 2.98, zc + (i - 1) * ln * 0.25), Vector3(0, 3.08, zc + (i - 1) * ln * 0.25), 0.26, 0.24, 14)
		for sg: float in [-1.0, 1.0]: b.tube(Vector3(sg * 0.32, 3.20, z0 + 0.5), Vector3(sg * 0.32, 3.20, h - 0.5), 0.014, 0.014, 5)
		for sg: float in [-1.0, 1.0]: c._side_decal_flat(sg, 1.172, 41, zc - 1.1, zc + 1.1, 1.95)
	elif "dump" in fl:
		c.reg(11)
		for sg: float in [-1.0, 1.0]:
			b.box(Vector3(sg * (w - 0.05), 1.70, zc), Vector3(0.08, 1.30, ln))
			for i in 7: b.box(Vector3(sg * (w + 0.02), 1.70, lerpf(z0 + 0.12, h - 0.12, i / 6.0)), Vector3(0.09, 1.30, 0.10))
			b.box(Vector3(sg * (w + 0.01), 2.36, zc), Vector3(0.14, 0.09, ln)); b.box(Vector3(sg * (w + 0.01), 1.06, zc), Vector3(0.14, 0.09, ln))
		b.box(Vector3(0, 1.78, z0 + 0.05), Vector3(w * 2, 1.7, 0.10)); b.box(Vector3(0, 2.60, z0 - 0.55), Vector3(w * 1.9, 0.07, 1.25)); b.box(Vector3(0, 1.62, h - 0.05), Vector3(w * 1.94, 1.16, 0.10)); b.box(Vector3(0, 1.0, zc), Vector3(w * 2, 0.10, ln))
		c.reg(8, MB.mat(Color(0.34, 0.25, 0.17), MB.TERRA))
		var g := []
		for i in 13:
			var row := PackedVector3Array()
			for j in 11:
				var x := (j / 5.0 - 1.0) * (w - 0.1)
				var z := lerpf(z0 + 0.1, h - 0.1, i / 12.0)
				row.append(Vector3(x, 1.72 + 0.62 * (1.0 - pow(absf(j / 5.0 - 1.0), 2.0)) * sin(PI * clampf(i / 12.0, 0.06, 0.94)) + 0.06 * sin(x * 9.0 + z * 5.0), z))
			g.append(row)
		c.patch(g, Vector3.UP)
		c.reg(3); b.tube(Vector3(0, 0.80, zc - ln * 0.2), Vector3(0, 1.0, zc + 0.3), 0.09, 0.06, 10)
	elif "flat" in fl:
		c.reg(20); b.box(Vector3(0, 1.06, zc), Vector3(w * 2, 0.05, ln))
		c.reg(3); b.box(Vector3(0, 1.0, zc), Vector3(w * 2.02, 0.09, ln + 0.02))
		c.reg(2); b.tube(Vector3(-w * 0.95, 1.10, z0 + 0.1), Vector3(-w * 0.95, 1.85, z0 + 0.1), 0.035, 0.035, 8); b.tube(Vector3(w * 0.95, 1.10, z0 + 0.1), Vector3(w * 0.95, 1.85, z0 + 0.1), 0.035, 0.035, 8); b.tube(Vector3(-w * 0.95, 1.85, z0 + 0.1), Vector3(w * 0.95, 1.85, z0 + 0.1), 0.035, 0.035, 8)
		for i in 6: b.tube(Vector3(lerpf(-0.8, 0.8, i / 5.0) * w, 1.10, z0 + 0.1), Vector3(lerpf(-0.8, 0.8, i / 5.0) * w, 1.85, z0 + 0.1), 0.018, 0.018, 6)
		c.reg(18); b.box(Vector3(0, 1.98, z0 + 0.1), Vector3(0.9, 0.10, 0.16))
	else: # cavalo mecânico: quinta roda, escapes, mangueiras
		c.reg(2); b.tube(Vector3(0, 0.84, h - 1.5), Vector3(0, 0.96, h - 1.5), 0.52, 0.48, 22); b.box(Vector3(0, 0.80, h - 1.5), Vector3(1.0, 0.08, 0.9))
		c.reg(17); b.box(Vector3(0, 0.964, h - 1.22), Vector3(0.12, 0.012, 0.6))
		for sg: float in [-1.0, 1.0]:
			c.reg(3); b.tube(Vector3(sg * (w - 0.18), 0.8, z0 + 0.02), Vector3(sg * (w - 0.18), 3.15, z0 + 0.02), 0.075, 0.075, 14, false)
			HDParts.bend(b, [Vector3(sg * (w - 0.18), 3.15, z0 + 0.02), Vector3(sg * (w - 0.18), 3.26, z0 + 0.05), Vector3(sg * (w - 0.18), 3.34, z0 + 0.16)], 0.074, 14)
			c.reg(20); b.tube(Vector3(sg * (w - 0.18), 1.5, z0 + 0.02), Vector3(sg * (w - 0.18), 2.5, z0 + 0.02), 0.10, 0.10, 14)
		c.reg(5); HDParts.bend(b, [Vector3(-0.3, 1.7, z0), Vector3(-0.25, 1.3, z0 + 0.35), Vector3(-0.1, 1.05, z0 + 0.7)], 0.018, 6)
		c.reg(10); HDParts.bend(b, [Vector3(0.3, 1.7, z0), Vector3(0.25, 1.3, z0 + 0.35), Vector3(0.1, 1.05, z0 + 0.7)], 0.018, 6)
		for sg: float in [-1.0, 1.0]: # para-lamas traseiros
			c.reg(2)
			var g := []
			for i in 9:
				var a := lerpf(0.15, PI - 0.15, i / 8.0)
				g.append(PackedVector3Array([Vector3(sg * w, c.r + sin(a) * (ar + 0.02), s.zr + cos(a) * (ar + 0.02)), Vector3(sg * (w - 0.42), c.r + sin(a) * (ar + 0.02), s.zr + cos(a) * (ar + 0.02))]))
			c.patch(g, Vector3.UP)
