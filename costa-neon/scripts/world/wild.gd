class_name Wild
## Conteúdo dos chunks fora da capital: relevo, rodovias e pontes, vegetação por bioma, sítios de estrada e aeroporto.
## Escreve em um ChunkData; roda em thread.

const VULCAO := Vector2(1116, -4376)

static func build(c: ChunkData) -> void:
	var o := c.o
	if Terra.shore(o.x, o.y) > 230.0: return
	var air := Terra.air_at(o, 60.0)
	_terrain(c)
	if Terra.biome(o.x, o.y) == Terra.B.FAVELA: Casas.favela(c)
	else: _flora(c, air >= 0)
	_obras(c, air)
	if o.distance_to(VULCAO) < 61.0:
		var y := Terra.base_h(VULCAO.x, VULCAO.y) + 7.0
		c.cyl(Vector3(VULCAO.x, y - 1.0, VULCAO.y), 95.0, 1.0, Color(1.0, 0.22, 0.02), 2, true)
		for k in 7:
			var a := TAU * k / 7.0
			c.glow("halo", Vector3(VULCAO.x + cos(a) * 50.0, y + 14.0, VULCAO.y + sin(a) * 50.0), Vector3.ONE * 75.0, Color(1.0, 0.3, 0.05, 0.3))

## só os volumes construídos, para o mapa visto de longe (tools/bake_far.gd)
static func volumes(c: ChunkData) -> void:
	if Terra.shore(c.o.x, c.o.y) > 230.0: return
	var air := Terra.air_at(c.o, 60.0)
	if Terra.biome(c.o.x, c.o.y) == Terra.B.FAVELA: Casas.favela(c)
	_obras(c, air)

## construções fora das cidades; sorteio próprio para sair igual no mapa distante e no chunk completo
static func _obras(c: ChunkData, air: int) -> void:
	c.rng.seed = hash(Vector2i(c.cx * 31 + 5, c.cz * 17 - 9))
	if air == 0: _airport(c)
	elif air > 0: _airfield(c, air)
	elif Terra.own.has(Vector2i(c.cx, c.cz)): _roadside(c)
	else: _sitio(c)

static func _color(p: Vector2, n: Vector3, h: float) -> Color:
	var rk := smoothstep(0.86, 0.72, n.y)
	var w := Color(0, 1, 0, 0)
	match Terra.biome(p.x, p.y):
		Terra.B.AREIA, Terra.B.MAR: w = Color(1, 0, 0, 0)
		Terra.B.MATA: w = Color(0, 0.46, 0, 0.26) # soma abaixo de 1 = chão sombreado pelas copas
		Terra.B.ROCHA: w = Color(0, 0.22, 0, 0.9)
		Terra.B.DESERTO: w = Color(0.62, 0.04, 0, 0.42)
		Terra.B.LAVOURA: w = Color(0.10, 0.62, 0, 0.45)
		Terra.B.FAVELA: w = Color(0, 0.25, 0.35, 0.6)
	if h < 0.4: w = w.lerp(Color(1, 0, 0, 0), smoothstep(0.4, -0.5, h) if Terra.shore(p.x, p.y) > -120.0 else 0.0)
	return w.lerp(Color(0, 0.12, 0, 1.0), rk)

static func _terrain(c: ChunkData) -> void:
	var n := 12
	var hs := PackedFloat32Array()
	for j in range(-1, n + 2):
		for i in range(-1, n + 2): hs.append(Terra.height(c.o.x - 60.0 + i * 10.0, c.o.y - 60.0 + j * 10.0))
	var g := c.ground
	var base := g.v.size()
	c.gb = base
	var w := n + 3
	for j in n + 1:
		for i in n + 1:
			var k := (j + 1) * w + i + 1
			var p := c.o + Vector2(-60 + i * 10, -60 + j * 10)
			var nn := Vector3(hs[k - 1] - hs[k + 1], 20.0, hs[k - w] - hs[k + w]).normalized()
			var q := p + Vector2(sin(p.x * 0.31 + p.y * 0.17), cos(p.y * 0.27 - p.x * 0.13)) * 13.0
			g.col = _color(q, nn, hs[k])
			g.vert(Vector3(p.x, hs[k] - 0.03, p.y), nn)
	for j in n:
		for i in n:
			var a := base + j * (n + 1) + i
			g.tri_i(a, a + 1, a + n + 2)
			g.tri_i(a, a + n + 2, a + n + 1)
	for k in g.ix: c.faces.append(g.v[k])
	# saia contra frestas com o terreno distante
	for e in 4:
		for q in n:
			var i0 := q if e < 2 else (0 if e == 2 else n)
			var j0 := (0 if e == 0 else n) if e < 2 else q
			var a := base + j0 * (n + 1) + i0
			var b := base + (j0 if e < 2 else j0 + 1) * (n + 1) + (i0 + 1 if e < 2 else i0)
			var i := g.v.size()
			g.col = g.c[a]
			for v: int in [a, b]: g.vert(g.v[v], g.n[v])
			for v: int in [b, a]: g.vert(g.v[v] - Vector3(0, 40, 0), g.n[v])
			g.tri_i(i, i + 1, i + 2)
			g.tri_i(i, i + 2, i + 3)

