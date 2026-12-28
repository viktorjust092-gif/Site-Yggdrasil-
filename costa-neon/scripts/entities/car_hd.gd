class_name CarHD
extends RefCounted
## Malha de perto dos veículos (até ~36 m). A lataria é uma superfície avaliada por função, então vãos de porta, faróis,
## grade e frisos assentam exatamente sobre ela. Montada em thread; de longe continua a malha leve de CarMesh.
## Regiões extras de car.gdshader: 14 placa, 15 disco de freio, 16 pinça, 17 vão escuro, 18 seta, 20 colmeia, 21 adesivo.

const SIDE: Array = [[0.0, 0.945], [0.05, 0.985], [0.20, 1.0], [0.46, 0.990], [0.60, 0.984], [0.72, 0.999], [0.88, 0.984], [1.0, 0.955]]
const TOPP: Array = [[0.915, -0.020], [0.85, 0.002], [0.64, 0.022], [0.34, 0.034], [0.0, 0.040]]
const LEANF := {"sport": 0.55, "coupe": 0.10, "sedan": 0.25, "hatch": 0.30, "wagon": 0.25, "suv": 0.10, "pickup": 0.07, "van": 0.30}
const LEANR := {"sport": 0.25, "coupe": 0.14, "sedan": 0.12, "hatch": 0.10, "wagon": 0.08, "suv": 0.05, "pickup": 0.0, "van": 0.0}
const OLD: Array[String] = ["sabia", "aposentado", "joaninha", "kombina", "caicara", "bufalo", "imperial", "marejo", "surfista", "muscle", "garoa", "jumento"]
const EV: Array[String] = ["aurora", "lumen", "bolha"]
const TWO_TONE: Array[String] = ["kombina", "sabia", "aposentado", "caicara", "imperial"]

var b := MB.new()
var tb := MB.new()       ## vidro transparente (conversíveis, bolhas): segunda superfície
var s: Dictionary
var h := 0.0
var w := 0.0
var r := 0.0
var ar := 0.0
var y0 := 0.2
var kind := ""
var old := false
var ev := false
var clad := false
var yr := 0.0            ## altura da borda do teto
var wb := 0.0
var wr := 0.0
var zb := 0.0            ## coluna central
var zd0 := 0.0
var zd2 := 0.0
var four := false
var tz0 := 0.0           ## abertura da cabine dos conversíveis
var tz1 := 0.0

func pick(n: int, salt: int) -> int: return absi(hash(str(s.id) + str(salt))) % n

func build(spec: Dictionary) -> void:
	s = spec
	h = s.l * 0.5
	w = s.w * 0.5
	r = s.r
	if s.has("moto"): HDParts.moto(self); return
	if s.has("big"): HDParts.truck(self); return
	kind = s.geo
	ar = r + 0.07
	old = s.id in OLD
	ev = s.id in EV
	clad = kind == "suv" and s.id != "serra" or s.id in ["maracuja", "raptor", "marreta"]
	y0 = 0.19 if kind == "sport" else (0.30 if kind in ["suv", "pickup"] else 0.23)
	wb = w * 0.86
	wr = w * (0.67 if s.roof < 1.6 else 0.78)
	yr = s.roof - 0.05
	four = kind in ["sedan", "wagon", "suv", "hatch"] and s.l > 3.9 or kind == "pickup" and s.l > 5.4
	zd0 = maxf(s.c0 + 0.12, s.zf + ar + 0.07)
	zb = minf(lerpf(s.c1, s.c2, 0.42) + 0.06, s.zr - ar - 0.02) if four else minf(s.c1 + 1.02, s.zr - ar - 0.06)
	if kind == "pickup" and not four: zb = s.c2 - 0.02
	zd2 = minf(s.c2 + 0.02, s.zr - ar * 0.45) if four else zb
	if kind == "van":
		zd0 = s.c0 + 0.20
		zb = zd0 + 0.98
		zd2 = zb
	tz0 = s.c0 + 0.14
	tz1 = s.c3 - 0.10
	_shell()
	_arches()
	_gaps()
	_front()
	_rear()
	_side_kit()
	if s.open: _open()
	else: _cabin()
	_extras()
	HDParts.wheels(self, [s.zf, s.zr])
	tint(b, s)

## pintura em duas cores, painéis de madeira e portas da polícia: faixas em Y/Z viajam na cor do vértice (região 0)
static func tint(m: MB, sp: Dictionary) -> void:
	if not sp.has("geo"): return
	var a := maxf(sp.c0 + 0.12, sp.zf + sp.r + 0.14)
	var e := minf(sp.c2 + 0.02, sp.zr - (sp.r + 0.07) * 0.45)
	var c := Color.WHITE
	if sp.has("police"): c = Color((a + 4.0) / 8.0, (e + 4.0) / 8.0, (sp.belt - 0.055) / 3.0, 0.50)
	elif sp.id == "surfista": c = Color((sp.zf + sp.r + 0.12 + 4.0) / 8.0, 1.0, (sp.belt - 0.10) / 3.0, 0.75)
	elif sp.id in TWO_TONE: c = Color(0, 1, (sp.belt - (0.10 if sp.id in ["kombina", "caicara"] else -0.03)) / 3.0, 0.25)
	else: return
	for i in m.v.size():
		if m.uv2[i].x == 0.0: m.c[i] = c

static func seat_pos(sp: Dictionary) -> Vector3: ## origem do motorista sentado (carros)
	var tall := 0.12 if sp.geo in ["suv", "van", "pickup"] else 0.0
	if not sp.open: return Vector3(-0.38, minf(sp.belt - 0.62, sp.roof - 1.16) + tall, sp.c1 + 0.45)
	return Vector3(-0.38, maxf(minf(sp.belt - 0.40, sp.roof - (1.03 if tall == 0.0 else 1.10)), 0.17), sp.c1 + 0.52)

# ---------------------------------------------------------------- superfície
func fz(x: float, y: float) -> float:
	var q := absf(x) / w
	return -h + 0.17 * pow(q, 2.6) + 0.07 * smoothstep(y0 + 0.20, y0, y) + float(LEANF[kind]) * maxf(y - s.nose * 0.70, 0.0)

func rz(x: float, y: float) -> float:
	var q := absf(x) / w
	return h - 0.12 * pow(q, 2.6) - 0.06 * smoothstep(y0 + 0.18, y0, y) - float(LEANR[kind]) * maxf(y - s.tail * 0.72, 0.0)

func _end(p: Vector3) -> Vector3:
	var tf := clampf(1.0 - (p.z + h) / 0.50, 0.0, 1.0)
	var tr := clampf(1.0 - (h - p.z) / 0.40, 0.0, 1.0)
	return Vector3(p.x, p.y, p.z + tf * (fz(p.x, p.y) + h) + tr * (rz(p.x, p.y) - h))

func _ww(z: float) -> float:
	var a := 1.0 - clampf((z + h) / 0.55, 0.0, 1.0)
	var c := 1.0 - clampf((h - z) / 0.42, 0.0, 1.0)
	return w * (1.0 - 0.15 * (1.0 - sqrt(1.0 - a * a)) - 0.10 * (1.0 - sqrt(1.0 - c * c)))

func top(z: float) -> float: return CarMesh._top(s, z)

func fend(z: float) -> float: ## para-lama saltado quando a roda é mais alta que a carroceria
	var o := 0.0
	for c: float in [s.zf, s.zr]:
		var d := absf(z - c) / (ar * 1.95)
		if d < 1.0: o = maxf(o, (r + ar + 0.085 - top(c)) * pow(1.0 - d * d, 1.6))
	return o

func low(z: float) -> float: ## altura da borda inferior (soleira ou arco da roda)
	var en := maxf(1.0 - clampf((z + h) / 0.6, 0.0, 1.0), 1.0 - clampf((h - z) / 0.6, 0.0, 1.0))
	var y := y0 + 0.05 * en
	for c: float in [s.zf, s.zr]:
		var d := absf(z - c)
		if d < ar: y = maxf(y, r + sqrt(ar * ar - d * d))
	return minf(y, top(z) + fend(z) - 0.085)

func _sx(z: float, y: float) -> float: ## meia largura da lateral naquela altura
	var sh := top(z) + fend(z) - 0.055
	var f := clampf((y - y0) / (sh - y0), 0.0, 1.0)
	var q := 1.0
	for i in SIDE.size() - 1:
		if f <= SIDE[i + 1][0]:
			q = lerpf(SIDE[i][1], SIDE[i + 1][1], smoothstep(SIDE[i][0], SIDE[i + 1][0], f))
			break
	var fl := 0.0
	for c: float in [s.zf, s.zr]: fl = maxf(fl, 1.0 - smoothstep(ar * 0.8, ar * 1.7, absf(z - c)))
	return _ww(z) * q + fl * (0.045 if clad else 0.028) * (1.0 - smoothstep(0.7, 1.0, f))

func side(z: float, y: float, off := 0.0) -> Vector3:
	return _end(Vector3(_sx(z, y), y, z)) + Vector3(off, 0, 0)

