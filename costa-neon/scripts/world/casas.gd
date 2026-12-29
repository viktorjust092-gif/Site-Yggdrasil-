class_name Casas
## Bairros: quadras com fileiras de casas viradas para a rua, casario colonial, prédios baixos, comércio de esquina,
## igreja na praça, campo de várzea e comunidades de encosta. Escreve em um ChunkData; roda em thread.

enum { MURO, JARDIM, CASARIO, DENSO, MODERNO }

const TELHA: Array[Color] = [Color("a8452a"), Color("93391f"), Color("b5613c"), Color("7c4a35"), Color("9a5a44"), Color("6d6763")]
const PORTA: Array[Color] = [Color("5a3418"), Color("2f5d50"), Color("7a2a22"), Color("28456b"), Color("d9d2c4"), Color("3a2a22")]
const BARRA: Array[Color] = [Color("28568f"), Color("8c3a2a"), Color("d0a23a"), Color("4a4a52"), Color("3f7a58")]
const VIVO: Array[Color] = [Color("e8604c"), Color("f2b134"), Color("2fa39a"), Color("e0709a"), Color("f4ecd8"), Color("4f9fd4"), Color("d98e4a"), Color("8abf6a"), Color("c96fb4"), Color("f0d860")]
const BARRACO: Array[Color] = [Color("a8583c"), Color("b4694a"), Color("9c5238"), Color("c9c0b0"), Color("e9b44c"), Color("5fa8a0"), Color("d8788a"), Color("6f9fc8"), Color("b8b2a6"), Color("7fb06a")]

# ---------------------------------------------------------------- referencial da fachada: u ao longo da rua, v para dentro do lote
## caixa no referencial (fc = meio da testada, g = para a rua)
static func bx(c: ChunkData, fc: Vector2, g: Vector2, u: float, v: float, y: float, s: Vector3, col: Color, mode: int, solid := false, style := 0.25, extra := 0.0, sd := -1.0) -> void:
	var p := fc + Vector2(-g.y, g.x) * u - g * v
	var z := s if absf(g.y) > 0.5 else Vector3(s.z, s.y, s.x)
	c.box(c._w(p.x, p.y, y), z, col, mode, solid, 0.0, style, extra, sd)

static func at(c: ChunkData, fc: Vector2, g: Vector2, u: float, v: float, y := 0.12) -> Vector3:
	var p := fc + Vector2(-g.y, g.x) * u - g * v
	return c._w(p.x, p.y, y)

## +Z local da peça aponta para a rua
static func yaw_of(g: Vector2) -> float: return atan2(g.x, g.y)

## semente da fachada que cai na faixa de material pedida (reboco, azulejo, tijolo, concreto, pedra)
static func seed_mat(r: RandomNumberGenerator, a: float, b: float) -> float: return (r.randi() % 7 + r.randf_range(a, b)) / 7.77
static func reboco(r: RandomNumberGenerator) -> float: return seed_mat(r, 0.02, 0.40)

## portas e vãos cegos do térreo, lidos pelo shader: face da rua, célula da porta (7 = nenhuma) e máscara de células sem janela
static func furos(g: Vector2, porta: int, cegas: int) -> float:
	var face := (0 if g.x > 0.0 else 1) if absf(g.x) > 0.5 else (2 if g.y > 0.0 else 3)
	return 1.0 + face + 4.0 * porta + 32.0 * cegas

## quantas janelas o shader desenha numa face de largura w
static func celas(w: float, style: float) -> int: return maxi(1, int(w / (2.6 + style * 1.6)))

## u do centro da célula i (o shader conta no sentido crescente do eixo do mundo)
static func cel_u(g: Vector2, w: float, n: int, i: int) -> float:
	var s := (i + 0.5) / n * w - w * 0.5
	return s * (-g.y if absf(g.y) > 0.5 else g.x)

static func roof(c: ChunkData, fc: Vector2, g: Vector2, u: float, v: float, y: float, w: float, d: float, h: float, kind: String, col: Color, turn := false) -> void:
	var a := yaw_of(g) + (PI * 0.5 if turn else 0.0)
	var s := Vector3(d, h, w) if turn else Vector3(w, h, d)
	c.roof(kind, at(c, fc, g, u, v, y), a, s, col)

# ---------------------------------------------------------------- quadra
static func estilo(c: ChunkData) -> int:
	var r := c.rng.randf()
	var q := Terra.town_at(c.o)
	if q < 0: # Jardim Tucano e beiras da capital
		return JARDIM if r < 0.45 else (MODERNO if r < 0.72 else (MURO if r < 0.9 else DENSO))
	var t: Dictionary = Terra.towns[q]
	var k: float = Terra.trank[Vector2i(c.cx, c.cz)]
	if q % 3 == 1 and k < 0.55 and r < 0.8: return CASARIO
	match t.st:
		MapData.D.CENTRO: return DENSO if r < 0.62 - k * 0.5 else (MURO if r < 0.85 else MODERNO)
		MapData.D.ORLA: return MODERNO if r < 0.34 else (JARDIM if r < 0.6 else (MURO if r < 0.85 else DENSO))
		MapData.D.PORTO: return DENSO if r < 0.3 else (MURO if r < 0.86 else CASARIO)
	return MURO if r < 0.55 else (JARDIM if r < 0.75 else (CASARIO if r < 0.88 else DENSO))

