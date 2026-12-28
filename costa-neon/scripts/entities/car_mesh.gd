class_name CarMesh
## Gera a malha única de cada veículo (carroceria, vidros, luzes e rodas) com regiões para car.gdshader.

static var SPECS: Dictionary = Catalog.build()

static var cache := {}
static var beam_mesh: ArrayMesh

static func get_mesh(kind: String) -> ArrayMesh:
	if not cache.has(kind):
		var s: Dictionary = SPECS[kind]
		if s.has("air"): cache[kind] = _heli(s) if s.has("heli") else _plane(s)
		elif s.has("boat"): cache[kind] = _jet(s) if "jet" in s.fl else _boat(s)
		elif s.has("moto"): cache[kind] = _moto(s)
		elif s.has("big"): cache[kind] = _truck(s)
		else: cache[kind] = _car(s, s.geo)
	return cache[kind]

static var hd_cache := {}
static var hd_job := {}      ## tipo -> [tarefa, CarHD]

## malha detalhada; null enquanto a thread trabalha. Barcos e aeronaves usam a malha única.
static func hd(kind: String) -> ArrayMesh:
	if hd_cache.has(kind): return hd_cache[kind]
	var s: Dictionary = SPECS[kind]
	if s.has("air") or s.has("boat"): return null
	if not hd_job.has(kind):
		if hd_job.size() < 2:
			var c := CarHD.new()
			hd_job[kind] = [WorkerThreadPool.add_task(c.build.bind(s)), c]
		return null
	if WorkerThreadPool.is_task_completed(hd_job[kind][0]): _hd_done(kind)
	return hd_cache.get(kind)

static func hd_now(kind: String) -> ArrayMesh: ## vitrine da loja: espera ficar pronta
	if SPECS[kind].has("air") or SPECS[kind].has("boat"): return get_mesh(kind)
	if not hd_cache.has(kind):
		if not hd_job.has(kind):
			var c := CarHD.new()
			hd_job[kind] = [WorkerThreadPool.add_task(c.build.bind(SPECS[kind])), c]
		_hd_done(kind)
	return hd_cache[kind]

static func _hd_done(kind: String) -> void:
	WorkerThreadPool.wait_for_task_completion(hd_job[kind][0])
	hd_cache[kind] = (hd_job[kind][1] as CarHD).commit()
	hd_job.erase(kind)

static func hd_finish() -> void: ## saída do jogo
	for k: String in hd_job.keys(): WorkerThreadPool.wait_for_task_completion(hd_job[k][0])
	hd_job.clear()

static func _top(s: Dictionary, z: float) -> float:
	var h: float = s.l * 0.5
	var y: float
	if z < s.c0: y = lerpf(s.nose, s.hood, smoothstep(-h, s.c0, z) ** 0.55)
	elif z < s.c3: y = lerpf(s.hood, s.belt, smoothstep(s.c0, s.c1, z))
	else: y = lerpf(s.belt, s.tail, smoothstep(s.c3, minf(s.c3 + 0.4, h), z)) - 0.10 * smoothstep(h - 0.25, h, z)
	return y