# ---------------------------------------------------------------- rodovias
static func highway(c: ChunkData) -> void:
	var key := Vector2i(c.cx, c.cz)
	for p: Vector3 in Terra.jct.get(key, []):
		c.road.col = Color(0, 0.7, 1, 0.5)
		c.road.u2 = Vector2(99, 0.1)
		for k in 16:
			var a := TAU * k / 16.0
			var b := TAU * (k + 1) / 16.0
			var i := c.road.v.size()
			for q: Vector3 in [Vector3.ZERO, Vector3(cos(a), 0, sin(a)) * 10.5, Vector3(cos(b), 0, sin(b)) * 10.5]: c.road.vert(p + q + Vector3(0, 0.02, 0), Vector3.UP, Vector2(q.x, q.z))
			c.road.tri_i(i, i + 1, i + 2)
			c.faces.append_array([p, p + Vector3(cos(a), 0, sin(a)) * 10.5, p + Vector3(cos(b), 0, sin(b)) * 10.5])
	if not Terra.own.has(key): return
	for id: int in Terra.own[key]:
		var out: Array[int] = [] # trechos de outras rodovias por perto: nada pode ficar no meio da pista delas
		for q: int in Terra.near.get(key, []): if Terra.seg_hw[q] != Terra.seg_hw[id]: out.append(q)
		var pts: PackedVector3Array = Terra.hw[Terra.seg_hw[id]].p
		var k := Terra.seg_i[id]
		var a := pts[k]
		var b := pts[k + 1]
		var ta := _tan(pts, k)
		var tb := _tan(pts, k + 1)
		if k == 0 and Vector2(a.x, a.z).length() < 1300.0 and MapData.in_cap(Vector2(a.x, a.z)): a += Vector3(ta.x, 0, ta.y) * 7.0
		var la := Vector3(-ta.y, 0, ta.x)
		var lb := Vector3(-tb.y, 0, tb.x)
		var br := Terra.seg_bridge[id] == 1
		var mid := (a + b) * 0.5
		var up := (b - a).cross(la).normalized()
		if up.y < 0.0: up = -up
		var r := c.road
		var i := r.v.size()
		r.u2 = Vector2(99, 0.12)
		r.col = Color(1, 0.7, ta.x * 0.5 + 0.5, ta.y * 0.5 + 0.5)
		r.vert(a - la * 7.0, up, Vector2(-7, k * 24.0))
		r.vert(a + la * 7.0, up, Vector2(7, k * 24.0))
		r.col = Color(1, 0.7, tb.x * 0.5 + 0.5, tb.y * 0.5 + 0.5)
		r.vert(b + lb * 7.0, up, Vector2(7, k * 24.0 + 24.0))
		r.vert(b - lb * 7.0, up, Vector2(-7, k * 24.0 + 24.0))
		r.tri_i(i, i + 1, i + 2)
		r.tri_i(i, i + 2, i + 3)
		c.faces.append_array([a - la * 9.0, a + la * 9.0, b + lb * 9.0, a - la * 9.0, b + lb * 9.0, b - lb * 9.0])
		c.ground.col = Color(0, 0, 1, 0)
		for s: float in [-1.0, 1.0]:
			c.ground.quad(a + la * s * 7.0, b + lb * s * 7.0, b + lb * s * 8.8, a + la * s * 8.8, up)
			var e0 := a + la * s * 8.6
			var e1 := b + lb * s * 8.6
			if br: # mureta, viga lateral
				var f := _trecho(e0, e1, out)
				if f.y - f.x > 0.02: beam(c, e0.lerp(e1, f.x) + Vector3(0, 0.45, 0), e0.lerp(e1, f.y) + Vector3(0, 0.45, 0), 0.34, 0.95, Color(0.72, 0.70, 0.68), 1, true)
				beam(c, e0 - Vector3(0, 0.8, 0), e1 - Vector3(0, 0.8, 0), 0.5, 1.6, Color(0.5, 0.49, 0.5), 1, false)
			elif k % 2 == 0 and _vago(a + la * s * 9.0, out): c.box(a + la * s * 9.0 - Vector3(0, 0.1, 0), Vector3(0.14, 0.95, 0.14), Color(0.95, 0.95, 0.92), 1)
		if br:
			var bed := Terra.base_h(mid.x, mid.z)
			if k % 2 == 0:
				for s: float in [-1.0, 1.0]: c.cyl(Vector3(a.x, bed - 1.0, a.z) + la * s * 5.0, 1.1, a.y - bed + 0.6, Color(0.62, 0.60, 0.58), 1, true)
				beam(c, a - la * 8.0 - Vector3(0, 1.1, 0), a + la * 8.0 - Vector3(0, 1.1, 0), 2.0, 1.5, Color(0.55, 0.54, 0.54), 1, false)
			if k % 14 == 7 and _vago(a + la * 10.4, out) and _vago(a - la * 10.4, out): _pylon(c, a, la, ta, bed)
		if k % 3 == 1:
			var s := 1.0 if (k / 3) % 2 == 0 else -1.0
			if (br or k % 6 == 1) and _vago(a + la * s * 8.4, out):
				c._lamp(Vector2(a.x, a.z) + Vector2(la.x, la.z) * s * 8.4, -Vector2(la.x, la.z) * s, a.y)

