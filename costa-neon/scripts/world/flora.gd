class_name Flora
## Vegetação feita com o atlas assets/leaves.png (tools/bake_leaves.py). Três níveis por planta, trocados uma a uma no shader:
## "_hd" até PERTO metros (Field), a malha média até MEDIO (chunk) e daí em diante um cartão virado para a câmera (Horizonte).
## UV2.x = peso do vento; UV2.y = 0 madeira, 1 folha do atlas, 2 folha que vira flor quando a instância pede (custom.y).

const PERTO := {tree_hd = 30.0, palm_hd = 30.0, pine_hd = 26.0, arau_hd = 30.0, bush_hd = 26.0, fern = 46.0, monst = 46.0, banana = 62.0, flores = 40.0}
const SOMBRA := ["banana"]
const MEDIO := 130.0
const MEDIO_LEVE := 62.0
## espécies que continuam como cartão ao longe, na ordem do shader far_tree
const LONGE := ["tree", "palm", "pine", "arau", "bush"]
## cores de florada guardadas em custom.y como índice/8: ipê-amarelo, ipê-roxo, flamboyant, jacarandá, ipê-branco
const FLORADAS := 5

const FOLHA := Rect2(0, 0, 512, 512)
const MIUDA := Rect2(512, 0, 256, 256)
const FLOR := Rect2(768, 0, 256, 256)
const CAPIM := Rect2(512, 256, 256, 256)
const PINHO := Rect2(768, 256, 256, 256)
const FRONDE := Rect2(0, 512, 1024, 256)
const COPA := Rect2(0, 768, 256, 256)
const COPA_T := Rect2(256, 768, 256, 256)
const BANANA := Rect2(0, 1024, 512, 256)
const PINUS := Rect2(512, 1024, 256, 512)
const MILHO := Rect2(768, 1024, 256, 512)
const CANA := Rect2(0, 1280, 256, 512)
const SECO := Rect2(256, 1280, 256, 256)
const SAMA := Rect2(512, 1536, 256, 256)
const FLORES := Rect2(768, 1536, 256, 256)
const ARAU := Rect2(0, 1792, 256, 256)
const MONST := Rect2(256, 1792, 256, 256)
const PINUS_T := Rect2(512, 1792, 256, 256)
const MOITA := Rect2(768, 1792, 256, 256)

const LOBOS := [[Vector3(0.1, 4.7, 0), 1.9], [Vector3(1.35, 5.0, 0.5), 1.35], [Vector3(-1.2, 4.5, 0.8), 1.35], [Vector3(-0.4, 5.7, -0.7), 1.35], [Vector3(0.5, 4.3, -1.3), 1.25], [Vector3(0.3, 5.9, 0.7), 1.1]]
const CASCA := Color(0.34, 0.27, 0.205)

static func init(m: Dictionary) -> void:
	m.tree = _arvore(false)
	m.tree_hd = _arvore(true)
	m.palm = _palmeira(false)
	m.palm_hd = _palmeira(true)
	m.pine = _pinheiro(false)
	m.pine_hd = _pinheiro(true)
	m.arau = _araucaria(false)
	m.arau_hd = _araucaria(true)
	m.bush = _arbusto(false)
	m.bush_hd = _arbusto(true)
	m.grass = _tufo(CAPIM, 3, 0.95, 0.72, 0.55, Color(0.17, 0.25, 0.06), Mats.m.foliage)
	m.corn = _fileira(MILHO, 1.36, 2.72, Color(0.15, 0.24, 0.055))
	m.cane = _fileira(CANA, 1.40, 2.90, Color(0.19, 0.28, 0.085))
	m.seco = _tufo(SECO, 3, 1.9, 1.9, 0.25, Color(0.27, 0.22, 0.15), Mats.m.foliage)
	m.fern = _coroa(SAMA, 6, 1.0, 0.62, Color(0.10, 0.20, 0.045))
	m.monst = _coroa(MONST, 5, 1.25, 0.45, Color(0.075, 0.175, 0.045))
	m.flores = _tufo(FLORES, 3, 0.8, 0.62, 0.35, Color(0.85, 0.80, 0.78), Mats.m.foliage)
	m.banana = _bananeira()
	m.relva = _tufo(CAPIM, 3, 1.0, 1.0, 0.0, Color.WHITE, null)