func deck(q: float, z: float, off := 0.0) -> Vector3: ## tampo: q = fração da meia largura
	var a := absf(q)
	var y := 0.0
	for i in TOPP.size() - 1:
		if a >= TOPP[i + 1][0]:
			y = lerpf(TOPP[i + 1][1], TOPP[i][1], clampf((a - TOPP[i + 1][0]) / (TOPP[i][0] - TOPP[i + 1][0]), 0.0, 1.0))
			break
	return _end(Vector3(_ww(z) * q, top(z) + y + fend(z) * smoothstep(0.30, 0.90, a), z)) + Vector3(0, off, 0)

func half(z: float) -> PackedVector3Array:
	var o := PackedVector3Array()
	var yl := low(z)
	var sh := top(z) + fend(z) - 0.055
	for q: Array in SIDE: o.append(side(z, maxf(lerpf(y0, sh, q[0]), yl)))
	for q: Array in TOPP: o.append(deck(q[0], z))
	return o

func commit() -> ArrayMesh:
	var m := b.commit(Mats.m.car)
	if not tb.ix.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tb.arrays())
		m.surface_set_material(1, Mats.m.car_glass)
	return m

func reg(k: int, c := Color.WHITE) -> void:
	b.u2 = Vector2(k, 1.0 if _fk else 0.0)
	b.col = c
	b.u = _fu if _fk else Vector2.ZERO

var _fk := false
var _fu := Vector2.ZERO
func fork(u: Vector2) -> void: ## peças que viram com o guidão: UV = eixo de esterço z(y) = u.x + u.y * y
	_fk = true
	_fu = u
func fork_off() -> void: _fk = false

## malha de pontos [linha][coluna] com normais suaves, virada para `out` (ZERO = para fora do centro de cada linha)
func patch(g: Array, out := Vector3.ZERO, off := 0.0, skip := Callable()) -> int:
	var nr := g.size()
	var nc: int = g[0].size()
	var acc: Array[PackedVector3Array] = []
	for q in nr:
		var z := PackedVector3Array(); z.resize(nc)
		acc.append(z)
	for q in nr - 1:
		for c in nc - 1:
			var fn: Vector3 = (g[q + 1][c + 1] - g[q][c]).cross(g[q][c + 1] - g[q + 1][c])
			acc[q][c] += fn; acc[q][c + 1] += fn; acc[q + 1][c] += fn; acc[q + 1][c + 1] += fn
	var sg := 0.0
	for q in nr:
		var ce := Vector3.ZERO
		if out == Vector3.ZERO:
			for p: Vector3 in g[q]: ce += p
			ce /= nc
		for c in nc: sg += acc[q][c].dot(out if out != Vector3.ZERO else g[q][c] - ce)
	var k := 1.0 if sg >= 0.0 else -1.0
	var base := b.v.size()
	for q in nr:
		for c in nc:
			var n := (acc[q][c] * k).normalized() if acc[q][c].length_squared() > 1e-14 else (out.normalized() if out != Vector3.ZERO else Vector3.UP)
			b.vert(g[q][c] + n * off, n)
	for q in nr - 1:
		for c in nc - 1:
			if skip.is_valid() and skip.call(q, c): continue
			var i := base + q * nc + c
			b.tri_i(i, i + 1, i + nc + 1)
			b.tri_i(i, i + nc + 1, i + nc)
	return base

func _weld(i: int, j: int) -> void:
	var n := (b.n[i] + b.n[j]).normalized()
	b.n[i] = n
	b.n[j] = n

## fita estreita sobre a superfície (vãos, frisos)
func line(p: PackedVector3Array, nn: Vector3, wd := 0.008, off := 0.0025) -> void:
	var a := PackedVector3Array()
	var c := PackedVector3Array()
	for i in p.size():
		var t := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		var x := t.cross(nn).normalized() * wd * 0.5
		a.append(p[i] + x + nn * off)
		c.append(p[i] - x + nn * off)
	patch([a, c], nn)

