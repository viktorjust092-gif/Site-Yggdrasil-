extends SceneTree
## Pré-calcula tudo que se vê além dos chunks: relevo a cada 50 m, cor e normal do chão, quarteirões, casas,
## prédios e luzes de todas as cidades. Rodar depois de bake_world.py ou de mudar Casas/ChunkData/Wild:
##   godot --headless --script res://tools/bake_far.gd
## Saída: assets/far.bin, lido por scripts/world/horizonte.gd

const TW := 1000                 ## texturas de chão: 40 m por texel
const TH := 640
const AW := 801                  ## alturas: 50 m por ponto
const AH := 513
const CW := 333                  ## células de 120 m
const CD := 213
const ALTO := 14.0               ## daqui para cima o volume aparece a qualquer distância

var linhas_chao: Array = []
var linhas_rel: Array = []
var linhas_alt: Array = []
var cel := PackedByteArray()
var saida: Array = []

func _init() -> void:
	var t0 := Time.get_ticks_msec()
	MapData.init()
	print("mapa ", Time.get_ticks_msec() - t0, " ms")
	linhas_chao.resize(TH)
	linhas_rel.resize(TH)
	linhas_alt.resize(AH)
	saida.resize(CW * CD)
	cel.resize(CW * CD * 4)
	_par(_alturas, AH)
	print("alturas ", Time.get_ticks_msec() - t0, " ms")
	_par(_chao, TH)
	print("chão ", Time.get_ticks_msec() - t0, " ms")
	_par(_celula, CW * CD)
	print("construções ", Time.get_ticks_msec() - t0, " ms")
	var d := {}
	d.alt = _junta(linhas_alt)
	d.chao = _junta(linhas_chao)
	d.rel = _junta(linhas_rel)
	for k in CW * CD:
		var c: Dictionary = saida[k]
		for q in 4: cel[k * 4 + q] = c.cel[q]
	d.cel = cel
	_ladrilhos(d, "b", 5)
	_ladrilhos(d, "a", 5)
	_ladrilhos(d, "c", 20)
	_ladrilhos(d, "t", 60)
	_ladrilhos(d, "l", 40)
	var raw := var_to_bytes(d)
	var f := FileAccess.open("res://assets/far.bin", FileAccess.WRITE)
	f.store_64(raw.size())
	f.store_buffer(raw.compress(FileAccess.COMPRESSION_ZSTD))
	f.close()
	for k: String in d: print("   %-4s %8d bytes" % [k, d[k].size() * (4 if d[k] is PackedFloat32Array or d[k] is PackedInt32Array else 1)])
	print("casas %d  árvores %d  quarteirões %d  torres %d  luzes %d" % [d.b.size() / 16, d.a.size() / 8, d.c.size() / 16, d.t.size() / 16, d.l.size() / 16])
	print("far.bin %.2f MB (%.1f MB aberto) em %d ms" % [FileAccess.get_file_as_bytes("res://assets/far.bin").size() / 1048576.0, raw.size() / 1048576.0, Time.get_ticks_msec() - t0])
	quit()

func _par(f: Callable, n: int) -> void:
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(f, n, -1, true))

func _junta(l: Array) -> PackedByteArray:
	var o := PackedByteArray()
	for p: PackedByteArray in l: o.append_array(p)
	return o

## agrupa os registros por ladrilho de n x n células; índice: [tx, tz, primeiro, quantidade]
func _ladrilhos(d: Dictionary, k: String, n: int) -> void:
	var g := {}
	for i in CW * CD:
		if saida[i][k].is_empty(): continue
		var t := Vector2i(floori(float(i % CW - 166) / n), floori(float(i / CW - 106) / n))
		if not g.has(t): g[t] = []
		g[t].append(i)
	var ks := g.keys()
	ks.sort()
	var ix := PackedInt32Array()
	var bytes := k in ["b", "a"]
	var ob := PackedByteArray()
	var of := PackedFloat32Array()
	var tam := 16 if k != "a" else 8
	for t: Vector2i in ks:
		var ini := (ob.size() if bytes else of.size()) / tam
		for i: int in g[t]:
			if bytes: ob.append_array(_compacta(k, saida[i][k], t, n))
			else: of.append_array(saida[i][k])
		ix.append_array([t.x, t.y, ini, (ob.size() if bytes else of.size()) / tam - ini])
	d[k + "i"] = ix
	if bytes: d[k] = ob
	else: d[k] = of