## p não cai na pista de nenhum dos trechos dados
static func _vago(p: Vector3, segs: Array[int]) -> bool:
	for q in segs:
		var a := Terra.seg_a[q]
		var b := Terra.seg_b[q]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var t := clampf(Vector2(p.x - a.x, p.z - a.z).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if absf(lerpf(a.y, b.y, t) - p.y) < 6.0 and Vector2(p.x, p.z).distance_to(Vector2(a.x, a.z) + ab * t) < 9.4: return false
	return true

## maior parte livre da mureta entre a e b, em frações
static func _trecho(a: Vector3, b: Vector3, segs: Array[int]) -> Vector2:
	if segs.is_empty(): return Vector2(0, 1)
	var best := Vector2.ZERO
	var ini := -1.0
	for k in 13:
		var t := k / 12.0
		var ok := k < 12 and _vago(a.lerp(b, t + 0.5 / 12.0), segs)
		if ok and ini < 0.0: ini = t
		elif not ok and ini >= 0.0:
			if t - ini > best.y - best.x: best = Vector2(ini, t)
			ini = -1.0
	return best

static func _tan(p: PackedVector3Array, k: int) -> Vector2:
	var a := p[maxi(k - 1, 0)]
	var b := p[mini(k + 1, p.size() - 1)]
	return Vector2(b.x - a.x, b.z - a.z).normalized()

## barra entre dois pontos (altura no eixo Y local)
static func beam(c: ChunkData, a: Vector3, b: Vector3, w: float, h: float, col: Color, mode: int, solid: bool) -> void:
	var d := b - a
	var bs := Basis.looking_at(d.normalized(), Vector3.UP)
	var s := Vector3(w, h, d.length() + 0.1)
	c._push(c.boxes, Transform3D(bs.scaled_local(s), (a + b) * 0.5), col, Color(mode, 0.5, 0.5, 1.0))
	if solid: c.cols.append([(a + b) * 0.5, s, bs, 0])

## torre estaiada com neon
static func _pylon(c: ChunkData, a: Vector3, la: Vector3, t: Vector2, bed: float) -> void:
	var col := Color(0.86, 0.84, 0.88)
	var yaw := atan2(-t.x, -t.y)
	var nc: Color = ChunkData.NEON[absi(c.cx + c.cz) % 3]
	for s: float in [-1.0, 1.0]:
		var p := a + la * s * 10.4
		c.box(Vector3(p.x, bed, p.z), Vector3(2.2, a.y + 42.0 - bed, 2.6), col, 1, true, yaw)
		c.box(Vector3(p.x, a.y + 2.0, p.z) - la * s * 1.2, Vector3(0.25, 38.0, 0.25), nc, 2, false, yaw, 0.5, 1.0)
		c.glow("halo", Vector3(p.x, a.y + 42.0, p.z), Vector3.ONE * 16.0, Color(nc.r, nc.g, nc.b, 0.3))
		c.box(Vector3(p.x, a.y + 42.0, p.z), Vector3(0.6, 0.8, 0.6), Color(1, 0.05, 0.03), 2, false, 0.0, 0.5, 2.0)
		var f := Vector3(t.x, 0, t.y)
		for k in 4:
			for g: float in [-1.0, 1.0]: beam(c, Vector3(p.x, a.y + 40.0 - k * 5.0, p.z), a + la * s * 8.8 + f * g * (56.0 - k * 13.0) + Vector3(0, 0.9, 0), 0.13, 0.13, Color(0.92, 0.92, 0.95), 1, false)
	for y: float in [12.0, 38.0]: beam(c, a - la * 10.4 + Vector3(0, y, 0), a + la * 10.4 + Vector3(0, y, 0), 1.6, 1.8, col, 1, false)

# ---------------------------------------------------------------- vegetação
static func _flora(c: ChunkData, air: bool) -> void:
	if air: return
	c.rng.seed = hash(Vector2i(c.cx * 131 + 7, c.cz * 57 - 3)) # sorteio próprio: Horizonte planta as mesmas árvores sem gerar o chunk
	var r := c.rng
	var bio := Terra.biome(c.o.x, c.o.y)
	var town := Terra.nearest_town(c.o)
	var urban: bool = c.o.distance_to(town.pos) < town.r * 150.0 + 420.0
	var frio := fmod(floorf(c.o.x / 960.0) + floorf(c.o.y / 960.0), 3.0) == 0.0 # manchas de pinhal
	var n: int = {Terra.B.MATA: 165, Terra.B.CAMPO: 46, Terra.B.LAVOURA: 12, Terra.B.ROCHA: 26, Terra.B.DESERTO: 30, Terra.B.AREIA: 24, Terra.B.MAR: 0, Terra.B.URBANO: 18, Terra.B.FAVELA: 0}[bio]
	for k in n:
		var p := c.o + Vector2(r.randf_range(-60, 60), r.randf_range(-60, 60))
		var q := r.randf()
		var g := r.randf()
		var b := Terra.biome(p.x, p.y)
		if b == Terra.B.MAR: continue
		var rd := Terra.road_at(p)
		if rd.x < 13.0 or Terra.town_at(p) >= 0 or MapData.in_cap(p): continue
		var y := Terra.height(p.x, p.y)
		if y < -0.9: continue
		var v := Vector3(p.x, y - 0.2, p.y)
		match b:
			Terra.B.MATA:
				if q < 0.10: c.prop("bush", v, g * TAU, r.randf_range(1.2, 2.4))
				elif y > 130.0 or frio: _solid(c, "arau" if g < 0.28 else "pine", v, r.randf_range(0.85, 1.5))
				elif q < 0.18: c.palm(v, 1.1)
				elif q < 0.24: c.prop("banana", v, g * TAU, r.randf_range(0.9, 1.3))
				else: _solid(c, "tree", v, r.randf_range(1.0, 1.9), c.florada(0.05))
				# sub-bosque
				if not c.buildings_only: for e in 5: _chao(c, ["fern", "monst", "fern", "fern", "monst"][e], p + Vector2(sin(q * 60.0 + e * 2.1), cos(g * 50.0 + e * 2.1)) * (1.2 + e * 1.1), 0.8 + fmod(q * 7.0 + e * 0.37, 1.0) * 0.9)
			Terra.B.CAMPO, Terra.B.URBANO:
				if q < 0.17: _solid(c, "tree", v, r.randf_range(0.9, 1.5), c.florada(0.20))
				elif q < 0.30: c.prop("bush", v, g * TAU, r.randf_range(0.8, 1.6))
				elif q < 0.33: c.prop("rock", v, g * TAU, r.randf_range(0.5, 1.6))
				elif q < 0.35: c.palm(v, 1.0)
				elif not c.buildings_only:
					for e in 3: _chao(c, "grass", p + Vector2(sin(g * 40.0 + e * 2.1), cos(g * 40.0 + e * 2.1)) * e * 0.7, 0.9 + fmod(q * 9.0 + e * 0.4, 1.0) * 0.9)
					if q < 0.55: for e in 2: _chao(c, "flores", p + Vector2(cos(q * 90.0 + e), sin(q * 90.0 + e)) * (0.8 + e * 0.6), 0.9 + g * 0.5)
			Terra.B.LAVOURA:
				if q < 0.4: _solid(c, "tree", v, 1.2, c.florada(0.10))
				else: c.prop("hay", v + Vector3(0, 0.15, 0), g * TAU)
			Terra.B.ROCHA:
				if q < 0.55: c.prop("rock", v, g * TAU, r.randf_range(0.8, 3.6))
				elif y < 420.0: _solid(c, "pine", v, r.randf_range(0.6, 1.2))
			Terra.B.DESERTO:
				if q < 0.34: _solid(c, "cactus", v, r.randf_range(0.7, 1.5))
				elif q < 0.55: c.prop("rock", v, g * TAU, r.randf_range(0.6, 2.8))
				else: c.prop("seco", v + Vector3(0, 0.12, 0), g * TAU, r.randf_range(0.7, 1.5))
			Terra.B.AREIA:
				var s := Terra.shore(p.x, p.y)
				if s < -26.0: c.palm(v, 1.05)
				elif urban and q < 0.7: c.prop("umbrella", v + Vector3(0, 0.12, 0), g * TAU)
				elif q > 0.86: c.prop("rock", v, g * TAU, r.randf_range(0.5, 1.7))
	if bio == Terra.B.LAVOURA and not urban and not c.buildings_only and (c.cx * 5 + c.cz * 3) % 4 != 0: _crop(c)

## planta baixa que segue o relevo no ponto exato
static func _chao(c: ChunkData, k: String, p: Vector2, s: float) -> void:
	if Terra.road_at(p).x < 11.0: return
	c.prop(k, Vector3(p.x, Terra.height(p.x, p.y) - 0.06, p.y), s * 40.0, s)

static func _solid(c: ChunkData, k: String, v: Vector3, s: float, flor := 0.0) -> void:
	c.prop(k, v, c.rng.randf() * TAU, s, Color(c.rng.randf(), flor, 0, 1))
	c.cols.append([v + Vector3(0, 1.5, 0), Vector3(0.6 * s, 3.4, 0.6 * s), 0.0, 1])

static func _crop(c: ChunkData) -> void:
	var kind := "corn" if (c.cx + c.cz) % 2 == 0 else "cane"
	for i in 13:
		for j in 30:
			var p := c.o + Vector2(-54.0 + i * 8.6 + (1.7 if j % 9 == 0 else 0.0), -56.0 + j * 3.9)
			if Terra.biome(p.x, p.y) != Terra.B.LAVOURA or Terra.road_at(p).x < 15.0 or Terra.town_at(p) >= 0: continue
			var y := Terra.height(p.x, p.y)
			if y > -0.5: c.prop(kind, Vector3(p.x, y - 0.05, p.y), c.rng.randf_range(-0.2, 0.2) + PI * 0.5, c.rng.randf_range(0.85, 1.2))

# ---------------------------------------------------------------- beira de estrada
static func _roadside(c: ChunkData) -> void:
	var ids: PackedInt32Array = Terra.own[Vector2i(c.cx, c.cz)]
	var id := ids[ids.size() / 2]
	if Terra.seg_bridge[id]: return
	for s: float in [1.0, -1.0]: if c.rng.randf() < 0.62: _ponto(c, id, s)

## um sítio, posto, vila, bar ou outdoor do lado s da rodovia
static func _ponto(c: ChunkData, id: int, s: float) -> void:
	var r := c.rng
	var k := r.randf()
	var a := Terra.seg_a[id]
	var b := Terra.seg_b[id]
	var m := (a + b) * 0.5
	var t := Vector2(b.x - a.x, b.z - a.z).normalized()
	var l := Vector2(-t.y, t.x) * s
	var q := Vector2(m.x, m.z) + l * 30.0
	var y := Terra.height(q.x, q.y)
	var yaw := atan2(l.x, l.y)              # +Z local aponta para fora da estrada
	if Terra.shore(q.x, q.y) > -45.0 or absf(y - m.y) > 1.6 or absf(Terra.height(q.x + l.x * 12.0, q.y + l.y * 12.0) - y) > 2.0: return
	if Terra.town_at(q) >= 0 or Terra.town_at(q + l * 14.0) >= 0 or Terra.biome(q.x, q.y) == Terra.B.FAVELA: return
	var bs := Basis(Vector3.UP, yaw)
	var o := Vector3(q.x, y, q.y)
	var at := func(x: float, h: float, z: float) -> Vector3: return o + bs * Vector3(x, h, z)
	if k < 0.16: # posto de gasolina
		c.box(at.call(0, -1.0, 8), Vector3(18, 5.2, 9), Color("f2ede2"), 5, true, yaw)
		c.box(at.call(0, 4.2, 8), Vector3(19, 0.5, 10), Color("e8154f"), 1, false, yaw)
		c.box(at.call(0, 5.2, -7), Vector3(17, 0.7, 10), Color("f6f1e6"), 1, false, yaw)
		c.box(at.call(0, 5.35, -12.1), Vector3(17, 0.35, 0.2), Color(1.0, 0.1, 0.45), 2, false, yaw, 0.5, 1.0)
		for x: float in [-7.0, 7.0]: c.box(at.call(x, -1.0, -7), Vector3(0.5, 6.3, 0.5), Color(0.8, 0.8, 0.8), 1, true, yaw)
		for x: float in [-3.0, 3.0]:
			c.box(at.call(x, -0.4, -7), Vector3(0.8, 2.1, 1.4), Color("0fb5ba"), 4, true, yaw)
			c.glow("pool", at.call(x, 0.1, -7), Vector3(13, 1, 13), Color(1.0, 0.95, 0.85, 0.5))
		c.parking.append([at.call(0.0, 0.1, -10.5), yaw + PI * 0.5])
	elif k < 0.40: # sítio: celeiro, silo e cerca
		c.box(at.call(-6, -1.5, 12), Vector3(14, 7.0, 10), Color("9c3324"), 4, true, yaw)
		c.roof("roof", at.call(-6, 5.5, 12), yaw, Vector3(14, 4.0, 10), Color("7c4a35"))
		c.cyl(at.call(6, -1.5, 13), 2.7, 11.5, Color("c9cdd2"), 4, true)
		_house(c, at.call(15, 0, 10), yaw)
		for x in 6: c.prop("fence", at.call(-22.0 + x * 8.0, -0.1, -8.0), yaw)
		c.parking.append([at.call(4.0, 0.15, 3.0), yaw + 0.5])
	elif k < 0.80: # vila de casas
		for x: float in [-26.0, -9.0, 9.0, 26.0]:
			var v: Vector3 = at.call(x, 0, 4)
			v.y = Terra.height(v.x, v.z)
			if Terra.road_at(Vector2(v.x, v.z)).x > 18.0 and absf(v.y - y) < 2.5: _house(c, v, yaw)
	elif k < 0.90: # bar de estrada
		c.box(at.call(0, -1.0, 6), Vector3(16, 5.0, 10), Color("4a2a5c"), 5, true, yaw)
		c.box(at.call(0, 4.0, 6), Vector3(17, 0.5, 11), Color("241730"), 1, false, yaw)
		c.box(at.call(0, 4.7, 0.8), Vector3(9, 2.0, 0.35), Color.WHITE, 7, false, yaw)
		c.glow("halo", at.call(0, 5.5, 0.0), Vector3.ONE * 15.0, Color(1.0, 0.1, 0.55, 0.3))
		c.parking.append([at.call(-6.0, 0.1, -5.0), yaw])
		c.parking.append([at.call(4.0, 0.1, -5.0), yaw])
	else: # outdoor
		for x: float in [-4.0, 4.0]: c.box(at.call(x, -1.0, -12), Vector3(0.4, 7.4, 0.4), Color(0.25, 0.25, 0.28), 1, true, yaw + 0.5)
		c.box(at.call(0, 6.0, -12), Vector3(12.5, 5.0, 0.4), Color.WHITE, 7, false, yaw + 0.0)

static func _house(c: ChunkData, p: Vector3, yaw: float) -> void:
	var r := c.rng
	var col: Color = ChunkData.TROPIC[r.randi() % 8]
	if r.randf() < 0.4: col = Color("f1ebdf")
	var bs := Basis(Vector3.UP, yaw)
	var tel: Color = Casas.TELHA[r.randi() % 6]
	c.box(p - Vector3(0, 1.4, 0), Vector3(11.1, 1.5, 9.1), Color("b9ab98"), 1, true, yaw)
	c.box(p + Vector3(0, 0.1, 0), Vector3(11, 3.2, 9), col, 0, true, yaw, 0.0, 0.0, Casas.reboco(r))
	c.roof("roof" if r.randf() < 0.6 else "roof4", p + Vector3(0, 3.3, 0), yaw, Vector3(11, 2.4, 9), tel)
	# varanda de frente para a estrada
	c.roof("roof1", p + Vector3(0, 2.75, 0) - bs.z * 5.7, yaw + PI, Vector3(11, 0.8, 2.6), tel)
	for x: float in [-5.0, -1.7, 1.7, 5.0]: c.box(p - Vector3(0, 0.6, 0) + bs * Vector3(x, 0, -6.7), Vector3(0.2, 3.4, 0.2), Color("efe7d8"), 1, false, yaw)
	c.kit("porta", p + Vector3(0, 0.1, 0) - bs.z * 4.5, yaw + PI, Vector3.ONE, Casas.PORTA[r.randi() % 6])
	if r.randf() < 0.6: c.kit("antena", p + Vector3(0, 3.4, 0) + bs * Vector3(4.6, 0, -4.2), yaw + PI, Vector3.ONE, Color.WHITE)

## casas isoladas no campo e nas lavouras
static func _sitio(c: ChunkData) -> void:
	var r := c.rng
	var b := Terra.biome(c.o.x, c.o.y)
	var pr: float = {Terra.B.CAMPO: 0.16, Terra.B.LAVOURA: 0.24, Terra.B.DESERTO: 0.08, Terra.B.AREIA: 0.10}.get(b, 0.03)
	if r.randf() > pr: return
	var q := c.o + Vector2(r.randf_range(-24, 24), r.randf_range(-24, 24))
	var y := Terra.height(q.x, q.y)
	if y < 1.0 or absf(Terra.height(q.x + 9.0, q.y) - Terra.height(q.x - 9.0, q.y)) > 2.6 or absf(Terra.height(q.x, q.y + 9.0) - Terra.height(q.x, q.y - 9.0)) > 2.6: return
	if c.hw_near and Terra.road_at(q).x < 34.0 or Terra.town_at(q) >= 0: return
	var yaw := r.randf() * TAU
	_house(c, Vector3(q.x, y + 0.3, q.y), yaw)
	if r.randf() < 0.6:
		var p := q + Vector2.from_angle(yaw + 1.2) * 17.0
		var h := Terra.height(p.x, p.y)
		c.box(Vector3(p.x, h - 1.2, p.y), Vector3(8, 4.4, 6), Color("9c3324") if r.randf() < 0.5 else Color("8b8f94"), 4, true, yaw)
		c.roof("roof", Vector3(p.x, h + 3.2, p.y), yaw, Vector3(8, 2.0, 6), Color("6d6763"))

# ---------------------------------------------------------------- aeroporto
static func _airport(c: ChunkData) -> void:
	_tarmac(c, Rect2(-4250, 455, 1900, 50), 0.05)                     # pista 09/27
	for x: float in [-4220.0, -3300.0, -2410.0]: _tarmac(c, Rect2(x - 14, 328, 28, 128), 0.045)
	_tarmac(c, Rect2(-3750, 150, 1470, 180), 0.04)                    # pátio e acesso
	for k in 48: _mark(c, Vector2(-4230 + k * 40.0, 480), Vector2(18, 0.9))
	for k in 6:
		for x: float in [-4236.0, -2364.0]: _mark(c, Vector2(x, 461 + k * 7.6), Vector2(22, 2.6))
	for k in 39:
		for z: float in [453.0, 507.0]: _at(c, Vector2(-4250 + k * 50.0, z), func(p: Vector3) -> void:
			c.box(p, Vector3(0.35, 0.45, 0.35), Color(1.0, 0.85, 0.5) if k % 2 == 0 else Color(0.2, 0.5, 1.0), 2, false, 0.0, 0.5, 1.0)
			c.glow("halo", p + Vector3(0, 0.5, 0), Vector3.ONE * 3.4, Color(1.0, 0.85, 0.5, 0.6) if k % 2 == 0 else Color(0.2, 0.5, 1.0, 0.6)))
	for k in 5: _at(c, Vector2(-3080.0 + k * 40.0, 138), func(p: Vector3) -> void: # terminal em módulos
		c.box(p, Vector3(40, 11, 26), Color("dfe4ea"), 3, true)
		c.box(p + Vector3(0, 11, 0), Vector3(40.0, 1.0, 32), Color("f6f1e6"), 1)
		c.neon(p + Vector3(0, 11.2, 16.2), Vector3(40, 0.3, 0.3), Color(0.04, 0.8, 1.0))
		if k == 2: c.neon_sign(p + Vector3(0, 13, 15), 22, 3.4, false, Vector2(0, 1)))
	_at(c, Vector2(-2830, 135), func(p: Vector3) -> void: # torre de controle
		c.cyl(p, 4.0, 34.0, Color("e8e4dc"), 1, true)
		c.cyl(p + Vector3(0, 34, 0), 7.5, 5.0, Color("8a9cb8"), 3, true)
		c.cyl(p + Vector3(0, 39, 0), 8.2, 0.8, Color("f6f1e6"), 1)
		c.neon(p + Vector3(0, 41, 0), Vector3(0.8, 0.8, 0.8), Color(1, 0.05, 0.03), 2.0))
	for k in 4: _at(c, Vector2(-3680.0 + k * 55.0, 172), func(p: Vector3) -> void: # hangares abertos para +Z
		for s: float in [-1.0, 1.0]: c.box(p + Vector3(s * 22.0, 0, 0), Vector3(1.0, 13, 40), Color("8b8f94"), 4, true)
		c.box(p + Vector3(0, 0, -19.5), Vector3(44, 13, 1.0), Color("3f6f8f"), 4, true)
		c.box(p + Vector3(0, 13, 0), Vector3(46, 1.0, 42), Color("b8bcc2"), 4, true))
	var kinds: Array[String] = ["cessna", "jato", "acrobata", "helico", "cargueiro", "cessna", "helico_pm", "jatinho", "caca"]
	for k in kinds.size():
		var x := -3680.0 + k * 55.0 if k < 4 else -3420.0 + (k - 4) * 62.0
		_at(c, Vector2(x, 235 if k < 4 else 262), func(p: Vector3) -> void: c.parking.append([p + Vector3(0, 0.15, 0), PI, kinds[k]]))
	for k in 9: _at(c, Vector2(-3700.0 + k * 170.0, 325), func(p: Vector3) -> void: c._lamp(Vector2(p.x, p.z), Vector2(0, -1), 0.0))

## pista regional: 1120 m de asfalto, pátio, hangares, terminal pequeno e aviões prontos para voar
static func _airfield(c: ChunkData, id: int) -> void:
	var r: Rect2 = Terra.airs[id].r
	var y: float = Terra.airs[id].y
	var o := r.position
	_tarmac(c, Rect2(o.x + 40, o.y + 252, 1120, 36), y + 0.05)
	_tarmac(c, Rect2(o.x, o.y + 55, 1200, 10), y + 0.045)
	_tarmac(c, Rect2(o.x + 420, o.y + 65, 360, 125), y + 0.04)
	for x: float in [440.0, 738.0]: _tarmac(c, Rect2(o.x + x, o.y + 190, 22, 62), y + 0.045)
	var up := Vector3(0, y, 0)
	for k in 28: _mark(c, o + Vector2(60 + k * 40.0, 270), Vector2(18, 0.9), y)
	for k in 5: for x: float in [54.0, 1146.0]: _mark(c, o + Vector2(x, 257 + k * 6.5), Vector2(20, 2.4), y)
	for k in 23:
		for z: float in [250.0, 290.0]: _at(c, o + Vector2(40 + k * 50.0, z), func(p: Vector3) -> void:
			var lc := Color(1.0, 0.85, 0.5) if k % 2 == 0 else Color(0.2, 0.5, 1.0)
			c.box(p + up, Vector3(0.35, 0.45, 0.35), lc, 2, false, 0.0, 0.5, 1.0)
			c.glow("halo", p + up + Vector3(0, 0.5, 0), Vector3.ONE * 3.4, Color(lc.r, lc.g, lc.b, 0.6)))
	for k in 3: _at(c, o + Vector2(446 + k * 50.0, 30), func(p: Vector3) -> void: # hangares abertos para o pátio
		for s: float in [-1.0, 1.0]: c.box(p + up + Vector3(s * 20.0, 0, 0), Vector3(1.0, 10, 34), Color("8b8f94"), 4, true)
		c.box(p + up + Vector3(0, 0, -16.5), Vector3(40, 10, 1.0), [Color("3f6f8f"), Color("a4522e"), Color("4d7a55")][k], 4, true)
		c.roof("roof", p + up + Vector3(0, 10, 0), 0.0, Vector3(40, 3.4, 34), Color("8d8a86"))
		c.box(p + up + Vector3(0, 9.9, 0), Vector3(41, 0.4, 35), Color("b8bcc2"), 4, true))
	_at(c, o + Vector2(626, 34), func(p: Vector3) -> void:
		c.box(p + up, Vector3(44, 6.4, 18), Color("e8e4dc"), 3, true)
		c.box(p + up + Vector3(0, 6.4, 0), Vector3(47, 0.6, 22), Color("f6f1e6"), 1)
		c.neon_sign(p + up + Vector3(0, 7.4, 9.5), 16, 2.6, false, Vector2(0, 1)))
	_at(c, o + Vector2(690, 30), func(p: Vector3) -> void: # torre de controle
		c.cyl(p + up, 3.0, 17.0, Color("e8e4dc"), 1, true)
		c.cyl(p + up + Vector3(0, 17, 0), 5.0, 3.6, Color("8a9cb8"), 3, true)
		c.cyl(p + up + Vector3(0, 20.6, 0), 5.6, 0.6, Color("f6f1e6"), 1)
		c.neon(p + up + Vector3(0, 21.4, 0), Vector3(0.6, 0.6, 0.6), Color(1, 0.05, 0.03), 2.0))
	_at(c, o + Vector2(410, 232), func(p: Vector3) -> void: # biruta
		c.cyl(p + up, 0.12, 7.0, Color("f2f2ee"), 1)
		beam(c, p + up + Vector3(0, 6.6, 0), p + up + Vector3(3.4, 6.1, 0.8), 0.7, 0.7, Color("ff6a1c"), 1, false))
	var kinds: Array = [["cessna", "acrobata", "helico", "jatinho"], ["cessna", "jatinho", "helico", "acrobata"], ["cessna", "cargueiro", "helico", "acrobata"], ["cessna", "caca", "helico", "acrobata"]][id % 4]
	for k in kinds.size(): _at(c, o + Vector2(462 + k * 74.0, 128), func(p: Vector3) -> void: c.parking.append([p + up + Vector3(0, 0.15, 0), PI, kinds[k]]))
	for k in 5: _at(c, o + Vector2(430 + k * 84.0, 70), func(p: Vector3) -> void: c._lamp(Vector2(p.x, p.z), Vector2(0, 1), y))

static func _at(c: ChunkData, p: Vector2, f: Callable) -> void:
	var d := p - c.o
	if d.x >= -60.0 and d.x < 60.0 and d.y >= -60.0 and d.y < 60.0: f.call(Vector3(p.x, 0, p.y))

static func _mark(c: ChunkData, p: Vector2, s: Vector2, y := 0.0) -> void:
	# vai com os volumes grandes: a pintura da pista precisa aparecer de longe, na aproximação
	_at(c, p, func(q: Vector3) -> void: c._push(c.boxes, Transform3D(Basis.from_scale(Vector3(s.x, 0.075, s.y)), q + Vector3(0, y + 0.0375, 0)), Color(0.95, 0.95, 0.92), Color(1, 0.05, 0.5, 0)))

static func _tarmac(c: ChunkData, r: Rect2, y: float) -> void:
	var q := r.intersection(Rect2(c.o - Vector2(60, 60), Vector2(120, 120)))
	if q.size.x < 0.5 or q.size.y < 0.5: return
	c.road.col = Color(0, 0.7, 1, 0.5)
	c.road.u2 = Vector2(99, 0.05)
	var i := c.road.v.size()
	for p: Vector2 in [q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]: c.road.vert(Vector3(p.x, y, p.y), Vector3.UP, Vector2(p.y, p.x))
	c.road.tri_i(i, i + 1, i + 2)
	c.road.tri_i(i, i + 2, i + 3)
	c.cols.append([Vector3(q.get_center().x, y - 0.5, q.get_center().y), Vector3(q.size.x, 1.0, q.size.y), 0.0, 0])
