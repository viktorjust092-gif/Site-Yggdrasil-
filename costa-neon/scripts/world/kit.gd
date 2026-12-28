class_name Kit
## Peças 3D de fachada e de rua que só existem perto da câmera (ver Field). Cada malha é única na memória.
## Referencial: origem na parede ou no chão, +Z para fora, Y para cima.
## Cor do vértice em RGB, material de detalhe no alfa (MB.mat); UV2.x = luz própria, UV2.y = 1 recebe a tinta da instância.

static var mesh := {}
## alcance em metros de cada peça
const ALCANCE := {jan = 46.0, jan_folha = 52.0, jan_grade = 46.0, porta = 58.0, portao = 70.0, grade = 58.0, caixa = 85.0, solar = 70.0, antena = 58.0, ar = 58.0,
	varal = 58.0, vaso = 42.0, luminaria = 58.0, toldo = 78.0, mesa = 58.0, fios = 78.0, pare = 78.0,
	bench = 62.0, trash = 58.0, hydrant = 58.0, umbrella = 105.0, trafo = 85.0}
const SOMBRA := ["toldo", "portao", "caixa", "mesa", "varal", "bench", "umbrella"]

const TINTA := Vector2(0, 1)

static func init() -> void:
	if not mesh.is_empty(): return
	for k: String in ALCANCE:
		var b := MB.new()
		b.set_meta("k", k)
		match k:
			"jan": _jan(b)
			"jan_folha": _jan_folha(b)
			"jan_grade": _jan_grade(b)
			"porta": _porta(b)
			"portao": _portao(b)
			"grade": _grade(b)
			"caixa": _caixa(b)
			"solar": _solar(b)
			"antena": _antena(b)
			"ar": _ar(b)
			"varal": _varal(b)
			"vaso": _vaso(b)
			"luminaria": _luminaria(b)
			"toldo": _toldo(b)
			"mesa": _mesa(b)
			"fios": _fios(b)
			"pare": _pare(b)
			"bench": _banco(b)
			"trash": _lixeira(b)
			"hydrant": _hidrante(b)
			"umbrella": _guarda_sol(b)
			"trafo": _trafo(b)
		mesh[k] = b.commit(Mats.m.kit)

## caixa sem a face de trás (encostada na parede)
static func _c(b: MB, ce: Vector3, s: Vector3, atras := false) -> void:
	var h := s * 0.5
	for f: Array in [[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP]]:
		if f[0] == Vector3.FORWARD and not atras: continue
		var o: Vector3 = ce + f[0] * h
		var a: Vector3 = f[1] * h
		var c: Vector3 = f[2] * h
		b.quad(o - a - c, o + a - c, o + a + c, o - a + c, f[0])

## janela unitária: guarnição e peitoril; vidro e caixilhos são do shader da fachada
static func _guarnicao(b: MB, e := 0.05, z := 0.05) -> void:
	b.u2 = TINTA
	b.col = MB.mat(Color(1, 1, 1), MB.REBOCO)
	for s: float in [-1.0, 1.0]: _c(b, Vector3(s * (0.5 + e * 0.4), 0.0, z * 0.5), Vector3(e, 1.0 + e, z))
	_c(b, Vector3(0, 0.5 + e * 0.4, z * 0.5), Vector3(1.0 + e * 1.8, e, z))

static func _peitoril(b: MB) -> void:
	b.u2 = Vector2.ZERO
	b.col = MB.mat(Color(0.80, 0.78, 0.74), MB.CONCRETO)
	_c(b, Vector3(0, -0.53, 0.08), Vector3(1.14, 0.05, 0.17))

static func _jan(b: MB) -> void:
	_guarnicao(b)
	_peitoril(b)

static func _jan_folha(b: MB) -> void:
	_guarnicao(b, 0.05, 0.04)
	_peitoril(b)
	# folhas de madeira abertas contra a parede, com venezianas
	for s: float in [-1.0, 1.0]:
		var x := s * 0.68
		b.u2 = TINTA
		b.col = MB.mat(Color(1, 1, 1), MB.MADEIRA)
		for q: float in [-1.0, 1.0]: _c(b, Vector3(x + q * 0.125, 0, 0.055), Vector3(0.04, 1.0, 0.05))
		for y: float in [-0.48, 0.0, 0.48]: _c(b, Vector3(x, y, 0.055), Vector3(0.22, 0.05, 0.05))
		b.col = MB.mat(Color(0.82, 0.82, 0.82), MB.MADEIRA)
		for k in 9:
			if k == 4: continue
			var y := -0.42 + k * 0.105
			b.quad(Vector3(x - 0.11, y - 0.045, 0.072), Vector3(x + 0.11, y - 0.045, 0.072), Vector3(x + 0.11, y + 0.045, 0.034), Vector3(x - 0.11, y + 0.045, 0.034), Vector3(0, 0.38, 0.92))