## b: x,z s16 (1/16 m do centro do ladrilho) y s16 (1/32 m) sx sz sy rh yaw modo, parede e telhado rgb565
func _compacta(k: String, l: Array, t: Vector2i, n: int) -> PackedByteArray:
	var o := (Vector2(t) * n + Vector2.ONE * (n - 1) * 0.5) * 120.0
	var out := PackedByteArray()
	for r: Array in l:
		var i := out.size()
		out.resize(i + (16 if k == "b" else 8))
		out.encode_s16(i, clampi(roundi((r[0] - o.x) * 16.0), -32768, 32767))
		out.encode_s16(i + 2, clampi(roundi((r[2] - o.y) * 16.0), -32768, 32767))
		out.encode_s16(i + 4, clampi(roundi(r[1] * 32.0), -32768, 32767))
		if k == "a":
			out[i + 6] = clampi(roundi(r[3] * 100.0), 1, 255)
			out[i + 7] = r[4]
			continue
		out[i + 6] = clampi(roundi(r[3] * 4.0), 1, 255)
		out[i + 7] = clampi(roundi(r[5] * 4.0), 1, 255)
		out[i + 8] = clampi(roundi(r[4] * 2.0), 1, 255)
		out[i + 9] = clampi(roundi(r[7] * 8.0), 0, 255)
		out[i + 10] = posmod(roundi(r[6] / TAU * 256.0), 256)
		out[i + 11] = r[8]
		out.encode_u16(i + 12, _565(r[9]))
		out.encode_u16(i + 14, _565(r[10]))
	return out

static func _565(c: Color) -> int: return (clampi(roundi(c.r * 31.0), 0, 31) << 11) | (clampi(roundi(c.g * 63.0), 0, 63) << 5) | clampi(roundi(c.b * 31.0), 0, 31)
static func _rgb(c: Color) -> float: return float((clampi(roundi(c.r * 255.0), 0, 255) << 16) | (clampi(roundi(c.g * 255.0), 0, 255) << 8) | clampi(roundi(c.b * 255.0), 0, 255))

# ---------------------------------------------------------------- relevo
func _alturas(j: int) -> void:
	var o := PackedByteArray()
	o.resize(AW * 2)
	var z := Terra.OZ + j * 50.0
	for i in AW:
		var x := Terra.OX + i * 50.0
		var h := MapData.height(x, z)
		var r := Terra.road_at(Vector2(x, z))
		if r.x < 48.0: h = minf(h, r.y - 0.9)      # a rodovia vista de longe nunca some dentro do barranco
		o.encode_s16(i * 2, clampi(roundi(h * 32.0), -32768, 32767))
	linhas_alt[j] = o

func _chao(j: int) -> void:
	var a := PackedByteArray()
	var b := PackedByteArray()
	a.resize(TW * 4)
	b.resize(TW * 4)
	var z := Terra.OZ + (j + 0.5) * 40.0
	for i in TW:
		var x := Terra.OX + (i + 0.5) * 40.0
		var p := Vector2(x, z)
		var h := MapData.height(x, z)
		var n := Vector3(0, 1, 0)
		if h > -8.0: n = Vector3(MapData.height(x - 20.0, z) - MapData.height(x + 20.0, z), 40.0, MapData.height(x, z - 20.0) - MapData.height(x, z + 20.0)).normalized()
		var s := Color(0, 0, 0, 0)          # areia, mata, terra, lavoura
		var des := 0.0
		for q: Vector2 in [Vector2(-10, -10), Vector2(10, -10), Vector2(-10, 10), Vector2(10, 10)]:
			var e := p + q
			var fa := MapData.fora_aero(e)
			if fa < 12.0: # plataforma do aeroporto no mar: grama, com pedras na borda
				s += (Color(0, 0, 0, 0) if fa < 1.0 else Color(0.1, 0, 0.9, 0)) * 0.25
				continue
			if MapData.in_cap(e) and MapData.ring_s(e) < 260.0:
				var t := MapData.ring_s(e)
				var k := smoothstep(11.0, 22.0, t)
				if e.distance_to(MapData.HILL) < MapData.HILL_R + 40.0: s += Color(0, 0.35, smoothstep(0.96, 0.90, n.y) * 0.7, 0) * 0.25
				else: s += Color(k, 0, 0, 0) * 0.25
				continue
			var w := Wild._color(e, n, h)
			var bio := Terra.biome(e.x, e.y)
			s += Color(w.r, 1.0 if bio == Terra.B.MATA and w.a < 0.8 else 0.0, w.a, 1.0 if bio == Terra.B.LAVOURA else 0.0) * 0.25
			if bio == Terra.B.DESERTO: des += 0.25
		a[i * 4] = roundi(clampf(s.r, 0, 1) * 255.0)
		a[i * 4 + 1] = roundi(clampf(s.g, 0, 1) * 255.0)
		a[i * 4 + 2] = roundi(clampf(s.b, 0, 1) * 255.0)
		a[i * 4 + 3] = roundi(clampf(s.a, 0, 1) * 255.0)
		b[i * 4] = roundi((n.x * 0.5 + 0.5) * 255.0)
		b[i * 4 + 1] = roundi((n.z * 0.5 + 0.5) * 255.0)
		b[i * 4 + 2] = roundi(des * 255.0)
		b[i * 4 + 3] = roundi(clampf((h + 8.0) / 32.0, 0.0, 1.0) * 255.0)   # altura junto ao mar, para a faixa molhada
	linhas_chao[j] = a
	linhas_rel[j] = b