## f aponta para as ruas principais; far.x/far.y = 1 quando há rua secundária do outro lado do lote
static func quadra(c: ChunkData, ce: Vector2, f: Vector2, hs: Vector2, far: Vector2) -> void:
	var r := c.rng
	var ax := r.randi() % 2
	if far.x > 0.0 and far.y == 0.0: ax = 0
	elif far.y > 0.0 and far.x == 0.0: ax = 1
	var g := Vector2(f.x, 0) if ax == 0 else Vector2(0, f.y)
	var d := hs.x if ax == 0 else hs.y
	var w := (hs.y if ax == 0 else hs.x) * 2.0
	var st := estilo(c)
	fileira(c, ce + g * d, g, w, d, st)
	if (far.x if ax == 0 else far.y) > 0.0: fileira(c, ce - g * d, -g, w, d, st)
	elif c.flat_city: # fundos sem rua: chácara com pomar
		for k in 7:
			var p := ce - g * (d * r.randf_range(0.25, 0.9)) + Vector2(-g.y, g.x) * w * r.randf_range(-0.46, 0.46)
			if k < 5: c.tree(c._w(p.x, p.y, 0.1), r.randf_range(0.8, 1.15))
			else: c.palm(c._w(p.x, p.y, 0.1))
	else: fileira(c, ce - g * d * 0.1, g, w, d, st)

static func fileira(c: ChunkData, fc: Vector2, g: Vector2, w: float, d: float, st: int) -> void:
	var r := c.rng
	var alvo := 6.9 if st == CASARIO else (14.6 if st == DENSO and r.randf() < 0.5 else (14.0 if st == MODERNO else 10.9))
	var n := maxi(1, roundi(w / alvo))
	var lw := w / n
	var muro := VIVO[r.randi() % 10].lerp(Color("efe6d6"), 0.6)
	var t := Vector2(-g.y, g.x)
	var antes := c.fila
	c.filas += 1
	c.fila = c.filas
	for i in n:
		var u := (i + 0.5) * lw - w * 0.5
		var m := fc + t * u - g * d * 0.5
		if not c.fits(m.x, m.y, lw if g.y != 0.0 else d, d if g.y != 0.0 else lw):
			if c.fits(m.x, m.y, 4, 4): c.tree(c._w(m.x, m.y))
			continue
		var ponta := i == 0 or i == n - 1
		if st != JARDIM and st != MODERNO and ponta and r.randf() < 0.42: comercio(c, fc, g, u, lw, d)
		elif st == CASARIO: casario(c, fc, g, u, lw, d)
		elif st == DENSO and r.randf() < 0.7: predinho(c, fc, g, u, lw, d)
		elif r.randf() < 0.05: terreno(c, fc, g, u, lw, d)
		else: casa(c, fc, g, u, lw, d, st, muro)
	c.fila = antes

## quintal: árvore, piscina, varal, edícula ou horta
static func fundos(c: ChunkData, fc: Vector2, g: Vector2, u: float, lw: float, v0: float, d: float, st: int) -> void:
	var r := c.rng
	var esp := d - v0
	if esp < 3.5: return
	var k := r.randf()
	var vm := (v0 + d) * 0.5
	if st == MODERNO and esp > 5.0 and k < 0.75 or (k < 0.13 and esp > 5.5):
		bx(c, fc, g, u, vm, 0.04, Vector3(minf(lw - 2.0, 8.4), 0.16, minf(esp - 1.0, 5.2)), Color("efe8da"), 1)
		bx(c, fc, g, u, vm, 0.09, Vector3(minf(lw - 3.4, 6.8), 0.16, minf(esp - 2.4, 3.4)), Color.WHITE, 6)
		c.prop("umbrella", at(c, fc, g, u + lw * 0.32, vm), r.randf() * TAU)
	elif k < 0.34 and esp > 4.0: # edícula
		bx(c, fc, g, u - lw * 0.18, d - 1.9, 0.1, Vector3(lw * 0.5, 2.5, 3.2), Color("d9cfc0"), 0, true, 0.0, 0.0, reboco(r))
		bx(c, fc, g, u - lw * 0.18, d - 1.9, 2.6, Vector3(lw * 0.5 + 0.7, 0.14, 3.9), Color("8f8a84"), 4)
	elif k < 0.55: c.kit("varal", at(c, fc, g, u, vm), yaw_of(g), Vector3.ONE, Color.WHITE)
	if k > 0.30:
		var q := at(c, fc, g, u + lw * r.randf_range(-0.36, 0.36), d - minf(esp * 0.4, 2.6), 0.1)
		if r.randf() < 0.3: c.palm(q, 0.85)
		else: c.tree(q, r.randf_range(0.6, 0.95))
		if r.randf() < 0.34: c.prop("banana", at(c, fc, g, u + lw * r.randf_range(-0.42, 0.42), d - 1.2, 0.1), r.randf() * TAU, r.randf_range(0.8, 1.1))
		if r.randf() < 0.5: c.prop(["monst", "fern"][r.randi() % 2], at(c, fc, g, u + lw * r.randf_range(-0.42, 0.42), d - 0.9, 0.1), r.randf() * TAU, r.randf_range(0.8, 1.2))

