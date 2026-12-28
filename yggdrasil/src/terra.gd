class_name Terra
## Geografia deterministica de 44 x 44 km: 12 reinos, ~2400 terras com nome proprio, estradas, lagos, penhascos e lugares.
const MEIO := 22000.0; const CEL := 900.0; const LOTE := 160.0; const FENDA := 26000.0
static var n1: FastNoiseLite; static var n2: FastNoiseLite; static var n3: FastNoiseLite; static var n4: FastNoiseLite; static var nw: FastNoiseLite
static var centros: Array[Vector2] = []
static var fixos := {}         # lote -> lugar da historia (somente leitura depois de criado)
static var fenda_b := 0; static var fenda_s := 1
static func _n(s: int, f: float, o := 2) -> FastNoiseLite: var n := FastNoiseLite.new(); n.seed = s; n.frequency = f; n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n.fractal_type = FastNoiseLite.FRACTAL_FBM if o > 1 else FastNoiseLite.FRACTAL_NONE; n.fractal_octaves = o; return n
static func inicia() -> void:
	if n1: return
	n1 = _n(11, 1.0 / 34.0); n2 = _n(23, 1.0 / 78.0, 3); n3 = _n(37, 1.0 / 105.0, 3); n4 = _n(41, 1.0 / 430.0, 2); nw = _n(53, 1.0 / 240.0, 2)
	centros = [Vector2.ZERO]
	for i in 4: var a := TAU * i / 4.0 + .5; centros.append(Vector2(cos(a), sin(a)) * 9200.0)
	for i in 7: var a := TAU * i / 7.0 + .2; centros.append(Vector2(cos(a), sin(a)) * 17600.0)
	for i in 12:
		centros[i] = (centros[i] / LOTE).floor() * LOTE + Vector2(80, 80); var c := lote(centros[i]); fixos[c] = {t = "vila", b = i, r = 27.0, p = centros[i]}
		# lugares de historia ao redor do acampamento de cada reino
		var k := 0
		for d in [[2,0,"busca"],[1,2,"busca"],[-1,2,"busca"],[-2,-1,"defesa"],[0,-3,"chefe"]]: fixos[c + Vector2i(d[0], d[1])] = {t = d[2], b = i, i = k, r = 26.0 if d[2] == "chefe" else 15.0, p = centros[i] + Vector2(d[0], d[1]) * LOTE}; k += 1
static func hs(x: int, y: int, s := 0) -> float:
	var h := (x * 374761393 + y * 668265263 + s * 1274126177) & 0x7fffffff; h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff; h = ((h ^ (h >> 11)) * 668265263) & 0x7fffffff; return float((h ^ (h >> 15)) & 0xffffff) / 16777216.0
static func lote(p: Vector2) -> Vector2i: return Vector2i(int(floor(p.x / LOTE)), int(floor(p.y / LOTE)))
static func reino(p: Vector2) -> int:
	var m := 1e18; var r := 0
	for i in 12: var d := centros[i].distance_squared_to(p); if d < m: m = d; r = i
	return r
## celula de terra: posicao, reino, bioma (as vezes o eco de outro reino) e temperamento
static func cel(x: int, y: int) -> Dictionary:
	var p := Vector2((x + .15 + .7 * hs(x, y, 1)) * CEL, (y + .15 + .7 * hs(x, y, 2)) * CEL); var re := reino(p); var b := re
	if centros[re].distance_to(p) > 1300.0 and hs(x, y, 3) < .24: b = int(hs(x, y, 4) * 12.0)
	return {p = p, re = re, b = b, dens = .45 + 1.1 * hs(x, y, 5), mat = hs(x, y, 6), ru = hs(x, y, 7), x = x, y = y}
static func cels(p: Vector2) -> Array:
	var cx := int(floor(p.x / CEL)); var cy := int(floor(p.y / CEL)); var o := []
	for y in range(cy - 1, cy + 2): for x in range(cx - 1, cx + 2): o.append(cel(x, y))
	return o
static func cel_em(p: Vector2) -> Dictionary:
	if p.x > FENDA: return {p = p, re = fenda_b, b = fenda_b, dens = 1.2, mat = .7, ru = .5, x = 0, y = 0}
	var q := dobra(p); var m := 1e18; var r := {}
	for c in cels(q): var d: float = c.p.distance_squared_to(q); if d < m: m = d; r = c
	return r
static func dobra(p: Vector2) -> Vector2: return p + Vector2(nw.get_noise_2d(p.x, p.y), nw.get_noise_2d(p.x + 700, p.y - 300)) * 130.0
static func nome(c: Dictionary) -> String: return "%s %s" % [MD.TERRAS_A[int(hs(c.x, c.y, 8) * MD.TERRAS_A.size())], MD.TERRAS_B[int(hs(c.x, c.y, 9) * MD.TERRAS_B.size())]]
const TIPOS := [["ruina",16],["campo",14],["cemiterio",8],["santuario",7],["mercador",5],["fenda",6],["raizv",5],["obeliscos",6],["nemesis",6],["memoria",12],["caravana",6],["juramento",6],["poco",4],["tita",5],["laminas",4],["jardim",6],["vazio",10]]
static func lugar(c: Vector2i) -> Dictionary:
	if fixos.has(c): return fixos[c]
	if absi(c.x) > 137 or absi(c.y) > 137: return {t = "vazio", r = 0.0, p = Vector2.ZERO}
	var h := hs(c.x, c.y, 21) * 126.0; var t := "vazio"
	for e in TIPOS: h -= e[1]; if h < 0: t = e[0]; break
	return {t = t, r = 0.0 if t == "vazio" else 13.0 + 7.0 * hs(c.x, c.y, 22), p = Vector2((c.x + .3 + .4 * hs(c.x, c.y, 23)) * LOTE, (c.y + .3 + .4 * hs(c.x, c.y, 24)) * LOTE), s = hs(c.x, c.y, 25)}
## [altura, penhasco, agua, estrada]
static func ponto(x: float, z: float) -> Vector4:
	if x > FENDA:
		var c := Vector2(FENDA + 4000.0, 0); var d := c.distance_to(Vector2(x, z)); var k := n2.get_noise_2d(x * 1.6 + fenda_s * 91.0, z * 1.6 - fenda_s * 57.0); var pn := maxf(smoothstep(.10, .20, k), smoothstep(100.0, 118.0, d)); pn *= smoothstep(12.0, 20.0, d)
		return Vector4(n1.get_noise_2d(x, z) * .25 + pn * (4.5 + 2.0 * n1.get_noise_2d(z, x)), pn, 0.0, 0.0)
	var es := 1.0 - smoothstep(.010, .026, absf(n4.get_noise_2d(x, z))); var pl := es; var L := lugar(Vector2i(int(floor(x / LOTE)), int(floor(z / LOTE))))
	if L.r > 0.0: pl = maxf(pl, 1.0 - smoothstep(L.r, L.r + 9.0, L.p.distance_to(Vector2(x, z))))
	var pe := smoothstep(.27, .34, n2.get_noise_2d(x, z)) * (1.0 - pl); var ag := smoothstep(.30, .42, n3.get_noise_2d(x, z)) * (1.0 - pl); var bd := maxf(absf(x), absf(z)); if bd > MEIO - 60.0: pe = maxf(pe, smoothstep(MEIO - 60.0, MEIO - 20.0, bd))
	ag *= 1.0 - pe; var b := n1.get_noise_2d(x, z)
	return Vector4(b * .26 + pe * (3.6 + 2.6 * n1.get_noise_2d(z * .7, x * .7)) - ag * 2.0, pe, ag, es)