static func _uv(c: Rect2, u: float, v: float) -> Vector2:
	var g := signf(c.size.y)
	return Vector2(c.position.x + 1.0 + u * (c.size.x - 2.0), c.position.y + g + v * (c.size.y - 2.0 * g)) / 1024.0

## quadrado do atlas: centro, meio vetor para a direita e meio vetor para cima. A normal sai do centro da copa, como num volume
static func _carta(b: MB, o: Vector3, r: Vector3, up: Vector3, c: Rect2, copa: Vector3, wind := 0.4, flor := 1.0, sobe := 0.25) -> void:
	b.u2 = Vector2(wind, flor)
	var i := b.v.size()
	for q: Array in [[-r - up, 0.0, 1.0], [r - up, 1.0, 1.0], [r + up, 1.0, 0.0], [-r + up, 0.0, 0.0]]:
		var p: Vector3 = o + q[0]
		b.vert(p, ((p - copa).normalized() + Vector3.UP * sobe).normalized(), _uv(c, q[1], q[2]))
	b.ix.append_array([i, i + 1, i + 2, i, i + 2, i + 3])

static func _galho(b: MB, a: Vector3, m: Vector3, z: Vector3, r0: float, r1: float, k: int) -> void:
	b.tube(a, m, r0, lerpf(r0, r1, 0.5), k, false)
	b.tube(m, z, lerpf(r0, r1, 0.5), r1, k, false)

static func _arvore(hd: bool) -> ArrayMesh:
	var b := MB.new()
	var r := RandomNumberGenerator.new()
	r.seed = 5
	b.col = MB.mat(CASCA, MB.CASCA)
	var kk := 8 if hd else 5
	b.loft([MB.ring(Vector3.ZERO, 0.36, 0.36, kk), MB.ring(Vector3(0.02, 0.35, 0), 0.25, 0.25, kk), MB.ring(Vector3(0.10, 1.7, 0.04), 0.20, 0.20, kk), MB.ring(Vector3(0.12, 3.2, 0.0), 0.16, 0.16, kk), MB.ring(Vector3(0.1, 4.6, 0), 0.07, 0.07, kk)], true, false)
	if hd:
		for l: Array in LOBOS.slice(1):
			var z: Vector3 = l[0]
			var a := Vector3(0.11, 2.3 + z.y * 0.16, 0.02)
			_galho(b, a, a.lerp(z, 0.5) + Vector3(0, -0.25, 0), z, 0.10, 0.03, 5)
	var cen := Vector3(0.1, 4.5, 0)
	var total := 0.0
	for l: Array in LOBOS: total += l[1] * l[1]
	for l: Array in LOBOS:
		var o: Vector3 = l[0]
		var raio: float = l[1]
		var n := roundi((64.0 if hd else 18.0) * raio * raio / total)
		for q in n:
			var y := 1.0 - 1.8 * (q + 0.5) / n
			var a := q * 2.39996 + o.x * 3.0
			var h := sqrt(maxf(1.0 - y * y, 0.0))
			var d := Vector3(cos(a) * h, y, sin(a) * h)
			var j := Vector3(r.randf() - 0.5, r.randf() - 0.5, r.randf() - 0.5)
			var ramo := hd and q % 5 != 0 # ponta de galho: leque de folhas que nasce dentro da copa e aponta para fora, caindo
			var p := o + Vector3(d.x, d.y * 0.8, d.z) * raio * (0.50 if ramo else (0.68 if hd else 0.62))
			var fora := clampf((p + d * 0.4 - cen).length() / 2.7, 0.0, 1.0)
			b.col = Color(0.115, 0.205, 0.048).lerp(Color(0.185, 0.285, 0.072), r.randf() * 0.6 + d.y * 0.4 + 0.1) * (0.52 + 0.48 * fora) * (0.86 + 0.14 * clampf(d.y + 0.5, 0.0, 1.0))
			b.col.a = 1.0
			if ramo:
				var s := (0.98 + raio * 0.16) * r.randf_range(0.85, 1.15)
				var up := (d + j * 0.9 - Vector3(0, 0.22, 0)).normalized()
				var lado := up.cross(d.cross(j + Vector3(0.01, 0.6, 0.0)).normalized().lerp(d, 0.25)).normalized()
				# meia célula: o miolo da roseta fica na base do leque
				var meia := Rect2(FOLHA.position, Vector2(512, 262)) if q % 2 == 0 else Rect2(FOLHA.position + Vector2(0, 512), Vector2(512, -262))
				_carta(b, p + up * s * 0.5, lado * s * 0.98, up * s * 0.5, meia, cen, 0.45, 2.0)
				continue
			var s := (0.86 if hd else 1.36) * (0.72 + raio * 0.18) * r.randf_range(0.9, 1.14)
			var nn := (d + j * 0.7).normalized()
			if not hd and q % 3 == 2: nn = d.cross(j).normalized() # cartas de perfil dão corpo à silhueta
			var t := nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized().rotated(nn, r.randf() * TAU)
			_carta(b, p, t * s, nn.cross(t) * s, FOLHA, cen, 0.45, 2.0)
	return b.commit(Mats.m.foliage)