static func janelas(c: ChunkData, fc: Vector2, g: Vector2, u: float, v: float, y: float, w: float, h: float, style: float, furo: float, col: Color, tipo: String) -> void:
	var n := celas(w, style)
	var nf := maxi(1, int(h / 3.2))
	var porta := int((furo - 1.0) / 4.0) % 8 if furo > 0.0 else 7
	var cegas := int((furo - 1.0) / 32.0) if furo > 0.0 else 0
	var cs := Vector2(w / n, h / nf)
	var lo := Vector2(0.2 - style * 0.1, 0.26)
	var hi := Vector2(0.8 + style * 0.1, 0.84)
	var ya := yaw_of(g)
	for k in mini(nf, 8):
		for i in n:
			if k == 0 and (i == porta or (cegas >> i) & 1 == 1): continue
			c.kit(tipo, at(c, fc, g, u + cel_u(g, w, n, i), v, y + (k + (lo.y + hi.y) * 0.5) * cs.y), ya, Vector3((hi.x - lo.x) * cs.x, (hi.y - lo.y) * cs.y, 1.0), col)

static func casa(c: ChunkData, fc: Vector2, g: Vector2, u0: float, lw: float, d: float, st: int, muro: Color) -> void:
	var r := c.rng
	var lado := 1.0 if r.randf() < 0.5 else -1.0          # lado da garagem
	var gar := lw > 10.0 and r.randf() < (0.95 if st == MODERNO else 0.62)
	var folga := 0.5 if st == MURO else 1.1
	var wg := 3.2
	var w := (lw - folga - wg - 0.2) if gar else minf(lw - folga - 0.4, r.randf_range(7.6, 10.4))
	var u := u0 - lado * (lw * 0.5 - folga * 0.5 - w * 0.5 - 0.1) if gar else u0
	var ug := u + lado * (w + wg) * 0.5
	var dd := minf(r.randf_range(8.0, 11.6), d - 7.5)
	var sb := r.randf_range(3.6, 5.4)                       # recuo da frente
	var two := r.randf() < (0.8 if st == MODERNO else 0.40)
	var style := 0.9 if st == MODERNO else (0.0 if r.randf() < 0.6 else 0.3)
	var pal: Array[Color] = VIVO if r.randf() < 0.55 else ChunkData.PASTEL
	var col := c._pick(pal)
	if r.randf() < 0.30 or st == MODERNO: col = Color("f1ebdf").lerp(col, 0.12)
	var sd := reboco(r)
	var m := r.randf()
	if m > 0.90: sd = seed_mat(r, 0.63, 0.77)                 # tijolo à vista
	elif m > 0.84: sd = seed_mat(r, 0.44, 0.61)               # pastilha
	elif m > 0.79: sd = seed_mat(r, 0.91, 0.99)               # pedra
	var h := 3.2
	var n := celas(w, style)
	var di := r.randi() % n
	var fu := furos(g, di, 0)
	var ud := u + cel_u(g, w, n, di)
	var v := sb + dd * 0.5
	var cor_porta := PORTA[r.randi() % 6]
	bx(c, fc, g, u, v, 0.1, Vector3(w, h, dd), col, 0, true, style, fu, sd)
	var jt := "jan_grade" if st == MURO and r.randf() < 0.5 else ("jan_folha" if st != MODERNO and r.randf() < 0.5 else "jan")
	var jc := Color("f4f0e6") if r.randf() < 0.6 else cor_porta
	janelas(c, fc, g, u, sb, 0.1, w, h, style, fu, jc, jt)
	c.kit("porta", at(c, fc, g, ud, sb, 0.1), yaw_of(g), Vector3.ONE, cor_porta)
	var topo := 0.1 + h
	var tel := TELHA[r.randi() % 6]
	var laje := st == MODERNO or r.randf() < 0.22
	var d2 := dd
	var v2 := v
	if two:
		bx(c, fc, g, u, v, topo, Vector3(w + 0.24, 0.22, dd + 0.24), Color("e9e2d4"), 1)
		var rec := r.randf() < 0.45                             # terraço na frente do piso de cima
		d2 = dd * (0.72 if rec else 1.0)
		v2 = v + (dd - d2) * 0.5
		var col2 := col if r.randf() < 0.7 else Color("efe7d8")
		var w2 := w + (wg * 0.8 if st == MODERNO and gar else 0.0)
		var u2 := u + (lado * wg * 0.4 if st == MODERNO and gar else 0.0)
		bx(c, fc, g, u2, v2, topo + 0.2, Vector3(w2, h, d2), col2, 0, true, style, 0.0, sd)
		janelas(c, fc, g, u2, v2 - d2 * 0.5, topo + 0.2, w2, h, style, 0.0, jc, jt)
		if rec: grade(c, fc, g, u, sb + 0.12, topo + 0.2, w)
		elif r.randf() < 0.45 and st != MODERNO: # sacada
			bx(c, fc, g, u, sb - 0.55, topo + 0.02, Vector3(minf(w, 4.4), 0.16, 1.2), Color("e9e2d4"), 1)
			grade(c, fc, g, u, sb - 1.08, topo + 0.18, minf(w, 4.4))
		topo += 0.2 + h
		w = w2 if st == MODERNO else w
		u = u2 if st == MODERNO else u
	if laje:
		bx(c, fc, g, u, v2, topo, Vector3(w + (1.5 if st == MODERNO else 0.3), 0.32, d2 + (1.5 if st == MODERNO else 0.3)), Color("f3eee3"), 1)
		if r.randf() < 0.75: c.kit("caixa", at(c, fc, g, u + w * r.randf_range(-0.3, 0.3), v2 + d2 * 0.2, topo + 0.32), r.randf() * TAU, Vector3.ONE, Color.WHITE)
		if r.randf() < 0.35: c.kit("solar", at(c, fc, g, u - w * 0.18, v2 - d2 * 0.12, topo + 0.32), 0.0, Vector3.ONE, Color.WHITE)
	else:
		var quatro := r.randf() < 0.4
		roof(c, fc, g, u, v2, topo, w, d2, r.randf_range(1.5, 2.3), "roof4" if quatro else "roof", tel, not quatro and r.randf() < 0.4)
		if r.randf() < 0.45: c.kit("antena", at(c, fc, g, u + w * 0.4, v2 - d2 * 0.42, topo + 0.05), yaw_of(g) + r.randf_range(-0.6, 0.6), Vector3.ONE, Color.WHITE)
	if r.randf() < 0.5: c.kit("ar", at(c, fc, g, u + lado * -w * 0.5, sb + dd * r.randf_range(0.25, 0.7), 2.2), yaw_of(g) - lado * PI * 0.5, Vector3.ONE, Color.WHITE)
	if not two and st != MODERNO and r.randf() < 0.42: # varanda com telhadinho
		roof(c, fc, g, u, sb - 1.15, 2.75, w, 2.4, 0.8, "roof1", tel)
		for q: float in [-1.0, 1.0]: bx(c, fc, g, u + q * (w * 0.5 - 0.25), sb - 2.1, 0.1, Vector3(0.22, 2.7, 0.22), Color("efe7d8"), 1)
	if gar:
		var hg := 2.75
		if st == MODERNO and two: # vão livre sob o andar de cima
			bx(c, fc, g, ug, sb + dd - 2.5, 0.1, Vector3(wg, hg + 0.4, 5.0), col, 1, true)
			c.kit("portao", at(c, fc, g, ug, sb + dd - 5.05, 0.1), yaw_of(g), Vector3(2.7, 2.35, 1.0), Color("8a8f96"))
		else:
			bx(c, fc, g, ug, sb + 1.0 + 3.0, 0.1, Vector3(wg, hg, 6.0), col * 0.96, 1, true)
			bx(c, fc, g, ug, sb + 1.0 + 3.0, 0.1 + hg, Vector3(wg + 0.3, 0.2, 6.3), Color("e9e2d4"), 1)
			bx(c, fc, g, ug, sb + 0.98, 0.1, Vector3(2.6, 2.25, 0.08), Color("c9c6be") if r.randf() < 0.6 else cor_porta, 4)
		c.calco(fc, g, ug, 0.0, sb + 1.0, 2.8)
		if r.randf() < 0.28: c.parking.append([at(c, fc, g, ug, minf(sb * 0.5 + 0.3, 2.9), 0.12), yaw_of(g) + PI])
	c.calco(fc, g, ud, 0.0, sb, 1.2)
	# frente: muro com portões, sebe ou gramado
	if st == MURO:
		var hm := 1.05 if r.randf() < 0.4 else r.randf_range(1.7, 2.1)
		var cm := muro if r.randf() < 0.5 else c._pick(VIVO).lerp(Color("efe6d6"), 0.4)
		var a := u0 - lw * 0.5
		var b := u0 + lw * 0.5
		var vaos: Array[Vector2] = [Vector2(ud - 0.6, ud + 0.6)]
		if gar: vaos.append(Vector2(ug - 1.45, ug + 1.45))
		vaos.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
		for q in vaos:
			if q.x > a + 0.15: bx(c, fc, g, (a + q.x) * 0.5, 0.1, 0.05, Vector3(q.x - a, hm, 0.18), cm, 1, true)
			c.kit("portao", at(c, fc, g, (q.x + q.y) * 0.5, 0.1, 0.08), yaw_of(g), Vector3(q.y - q.x, minf(hm + 0.15, 2.0), 1.0), Color("2b2d33") if r.randf() < 0.6 else cor_porta)
			a = q.y
		if b > a + 0.15: bx(c, fc, g, (a + b) * 0.5, 0.1, 0.05, Vector3(b - a, hm, 0.18), cm, 1, true)
		bx(c, fc, g, u0 + lw * 0.5, d * 0.5, 0.05, Vector3(0.16, 1.9, d), muro, 1, true)
	else:
		for k in 3: c.prop("bush", at(c, fc, g, u0 + lw * r.randf_range(-0.42, 0.42), r.randf_range(0.8, 2.0), 0.1), r.randf() * TAU, r.randf_range(0.6, 1.1), Color(r.randf(), c.florada(0.35), 0, 1))
		for k in 3: c.prop(["flores", "flores", "monst"][k], at(c, fc, g, u0 + lw * r.randf_range(-0.42, 0.42), r.randf_range(0.6, 1.8), 0.1), r.randf() * TAU, r.randf_range(0.8, 1.2))
		if r.randf() < 0.5: bx(c, fc, g, u0 + lw * 0.5, d * 0.62, 0.05, Vector3(0.14, 1.7, d * 0.7), Color("e4dccb"), 1, true)
	if r.randf() < 0.4: c.kit("vaso", at(c, fc, g, ud + 1.1, sb - 0.35, 0.1), 0.0, Vector3.ONE, Color.WHITE)
	if r.randf() < (0.5 if st == JARDIM else 0.22): c.palm(at(c, fc, g, u0 - lado * lw * 0.36, 2.2, 0.1), 0.8)
	fundos(c, fc, g, u0, lw, sb + dd + 0.6, d, st)

