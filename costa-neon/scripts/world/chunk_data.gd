class_name ChunkData
extends RefCounted
## Gera (em thread) todos os dados de um chunk: chão, ruas, prédios, props, colisores e pontos de spawn.
## Nada aqui toca na SceneTree; os recursos são criados depois, em etapas, por Chunk.

const PASTEL: Array[Color] = [Color("f7b2c4"), Color("9fe0d6"), Color("f9d99a"), Color("f4a58a"), Color("b9c8f2"), Color("fbf0dc"), Color("c9a7e8"), Color("8fd0ea")]
const TROPIC: Array[Color] = [Color("e8604c"), Color("f2b134"), Color("2fa39a"), Color("e0709a"), Color("f5efe0"), Color("5aa9d6"), Color("d98e4a"), Color("8abf6a")]
const TOWER: Array[Color] = [Color("8a9cb8"), Color("b8a99a"), Color("5f7f95"), Color("c4b7ae"), Color("7a6f95"), Color("d8cfc2"), Color("6f9590")]
const NEON: Array[Color] = [Color(1.0, 0.07, 0.5), Color(0.04, 0.8, 1.0), Color(1.0, 0.45, 0.06), Color(0.5, 0.14, 1.0), Color(0.15, 1.0, 0.45)]
const RUST: Array[Color] = [Color("a4522e"), Color("3f6f8f"), Color("4d7a55"), Color("b98a2e"), Color("8b8f94"), Color("933a3a")]

var cx: int
var cz: int
var o: Vector2               ## centro do chunk no mundo
var rng := RandomNumberGenerator.new()
var yo := 0.0                ## cota do chão da cidade
var boxes := PackedFloat32Array()    ## volumes: valem até o chunk sair
var bits := PackedFloat32Array()     ## peças finas: muros, frisos, lajes de sacada
var cyls := PackedFloat32Array()
var lod := PackedFloat32Array()      ## só para tools/bake_far.gd: volumes que aparecem de longe (12 números cada)
var fila := -1                       ## fileira de casas em construção, gravada em lod
var filas := -1
var props := {}                      ## nome -> buffer (12 xf + 4 custom)
var kits: Array[Dictionary] = [{}, {}, {}, {}] ## por quadrante: peça 3D de perto -> buffer (12 xf + 4 cor), ver Near
var glows := {}                      ## nome -> buffer (12 xf + 4 cor)
var cols: Array = []                 ## [centro, tamanho, yaw, tipo]  tipo 0 caixa, 1 cilindro
var ground: MB
var road: MB
var faces := PackedVector3Array()    ## colisão trimesh (relevo)
var flat_city := false
var node := false
var se := {}                         ## Vector2i -> há rua secundária nessa divisa
var parking: Array = []              ## [pos, yaw]
var buildings_only := false
var hw_near := false
var gb := -1                         ## início da grade 13x13 do relevo em ground
var rects := PackedFloat32Array()    ## pisos planos pintados por cima, em ordem: x0 z0 x1 z1 y grama
var pisos := PackedFloat32Array()    ## peças rentes ao chão sem colisão: x z hx hz
var verde := {}                      ## chão plantável, lido por Relva

func _init(x: int, z: int) -> void:
	cx = x
	cz = z
	o = Vector2(x, z) * MapData.CH
	rng.seed = hash(Vector2i(x * 7919, z * 104729))

func build() -> ChunkData:
	var key := Vector2i(cx, cz)
	node = MapData.node_ok(cx, cz)
	hw_near = Terra.near.has(key)
	flat_city = MapData.flat.has(key)
	yo = Terra.town_y(o)
	ground = MB.new()
	road = MB.new()
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: se[d] = MapData.sec(key, d)
	_montar()
	if not buildings_only: _verde()
	return self

## resumo do chão para o capim 3D: relevo com peso de grama, pisos, obstáculos e pistas
func _verde() -> void:
	var h := PackedFloat32Array()
	var g := PackedFloat32Array()
	var tem := false
	if gb >= 0:
		h.resize(169)
		g.resize(169)
		for i in 169:
			var c := ground.c[gb + i]
			h[i] = ground.v[gb + i].y
			g[i] = c.g - c.a * 0.7 - c.r - c.b if h[i] > 0.3 else 0.0
			if g[i] > 0.12: tem = true
	for i in range(5, rects.size(), 6): if rects[i] > 0.12: tem = true
	if not tem: return
	var cs := PackedFloat32Array()
	for c: Array in cols:
		var s: Vector3 = c[1]
		if s.x > 100.0 or minf(s.x, s.z) > 44.0: continue # o próprio piso do chunk
		var yaw: float = c[2] if c[2] is float else (c[2] as Basis).get_euler().y
		cs.append_array([c[0].x, c[0].z, s.x * 0.5, s.z * 0.5, cos(yaw), sin(yaw)])
	for i in range(0, pisos.size(), 4): cs.append_array([pisos[i], pisos[i + 1], pisos[i + 2], pisos[i + 3], 1.0, 0.0])
	for b: Array in parking: cs.append_array([b[0].x, b[0].z, 1.2, 2.6, cos(b[1]), sin(b[1])])
	var vs := PackedFloat32Array()
	for q: int in Terra.near.get(Vector2i(cx, cz), []): vs.append_array([Terra.seg_a[q].x, Terra.seg_a[q].z, Terra.seg_b[q].x, Terra.seg_b[q].z])
	if gb >= 0 and node: # avenidas da capital sobre o relevo
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if MapData.arm(cx, cz, d) != 0: vs.append_array([o.x, o.y, o.x + d.x * 60.0, o.y + d.y * 60.0])
	verde = {o = o, h = h, g = g, rects = rects, cols = cs, vias = vs}

func _montar() -> ChunkData:
	if not MapData.in_cap(o):
		if node: _lots()
		if buildings_only:
			if not node: Wild.volumes(self)
			return self
		if node:
			_slabs()
			_roads()
			_side_streets()
		else: Wild.build(self)
		if hw_near: Wild.highway(self)
		return self
	var smax := -1e9
	var smin := 1e9
	for a: float in [-60.0, 0.0, 60.0]:
		for b: float in [-60.0, 0.0, 60.0]:
			var s := MapData.ring_s(o + Vector2(a, b))
			smax = maxf(smax, s)
			smin = minf(smin, s)
	var hd := o.distance_to(MapData.HILL)
	if smin < 12.0 and hd > 120.0: _lots()
	if hd < MapData.HILL_R + 60.0:
		rng.seed = hash(Vector2i(cx * 31 + 5, cz * 17 - 9))
		Casas.morro(self)
	var aero := Terra.AERO.grow(130.0).intersects(Rect2(o - Vector2(60, 60), Vector2(120, 120)))
	if aero: Wild.santos(self)
	if buildings_only: return self
	if flat_city: _slabs()
	elif smin < 260.0 or aero: _terrain(smin, hd)
	if node:
		_roads()
		_side_streets()
	if smax > -40.0 and smin < 40.0: _ring_road()
	if hd < MapData.HILL_R + 60.0: _hill_props()
	if smax > 14.0 and smin < 120.0: _beach_props()
	if hw_near: Wild.highway(self)
	return self

# ---------------------------------------------------------------- buffers
func _push(buf: PackedFloat32Array, t: Transform3D, c: Color, cu: Color) -> void:
	var b := t.basis
	buf.append_array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z, c.r, c.g, c.b, c.a, cu.r, cu.g, cu.b, cu.a])