# ---------------------------------------------------------------- construções de uma célula
func _celula(id: int) -> void:
	var cx := id % CW - 166
	var cz := id / CW - 106
	var o := Vector2(cx, cz) * 120.0
	var out := {b = [], a = [], c = PackedFloat32Array(), t = PackedFloat32Array(), l = PackedFloat32Array(), cel = PackedByteArray([0, 0, 0, 0])}
	saida[id] = out
	if not MapData.in_cap(o) and Terra.shore(o.x, o.y) > 230.0 and not Terra.own.has(Vector2i(cx, cz)): return
	var node := MapData.node_ok(cx, cz)
	var fav := not MapData.in_cap(o) and Terra.biome(o.x, o.y) == Terra.B.FAVELA
	var tipo := 0
	if node or (MapData.in_cap(o) and MapData.ring_s(o) < 6.0 and o.distance_to(MapData.HILL) > MapData.HILL_R):
		tipo = {MapData.D.CENTRO: 2, MapData.D.ORLA: 3, MapData.D.PORTO: 4, MapData.D.PARQUE: 5}.get(MapData.district(o + Vector2(20, 20)), 1)
	elif fav: tipo = 6
	elif Terra.air_at(o) >= 0: tipo = 7
	var bits := 0
	if node:
		var ds: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
		for k in 4:
			if MapData.arm(cx, cz, ds[k]) > 0: bits |= 1 << k
			if MapData.sec(Vector2i(cx, cz), ds[k]): bits |= 16 << k
	var c := ChunkData.new(cx, cz)
	c.buildings_only = true
	c.build()
	var vs := _casa_com_telhado(c.lod)
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2i(cx * 97, cz * 61))
	# perto: cada volume; torres também entram na lista que nunca some
	var filas := {}
	var fav_g := {}
	var area := 0.0
	var alt := 0.0
	for v: Array in vs:
		var a: float = v[3] * v[5]
		area += a
		alt += a * v[4]
		if a > 14.0: out.b.append(v)
		if v[4] >= ALTO and v[11] < 0.0: out.t.append_array(_inst(v, r.randf()))
		elif v[11] >= 0.0:
			if a < 24.0: continue
			if not filas.has(v[11]): filas[v[11]] = []
			filas[v[11]].append(v)
		elif fav or (MapData.in_cap(o) and o.distance_to(MapData.HILL) < MapData.HILL_R + 60.0 and a < 90.0):
			var g := Vector2i(floori((v[0] - o.x + 60.0) / 30.0), floori((v[2] - o.y + 60.0) / 30.0))
			if not fav_g.has(g): fav_g[g] = []
			fav_g[g].append(v)
		elif a > 60.0: out.c.append_array(_inst(v, r.randf()))
	for f: float in filas: _fileira(filas[f], out, r)
	for g: Vector2i in fav_g: _comunidade(fav_g[g], out, r)
	# árvores de quintal e de calçada (só cidades; a mata é plantada pela placa de vídeo)
	if node:
		for k: String in ["tree", "palm"]:
			var buf: PackedFloat32Array = c.props.get(k, PackedFloat32Array())
			for i in range(0, buf.size(), 16): out.a.append([buf[i + 3], buf[i + 7], buf[i + 11], buf[i + 5], (0 if k == "tree" else 1) | (roundi(buf[i + 13] * 8.0) << 4)])
		_rua(cx, cz, o, out, r)
	_luzes(c, o, tipo, bits, fav_g, out, r)
	out.cel[0] = tipo
	out.cel[1] = bits
	out.cel[2] = clampi(roundi(alt / maxf(area, 1.0) * 2.0), 0, 255)
	out.cel[3] = {1: 120, 2: 255, 3: 215, 4: 150, 5: 60, 6: 170, 7: 120}.get(tipo, 0)