func mir(p: PackedVector3Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	for q in p: o.append(Vector3(-q.x, q.y, q.z))
	return o

func line2(p: PackedVector3Array, nn: Vector3, wd := 0.008, off := 0.0025) -> void: ## dos dois lados
	line(p, nn, wd, off)
	line(mir(p), Vector3(-nn.x, nn.y, nn.z), wd, off)

## retalho sobre a frente (f) ou traseira; cantos em (x, y): inferior-dentro, inferior-fora, superior-fora, superior-dentro
func face(f: bool, q: Array, nx: int, ny: int, off := 0.004) -> void:
	var g := []
	for j in ny + 1:
		var row := PackedVector3Array()
		for i in nx + 1:
			var p: Vector2 = (q[0] as Vector2).lerp(q[1], float(i) / nx).lerp((q[3] as Vector2).lerp(q[2], float(i) / nx), float(j) / ny)
			row.append(fp(f, p.x, p.y, off))
		g.append(row)
	patch(g, Vector3(0, 0.1, -1 if f else 1))

func fp(f: bool, x: float, y: float, off := 0.0) -> Vector3:
	return Vector3(x, y, fz(x, y) - off) if f else Vector3(x, y, rz(x, y) + off)

func rect(x0: float, x1: float, a: float, c: float) -> Array: return [Vector2(x0, a), Vector2(x1, a), Vector2(x1, c), Vector2(x0, c)]

func flipx(q: Array) -> Array:
	var o := []
	for p: Vector2 in q: o.append(Vector2(-p.x, p.y))
	return o

func face2(f: bool, q: Array, nx: int, ny: int, off := 0.004) -> void:
	face(f, q, nx, ny, off)
	face(f, flipx(q), nx, ny, off)

func frame(f: bool, q: Array, rad: float, off := 0.006, sub := 5) -> void: ## moldura tubular
	for i in 4:
		var a: Vector2 = q[i]
		var c: Vector2 = q[(i + 1) % 4]
		var n := sub if absf(c.x - a.x) > 0.2 else 1
		for k in n:
			var p0 := a.lerp(c, float(k) / n)
			var p1 := a.lerp(c, float(k + 1) / n)
			b.tube(fp(f, p0.x, p0.y, off), fp(f, p1.x, p1.y, off), rad, rad, 5, false)

func lens(ce: Vector3, rad: float, dir: Vector3, core := 4, ring := 3) -> void: ## refletor com aro
	var t := dir.cross(Vector3.UP).normalized()
	var u := t.cross(dir)
	var k := 14
	var prof: Array = [[ring, [[1.0, 0.0], [1.02, 0.014], [0.86, 0.010], [0.80, -0.006]]], [core, [[0.80, -0.002], [0.55, 0.010], [0.0, 0.016]]]]
	for q: Array in prof:
		reg(q[0])
		var g := []
		for e: Array in q[1]:
			var row := PackedVector3Array()
			for i in k + 1:
				var a := TAU * i / k
				row.append(ce + (t * cos(a) + u * sin(a)) * rad * e[0] + dir * e[1])
			g.append(row)
		patch(g, dir)

# ---------------------------------------------------------------- lataria
func _stations() -> Array[float]:
	var zs: Array[float] = []
	var z := -h
	while z < h:
		zs.append(z)
		z += 0.055 if z < -h + 0.5 or z > h - 0.42 else 0.15
	zs.append(h)
	for c: float in [s.zf, s.zr]:
		for i in 15: zs.append(c + cos(PI * i / 14.0) * (ar - 0.0015))
		for q: float in [-1.7, -1.35, -1.0, 1.0, 1.35, 1.7]: zs.append(c + ar * q)
	for q: float in [s.c0, s.c1, s.c3, minf(s.c3 + 0.4, h)]: zs.append(q)
	if s.open:
		for q: float in [tz0, tz1]: zs.append(q)
	zs.sort()
	var o: Array[float] = []
	for q in zs:
		if q < -h or q > h: continue
		var on_arch := absf(absf(q - s.zf) - ar) < 0.002 or absf(absf(q - s.zr) - ar) < 0.002
		if s.open and (absf(q - tz0) < 0.0005 or absf(q - tz1) < 0.0005): on_arch = true
		if o.is_empty() or q - o[-1] > (0.001 if on_arch else 0.016): o.append(q)
	o[-1] = h
	return o

func _shell() -> void:
	reg(0)
	var g := []
	var zs := _stations()
	for z in zs:
		var a := half(z)
		var row := PackedVector3Array()
		for p in a: row.append(Vector3(-p.x, p.y, p.z))
		for i in range(a.size() - 2, -1, -1): row.append(a[i])
		g.append(row)
	var nc: int = g[0].size()
	var open: bool = s.open
	var base := patch(g, Vector3.ZERO, 0.0, func(i: int, c: int) -> bool: return open and c >= 9 and c <= 14 and zs[i] > tz0 - 0.001 and zs[i + 1] < tz1 + 0.001)
	for f: bool in [true, false]:
		var a := half(-h if f else h)
		var cap := []
		var n := 14
		for p in a:
			var row := PackedVector3Array()
			for j in n + 1:
				var t := float(j) / n * 2.0 - 1.0
				row.append(fp(f, p.x * signf(t) * (1.0 - pow(1.0 - absf(t), 1.5)), p.y))
			cap.append(row)
		var cb := patch(cap, Vector3(0, 0.05, -1 if f else 1))
		var ro := base + (0 if f else (g.size() - 1) * nc)
		for i in a.size():
			_weld(ro + i, cb + i * (n + 1))
			_weld(ro + nc - 1 - i, cb + i * (n + 1) + n)
	reg(17) # assoalho
	if s.open:
		b.box(Vector3(0, y0 + 0.025, 0), Vector3((w - 0.10) * 2, 0.05, s.zr - s.zf - ar * 2.0))
		b.box(Vector3(0, y0 + 0.16, (-h + 0.25 + tz0) * 0.5), Vector3((w - 0.34) * 2, 0.24, tz0 + h - 0.25))
		b.box(Vector3(0, y0 + 0.16, (h - 0.25 + tz1) * 0.5), Vector3((w - 0.34) * 2, 0.24, h - 0.25 - tz1))
	else:
		b.box(Vector3(0, y0 + 0.07, 0), Vector3((w - 0.10) * 2, 0.10, s.zr - s.zf - ar * 2.0))
		b.box(Vector3(0, y0 + 0.16, 0), Vector3((w - 0.34) * 2, 0.24, s.l - 0.5))

func _arches() -> void:
	for sg: float in [-1.0, 1.0]:
		for c: float in [s.zf, s.zr]:
			var lin := []; var lip := []; var out := []
			var n := 18
			for i in n + 1:
				var a := lerpf(-0.42, PI + 0.42, float(i) / n)
				var y := maxf(r + sin(a) * ar, y0 + 0.02)
				var z := c + cos(a) * ar
				var x := _sx(z, y)
				var d := Vector3(0, sin(a), cos(a))
				var p := Vector3(x, y, z)
				var row := PackedVector3Array()
				for e: float in [0.004, 0.12, 0.26, 0.40]: row.append(Vector3((x - e) * sg, y, z))
				lin.append(row)
				if clad:
					var wd := 0.075
					var x2 := _sx(z + d.z * wd, y + d.y * wd)
					lip.append(PackedVector3Array([Vector3((x - 0.03) * sg, y, z) , Vector3((x + 0.020) * sg, y, z), Vector3((x2 + 0.018) * sg, y + d.y * wd, z + d.z * wd), Vector3((x2 - 0.004) * sg, y + d.y * (wd + 0.012), z + d.z * (wd + 0.012))]))
				else:
					var x2 := _sx(z + d.z * 0.022, y + d.y * 0.022)
					lip.append(PackedVector3Array([Vector3((p.x - 0.02) * sg, y, z), Vector3((x + 0.009) * sg, y + d.y * 0.004, z + d.z * 0.004), Vector3((x2 + 0.007) * sg, y + d.y * 0.018, z + d.z * 0.018), Vector3((x2 - 0.003) * sg, y + d.y * 0.030, z + d.z * 0.030)]))
				out.append(PackedVector3Array([Vector3((x - 0.40) * sg, y, z), Vector3((x - 0.40) * sg, r, c)]))
			reg(17)
			patch_in(lin, Vector3(0, r, c))
			patch(out, Vector3(sg, 0, 0))
			reg(2 if clad else 0)
			patch(lip, Vector3(sg, 0, 0))

func patch_in(g: Array, ce: Vector3) -> void: ## virado para o eixo da roda
	var m := MB.new()
	var keep := b
	b = m
	patch(g, Vector3.UP)
	b = keep
	var base := b.v.size()
	for i in m.v.size():
		var d := Vector3(0, ce.y - m.v[i].y, ce.z - m.v[i].z).normalized()
		b.vert(m.v[i], d)
	for i in range(0, m.ix.size(), 3): b.tri_i(base + m.ix[i], base + m.ix[i + 1], base + m.ix[i + 2])

func _gaps() -> void:
	reg(17)
	var X := Vector3.RIGHT
	var cols: Array = [zd0, zb]
	if four: cols.append(zd2)
	for z: float in cols:
		var p := PackedVector3Array()
		var a := maxf(low(z) + 0.004, y0 + 0.09)
		var e := top(z) - 0.055
		for i in 11: p.append(side(z + (0.03 * (1.0 - i / 10.0) if z == zd0 else 0.0), lerpf(a, e, i / 10.0)))
		p.append(deck(0.90, z))
		line2(p, X)
	var bt := PackedVector3Array()
	for i in 19:
		var z := lerpf(zd0 + 0.03, zd2, i / 18.0)
		if low(z) < y0 + 0.08: bt.append(side(z, y0 + 0.09))
	line2(bt, X)
	# capô e porta-malas
	for q: Array in [[-h + 0.13, s.c0 - 0.02], [s.c3 + 0.06, h - 0.05]]:
		if q[1] - q[0] < 0.22 or kind == "pickup" and q[0] > 0.0: continue
		var p := PackedVector3Array()
		for i in 13: p.append(deck(0.83, lerpf(q[0], q[1], i / 12.0)))
		line2(p, Vector3.UP)
	var fr := PackedVector3Array()
	for i in 17: fr.append(deck(lerpf(-0.83, 0.83, i / 16.0), -h + 0.13))
	line(fr, Vector3(0, 1, -0.2).normalized())
	# linha do para-choque
	for f: bool in [true, false]:
		var y: float = (s.nose if f else s.tail) - (0.17 if kind == "sport" else 0.26)
		var ze := -h if f else h
		var x := _sx(ze, y) - 0.004
		var p := PackedVector3Array()
		for i in 21: p.append(fp(f, lerpf(-x, x, i / 20.0), y))
		line(p, Vector3(0, 0, -1 if f else 1), 0.007, 0.003)
		var arch: float = s.zf - ar if f else s.zr + ar
		var q := PackedVector3Array()
		for i in 7: q.append(side(lerpf(ze, arch, i / 6.0), y))
		line2(q, X, 0.007)
	# tampa do tanque
	var ce := side(s.zr - ar * 0.15, minf(r + ar + 0.13, top(s.zr) - 0.14))
	var c := PackedVector3Array()
	for i in 13: c.append(ce + Vector3(0, sin(TAU * i / 12.0), cos(TAU * i / 12.0)) * 0.065)
	line(c, X, 0.006, 0.006)

func _front() -> void:
	var n: float = s.nose
	var hw := w * 0.80
	# tomada de ar inferior e faróis de neblina
	reg(20)
	face(true, [Vector2(-w * 0.50, y0 + 0.08), Vector2(w * 0.50, y0 + 0.08), Vector2(w * 0.44, y0 + 0.17), Vector2(-w * 0.44, y0 + 0.17)], 10, 1)
	reg(2)
	face(true, [Vector2(-hw, y0 + 0.015), Vector2(hw, y0 + 0.015), Vector2(hw * 0.98, y0 + 0.065), Vector2(-hw * 0.98, y0 + 0.065)], 14, 1, 0.012)
	if not old:
		face2(true, [Vector2(w * 0.58, y0 + 0.09), Vector2(w * 0.76, y0 + 0.11), Vector2(w * 0.76, y0 + 0.19), Vector2(w * 0.60, y0 + 0.17)], 3, 1)
		for sg: float in [-1.0, 1.0]: lens(fp(true, sg * w * 0.68, y0 + 0.14, 0.004), 0.030, Vector3(sg * 0.25, 0, -1).normalized())
	else: # para-choque cromado
		reg(3)
		var g := []
		for j in 5:
			var a := PI * j / 4.0
			var row := PackedVector3Array()
			for i in 17:
				var x := lerpf(-w * 0.88, w * 0.88, i / 16.0)
				var p := fp(true, x, n - 0.30, 0.03 + sin(a) * 0.035)
				row.append(Vector3(x, n - 0.30 + cos(a) * -0.055, p.z))
			g.append(row)
		patch(g, Vector3.FORWARD)
	# grade
	var gt := pick(4, 1)
	var gx := w * (0.36 if not kind in ["suv", "pickup", "van"] else 0.42)
	var g0 := n - (0.15 if kind == "sport" else (0.30 if kind in ["suv", "pickup"] else 0.20))
	var g1 := n - 0.045
	if ev:
		reg(4); face(true, rect(-w * 0.44, w * 0.44, n - 0.085, n - 0.070), 12, 1, 0.005)
	elif s.id == "joaninha" or s.id == "kombina" or kind == "sport" and gt == 0:
		reg(2); face(true, rect(-w * 0.30, w * 0.30, n - 0.075, n - 0.055), 8, 1, 0.004)
	else:
		var q := [Vector2(-gx * (0.8 if gt % 2 == 0 else 1.0), g0), Vector2(gx * (0.8 if gt % 2 == 0 else 1.0), g0), Vector2(gx, g1), Vector2(-gx, g1)]
		reg(20); face(true, q, 8, 2, 0.003)
		reg(3 if gt < 3 or old else 2)
		frame(true, q, 0.009)
		var bars := (3 if kind != "suv" else 5) if gt != 1 else 0
		for i in bars:
			var y := lerpf(g0, g1, (i + 1.0) / (bars + 1.0))
			var x := gx * lerpf(0.8 if gt % 2 == 0 else 1.0, 1.0, (i + 1.0) / (bars + 1.0)) - 0.01
			frame(true, [Vector2(-x, y), Vector2(x, y), Vector2(x, y), Vector2(-x, y)], 0.0055, 0.006, 6)
		if gt == 1:
			for i in 9:
				var x := lerpf(-gx, gx, (i + 1.0) / 10.0)
				b.tube(fp(true, x * 0.98, g0 + 0.005, 0.006), fp(true, x, g1 - 0.005, 0.006), 0.006, 0.006, 4, false)
	reg(3) # emblema
	b.ball(deck(0.0, -h + 0.075) + Vector3(0, 0.0, -0.01), Vector3(0.036, 0.030, 0.012), 10, 5)
	# faróis
	for sg: float in [-1.0, 1.0]:
		var dir := Vector3(sg * 0.22, 0, -1).normalized()
		if old:
			lens(fp(true, sg * w * 0.62, n - 0.125, 0.012), 0.088, dir)
			if s.id in ["muscle", "bufalo", "imperial"]: lens(fp(true, sg * w * 0.40, n - 0.125, 0.010), 0.070, dir)
			reg(18); face(true, _m(sg, rect(w * 0.58, w * 0.68, n - 0.245, n - 0.222)), 2, 1, 0.008)
		elif kind in ["suv", "pickup", "van"] and pick(3, 2) != 0:
			var q := [Vector2(w * 0.48, n - 0.215), Vector2(w * 0.80, n - 0.195), Vector2(w * 0.80, n - 0.055), Vector2(w * 0.46, n - 0.070)]
			reg(17); face(true, _m(sg, q), 5, 2, 0.003)
			reg(3); frame(true, _m(sg, q), 0.007, 0.004, 3)
			lens(fp(true, sg * w * 0.57, n - 0.140, 0.004), 0.054, dir)
			reg(18); face(true, _m(sg, rect(w * 0.725, w * 0.785, n - 0.185, n - 0.075)), 2, 1, 0.006)
			reg(4); face(true, _m(sg, rect(w * 0.49, w * 0.70, n - 0.206, n - 0.196)), 3, 1, 0.007)
		else:
			var sl := 0.045 if kind == "sport" else 0.02
			var q := [Vector2(w * 0.40, n - 0.150 - sl), Vector2(w * 0.835, n - 0.140), Vector2(w * 0.835, n - 0.022), Vector2(w * 0.43, n - 0.050 - sl * 0.6)]
			reg(17); face(true, _m(sg, q), 7, 3, 0.003)
			reg(3); frame(true, _m(sg, q), 0.004, 0.003, 4)
			for k in 2: lens(fp(true, sg * w * (0.53 + k * 0.145), n - 0.100 - sl * (0.6 - k * 0.35), 0.003), 0.044, dir)
			reg(4)
			face(true, _m(sg, [Vector2(w * 0.41, n - 0.147 - sl), Vector2(w * 0.83, n - 0.137), Vector2(w * 0.83, n - 0.124), Vector2(w * 0.41, n - 0.134 - sl)]), 6, 1, 0.006)
			face(true, _m(sg, [Vector2(w * 0.795, n - 0.130), Vector2(w * 0.83, n - 0.130), Vector2(w * 0.83, n - 0.030), Vector2(w * 0.815, n - 0.030)]), 1, 2, 0.006)
	_plate(true, y0 + 0.215 if n - y0 > 0.42 else y0 + 0.12)

func _m(sg: float, q: Array) -> Array: return q if sg > 0.0 else flipx(q)

func _plate(f: bool, y: float) -> void:
	reg(17); face(f, rect(-0.215, 0.215, y - 0.074, y + 0.074), 4, 1, 0.006)
	reg(14)
	var i := b.v.size()
	face(f, rect(-0.20, 0.20, y - 0.064, y + 0.064), 1, 1, 0.012)
	for k in 4: b.uv[i + k] = Vector2(k % 2 if not f else 1 - k % 2, 1 - k / 2)

func _rear() -> void:
	var t: float = s.tail
	reg(2) # difusor
	face(false, [Vector2(-w * 0.72, y0 + 0.01), Vector2(w * 0.72, y0 + 0.01), Vector2(w * 0.66, y0 + 0.10), Vector2(-w * 0.66, y0 + 0.10)], 12, 1, 0.006)
	if kind in ["sport", "coupe"]:
		for i in 4: b.box(fp(false, lerpf(-0.36, 0.36, i / 3.0) * w, y0 + 0.055, 0.02), Vector3(0.012, 0.085, 0.07))
	if not ev:
		var xs: Array = [[-0.09, 0.09], [-w * 0.62, w * 0.62], [-w * 0.60, -w * 0.46, w * 0.46, w * 0.60], [w * 0.55]][pick(3, 3) if kind in ["sport", "coupe"] else (3 if s.price < 30000 else 1)]
		for x: float in xs:
			var p := fp(false, x, y0 + 0.07)
			var a := p + Vector3(0, 0, -0.10)
			var c := p + Vector3(0, 0, 0.045)
			reg(3); b.tube(a, c, 0.038, 0.040, 12, false)
			reg(17); b.tube(c + Vector3(0, 0, -0.012), c + Vector3(0, 0, -0.010), 0.036, 0.036, 12)
	var tall := kind in ["hatch", "suv", "wagon", "van", "pickup"]
	var ty := pick(3, 4)
	for sg: float in [-1.0, 1.0]:
		var q: Array
		if old: q = rect(w * 0.60, w * 0.80, t - 0.25, t - 0.12)
		elif tall: q = [Vector2(w * 0.66, t - 0.40), Vector2(w * 0.82, t - 0.38), Vector2(w * 0.84, t - 0.07), Vector2(w * 0.62, t - 0.08)]
		else: q = [Vector2(w * 0.38, t - 0.215), Vector2(w * 0.82, t - 0.205), Vector2(w * 0.83, t - 0.085), Vector2(w * 0.44, t - 0.095)]
		reg(17); face(false, _m(sg, q), 6, 3, 0.003)
		var qi := []
		var ce: Vector2 = ((q[0] as Vector2) + q[1] + q[2] + q[3]) * 0.25
		for p: Vector2 in q: qi.append(ce + (p - ce) * Vector2(0.95, 0.86))
		reg(5); face(false, _m(sg, qi), 6, 3, 0.007)
		reg(17) # divisórias
		if tall and not old:
			for k in 2:
				var a: Vector2 = (qi[0] as Vector2).lerp(qi[3], 0.32 + k * 0.34)
				var c: Vector2 = (qi[1] as Vector2).lerp(qi[2], 0.32 + k * 0.34)
				line(PackedVector3Array([fp(false, a.x * sg, a.y, 0.007), fp(false, c.x * sg, c.y, 0.007)]), Vector3.BACK, 0.009, 0.003)
		elif not old:
			for k in 2 if ty != 1 else 3:
				var a: Vector2 = (qi[0] as Vector2).lerp(qi[1], 0.33 * (k + 1)) if ty != 2 else (qi[0] as Vector2).lerp(qi[3], 0.33 * (k + 1))
				var c: Vector2 = (qi[3] as Vector2).lerp(qi[2], 0.33 * (k + 1)) if ty != 2 else (qi[1] as Vector2).lerp(qi[2], 0.33 * (k + 1))
				line(PackedVector3Array([fp(false, a.x * sg, a.y, 0.007), fp(false, a.lerp(c, 0.5).x * sg, a.lerp(c, 0.5).y, 0.007), fp(false, c.x * sg, c.y, 0.007)]), Vector3.BACK, 0.008, 0.003)
		reg(18); face(false, _m(sg, [(qi[0] as Vector2), (qi[0] as Vector2).lerp(qi[1], 0.24), (qi[0] as Vector2).lerp(qi[1], 0.24) + Vector2(0, 0.04), (qi[0] as Vector2) + Vector2(0, 0.04)]), 1, 1, 0.010)
	if ev or kind == "sport" and ty == 0:
		reg(5); face(false, rect(-w * 0.80, w * 0.80, t - 0.135, t - 0.118), 14, 1, 0.009)
	_plate(false, t - 0.36 if tall and t - 0.36 > y0 + 0.2 else maxf(t - 0.30, y0 + 0.19))
	reg(3); b.ball(fp(false, 0, t - 0.075, 0.002), Vector3(0.036, 0.028, 0.010), 10, 5)
	if kind != "pickup": # tampa traseira
		reg(17)
		var y := t - (0.24 if not tall else 0.30)
		var p := PackedVector3Array()
		for i in 13: p.append(fp(false, lerpf(-w * 0.58, w * 0.58, i / 12.0), y))
		line(p, Vector3.BACK, 0.008, 0.003)

func _side_kit() -> void:
	# saias, maçanetas, retrovisores, repetidores
	for sg: float in [-1.0, 1.0]:
		var g := []
		for i in 9:
			var z := lerpf(s.zf + ar + 0.02, s.zr - ar - 0.02, i / 8.0)
			var x := _sx(z, y0 + 0.02)
			g.append(PackedVector3Array([Vector3((x - 0.10) * sg, y0 - 0.035, z), Vector3((x + 0.012) * sg, y0 - 0.030, z), Vector3((x + 0.020) * sg, y0 + 0.02, z), Vector3((_sx(z, y0 + 0.07) + 0.004) * sg, y0 + 0.062 + (0.05 if clad else 0.0), z)]))
		reg(2); patch(g, Vector3(sg, 0, 0))
		for z: float in ([zb - 0.17, zd2 - 0.20] if four else [zb - 0.18]):
			var y := minf(top(z) - 0.15, s.belt - 0.14)
			var p := side(z, y)
			reg(17)
			var ov := []
			for j in 3:
				var row := PackedVector3Array()
				for i in 9: row.append(Vector3((p.x + 0.002) * sg, y + (j - 1) * 0.024 * sin(PI * clampf(i / 8.0, 0.08, 0.92)), z - 0.085 + 0.17 * i / 8.0))
				ov.append(row)
			patch(ov, Vector3(sg, 0, 0))
			reg(3 if old or s.price > 50000 else 0)
			var a := Vector3((p.x + 0.004) * sg, y + 0.004, z - 0.090)
			var e := Vector3((p.x + 0.004) * sg, y + 0.004, z + 0.090)
			var o := Vector3(0.024 * sg, 0, 0)
			b.tube(a, a + o + Vector3(0, 0, 0.02), 0.010, 0.011, 6, false); b.tube(a + o + Vector3(0, 0, 0.02), e + o - Vector3(0, 0, 0.02), 0.011, 0.011, 6, false); b.tube(e + o - Vector3(0, 0, 0.02), e, 0.011, 0.010, 6, false)
		# retrovisor
		var mz: float = s.c0 + (0.30 if not s.open else 0.22)
		var m := Vector3((w * 0.93 + 0.13) * sg, s.belt + 0.095, mz)
		reg(2); b.tube(Vector3(wb * 0.99 * sg, s.belt + 0.02, mz + 0.03), m + Vector3(-0.05 * sg, -0.03, 0), 0.022, 0.018, 6, false)
		reg(0 if not old else 3)
		var gm := []
		for e: Array in [[-0.075, 0.25], [-0.062, 0.66], [-0.030, 0.93], [0.012, 1.0], [0.040, 0.97]]:
			var row := PackedVector3Array()
			for i in 13:
				var a := TAU * i / 12.0
				row.append(m + Vector3(cos(a) * 0.115 * e[1], sin(a) * 0.075 * e[1] + absf(cos(a)) * 0.006, e[0]))
			gm.append(row)
		patch(gm)
		reg(3); var md := []
		for e: float in [0.88, 0.02]:
			var row := PackedVector3Array()
			for i in 13: row.append(m + Vector3(cos(TAU * i / 12.0) * 0.115 * e, sin(TAU * i / 12.0) * 0.075 * e, 0.036))
			md.append(row)
		patch(md, Vector3.BACK)
		reg(18); b.box(side(s.zf + ar + 0.05, s.belt - 0.20) * Vector3(sg, 1, 1), Vector3(0.012, 0.022, 0.06))

# ---------------------------------------------------------------- cabine
func cab(t: float, z: float, sg := 1.0, off := 0.0) -> Vector3:
	var x := lerpf(wb, wr, pow(t, 1.25)) + 0.012 * sin(t * PI)
	return Vector3((x + off) * sg, lerpf(minf(top(z) - 0.012, s.belt + 0.01), yr, t), z)

func ca(t: float) -> float: return lerpf(s.c0, s.c1, t)      # borda dianteira da lateral
func cc(t: float) -> float: return lerpf(s.c3, s.c2, t)      # borda traseira

func pane(t0: float, t1: float, za: Callable, zc: Callable, sg: float, nx := 5) -> void:
	var g := []
	for j in 5:
		var t := lerpf(t0, t1, j / 4.0)
		var row := PackedVector3Array()
		var a: float = za.call(t)
		var c: float = zc.call(t)
		for i in nx + 1: row.append(cab(t, lerpf(a, maxf(c, a + 0.01), float(i) / nx), sg, 0.006))
		g.append(row)
	patch(g, Vector3(sg, 0.3, 0))

func ws(f: bool, q: float, t: float) -> Vector3: ## ponto do para-brisa (f) ou do vidro traseiro
	var z := ca(t) if f else cc(t)
	var yb: float = top(s.c0) + 0.028 if f else top(s.c3) + 0.020
	return Vector3(lerpf(wb, wr, pow(t, 1.25)) * q, lerpf(yb, yr + 0.012, t), z + (-0.10 if f else 0.06) * (1.0 - q * q))

func shield(f: bool, t0: float, t1: float, m: float, off: float) -> void:
	var g := []
	for j in 8:
		var row := PackedVector3Array()
		for i in 13: row.append(ws(f, (i / 6.0 - 1.0) * (1.0 - m), lerpf(t0, t1, j / 7.0)))
		g.append(row)
	patch(g, Vector3(0, 0.6, -0.8 if f else 0.8), off)

func glass() -> void: ## vidro com cabine simulada no shader: fileiras de banco e medidas viajam nos vértices
	b.u2 = Vector2(1, 0)
	var z1: float = s.c1 + 0.70
	var z2 := z1 + (0.86 if four else 0.62)
	b.u = Vector2(z1, z2 if z2 < s.c3 - 0.1 else 99.0)
	b.col = Color(s.roof / 3.0, s.belt / 3.0, wb * 0.5, 0.5)

func _cabin() -> void:
	var van := kind == "van"
	var all_win: bool = s.id in ["escolar", "kombina"]
	for sg: float in [-1.0, 1.0]:
		var g := []
		for t: float in [0.0, 0.12, 0.35, 0.6, 0.85, 1.0]:
			var row := PackedVector3Array()
			for i in 13: row.append(cab(t, lerpf(ca(t), cc(t), i / 12.0), sg))
			g.append(row)
		reg(0 if van or s.id in OLD else 2)
		patch(g, Vector3(sg, 0.3, 0))
		glass()
		pane(0.07, 0.90, func(t: float) -> float: return ca(t) + lerpf(0.16, 0.07, t), func(_t: float) -> float: return minf(zb - 0.02, cc(_t) - 0.12), sg)
		if not van or all_win:
			var zq := zd2 - 0.03 if four else 1e9
			if four:
				pane(0.07, 0.90, func(_t: float) -> float: return zb + 0.05, func(t: float) -> float: return minf(zq, cc(t) - cp(t)), sg)
				if cc(0.5) - cp(0.5) - zq > 0.18: pane(0.10, 0.88, func(_t: float) -> float: return zq + 0.06, func(t: float) -> float: return cc(t) - cp(t), sg, 4)
			elif kind != "pickup" and cc(0.5) - cp(0.5) - zb > 0.2:
				pane(0.10, 0.88, func(_t: float) -> float: return zb + 0.06, func(t: float) -> float: return cc(t) - cp(t), sg, 4)
			if all_win:
				var n := 3
				var a := zb + 0.05
				var c := cc(0.5) - 0.10
				for k in n: pane(0.12, 0.88, func(_t: float) -> float: return lerpf(a, c, float(k) / n) + 0.04, func(_t: float) -> float: return lerpf(a, c, float(k + 1) / n) - 0.03, sg, 3)
		if not van and kind != "pickup": # coluna traseira pintada
			reg(0)
			var gc := []
			for t: float in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]:
				var row := PackedVector3Array()
				for i in 5: row.append(cab(t, lerpf(cc(t) - cp(t) + 0.03, cc(t) + 0.012, i / 4.0), sg, 0.010))
				gc.append(row)
			patch(gc, Vector3(sg, 0.3, 0))
		reg(0) # coluna dianteira
		for k in 5:
			var t := k / 5.0
			var t2 := (k + 1) / 5.0
			b.tube(cab(t, ca(t) + 0.022, sg, -0.012), cab(t2, ca(t2) + 0.022, sg, -0.012), 0.034, 0.034, 8, false)
		if not van: # friso da linha de cintura
			reg(3 if old or s.price > 40000 else 2)
			var fr := PackedVector3Array()
			for i in 15: fr.append(cab(0.045, lerpf(s.c0 + 0.10, s.c3 - 0.04, i / 14.0), sg))
			line(fr, Vector3(sg, 0.25, 0).normalized(), 0.018, 0.010)
	reg(2); shield(true, 0.0, 1.0, 0.0, 0.0); shield(false, 0.0, 1.0, 0.0, 0.0)
	glass(); shield(true, 0.045, 0.955, 0.065, 0.007)
	if not van or all_win: shield(false, 0.08, 0.93, 0.08, 0.007)
	reg(5); b.box(Vector3(0, yr - 0.012, cc(0.985) + 0.052), Vector3(0.26, 0.016, 0.012))
	# teto
	var g := []
	var x := wr + 0.012
	for j in 11:
		var t := j / 10.0
		var row := PackedVector3Array()
		for i in 13:
			var q := i / 6.0 - 1.0
			q = signf(q) * (1.0 - pow(1.0 - absf(q), 1.3))
			var a: float = s.c1 - 0.10 * (1.0 - q * q) - 0.012
			var c: float = s.c2 + 0.06 * (1.0 - q * q) + 0.012
			row.append(Vector3(x * q, yr + 0.004 + 0.046 * (1.0 - pow(absf(q), 3.0)) + 0.016 * sin(t * PI), lerpf(a, c, t)))
		g.append(row)
	reg(0); patch(g, Vector3.UP)
	for f: bool in [true, false]: # testeira: une vidro e teto
		var hd := []
		for j in 3:
			var row := PackedVector3Array()
			for i in 13:
				var e: Vector3 = g[0 if f else 10][i]
				row.append(ws(f, e.x / wr, 1.0).lerp(e, j / 2.0) + Vector3(0, 0.004 * sin(j * PI * 0.5), 0))
			hd.append(row)
		patch(hd, Vector3(0, 0.5, -1 if f else 1), 0.001)
	reg(17)
	var gl := PackedVector3Array()
	for i in 9: gl.append(Vector3(wr * 0.90, yr + 0.018 + 0.016 * sin(i / 8.0 * PI), lerpf(s.c1, s.c2, i / 8.0)))
	line2(gl, Vector3.UP, 0.012, 0.006)
	if not old and not van and kind != "pickup" and pick(3, 6) == 0 and not "rack" in s.fl and not "taxi" in s.fl and not s.has("police"): # teto panorâmico
		reg(1); b.col = Color.WHITE
		var gp := []
		for j in 6:
			var row := PackedVector3Array()
			for i in 7: row.append(Vector3(lerpf(-1.0, 1.0, i / 6.0) * wr * 0.70, yr + 0.050 + 0.016 * sin(lerpf(0.12, 0.62, j / 5.0) * PI) - 0.046 * pow(absf(i / 3.0 - 1.0) * 0.70, 3.0), lerpf(s.c1, s.c2, lerpf(0.12, 0.62, j / 5.0))))
			gp.append(row)
		patch(gp, Vector3.UP, 0.005)
	# limpadores e antena
	reg(2)
	for sg: float in [-0.62, 0.10]:
		var a := Vector3(sg * wb, top(s.c0) + 0.045, s.c0 - 0.075)
		var t := 0.30
		b.tube(a, Vector3(sg * wb + wb * 0.62, lerpf(top(s.c0) + 0.028, yr, t * 0.42) + 0.022, ca(t * 0.42) - 0.095), 0.008, 0.005, 4)
	if old: b.tube(deck(0.82, s.c0 - 0.15), deck(0.82, s.c0 - 0.15) + Vector3(0.03, 0.42, 0.10), 0.006, 0.004, 5)
	else:
		reg(0)
		var az: float = s.c2 - 0.10
		b.loft([PackedVector3Array([Vector3(-0.022, yr + 0.045, az - 0.10), Vector3(0, yr + 0.052, az - 0.11), Vector3(0.022, yr + 0.045, az - 0.10), Vector3(0.022, yr + 0.045, az + 0.05), Vector3(-0.022, yr + 0.045, az + 0.05)]), PackedVector3Array([Vector3(-0.004, yr + 0.105, az + 0.02), Vector3(0, yr + 0.108, az + 0.01), Vector3(0.004, yr + 0.105, az + 0.02), Vector3(0.004, yr + 0.105, az + 0.05), Vector3(-0.004, yr + 0.105, az + 0.05)])])