static func _palmeira(hd: bool) -> ArrayMesh:
	var b := MB.new()
	var kk := 7 if hd else 5
	var trn := 12 if hd else 4
	var rs := []
	for i in trn:
		var t := float(i) / (trn - 1)
		var r := lerpf(0.24, 0.13, t) * (1.45 if i == 0 else 1.0) + (0.018 if hd and i % 2 == 0 else 0.0)
		rs.append(MB.ring(Vector3(1.1 * t * t, 7.4 * t, 0), r, r, kk))
	b.col = MB.mat(Color(0.40, 0.33, 0.26), MB.CASCA)
	b.loft(rs, true, false)
	var top := Vector3(1.1, 7.4, 0)
	if hd:
		b.col = Color(0.30, 0.20, 0.07)
		for q in 5:
			var a := TAU * q / 5.0 + 0.4
			b.ball(top + Vector3(cos(a) * 0.25, -0.26, sin(a) * 0.25), Vector3(0.14, 0.17, 0.14), 6, 4)
	var nf := 19 if hd else 13
	var seg := 6 if hd else 3
	for f in nf:
		var a := f * 2.39996
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		var up := 0.95 - 1.55 * ((f + 0.5) / nf)
		var velha := clampf((-up - 0.38) * 5.0, 0.0, 1.0)
		var pts := PackedVector3Array()
		for s in seg + 1:
			var t := float(s) / seg
			pts.append(top + d * 4.2 * t * (1.0 - 0.14 * t) + Vector3.UP * (up * 3.2 * t - (1.32 + up * 1.08) * t * t))
		for lado: float in ([-1.0, 1.0] if hd else [0.0]):
			var base := b.v.size()
			for s in seg + 1:
				var t := float(s) / seg
				var tg := (pts[mini(s + 1, seg)] - pts[maxi(s - 1, 0)]).normalized()
				var nn := tg.cross(side)
				if nn.y < 0.0: nn = -nn
				var w := 0.68
				var cai := Vector3.UP * -0.24 * sin(PI * minf(0.86 * t + 0.13, 1.0))
				b.col = Color(0.105, 0.185, 0.042).lerp(Color(0.215, 0.300, 0.082), t).lerp(Color(0.33, 0.25, 0.10), velha) * (0.78 + 0.22 * clampf(up + 0.7, 0.0, 1.0))
				b.col.a = 1.0
				b.u2 = Vector2(t * 0.95, 1.0)
				if hd:
					b.vert(pts[s], nn, _uv(FRONDE, t, 0.5))
					b.vert(pts[s] + side * lado * w + cai, (nn + side * lado * 0.45).normalized(), _uv(FRONDE, t, 0.5 + lado * 0.5))
				else:
					b.vert(pts[s] - side * w + cai * 0.6, (nn - side * 0.45).normalized(), _uv(FRONDE, t, 0.0))
					b.vert(pts[s] + side * w + cai * 0.6, (nn + side * 0.45).normalized(), _uv(FRONDE, t, 1.0))
			for s in seg:
				var i := base + s * 2
				b.ix.append_array([i, i + 1, i + 3, i, i + 3, i + 2])
	return b.commit(Mats.m.foliage)