func _push16(d: Dictionary, k: String, t: Transform3D, c: Color) -> void:
	if not d.has(k): d[k] = PackedFloat32Array()
	var b := t.basis
	d[k].append_array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z, c.r, c.g, c.b, c.a])

## caixa de fachada; pos = centro da base
func box(p: Vector3, s: Vector3, c: Color, mode: int, solid := false, yaw := 0.0, style := 0.5, extra := 0.0, sd := -1.0) -> void:
	var t := Transform3D(Basis(Vector3.UP, yaw).scaled_local(s), p + Vector3(0, s.y * 0.5, 0))
	var cu := Color(mode, sd if sd >= 0.0 else rng.randf(), style, extra)
	var fino := mode != 2 and mode != 7 and minf(s.x, minf(s.y, s.z)) < 0.95 and s.x * s.y * s.z < 26.0 and maxf(s.y, 0.0) < 9.0
	_push(bits if fino else boxes, t, c, cu)
	if buildings_only and s.y > 2.3 and s.x > 3.6 and s.z > 3.6 and mode in [0, 1, 3, 4, 5]: lod.append_array([p.x, p.y, p.z, s.x, s.y, s.z, yaw, c.r, c.g, c.b, mode, fila])
	if solid: cols.append([t.origin, s, yaw, 0])
	elif flat_city and p.y < yo + 0.45 and s.x * s.z > 0.5: pisos.append_array([p.x, p.z, s.x * 0.5, s.z * 0.5])

## telhado: roof duas águas (cumeeira em X), roof4 quatro águas, roof1 uma água caindo para +Z
func roof(kind: String, p: Vector3, yaw: float, s: Vector3, c: Color) -> void:
	_push16(props, kind, Transform3D(Basis(Vector3.UP, yaw).scaled_local(s), p), Color(c.r, c.g, c.b, 1.0))
	if buildings_only and kind != "roof1": lod.append_array([p.x, p.y, p.z, s.x, s.y, s.z, yaw, c.r, c.g, c.b, 10 if kind == "roof" else 11, fila])

## peça 3D que só existe perto da câmera
func kit(k: String, p: Vector3, yaw: float, s: Vector3, c: Color) -> void:
	if buildings_only: return
	_push16(kits[(1 if p.x > o.x else 0) + (2 if p.z > o.y else 0)], k, Transform3D(Basis(Vector3.UP, yaw).scaled_local(s), p), c)

## calçamento de v0 a v1 no referencial de fachada (ver Casas)
func calco(fc: Vector2, g: Vector2, u: float, v0: float, v1: float, w: float) -> void:
	if buildings_only: return
	var t := Vector2(-g.y, g.x)
	var a := fc + t * (u - w * 0.5) - g * v0
	var b := fc + t * (u + w * 0.5) - g * v1
	_rect(minf(a.x, b.x), minf(a.y, b.y), maxf(a.x, b.x), maxf(a.y, b.y), (MapData.SLAB if flat_city else 0.0) + 0.014, Color(0, 0, 1, 0))

func cyl(p: Vector3, r: float, h: float, c: Color, mode: int, solid := false, style := 0.5, extra := 0.0) -> void:
	var t := Transform3D(Basis.from_scale(Vector3(r * 2, h, r * 2)), p + Vector3(0, h * 0.5, 0))
	_push(cyls, t, c, Color(mode, rng.randf(), style, extra))
	if buildings_only and h > 4.0 and r > 2.0 and mode != 2: lod.append_array([p.x, p.y, p.z, r * 1.8, h, r * 1.8, 0.0, c.r, c.g, c.b, mode, fila])
	if solid: cols.append([t.origin, Vector3(r * 2, h, r * 2), 0.0, 1])

func prop(k: String, p: Vector3, yaw := 0.0, sc := 1.0, custom := Color.BLACK) -> void:
	if custom == Color.BLACK: custom = Color(rng.randf(), 0, 0, 0)
	if Kit.ALCANCE.has(k):
		kit(k, p, yaw, Vector3.ONE * sc, TROPIC[int(custom.r * 7.99)])
		return
	if buildings_only and not k in Flora.LONGE: return
	if Flora.PERTO.has(k): # planta que só existe perto da câmera
		kit(k, p, yaw, Vector3.ONE * sc, custom)
		return
	if Flora.PERTO.has(k + "_hd"): kit(k + "_hd", p, yaw, Vector3.ONE * sc, custom)
	_push16(props, k, Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3.ONE * sc), p), custom)

func glow(k: String, p: Vector3, s: Vector3, c: Color) -> void:
	_push16(glows, k, Transform3D(Basis.from_scale(s), p), c)

func palm(p: Vector3, sc := 1.0) -> void:
	if hw_near and Terra.road_at(Vector2(p.x, p.z)).x < 13.0: return
	prop("palm", p, rng.randf() * TAU, sc * rng.randf_range(0.85, 1.25))
	cols.append([p + Vector3(0, 1.5, 0), Vector3(0.5, 3, 0.5), 0.0, 1])

func tree(p: Vector3, sc := 1.0) -> void:
	if hw_near and Terra.road_at(Vector2(p.x, p.z)).x < 13.0: return
	prop("tree", p, rng.randf() * TAU, sc * rng.randf_range(0.8, 1.35), Color(rng.randf(), florada(0.15), 0, 1))
	cols.append([p + Vector3(0, 1.5, 0), Vector3(0.5, 3, 0.5), 0.0, 1])

## 0 = só folhas; senão, uma das floradas da Flora (índice/8)
func florada(chance: float) -> float:
	var q := rng.randf() / chance
	return (1.0 + floorf(q * Flora.FLORADAS)) / 8.0 if q < 1.0 else 0.0

## neon: caixa emissiva + halo
func neon(p: Vector3, s: Vector3, c: Color, blink := 1.0) -> void:
	box(p, s, c, 2, false, 0.0, 0.5, blink)

func neon_sign(p: Vector3, w: float, h: float, axis_x: bool, out: Vector2) -> void:
	var s := Vector3(0.35, h, w) if axis_x else Vector3(w, h, 0.35)
	box(p, s, Color.WHITE, 7)
	var c := NEON[rng.randi() % 5]
	glow("halo", p + Vector3(out.x * 1.0, h * 0.5, out.y * 1.0), Vector3.ONE * (maxf(w, h) * 1.9), Color(c.r, c.g, c.b, 0.20))

# ---------------------------------------------------------------- lotes
func fits(x: float, z: float, w: float, d: float) -> bool:
	for a: float in [-0.5, 0.5]:
		for b: float in [-0.5, 0.5]:
			var p := o + Vector2(x + w * a, z + d * b)
			if MapData.ring_s(p) > -12.5 or p.distance_to(MapData.HILL) < MapData.HILL_R + 6.0: return false
	return true