func cp(t: float) -> float: ## largura da coluna traseira
	return float({"sport": 0.34, "coupe": 0.30, "sedan": 0.20, "hatch": 0.24, "wagon": 0.12, "suv": 0.15}.get(kind, 0.12)) * lerpf(1.2, 0.8, t)

func seat(ce: Vector3, c: Color, ln := 0.52) -> void: ## banco anatômico: assento, encosto com abas, apoio de cabeça
	reg(8, MB.mat(c, MB.TECIDO))
	var hw := 0.245
	var g := []
	for q: Array in [[0.0, 0.05, 0.92], [0.06, 0.10, 1.0], [0.24, 0.13, 1.0], [0.42, 0.16, 0.96], [0.56, 0.20, 0.84], [0.61, 0.215, 0.70]]:
		var row := PackedVector3Array()
		for i in 13:
			var a := TAU * i / 12.0
			var x: float = cos(a) * hw * q[2]
			var wing := 0.045 * smoothstep(0.6, 1.0, absf(cos(a))) if sin(a) > -0.3 else 0.0
			row.append(ce + Vector3(x, q[0] + 0.02, q[1] - sin(a) * 0.065 - wing))
		g.append(row)
	patch(g)
	b.loft([MB.ring(ce + Vector3(0, 0.60, 0.215), 0.10, 0.040, 10), MB.ring(ce + Vector3(0, 0.66, 0.225), 0.135, 0.055, 10), MB.ring(ce + Vector3(0, 0.76, 0.235), 0.125, 0.052, 10), MB.ring(ce + Vector3(0, 0.80, 0.238), 0.085, 0.035, 10)])
	var gs := []
	for q: Array in [[0.06, 0.05], [-0.10, 0.085], [-0.30, 0.09], [-ln + 0.06, 0.10], [-ln, 0.06], [-ln - 0.01, -0.04]]:
		var row := PackedVector3Array()
		for i in 9:
			var x := lerpf(-hw, hw, i / 8.0)
			row.append(ce + Vector3(x, q[1] - 0.06 + 0.035 * smoothstep(0.5, 1.0, absf(x) / hw) - (0.10 if i in [0, 8] else 0.0), q[0]))
		gs.append(row)
	patch(gs, Vector3.UP)