static func _car(s: Dictionary, kind: String) -> ArrayMesh:
	var b := MB.new()
	var h: float = s.l * 0.5
	var w: float = s.w * 0.5
	var r: float = s.r
	var ar := r + 0.075
	# estações: densas nos arcos das rodas
	var zs: Array[float] = []
	var z := -h
	while z < h - 0.01:
		zs.append(z)
		var near := minf(absf(z - s.zf), absf(z - s.zr))
		z += 0.09 if near < ar + 0.12 else 0.24
	zs.append(h)
	for c: float in [s.zf, s.zr]:
		for e: float in [-ar, ar]: zs.append(c + e)
	zs.sort()
	var rs := []
	for zz in zs:
		var en := maxf(smoothstep(-h + 0.55, -h, zz), smoothstep(h - 0.4, h, zz) * 0.7)
		var ww := w * (1.0 - 0.16 * en * en)
		var top := _top(s, zz)
		var yb := 0.24 + en * 0.06
		for c: float in [s.zf, s.zr]:
			var d := absf(zz - c)
			if d < ar - 0.001: yb = maxf(yb, r + sqrt(ar * ar - d * d))
		yb = minf(yb, top - 0.10)
		var flare := 0.0
		for c: float in [s.zf, s.zr]: flare = maxf(flare, 1.0 - smoothstep(ar * 0.6, ar * 1.7, absf(zz - c)))
		var sh := top - 0.05 + flare * 0.02
		var pts := PackedVector3Array()
		var prof := [[0.965 + flare * 0.03, yb], [1.0 + flare * 0.02, lerpf(yb, sh, 0.30)], [0.992 + flare * 0.02, lerpf(yb, sh, 0.72)], [0.955 + flare * 0.015, sh], [0.84, top + 0.005], [0.45, top + 0.03]]
		for p: Array in prof: pts.append(Vector3(-ww * p[0], p[1], zz))
		pts.append(Vector3(0, top + 0.04, zz))
		for i in range(prof.size() - 1, -1, -1): pts.append(Vector3(ww * prof[i][0], prof[i][1], zz))
		rs.append(pts)
	b.col = Color.WHITE
	b.u2 = Vector2(0, 0)
	b.loft(rs, false, false)
	# tampas de frente e traseira
	for e: int in [0, rs.size() - 1]:
		var pts: PackedVector3Array = rs[e]
		var nn := Vector3(0, 0, -1 if e == 0 else 1)
		var base := b.v.size()
		for p in pts: b.vert(p, nn)
		for i in range(1, pts.size() - 1): b.tri_i(base, base + i, base + i + 1)
	b.u2 = Vector2(2, 0) # assoalho e saias
	b.box(Vector3(0, 0.36, 0), Vector3((w - 0.32) * 2, 0.32, s.l - 0.3))
	for sg: float in [-1.0, 1.0]: b.box(Vector3(sg * (w - 0.10), 0.25, (s.zf + s.zr) * 0.5), Vector3(0.18, 0.10, s.zr - s.zf - ar * 2.0))
	b.box(Vector3(0, 0.34, -h + 0.02), Vector3(w * 1.5, 0.16, 0.14))
	b.box(Vector3(0, 0.36, h - 0.02), Vector3(w * 1.5, 0.18, 0.14))
	b.box(Vector3(0, s.nose - 0.17, -h - 0.004), Vector3(w * (1.05 if kind != "sport" else 0.7), 0.13, 0.03)) # grade
	b.u2 = Vector2(3, 0)
	b.box(Vector3(0, 0.50, h + 0.012), Vector3(0.42, 0.12, 0.02)) # placa
	if "stripes" in s.fl:
		b.u2 = Vector2(11, 0) # faixas de corrida
		for x: float in [-0.24, 0.24]:
			for q in 7:
				var z0 := lerpf(-h + 0.05, s.c0 + 0.1, q / 7.0); var z1 := lerpf(-h + 0.05, s.c0 + 0.1, (q + 1) / 7.0)
				b.quad(Vector3(x - 0.13, _top(s, z0) + 0.045, z0), Vector3(x + 0.13, _top(s, z0) + 0.045, z0), Vector3(x + 0.13, _top(s, z1) + 0.045, z1), Vector3(x - 0.13, _top(s, z1) + 0.045, z1), Vector3.UP)
	if "scoop" in s.fl:
		b.u2 = Vector2(2, 0); b.box(Vector3(0, s.hood + 0.07, s.zf + 0.25), Vector3(0.55, 0.10, 0.7))
	if "spoiler" in s.fl:
		b.u2 = Vector2(0, 0)
		var sy: float = s.tail + (0.20 if kind != "hatch" and kind != "suv" else s.roof - s.tail + 0.03)
		b.box(Vector3(0, sy, h - 0.22), Vector3(w * 1.62, 0.045, 0.30))
		if kind != "hatch" and kind != "suv":
			b.u2 = Vector2(2, 0)
			for sg: float in [-1.0, 1.0]: b.box(Vector3(sg * w * 0.6, s.tail + 0.08, h - 0.22), Vector3(0.04, 0.24, 0.16))
	# faróis e lanternas
	for sg: float in [-1.0, 1.0]:
		b.u2 = Vector2(4, 0)
		b.ball(Vector3(sg * w * 0.66, s.nose - 0.07, -h + 0.05), Vector3(0.20, 0.065 if kind == "sport" else 0.085, 0.09), 8, 4)
		b.u2 = Vector2(5, 0)
		b.box(Vector3(sg * w * 0.60, s.tail - 0.20, h - 0.015), Vector3(w * 0.52, 0.10, 0.07))
		b.u2 = Vector2(2, 0) # retrovisor
		b.box(Vector3(sg * (w + 0.07), s.belt + 0.09, s.c0 + 0.32), Vector3(0.18, 0.12, 0.09))
		b.u2 = Vector2(3, 0); b.box(Vector3(sg * (w - 0.3), 0.27, h + 0.02), Vector3(0.12, 0.08, 0.14)) # escapamento
	# cabine
	var wb := w * 0.85
	var wr := w * (0.66 if s.roof < 1.6 else 0.78)
	var yb2: float = s.belt + 0.01
	var y2: float = s.roof
	var A := [Vector3(wb, yb2, s.c0), Vector3(wr, y2 - 0.03, s.c1), Vector3(wr, y2 - 0.03, s.c2), Vector3(wb, yb2, s.c3)]
	var m := func(p: Vector3) -> Vector3: return Vector3(-p.x, p.y, p.z)
	if s.open:
		b.u2 = Vector2(1, 0)
		b.quad(A[0], m.call(A[0]), m.call(A[1]), A[1], Vector3(0, 0.6, -0.8))
		b.quad(A[0] + Vector3(0, 0, 0.02), m.call(A[0]) + Vector3(0, 0, 0.02), m.call(A[1]) + Vector3(0, 0, 0.02), A[1] + Vector3(0, 0, 0.02), Vector3(0, -0.6, 0.8))
		b.u2 = Vector2(3, 0)
		for q: Array in [[A[0], A[1]], [m.call(A[0]), m.call(A[1])], [A[1], m.call(A[1])]]: b.tube(q[0], q[1], 0.03, 0.03, 5)
		b.u2 = Vector2(2, 0) # cockpit escuro
		b.box(Vector3(0, s.belt - 0.02, (s.c0 + s.c3) * 0.5 + 0.1), Vector3(wb * 1.75, 0.14, s.c3 - s.c0 - 0.15))
		b.u2 = Vector2(8, 0); b.col = Color(0.50, 0.16, 0.10)
		for x: float in [-0.38, 0.38]:
			b.box(Vector3(x, s.belt + 0.20, s.c1 + 0.72), Vector3(0.50, 0.46, 0.14)); b.box(Vector3(x, s.belt + 0.46, s.c1 + 0.74), Vector3(0.26, 0.14, 0.10))
		b.box(Vector3(0, s.belt + 0.06, s.c1 - 0.10), Vector3(wb * 1.7, 0.16, 0.22))
		b.col = Color(0.05, 0.05, 0.05); b.tube(Vector3(-0.38, s.belt + 0.15, s.c1 + 0.08), Vector3(-0.38, s.belt + 0.17, s.c1 + 0.115), 0.19, 0.19, 10)
		if "open4" in s.fl: # santantônio
			b.u2 = Vector2(2, 0)
			for zz: float in [s.c2 * 0.55, s.c2]:
				b.tube(Vector3(-wr, s.belt, zz), Vector3(-wr, y2, zz), 0.045, 0.045, 6); b.tube(Vector3(wr, s.belt, zz), Vector3(wr, y2, zz), 0.045, 0.045, 6)
				b.tube(Vector3(-wr, y2, zz), Vector3(wr, y2, zz), 0.045, 0.045, 6)
			for sg: float in [-1.0, 1.0]: b.tube(Vector3(sg * wr, y2, s.c1), Vector3(sg * wr, y2, s.c2), 0.045, 0.045, 6)
	else:
		b.col = Color.WHITE
		b.u2 = Vector2(1, 0)
		b.quad(A[0], m.call(A[0]), m.call(A[1]), A[1], Vector3(0, 0.6, -0.8))
		b.quad(A[3], m.call(A[3]), m.call(A[2]), A[2], Vector3(0, 0.5, 0.8))
		var van := kind == "van"
		for sg: float in [-1.0, 1.0]:
			var q := []
			for p: Vector3 in A: q.append(Vector3(p.x * sg, p.y, p.z))
			b.u2 = Vector2(0 if van else 1, 0)
			b.quad(q[0], q[3], q[2], q[1], Vector3(sg, 0.35, 0))
			if van:
				b.u2 = Vector2(1, 0)
				var o := Vector3(sg * 0.015, 0, 0)
				b.quad(q[0].lerp(q[1], 0.1) + o + Vector3(0, 0, 0.2), q[0].lerp(q[1], 0.1) + o + Vector3(0, 0, 1.25), q[1] + o + Vector3(0, -0.15, 0.75), q[1] + o + Vector3(0, -0.15, 0.1), Vector3(sg, 0.35, 0))
			b.u2 = Vector2(0, 0) # colunas
			b.tube(q[0], q[1], 0.04, 0.035, 5); b.tube(q[3], q[2], 0.05 if kind != "coupe" else 0.09, 0.04, 5)
			var mid := lerpf(s.c1, s.c2, 0.42)
			b.u2 = Vector2(2, 0)
			if not van: b.tube(Vector3(wb * sg * 1.0, yb2, mid + 0.05), Vector3(wr * sg, y2 - 0.03, mid), 0.035, 0.03, 4)
			if s.roof > 1.7 and not van: b.tube(Vector3(wb * sg, yb2, s.c2 - 0.55), Vector3(wr * sg, y2 - 0.03, s.c2 - 0.6), 0.05, 0.04, 4)
		b.u2 = Vector2(0, 0) # teto
		var rr := []
		for q in 7:
			var t := q / 6.0
			var zz := lerpf(s.c1 - 0.05, s.c2 + 0.05, t)
			var cr := 0.05 * sin(t * PI)
			rr.append(PackedVector3Array([Vector3(-wr - 0.02, y2 - 0.05, zz), Vector3(-wr * 0.92, y2 + cr * 0.6, zz), Vector3(0, y2 + 0.02 + cr, zz), Vector3(wr * 0.92, y2 + cr * 0.6, zz), Vector3(wr + 0.02, y2 - 0.05, zz)]))
		b.loft(rr, false, false)
		if "rack" in s.fl:
			b.u2 = Vector2(2, 0)
			for sg: float in [-1.0, 1.0]: b.box(Vector3(sg * wr * 0.85, y2 + 0.10, (s.c1 + s.c2) * 0.5), Vector3(0.05, 0.05, (s.c2 - s.c1) * 0.85))
			if s.id == "surfista":
				b.u2 = Vector2(5, 0); b.ball(Vector3(0.2, y2 + 0.17, 0.6), Vector3(0.28, 0.035, 1.25), 10, 5)
		if "taxi" in s.fl:
			b.u2 = Vector2(4, 0); b.box(Vector3(0, y2 + 0.12, 0.1), Vector3(0.62, 0.17, 0.2))
		if kind == "pickup":
			b.u2 = Vector2(2, 0) # caçamba
			b.box(Vector3(0, s.tail + 0.045, (s.c3 + h) * 0.5 - 0.02), Vector3(w * 1.55, 0.03, h - s.c3 - 0.25))
			b.u2 = Vector2(0, 0)
			for sg: float in [-1.0, 1.0]: b.box(Vector3(sg * w * 0.90, s.tail + 0.13, (s.c3 + h) * 0.5), Vector3(0.12, 0.26, h - s.c3 - 0.1))
			b.box(Vector3(0, s.tail + 0.13, h - 0.08), Vector3(w * 1.8, 0.26, 0.10))
		if "spare" in s.fl:
			b.u2 = Vector2(2, 0); b.tube(Vector3(0, 0.98, h + 0.02), Vector3(0, 0.98, h + 0.24), 0.36, 0.36, 12) # estepe
		if s.has("police"):
			b.u2 = Vector2(2, 0); b.box(Vector3(0, y2 + 0.08, 0.2), Vector3(1.15, 0.06, 0.26))
			b.u2 = Vector2(9, 0); b.box(Vector3(-0.32, y2 + 0.15, 0.2), Vector3(0.48, 0.11, 0.24))
			b.u2 = Vector2(10, 0); b.box(Vector3(0.32, y2 + 0.15, 0.2), Vector3(0.48, 0.11, 0.24))
	_wheels(b, s, w)
	CarHD.tint(b, s)
	return b.commit(Mats.m.car)

