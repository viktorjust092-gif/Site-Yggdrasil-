class_name Terra
## Arquipélago de 40 x 25,6 km: relevo, costa, biomas, cidades e rodovias pré-calculados por tools/bake_world.py.
## Imutável depois de init(), portanto seguro em threads.

const W := 1600
const H := 1024
const C := 25.0
const OX := -20000.0
const OZ := -12800.0
const AERO := Rect2(1150, 300, 200, 900)       ## Santos Dumont: aterro no mar em frente à praia da capital
const AERO_Y := 0.6
const AERO_Z := 360.0                          ## a ponte de acesso sai da avenida da orla nesta latitude
const BIO: Array[String] = ["Mar Aberto", "Praia", "Campos", "Mata Atlântida", "Serra", "Sertão Vermelho", "Lavouras", "Cidade", "Comunidade"]
enum B { MAR, AREIA, CAMPO, MATA, ROCHA, DESERTO, LAVOURA, URBANO, FAVELA }

static var raw := PackedByteArray()
static var towns: Array = []               ## {nome,i,j,r,st,y,pos,n}
static var tcell := {}                     ## Vector2i -> índice da cidade
static var trank := {}                     ## Vector2i -> 0 no centro da cidade, 1 na quadra mais afastada
static var airs: Array = []                ## pistas {nome, r: Rect2, y, t}; a 0 é o aeroporto internacional
static var exits := {}                     ## Vector4i(nó, direção) -> true
static var exit_list: Array = []
static var hw: Array = []                  ## {a,b,p:PackedVector3Array}
static var seg_a := PackedVector3Array()
static var seg_b := PackedVector3Array()
static var seg_hw := PackedInt32Array()
static var seg_i := PackedInt32Array()
static var seg_bridge := PackedByteArray()
static var near := {}                      ## chunk -> segmentos a menos de 62 m
static var own := {}                       ## chunk -> segmentos cujo meio está nele
static var jct := {}                       ## chunk -> entroncamentos [Vector3]
static var noise := FastNoiseLite.new()

static func init() -> void:
	raw = FileAccess.get_file_as_bytes("res://assets/world.bin").decompress(W * H * 4, FileAccess.COMPRESSION_GZIP)
	noise.seed = 5
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world.json"))
	towns = j.towns
	for q in towns.size():
		var t: Dictionary = towns[q]
		t.i = int(t.i); t.j = int(t.j); t.r = int(t.r); t.st = int(t.st); t.y = float(t.y)
		t.pos = Vector2(t.i, t.j) * 120.0
		var ce := Vector2i(t.i, t.j)
		var cs: Array[Vector2i] = []
		var c: Array = t.c
		for k in range(0, c.size(), 2): cs.append(Vector2i(int(c[k]), int(c[k + 1])))
		cs.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var u := (a - ce).length_squared()
			var v := (b - ce).length_squared()
			return u < v or (u == v and (a.x < b.x or (a.x == b.x and a.y < b.y))))
		t.n = cs.size()
		for k in cs.size():
			tcell[cs[k]] = q
			trank[cs[k]] = float(k) / cs.size()
		t.erase("c")
	for q: Array in j.airs: airs.append({nome = q[0], r = Rect2(q[1], q[2], q[3], q[4]), t = int(q[5]), y = float(q[6])})
	_santos(j)
	exit_list = j.exits
	for e: Dictionary in exit_list:
		if e.node: exits[Vector4i(int(e.node[0]), int(e.node[1]), int(e.node[2]), int(e.node[3]))] = true
	for q: Dictionary in j.hw:
		var pts := PackedVector3Array()
		for p: Array in q.p: pts.append(Vector3(p[0], p[1], p[2]))
		for k in pts.size() - 1:
			var a := pts[k]
			var b := pts[k + 1]
			var id := seg_a.size()
			seg_a.append(a)
			seg_b.append(b)
			seg_hw.append(hw.size())
			seg_i.append(k)
			var m := (a + b) * 0.5
			var c := Vector2i(roundi(m.x / 120.0), roundi(m.z / 120.0))
			if not own.has(c): own[c] = PackedInt32Array()
			own[c].append(id)
			for x in range(roundi((minf(a.x, b.x) - 62.0) / 120.0), roundi((maxf(a.x, b.x) + 62.0) / 120.0) + 1):
				for z in range(roundi((minf(a.z, b.z) - 62.0) / 120.0), roundi((maxf(a.z, b.z) + 62.0) / 120.0) + 1):
					var n := Vector2i(x, z)
					if not near.has(n): near[n] = PackedInt32Array()
					near[n].append(id)
		hw.append({a = int(q.a), b = int(q.b), p = pts})
	var cnt := {}
	for h: Dictionary in hw:
		for e: Array in [[h.a, h.p[0]], [h.b, h.p[h.p.size() - 1]]]:
			if not cnt.has(e[0]): cnt[e[0]] = [0, e[1]]
			cnt[e[0]][0] += 1
	for k: int in cnt:
		if cnt[k][0] < 2: continue
		var p: Vector3 = cnt[k][1]
		var c := Vector2i(roundi(p.x / 120.0), roundi(p.z / 120.0))
		if not jct.has(c): jct[c] = []
		jct[c].append(p)
	seg_bridge.resize(seg_a.size())
	for k in seg_a.size():
		var m := (seg_a[k] + seg_b[k]) * 0.5
		seg_bridge[k] = 1 if m.y - base_h(m.x, m.z) > 6.0 else 0