static func _jan_grade(b: MB) -> void:
	_guarnicao(b)
	_peitoril(b)
	b.u2 = Vector2.ZERO
	b.col = MB.mat(Color(0.10, 0.10, 0.11), MB.CHAPA)
	for k in 7: _c(b, Vector3(-0.45 + k * 0.15, 0, 0.09), Vector3(0.016, 0.98, 0.02))
	for y: float in [-0.46, -0.12, 0.22, 0.46]: _c(b, Vector3(0, y, 0.10), Vector3(1.0, 0.012, 0.022))

static func _porta(b: MB) -> void:
	b.u2 = Vector2.ZERO
	b.col = MB.mat(Color(0.86, 0.83, 0.77), MB.MADEIRA)
	for s: float in [-1.0, 1.0]: _c(b, Vector3(s * 0.52, 1.09, 0.06), Vector3(0.09, 2.18, 0.13))
	_c(b, Vector3(0, 2.2, 0.06), Vector3(1.16, 0.10, 0.14))
	b.col = MB.mat(Color(0.62, 0.60, 0.57), MB.CONCRETO)
	_c(b, Vector3(0, 0.03, 0.22), Vector3(1.3, 0.10, 0.46))
	b.u2 = TINTA
	b.col = MB.mat(Color(1, 1, 1), MB.MADEIRA)
	_c(b, Vector3(0, 1.08, 0.025), Vector3(0.96, 2.15, 0.06))
	for q: Array in [[-0.23, 1.70, 0.36, 0.62], [0.23, 1.70, 0.36, 0.62], [-0.23, 0.98, 0.36, 0.60], [0.23, 0.98, 0.36, 0.60], [-0.23, 0.38, 0.36, 0.40], [0.23, 0.38, 0.36, 0.40]]:
		b.col = MB.mat(Color(0.82, 0.82, 0.82), MB.MADEIRA)
		_c(b, Vector3(q[0], q[1], 0.062), Vector3(q[2], q[3], 0.022))
		b.col = MB.mat(Color(1.06, 1.06, 1.06), MB.MADEIRA)
		_c(b, Vector3(q[0], q[1], 0.078), Vector3(q[2] - 0.12, q[3] - 0.12, 0.022))
	b.u2 = Vector2.ZERO
	b.col = MB.mat(Color(0.75, 0.66, 0.40), MB.CHAPA)
	b.box(Vector3(0.40, 1.02, 0.08), Vector3(0.05, 0.18, 0.03))
	b.tube(Vector3(0.40, 1.04, 0.09), Vector3(0.40, 1.04, 0.15), 0.014, 0.014, 5, false)
	b.tube(Vector3(0.42, 1.04, 0.15), Vector3(0.29, 1.04, 0.15), 0.016, 0.013, 5)

## portão unitário (largura e altura 1)
static func _portao(b: MB) -> void:
	b.u2 = TINTA
	b.col = MB.mat(Color(1, 1, 1), MB.CHAPA)
	for x: float in [-0.485, 0.0, 0.485]: b.box(Vector3(x, 0.5, 0), Vector3(0.03, 1.0, 0.05))
	for y: float in [0.04, 0.34, 0.95]: b.box(Vector3(0, y, 0), Vector3(1.0, 0.035, 0.045))
	for k in 16:
		if k == 8: continue
		var x := -0.485 + k * 0.0606
		_c(b, Vector3(x, 0.66, 0), Vector3(0.009, 0.62, 0.018), true)
	b.col = MB.mat(Color(0.86, 0.86, 0.86), MB.CORRUGADO)
	for x: float in [-0.243, 0.243]: _c(b, Vector3(x, 0.19, 0), Vector3(0.455, 0.27, 0.012), true)
	b.u2 = Vector2.ZERO
	b.col = MB.mat(Color(0.75, 0.70, 0.55), MB.CHAPA)
	b.box(Vector3(0.03, 0.55, 0.035), Vector3(0.03, 0.07, 0.03))

static func _grade(b: MB) -> void:
	b.u2 = TINTA
	b.col = MB.mat(Color(1, 1, 1), MB.CHAPA)
	b.box(Vector3(0, 0.93, 0), Vector3(1.0, 0.045, 0.06))
	b.box(Vector3(0, 0.10, 0), Vector3(1.0, 0.03, 0.03))
	for k in 9: _c(b, Vector3(-0.444 + k * 0.111, 0.51, 0), Vector3(0.014, 0.82, 0.018), true)