static func _wheels(b: MB, s: Dictionary, w: float) -> void:
	var r: float = s.r
	var k := 14
	var ax: Array = [s.zf, s.zr]
	if s.has("fl") and "axle" in s.fl: ax.append(s.zr - r * 2.25)
	for zz: float in ax:
		for sg: float in [-1.0, 1.0]:
			var x := sg * (w - 0.13)
			b.u = Vector2(zz, r)
			b.col = Color(1, 1, 1, absf(x) * 0.5)
			var fr := 1.0 if zz < 0.0 else 0.0
			b.u2 = Vector2(6, fr)
			var rs := []
			for q: Array in [[-0.12, r * 0.60], [-0.12, r * 0.95], [-0.08, r], [0.08, r], [0.12, r * 0.95], [0.12, r * 0.68], [0.05, r * 0.62]]:
				var pr := PackedVector3Array()
				for i in k:
					var a := TAU * i / k
					pr.append(Vector3(x + sg * q[0], r + sin(a) * q[1], zz + cos(a) * q[1]))
				rs.append(pr)
			b.loft(rs)
			b.u2 = Vector2(7, fr)
			var xo := x + sg * 0.095
			for i in 5: # raios
				var a := TAU * i / 5.0
				var d := Vector3(0, sin(a), cos(a)); var t := Vector3(0, cos(a), -sin(a))
				var c := Vector3(xo, r, zz)
				b.quad(c - t * 0.035, c + t * 0.035, c + d * r * 0.66 + t * 0.055 - Vector3(sg * 0.02, 0, 0), c + d * r * 0.66 - t * 0.055 - Vector3(sg * 0.02, 0, 0), Vector3(sg, 0, 0))
			for i in k: # aro externo
				var a0 := TAU * i / k; var a1 := TAU * (i + 1) / k
				var d0 := Vector3(0, sin(a0), cos(a0)); var d1 := Vector3(0, sin(a1), cos(a1))
				var c := Vector3(xo + sg * 0.015, r, zz)
				b.quad(c + d0 * r * 0.60, c + d1 * r * 0.60, c + d1 * r * 0.69, c + d0 * r * 0.69, Vector3(sg, 0, 0))
	b.u = Vector2.ZERO