static func grade(c: ChunkData, fc: Vector2, g: Vector2, u: float, v: float, y: float, w: float) -> void:
	var n := maxi(1, roundi(w / 1.5))
	for k in n: c.kit("grade", at(c, fc, g, u + ((k + 0.5) / n - 0.5) * w, v, y), yaw_of(g), Vector3(w / n, 1.0, 1.0), Color("24262c"))

## porta e janela coladas na calçada, cores vivas, barra pintada e telhado corrido
static func casario(c: ChunkData, fc: Vector2, g: Vector2, u: float, lw: float, d: float) -> void:
	var r := c.rng
	var two := r.randf() < 0.45
	var h := 3.7 * (2.0 if two else 1.0)
	var dd := minf(12.0, d - 5.0)
	var w := lw - 0.02
	var col := c._pick(VIVO)
	var n := celas(w, 0.0)
	var di := r.randi() % n
	var fu := furos(g, di, 0)
	bx(c, fc, g, u, 0.3 + dd * 0.5, 0.1, Vector3(w, h, dd), col, 0, true, 0.0, fu, reboco(r))
	bx(c, fc, g, u, 0.3, 0.1 + h - 0.3, Vector3(w, 0.3, 0.36), Color("fbf6ec"), 1)
	bx(c, fc, g, u, 0.28, 0.1, Vector3(w, 0.62, 0.08), BARRA[r.randi() % 5], 1)
	for q: float in [-1.0, 1.0]: bx(c, fc, g, u + q * (w * 0.5 - 0.14), 0.27, 0.1, Vector3(0.28, h, 0.1), Color("fbf6ec"), 1)
	var cp := PORTA[r.randi() % 4]
	c.kit("porta", at(c, fc, g, u + cel_u(g, w, n, di), 0.3, 0.1), yaw_of(g), Vector3(1.1, 1.12, 1.0), cp)
	janelas(c, fc, g, u, 0.3, 0.1, w, h, 0.0, fu, cp, "jan_folha")
	if two and r.randf() < 0.5:
		bx(c, fc, g, u, -0.12, 3.72, Vector3(w * 0.82, 0.14, 0.9), Color("e9e2d4"), 1)
		grade(c, fc, g, u, -0.5, 3.86, w * 0.82)
	roof(c, fc, g, u, 0.3 + dd * 0.5, 0.1 + h, w * 0.93, dd, 2.3, "roof", TELHA[r.randi() % 5])
	if r.randf() < 0.4: c.kit("luminaria", at(c, fc, g, u + w * 0.42, 0.22, 2.7), yaw_of(g), Vector3.ONE, Color.WHITE)
	fundos(c, fc, g, u, lw, dd + 1.0, d, CASARIO)