static func _caixa(b: MB) -> void:
	b.col = MB.mat(Color(0.58, 0.56, 0.53), MB.CONCRETO)
	b.box(Vector3(0, 0.12, 0), Vector3(1.25, 0.24, 1.25))
	b.col = Color(0.04, 0.19, 0.50)
	var k := 14
	b.loft([MB.ring(Vector3(0, 0.24, 0), 0.50, 0.50, k), MB.ring(Vector3(0, 0.62, 0), 0.60, 0.60, k), MB.ring(Vector3(0, 0.96, 0), 0.66, 0.66, k), MB.ring(Vector3(0, 0.98, 0), 0.72, 0.72, k), MB.ring(Vector3(0, 1.04, 0), 0.72, 0.72, k)], true, false)
	b.col = Color(0.05, 0.23, 0.58)
	b.loft([MB.ring(Vector3(0, 1.04, 0), 0.71, 0.71, k), MB.ring(Vector3(0, 1.12, 0), 0.62, 0.62, k), MB.ring(Vector3(0, 1.20, 0), 0.22, 0.22, k), MB.ring(Vector3(0, 1.22, 0), 0.01, 0.01, k)], true, false)
	b.col = Color(0.72, 0.70, 0.64)
	b.tube(Vector3(0.62, 0.30, 0), Vector3(0.95, 0.30, 0), 0.03, 0.03, 6)
	b.tube(Vector3(0.95, 0.32, 0), Vector3(0.95, 0.0, 0), 0.03, 0.03, 6)

static func _solar(b: MB) -> void:
	var r := Basis(Vector3.RIGHT, -0.42)
	b.xf = Transform3D(r, Vector3(0, 0.52, 0.1))
	for x: float in [-0.62, 0.62]:
		b.col = Color(0.55, 0.57, 0.60)
		b.box(Vector3(x, 0, 0), Vector3(1.18, 0.07, 1.9))
		b.col = Color(0.015, 0.025, 0.07)
		b.box(Vector3(x, 0.02, 0), Vector3(1.08, 0.075, 1.8))
		b.col = Color(0.20, 0.24, 0.34)
		for q in 3: b.box(Vector3(x, 0.024, -0.45 + q * 0.45), Vector3(1.08, 0.075, 0.018))
		b.box(Vector3(x, 0.024, 0), Vector3(0.018, 0.075, 1.8))
	b.xf = Transform3D.IDENTITY
	b.col = Color(0.78, 0.79, 0.80)
	b.tube(Vector3(-0.95, 1.08, -1.05), Vector3(0.95, 1.08, -1.05), 0.27, 0.27, 12)
	for x: float in [-0.8, 0.8]:
		b.box(Vector3(x, 0.42, -1.05), Vector3(0.05, 0.84, 0.05))
		b.box(Vector3(x, 0.08, 0.92), Vector3(0.05, 0.20, 0.05))

static func _antena(b: MB) -> void:
	b.col = Color(0.55, 0.56, 0.58)
	b.tube(Vector3(0, -0.1, 0), Vector3(0, 0.55, 0), 0.025, 0.025, 6)
	var r := Basis(Vector3.RIGHT, -0.75)
	b.xf = Transform3D(r, Vector3(0, 0.62, 0.05))
	b.col = Color(0.80, 0.81, 0.82)
	var k := 14
	var rs := []
	for q: Array in [[0.02, 0.0], [0.16, 0.018], [0.29, 0.06], [0.38, 0.11]]:
		var a := PackedVector3Array()
		for i in k: a.append(Vector3(cos(TAU * i / k) * q[0], sin(TAU * i / k) * q[0], q[1]))
		rs.append(a)
	b.loft(rs, true, false)
	var bk := []
	for a: PackedVector3Array in rs:
		var z := PackedVector3Array()
		for p in a: z.append(p - Vector3(0, 0, 0.012))
		bk.append(z)
	bk.reverse()
	b.loft(bk, true, false)
	b.col = Color(0.30, 0.31, 0.33)
	b.tube(Vector3(0, -0.34, 0.09), Vector3(0, -0.05, 0.40), 0.012, 0.012, 4)
	b.tube(Vector3(0, -0.07, 0.38), Vector3(0, 0.0, 0.46), 0.035, 0.045, 7)
	b.xf = Transform3D.IDENTITY