## aeroporto da capital e a ponte até ele; não passa por bake_world.py para não mexer no sorteio do resto do mapa
static func _santos(j: Dictionary) -> void:
	airs.append({nome = "Aeroporto Santos Dumont", r = AERO, t = -2, y = AERO_Y})
	var x0 := MapData.RING * pow(1.0 - pow(AERO_Z / MapData.RING, 4.0), 0.25)
	var p := []
	for k in 8: p.append([lerpf(x0, AERO.position.x + 2.0, k / 7.0), [0.05, 0.05, 0.5, 1.4, 2.2, 2.2, 1.4, AERO_Y + 0.06][k], AERO_Z])
	j.hw.append({a = 9001, b = 9002, p = p})
	j.exits.append({id = 9001, node = null, p = [x0, AERO_Z], air = 0})
	j.exits.append({id = 9002, node = null, p = [AERO.position.x + 2.0, AERO_Z], air = 1})

static func _s16(i: int) -> float: return raw.decode_s16(i * 2)

static func _ix(x: float, z: float) -> Vector2: return Vector2(clampf((x - OX) / C - 0.5, 0.0, W - 1.001), clampf((z - OZ) / C - 0.5, 0.0, H - 1.001))

## relevo sem as rodovias
static func base_h(x: float, z: float) -> float:
	var f := _ix(x, z)
	var i := int(f.x)
	var j := int(f.y)
	var u := f.x - i
	var v := f.y - j
	var k := j * W + i
	var h := lerpf(lerpf(_s16(k), _s16(k + 1), u), lerpf(_s16(k + W), _s16(k + W + 1), u), v) / 40.0
	if h > 0.5:
		var m := k + W * H * 3
		var nm := lerpf(lerpf(raw[m] >> 4, raw[m + 1] >> 4, u), lerpf(raw[m + W] >> 4, raw[m + W + 1] >> 4, u), v) / 15.0
		if nm > 0.0: h += noise.get_noise_2d(x, z) * (minf(h / 20.0, 1.0) * 5.0 + minf(h / 300.0, 1.0) * 16.0) * nm
	return h

static func height(x: float, z: float) -> float:
	var h := base_h(x, z)
	var r := road_at(Vector2(x, z))
	if r.x > 61.0: return h
	var tg := r.y - 0.14
	var df := h - tg
	var fill := smoothstep(-9.0, -5.0, df)      # vale fundo ou mar: ponte, sem aterro
	return lerpf(h, tg, fill * (1.0 - smoothstep(20.0, 20.0 + clampf(absf(df) * 2.0, 8.0, 41.0), r.x)))