## prédio de três a cinco andares sem elevador
static func predinho(c: ChunkData, fc: Vector2, g: Vector2, u: float, lw: float, d: float) -> void:
	var r := c.rng
	var fl := r.randi_range(3, 5)
	var w := lw - 1.0
	var dd := minf(r.randf_range(13.0, 17.0), d - 3.5)
	var sb := 1.6
	var col := c._pick(ChunkData.TROPIC if r.randf() < 0.5 else ChunkData.PASTEL)
	var sd := reboco(r) if r.randf() < 0.55 else (seed_mat(r, 0.44, 0.61) if r.randf() < 0.6 else seed_mat(r, 0.63, 0.77))
	var h := fl * 3.2
	var style := 0.35
	var n := celas(w, style)
	var di := n / 2
	var fu := furos(g, di, 0)
	var v := sb + dd * 0.5
	bx(c, fc, g, u, v, 0.1, Vector3(w, h, dd), col, 0, true, style, fu, sd)
	c.kit("porta", at(c, fc, g, u + cel_u(g, w, n, di), sb, 0.1), yaw_of(g), Vector3(1.4, 1.05, 1.0), Color("3a3f48"))
	var claro := Color("f3eee3")
	if r.randf() < 0.65: # sacadas empilhadas
		var k0 := r.randi() % n
		for k in range(1, fl):
			for i in n:
				if (i + k0) % 2 == 1: continue
				var uu := u + cel_u(g, w, n, i)
				bx(c, fc, g, uu, sb - 0.55, 0.1 + k * 3.2, Vector3(w / n * 0.86, 0.16, 1.15), claro, 1)
				if k < 5: grade(c, fc, g, uu, sb - 1.07, 0.26 + k * 3.2, w / n * 0.86)
	else:
		for k in range(1, fl): bx(c, fc, g, u, sb - 0.02, k * 3.2, Vector3(w, 0.22, 0.2), claro, 1)
		janelas(c, fc, g, u, sb, 0.1, w, h, style, fu, claro, "jan")
	for q: float in [-1.0, 1.0]: bx(c, fc, g, u + q * (w * 0.5 - 0.1), v, 0.1 + h, Vector3(0.2, 0.9, dd), claro, 1)
	for q: float in [0.1, dd - 0.1]: bx(c, fc, g, u, sb + q, 0.1 + h, Vector3(w, 0.9, 0.2), claro, 1)
	bx(c, fc, g, u, v + dd * 0.2, 0.1 + h, Vector3(3.4, 2.7, 3.4), col * 0.92, 1)
	c.kit("caixa", at(c, fc, g, u, v + dd * 0.2, 2.8 + h), 0.0, Vector3(1.5, 1.4, 1.5), Color.WHITE)
	for k in 1 + r.randi() % 3: c.kit("ar", at(c, fc, g, u + w * 0.5, sb + dd * (0.2 + k * 0.25), 2.3 + 3.2 * (k % fl)), yaw_of(g) - PI * 0.5, Vector3.ONE, Color.WHITE)
	c.calco(fc, g, u + cel_u(g, w, n, di), 0.0, sb, 1.8)
	bx(c, fc, g, u - w * 0.27, 0.1, 0.05, Vector3(w * 0.42, 0.8, 0.16), claro * 0.95, 1, true)
	bx(c, fc, g, u + w * 0.27, 0.1, 0.05, Vector3(w * 0.42, 0.8, 0.16), claro * 0.95, 1, true)
	fundos(c, fc, g, u, lw, sb + dd + 0.5, d, DENSO)