static func _ar(b: MB) -> void:
	b.col = MB.mat(Color(0.80, 0.80, 0.77), MB.CHAPA)
	_c(b, Vector3(0, 0, 0.24), Vector3(0.82, 0.56, 0.30), true)
	b.col = Color(0.06, 0.06, 0.07)
	var ce := Vector3(-0.12, 0, 0.393)
	for q in 14:
		var a0 := TAU * q / 14.0
		var a1 := TAU * (q + 1) / 14.0
		b.tri(ce, ce + Vector3(cos(a0), sin(a0), 0) * 0.23, ce + Vector3(cos(a1), sin(a1), 0) * 0.23, Vector3.BACK)
	b.col = Color(0.62, 0.62, 0.60)
	for q in 4:
		var d := Vector3(cos(PI * q / 4.0), sin(PI * q / 4.0), 0)
		var s := Vector3(-d.y, d.x, 0) * 0.008
		b.quad(ce - d * 0.23 - s + Vector3(0, 0, 0.008), ce + d * 0.23 - s + Vector3(0, 0, 0.008), ce + d * 0.23 + s + Vector3(0, 0, 0.008), ce - d * 0.23 + s + Vector3(0, 0, 0.008), Vector3.BACK)
	for y in 5: _c(b, Vector3(0.28, -0.18 + y * 0.09, 0.39), Vector3(0.16, 0.016, 0.02))
	b.col = Color(0.16, 0.16, 0.17)
	for x: float in [-0.3, 0.3]: b.box(Vector3(x, -0.31, 0.2), Vector3(0.04, 0.04, 0.4))
	b.tube(Vector3(0.36, -0.2, 0.12), Vector3(0.36, -1.1, 0.03), 0.02, 0.02, 5, false)

static func _varal(b: MB) -> void:
	b.col = MB.mat(Color(0.46, 0.34, 0.24), MB.MADEIRA)
	for x: float in [-1.8, 1.8]:
		b.tube(Vector3(x, 0, 0), Vector3(x, 1.85, 0), 0.04, 0.035, 6)
		b.box(Vector3(x, 1.78, 0), Vector3(0.05, 0.05, 0.7))
	b.col = Color(0.75, 0.75, 0.72)
	for z: float in [-0.3, 0.3]: b.box(Vector3(0, 1.78, z), Vector3(3.6, 0.012, 0.012))
	var cs := [Color("f2f2ee"), Color("2f6fb5"), Color("d8433a"), Color("f0c23a"), Color("4d9a6a"), Color("e58fb0"), Color("3a3f55"), Color("f2f2ee")]
	for q in 8:
		var z := -0.3 if q % 2 == 0 else 0.3
		var x := -1.4 + q * 0.4
		var h := [0.62, 0.9, 0.55, 0.7, 0.85, 0.5, 0.95, 0.6][q] as float
		b.col = MB.mat(cs[q], MB.TECIDO)
		b.u2 = Vector2(0, 0)
		for s: float in [-1.0, 1.0]: b.quad(Vector3(x - 0.26, 1.78 - h, z + s * 0.012 + 0.04), Vector3(x + 0.26, 1.78 - h, z + s * 0.012 - 0.03), Vector3(x + 0.27, 1.79, z + s * 0.012), Vector3(x - 0.27, 1.79, z + s * 0.012), Vector3(0, 0, s))

static func _vaso(b: MB) -> void:
	b.col = MB.mat(Color(0.62, 0.30, 0.18), MB.TERRA)
	b.loft([MB.ring(Vector3(0, 0, 0), 0.13, 0.13, 10), MB.ring(Vector3(0, 0.30, 0), 0.20, 0.20, 10), MB.ring(Vector3(0, 0.31, 0), 0.225, 0.225, 10), MB.ring(Vector3(0, 0.37, 0), 0.225, 0.225, 10), MB.ring(Vector3(0, 0.36, 0), 0.18, 0.18, 10)], true, true)
	for q in 11:
		var a := q * 2.39996
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x)
		var l := 0.42 + 0.16 * sin(q * 3.1)
		var up := 0.62 - q * 0.035
		b.col = Color(0.09, 0.27, 0.08).lerp(Color(0.25, 0.45, 0.13), fmod(q * 0.37, 1.0))
		var p0 := Vector3(0, 0.36, 0)
		var p1 := p0 + d * l * 0.45 + Vector3(0, up * 0.75, 0)
		var p2 := p0 + d * l + Vector3(0, up * 0.55, 0)
		for sg: float in [-1.0, 1.0]:
			b.tri(p0, p1 + s * sg * 0.075, p1, (Vector3.UP + d * 0.3 + s * sg * 0.3).normalized())
			b.tri(p1, p1 + s * sg * 0.075, p2, (Vector3.UP + d * 0.5 + s * sg * 0.3).normalized())
			b.tri(p0, p1 + s * sg * 0.075, p1, -(Vector3.UP + d * 0.3).normalized())
			b.tri(p1, p1 + s * sg * 0.075, p2, -(Vector3.UP + d * 0.5).normalized())