func _open() -> void:
	var fl: float = s.belt - 0.02
	var cv: Array = [Color(0.42, 0.13, 0.07), Color(0.60, 0.50, 0.38), Color(0.055, 0.055, 0.06), Color(0.36, 0.05, 0.07), Color(0.30, 0.20, 0.12)]
	var c: Color = cv[pick(5, 7)]
	var st := seat_pos(s)
	var yf := y0 + 0.055
	var xi := wb * 0.90
	var carpet := MB.mat(Color(0.035, 0.034, 0.036), MB.TECIDO)
	for sg: float in [-1.0, 1.0]: # forro das portas
		var gw := []
		for i in 9:
			var z := lerpf(tz0, tz1, i / 8.0)
			var t := deck(0.85, z)
			gw.append(PackedVector3Array([Vector3(t.x * sg, t.y + 0.01, z), Vector3((t.x - 0.03) * sg, t.y - 0.05, z), Vector3((xi - 0.02) * sg, t.y - 0.20, z), Vector3((xi - 0.04) * sg, yf, z)]))
		reg(8, MB.mat(c * 0.55, MB.TECIDO)); patch(gw, Vector3(-sg, 0.1, 0))
		reg(2); b.box(Vector3((xi - 0.045) * sg, s.belt - 0.21, s.c1 + 0.42), Vector3(0.07, 0.045, 0.46))
		reg(3); b.tube(Vector3((xi - 0.045) * sg, s.belt - 0.11, s.c1 + 0.16), Vector3((xi - 0.045) * sg, s.belt - 0.11, s.c1 + 0.28), 0.010, 0.010, 6)
	reg(8, carpet)
	patch([PackedVector3Array([Vector3(-xi, yf, tz0), Vector3(0, yf + 0.02, tz0), Vector3(xi, yf, tz0)]), PackedVector3Array([Vector3(-xi, yf, tz1), Vector3(0, yf + 0.02, tz1), Vector3(xi, yf, tz1)])], Vector3.UP)
	patch([PackedVector3Array([Vector3(-xi, yf, tz0 + 0.002), Vector3(xi, yf, tz0 + 0.002)]), PackedVector3Array([Vector3(-xi, top(tz0) + 0.03, tz0 + 0.002), Vector3(xi, top(tz0) + 0.03, tz0 + 0.002)])], Vector3.BACK)
	patch([PackedVector3Array([Vector3(-xi, yf, tz1 - 0.002), Vector3(xi, yf, tz1 - 0.002)]), PackedVector3Array([Vector3(-xi, top(tz1) + 0.03, tz1 - 0.002), Vector3(xi, top(tz1) + 0.03, tz1 - 0.002)])], Vector3.FORWARD)
	reg(8, MB.mat(c * 0.8, MB.TECIDO))
	var bz0 := tz0
	var bz1 := tz1
	for sg: float in [-1.0, 1.0]:
		for i in 8: b.tube(deck(0.85, lerpf(bz0, bz1, i / 8.0)) * Vector3(sg, 1, 1), deck(0.85, lerpf(bz0, bz1, (i + 1) / 8.0)) * Vector3(sg, 1, 1), 0.026, 0.026, 7, false)
	b.tube(Vector3(-wb * 0.965, top(bz1) + 0.025, bz1), Vector3(wb * 0.965, top(bz1) + 0.025, bz1), 0.030, 0.030, 7)
	# painel com capela e volante
	reg(8, MB.mat(Color(0.05, 0.05, 0.055), MB.REBOCO))
	var dz: float = s.c1 - 0.16
	var gd := []
	for q: Array in [[-0.36, 0.045], [-0.12, 0.095], [0.0, 0.100], [0.06, 0.075], [0.08, 0.0], [0.04, -0.16], [-0.06, -0.26]]:
		var row := PackedVector3Array()
		for i in 13:
			var x := lerpf(-wb * 0.93, wb * 0.93, i / 12.0)
			row.append(Vector3(x, fl + q[1] + (0.045 * exp(-pow((x + 0.38) / 0.17, 2.0)) if q[1] > 0.07 else 0.0), dz + q[0] + 0.03 * absf(x)))
		gd.append(row)
	patch(gd, Vector3(0, 0.8, 0.5))
	reg(4); b.box(Vector3(-0.38, fl + 0.075, dz + 0.082), Vector3(0.20, 0.05, 0.006)) # instrumentos acesos
	reg(1); b.col = Color.WHITE; b.box(Vector3(0, fl + 0.055, dz + 0.085), Vector3(0.24, 0.10, 0.008))
	steering(st + Vector3(0, 0.545, -0.50), 0.18)
	reg(8, MB.mat(Color(0.06, 0.06, 0.065), MB.REBOCO))
	var ct := st.y + 0.27
	b.box(Vector3(0, (yf + ct) * 0.5, s.c1 + 0.42), Vector3(0.20, ct - yf, 0.95))
	reg(3); b.tube(Vector3(0, ct, s.c1 + 0.20), Vector3(0, ct + 0.10, s.c1 + 0.19), 0.010, 0.010, 6); b.ball(Vector3(0, ct + 0.115, s.c1 + 0.19), Vector3.ONE * 0.022, 8, 5)
	for x: float in [-0.38, 0.38]: seat(Vector3(x, st.y + 0.055, st.z + 0.05), c)
	if "open4" in s.fl:
		seat(Vector3(-0.32, st.y + 0.09, st.z + 0.80), c); seat(Vector3(0.32, st.y + 0.09, st.z + 0.80), c)
	else:
		reg(2) # capota recolhida e arcos
		b.loft([MB.ring(Vector3(0, fl + 0.02, s.c3 - 0.26), wb * 0.90, 0.17, 16), MB.ring(Vector3(0, fl + 0.09, s.c3 - 0.26), wb * 0.88, 0.16, 16), MB.ring(Vector3(0, fl + 0.125, s.c3 - 0.26), wb * 0.80, 0.11, 16)])
		reg(3)
		for sg: float in [-1.0, 1.0]:
			for i in 8:
				var a0 := PI * i / 8.0
				var a1 := PI * (i + 1) / 8.0
				var o := Vector3(0.38 * sg, fl + 0.08, s.c1 + 0.92)
				b.tube(o + Vector3(cos(a0) * 0.19, sin(a0) * 0.27, 0), o + Vector3(cos(a1) * 0.19, sin(a1) * 0.27, 0), 0.020, 0.020, 7, false)
	# para-brisa com moldura
	var keep := b
	b = tb
	shield(true, 0.02, 0.985, 0.02, 0.0)
	b = keep
	reg(3 if old else 2)
	var pv := PackedVector3Array()
	var th := 0.045
	for i in 6: pv.append(Vector3(-lerpf(wb, wr, pow(i / 5.0, 1.25)), lerpf(top(s.c0) + th, yr + 0.012, i / 5.0), ca(i / 5.0)))
	for i in range(1, 10): pv.append(Vector3(lerpf(-wr, wr, i / 10.0), yr + 0.014, s.c1 - 0.10 * (1.0 - pow(i / 5.0 - 1.0, 2.0))))
	for i in range(5, -1, -1): pv.append(Vector3(lerpf(wb, wr, pow(i / 5.0, 1.25)), lerpf(top(s.c0) + th, yr + 0.012, i / 5.0), ca(i / 5.0)))
	for i in pv.size() - 1: b.tube(pv[i], pv[i + 1], 0.021, 0.021, 7, false)
	reg(2); b.box(Vector3(0, yr - 0.05, s.c1 - 0.06), Vector3(0.20, 0.055, 0.02))
	if "open4" in s.fl:
		for zz: float in [s.c2 * 0.55, s.c2]:
			for sg: float in [-1.0, 1.0]: b.tube(Vector3(sg * wb * 0.96, s.belt, zz), Vector3(sg * wr, yr + 0.02, zz), 0.038, 0.038, 8, false)
			b.tube(Vector3(-wr, yr + 0.02, zz), Vector3(wr, yr + 0.02, zz), 0.038, 0.038, 8)
		for sg: float in [-1.0, 1.0]: b.tube(Vector3(sg * wr, yr + 0.02, s.c1), Vector3(sg * wr, yr + 0.02, s.c2), 0.038, 0.038, 8)