static func _pinheiro(hd: bool) -> ArrayMesh:
	var b := MB.new()
	b.col = MB.mat(Color(0.30, 0.22, 0.165), MB.CASCA)
	b.tube(Vector3(0, -0.1, 0), Vector3(0, 8.4 if hd else 3.0, 0), 0.24, 0.05 if hd else 0.18, 7 if hd else 4, false)
	var c0 := Color(0.052, 0.112, 0.042)
	var c1 := Color(0.105, 0.185, 0.062)
	if hd:
		for w in 11:
			var t := w / 10.0
			var y := 1.35 + 7.0 * t
			var L := lerpf(2.45, 0.55, pow(t, 0.85))
			var n := 8 - int(t * 3.0)
			for q in n:
				var a := TAU * q / n + w * 0.9
				var d := Vector3(cos(a), 0, sin(a))
				var side := Vector3(-d.z, 0, d.x)
				var o := Vector3(0, y, 0)
				var z := o + d * L + Vector3(0, L * lerpf(-0.42, 0.25, t), 0)
				var tg := (z - o) * 0.5
				b.col = c0.lerp(c1, 0.25 + 0.6 * t + 0.15 * sin(q * 2.3))
				b.u2 = Vector2(0.25, 1)
				var i := b.v.size()
				var nn := (Vector3.UP * 0.8 + d * 0.6).normalized()
				var g := side * L * 0.5
				b.vert(o - g, (nn - side * 0.3).normalized(), _uv(PINHO, 0, 0))
				b.vert(o + g, (nn + side * 0.3).normalized(), _uv(PINHO, 0, 1))
				b.vert(o + tg * 2.0 + g - Vector3(0, L * 0.12, 0), (nn + side * 0.3).normalized(), _uv(PINHO, 1, 1))
				b.vert(o + tg * 2.0 - g - Vector3(0, L * 0.12, 0), (nn - side * 0.3).normalized(), _uv(PINHO, 1, 0))
				b.ix.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
		b.col = c1
		for a: float in [0.3, 1.87]: _carta(b, Vector3(0, 8.45, 0), Vector3(cos(a), 0, sin(a)) * 0.45, Vector3(0, 0.75, 0), Rect2(PINUS.position, Vector2(256, 200)), Vector3(0, 7.5, 0), 0.25)
	else:
		b.col = c0.lerp(c1, 0.55)
		for q in 3:
			var a := PI * q / 3.0
			_carta(b, Vector3(0, 4.51, 0), Vector3(cos(a), 0, sin(a)) * 2.35, Vector3(0, 4.7, 0), PINUS, Vector3(0, 2.5, 0), 0.25)
		for q in 3:
			var s := 2.3 - q * 0.6
			_carta(b, Vector3(0, 2.0 + q * 2.0, 0), Vector3(cos(q), 0, sin(q)) * s, Vector3(-sin(q), 0, cos(q)) * s, PINUS_T, Vector3(0, q * 2.0 - 2.0, 0), 0.2)
	return b.commit(Mats.m.foliage)