## caminhões e ônibus: cabine + implemento, reaproveitando rodas e luzes
static func _truck(s: Dictionary) -> ArrayMesh:
	var b := MB.new()
	var h: float = s.l * 0.5
	var w: float = s.w * 0.5
	var H: float = s.roof
	var fl: PackedStringArray = s.fl
	var bus: bool = s.fam == "bus"
	b.u2 = Vector2(2, 0) # chassi
	b.box(Vector3(0, 0.62, 0), Vector3(w * 1.1, 0.30, s.l - 0.2))
	b.box(Vector3(0, 0.50, -h + 0.06), Vector3(w * 1.96, 0.34, 0.24)); b.box(Vector3(0, 0.55, h - 0.06), Vector3(w * 1.8, 0.16, 0.14))
	var cl: float = s.l if bus else (2.7 if "tractor" in fl else 2.1)
	var ch := H if bus else minf(H, 2.75)
	# casco arredondado da cabine/ônibus
	var rs := []
	for q: Array in [[0.0, 0.90, 0.86], [0.10, 0.97, 0.97], [0.35, 1.0, 1.0], [cl - 0.12, 1.0, 1.0], [cl, 0.97, 0.97]]:
		var ww: float = w * q[1]
		var z: float = -h + q[0]
		var t: float = 0.75 + (ch - 0.75) * q[2]
		rs.append(PackedVector3Array([Vector3(-ww, 0.62, z), Vector3(-ww, 1.4, z), Vector3(-ww * 0.985, t - 0.22, z), Vector3(-ww * 0.88, t, z), Vector3(0, t + 0.05, z), Vector3(ww * 0.88, t, z), Vector3(ww * 0.985, t - 0.22, z), Vector3(ww, 1.4, z), Vector3(ww, 0.62, z)]))
	b.u2 = Vector2(0, 0); b.loft(rs, true, true)
	b.u2 = Vector2(1, 0) # vidros
	var gy0 := 1.45 if not bus else 1.25
	var gy1 := ch - 0.32
	b.quad(Vector3(-w * 0.86, gy0, -h - 0.035), Vector3(w * 0.86, gy0, -h - 0.035), Vector3(w * 0.84, gy1, -h - 0.02), Vector3(-w * 0.84, gy1, -h - 0.02), Vector3(0, 0.1, -1))
	for sg: float in [-1.0, 1.0]:
		var n := int(maxf(floorf((cl - 1.0) / 1.45), 1.0)) if bus else 1
		for i in n:
			var z0 := -h + 0.55 + i * 1.45
			var z1 := z0 + (1.3 if bus else 1.0)
			b.quad(Vector3(sg * (w + 0.012), gy0 + 0.05, z0), Vector3(sg * (w + 0.012), gy0 + 0.05, z1), Vector3(sg * (w + 0.004), gy1 - 0.02, z1), Vector3(sg * (w + 0.004), gy1 - 0.02, z0 + (0.12 if i == 0 else 0.0)), Vector3(sg, 0, 0))
	if bus:
		b.u2 = Vector2(11, 0)
		for sg: float in [-1.0, 1.0]: b.box(Vector3(sg * w, 1.02, 0), Vector3(0.03, 0.22, s.l * 0.94))
		b.u2 = Vector2(4, 0); b.box(Vector3(0, ch - 0.16, -h - 0.02), Vector3(w * 1.1, 0.18, 0.04))
	else:
		var z0 := -h + cl + 0.12
		var ln := h - z0
		var zc := (z0 + h) * 0.5
		if "box" in fl:
			b.u2 = Vector2(11 if not ("siren" in fl) else 0, 0); b.box(Vector3(0, 0.85 + (H - 0.85) * 0.5, zc), Vector3(w * 2.0, H - 0.85, ln))
			b.u2 = Vector2(2, 0); b.box(Vector3(0, 0.82, zc), Vector3(w * 2.03, 0.12, ln)); b.box(Vector3(0, 1.9, h + 0.005), Vector3(0.05, H - 1.2, 0.03))
			if "siren" in fl:
				b.u2 = Vector2(3, 0); b.box(Vector3(0, H + 0.08, zc), Vector3(0.7, 0.10, ln * 0.95))
				for sg: float in [-1.0, 1.0]: b.box(Vector3(sg * (w + 0.01), 1.55, zc), Vector3(0.03, 0.9, ln * 0.7))
		elif "tank" in fl:
			b.u2 = Vector2(3, 0); b.tube(Vector3(0, 1.85, z0 + 0.1), Vector3(0, 1.85, h - 0.1), 1.05, 1.05, 16)
			b.u2 = Vector2(11, 0); b.tube(Vector3(0, 1.85, zc - 0.25), Vector3(0, 1.85, zc + 0.25), 1.07, 1.07, 16)
		elif "dump" in fl:
			b.u2 = Vector2(11, 0)
			for sg: float in [-1.0, 1.0]: b.box(Vector3(sg * (w - 0.06), 1.65, zc), Vector3(0.12, 1.3, ln))
			b.box(Vector3(0, 1.75, z0 + 0.06), Vector3(w * 2, 1.7, 0.12)); b.box(Vector3(0, 1.55, h - 0.06), Vector3(w * 2, 1.1, 0.12))
			b.u2 = Vector2(8, 0); b.col = Color(0.35, 0.25, 0.16); b.ball(Vector3(0, 1.55, zc), Vector3(w * 0.9, 0.75, ln * 0.46), 10, 6); b.col = Color.WHITE
		elif "flat" in fl:
			b.u2 = Vector2(3, 0); b.box(Vector3(0, 1.02, zc), Vector3(w * 2, 0.14, ln)); b.u2 = Vector2(2, 0); b.box(Vector3(0, 1.4, z0 + 0.1), Vector3(w * 1.9, 0.8, 0.1))
		else:
			b.u2 = Vector2(2, 0); b.tube(Vector3(0, 0.80, h - 1.5), Vector3(0, 0.92, h - 1.5), 0.55, 0.55, 12)
			b.u2 = Vector2(3, 0)
			for sg: float in [-1.0, 1.0]: b.tube(Vector3(sg * (w - 0.2), 0.8, z0 + 0.05), Vector3(sg * (w - 0.2), 3.3, z0 + 0.05), 0.09, 0.09, 8); b.tube(Vector3(sg * (w - 0.25), 0.62, z0 + 0.4), Vector3(sg * (w - 0.25), 0.62, z0 + 1.6), 0.32, 0.32, 10)
	if "siren" in fl:
		b.u2 = Vector2(9, 0); b.box(Vector3(-0.5, ch + 0.13, -h + 0.7), Vector3(0.8, 0.16, 0.3)); b.u2 = Vector2(10, 0); b.box(Vector3(0.5, ch + 0.13, -h + 0.7), Vector3(0.8, 0.16, 0.3))
	b.u2 = Vector2(2, 0); b.box(Vector3(0, 1.02, -h - 0.03), Vector3(w * 1.2, 0.36, 0.04))
	for sg: float in [-1.0, 1.0]:
		b.u2 = Vector2(4, 0); b.box(Vector3(sg * w * 0.76, 0.86, -h - 0.02), Vector3(0.34, 0.20, 0.06))
		b.u2 = Vector2(5, 0); b.box(Vector3(sg * w * 0.82, 0.82, h + 0.01), Vector3(0.20, 0.26, 0.05))
		b.u2 = Vector2(2, 0); b.box(Vector3(sg * (w + 0.14), 1.95, -h + 0.25), Vector3(0.10, 0.42, 0.20))
	_wheels(b, s, w)
	return b.commit(Mats.m.car)