## padaria, boteco, farmácia: loja no térreo e morada em cima
static func comercio(c: ChunkData, fc: Vector2, g: Vector2, u: float, lw: float, d: float) -> void:
	var r := c.rng
	var w := lw - 0.4
	var dd := minf(13.0, d - 4.0)
	var fl := r.randi() % 3
	var col := c._pick(VIVO)
	var v := 0.5 + dd * 0.5
	bx(c, fc, g, u, v, 0.1, Vector3(w, 3.8, dd), col, 5, false, 0.3)
	bx(c, fc, g, u, v, 3.9, Vector3(w + 0.3, 0.26, dd + 0.3), Color("efe7d8"), 1)
	var h := 3.9 + fl * 3.2
	if fl > 0:
		bx(c, fc, g, u, v, 4.1, Vector3(w, fl * 3.2, dd), col.lerp(Color("f1ebdf"), 0.35), 0, false, 0.3, 0.0, reboco(r))
		janelas(c, fc, g, u, 0.5, 4.1, w, fl * 3.2, 0.3, 0.0, Color("f4f0e6"), "jan")
	var p := fc + Vector2(-g.y, g.x) * u - g * v
	c.cols.append([c._w(p.x, p.y, 0.1 + h * 0.5), Vector3(w, h, dd) if absf(g.y) > 0.5 else Vector3(dd, h, w), 0.0, 0])
	var q := fc + Vector2(-g.y, g.x) * u + g * 0.15
	c.neon_sign(c._w(q.x, q.y, 2.95), minf(w * 0.72, 7.5), 0.9, absf(g.x) > 0.5, g)
	var nt := maxi(1, roundi(w / 3.4))
	for k in nt: c.kit("toldo", at(c, fc, g, u + ((k + 0.5) / nt - 0.5) * w, 0.45, 2.75), yaw_of(g), Vector3(w / nt * 0.94, 1.0, 1.0), c._pick(ChunkData.TROPIC))
	if r.randf() < 0.55: for k in 2: c.kit("mesa", at(c, fc, g, u + (k - 0.5) * w * 0.5, -1.1, 0.12), r.randf() * TAU, Vector3.ONE, [Color("f2c230"), Color("d8382c"), Color("e8e4da")][r.randi() % 3])
	bx(c, fc, g, u, v, 0.1 + h, Vector3(w + 0.2, 0.5, dd + 0.2), Color("e9e2d4"), 1)
	if r.randf() < 0.7: c.kit("caixa", at(c, fc, g, u, v + 2.0, 0.6 + h), 0.0, Vector3.ONE * 1.1, Color.WHITE)
	fundos(c, fc, g, u, lw, 0.5 + dd + 0.5, d, DENSO)

static func terreno(c: ChunkData, fc: Vector2, g: Vector2, u: float, lw: float, d: float) -> void:
	var r := c.rng
	for k in 5: c.prop("grass", at(c, fc, g, u + lw * r.randf_range(-0.4, 0.4), d * r.randf_range(0.1, 0.9)), r.randf() * TAU, r.randf_range(1.0, 1.8))
	c.tree(at(c, fc, g, u, d * 0.6, 0.1), 0.9)
	bx(c, fc, g, u, 0.1, 0.05, Vector3(lw, 1.9, 0.16), Color("b9ab98"), 1, true)
	for q in 3: bx(c, fc, g, u + (q - 1) * lw * 0.3, 0.0, 0.4, Vector3(1.8, 1.2, 0.05), c._pick(VIVO), 1)