func steering(ce: Vector3, rad: float, tilt := 0.42) -> void:
	reg(8, MB.mat(Color(0.03, 0.03, 0.033), MB.TECIDO))
	var n := Vector3(0, sin(tilt), cos(tilt))
	var u := Vector3.RIGHT
	var v := n.cross(u)
	var k := 18
	for i in k:
		var a0 := TAU * i / k
		var a1 := TAU * (i + 1) / k
		b.tube(ce + (u * cos(a0) + v * sin(a0)) * rad, ce + (u * cos(a1) + v * sin(a1)) * rad, 0.015, 0.015, 6, false)
	b.ball(ce - n * 0.012, Vector3(0.055, 0.045, 0.028), 10, 5)
	reg(3)
	for a: float in [0.0, PI, PI * 1.5]: b.tube(ce, ce + (u * cos(a) + v * sin(a)) * rad, 0.011, 0.008, 5, false)
	reg(2); b.tube(ce, ce - n * 0.22, 0.022, 0.028, 7, false)

# ---------------------------------------------------------------- acessórios
func _extras() -> void:
	var fl: PackedStringArray = s.fl
	if "stripes" in fl:
		reg(11)
		for x: float in [-0.24, 0.24]:
			for q: Array in [[-h + 0.03, s.c0 - 0.02], [s.c3 + 0.03, h - 0.02]]:
				if q[1] - q[0] < 0.15: continue
				var g := []
				for i in 13:
					var z := lerpf(q[0], q[1], i / 12.0)
					var row := PackedVector3Array()
					for e: float in [-0.11, 0.0, 0.11]: row.append(deck((x + e) / _ww(z), z, 0.004))
					g.append(row)
				patch(g, Vector3.UP)
			if not s.open:
				var g := []
				for i in 7:
					var row := PackedVector3Array()
					for e: float in [-0.11, 0.0, 0.11]: row.append(Vector3(x + e, yr + 0.056 + 0.016 * sin(i / 6.0 * PI) - 0.046 * pow(absf(x + e) / wr, 3.0), lerpf(s.c1 - 0.09, s.c2 + 0.05, i / 6.0)))
					g.append(row)
				patch(g, Vector3.UP)
	if "scoop" in fl:
		var z: float = lerpf(-h, s.c0, 0.58)
		reg(0)
		var g := []
		for q: Array in [[-0.30, 0.02, 0.055], [-0.26, 0.026, 0.085], [0.05, 0.027, 0.075], [0.34, 0.020, 0.005]]:
			var row := PackedVector3Array()
			for i in 11:
				var t := i / 5.0 - 1.0
				row.append(Vector3(t * (0.30 if q[0] < 0.3 else 0.26), top(z + q[0]) + 0.036 + q[2] * (1.0 - pow(absf(t), 6.0)), z + q[0]))
			g.append(row)
		patch(g, Vector3.UP)
		reg(17); b.box(Vector3(0, top(z - 0.30) + 0.062, z - 0.302), Vector3(0.50, 0.040, 0.012))
	if "spoiler" in fl:
		var hi := kind in ["hatch", "suv"]
		var sy: float = s.tail + 0.24 if not hi else yr + 0.045
		var sz: float = h - 0.20 if not hi else s.c2 + 0.14
		var hw := w * (0.84 if not hi else 0.70)
		reg(0)
		var g := []
		for i in 13:
			var x := lerpf(-hw, hw, i / 12.0)
			var row := PackedVector3Array()
			for e: Array in [[-0.17, 0.0], [-0.10, 0.026], [0.02, 0.030], [0.15, 0.022], [0.16, 0.012], [0.02, -0.004], [-0.10, -0.012], [-0.17, 0.0]]:
				row.append(Vector3(x, sy + e[1] - 0.02 * pow(absf(x) / hw, 3.0), sz + e[0]))
			g.append(row)
		patch(g)
		if not hi:
			for sg: float in [-1.0, 1.0]:
				b.box(Vector3(hw * sg, sy, sz), Vector3(0.018, 0.13, 0.36))
			reg(2)
			for sg: float in [-1.0, 1.0]: b.box(Vector3(sg * w * 0.45, s.tail + 0.13, sz + 0.01), Vector3(0.020, 0.24, 0.17))
	if "rack" in fl and not s.open:
		reg(3 if s.price > 40000 else 2)
		for sg: float in [-1.0, 1.0]:
			var x: float = sg * wr * 0.88
			b.tube(Vector3(x, yr + 0.095, s.c1 + 0.18), Vector3(x, yr + 0.095, s.c2 - 0.12), 0.018, 0.018, 8)
			for z: float in [s.c1 + 0.20, (s.c1 + s.c2) * 0.5, s.c2 - 0.14]: b.tube(Vector3(x, yr + 0.02, z), Vector3(x, yr + 0.095, z), 0.022, 0.014, 6, false)
		for z: float in [lerpf(s.c1, s.c2, 0.28), lerpf(s.c1, s.c2, 0.72)]: b.tube(Vector3(-wr * 0.88, yr + 0.105, z), Vector3(wr * 0.88, yr + 0.105, z), 0.014, 0.014, 6)
		if s.id == "surfista":
			reg(5); b.ball(Vector3(0.18, yr + 0.165, 0.55), Vector3(0.27, 0.032, 1.25), 14, 8)
			reg(11); b.ball(Vector3(-0.32, yr + 0.165, 0.55), Vector3(0.25, 0.032, 1.10), 14, 8)
	if "taxi" in fl:
		reg(4); b.loft([MB.ring(Vector3(0, yr + 0.045, 0.1), 0.34, 0.13, 14), MB.ring(Vector3(0, yr + 0.18, 0.1), 0.32, 0.10, 14), MB.ring(Vector3(0, yr + 0.20, 0.1), 0.26, 0.06, 14)])
		for f: float in [-1.0, 1.0]: decal(Vector3(0, yr + 0.115, 0.1 + f * 0.126), Vector3(-f, 0, 0) * -0.24, Vector3(0, 0.06, 0), 33, Color(0.05, 0.05, 0.05, 0.2))
		for sg: float in [-1.0, 1.0]: _side_decal(sg, 33, zd0 + 0.10, zb - 0.06, s.belt - 0.30, Color(0.05, 0.05, 0.05, 0.4))
	if kind == "pickup": _bed()
	if "spare" in fl:
		reg(2)
		var ce := fp(false, 0, 0.98, 0.02)
		b.loft([_wring(ce, 0.30), _wring(ce + Vector3(0, 0, 0.02), 0.37), _wring(ce + Vector3(0, 0, 0.17), 0.37), _wring(ce + Vector3(0, 0, 0.20), 0.33), _wring(ce + Vector3(0, 0, 0.205), 0.05)])
	if s.has("police"): _police()
	elif s.id == "escolar":
		for sg: float in [-1.0, 1.0]: _side_decal(sg, 35, -0.4, 1.6, s.belt - 0.22, Color(0.05, 0.05, 0.05, 0.7))
	elif s.id == "sorvete":
		for sg: float in [-1.0, 1.0]: _van_decal(sg, 36, Color(0.95, 0.25, 0.45, 0.7))
	elif s.id == "entrega":
		for sg: float in [-1.0, 1.0]: _van_decal(sg, 38, Color(0.98, 0.55, 0.05, 0.7))