static func _moto(s: Dictionary) -> ArrayMesh:
	var b := MB.new()
	var h: float = s.l * 0.5
	var r: float = s.r
	var fl: PackedStringArray = s.fl
	b.col = Color.WHITE
	for zz: float in [s.zf, s.zr]:
		b.u = Vector2(zz, r)
		b.col = Color(1, 1, 1, 0.0)
		var fr := 1.0 if zz < 0.0 else 0.0
		b.u2 = Vector2(6, fr)
		var tw := 0.055 if zz < 0.0 else 0.085
		var rs := []
		for q: Array in [[-tw, r * 0.72], [-tw, r * 0.92], [0.0, r], [tw, r * 0.92], [tw, r * 0.72]]:
			var pr := PackedVector3Array()
			for i in 16:
				var a := TAU * i / 16
				pr.append(Vector3(q[0], r + sin(a) * q[1], zz + cos(a) * q[1]))
			rs.append(pr)
		b.loft(rs, true, false)
		b.u2 = Vector2(7, fr)
		for i in 6:
			var a := TAU * i / 6.0
			var d := Vector3(0, sin(a), cos(a))
			b.tube(Vector3(0, r, zz) + d * 0.04, Vector3(0, r, zz) + d * r * 0.76, 0.022, 0.018, 4, false)
		b.tube(Vector3(-0.07, r, zz), Vector3(0.07, r, zz), 0.05, 0.05, 6)
	b.u = Vector2.ZERO
	b.col = Color.WHITE
	var ch: bool = "chopper" in fl
	var bar := Vector3(0, 1.02 if not ch else 1.16, s.zf + (0.26 if not ch else 0.62))
	b.u2 = Vector2(3, 0) # garfo e guidão
	for x: float in [-0.085, 0.085]: b.tube(Vector3(x, r, s.zf), Vector3(x, bar.y - 0.06, bar.z), 0.026, 0.026, 6)
	b.tube(bar + Vector3(-0.34, 0.03, 0.10), bar + Vector3(0.34, 0.03, 0.10), 0.016, 0.016, 5)
	b.u2 = Vector2(2, 0)
	for x: float in [-0.30, 0.30]: b.tube(bar + Vector3(x - 0.05, 0.03, 0.10), bar + Vector3(x + 0.05, 0.03, 0.10), 0.024, 0.024, 6)
	if "scooter" in fl:
		b.u2 = Vector2(0, 0)
		b.box(Vector3(0, 0.62, s.zf + 0.30), Vector3(0.42, 0.62, 0.07)); b.box(Vector3(0, 0.32, -0.05), Vector3(0.36, 0.08, 0.7))
		b.ball(Vector3(0, 0.55, s.zr - 0.08), Vector3(0.21, 0.24, 0.42), 10, 6)
	else:
		b.u2 = Vector2(3, 0) # motor, quadro, escape
		b.box(Vector3(0, 0.44, 0.0), Vector3(0.26, 0.34, 0.40)); b.tube(Vector3(-0.17, 0.45, 0.0), Vector3(0.17, 0.45, 0.0), 0.13, 0.13, 10)
		b.tube(Vector3(0.15, 0.30, -0.1), Vector3(0.17, 0.40, s.zr + 0.18), 0.045, 0.06, 7)
		b.u2 = Vector2(2, 0)
		b.tube(Vector3(0, 0.40, 0.1), Vector3(0, r, s.zr), 0.06, 0.05, 5); b.tube(bar - Vector3(0, 0.16, 0), Vector3(0, 0.60, 0.25), 0.05, 0.05, 5)
		b.u2 = Vector2(0, 0) # tanque
		b.ball(Vector3(0, 0.84, -0.14), Vector3(0.17, 0.15, 0.32), 10, 6)
	var sy := 0.80 if not ch else 0.66
	b.u2 = Vector2(2, 0) # banco
	b.box(Vector3(0, sy, 0.36), Vector3(0.27, 0.08, 0.52))
	b.u2 = Vector2(0, 0) # rabeta e para-lamas
	b.ball(Vector3(0, sy + 0.02, 0.36 + 0.36), Vector3(0.12, 0.08, 0.24), 8, 5)
	b.box(Vector3(0, r * 2.06, s.zf + 0.02), Vector3(0.12, 0.03, 0.42 if not "dirt" in fl else 0.62))
	if "fairing" in fl:
		var rs := []
		for q: Array in [[-0.80, 0.04, 0.74, 0.05], [-0.62, 0.15, 0.78, 0.17], [-0.38, 0.22, 0.72, 0.28], [-0.10, 0.20, 0.60, 0.26], [0.12, 0.15, 0.52, 0.20]]:
			var pr := PackedVector3Array()
			for i in 10:
				var a := TAU * i / 10
				pr.append(Vector3(cos(a) * q[1], q[2] + sin(a) * q[3], q[0]))
			rs.append(pr)
		b.loft(rs)
		b.u2 = Vector2(1, 0)
		b.quad(Vector3(-0.13, 0.95, -0.62), Vector3(0.13, 0.95, -0.62), Vector3(0.10, 1.20, -0.40), Vector3(-0.10, 1.20, -0.40), Vector3(0, 0.6, -0.8)); b.quad(Vector3(-0.13, 0.95, -0.61), Vector3(0.13, 0.95, -0.61), Vector3(0.10, 1.20, -0.39), Vector3(-0.10, 1.20, -0.39), Vector3(0, -0.6, 0.8))
	if "box" in fl: b.u2 = Vector2(5, 0); b.box(Vector3(0, 1.08, 0.80), Vector3(0.46, 0.46, 0.46))
	if "siren" in fl:
		b.u2 = Vector2(9, 0); b.ball(Vector3(-0.16, 1.02, 0.86), Vector3.ONE * 0.07, 6, 4); b.u2 = Vector2(10, 0); b.ball(Vector3(0.16, 1.02, 0.86), Vector3.ONE * 0.07, 6, 4)
	b.u2 = Vector2(4, 0); b.ball(Vector3(0, 0.90 if not ch else 0.98, s.zf + 0.02 if not "fairing" in fl else -0.79), Vector3(0.09, 0.09, 0.07), 8, 5)
	b.u2 = Vector2(5, 0); b.box(Vector3(0, sy + 0.02, 0.36 + 0.60), Vector3(0.16, 0.05, 0.03))
	return b.commit(Mats.m.car)

static func _jet(s: Dictionary) -> ArrayMesh:
	var b := MB.new()
	b.col = Color.WHITE
	var rs := []
	for q: Array in [[-1.6, 0.05, 0.50, 0.12], [-1.25, 0.32, 0.36, 0.28], [-0.6, 0.55, 0.25, 0.40], [0.4, 0.60, 0.20, 0.42], [1.5, 0.55, 0.22, 0.34]]:
		var pr := PackedVector3Array()
		for i in 12:
			var a := TAU * i / 12
			pr.append(Vector3(cos(a) * q[1], q[2] + sin(a) * q[3], q[0]))
		rs.append(pr)
	b.u2 = Vector2(0, 0); b.loft(rs)
	b.u2 = Vector2(2, 0); b.box(Vector3(0, 0.78, 0.55), Vector3(0.36, 0.28, 1.1)); b.tube(Vector3(-0.36, 1.05, -0.35), Vector3(0.36, 1.05, -0.35), 0.025, 0.025, 6)
	b.u2 = Vector2(11, 0); b.box(Vector3(0, 0.86, -0.55), Vector3(0.3, 0.34, 0.36))
	b.u2 = Vector2(4, 0); b.ball(Vector3(0, 0.62, -1.45), Vector3(0.12, 0.05, 0.12), 6, 4)
	return b.commit(Mats.m.car)