static func _araucaria(hd: bool) -> ArrayMesh:
	var b := MB.new()
	b.col = MB.mat(Color(0.32, 0.24, 0.18), MB.CASCA)
	b.tube(Vector3(0, -0.1, 0), Vector3(0, 9.4, 0), 0.30, 0.13, 8 if hd else 5, false)
	var c := Color(0.070, 0.140, 0.052)
	if hd:
		for q in 15: # galhos em candelabro com um tufo na ponta
			var a := q * 2.39996
			var d := Vector3(cos(a), 0, sin(a))
			var L := 3.3 - 1.9 * (q / 15.0)
			var y := 7.4 + 1.9 * (q / 15.0)
			var z := Vector3(0, y + 0.95, 0) + d * L
			b.u2 = Vector2.ZERO
			b.col = MB.mat(Color(0.30, 0.23, 0.17), MB.CASCA)
			_galho(b, Vector3(0, y, 0), Vector3(0, y - 0.12, 0) + d * L * 0.6, z, 0.07, 0.03, 4)
			b.col = c * (0.85 + 0.35 * fmod(q * 0.37, 1.0))
			b.col.a = 1.0
			for e in 2: _carta(b, z + Vector3(0, 0.12 + e * 0.22, 0) - d * 0.2 * e, Vector3(cos(a + e), 0.12, sin(a + e)) * 0.95, Vector3(-sin(a + e), 0.10, cos(a + e)) * 0.95, PINUS_T, z - Vector3(0, 1.2, 0), 0.3)
			_carta(b, z + Vector3(0, 0.25, 0), Vector3(-d.z, 0, d.x) * 0.85, Vector3(0, 0.55, 0), MIUDA, z - Vector3(0, 0.6, 0), 0.3)
	else:
		b.col = c
		for q in 2:
			var a := PI * 0.5 * q + 0.3
			_carta(b, Vector3(0, 7.7, 0), Vector3(cos(a), 0, sin(a)) * 3.8, Vector3(0, 3.8, 0), ARAU, Vector3(0, 6.0, 0), 0.25)
		for q in 2: _carta(b, Vector3(0, 8.6 + q * 0.8, 0), Vector3(cos(q), 0, sin(q)) * (3.2 - q), Vector3(-sin(q), 0, cos(q)) * (3.2 - q), PINUS_T, Vector3(0, 5.0, 0), 0.25)
	return b.commit(Mats.m.foliage)

static func _arbusto(hd: bool) -> ArrayMesh:
	var b := MB.new()
	var cen := Vector3(0, 0.15, 0)
	if hd:
		var r := RandomNumberGenerator.new()
		r.seed = 9
		for q in 15:
			var y := 1.0 - 1.05 * (q + 0.5) / 15.0
			var a := q * 2.39996
			var h := sqrt(1.0 - y * y)
			var d := Vector3(cos(a) * h, y, sin(a) * h)
			var nn := (d + Vector3(r.randf() - 0.5, r.randf() - 0.5, r.randf() - 0.5) * 0.8).normalized()
			var t := nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized().rotated(nn, r.randf() * TAU)
			var s := r.randf_range(0.42, 0.54)
			b.col = Color(0.095, 0.185, 0.045).lerp(Color(0.165, 0.265, 0.070), r.randf()) * (0.7 + 0.3 * y)
			b.col.a = 1.0
			_carta(b, Vector3(0, 0.22, 0) + Vector3(d.x * 0.55, d.y * 0.62, d.z * 0.55), t * s, nn.cross(t) * s, MIUDA, cen, 0.12, 2.0 if q % 2 == 0 else 1.0)
	else:
		b.col = Color(0.125, 0.220, 0.058)
		for q in 3:
			var a := PI * q / 3.0
			_carta(b, Vector3(0, 0.45, 0), Vector3(cos(a), 0, sin(a)) * 0.9, Vector3(0, 0.9, 0), MOITA, cen, 0.10, 2.0 if q == 0 else 1.0)
	return b.commit(Mats.m.foliage)

## quadros cruzados com a base no chão
static func _tufo(c: Rect2, n: int, w: float, h: float, wind: float, col: Color, mat: Material) -> ArrayMesh:
	var b := MB.new()
	b.col = col
	for q in n:
		var a := PI * q / n + 0.2
		var d := Vector3(cos(a), 0, sin(a))
		var o := Vector3(-d.z, 0, d.x) * w * 0.10 * (q - 1)
		var i := b.v.size()
		for e: Array in [[-0.5, 0.0], [0.5, 0.0], [0.5, 1.0], [-0.5, 1.0]]:
			b.u2 = Vector2(wind * e[1], 1.0)
			b.vert(o + d * e[0] * w + Vector3(0, e[1] * h, 0) + Vector3(-d.z, 0, d.x) * e[1] * h * 0.12, Vector3(d.x * e[0], 1.4, d.z * e[0]).normalized(), _uv(c, e[0] + 0.5, 1.0 - e[1]))
		b.ix.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	return b.commit(mat)