# ---------------------------------------------------------------- equipamentos de bairro
## igreja colonial com adro: marca o centro de cada cidade
static func igreja(c: ChunkData, ce: Vector2, g: Vector2, hs: Vector2) -> void:
	var d := hs.x if absf(g.x) > 0.5 else hs.y
	var fc := ce + g * d
	var cal := Color("fbf6ec")
	var az := BARRA[absi(hash(c.o)) % 3]
	bx(c, fc, g, 0, 22, 0.1, Vector3(11, 8.4, 20), cal, 1, true)
	roof(c, fc, g, 0, 22, 8.5, 11, 20, 3.6, "roof", TELHA[0], true)
	bx(c, fc, g, 0, 11.7, 0.1, Vector3(12.4, 9.4, 1.0), cal, 1, true)
	for k in 5: bx(c, fc, g, 0, 11.7, 9.5 + k * 0.62, Vector3(11.0 - k * 2.4, 0.64, 0.9), cal, 1)
	bx(c, fc, g, 0, 11.7, 12.6, Vector3(0.24, 2.0, 0.24), az, 1)
	bx(c, fc, g, 0, 11.7, 13.6, Vector3(1.2, 0.24, 0.24), az, 1)
	for q: float in [-1.0, 1.0]:
		bx(c, fc, g, q * 6.6, 13.2, 0.1, Vector3(4.0, 14.0, 4.0), cal, 1, true)
		bx(c, fc, g, q * 6.6, 13.2, 9.6, Vector3(4.4, 0.4, 4.4), az, 1)
		bx(c, fc, g, q * 6.6, 11.15, 10.6, Vector3(1.5, 2.6, 0.1), Color(0.06, 0.05, 0.05), 1)
		roof(c, fc, g, q * 6.6, 13.2, 14.1, 4.0, 4.0, 3.4, "roof4", TELHA[3])
		bx(c, fc, g, q * 2.9, 11.15, 5.2, Vector3(1.3, 2.4, 0.12), az, 1)
		for k in 3: c.palm(at(c, fc, g, q * (9.0 + k * 4.5), 4.5 + k * 3.0, 0.1), 1.1)
		c.prop("bench", at(c, fc, g, q * 6.0, 4.6), yaw_of(g))
	bx(c, fc, g, 0, 11.15, 0.1, Vector3(2.4, 3.9, 0.14), PORTA[0], 1)
	bx(c, fc, g, 0, 11.15, 4.0, Vector3(3.0, 0.3, 0.22), az, 1)
	for k in 3: bx(c, fc, g, 0, 10.3 - k * 0.45, 0.1, Vector3(7.0 - k * 0.2 + 1.2, 0.48 - k * 0.15, 0.5), Color("d8d0c2"), 1)
	c.glow("halo", at(c, fc, g, 0, 10.6, 6.5), Vector3.ONE * 11.0, Color(1.0, 0.82, 0.5, 0.18))
	c.calco(fc, g, 0.0, 0.0, 10.4, 16.0)

## campo de várzea com traves e alambrado
static func campo(c: ChunkData, ce: Vector2, hs: Vector2) -> void:
	var w := hs * 2.0 - Vector2(5, 9)
	c.box(c._w(ce.x, ce.y, 0.02), Vector3(w.x, 0.12, w.y), Color(0.20, 0.36, 0.10), 9)
	var br := Color(0.93, 0.93, 0.9)
	for q: float in [-1.0, 1.0]:
		c.box(c._w(ce.x + q * (w.x * 0.5 - 0.6), ce.y, 0.05), Vector3(0.14, 0.10, w.y - 1.2), br, 1)
		c.box(c._w(ce.x, ce.y + q * (w.y * 0.5 - 0.6), 0.05), Vector3(w.x - 1.2, 0.10, 0.14), br, 1)
		var z := ce.y + q * (w.y * 0.5 - 0.6)
		for x: float in [-2.6, 2.6]: c.box(c._w(ce.x + x, z, 0.1), Vector3(0.14, 2.3, 0.14), br, 1, true)
		c.box(c._w(ce.x, z, 2.3), Vector3(5.34, 0.14, 0.14), br, 1)
		for x: float in [-6.5, 6.5]: c.box(c._w(ce.x + x, z - q * 3.0, 0.05), Vector3(0.14, 0.10, 6.0), br, 1)
		c.box(c._w(ce.x, z - q * 6.0, 0.05), Vector3(13.0, 0.10, 0.14), br, 1)
		c._lamp(c.o + Vector2(ce.x + q * (hs.x - 1.0), ce.y), Vector2(-q, 0), c.yo + 0.1)
	c.box(c._w(ce.x, ce.y, 0.05), Vector3(w.x - 1.2, 0.10, 0.14), br, 1)
	for k in 12:
		var a := TAU * k / 12.0
		c.box(c._w(ce.x + cos(a) * 5.0, ce.y + sin(a) * 5.0, 0.05), Vector3(2.65, 0.10, 0.14), br, 1, false, -a + PI * 0.5)
	for k in 6: c.tree(c._w(ce.x + (hs.x - 1.2) * (1.0 if k % 2 == 0 else -1.0), ce.y + (k - 2.5) * hs.y * 0.34, 0.1), 0.8)