static func _boat(s: Dictionary) -> ArrayMesh:
	var b := MB.new()
	var h: float = s.l * 0.5
	var w: float = s.w * 0.5
	var hull := []
	var deck := []
	for q in 15:
		var t := q / 14.0
		var z := lerpf(-h, h, t)
		var ww := w * (1.0 - pow(1.0 - smoothstep(0.0, 0.62, t), 1.8)) + 0.03
		var top := lerpf(1.05, 0.72, smoothstep(0.0, 0.6, t))
		var keel := lerpf(0.55, -0.35, smoothstep(0.0, 0.42, t))
		hull.append(PackedVector3Array([Vector3(-ww, top, z), Vector3(-ww * 0.93, lerpf(keel, top, 0.5), z), Vector3(-ww * 0.72, lerpf(keel, top, 0.18), z), Vector3(0, keel, z), Vector3(ww * 0.72, lerpf(keel, top, 0.18), z), Vector3(ww * 0.93, lerpf(keel, top, 0.5), z), Vector3(ww, top, z)]))
		deck.append(PackedVector3Array([Vector3(-ww, top, z), Vector3(-ww * 0.8, top + 0.05, z), Vector3(0, top + 0.09, z), Vector3(ww * 0.8, top + 0.05, z), Vector3(ww, top, z)]))
	b.col = Color.WHITE
	b.u2 = Vector2(0, 0); b.loft(hull, false, false)
	b.quad(hull[14][0], hull[14][6], hull[14][4], hull[14][2], Vector3.BACK)
	b.tri(hull[14][2], hull[14][4], hull[14][3], Vector3.BACK)
	b.u2 = Vector2(11, 0); b.loft(deck, false, false)
	var kz: float = s.l / 7.2
	var kx: float = s.w / 2.4
	b.xf = Transform3D(Basis.from_scale(Vector3(kx, 1.0, 1.0)), Vector3(0, 0, h - 3.6))
	b.u2 = Vector2(2, 0); b.box(Vector3(0, 0.80, 1.35), Vector3(1.55, 0.10, 2.6))
	b.u2 = Vector2(8, 0); b.col = Color(0.93, 0.90, 0.84)
	for x: float in [-0.45, 0.45]:
		b.box(Vector3(x, 1.05, 1.0), Vector3(0.6, 0.35, 0.6)); b.box(Vector3(x, 1.40, 1.28), Vector3(0.6, 0.6, 0.14))
	b.box(Vector3(0, 1.0, 2.45), Vector3(1.6, 0.35, 0.6))
	b.col = Color(0.25, 0.14, 0.08); b.box(Vector3(0, 1.10, 0.05), Vector3(1.5, 0.45, 0.35))
	b.u2 = Vector2(1, 0) # para-brisa
	var a := Vector3(0.95, 1.05, -0.45); var c := Vector3(0.72, 1.62, 0.05)
	b.quad(a, Vector3(-a.x, a.y, a.z), Vector3(-c.x, c.y, c.z), c, Vector3(0, 0.6, -0.8))
	b.quad(a, Vector3(-a.x, a.y, a.z), Vector3(-c.x, c.y, c.z), c, Vector3(0, -0.6, 0.8))
	b.u2 = Vector2(3, 0); b.tube(c, Vector3(-c.x, c.y, c.z), 0.03, 0.03, 5)
	b.tube(Vector3(-0.5, 1.02, -2.6), Vector3(0.5, 1.02, -2.6), 0.03, 0.03, 5)
	b.u2 = Vector2(2, 0) # motores
	for x: float in [-0.45, 0.45]: b.box(Vector3(x, 0.85, 3.65), Vector3(0.45, 0.75, 0.45)); b.box(Vector3(x, 0.15, 3.70), Vector3(0.12, 0.9, 0.2))
	b.u2 = Vector2(4, 0); b.ball(Vector3(0, 1.02, -3.2), Vector3(0.12, 0.05, 0.12), 6, 4)
	b.u2 = Vector2(5, 0); b.box(Vector3(0, 0.66, 3.6), Vector3(0.9, 0.06, 0.03))
	if "cabin" in s.fl:
		b.xf = Transform3D.IDENTITY
		var ch: float = s.roof - 0.75
		b.u2 = Vector2(11, 0); b.box(Vector3(0, 0.75 + ch * 0.3, -0.2 * kz), Vector3(s.w * 0.72, ch * 0.6, s.l * 0.34))
		b.u2 = Vector2(1, 0); b.box(Vector3(0, 0.75 + ch * 0.38, -0.2 * kz), Vector3(s.w * 0.73, ch * 0.24, s.l * 0.31)); b.box(Vector3(0, 0.75 + ch * 0.38, -0.2 * kz), Vector3(s.w * 0.6, ch * 0.24, s.l * 0.345))
		b.u2 = Vector2(0, 0); b.box(Vector3(0, 0.75 + ch * 0.62, 0), Vector3(s.w * 0.78, 0.10, s.l * 0.42))
		b.u2 = Vector2(3, 0); b.tube(Vector3(0, 0.75 + ch * 0.62, 0), Vector3(0, s.roof + 0.7, 0), 0.05, 0.03, 6)
	return b.commit(Mats.m.car)

## dois cones de farol numa malha só, para -Z
static func beams() -> ArrayMesh: ## dois cones elípticos para -Z; UV.x = lado (ver light_beam.gdshader, kind 1)
	if beam_mesh: return beam_mesh
	var b := MB.new()
	var k := 14
	for sg: float in [-1.0, 1.0]:
		var ce := Vector3(sg * 1.24, -0.5, -11.0)
		for q in k:
			var a0 := TAU * q / k; var a1 := TAU * (q + 1) / k
			var d0 := Vector3(cos(a0), sin(a0) * 0.6, 0); var d1 := Vector3(cos(a1), sin(a1) * 0.6, 0)
			b.u = Vector2(sg, 0)
			var o := Vector3(sg * 0.62, 0, 0)
			var i := b.vert(o + d0 * 0.068, d0); b.vert(o + d1 * 0.068, d1)
			b.vert(ce + d1 * 1.7, d1); b.vert(ce + d0 * 1.7, d0)
			b.tri_i(i, i + 1, i + 2); b.tri_i(i, i + 2, i + 3)
			b.tri(ce, ce + d0 * 1.7, ce + d1 * 1.7, Vector3.FORWARD)
	beam_mesh = b.commit(Mats.m.beam_car)
	return beam_mesh

# ---------------------------------------------------------------- aeronaves
static func _hull(b: MB, st: Array, k := 12) -> void: ## [z, meia largura, meia altura, centro y]
	var rs := []
	for q: Array in st:
		var pr := PackedVector3Array()
		for i in k:
			var a := TAU * i / k
			pr.append(Vector3(cos(a) * q[1], q[3] + sin(a) * q[2], q[0]))
		rs.append(pr)
	b.loft(rs)

static func _wheel(b: MB, p: Vector3, r: float) -> void:
	b.u2 = Vector2(2, 0)
	b.tube(p - Vector3(0.09, 0, 0), p + Vector3(0.09, 0, 0), r, r, 12)
	b.u2 = Vector2(3, 0)
	b.tube(p - Vector3(0.10, 0, 0), p + Vector3(0.10, 0, 0), r * 0.45, r * 0.45, 8)

