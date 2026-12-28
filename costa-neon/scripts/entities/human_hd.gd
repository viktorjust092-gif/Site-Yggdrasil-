class_name HumanHD
## Corpo de perto (até ~13 m): rosto esculpido por campo de deslocamento, cabelo, mãos com dedos, roupa com barra e tênis.
## Usa as mesmas partes/regiões de human.gdshader (UV2 = parte e peso da junta), então herda todas as poses e cores.
## Regiões extras: 7 pele do rosto (olhos, sobrancelhas e lábios pintados no shader), 8 sola, 9 cadarço.

static var meshes: Array[ArrayMesh] = []

## y, meia largura, frente (z), nuca (z)
const HEAD: Array = [[1.546, 0.026, -0.050, -0.012], [1.553, 0.040, -0.074, 0.016], [1.563, 0.049, -0.088, 0.036], [1.578, 0.056, -0.094, 0.054], [1.600, 0.064, -0.093, 0.071],
	[1.625, 0.071, -0.092, 0.085], [1.650, 0.076, -0.092, 0.095], [1.675, 0.079, -0.090, 0.101], [1.700, 0.081, -0.092, 0.104], [1.725, 0.082, -0.094, 0.105], [1.750, 0.080, -0.090, 0.102],
	[1.775, 0.073, -0.079, 0.093], [1.795, 0.062, -0.063, 0.080], [1.812, 0.045, -0.043, 0.060], [1.824, 0.025, -0.021, 0.036], [1.828, 0.004, 0.002, 0.012]]
const TORSO_M: Array = [[0.953, 0.166, -0.108, 0.118], [0.950, 0.180, -0.119, 0.130], [0.985, 0.177, -0.117, 0.128], [1.05, 0.168, -0.113, 0.118], [1.12, 0.164, -0.112, 0.109], [1.19, 0.170, -0.117, 0.111], [1.26, 0.182, -0.124, 0.119],
	[1.33, 0.192, -0.125, 0.125], [1.385, 0.192, -0.116, 0.122], [1.418, 0.182, -0.102, 0.113], [1.444, 0.158, -0.085, 0.098], [1.464, 0.120, -0.072, 0.084], [1.483, 0.084, -0.065, 0.073], [1.486, 0.070, -0.055, 0.062]]
const TORSO_F: Array = [[0.953, 0.168, -0.110, 0.126], [0.950, 0.182, -0.120, 0.138], [0.985, 0.177, -0.117, 0.132], [1.05, 0.154, -0.106, 0.112], [1.12, 0.138, -0.100, 0.098], [1.19, 0.144, -0.104, 0.100], [1.26, 0.160, -0.110, 0.108],
	[1.33, 0.174, -0.112, 0.114], [1.385, 0.177, -0.103, 0.112], [1.418, 0.168, -0.091, 0.103], [1.444, 0.146, -0.077, 0.090], [1.464, 0.112, -0.068, 0.079], [1.483, 0.080, -0.062, 0.070], [1.486, 0.067, -0.053, 0.060]]

static func build() -> void:
	if meshes.is_empty(): meshes = [_make(false), _make(true)]

static func _g(x: float, s: float) -> float: return exp(-x * x / (2.0 * s * s))

static func _row(t: Array, y: float) -> Vector3:
	for i in t.size() - 1:
		if y <= t[i + 1][0] and y >= t[i][0]:
			var k: float = smoothstep(0.0, 1.0, (y - t[i][0]) / maxf(t[i + 1][0] - t[i][0], 0.0001)) * 0.35 + (y - t[i][0]) / maxf(t[i + 1][0] - t[i][0], 0.0001) * 0.65
			return Vector3(lerpf(t[i][1], t[i + 1][1], k), lerpf(t[i][2], t[i + 1][2], k), lerpf(t[i][3], t[i + 1][3], k))
	return Vector3(t[-1][1], t[-1][2], t[-1][3])