## [x, y, z, sx, sy, sz, yaw, altura do telhado, modo, parede, telhado, fila]
func _casa_com_telhado(l: PackedFloat32Array) -> Array:
	var out := []
	for i in range(0, l.size(), 12):
		var m := int(l[i + 10])
		var col := Color(l[i + 7], l[i + 8], l[i + 9])
		if m < 10:
			var laje := Color("8d8882").lerp(col, 0.15)
			if m == 4: laje = col * 0.9
			out.append([l[i], l[i + 1], l[i + 2], l[i + 3], l[i + 4], l[i + 5], l[i + 6], 0.0, m, col, laje, l[i + 11]])
			continue
		for k in range(out.size() - 1, maxi(out.size() - 7, -1), -1):
			var v: Array = out[k]
			if absf(v[0] - l[i]) > 0.6 or absf(v[2] - l[i + 2]) > 0.6 or absf(v[1] + v[4] - l[i + 1]) > 0.7: continue
			var da: float = absf(wrapf(l[i + 6] - v[6], -PI * 0.5, PI * 0.5))
			if da > 0.7: # cumeeira cruzada em relação à caixa: gira o volume junto
				var s: float = v[3]
				v[3] = v[5]
				v[5] = s
			v[6] = l[i + 6]
			v[7] = l[i + 4]
			v[10] = col
			break
	return out

func _inst(v: Array, sd: float) -> PackedFloat32Array:
	var b := Basis(Vector3.UP, v[6]).scaled_local(Vector3(v[3], v[4], v[5]))
	return PackedFloat32Array([b.x.x, b.y.x, b.z.x, v[0], b.x.y, b.y.y, b.z.y, v[1], b.x.z, b.y.z, b.z.z, v[2], _rgb(v[9]), _rgb(v[10]), float(v[8]) + clampf(v[7] / 40.0, 0.0, 0.98), sd])

## uma fileira inteira de casas vira um bloco comprido; o shader separa as casas pela cor
func _fileira(l: Array, out: Dictionary, r: RandomNumberGenerator) -> void:
	var lo := Vector2(1e9, 1e9)
	var hi := -lo
	var sa := 0.0
	var ce := Vector2.ZERO
	var top := 0.0
	var tel := 0.0
	var rh := 0.0
	var cp := Color(0, 0, 0)
	var ct := Color(0, 0, 0)
	var y := 1e9
	for v: Array in l:
		var a: float = v[3] * v[5]
		var gira := absf(sin(v[6])) > 0.7
		var hx: float = (v[5] if gira else v[3]) * 0.5
		var hz: float = (v[3] if gira else v[5]) * 0.5
		lo = lo.min(Vector2(v[0] - hx, v[2] - hz))
		hi = hi.max(Vector2(v[0] + hx, v[2] + hz))
		sa += a
		ce += Vector2(v[0], v[2]) * a
		top += (v[1] + v[4]) * a
		y = minf(y, v[1])
		cp += v[9] * a
		if v[7] > 0.0:
			tel += a
			rh += v[7] * a
			ct += v[10] * a
	ce /= sa
	top /= sa
	var s := hi - lo
	var liso: float = 0.0
	if tel > 0.0:
		ct = ct * (1.0 / tel)
		rh /= tel
		liso = 1.0 - tel / sa
	else: ct = Color("8d8882")
	var comprido_x := s.x >= s.y
	var comp := maxf(s.x, s.y)
	var fundo := minf(minf(s.x, s.y), 11.0)
	var c := Vector2((lo.x + hi.x) * 0.5, ce.y) if comprido_x else Vector2(ce.x, (lo.y + hi.y) * 0.5)
	out.c.append_array(_inst([c.x, y, c.y, comp, maxf(top - y, 2.6), fundo, 0.0 if comprido_x else PI * 0.5, rh * (1.0 - liso * 0.7), 8, cp * (1.0 / sa), ct, 0.0], r.randf()))