func _lots() -> void:
	for qx: int in [-1, 1]:
		for qz: int in [-1, 1]:
			var far := Vector2(1.0 if se[Vector2i(qx, 0)] else 0.0, 1.0 if se[Vector2i(0, qz)] else 0.0)
			var e := Vector2(54.4, 54.4) * far + (Vector2(60, 60) if flat_city else Vector2(59.4, 59.4)) * (Vector2.ONE - far)
			var hs := (e - Vector2(10.6, 10.6)) * 0.5
			var c := Vector2(qx, qz) * (e + Vector2(10.6, 10.6)) * 0.5
			var p := o + c
			var s := MapData.ring_s(p)
			if s > 30.0 or p.distance_to(MapData.HILL) < MapData.HILL_R: continue
			# mais próximo do mar: vira a frente para a orla
			var f := Vector2(-qx, -qz)
			if s > -115.0 and not MapData.node_ok(cx, cz):
				f = Vector2(signf(p.x), 0) if absf(p.x) > absf(p.y) else Vector2(0, signf(p.y))
				f = Vector2(f.x if f.x != 0 else float(-qx), f.y if f.y != 0 else float(-qz))
			if Terra.trank.get(Vector2i(cx, cz), 1.0) == 0.0 and qx < 0 and qz < 0:
				Casas.igreja(self, c, f * (Vector2(1, 0) if (cx + cz) % 2 == 0 else Vector2(0, 1)), hs)
				continue
			match MapData.district(p):
				MapData.D.CENTRO: _lot_centro(c, f, hs)
				MapData.D.ORLA: _lot_orla(c, f, hs)
				MapData.D.PORTO: _lot_porto(c, f)
				MapData.D.PARQUE:
					if flat_city and qx * qz > 0 and not MapData.in_cap(o): Casas.campo(self, c, hs)
					else: _lot_parque(c)
				_: Casas.quadra(self, c, f, hs, far)