func _wring(ce: Vector3, rad: float) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in 18: o.append(ce + Vector3(cos(TAU * i / 18.0) * rad, sin(TAU * i / 18.0) * rad, 0))
	return o

## palavra do atlas de letreiros; COLOR.a: 0.2 sobre luz, 0.4 sobre a pintura, 0.7 sobre fundo branco
func decal(ce: Vector3, u: Vector3, v: Vector3, cell: int, c: Color) -> void:
	reg(21, c)
	var n := u.cross(v).normalized()
	var i := b.v.size()
	b.quad(ce - u - v, ce + u - v, ce + u + v, ce - u + v, n)
	var o := Vector2(cell % 4, cell / 4)
	for k in 4: b.uv[i + k] = (o + Vector2(1 if k in [1, 2] else 0, 0 if k > 1 else 1)) / Vector2(4, 16)

func _side_decal(sg: float, cell: int, z0: float, z1: float, y: float, c: Color) -> void:
	reg(21, c)
	var hg := (z1 - z0) * 0.125
	var o := Vector2(cell % 4, cell / 4)
	var n := 8
	var i0 := b.v.size()
	var g := []
	for j in 3:
		var row := PackedVector3Array()
		for i in n + 1:
			var p := side(lerpf(z0, z1, float(i) / n), y + (j - 1) * hg, 0.009)
			row.append(Vector3(p.x * sg, p.y, p.z))
		g.append(row)
	patch(g, Vector3(sg, 0, 0))
	for j in 3:
		for i in n + 1: b.uv[i0 + j * (n + 1) + i] = (o + Vector2(float(i) / n if sg < 0.0 else 1.0 - float(i) / n, 1.0 - j * 0.5)) / Vector2(4, 16)