## 30 x 30 m de barracos: um degrau da encosta
func _comunidade(l: Array, out: Dictionary, r: RandomNumberGenerator) -> void:
	var ce := Vector2.ZERO
	var lo := Vector2(1e9, 1e9)
	var hi := -lo
	var y := 1e9
	var top := 0.0
	var cp := Color(0, 0, 0)
	for v: Array in l:
		y = minf(y, v[1])
		top += v[1] + v[4]
		cp += v[9]
		lo = lo.min(Vector2(v[0], v[2]))
		hi = hi.max(Vector2(v[0], v[2]))
	var n := float(l.size())
	ce = (lo + hi) * 0.5
	out.c.append_array(_inst([ce.x, y - 1.0, ce.y, minf(hi.x - lo.x + 6.0, 29.0), top / n - y + 1.0, minf(hi.y - lo.y + 6.0, 29.0), 0.0, 0.0, 9, cp * (1.0 / n), Color("8f867c"), 0.0], r.randf()))

## árvores de calçada das ruas principais, no mesmo ritmo de ChunkData._arm_props
func _rua(cx: int, cz: int, o: Vector2, out: Dictionary, r: RandomNumberGenerator) -> void:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if MapData.arm(cx, cz, d) != 1: continue
		var dist := MapData.district(o + Vector2(d) * 30.0)
		if dist == MapData.D.PORTO: continue
		for sg: float in [-1.0, 1.0]:
			for al: float in [22.5, 52.5]:
				if r.randf() < (0.0 if dist == MapData.D.ORLA else 0.45): continue
				var p := o + Vector2(d) * al + Vector2(-d.y, d.x) * sg * 9.0
				out.a.append([p.x, Terra.town_y(o) + 0.1, p.y, 1.0 if dist == MapData.D.ORLA else 0.75, 1 if dist in [MapData.D.ORLA, MapData.D.CENTRO] else 0])

const AMBAR := Color(1.0, 0.62, 0.28)
func _luz(out: Dictionary, p: Vector3, c: Color, f: float, sd: float) -> void:
	out.l.append_array([f, 0.0, 0.0, p.x, 0.0, f, 0.0, p.y, 0.0, 0.0, f, p.z, c.r, c.g, c.b, sd])

func _luzes(c: ChunkData, o: Vector2, tipo: int, bits: int, fav_g: Dictionary, out: Dictionary, r: RandomNumberGenerator) -> void:
	var y := c.yo
	if bits & 15:
		var ds: Array[Vector2] = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
		for k in 4:
			if not (bits >> k) & 1: continue
			var l := Vector2(-ds[k].y, ds[k].x)
			for q in (2 if tipo in [2, 3] else 1):
				var p := o + ds[k] * (30.0 if q == 0 else 52.0) + l * (6.0 if q == 0 else -6.0)
				_luz(out, Vector3(p.x, y + 7.3, p.y), AMBAR.lerp(Color(1, 0.85, 0.6), r.randf() * 0.5), 1.0, r.randf())
		if tipo in [2, 3]:
			for q in 3:
				var nc: Color = ChunkData.NEON[r.randi() % 5]
				var p := o + Vector2(r.randf_range(-45, 45), r.randf_range(-45, 45))
				_luz(out, Vector3(p.x, y + r.randf_range(6.0, 26.0), p.y), nc, 0.9, r.randf())
	for g: Vector2i in fav_g:
		var v: Array = fav_g[g][0]
		_luz(out, Vector3(v[0], v[1] + v[4] + 1.0, v[2]), AMBAR.lerp(Color(0.9, 0.95, 1.0), r.randf()), 0.75, r.randf())
	if tipo == 0 and not out.b.is_empty(): # casa isolada: uma janela acesa
		var v: Array = out.b[0]
		_luz(out, Vector3(v[0], v[1] + v[4] * 0.6, v[2]), AMBAR, 0.6, r.randf())
	var key := Vector2i(roundi(o.x / 120.0), roundi(o.y / 120.0))
	for id: int in Terra.own.get(key, PackedInt32Array()):
		if Terra.seg_i[id] % 3 != 1: continue
		var a := Terra.seg_a[id]
		_luz(out, Vector3(a.x, a.y + 8.0, a.z), AMBAR, 1.0, r.randf())
	if tipo == 7:
		var g: Dictionary = c.glows
		var b: PackedFloat32Array = g.get("halo", PackedFloat32Array())
		for i in range(0, b.size(), 32): _luz(out, Vector3(b[i + 3], b[i + 7], b[i + 11]), Color(b[i + 12], b[i + 13], b[i + 14]), 0.8, r.randf())