## trecho de 3,9 m de uma linha de plantio
static func _fileira(c: Rect2, w: float, h: float, col: Color) -> ArrayMesh:
	var b := MB.new()
	for q in 6:
		var a := (0.16 if q < 3 else 1.25) * (1.0 if q % 2 == 0 else -1.0)
		var d := Vector3(cos(a), 0, sin(a))
		var o := Vector3((q % 3 - 1) * 1.3 + (0.0 if q < 3 else 0.62), 0, 0.06 * (q % 2))
		var hh := h * (1.0 - 0.07 * (q % 3))
		var i := b.v.size()
		b.col = col * (0.9 + 0.07 * (q % 4))
		b.col.a = 1.0
		for e: Array in [[-0.5, 0.0], [0.5, 0.0], [0.5, 1.0], [-0.5, 1.0]]:
			b.u2 = Vector2(0.55 * e[1], 1.0)
			b.vert(o + d * e[0] * w + Vector3(0, e[1] * hh, 0), Vector3(d.x * e[0], 0.9, d.z * e[0] + 0.2).normalized(), _uv(c, e[0] + 0.5, 1.0 - e[1]))
		b.ix.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	return b.commit(Mats.m.foliage)

## folhas que saem do chão em roda: samambaia e costela-de-adão
static func _coroa(c: Rect2, n: int, s: float, abre: float, col: Color) -> ArrayMesh:
	var b := MB.new()
	for q in n:
		var a := q * 2.39996
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		var t := abre * (0.55 + 0.45 * float(q) / n)
		var up := (Vector3.UP * cos(t) + d * sin(t)) * s * (0.8 + 0.2 * float(q % 3))
		b.col = col * (0.8 + 0.1 * (q % 4))
		b.col.a = 1.0
		var i := b.v.size()
		for e: Array in [[-0.5, 0.0], [0.5, 0.0], [0.5, 1.0], [-0.5, 1.0]]:
			b.u2 = Vector2(0.22 * e[1], 1.0)
			b.vert(d * 0.05 + side * e[0] * s + up * e[1], (Vector3.UP + d * 0.5 + side * e[0]).normalized(), _uv(c, e[0] + 0.5, 1.0 - e[1]))
		b.ix.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	return b.commit(Mats.m.foliage)

static func _bananeira() -> ArrayMesh:
	var b := MB.new()
	for tr: Array in [[Vector3.ZERO, 1.0], [Vector3(0.75, 0, 0.35), 0.68]]:
		var e: float = tr[1]
		b.xf = Transform3D(Basis.from_scale(Vector3.ONE * e), tr[0])
		b.u2 = Vector2.ZERO
		b.col = MB.mat(Color(0.30, 0.32, 0.14), MB.CASCA)
		b.tube(Vector3.ZERO, Vector3(0.05, 2.3, 0), 0.17, 0.10, 7, false)
		for f in 8:
			var a := f * 2.39996 + e * 3.0
			var d := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-d.z, 0, d.x)
			var up := 1.25 - 0.95 * (f / 7.0)
			var base := b.v.size()
			for s in 4:
				var t := s / 3.0
				var p := Vector3(0.05, 2.2, 0) + d * 2.1 * t * (1.0 - 0.1 * t) + Vector3.UP * (up * 2.1 * t - (0.75 + up * 0.75) * t * t)
				var nn := (Vector3.UP + d * (t - 0.4)).normalized()
				b.col = Color(0.115, 0.215, 0.050).lerp(Color(0.21, 0.31, 0.085), t)
				b.u2 = Vector2(t * 0.7, 1.0)
				for l: float in [-1.0, 1.0]: b.vert(p + side * l * 0.40 + Vector3(0, 0.06, 0), (nn + side * l * 0.25).normalized(), _uv(BANANA, t, 0.5 + l * 0.5))
			for s in 3:
				var i := base + s * 2
				b.ix.append_array([i, i + 1, i + 3, i, i + 3, i + 2])
	return b.commit(Mats.m.foliage)