## ponto da cabeça: a = 0 na frente, PI na nuca
static func head(a: float, y: float, fem: bool, off := 0.0) -> Vector3:
	var q := _row(HEAD, y)
	var w := q.x * ((0.95 if y < 1.63 else 0.985) if fem else 1.0)
	var s := sin(a)
	var c := cos(a)
	var zc := lerpf(q.y, q.z, 0.52)
	var x := signf(s) * pow(absf(s), 0.90) * w
	var z := zc + (c * (q.y - zc) if c > 0.0 else -c * (q.z - zc))
	var o := off
	if c > 0.0 and off == 0.0: # traços do rosto
		var ax := absf(x)
		var nk := clampf((1.702 - y) / 0.052, 0.0, 1.0)
		if y > 1.634: o += _g(x, lerpf(0.0065, 0.0095, nk)) * lerpf(0.004, 0.0225 if not fem else 0.0185, pow(nk, 1.3)) * smoothstep(1.634, 1.645, y) * smoothstep(1.722, 1.700, y)
		o += _g(ax - 0.0125, 0.0050) * _g(y - 1.6445, 0.0050) * 0.0075
		o -= _g(ax - 0.0315, 0.0150) * _g(y - 1.6850, 0.0095) * 0.0085
		o += _g(ax - 0.0315, 0.0125) * _g(y - 1.6830, 0.0062) * 0.0042 # globo ocular
		o += _g(ax - 0.028, 0.022) * _g(y - 1.7060, 0.0065) * (0.0048 if not fem else 0.0022)
		o += _g(ax - 0.050, 0.016) * _g(y - 1.6560, 0.0150) * 0.0050
		o += _g(x, 0.0150) * (_g(y - 1.6185, 0.0036) * (0.0044 if not fem else 0.0054) + _g(y - 1.6060, 0.0046) * (0.0050 if not fem else 0.0066) - _g(y - 1.6125, 0.0016) * 0.0030)
		o -= _g(x, 0.0170) * _g(y - 1.5950, 0.0050) * 0.0030
		o += _g(x, 0.0170) * _g(y - 1.5770, 0.0090) * (0.0070 if not fem else 0.0045)
		o -= _g(ax - 0.052, 0.012) * _g(y - 1.6150, 0.0160) * (0.0030 if not fem else 0.0012)
	var d := Vector3(x / maxf(q.x, 0.01), 0, (z - zc) / 0.09)
	d = d.normalized() if d.length_squared() > 0.0001 else Vector3.UP
	var up := smoothstep(1.76, 1.826, y)
	return Vector3(x, y, z) + (d * (1.0 - up) + Vector3.UP * up).normalized() * o

static func _ring(ce: Vector3, rx: float, rz: float, k: int) -> PackedVector3Array: return MB.ring(ce, rx, rz, k)

static func _part(b: MB, from: int, part: int, joint := 0.0) -> void:
	for i in range(from, b.v.size()):
		b.uv2[i] = Vector2(part, smoothstep(joint + 0.055, joint - 0.055, b.v[i].y) if joint > 0.0 else 0.0)

static func _st(b: MB, rows: Array, x: float, k: int, caps := true) -> void: ## [y, rx, rz, z, dx]
	var rs := []
	for r: Array in rows: rs.append(MB.ring(Vector3(x + (r[4] if r.size() > 4 else 0.0), r[0], r[3] if r.size() > 3 else 0.0), r[1], r[2], k))
	b.loft(rs, true, caps)