static func _heli(s: Dictionary) -> ArrayMesh:
	var b := MB.new()
	b.col = Color.WHITE
	var w: float = s.w * 0.5
	var h: float = s.roof
	var l: float = s.l
	var cy := h * 0.46
	b.u2 = Vector2(0, 0)
	_hull(b, [[-l * 0.36, w * 0.16, h * 0.10, cy - 0.12], [-l * 0.32, w * 0.62, h * 0.22, cy - 0.05], [-l * 0.22, w * 0.95, h * 0.32, cy], [-l * 0.05, w, h * 0.34, cy + 0.03], [l * 0.08, w * 0.86, h * 0.31, cy + 0.08], [l * 0.17, w * 0.35, h * 0.17, cy + 0.22], [l * 0.30, w * 0.20, h * 0.10, cy + 0.30], [l * 0.60, w * 0.11, h * 0.055, cy + 0.36]], 16)
	b.u2 = Vector2(1, 0) # bolha de vidro frontal e janelas
	_hull(b, [[-l * 0.355, w * 0.14, h * 0.08, cy + 0.02], [-l * 0.315, w * 0.60, h * 0.19, cy + 0.10], [-l * 0.22, w * 0.90, h * 0.265, cy + 0.17], [-l * 0.13, w * 0.93, h * 0.27, cy + 0.17]], 16)
	for sg: float in [-1.0, 1.0]: b.box(Vector3(sg * w * 0.965, cy + h * 0.08, l * 0.0), Vector3(0.09, h * 0.22, l * 0.13))
	b.u2 = Vector2(11, 0) # cauda
	b.box(Vector3(0, cy + 0.36 + h * 0.16, l * 0.59), Vector3(0.08, h * 0.42, 0.55))
	b.box(Vector3(0, cy + 0.36, l * 0.50), Vector3(1.7, 0.06, 0.42))
	b.u2 = Vector2(3, 0) # esquis
	for sg: float in [-1.0, 1.0]:
		b.tube(Vector3(sg * w * 1.12, 0.06, -l * 0.24), Vector3(sg * w * 1.12, 0.06, l * 0.16), 0.05, 0.05, 6)
		b.tube(Vector3(sg * w * 1.12, 0.06, -l * 0.24), Vector3(sg * w * 1.12, 0.26, -l * 0.28), 0.05, 0.04, 6)
		for z: float in [-l * 0.14, l * 0.07]: b.tube(Vector3(sg * w * 1.12, 0.06, z), Vector3(sg * w * 0.55, cy - h * 0.26, z), 0.04, 0.04, 6)
	b.u2 = Vector2(2, 0)
	b.tube(Vector3(0, cy + h * 0.30, -l * 0.02), Vector3(0, h + 0.10, -l * 0.02), 0.16, 0.09, 8)
	b.box(Vector3(0, cy + h * 0.36, l * 0.05), Vector3(w * 0.8, h * 0.12, l * 0.16))
	# rotor principal: região 12 gira em Y ao redor de (0, UV.x)
	b.u2 = Vector2(12, 0)
	b.u = Vector2(-l * 0.02, 0)
	for k in 4:
		var a := TAU * k / 4.0
		b.xf = Transform3D(Basis(Vector3.UP, a), Vector3(0, h + 0.08, -l * 0.02))
		b.box(Vector3(l * 0.27, 0, 0), Vector3(l * 0.52, 0.035, 0.24))
	b.xf = Transform3D(Basis.IDENTITY, Vector3(0, h + 0.08, -l * 0.02))
	b.tube(Vector3(0, -0.08, 0), Vector3(0, 0.08, 0), 0.17, 0.13, 8)
	b.xf = Transform3D.IDENTITY
	# rotor de cauda: região 7 já gira em X
	b.u = Vector2(l * 0.59, cy + 0.36 + h * 0.16)
	b.u2 = Vector2(7, 0)
	b.col = Color(1, 1, 1, 0)
	for k in 3:
		var a := TAU * k / 3.0
		var o := Vector3(0.14, cy + 0.36 + h * 0.16, l * 0.59)
		b.tube(o, o + Vector3(0, sin(a), cos(a)) * h * 0.24, 0.05, 0.04, 4)
	b.col = Color.WHITE
	b.u = Vector2.ZERO
	b.u2 = Vector2(4, 0); b.ball(Vector3(0, cy - h * 0.24, -l * 0.29), Vector3(0.13, 0.10, 0.13), 7, 4)
	b.u2 = Vector2(9, 0); b.ball(Vector3(0, cy + 0.36 + h * 0.38, l * 0.59), Vector3.ONE * 0.08, 6, 4)
	b.u2 = Vector2(10, 0); b.ball(Vector3(0, cy - h * 0.36, 0), Vector3.ONE * 0.08, 6, 4)
	if s.has("armed"): _pods(b, w, cy, l)
	return b.commit(Mats.m.car)

static func _pods(b: MB, w: float, cy: float, l: float) -> void:
	for sg: float in [-1.0, 1.0]:
		b.u2 = Vector2(2, 0)
		b.box(Vector3(sg * w * 1.25, cy - 0.35, -l * 0.05), Vector3(w * 0.9, 0.08, 0.5))
		b.tube(Vector3(sg * w * 1.6, cy - 0.45, -l * 0.05 - 0.8), Vector3(sg * w * 1.6, cy - 0.45, -l * 0.05 + 0.7), 0.17, 0.17, 8)
		b.u2 = Vector2(5, 0)
		b.tube(Vector3(sg * w * 1.6, cy - 0.45, -l * 0.05 - 1.05), Vector3(sg * w * 1.6, cy - 0.45, -l * 0.05 - 0.8), 0.02, 0.14, 8)