static func _luminaria(b: MB) -> void:
	b.col = Color(0.05, 0.05, 0.055)
	b.box(Vector3(0, 0, 0.02), Vector3(0.10, 0.26, 0.04))
	b.tube(Vector3(0, 0.05, 0.03), Vector3(0, 0.26, 0.34), 0.016, 0.014, 5)
	b.tube(Vector3(0, 0.26, 0.34), Vector3(0, 0.16, 0.36), 0.012, 0.012, 5)
	b.tube(Vector3(0, 0.08, 0.36), Vector3(0, 0.17, 0.36), 0.13, 0.03, 6)
	b.tube(Vector3(0, -0.20, 0.36), Vector3(0, -0.17, 0.36), 0.05, 0.075, 6)
	b.u2 = Vector2(1.7, 0)
	b.col = Color(1.0, 0.70, 0.34)
	b.tube(Vector3(0, -0.17, 0.36), Vector3(0, 0.08, 0.36), 0.07, 0.11, 6)

static func _toldo(b: MB) -> void:
	var n := 8
	for k in n:
		b.u2 = TINTA if k % 2 == 0 else Vector2.ZERO
		b.col = MB.mat(Color(1, 1, 1) if k % 2 == 0 else Color(0.94, 0.92, 0.86), MB.TECIDO)
		var x0 := -0.5 + float(k) / n
		var x1 := x0 + 1.0 / n
		var nn := Vector3(0, 0.93, 0.36)
		b.quad(Vector3(x0, 0.52, 0.0), Vector3(x1, 0.52, 0.0), Vector3(x1, 0.02, 1.3), Vector3(x0, 0.02, 1.3), nn)
		b.quad(Vector3(x0, 0.50, 0.0), Vector3(x1, 0.50, 0.0), Vector3(x1, 0.0, 1.28), Vector3(x0, 0.0, 1.28), -nn)
		var xm := (x0 + x1) * 0.5
		for s: float in [-1.0, 1.0]:
			b.quad(Vector3(x0, 0.02, 1.3), Vector3(x1, 0.02, 1.3), Vector3(x1, -0.16, 1.31), Vector3(x0, -0.16, 1.31), Vector3(0, 0, s))
			b.tri(Vector3(x0, -0.16, 1.31), Vector3(x1, -0.16, 1.31), Vector3(xm, -0.25, 1.31), Vector3(0, 0, s))
	b.u2 = Vector2.ZERO
	b.col = Color(0.5, 0.5, 0.52)
	for x: float in [-0.49, 0.49]: b.box(Vector3(x, 0.0, 0.65), Vector3(0.006, 0.025, 1.3))

static func _mesa(b: MB) -> void:
	b.u2 = TINTA
	b.col = Color(1, 1, 1)
	b.box(Vector3(0, 0.72, 0), Vector3(0.78, 0.035, 0.78))
	for x: float in [-0.32, 0.32]: for z: float in [-0.32, 0.32]: b.tube(Vector3(x * 1.12, 0, z * 1.12), Vector3(x, 0.71, z), 0.022, 0.03, 5, false)
	for q in 4:
		b.xf = Transform3D(Basis(Vector3.UP, q * PI * 0.5 + 0.12 * (q - 1.5)), Vector3.ZERO)
		b.box(Vector3(0, 0.43, 0.78), Vector3(0.44, 0.03, 0.42))
		b.quad(Vector3(-0.21, 0.45, 0.97), Vector3(0.21, 0.45, 0.97), Vector3(0.19, 0.86, 1.07), Vector3(-0.19, 0.86, 1.07), Vector3(0, 0.2, -1))
		b.quad(Vector3(-0.21, 0.45, 0.99), Vector3(0.21, 0.45, 0.99), Vector3(0.19, 0.86, 1.09), Vector3(-0.19, 0.86, 1.09), Vector3(0, 0, 1))
		for x: float in [-0.19, 0.19]:
			for z: float in [0.60, 0.97]: b.tube(Vector3(x * 1.08, 0, z), Vector3(x, 0.42, z), 0.015, 0.02, 4, false)
	b.xf = Transform3D.IDENTITY
	b.u2 = Vector2.ZERO
	b.col = Color(0.16, 0.09, 0.03)
	b.tube(Vector3(0.1, 0.74, 0.05), Vector3(0.1, 0.92, 0.05), 0.034, 0.034, 7)
	b.tube(Vector3(0.1, 0.92, 0.05), Vector3(0.1, 1.02, 0.05), 0.02, 0.013, 7)