# ---------------------------------------------------------------- comunidades de encosta
static func barraco(c: ChunkData, p: Vector2, alt: Callable, ang: float, rua: float) -> void:
	var r := c.rng
	var w := r.randf_range(5.6, 8.2)
	var d := r.randf_range(5.6, 7.6)
	var t := Vector2(cos(ang), sin(ang))
	var nn := Vector2(-t.y, t.x)
	var lo := 1e9
	var hi := -1e9
	for a: float in [-0.5, 0.5]:
		for b: float in [-0.5, 0.5]:
			var q := p + t * w * a + nn * d * b
			var h: float = alt.call(q.x, q.y)
			lo = minf(lo, h)
			hi = maxf(hi, h)
	if hi - lo > 5.5: return
	var fl := 1 + (1 if r.randf() < 0.55 else 0) + (1 if r.randf() < 0.18 else 0)
	var cor := BARRACO[r.randi() % 10]
	var tij := r.randf() < 0.42
	if tij: cor = BARRACO[r.randi() % 3]
	var sd := seed_mat(r, 0.63, 0.77) if tij else (reboco(r) if r.randf() < 0.75 else seed_mat(r, 0.79, 0.89))
	var yaw := -ang
	var base := lo - 0.6
	var top := hi + 2.9 + (fl - 1) * 2.9
	var bs := Basis(Vector3.UP, yaw)
	var o := Vector3(p.x, base, p.y)
	# janelas contam a partir do chão: o porão cego ocupa o desnível
	if hi - lo > 1.0: c.box(o, Vector3(w - 0.1, hi - lo + 0.7, d - 0.1), Color("9a8f84"), 1, false, yaw, 0.0, 0.0, seed_mat(r, 0.7, 0.9))
	c.box(Vector3(p.x, hi, p.y), Vector3(w, top - hi, d), cor, 0, false, yaw, 0.0, 0.0, sd)
	c.cols.append([Vector3(p.x, (base + top) * 0.5, p.y), Vector3(w, top - base, d), yaw, 0])
	if fl > 1 and r.randf() < 0.35: c.box(Vector3(p.x, hi + 2.9, p.y) + bs * Vector3(0, 0, d * 0.5 + 0.5), Vector3(w * 0.9, 0.14, 1.2), Color("bdb5a8"), 1, false, yaw)
	if r.randf() < 0.30: # telha ondulada
		c.box(Vector3(p.x, top, p.y), Vector3(w + 0.6, 0.16, d + 0.6), Color("8d8a86") if r.randf() < 0.6 else Color("a4704e"), 4, false, yaw)
	else: # laje com mureta
		c.box(Vector3(p.x, top, p.y), Vector3(w + 0.2, 0.16, d + 0.2), Color("b7afa3"), 1, false, yaw)
		if r.randf() < 0.5:
			c.box(Vector3(p.x, top + 0.16, p.y) + bs * Vector3(0, 0, d * 0.5), Vector3(w, 0.8, 0.14), cor, 1, false, yaw)
			c.box(Vector3(p.x, top + 0.16, p.y) + bs * Vector3(w * 0.5, 0, 0), Vector3(0.14, 0.8, d), cor, 1, false, yaw)
		if r.randf() < 0.3: c.kit("varal", Vector3(p.x, top + 0.16, p.y), yaw, Vector3.ONE * 0.9, Color.WHITE)
	if r.randf() < 0.72: c.kit("caixa", Vector3(p.x, top + 0.16, p.y) + bs * Vector3(w * 0.27, 0, -d * 0.25), 0.0, Vector3.ONE, Color.WHITE)
	if r.randf() < 0.4: c.kit("antena", Vector3(p.x, top + 0.1, p.y) + bs * Vector3(-w * 0.4, 0, d * 0.4), r.randf() * TAU, Vector3.ONE, Color.WHITE)
	# porta voltada para o beco
	c.kit("porta", Vector3(p.x, hi, p.y) + bs * Vector3(w * r.randf_range(-0.3, 0.3), 0, rua * d * 0.5), yaw + (0.0 if rua > 0.0 else PI), Vector3(0.95, 0.95, 1.0), PORTA[r.randi() % 6])

static func favela(c: ChunkData) -> void:
	var r := c.rng
	var alt := func(x: float, z: float) -> float: return Terra.height(x, z)
	# fileiras acompanham as curvas de nível
	var e := 12.0
	var gr := Vector2(Terra.height(c.o.x + e, c.o.y) - Terra.height(c.o.x - e, c.o.y), Terra.height(c.o.x, c.o.y + e) - Terra.height(c.o.x, c.o.y - e))
	var base := roundf(gr.angle() / (PI / 8.0)) * PI / 8.0 + PI * 0.5
	for i in 13:
		for j in 13:
			var p := c.o + Vector2(-55.4 + i * 9.23, -55.4 + j * 9.23)
			if posmod(c.cx * 13 + i, 6) == 2 and r.randf() < 0.8: # escadaria
				if j % 4 == 1: c._lamp(p, Vector2.from_angle(base), Terra.height(p.x, p.y))
				continue
			if r.randf() < 0.13:
				if r.randf() < 0.5: c.tree(Vector3(p.x, Terra.height(p.x, p.y) - 0.2, p.y), r.randf_range(0.7, 1.1))
				continue
			p += Vector2(r.randf_range(-0.8, 0.8), r.randf_range(-0.8, 0.8))
			if Terra.road_at(p).x < 19.0 or Terra.town_at(p) >= 0 or Terra.biome(p.x, p.y) != Terra.B.FAVELA or Terra.height(p.x, p.y) < 1.0: continue
			barraco(c, p, alt, base + r.randf_range(-0.12, 0.12), 1.0 if r.randf() < 0.5 else -1.0)

## encosta do Morro do Sussurro virada para a cidade; a trilha, a torre e o alto ficam livres
static func morro(c: ChunkData) -> void:
	var r := c.rng
	var alt := func(x: float, z: float) -> float: return MapData.height(x, z)
	for q in 11:
		var rr := 172.0 + q * 10.4
		var n := int(TAU * rr / 9.4)
		for k in n:
			var a := TAU * k / n
			var p := MapData.HILL + Vector2.from_angle(a) * rr
			if absf(p.x - c.o.x) > 60.0 or absf(p.y - c.o.y) > 60.0 or p.x - c.o.x == 60.0 or p.y - c.o.y == 60.0: continue
			var da := absf(wrapf(a - PI * 0.25, -PI, PI))
			if da < 0.16 + 5.5 / rr or da > 1.75 or absf(wrapf(a * 6.0, -PI, PI)) * rr / 6.0 < 2.6: continue
			if p.distance_to(Vector2(-600, -395)) < 20.0 or r.randf() < 0.10: continue
			barraco(c, p, alt, a + PI * 0.5 + r.randf_range(-0.08, 0.08), 1.0 if r.randf() < 0.5 else -1.0)