func _w(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(o.x + x, yo + y, o.y + z)

func _pick(a: Array[Color]) -> Color:
	var c := a[rng.randi() % a.size()]
	return c.lerp(Color(rng.randf(), rng.randf(), rng.randf()), 0.06)

func _roof_kit(x: float, z: float, w: float, d: float, y: float, c: Color) -> void:
	# platibanda + casa de máquinas + ar-condicionado
	for sg: float in [-1.0, 1.0]:
		box(_w(x + sg * (w * 0.5 - 0.15), z, y), Vector3(0.3, 0.9, d), c * 0.95, 1)
		box(_w(x, z + sg * (d * 0.5 - 0.15), y), Vector3(w, 0.9, 0.3), c * 0.95, 1)
	box(_w(x + rng.randf_range(-0.2, 0.2) * w, z + rng.randf_range(-0.2, 0.2) * d, y), Vector3(w * 0.25, 2.6, d * 0.22), Color(0.55, 0.54, 0.52), 1)
	for k in 2:
		box(_w(x + rng.randf_range(-0.35, 0.35) * w, z + rng.randf_range(-0.35, 0.35) * d, y), Vector3(1.6, 1.1, 1.6), Color(0.62, 0.64, 0.66), 4)

func _storefront(x: float, z: float, w: float, d: float, f: Vector2, c: Color) -> void:
	# térreo comercial + marquise + letreiros nas duas frentes
	box(_w(x, z), Vector3(w, 4.6, d), c, 5)
	box(_w(x, z, 4.6), Vector3(w + 1.6, 0.35, d + 1.6), c.lerp(Color.WHITE, 0.4), 1)
	var sw := minf(w * 0.6, 9.0)
	if rng.randf() < 0.75: neon_sign(_w(x + rng.randf_range(-0.15, 0.15) * w, z + f.y * (d * 0.5 + 0.9), 5.1), sw, 1.7, false, Vector2(0, f.y))
	if rng.randf() < 0.75: neon_sign(_w(x + f.x * (w * 0.5 + 0.9), z + rng.randf_range(-0.15, 0.15) * d, 5.1), sw, 1.7, true, Vector2(f.x, 0))

func _lot_centro(c: Vector2, f: Vector2, hs: Vector2) -> void:
	for k in 3:
		var t := -18.0 + k * 18.0
		if fits(c.x + f.x * (hs.x - 0.6), c.y + t, 1, 1): prop("bush", _w(c.x + f.x * (hs.x - 0.6), c.y + t, 0.1), t, 0.9)
	var near := 1.0 - clampf((o + c).distance_to(Vector2(60, 0)) / 520.0, 0.0, 1.0)
	var r := rng.randf()
	if r < 0.42:
		if not fits(c.x, c.y, 42, 42): return
		var h := rng.randf_range(34.0, 62.0) + 70.0 * near * rng.randf()
		var col := _pick(TOWER)
		var glass := rng.randf() < 0.55
		var w := rng.randf_range(24, 32)
		var d := rng.randf_range(24, 32)
		_storefront(c.x, c.y, 42, 42, f, col)
		cols.append([_w(c.x, c.y, 2.5), Vector3(42, 5, 42), 0.0, 0])
		var h1 := h * rng.randf_range(0.55, 0.8)
		box(_w(c.x, c.y, 4.9), Vector3(w, h1, d), col, 3 if glass else 0, true)
		box(_w(c.x, c.y, 4.9 + h1), Vector3(w * 0.72, h - h1, d * 0.72), col, 3 if glass else 0, true)
		var top := 4.9 + h
		if not glass:
			for sx: float in [-1.0, 1.0]: # nervuras verticais
				for sz: float in [-1.0, 1.0]: box(_w(c.x + sx * w * 0.5, c.y + sz * d * 0.5, 4.9), Vector3(1.2, h1 + 1.5, 1.2), col.lerp(Color.WHITE, 0.35), 1)
		var nc := NEON[rng.randi() % 5]
		if rng.randf() < 0.7: # coroa neon visível de longe
			for sg: float in [-1.0, 1.0]:
				neon(_w(c.x + sg * w * 0.365, c.y, top - 0.6), Vector3(0.35, 0.5, d * 0.74), nc)
				neon(_w(c.x, c.y + sg * d * 0.365, top - 0.6), Vector3(w * 0.74, 0.5, 0.35), nc)
			glow("halo", _w(c.x, c.y, top), Vector3.ONE * w * 1.7, Color(nc.r, nc.g, nc.b, 0.16))
		if rng.randf() < 0.45:
			box(_w(c.x, c.y, top), Vector3(0.5, 14, 0.5), Color(0.4, 0.4, 0.42), 1)
			neon(_w(c.x, c.y, top + 14), Vector3(0.7, 0.7, 0.7), Color(1, 0.05, 0.03), 2.0)
		else: _roof_kit(c.x, c.y, w * 0.72, d * 0.72, top, col)
	elif r < 0.60:
		# torre cilíndrica
		if not fits(c.x, c.y, 40, 40): return
		var h := rng.randf_range(36.0, 84.0)
		var col := _pick(TOWER)
		_storefront(c.x, c.y, 38, 38, f, col)
		cols.append([_w(c.x, c.y, 2.5), Vector3(38, 5, 38), 0.0, 0])
		cyl(_w(c.x, c.y, 4.9), 14, h, col, 3, true)
		cyl(_w(c.x, c.y, 4.9 + h), 11, 5, col, 5, false)
		var nc := NEON[rng.randi() % 5]
		cyl(_w(c.x, c.y, 4.3 + h), 14.3, 0.6, nc, 2, false, 0.5, 1.0)
	else:
		var n := 2 if r < 0.85 else 1
		for k in 2:
			for q in n:
				var w := hs.x - 2.2
				var d := hs.y * 2.0 / n - 2.2
				var x := c.x + (-0.5 if k == 0 else 0.5) * hs.x
				var z := c.y - hs.y + (q + 0.5) * hs.y * 2.0 / n
				if not fits(x, z, w, d): continue
				var h := floorf(rng.randf_range(3, 9)) * 3.2
				var col := _pick(TOWER if rng.randf() < 0.4 else TROPIC)
				_storefront(x, z, w, d, f, col)
				box(_w(x, z, 4.9), Vector3(w - 0.6, h, d - 0.6), col, 0, false, 0.0, rng.randf())
				cols.append([_w(x, z, (h + 4.9) * 0.5), Vector3(w, h + 4.9, d), 0.0, 0])
				_roof_kit(x, z, w - 0.6, d - 0.6, 4.9 + h, col)
				if rng.randf() < 0.35: # outdoor no telhado
					neon_sign(_w(x, z + f.y * (d * 0.5 - 1.5), 7.2 + h), 11.0, 4.2, false, Vector2(0, f.y))
					box(_w(x - 3, z + f.y * (d * 0.5 - 1.5), 4.9 + h), Vector3(0.25, 2.4, 0.25), Color(0.2, 0.2, 0.22), 1)
					box(_w(x + 3, z + f.y * (d * 0.5 - 1.5), 4.9 + h), Vector3(0.25, 2.4, 0.25), Color(0.2, 0.2, 0.22), 1)

func _lot_orla(c: Vector2, f: Vector2, hs: Vector2) -> void:
	# hotel art-déco pastel com marquises, torre de canto arredondada e tubos de neon
	var w := rng.randf_range(22, 30)
	var d := rng.randf_range(22, 30)
	var cc := c + f * (hs - Vector2(w, d) * 0.5 - Vector2.ONE)
	if not fits(cc.x, cc.y, w + 2, d + 2):
		cc = c - f * 6.0
		w = 18; d = 18
		if not fits(cc.x, cc.y, 20, 20):
			for k in 4:
				var p := c + Vector2(rng.randf_range(-20, 20), rng.randf_range(-20, 20))
				if fits(p.x, p.y, 3, 3): palm(_w(p.x, p.y))
			return
	var col := _pick(PASTEL)
	var trim := Color("fdf6ea")
	var nc := NEON[rng.randi() % 3]
	var fl := rng.randi_range(3, 9)
	var h := fl * 3.2
	_storefront(cc.x, cc.y, w, d, f, col)
	box(_w(cc.x, cc.y, 4.9), Vector3(w, h, d), col, 0, false, 0.0, 0.8)
	cols.append([_w(cc.x, cc.y, (h + 4.9) * 0.5), Vector3(w, h + 4.9, d), 0.0, 0])
	for k in fl: # "sobrancelhas" horizontais e varandas
		var y := 4.9 + k * 3.2 + 2.75
		box(_w(cc.x + f.x * (w * 0.5 + 0.45), cc.y - f.y * 2.0, y), Vector3(0.9, 0.18, d - 7.0), trim, 1)
		box(_w(cc.x - f.x * 2.0, cc.y + f.y * (d * 0.5 + 0.45), y), Vector3(w - 7.0, 0.18, 0.9), trim, 1)
	# torre de canto
	var corner := cc + f * Vector2(w * 0.5 - 2.2, d * 0.5 - 2.2)
	cyl(_w(corner.x, corner.y, 4.9), 3.4, h + 3.6, trim, 0, false, 0.6)
	for k in 3: cyl(_w(corner.x, corner.y, 5.3 + h + k * 1.1), 3.55 - k * 0.05, 0.22, nc, 2, false, 0.5, 1.0)
	box(_w(corner.x, corner.y, 8.5 + h), Vector3(0.4, 7.0, 0.4), trim, 1)
	glow("halo", _w(corner.x, corner.y, 7 + h), Vector3.ONE * 13.0, Color(nc.r, nc.g, nc.b, 0.24))
	# tubos de neon horizontais
	neon(_w(cc.x + f.x * (w * 0.5 + 0.95), cc.y - f.y * 2.0, 4.9 + 2.75), Vector3(0.14, 0.16, d - 7.0), nc)
	neon(_w(cc.x - f.x * 2.0, cc.y + f.y * (d * 0.5 + 0.95), 4.9 + 2.75), Vector3(w - 7.0, 0.16, 0.14), nc)
	neon(_w(cc.x + f.x * (w * 0.5 + 0.05), cc.y - f.y * 2.0, 4.7 + h), Vector3(0.2, 0.2, d - 7.0), nc)
	neon(_w(cc.x - f.x * 2.0, cc.y + f.y * (d * 0.5 + 0.05), 4.7 + h), Vector3(w - 7.0, 0.2, 0.2), nc)
	# letreiro vertical
	if rng.randf() < 0.8:
		neon_sign(_w(cc.x + f.x * (w * 0.5 + 1.1), cc.y - f.y * d * 0.36, 6.5), 1.9, minf(h, 13.0), true, Vector2(f.x, 0))
	_roof_kit(cc.x, cc.y, w, d, 4.9 + h, col)
	# piscina e palmeiras no quintal
	var b := c - f * (hs - Vector2(7.2, 6.0))
	if fits(b.x, b.y, 13, 13):
		box(_w(b.x, b.y, 0.05), Vector3(13, 0.22, 10), trim, 1)
		box(_w(b.x, b.y, 0.10), Vector3(10.5, 0.22, 7), Color.WHITE, 6)
	for k in 15:
		var p := c + Vector2(rng.randf_range(-21, 21), rng.randf_range(-21, 21))
		var dc := (p - cc).abs()
		if (dc.x < w * 0.5 + 2.0 and dc.y < d * 0.5 + 2.0) or (absf(p.x - b.x) < 7.5 and absf(p.y - b.y) < 6.0): continue
		if not fits(p.x, p.y, 2, 2): continue
		if k < 5: palm(_w(p.x, p.y, 0.1))
		elif k < 12: prop("bush", _w(p.x, p.y, 0.1), rng.randf() * TAU, rng.randf_range(0.9, 1.7))
		elif Vector2(p - b).length() > 9.0: prop("umbrella", _w(p.x, p.y, 0.1), rng.randf() * TAU)
	# canteiros com sebe junto à fachada
	for k in 6:
		prop("bush", _w(cc.x + f.x * (w * 0.5 + 1.4), cc.y - d * 0.4 + k * d * 0.16, 0.1), rng.randf() * TAU, 0.8)

func _lot_porto(c: Vector2, f: Vector2) -> void:
	var r := rng.randf()
	if r < 0.5:
		var w := 40.0
		var d := rng.randf_range(24, 38)
		if not fits(c.x, c.y, w, d): return
		var col := _pick(RUST)
		var h := rng.randf_range(9, 14)
		box(_w(c.x, c.y), Vector3(w, h, d), col, 4, true)
		box(_w(c.x, c.y, h), Vector3(w * 0.96, 1.2, d * 0.5), col * 0.9, 4)
		for k in 3: box(_w(c.x - 12 + k * 12, c.y + f.y * (d * 0.5 + 0.06)), Vector3(6, 5.4, 0.25), Color(0.25, 0.27, 0.3), 4)
		if rng.randf() < 0.6: neon_sign(_w(c.x, c.y + f.y * (d * 0.5 + 0.3), h - 3.2), 12, 2.2, false, Vector2(0, f.y))
		glow("halo", _w(c.x, c.y + f.y * (d * 0.5 + 0.8), 6.4), Vector3.ONE * 5.0, Color(1, 0.6, 0.25, 0.5))
	elif r < 0.82:
		for a in 3:
			for b in 5:
				var x := c.x - 15.0 + a * 14.0
				var z := c.y - 19.0 + b * 8.0
				if rng.randf() < 0.25 or not fits(x, z, 13, 4): continue
				var n := rng.randi_range(1, 4)
				for k in n: box(_w(x + rng.randf_range(-0.3, 0.3), z, k * 2.7), Vector3(12.2, 2.6, 2.5), _pick(RUST), 4)
				cols.append([_w(x, z, n * 1.35), Vector3(12.2, n * 2.7, 2.5), 0.0, 0])
	else:
		for a: float in [-12.0, 12.0]:
			for b: float in [-12.0, 12.0]:
				if not fits(c.x + a, c.y + b, 20, 20): continue
				var h := rng.randf_range(8, 15)
				cyl(_w(c.x + a, c.y + b), 8.5, h, Color("d9d4c8"), 4, true)
				cyl(_w(c.x + a, c.y + b, h * 0.7), 8.6, 0.8, _pick(RUST), 1)
				neon(_w(c.x + a, c.y + b, h + 0.2), Vector3(0.4, 0.5, 0.4), Color(1, 0.08, 0.04), 2.0)

func _lot_parque(c: Vector2) -> void:
	for k in 13:
		var p := c + Vector2(rng.randf_range(-20, 20), rng.randf_range(-20, 20))
		if p.distance_to(c) < 8.0: continue
		if rng.randf() < 0.35: palm(_w(p.x, p.y, 0.1))
		else: tree(_w(p.x, p.y, 0.1), 1.15)
	for k in 9: prop("bush", _w(c.x + rng.randf_range(-22, 22), c.y + rng.randf_range(-22, 22), 0.1), rng.randf() * TAU, rng.randf_range(0.8, 1.6))
	for k in 16:
		var a := TAU * k / 16.0
		prop("flores", _w(c.x + cos(a) * 6.3, c.y + sin(a) * 6.3, 0.1), a, 1.1)
	cyl(_w(c.x, c.y, 0.1), 5.0, 0.55, Color("cfc7b8"), 1, true)
	cyl(_w(c.x, c.y, 0.18), 4.5, 0.55, Color.WHITE, 6)
	cyl(_w(c.x, c.y, 0.1), 0.9, 2.6, Color("cfc7b8"), 1)
	cyl(_w(c.x, c.y, 2.5), 1.8, 0.35, Color("cfc7b8"), 1)
	for k in 4:
		var a := k * PI * 0.5 + 0.7
		prop("bench", _w(c.x + cos(a) * 7.6, c.y + sin(a) * 7.6, 0.12), -a - PI * 0.5)

# ---------------------------------------------------------------- chão
func _interior() -> Color:
	match MapData.district(o + Vector2(30, 30)):
		MapData.D.CENTRO: return Color(0, 0, 1, 0)
		MapData.D.ORLA: return Color(0.02, 0.85, 0.13, 0)
		MapData.D.PORTO: return Color(0.1, 0, 0.5, 0.4)
	return Color(0, 1, 0, 0)

func _rect(x0: float, z0: float, x1: float, z1: float, y: float, w: Color) -> void:
	rects.append_array([o.x + x0, o.y + z0, o.x + x1, o.y + z1, yo + y, w.g - w.b - w.a - w.r])
	ground.col = w
	ground.quad(_w(x0, z0, y), _w(x1, z0, y), _w(x1, z1, y), _w(x0, z1, y), Vector3.UP)

func _slabs() -> void:
	var y := MapData.SLAB
	var con := Color(0, 0, 1, 0)
	var hw := MapData.ROAD_HW
	for qx: int in [-1, 1]:
		for qz: int in [-1, 1]:
			var sx: bool = se[Vector2i(qx, 0)]
			var sz: bool = se[Vector2i(0, qz)]
			var lx := 54.5 if sx else 60.0          # fim do lote
			var lz := 54.5 if sz else 60.0
			var ex := 56.5 if sx else 60.0          # fim da calçada
			var ez := 56.5 if sz else 60.0
			var it := Color(0, 1, 0, 0) if MapData.district(o + Vector2(qx, qz) * 35.0) == MapData.D.PARQUE else _interior()
			_qrect(qx, qz, 10.6, 10.6, lx, lz, y, it)
			_qrect(qx, qz, hw, hw, 10.6, ez, y, con)
			_qrect(qx, qz, 10.6, hw, ex, 10.6, y, con)
			if sx: _qrect(qx, qz, lx, 10.6, ex, ez, y, con)
			if sz: _qrect(qx, qz, 10.6, lz, lx, ez, y, con)
			ground.col = con
			_curb(Vector2(qx * hw, qz * hw), Vector2(qx * hw, qz * ez), Vector3(-qx, 0, 0), y)
			_curb(Vector2(qx * hw, qz * hw), Vector2(qx * ex, qz * hw), Vector3(0, 0, -qz), y)
			if sx or not MapData.flat.has(Vector2i(cx + qx, cz)): _curb(Vector2(qx * ex, qz * hw), Vector2(qx * ex, qz * ez), Vector3(qx, 0, 0), y, 0.0 if sx else -0.7)
			if sz or not MapData.flat.has(Vector2i(cx, cz + qz)): _curb(Vector2(qx * hw, qz * ez), Vector2(qx * ex, qz * ez), Vector3(0, 0, qz), y, 0.0 if sz else -0.7)
			cols.append([_w(qx * (hw + ex) * 0.5, qz * (hw + ez) * 0.5, y * 0.5 - 0.5), Vector3(ex - hw, y + 1.0, ez - hw), 0.0, 0])
	cols.append([_w(0, 0, -0.5), Vector3(120, 1, 120), 0.0, 0])
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if MapData.arm(cx, cz, d) == 0:
			var a := Vector2(d) * hw
			var b := Vector2(d) * 60.0
			var s := Vector2(absf(d.y), absf(d.x)) * hw
			var r := Rect2(a - s, Vector2.ZERO).expand(b + s)
			r = r.expand(a + s)
			_rect(r.position.x, r.position.y, r.end.x, r.end.y, y, Color(0, 1, 0, 0))

func _qrect(qx: int, qz: int, x0: float, z0: float, x1: float, z1: float, y: float, w: Color) -> void:
	_rect(minf(qx * x0, qx * x1), minf(qz * z0, qz * z1), maxf(qx * x0, qx * x1), maxf(qz * z0, qz * z1), y, w)

## face vertical do meio-fio entre a e b
func _curb(a: Vector2, b: Vector2, nn: Vector3, y: float, y0 := 0.0) -> void:
	ground.quad(_w(a.x, a.y, y0), _w(b.x, b.y, y0), _w(b.x, b.y, y), _w(a.x, a.y, y), nn)

func _gw(p: Vector2) -> Color:
	var s := MapData.ring_s(p)
	var fa := MapData.fora_aero(p)
	if fa < 12.0: return Color(0, 1, 0, 0) if fa < 1.0 else Color(0.1, 0, 0, 0.9)
	if p.distance_to(MapData.HILL) < MapData.HILL_R + 40.0:
		var n := MapData.normal(p.x, p.y)
		var rk := smoothstep(0.96, 0.90, n.y)
		return Color(0, 1.0 - rk * 0.7, 0, rk * 0.7)
	if s > 11.0:
		if p.distance_to(MapData.LIGHT_HOUSE) < 62.0: return Color(0.1, 0.3, 0, 0.8)
		var e := smoothstep(11.0, 22.0, s)
		return Color(e, 1.0 - e, 0, 0)
	return _interior() if s < -8.0 else Color(0, 1, 0, 0)

func _terrain(_smin: float, hd: float) -> void:
	var hill := hd < MapData.HILL_R + 90.0
	var cell := 10.0
	var n := 12
	var base := ground.v.size()
	gb = base
	var y0 := -0.03
	for j in n + 1:
		for i in n + 1:
			var p := o + Vector2(-60 + i * cell, -60 + j * cell)
			ground.col = _gw(p)
			ground.vert(Vector3(p.x, MapData.height(p.x, p.y) + y0, p.y), MapData.normal(p.x, p.y) if hill or MapData.ring_s(p) > 0.0 else Vector3.UP)
	for j in n:
		for i in n:
			var a := base + j * (n + 1) + i
			ground.tri_i(a, a + 1, a + n + 2)
			ground.tri_i(a, a + n + 2, a + n + 1)
	for k in ground.ix: faces.append(ground.v[k])
	# calçadas rentes nas vias que cruzam chunks costeiros
	if node:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var arm := MapData.arm(cx, cz, d)
			if arm == 0: continue
			var ln := _arm_len(d, arm)
			for sg: float in [-1.0, 1.0]:
				var along := MapData.ROAD_HW
				while along < ln:
					var e := minf(along + 8.0, ln)
					var a := Vector2(d) * along; var b := Vector2(d) * e
					var l := Vector2(-d.y, d.x) * sg
					if MapData.ring_s(o + b + l * 9.0) < -8.0:
						var p0 := a + l * MapData.ROAD_HW; var p1 := b + l * 10.6
						_rect(minf(p0.x, p1.x), minf(p0.y, p1.y), maxf(p0.x, p1.x), maxf(p0.y, p1.y), 0.04, Color(0, 0, 1, 0))
					along = e

# ---------------------------------------------------------------- vias
func _arm_len(d: Vector2i, arm: int) -> float:
	return 60.0 if arm == 1 else (MapData.ring_hit(Vector2i(cx, cz), d) - o).length() - 3.0

func _urban(p: Vector2) -> float:
	match MapData.district(p):
		MapData.D.CENTRO: return 1.0
		MapData.D.ORLA: return 0.8
		MapData.D.PORTO: return 0.4
	return 0.2

func _road_strip(p0: Vector2, p1: Vector2, d: Vector2, a0: float, a1: float, c0: float, c1: float, ub: float, y := 0.0, d1 := Vector2.ZERO, w0 := MapData.ROAD_HW, n0 := Vector2.ZERO, n1 := Vector2.ZERO) -> void:
	if d1 == Vector2.ZERO: d1 = d
	var l0 := Vector2(-d.y, d.x) if n0 == Vector2.ZERO else n0
	var l1 := Vector2(-d1.y, d1.x) if n1 == Vector2.ZERO else n1
	road.col = Color(1, w0 / 10.0, d.x * 0.5 + 0.5, d.y * 0.5 + 0.5)
	var up := Vector3.UP
	var i := road.v.size()
	road.u2 = Vector2(c0, ub)
	y += yo
	road.vert(Vector3(p0.x - l0.x * w0, y, p0.y - l0.y * w0), up, Vector2(-w0, a0))
	road.vert(Vector3(p0.x + l0.x * w0, y, p0.y + l0.y * w0), up, Vector2(w0, a0))
	road.u2 = Vector2(c1, ub)
	road.col = Color(1, w0 / 10.0, d1.x * 0.5 + 0.5, d1.y * 0.5 + 0.5)
	road.vert(Vector3(p1.x + l1.x * w0, y, p1.y + l1.y * w0), up, Vector2(w0, a1))
	road.vert(Vector3(p1.x - l1.x * w0, y, p1.y - l1.y * w0), up, Vector2(-w0, a1))
	road.tri_i(i, i + 1, i + 2)
	road.tri_i(i, i + 2, i + 3)

func _roads() -> void:
	var hw := MapData.ROAD_HW
	var ub := _urban(o)
	road.col = Color(0, 0.7, 1, 0.5)
	road.u2 = Vector2(0, ub)
	var i := road.v.size()
	for q: Vector2 in [Vector2(-hw, -hw), Vector2(hw, -hw), Vector2(hw, hw), Vector2(-hw, hw)]:
		road.vert(_w(q.x, q.y), Vector3.UP, Vector2(q.y, o.x + q.x))
	road.tri_i(i, i + 1, i + 2)
	road.tri_i(i, i + 2, i + 3)
	var arms := 0
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var arm := MapData.arm(cx, cz, d)
		if arm == 0: continue
		arms += 1
		var ln := _arm_len(d, arm)
		var ax := Vector2(absi(d.x), absi(d.y))
		var fd := Vector2(d)
		var base := o.dot(ax)
		var sg := fd.dot(ax)
		if arm == 1:
			_road_strip(o + fd * hw, o + fd * ln, ax, base + sg * hw, base + sg * ln, 0.0, ln - hw, ub)
		else:
			var mid := (hw + ln) * 0.5
			_road_strip(o + fd * hw, o + fd * mid, ax, base + sg * hw, base + sg * mid, 0.0, mid - hw, ub)
			_road_strip(o + fd * mid, o + fd * ln, ax, base + sg * mid, base + sg * ln, mid - hw, 2.5, ub)
		_arm_props(fd, ln, arm)
	if arms >= 3: _signals()

func _lamp(p: Vector2, to_road: Vector2, y := 0.0, kind := "lamp") -> void:
	var yaw := atan2(-to_road.x, -to_road.y)
	var pos := Vector3(p.x, y, p.y)
	prop(kind, pos, yaw)
	var alt := kind == "lamp"
	var h := pos + Vector3(to_road.x * (2.4 if alt else 1.7), 7.3 if alt else 6.3, to_road.y * (2.4 if alt else 1.7))
	var c := Color(1.0, 0.72, 0.38) if alt else Color(1.0, 0.80, 0.56)
	glow("beam", h, Vector3(3.3, h.y - y - 0.1, 3.3), Color(c.r, c.g, c.b, 0.20))
	glow("pool", Vector3(h.x, y + 0.05, h.z), Vector3(15, 1, 15) if alt else Vector3(12, 1, 12), Color(1.0, 0.62 if alt else 0.70, 0.28 if alt else 0.42, 0.42))
	glow("halo", h, Vector3.ONE * (2.6 if alt else 2.1), Color(1.0, c.g + 0.02, c.b + 0.04, 0.7))

func _arm_props(d: Vector2, ln: float, arm: int) -> void:
	var dist := MapData.district(o + d * 30.0)
	var y := yo + (MapData.SLAB if flat_city else 0.03)
	for sg: float in [-1.0, 1.0]:
		var l := Vector2(-d.y, d.x) * sg
		var along := 15.0
		while along < ln - 8.0:
			if (int(along / 30.0) + (1 if sg > 0 else 0)) % 2 == 0 or dist == MapData.D.CENTRO:
				_lamp(o + d * along + l * 8.0, -l, y)
			var t := o + d * (along + 7.5) + l * 9.0
			if along + 10.0 < ln:
				if dist == MapData.D.ORLA or (dist == MapData.D.CENTRO and rng.randf() < 0.5): palm(Vector3(t.x, y, t.y), 0.95)
				elif dist == MapData.D.JARDIM and rng.randf() < 0.6: tree(Vector3(t.x, y, t.y), 0.75)
			var r := rng.randf()
			var q := o + d * (along + 3.0 + r * 6.0) + l * 8.2
			var yaw := atan2(l.x, l.y)
			if dist != MapData.D.PORTO:
				if r < 0.28: prop("bench", Vector3(q.x, y, q.y) , yaw + PI)
				elif r < 0.5: prop("trash", Vector3(q.x, y, q.y))
				elif r < 0.62: prop("hydrant", Vector3(q.x, y, q.y))
			along += 30.0
		_mobilia(d, l, y, ln, arm, dist)
		# vagas de estacionamento junto ao meio-fio (sentido da mão direita)
		if sg > 0.0 or arm == 1:
			var dr := d if sg > 0.0 else -d
			for k in 2:
				if rng.randf() < 0.45:
					var p := o + d * (24.0 + k * 18.0) + l * 5.7
					parking.append([Vector3(p.x, yo, p.y), atan2(-dr.x, -dr.y)])

## ponto de ônibus, banca, orelhão e placa de esquina na calçada; sorteio próprio para não mexer no resto da quadra
func _mobilia(d: Vector2, l: Vector2, y: float, ln: float, arm: int, dist: int) -> void:
	if dist == MapData.D.PORTO or arm != 1: return
	var h := absi(hash(Vector3i(cx, cz, int(d.x * 3.0 + d.y * 5.0 + l.x * 11.0 + l.y * 17.0))))
	var rua := atan2(-l.x, -l.y)                 # +Z da peça aponta para a rua
	var cor: Color = TROPIC[h % 8]
	if ln > 58.0 and h % 5 < 2: # a 49 m: longe das entradas das lojas, que ficam a 36 m
		var p := o + d * 49.0 + l * 9.35
		if hw_near and Terra.road_at(p).x < 13.0: return
		if h % 5 == 0 or dist != MapData.D.CENTRO:
			kit("ponto", Vector3(p.x, y, p.y), rua, Vector3.ONE, cor)
			cols.append([Vector3(p.x, y + 1.3, p.y) + Vector3(l.x, 0, l.y) * 0.62, Vector3(4.2, 2.6, 0.2), rua, 0])
		else:
			kit("banca", Vector3(p.x, y, p.y), rua, Vector3.ONE, cor)
			cols.append([Vector3(p.x, y + 1.35, p.y), Vector3(3.9, 2.7, 1.7), rua, 0])
	if h % 7 == 3:
		var p := o + d * 12.6 + l * 8.4
		kit("orelhao", Vector3(p.x, y, p.y), rua, Vector3.ONE, [Color(0.05, 0.22, 0.62), Color(0.95, 0.42, 0.05), Color(0.10, 0.45, 0.25)][h % 3])
		cols.append([Vector3(p.x, y + 1.0, p.y), Vector3(0.3, 2.0, 0.3), 0.0, 1])
	if l.x + l.y > 0.0 and ln > 20.0:
		var p := o + d * 9.6 + l * 9.6
		kit("placa", Vector3(p.x, y, p.y), atan2(d.x, d.y), Vector3.ONE, Color.WHITE)

func _signals() -> void:
	for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		if MapData.arm(cx, cz, Vector2i(-d)) == 0: continue
		var right := Vector2(-d.y, d.x)
		var p := o + d * 8.0 + right * 8.0
		var tr := -right
		prop("signal", Vector3(p.x, yo + (MapData.SLAB if flat_city else 0.0), p.y), atan2(-tr.x, -tr.y), 1.0, Color(1.0 if d.x != 0 else 0.0, 0.01, 0, 0))

## ruas secundárias nas divisas: cada chunk desenha a sua metade (3,5 m), a calçada e os postes de um lado
func _side_streets() -> void:
	var ub := _urban(o) * 0.8
	for d: Vector2i in se:
		if not se[d]: continue
		var fd := Vector2(d)
		var pedra := _pedra(Vector2i(cx, cz) * 2 + d)
		var ax := Vector2(absi(d.y), absi(d.x))          # sentido da rua
		var base := o.dot(ax)
		var side := fd.dot(Vector2(-ax.y, ax.x))         # lado em que este chunk fica em relação ao eixo
		for sg: float in [-1.0, 1.0]:
			var canto: bool = se[Vector2i(ax * sg)]
			var ln := 56.5 if canto else 60.0
			_half_strip(fd * 60.0 + ax * sg * 7.0, fd * 60.0 + ax * sg * ln, ax, side, base + sg * 7.0, base + sg * ln, 0.0, ln - 7.0, ub, 0.30 if pedra else 0.40)
			if canto: # quarto do cruzamento entre duas ruas secundárias
				if d.x != 0 or not se.get(Vector2i(ax * sg), false):
					var a := fd * 56.5 + ax * sg * 56.5
					var b := fd * 60.0 + ax * sg * 60.0
					road.col = Color(0.22 if _pedra(Vector2i(cx, cz) * 2 + d + Vector2i(ax * sg)) else 0.0, 0.35, 1, 0.5)
					road.u2 = Vector2(0, ub)
					var i := road.v.size()
					for q: Vector2 in [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]: road.vert(_w(q.x, q.y), Vector3.UP, Vector2(o.y + q.y, o.x + q.x))
					road.tri_i(i, i + 1, i + 2)
					road.tri_i(i, i + 2, i + 3)
			_side_props(fd, ax * sg, ln)

## bairros calçados de paralelepípedo; m em meia quadra, igual para os dois chunks que dividem a rua
static func _pedra(m: Vector2i) -> bool:
	return absi(hash(Vector2i(m.x >> 2, m.y >> 2))) % 5 == 0 and MapData.district(Vector2(m) * 60.0) != MapData.D.CENTRO

func _half_strip(p0: Vector2, p1: Vector2, d: Vector2, side: float, a0: float, a1: float, c0: float, c1: float, ub: float, kind: float) -> void:
	var l := Vector2(-d.y, d.x)
	road.col = Color(kind, 0.35, d.x * 0.5 + 0.5, d.y * 0.5 + 0.5)
	var i := road.v.size()
	var e := -l * side * 3.5                             # borda do lado do chunk
	road.u2 = Vector2(c0, ub)
	road.vert(_w(p0.x + e.x, p0.y + e.y), Vector3.UP, Vector2(-side * 3.5, a0))
	road.vert(_w(p0.x, p0.y), Vector3.UP, Vector2(0, a0))
	road.u2 = Vector2(c1, ub)
	road.vert(_w(p1.x, p1.y), Vector3.UP, Vector2(0, a1))
	road.vert(_w(p1.x + e.x, p1.y + e.y), Vector3.UP, Vector2(-side * 3.5, a1))
	road.tri_i(i, i + 1, i + 2)
	road.tri_i(i, i + 2, i + 3)

## postes com fiação (só no lado +x/+z), árvores pequenas e placa de parada na boca da rua
func _side_props(fd: Vector2, p: Vector2, ln: float) -> void:
	var y := yo + MapData.SLAB
	var jard := MapData.district(o + fd * 35.0 + p * 35.0) in [MapData.D.JARDIM, MapData.D.PARQUE]
	var pos := fd.x + fd.y > 0.0
	var h := absi(hash(Vector3i(cx * 3 + int(fd.x), cz * 3 + int(fd.y), int(p.x * 2.0 + p.y * 5.0))))
	if h % 11 == 4 and ln > 40.0:
		var q := o + fd * 57.7 + p * 36.0
		kit("cacamba", Vector3(q.x, yo + 0.01, q.y), atan2(fd.x, fd.y), Vector3.ONE, RUST[h % 6])
		cols.append([Vector3(q.x, yo + 0.65, q.y), Vector3(3.0, 1.3, 1.6), atan2(fd.x, fd.y), 0])
		for s: float in [-1.0, 1.0]:
			var e := q + p * s * 2.6
			kit("cone", Vector3(e.x, yo + 0.01, e.y), 0.0, Vector3.ONE, Color.WHITE)
	for along: float in [15.0, 45.0]:
		var q := o + fd * 56.1 + p * along
		if pos:
			_lamp(q, fd, y, "poste")
			if along < 20.0 and hash(Vector2i(int(q.x), int(q.y))) % 4 == 0: kit("trafo", Vector3(q.x, y, q.y), atan2(p.x, p.y) - PI * 0.5, Vector3.ONE, Color.WHITE)
	if pos: # vãos de 30 m entre postes: no meio da quadra, sobre a rua principal e na divisa com a quadra seguinte
		var vaos: Array[float] = [30.0]
		if p.x + p.y > 0.0:
			vaos.append(0.0)
			var viz := Vector2i(cx + int(p.x), cz + int(p.y))
			if MapData.sec(viz, Vector2i(fd)): vaos.append(60.0)
		for v in vaos:
			var q := o + fd * 56.1 + p * v
			kit("fios", Vector3(q.x, y, q.y), atan2(p.x, p.y), Vector3.ONE, Color(0.03, 0.03, 0.035))
	for along: float in [23.0, 36.0, 51.0]:
		if rng.randf() > (0.6 if jard else 0.0): continue
		var q := o + fd * 55.4 + p * (along + rng.randf_range(-2.0, 2.0))
		tree(Vector3(q.x, y, q.y), 0.52)
	# quem sai da rua secundária para na principal (mão direita)
	if Vector2(-p.y, p.x).dot(fd) > 0.0:
		var q := o + fd * 56.0 + p * 8.2
		kit("pare", Vector3(q.x, y, q.y), atan2(p.x, p.y), Vector3.ONE, Color.WHITE)
	if rng.randf() < 0.3:
		var q := o + fd * 55.6 + p * rng.randf_range(12.0, 50.0)
		prop("trash", Vector3(q.x, y, q.y))

func _ring_road() -> void:
	var cnt := MapData.ring_pts.size()
	for k in cnt:
		var a := MapData.ring_pts[k]
		var b := MapData.ring_pts[(k + 1) % cnt]
		var m := (a + b) * 0.5
		if absf(m.x - o.x) > 60.0 or absf(m.y - o.y) > 60.0 or (m.x - o.x) == -60.0 or (m.y - o.y) == -60.0: continue
		var na := MapData.ring_n[k]
		var nb := MapData.ring_n[(k + 1) % cnt]
		var ta := Vector2(-na.y, na.x)
		var tb := Vector2(-nb.y, nb.x)
		var dist := MapData.district(m - na * 30.0)
		var ub := _urban(m - na * 30.0) * 0.8
		_road_strip(a, b, ta, k * 12.0, (k + 1) * 12.0, 99.0, 99.0, ub, 0.015, tb)
		ground.col = Color(0, 0, 1, 0)
		var junction := false
		for q in MapData.ring_nodes:
			if MapData.nodes[q].distance_squared_to(m) < 210.0: junction = true
		for sd: Array in [[7.0, 12.5], [-7.0, -10.6]]:
			if sd[0] < 0.0 and junction: continue
			ground.quad(_v3(a + na * sd[0]), _v3(b + nb * sd[0]), _v3(b + nb * sd[1]), _v3(a + na * sd[1]), Vector3.UP)
			ground.quad(_v3(a + na * sd[0], -0.05), _v3(b + nb * sd[0], -0.05), _v3(b + nb * sd[0]), _v3(a + na * sd[0]), Vector3(-na.x, 0, -na.y) * signf(sd[0]))
		if k % 3 == 0:
			var out := (k / 3) % 2 == 0
			var p := a + na * (8.0 if out else -8.0)
			if out or not junction: _lamp(p, -na if out else na, 0.03)
		if dist != MapData.D.PORTO:
			if k % 2 == 1:
				var p := a + na * 10.8
				palm(_v3(p))
				if not junction and k % 4 == 1:
					p = a - na * 9.6
					palm(_v3(p))
			elif k % 6 == 2:
				var p := a + na * 11.4
				prop("bench", _v3(p), atan2(na.x, na.y) + PI)
			elif k % 10 == 4:
				var p := a + na * 9.0
				prop("trash", _v3(p))

func _v3(p: Vector2, y := 0.04) -> Vector3: return Vector3(p.x, y, p.y)

# ---------------------------------------------------------------- natureza
func _hill_props() -> void:
	for k in 60:
		var p := o + Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 60))
		var d := p.distance_to(MapData.HILL)
		if d > 160.0 and absf((p - MapData.HILL).angle_to(Vector2(1, 1))) < 1.8: continue # casas do morro
		if d > MapData.HILL_R + 8.0 or d < 74.0: continue
		if absf((p - MapData.HILL).angle_to(Vector2(1, 1))) < 0.16: continue # trilha de acesso (sudeste)
		var y := MapData.height(p.x, p.y) - 0.15
		var r := rng.randf()
		if r < 0.60: tree(Vector3(p.x, y, p.y), 1.25)
		elif r < 0.75: palm(Vector3(p.x, y, p.y))
		elif r < 0.9: prop("bush", Vector3(p.x, y, p.y), rng.randf() * TAU, rng.randf_range(1.0, 2.0))
		else: prop("rock", Vector3(p.x, y, p.y), rng.randf() * TAU, rng.randf_range(0.8, 2.4))