## fiação entre dois postes a 30 m: quatro cabos e o feixe de telefone; o shader engrossa para nunca sumir entre pixels
static func _fios(b: MB) -> void:
	b.col = Color(1, 1, 1)
	for f: Array in [[-0.85, 7.86, 0.55, 0.012], [-0.30, 7.86, 0.60, 0.012], [0.30, 7.86, 0.52, 0.012], [0.85, 7.86, 0.58, 0.012], [0.12, 6.55, 0.75, 0.028], [0.12, 6.05, 0.95, 0.034]]:
		var n := 8
		var prev := -1
		for i in n + 1:
			var t := float(i) / n
			var y: float = f[1] - f[2] * 4.0 * t * (1.0 - t)
			var dy: float = -f[2] * 4.0 * (1.0 - 2.0 * t)
			b.u2 = Vector2(-f[3], 1)
			var tg := Vector3(0, dy, 30.0).normalized()
			var k := b.vert(Vector3(f[0], y, t * 30.0 - 15.0), tg, Vector2(-1, 0))
			b.vert(Vector3(f[0], y, t * 30.0 - 15.0), tg, Vector2(1, 0))
			if prev >= 0: b.ix.append_array([prev, prev + 1, k + 1, prev, k + 1, k])
			prev = k

const LETRA := {P = [[0, 0, 1, 6], [1, 5, 3, 6], [1, 2.6, 3, 3.6], [3, 3, 4, 5.6]], A = [[0, 0, 1, 5], [3, 0, 4, 5], [0.6, 5, 3.4, 6], [1, 2, 3, 3]],
	R = [[0, 0, 1, 6], [1, 5, 3, 6], [1, 2.6, 3, 3.6], [3, 3.2, 4, 5.6], [3, 0, 4, 2.7]], E = [[0, 0, 1, 6], [1, 5, 4, 6], [1, 2.6, 3.2, 3.6], [1, 0, 4, 1]]}

static func _pare(b: MB) -> void:
	b.col = Color(0.55, 0.56, 0.57)
	b.tube(Vector3.ZERO, Vector3(0, 2.9, 0), 0.03, 0.03, 6)
	for q: Array in [[0.40, 0.032, Color(0.92, 0.92, 0.90)], [0.365, 0.036, Color(0.62, 0.03, 0.03)]]:
		b.col = q[2]
		for k in 8:
			var a0 := TAU * k / 8.0 + PI / 8.0
			var a1 := a0 + TAU / 8.0
			b.tri(Vector3(0, 2.55, q[1]), Vector3(cos(a0) * q[0], 2.55 + sin(a0) * q[0], q[1]), Vector3(cos(a1) * q[0], 2.55 + sin(a1) * q[0], q[1]), Vector3.BACK)
	b.col = Color(0.42, 0.43, 0.44)
	for k in 8:
		var a0 := TAU * k / 8.0 + PI / 8.0
		var a1 := a0 + TAU / 8.0
		b.tri(Vector3(0, 2.55, 0.028), Vector3(cos(a0) * 0.40, 2.55 + sin(a0) * 0.40, 0.028), Vector3(cos(a1) * 0.40, 2.55 + sin(a1) * 0.40, 0.028), Vector3.FORWARD)
	b.col = Color(0.95, 0.95, 0.93)
	var x := -0.29
	for l: String in ["P", "A", "R", "E"]:
		for r: Array in LETRA[l]:
			var s := 0.0345
			b.quad(Vector3(x + r[0] * s, 2.45 + r[1] * s, 0.041), Vector3(x + r[2] * s, 2.45 + r[1] * s, 0.041), Vector3(x + r[2] * s, 2.45 + r[3] * s, 0.041), Vector3(x + r[0] * s, 2.45 + r[3] * s, 0.041), Vector3.BACK)
		x += 0.153

## banco de praça: pés de ferro fundido e ripas; encosto em +Z
static func _banco(b: MB) -> void:
	b.col = MB.mat(Color(0.05, 0.08, 0.06), MB.CHAPA)
	for x: float in [-0.78, 0.0, 0.78]:
		var w := 0.03
		for q: Array in [[Vector3(x, 0, -0.24), Vector3(x, 0.40, -0.20)], [Vector3(x, 0, 0.26), Vector3(x, 0.40, 0.18)], [Vector3(x, 0.40, -0.24), Vector3(x, 0.38, 0.20)], [Vector3(x, 0.38, 0.19), Vector3(x, 0.90, 0.36)], [Vector3(x, 0.40, -0.20), Vector3(x, 0.62, -0.18)], [Vector3(x, 0.62, -0.20), Vector3(x, 0.60, 0.26)]]:
			if x == 0.0 and q[0].y > 0.5: continue
			b.tube(q[0], q[1], w, w, 5)
	b.col = MB.mat(Color(0.45, 0.25, 0.12), MB.MADEIRA)
	for k in 5: b.box(Vector3(0, 0.44, -0.20 + k * 0.095), Vector3(1.80, 0.035, 0.075))
	b.xf = Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0, 0.40, 0.17))
	for k in 4: b.box(Vector3(0, 0.12 + k * 0.115, 0.0), Vector3(1.80, 0.085, 0.032))
	b.xf = Transform3D.IDENTITY