func _side_decal_flat(sg: float, x: float, cell: int, z0: float, z1: float, y: float) -> void:
	decal(Vector3(sg * x, y, (z0 + z1) * 0.5), Vector3(0, 0, -sg) * (z1 - z0) * 0.5, Vector3(0, (z1 - z0) * 0.125, 0), cell, Color(0.06, 0.08, 0.20, 0.7) if s.fam != "bus" else Color(0.96, 0.96, 0.96, 0.4))

func _van_decal(sg: float, cell: int, c: Color) -> void:
	var z0 := zb + 0.25
	var z1: float = s.c2 - 0.15
	var t := 0.45
	var p := cab(t, (z0 + z1) * 0.5, sg, 0.010)
	var v := (cab(0.6, 0.0, sg) - cab(0.3, 0.0, sg)).normalized()
	decal(p, Vector3(0, 0, -sg) * (z1 - z0) * 0.46, v * (z1 - z0) * 0.115, cell, c)

func _bed() -> void:
	var a: float = s.c3 + 0.06
	var c := h - 0.12
	reg(17)
	b.box(Vector3(0, s.tail + 0.048, (a + c) * 0.5), Vector3(w * 1.50, 0.012, c - a))
	reg(2)
	for i in 9: b.box(Vector3(lerpf(-0.88, 0.88, i / 8.0) * w * 0.78, s.tail + 0.062, (a + c) * 0.5), Vector3(0.045, 0.018, c - a - 0.05))
	var hh := 0.30
	for sg: float in [-1.0, 1.0]:
		reg(0)
		var g := []
		for i in 9:
			var z := lerpf(a - 0.04, h - 0.05, i / 8.0)
			var x := _ww(z)
			var y := top(z)
			g.append(PackedVector3Array([Vector3((x * 0.984) * sg, y - 0.12, z), Vector3(x * 0.988 * sg, y + 0.06, z), Vector3(x * 0.980 * sg, y + hh - 0.03, z), Vector3(x * 0.955 * sg, y + hh, z), Vector3(x * 0.84 * sg, y + hh, z), Vector3(x * 0.82 * sg, y + hh - 0.02, z), Vector3(x * 0.82 * sg, y + 0.02, z)]))
		patch(g)
		reg(2); b.tube(Vector3(w * 0.88 * sg, top(a) + hh + 0.008, a), Vector3(_ww(h - 0.1) * 0.88 * sg, top(h - 0.1) + hh + 0.008, h - 0.1), 0.022, 0.022, 6)
	reg(0); b.box(Vector3(0, s.tail + hh * 0.5 - 0.07, h - 0.085), Vector3(_ww(h - 0.08) * 1.86, hh + 0.10, 0.07))
	reg(17); b.box(Vector3(0, s.tail + hh * 0.55, h - 0.048), Vector3(0.22, 0.06, 0.008))
	if s.id == "raptor":
		reg(2)
		for sg: float in [-1.0, 1.0]: b.tube(Vector3(sg * w * 0.74, s.tail + 0.05, a + 0.10), Vector3(sg * wr, yr + 0.05, s.c2 + 0.14), 0.040, 0.040, 8, false)
		b.tube(Vector3(-wr, yr + 0.05, s.c2 + 0.14), Vector3(wr, yr + 0.05, s.c2 + 0.14), 0.040, 0.040, 8)
		for i in 4: lens(Vector3(lerpf(-0.45, 0.45, i / 3.0), yr + 0.13, s.c2 + 0.10), 0.07, Vector3.FORWARD)

func _police() -> void:
	for sg: float in [-1.0, 1.0]:
		_side_decal(sg, 32, zd0 + 0.08, zd0 + 1.35, s.belt - 0.30, Color(0.04, 0.07, 0.22, 0.7))
	reg(2)
	b.loft([MB.ring(Vector3(0, yr + 0.045, 0.2), 0.62, 0.15, 16), MB.ring(Vector3(0, yr + 0.095, 0.2), 0.62, 0.15, 16)])
	for sg: float in [-1.0, 1.0]:
		reg(9 if sg < 0.0 else 10)
		b.loft([MB.ring(Vector3(0.33 * sg, yr + 0.095, 0.2), 0.27, 0.135, 12), MB.ring(Vector3(0.33 * sg, yr + 0.175, 0.2), 0.26, 0.120, 12), MB.ring(Vector3(0.33 * sg, yr + 0.195, 0.2), 0.20, 0.070, 12)])
	reg(2) # quebra-mato
	var n: float = s.nose
	for x: float in [-0.34, 0.34]: b.tube(fp(true, x, y0 + 0.08, 0.02), fp(true, x, n - 0.02, 0.10), 0.026, 0.026, 7)
	for y: float in [y0 + 0.14, n - 0.06]: b.tube(fp(true, -0.40, y, 0.09), fp(true, 0.40, y, 0.09), 0.024, 0.024, 7)