static func _make(fem: bool) -> ArrayMesh:
	var b := MB.new()
	b.col = Color(0.5 if fem else 1.0, 1, 1)
	var sw := 0.92 if fem else 1.0
	# ------------------------------------------------ tronco
	var s := b.v.size()
	b.u = Vector2(2, 0)
	_st(b, [[0.80, 0.060, 0.070], [0.835, 0.125, 0.098, 0.004], [0.875, 0.166, 0.112, 0.008], [0.96, 0.170, 0.113, 0.010]], 0.0, 16, false)
	b.u = Vector2(1, 0)
	var rs := []
	var tb: Array = TORSO_F if fem else TORSO_M
	var ys: Array[float] = []
	for i in tb.size():
		if i > 0 and tb[i][0] - tb[i - 1][0] > 0.05: ys.append((tb[i][0] + tb[i - 1][0]) * 0.5)
		ys.append(tb[i][0])
	for iy in ys.size():
		var y := ys[iy]
		var q: Vector3
		if iy == 0: q = Vector3(tb[0][1], tb[0][2], tb[0][3])
		else: q = _row(tb.slice(1), y)
		var row := PackedVector3Array()
		for i in 20:
			var a := TAU * i / 20.0
			var c := cos(a)
			var x := signf(sin(a)) * pow(absf(sin(a)), 0.86) * q.x
			var z := c * -q.y * -1.0 if c > 0.0 else -c * q.z
			if c > 0.0:
				z = c * q.y
				var ax := absf(x)
				if fem: z -= _g(ax - 0.072, 0.036) * _g(y - 1.310, 0.042) * 0.050 * smoothstep(0.0, 0.3, c)
				else: z -= _g(ax - 0.080, 0.050) * _g(y - 1.330, 0.045) * 0.014 * smoothstep(0.0, 0.3, c)
			else: z += _g(absf(x) - 0.085, 0.040) * _g(y - 1.350, 0.050) * 0.008 - _g(x, 0.022) * 0.010 * smoothstep(0.95, 1.2, y)
			# dobras soltas perto da barra
			var fo := (sin(a * 5.0 + y * 17.0) * 0.0035 + sin(a * 9.0 - y * 31.0) * 0.002) * smoothstep(1.20, 1.0, y) * (0.0 if iy == 0 else 1.0)
			row.append(Vector3(x, y, z) + Vector3(sin(a), 0, -c) * fo)
		rs.append(row)
	b.loft(rs, true, true)
	b.u = Vector2(6, 0) # gola em toro
	rs = []
	for j in 7:
		var a := TAU * j / 6.0
		rs.append(MB.ring(Vector3(0, 1.4835 + sin(a) * 0.0095, 0.004), 0.0705 + cos(a) * 0.0095, 0.0665 + cos(a) * 0.0095, 18))
	b.loft(rs, true, false)
	_part(b, s, 0)
	# ------------------------------------------------ cabeça
	s = b.v.size()
	b.u = Vector2(7, 0)
	_st(b, [[1.430, 0.066, 0.062, 0.014], [1.470, 0.056 * sw, 0.057, 0.010], [1.510, 0.052 * sw, 0.055, 0.004], [1.550, 0.053 * sw, 0.058, 0.0], [1.585, 0.055 * sw, 0.062, 0.004]], 0.0, 16, false)
	rs = []
	var hy: Array[float] = [1.546, 1.554, 1.565, 1.575, 1.584, 1.593, 1.600, 1.6055, 1.610, 1.613, 1.617, 1.6215, 1.629, 1.637, 1.6430, 1.649, 1.657, 1.667, 1.676, 1.6835, 1.691, 1.699, 1.707, 1.718, 1.736, 1.757, 1.779, 1.800, 1.817, 1.828]
	for y in hy:
		var row := PackedVector3Array()
		for i in 30:
			var t := (i + 0.5) / 15.0 - 1.0 # colunas concentradas no rosto
			row.append(head(PI * signf(t) * (0.46 * absf(t) + 0.54 * pow(absf(t), 2.6)), y, fem))
		rs.append(row)
	b.loft(rs)
	b.u = Vector2.ZERO
	for sg: float in [-1.0, 1.0]: # orelhas
		var e := Vector3(sg * 0.0795, 1.664, 0.010)
		var g := []
		for q: Array in [[0.000, 0.010, 0.020, -0.004], [0.008, 0.0145, 0.027, 0.002], [0.0135, 0.0150, 0.029, 0.005], [0.0150, 0.0125, 0.0255, 0.005], [0.0095, 0.0090, 0.020, 0.003], [0.0065, 0.002, 0.006, 0.000]]:
			var row := PackedVector3Array()
			for i in 10:
				var a := TAU * i / 10.0
				var yy: float = sin(a) * q[2]
				row.append(e + Vector3(sg * q[0], yy + 0.002, q[3] + cos(a) * q[1] * (1.0 if yy > -0.01 else 0.75) - yy * 0.22))
			g.append(row)
		b.loft(g)
	b.u = Vector2(3, 0) # cabelo: casca que sobe da pele só acima da linha do cabelo
	rs = []
	for j in 17:
		var y := lerpf(1.585, 1.8275, pow(j / 16.0, 0.92))
		var row := PackedVector3Array()
		for i in 26:
			var a := TAU * (i + 0.5) / 26.0
			var fa := absf(wrapf(a, -PI, PI))
			var hl := lerpf(1.763, 1.700, smoothstep(0.62, 1.02, fa)) # testa e têmporas
			hl = lerpf(hl, 1.655 if not fem else 1.62, smoothstep(1.18, 1.34, fa))
			hl = lerpf(hl, 1.690, smoothstep(1.42, 1.52, fa) * smoothstep(1.95, 1.80, fa) * (0.0 if fem else 1.0)) # contorno da orelha
			hl = lerpf(hl, 1.592, smoothstep(1.85, 2.15, fa))
			var k := smoothstep(hl + 0.004, hl + 0.030, y) # a borda exata é pintada no shader
			var th := (0.012 if fem else 0.0075) + 0.014 * smoothstep(1.72, 1.82, y) + 0.0035 * sin(a * 7.0 + y * 60.0) * k + (0.006 * smoothstep(1.2, 0.0, fa) * smoothstep(1.75, 1.80, y))
			row.append(head(a, y, fem, lerpf(-0.007, th, k)))
		rs.append(row)
	b.loft(rs)
	if fem: # cabelo comprido em mechas
		rs = []
		for q: Array in [[1.795, 0.052, 0.030, 0.045], [1.755, 0.090, 0.050, 0.050], [1.70, 0.100, 0.062, 0.050], [1.64, 0.099, 0.060, 0.056], [1.57, 0.095, 0.052, 0.066], [1.50, 0.098, 0.044, 0.086], [1.43, 0.100, 0.036, 0.106], [1.36, 0.092, 0.030, 0.116], [1.31, 0.074, 0.022, 0.118], [1.285, 0.040, 0.010, 0.118]]:
			var row := PackedVector3Array()
			for i in 22:
				var a := TAU * i / 22.0
				var wv := 1.0 + 0.075 * sin(a * 6.0 + q[0] * 14.0) + 0.035 * sin(a * 11.0)
				var p := Vector3(cos(a) * q[1] * wv, q[0], q[3] + sin(a) * q[2] * wv)
				if sin(a) < 0.0 and q[0] > 1.52: p.z = q[3] + sin(a) * q[2] * 0.75 # deixa o rosto livre
				row.append(p)
			rs.append(row)
		b.loft(rs)
	_part(b, s, 5)
	# ------------------------------------------------ membros
	for side: int in [0, 1]:
		var sg := -1.0 if side == 0 else 1.0
		s = b.v.size()
		b.u = Vector2(1, 0)
		var m := 0.90 if fem else 1.0
		_st(b, [[1.4500, 0.016, 0.022, 0.003, -sg * 0.022], [1.4440, 0.036, 0.042, 0.003, -sg * 0.016], [1.4270, 0.050 * m, 0.058 * m, 0.003, -sg * 0.009], [1.395, 0.058 * m, 0.064 * m, 0.002, -sg * 0.001], [1.345, 0.059 * m, 0.063 * m, 0.0, sg * 0.007], [1.290, 0.057 * m, 0.060 * m, 0.0, sg * 0.012], [1.243, 0.060 * m, 0.062 * m, 0.0, sg * 0.016], [1.236, 0.060 * m, 0.062 * m, 0.0, sg * 0.016], [1.240, 0.050 * m, 0.051 * m, 0.0, sg * 0.016]], sg * 0.187 * sw, 12)
		b.u = Vector2.ZERO
		var ax := sg * 0.207
		_st(b, [[1.285, 0.045 * m, 0.046 * m], [1.23, 0.046 * m, 0.048 * m, -0.002], [1.18, 0.042 * m, 0.046 * m, -0.002], [1.145, 0.037 * m, 0.042 * m, 0.002], [1.115, 0.038 * m, 0.042 * m, 0.002], [1.07, 0.041 * m, 0.044 * m, -0.002], [1.02, 0.038 * m, 0.040 * m, -0.002], [0.96, 0.031 * m, 0.033 * m], [0.915, 0.025 * m, 0.029 * m], [0.888, 0.0225 * m, 0.0275 * m]], ax, 12, false)
		_hand(b, ax, sg, m)
		_part(b, s, side + 1, 1.13)
		s = b.v.size()
		b.u = Vector2(2, 0)
		_st(b, [[0.985, 0.060, 0.074, 0.004], [0.945, 0.084, 0.098, 0.004], [0.89, 0.092, 0.104, 0.004], [0.80, 0.086, 0.096, 0.002], [0.70, 0.075, 0.083], [0.61, 0.066, 0.073, -0.002], [0.555, 0.062, 0.069, -0.005], [0.515, 0.063, 0.069, -0.007], [0.475, 0.061, 0.067, -0.002], [0.42, 0.061, 0.069, 0.007], [0.34, 0.059, 0.068, 0.012], [0.25, 0.054, 0.060, 0.009], [0.16, 0.052, 0.058, 0.005], [0.115, 0.056, 0.064, 0.003], [0.082, 0.059, 0.070, 0.002], [0.084, 0.048, 0.056, 0.002]], sg * 0.092, 12)
		_shoe(b, sg * 0.092, sg)
		_part(b, s, side + 3, 0.5)
	return b.commit(Mats.m.human)