## rodovia mais próxima: x distância (m), y altura do asfalto, z inclinação, w segmento
static func road_at(p: Vector2) -> Vector4:
	var l: Variant = near.get(Vector2i(roundi(p.x / 120.0), roundi(p.y / 120.0)))
	var o := Vector4(1e6, 0, 0, -1)
	if l == null: return o
	for k: int in l:
		var a := seg_a[k]
		var b := seg_b[k]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var t := clampf((p - Vector2(a.x, a.z)).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(Vector2(a.x, a.z) + ab * t)
		if d < o.x: o = Vector4(d, lerpf(a.y, b.y, t), (b.y - a.y) / ab.length(), k)
	return o

## metros além da linha d'água (negativo em terra), limitado a ±512
static func shore(x: float, z: float) -> float:
	var f := _ix(x, z)
	var i := int(f.x)
	var j := int(f.y)
	var u := f.x - i
	var v := f.y - j
	var k := W * H * 2 + j * W + i
	return (lerpf(lerpf(raw[k], raw[k + 1], u), lerpf(raw[k + W], raw[k + W + 1], u), v) - 128.0) * 4.0

static func biome(x: float, z: float) -> int:
	var i := clampi(int((x - OX) / C), 0, W - 1)
	var j := clampi(int((z - OZ) / C), 0, H - 1)
	return raw[W * H * 3 + j * W + i] & 15

static func town_at(p: Vector2) -> int:
	return tcell.get(Vector2i(roundi(p.x / 120.0), roundi(p.y / 120.0)), -1)

## altura do chão das cidades (0 fora delas)
static func town_y(p: Vector2) -> float:
	var q := town_at(p)
	return towns[q].y if q >= 0 else 0.0

## índice da pista ou aeroporto que contém p, ou -1
static func air_at(p: Vector2, m := 0.0) -> int:
	for q in airs.size():
		if airs[q].r.grow(m).has_point(p): return q
	return -1

static func nearest_town(p: Vector2) -> Dictionary:
	var best: Dictionary = towns[0]
	for t: Dictionary in towns:
		if t.pos.distance_squared_to(p) < best.pos.distance_squared_to(p): best = t
	return best

static func district(p: Vector2) -> MapData.D:
	var c := Vector2i(roundi(p.x / 120.0), roundi(p.y / 120.0))
	var q: int = tcell.get(c, -1)
	if q >= 0:
		var t: Dictionary = towns[q]
		var k: float = trank[c]
		if k > 0.02 and hash(c * 31 + Vector2i(7, 3)) % 15 == 0: return MapData.D.PARQUE
		if t.n >= 48 and k < (0.30 if t.st == MapData.D.CENTRO else 0.13): return MapData.D.CENTRO
		if t.st == MapData.D.ORLA and shore(p.x, p.y) > -430.0: return MapData.D.ORLA
		if t.st == MapData.D.PORTO and shore(p.x, p.y) > -480.0: return MapData.D.PORTO
		return MapData.D.JARDIM
	if air_at(p) >= 0: return MapData.D.AEROPORTO
	match biome(p.x, p.y):
		B.MAR: return MapData.D.MAR
		B.AREIA: return MapData.D.PRAIA if shore(p.x, p.y) < 4.0 else MapData.D.MAR
		B.MATA: return MapData.D.MATA
		B.ROCHA: return MapData.D.SERRA
		B.DESERTO: return MapData.D.SERTAO
		B.FAVELA: return MapData.D.MORRO
	return MapData.D.CAMPO

static func region(p: Vector2) -> String:
	if p.x < -11500.0: return "Ilha do Poente"
	if p.x > 8800.0: return "Ilha do Nascente"
	if p.y < -9800.0: return "Terra do Norte"
	if p.y > 6900.0: return "Terra do Sul"
	return "Ilha Grande"

static func place(p: Vector2) -> String:
	var q := town_at(p)
	if q >= 0: return towns[q].nome
	var ar := air_at(p)
	if ar >= 0: return airs[ar].nome
	var r := road_at(p)
	if r.x < 9.0: return ("Ponte" if seg_bridge[int(r.w)] else "Rodovia") + "  •  " + region(p)
	var b := biome(p.x, p.y)
	return BIO[b] + ("" if b == B.MAR else "  •  " + region(p))

static func shore_image() -> Image:
	return Image.create_from_data(W, H, false, Image.FORMAT_R8, raw.slice(W * H * 2, W * H * 3))