static func _plane(s: Dictionary) -> ArrayMesh:
	var b := MB.new()
	b.col = Color.WHITE
	var w: float = s.w * 0.5
	var l: float = s.l
	var h: float = s.roof
	var jet: bool = s.has("jet")
	var war: bool = s.has("armed")
	var high: bool = s.id == "cessna" or s.id == "cargueiro"
	var gear := 0.55 + w * 0.35
	var cy := gear + w * 1.05
	b.u2 = Vector2(0, 0)
	var nose := 0.10 if jet else 0.42
	_hull(b, [[-l * 0.5, w * nose, w * nose, cy - w * 0.15], [-l * 0.46, w * (0.45 if jet else 0.72), w * (0.45 if jet else 0.72), cy - w * 0.10], [-l * 0.36, w * 0.88, w * 0.92, cy], [-l * 0.18, w, w * 1.08, cy + w * 0.04], [l * 0.10, w * 0.98, w * 1.02, cy + w * 0.05], [l * 0.32, w * 0.55, w * 0.62, cy + w * 0.28], [l * 0.49, w * (0.42 if war else 0.12), w * (0.42 if war else 0.18), cy + w * 0.5]], 16)
	b.u2 = Vector2(1, 0) # cabine
	if war or s.id == "acrobata": _hull(b, [[-l * 0.30, w * 0.10, w * 0.12, cy + w * 0.80], [-l * 0.22, w * 0.55, w * 0.62, cy + w * 0.92], [-l * 0.10, w * 0.60, w * 0.72, cy + w * 0.95], [l * 0.02, w * 0.20, w * 0.25, cy + w * 0.95]])
	else:
		_hull(b, [[-l * 0.375, w * 0.55, w * 0.20, cy + w * 0.50], [-l * 0.33, w * 0.80, w * 0.42, cy + w * 0.55], [-l * 0.27, w * 0.90, w * 0.50, cy + w * 0.58]])
		for k in (3 if l < 10.0 else 6): for sg: float in [-1.0, 1.0]: b.box(Vector3(sg * w * 0.97, cy + w * 0.42, -l * 0.20 + k * l * 0.055), Vector3(0.10, w * 0.38, l * 0.028))
	# asas e empenagem como prismas enflechados
	var span := l * (0.36 if war else (0.62 if not jet else 0.50))
	var wy := cy + w * (0.98 if high else -0.45)
	var ch := l * (0.34 if war else 0.17)
	var sw := l * (0.24 if war else (0.13 if jet else 0.02))
	b.u2 = Vector2(0, 0)
	for sg: float in [-1.0, 1.0]:
		_fin(b, Vector3(sg * w * 0.5, wy, -ch * 0.62), Vector3(sg * span, wy + span * 0.05, -ch * 0.62 + sw), ch, ch * (0.30 if war else 0.62), 0.13)
		b.u2 = Vector2(11, 0)
		_fin(b, Vector3(sg * w * 0.2, cy + w * 0.55, l * 0.36), Vector3(sg * span * 0.40, cy + w * 0.6, l * 0.36 + sw * 0.6), l * 0.11, l * 0.07, 0.07)
		b.u2 = Vector2(9 if sg < 0.0 else 10, 0)
		b.ball(Vector3(sg * span, wy + span * 0.05, -ch * 0.3 + sw), Vector3.ONE * 0.09, 6, 4)
		if war:
			b.u2 = Vector2(11, 0)
			_fin(b, Vector3(sg * w * 0.7, cy + w * 0.7, l * 0.30), Vector3(sg * w * 1.25, h, l * 0.42), l * 0.13, l * 0.06, 0.08)
		if s.has("twin"): _prop(b, Vector3(sg * span * 0.42, wy + (-0.25 if high else 0.12), -ch * 0.62 - l * 0.07), l * 0.10, w * 0.42)
		if jet and not war:
			b.u2 = Vector2(3, 0); b.tube(Vector3(sg * w * 1.55, cy + w * 0.55, l * 0.13), Vector3(sg * w * 1.55, cy + w * 0.55, l * 0.31), w * 0.46, w * 0.34, 12)
			b.u2 = Vector2(2, 0); b.tube(Vector3(sg * w * 1.55, cy + w * 0.55, l * 0.128), Vector3(sg * w * 1.55, cy + w * 0.55, l * 0.32), w * 0.36, w * 0.22, 10)
			b.box(Vector3(sg * w * 1.05, cy + w * 0.5, l * 0.21), Vector3(w * 0.5, 0.10, l * 0.08))
	if not war:
		b.u2 = Vector2(11, 0)
		_fin(b, Vector3(0, cy + w * 0.6, l * 0.33), Vector3(0, h, l * 0.41), l * 0.15, l * 0.08, 0.09)
	if not jet and not s.has("twin"): _prop(b, Vector3(0, cy - w * 0.15, -l * 0.5), l * 0.135, 0.0)
	if war:
		b.u2 = Vector2(2, 0); b.tube(Vector3(0, cy + w * 0.5, l * 0.47), Vector3(0, cy + w * 0.5, l * 0.53), w * 0.46, w * 0.38, 12)
		b.u2 = Vector2(5, 0); b.tube(Vector3(0, cy + w * 0.5, l * 0.50), Vector3(0, cy + w * 0.5, l * 0.532), w * 0.28, w * 0.28, 10)
		_pods(b, w * 1.1, cy - w * 0.35, l * 0.5)
	# trem de pouso
	var wr := 0.20 + w * 0.10
	for p: Vector3 in [Vector3(0, wr, -l * 0.34), Vector3(-w * 1.1, wr, l * 0.03), Vector3(w * 1.1, wr, l * 0.03)]:
		_wheel(b, p, wr)
		b.u2 = Vector2(3, 0)
		b.tube(p, Vector3(p.x * 0.5, cy - w * 0.6, p.z), 0.05, 0.06, 6)
	b.u2 = Vector2(4, 0); b.ball(Vector3(0, cy - w * 0.75, -l * 0.42), Vector3(0.13, 0.09, 0.09), 6, 4)
	return b.commit(Mats.m.car)

static func _prop(b: MB, p: Vector3, r: float, nac: float) -> void:
	if nac > 0.0:
		b.u2 = Vector2(0, 0)
		_nacelle(b, p, r, nac)
	b.u2 = Vector2(13, 0) # região 13 gira em Z ao redor de UV
	b.u = Vector2(p.x, p.y)
	for k in 3:
		var a := TAU * k / 3.0
		b.xf = Transform3D(Basis(Vector3.BACK, a), p - Vector3(0, 0, 0.06))
		b.box(Vector3(r * 0.5, 0, 0), Vector3(r, 0.13, 0.03))
	b.xf = Transform3D.IDENTITY
	b.ball(p - Vector3(0, 0, 0.08), Vector3(0.13, 0.13, 0.20), 8, 5)
	b.u = Vector2.ZERO

static func _nacelle(b: MB, p: Vector3, r: float, nac: float) -> void:
	b.tube(p, p + Vector3(0, 0, r * 0.4), nac * 0.6, nac, 10)
	b.tube(p + Vector3(0, 0, r * 0.4), p + Vector3(0, 0, r * 2.4), nac, nac * 0.35, 10)

## superfície afilada: raiz a, ponta c, cordas e espessura
static func _fin(b: MB, a: Vector3, c: Vector3, ca: float, cc: float, th: float) -> void:
	var d := (c - a).normalized()
	var n := d.cross(Vector3.BACK).normalized() * th * 0.5
	var z := Vector3(0, 0, 1)
	b.quad(a + n, c + n * 0.5, c + z * cc, a + z * ca, n.normalized())
	b.quad(a - n, c - n * 0.5, c + z * cc, a + z * ca, -n.normalized())
	b.quad(a + n, a - n, c - n * 0.5, c + n * 0.5, Vector3.FORWARD)
	b.quad(c + n * 0.5, c - n * 0.5, c + z * cc, c + z * cc, d)