static func _hand(b: MB, ax: float, sg: float, m: float) -> void:
	_st(b, [[0.892, 0.0225 * m, 0.0275 * m], [0.872, 0.0195 * m, 0.032 * m, -0.001], [0.848, 0.0185 * m, 0.039 * m, -0.002], [0.820, 0.0180 * m, 0.041 * m, -0.001], [0.802, 0.0145 * m, 0.038 * m]], ax, 12)
	var ln := [0.070, 0.080, 0.076, 0.060]
	for i in 4: # dedos levemente fechados
		var z := (-0.0295 + i * 0.0195) * m
		var a := Vector3(ax, 0.808, z)
		var d := Vector3(ax - sg * 0.004, 0.808 - ln[i] * 0.50, z * 1.03)
		var e := Vector3(ax - sg * 0.019, 0.808 - ln[i] * 0.93, z * 1.02 + 0.001)
		b.tube(a, d, 0.0100 * m, 0.0090 * m, 6, false)
		b.tube(d, e, 0.0090 * m, 0.0070 * m, 6)
	var t0 := Vector3(ax - sg * 0.004, 0.866, -0.028 * m)
	var t1 := Vector3(ax - sg * 0.013, 0.836, -0.050 * m)
	b.tube(t0, t1, 0.0135 * m, 0.0110 * m, 7)
	b.tube(t1, Vector3(ax - sg * 0.021, 0.806, -0.057 * m), 0.0108 * m, 0.0085 * m, 7)