## papeleira laranja presa ao poste baixo
static func _lixeira(b: MB) -> void:
	b.col = Color(0.36, 0.37, 0.39)
	b.tube(Vector3(0, 0, 0.17), Vector3(0, 1.12, 0.17), 0.028, 0.028, 6)
	b.col = Color(0.92, 0.33, 0.04)
	var rs := []
	for q: Array in [[0.40, 0.15, 0.10], [0.46, 0.17, 0.12], [0.94, 0.215, 0.155], [0.96, 0.235, 0.175], [1.00, 0.235, 0.175]]: rs.append(_canto(q[0], q[1], q[2]))
	b.loft(rs, true, true)
	b.col = Color(0.80, 0.27, 0.03)
	b.loft([_canto(1.00, 0.225, 0.165), _canto(1.09, 0.19, 0.13), _canto(1.13, 0.10, 0.06)], true, true)
	b.col = Color(0.03, 0.03, 0.03)
	b.box(Vector3(0, 0.90, -0.150), Vector3(0.28, 0.08, 0.02))
	b.col = Color(0.95, 0.95, 0.92)
	b.box(Vector3(0, 0.70, -0.137), Vector3(0.17, 0.13, 0.012))

## retângulo de cantos cortados na altura y
static func _canto(y: float, rx: float, rz: float) -> PackedVector3Array:
	var k := 0.35
	return PackedVector3Array([Vector3(rx, y, -rz * (1.0 - k)), Vector3(rx, y, rz * (1.0 - k)), Vector3(rx * (1.0 - k), y, rz), Vector3(-rx * (1.0 - k), y, rz), Vector3(-rx, y, rz * (1.0 - k)), Vector3(-rx, y, -rz * (1.0 - k)), Vector3(-rx * (1.0 - k), y, -rz), Vector3(rx * (1.0 - k), y, -rz)])

static func _hidrante(b: MB) -> void:
	var k := 12
	b.col = Color(0.72, 0.05, 0.03)
	var rs := []
	for q: Array in [[0.0, 0.19], [0.05, 0.19], [0.06, 0.13], [0.42, 0.125], [0.44, 0.165], [0.48, 0.165], [0.50, 0.135], [0.58, 0.12], [0.65, 0.07], [0.67, 0.045]]: rs.append(MB.ring(Vector3(0, q[0], 0), q[1], q[1], k))
	b.loft(rs)
	b.col = Color(0.85, 0.72, 0.12)
	b.tube(Vector3(0, 0.67, 0), Vector3(0, 0.73, 0), 0.045, 0.04, 5)
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD]:
		var r := 0.07 if d == Vector3.FORWARD else 0.052
		b.col = Color(0.72, 0.05, 0.03)
		b.tube(Vector3(0, 0.33, 0), Vector3(0, 0.33, 0) + d * 0.18, r * 0.85, r * 0.85, 8, false)
		b.col = Color(0.85, 0.72, 0.12)
		b.tube(Vector3(0, 0.33, 0) + d * 0.17, Vector3(0, 0.33, 0) + d * 0.22, r, r, 8)
		b.tube(Vector3(0, 0.33, 0) + d * 0.22, Vector3(0, 0.33, 0) + d * 0.245, 0.022, 0.022, 5)
	b.col = Color(0.4, 0.4, 0.4)
	for q in 6: b.box(Vector3(cos(q * TAU / 6.0) * 0.165, 0.06, sin(q * TAU / 6.0) * 0.165), Vector3(0.028, 0.03, 0.028))