func _beach_props() -> void:
	var hq := absi(hash(Vector2i(cx * 7 + 1, cz * 13 + 5)))
	if hq % 3 != 0:
		for k in 12: # um quiosque por trecho, logo depois do calçadão
			var p := o + Vector2(((hq >> 3) % 100 - 50) * 0.9, ((hq >> 11) % 100 - 50) * 0.9) + Vector2.from_angle(k * 0.7) * k * 4.0
			var s := MapData.ring_s(p)
			if s < 21.0 or s > 28.0 or absf(p.x - o.x) > 58.0 or absf(p.y - o.y) > 58.0: continue
			if p.distance_to(MapData.LIGHT_HOUSE) < 40.0 or MapData.district(p) == MapData.D.PORTO or (absf(p.x) < 440.0 and p.y > 0.0): continue
			if hw_near and Terra.road_at(p).x < 16.0: continue
			var y := MapData.height(p.x, p.y) - 0.05
			kit("quiosque", Vector3(p.x, y, p.y), 0.0, Vector3.ONE, TROPIC[hq % 8])
			cols.append([Vector3(p.x, y + 0.6, p.y), Vector3(3.4, 1.2, 3.4), 0.0, 1])
			break
	for k in 26:
		var p := o + Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 60))
		var s := MapData.ring_s(p)
		var bw := MapData.beach_w(p)
		if s < 17.0 or s > 16.0 + bw * 0.8: continue
		if p.distance_to(MapData.LIGHT_HOUSE) < 30.0: continue
		if MapData.district(p) == MapData.D.PORTO or (absf(p.x) < 440.0 and p.y > 0.0): continue
		var y := MapData.height(p.x, p.y) - 0.08
		var r := rng.randf()
		if s < 34.0 and r < 0.5: palm(Vector3(p.x, y, p.y), 1.05)
		elif hw_near and Terra.road_at(p).x < 13.0: continue
		elif r < 0.78 and bw > 60.0: prop("umbrella", Vector3(p.x, y, p.y), rng.randf() * TAU)
		elif r > 0.93: prop("rock", Vector3(p.x, y, p.y), rng.randf() * TAU, rng.randf_range(0.5, 1.4))