static func _shoe(b: MB, x: float, sg: float) -> void:
	var g := []
	b.u = Vector2(4, 0) # cabedal
	for q: Array in [[0.074, 0.018, 0.070], [0.066, 0.036, 0.098], [0.035, 0.043, 0.112], [-0.005, 0.043, 0.112], [-0.045, 0.043, 0.092], [-0.085, 0.047, 0.074], [-0.125, 0.049, 0.060], [-0.160, 0.043, 0.050], [-0.182, 0.028, 0.040], [-0.190, 0.010, 0.032]]:
		var row := PackedVector3Array()
		for i in 11:
			var a := PI * i / 10.0
			row.append(Vector3(x + cos(a) * q[1] - sg * 0.006 * smoothstep(0.0, -0.18, q[0]), 0.014 + pow(sin(a), 0.72) * (q[2] - 0.014), q[0]))
		g.append(row)
	b.loft(g, false, false)
	b.u = Vector2(8, 0) # sola
	var so := []
	for q: Array in [[0.0, 0.96], [0.002, 1.0], [0.026, 1.03], [0.030, 0.97]]:
		var row := PackedVector3Array()
		for i in 20:
			var a := TAU * i / 20.0
			var z := -0.058 + cos(a) * 0.138
			var w := 0.050 * pow(absf(sin(a)), 0.72) * (0.86 + 0.18 * smoothstep(0.02, -0.12, z))
			row.append(Vector3(x + signf(sin(a)) * w * q[1] - sg * 0.006 * smoothstep(0.0, -0.18, z), q[0], -0.058 + (z + 0.058) * q[1]))
		so.append(row)
	b.loft(so)
	b.u = Vector2(9, 0) # cadarço
	for i in 4:
		var z := -0.040 - i * 0.021
		var y := lerpf(0.100, 0.072, i / 3.0)
		b.tube(Vector3(x - 0.021, y - 0.010, z + 0.006), Vector3(x + 0.021, y - 0.010, z - 0.006), 0.0042, 0.0042, 5)