## barraca de praia, duas cadeiras e isopor
static func _guarda_sol(b: MB) -> void:
	b.col = Color(0.85, 0.85, 0.84)
	b.tube(Vector3.ZERO, Vector3(0, 2.45, 0), 0.022, 0.018, 6)
	var n := 8
	for q in n:
		var a0 := TAU * q / n
		var a1 := TAU * (q + 1) / n
		b.u2 = TINTA if q % 2 == 0 else Vector2.ZERO
		b.col = MB.mat(Color(1, 1, 1) if q % 2 == 0 else Color(0.95, 0.93, 0.88), MB.TECIDO)
		var o := Vector3(0, 2.42, 0)
		var m0 := Vector3(cos(a0) * 0.85, 2.23, sin(a0) * 0.85)
		var m1 := Vector3(cos(a1) * 0.85, 2.23, sin(a1) * 0.85)
		var e0 := Vector3(cos(a0) * 1.45, 1.86, sin(a0) * 1.45)
		var e1 := Vector3(cos(a1) * 1.45, 1.86, sin(a1) * 1.45)
		var am := (a0 + a1) * 0.5
		var d := Vector3(cos(am), 0, sin(am))
		b.tri(o, m0, m1, (Vector3.UP * 4.5 + d).normalized())
		b.quad(m0, m1, e1, e0, (Vector3.UP * 1.6 + d).normalized())
		b.tri(o, m0, m1, Vector3.DOWN)
		b.quad(m0, m1, e1, e0, (Vector3.DOWN * 1.6 - d).normalized())
		var em := (e0 + e1) * 0.5
		var v := Vector3(0, -0.16, 0)
		b.quad(e0, e1, e1 + v, e0 + v, d)
		b.quad(e0, e1, e1 + v, e0 + v, -d)
		b.tri(e0 + v, e1 + v, em + v * 1.6, d)
	for s: float in [-1.0, 1.0]: # cadeiras de alumínio
		b.xf = Transform3D(Basis(Vector3.UP, s * 0.25), Vector3(s * 0.85, 0, 0.55))
		b.u2 = TINTA
		b.col = MB.mat(Color(0.9, 0.9, 0.9), MB.TECIDO)
		for sg: float in [-1.0, 1.0]:
			b.quad(Vector3(-0.26, 0.24 + sg * 0.006, 0.30), Vector3(0.26, 0.24 + sg * 0.006, 0.30), Vector3(0.26, 0.20 + sg * 0.006, -0.18), Vector3(-0.26, 0.20 + sg * 0.006, -0.18), Vector3(0, sg, 0))
			b.quad(Vector3(-0.26, 0.20, -0.18 + sg * 0.006), Vector3(0.26, 0.20, -0.18 + sg * 0.006), Vector3(0.26, 0.80, -0.48 + sg * 0.006), Vector3(-0.26, 0.80, -0.48 + sg * 0.006), Vector3(0, 0.3 * sg, sg))
		b.u2 = Vector2.ZERO
		b.col = Color(0.78, 0.79, 0.80)
		for x: float in [-0.28, 0.28]:
			b.tube(Vector3(x, 0.0, 0.34), Vector3(x, 0.42, -0.26), 0.012, 0.012, 5, false)
			b.tube(Vector3(x, 0.0, -0.34), Vector3(x, 0.42, 0.20), 0.012, 0.012, 5, false)
			b.tube(Vector3(x, 0.20, -0.18), Vector3(x, 0.82, -0.49), 0.012, 0.012, 5, false)
			b.box(Vector3(x, 0.43, -0.02), Vector3(0.045, 0.02, 0.46))
	b.xf = Transform3D.IDENTITY
	b.col = Color(0.93, 0.94, 0.95)
	b.box(Vector3(0.05, 0.15, 1.05), Vector3(0.48, 0.30, 0.32))
	b.u2 = TINTA
	b.col = Color(0.8, 0.8, 0.8)
	b.box(Vector3(0.05, 0.32, 1.05), Vector3(0.51, 0.05, 0.35))

## transformador pendurado no poste
static func _trafo(b: MB) -> void:
	b.col = Color(0.47, 0.49, 0.50)
	b.tube(Vector3(0.42, 6.15, 0), Vector3(0.42, 7.10, 0), 0.27, 0.27, 12)
	b.tube(Vector3(0.42, 7.10, 0), Vector3(0.42, 7.17, 0), 0.29, 0.25, 12)
	for q in 8:
		var a := TAU * q / 8.0
		b.box(Vector3(0.42 + cos(a) * 0.29, 6.6, sin(a) * 0.29), Vector3(0.05, 0.75, 0.05))
	b.box(Vector3(0.10, 6.75, 0), Vector3(0.24, 0.08, 0.30))
	b.box(Vector3(0.10, 6.40, 0), Vector3(0.24, 0.08, 0.30))
	b.col = Color(0.42, 0.24, 0.16)
	for z: float in [-0.13, 0.0, 0.13]: b.tube(Vector3(0.42, 7.15, z), Vector3(0.42, 7.42, z), 0.045, 0.03, 6)
