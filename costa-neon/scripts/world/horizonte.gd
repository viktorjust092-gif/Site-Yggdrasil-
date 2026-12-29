class_name Horizonte
extends Node3D
## Tudo que se vê além dos chunks, do fim da rua ao outro lado do arquipélago, lido de assets/far.bin (tools/bake_far.gd).
## Relevo fixo com LOD de malha; casas uma a uma até "raio"; quarteirões em bloco até 9 km; torres, rodovias e luzes sem limite.
## Nada disso é recalculado durante o jogo: só os ladrilhos de casas em volta da câmera entram e saem.

const AW := 801                 ## alturas a cada 50 m
const AH := 513
const LAD := 64                 ## células por ladrilho de relevo (3,2 km)
const BLOCO := 9000.0           ## alcance dos quarteirões (m)
const SAIA := 40.0
const COPA_MARGEM := 14.0       ## o cartão da árvore passa dos limites da malha unitária

var d := {}
var alt := PackedByteArray()
var raio := 1300.0              ## até aqui as casas são desenhadas uma a uma
var rb := 0.0                   ## quanto do raio já está carregado
var luzes: Array[MultiMeshInstance3D] = []
var quart: Array[MultiMeshInstance3D] = []
var torres: Array[MultiMeshInstance3D] = []
var relevo: Array[MeshInstance3D] = []
var ix := {}                    ## Vector2i -> [primeira casa, casas, primeira árvore, árvores]
var casas := {}                 ## Vector2i -> nós já montados
var fila := {}                  ## Vector2i -> tarefa em andamento
var feitos: Array = []
var mutex := Mutex.new()
var _t := 0.0
var _arr: Array = []
var _shown := false

func _ready() -> void:
	name = "Horizonte"
	var raw := FileAccess.get_file_as_bytes("res://assets/far.bin")
	d = bytes_to_var(raw.slice(8).decompress(raw.decode_u64(0), FileAccess.COMPRESSION_ZSTD))
	alt = d.alt
	var ch := _tex(1000, 640, d.chao, true)
	var rl := _tex(1000, 640, d.rel, true)
	var ce := _tex(333, 213, d.cel, false)
	for k: String in ["chao_tex", "rel_tex", "cel_tex"]: Mats.m.far.set_shader_parameter(k, {chao_tex = ch, rel_tex = rl, cel_tex = ce}[k])
	_arr.resize(13 * 8)
	var g := WorkerThreadPool.add_group_task(_ladrilho, 13 * 8, -1, true, "relevo")
	var gr := WorkerThreadPool.add_task(_rodovias, true, "rodovias")
	for i in range(0, d.bi.size(), 4): ix[Vector2i(d.bi[i], d.bi[i + 1])] = [d.bi[i + 2], d.bi[i + 3], 0, 0]
	for i in range(0, d.ai.size(), 4):
		var k := Vector2i(d.ai[i], d.ai[i + 1])
		if not ix.has(k): ix[k] = [0, 0, 0, 0]
		ix[k][2] = d.ai[i + 2]
		ix[k][3] = d.ai[i + 3]
	quart = _lista("c", Props.mesh.casa, Mats.m.city_far, BLOCO)
	torres = _lista("t", Props.mesh.casa, Mats.m.city_far, 0.0)
	luzes = _lista("l", Props.mesh.ponto, Mats.m.luzes, 0.0)
	WorkerThreadPool.wait_for_group_task_completion(g)
	for a: Array in _arr:
		if a.is_empty(): continue
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a[0], [], a[1])
		m.surface_set_material(0, Mats.m.far)
		relevo.append(_no(m))
	_arr.clear()
	WorkerThreadPool.wait_for_task_completion(gr)
	for b: MB in _fitas:
		var mi := _no(b.commit(Mats.m.far_road))
		mi.visibility_range_end = 9500.0
	_fitas.clear()
	for k: String in ["c", "t", "l", "chao", "rel", "cel", "ci", "ti", "li", "bi", "ai"]: d.erase(k)
	G.quality_changed.connect(apply_quality)
	apply_quality()

func apply_quality() -> void:
	_alt = -1
	for m in torres: m.visibility_range_end = G.alcance() if G.opt.vista < 2 else 0.0
	for m in luzes: m.visibility_range_end = G.alcance() if G.opt.vista < 2 else 0.0

## conforme a altura da câmera: no chão os quarteirões de perto tapam o resto; no ar vale o alcance todo
var _alt := -1
func _alcance(y: float) -> void:
	var a := clampi(int(y / 25.0), 0, 8)
	if a == _alt: return
	_alt = a
	var k := a / 8.0
	raio = lerpf(850.0, 1300.0, minf(k * 2.0, 1.0)) if G.ultra else lerpf(500.0, 700.0, k)
	for q in quart: q.visibility_range_end = minf(lerpf(5200.0, BLOCO, k) if G.ultra else lerpf(3400.0, 5500.0, k), G.alcance() * 0.6)

func _tex(w: int, h: int, b: PackedByteArray, mip: bool) -> ImageTexture:
	var i := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, b)
	if mip: i.generate_mipmaps()
	return ImageTexture.create_from_image(i)

func _no(m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mi)
	return mi

func _mm(mesh: Mesh, mat: Material, buf: PackedFloat32Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = buf.size() / 16
	mm.buffer = buf
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mi)
	return mi

func _lista(k: String, mesh: Mesh, mat: Material, fim: float) -> Array[MultiMeshInstance3D]:
	var out: Array[MultiMeshInstance3D] = []
	var t: PackedInt32Array = d[k + "i"]
	var buf: PackedFloat32Array = d[k]
	for i in range(0, t.size(), 4):
		var mi := _mm(mesh, mat, buf.slice(t[i + 2] * 16, (t[i + 2] + t[i + 3]) * 16))
		if fim > 0.0: mi.visibility_range_end = fim
		out.append(mi)
	return out

# ---------------------------------------------------------------- relevo
func _h(i: int, j: int) -> float: return alt.decode_s16((j * AW + i) * 2) / 32.0

## um ladrilho de 3,2 km com três níveis de malha e saia contra frestas; roda em thread
func _ladrilho(id: int) -> void:
	var i0 := (id % 13) * LAD
	var j0 := (id / 13) * LAD
	var nx := mini(LAD, AW - 1 - i0)
	var nz := mini(LAD, AH - 1 - j0)
	var w := nx + 1
	var v := PackedVector3Array()
	v.resize(w * (nz + 1))
	var hs := PackedFloat32Array()
	hs.resize(v.size())
	var top := -1e9
	for j in nz + 1:
		for i in w:
			var h := _h(i0 + i, j0 + j)
			top = maxf(top, h)
			hs[j * w + i] = h
			v[j * w + i] = Vector3(Terra.OX + (i0 + i) * 50.0, h - 1.4, Terra.OZ + (j0 + j) * 50.0)
	_arr[id] = []
	if top < -9.0: return
	# saia: cópia rebaixada da borda
	var borda: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for i in w:
		borda[0].append(i)
		borda[1].append(nz * w + i)
	for j in nz + 1:
		borda[2].append(j * w)
		borda[3].append(j * w + nx)
	var baixo: Array[int] = []
	for e in 4:
		baixo.append(v.size())
		for q in borda[e]: v.append(v[q] - Vector3(0, SAIA, 0))
	var lods := {}
	var base := PackedInt32Array()
	for l in 3:
		var s := 1 << l
		var t := PackedInt32Array()
		for j in range(0, nz, s):
			for i in range(0, nx, s):
				var a := j * w + i
				var b := a + s
				var c := a + s * w + s
				var e := a + s * w
				if hs[a] < -9.0 and hs[b] < -9.0 and hs[c] < -9.0 and hs[e] < -9.0: continue
				t.append_array([a, b, c, a, c, e])
		for e in 4:
			var n := borda[e].size() - 1
			var inv := e == 0 or e == 3      # mantém a face para fora em todas as bordas
			for q in range(0, n, s):
				var a := borda[e][q]
				var b := borda[e][q + s]
				if hs[a] < -9.0 and hs[b] < -9.0: continue
				var c := baixo[e] + q
				var f := c + s
				if inv: t.append_array([a, c, f, a, f, b])
				else: t.append_array([a, f, c, a, b, f])
		if l == 0: base = t
		elif not t.is_empty(): lods[[0.0, 9.0, 26.0][l]] = t
	if base.is_empty(): return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = base
	_arr[id] = [arr, lods]

# ---------------------------------------------------------------- rodovias e pistas
var _fitas: Array[MB] = []

## quadra dona de um ponto, no endereço da máscara de chunks montados
static func _dona(p: Vector3) -> Vector2: return Vector2(posmod(roundi(p.x / 120.0), 32), posmod(roundi(p.z / 120.0), 32))

## fita contínua por rodovia, com vigas e pilares nas pontes; roda em thread. UV2 = quadra que desenha o trecho de perto
func _rodovias() -> void:
	for q in Terra.hw.size():
		var p: PackedVector3Array = Terra.hw[q].p
		var b := MB.new()
		var k := 0
		while k < p.size() - 1:
			var e := mini(k + 1, p.size() - 1)
			b.u2 = _dona((p[k] + p[k + 1]) * 0.5)
			for t in range(k + 2, mini(k + 5, p.size())): # emenda trechos retos da mesma quadra
				if _dona((p[t - 1] + p[t]) * 0.5) != b.u2: break
				var reto := true
				for m in range(k + 1, t):
					if Geometry3D.get_closest_point_to_segment(p[m], p[k], p[t]).distance_to(p[m]) > 0.45: reto = false
				if not reto: break
				e = t
			var ta := Wild._tan(p, k)
			var tb := Wild._tan(p, e)
			var la := Vector3(-ta.y, 0, ta.x) * 8.6
			var lb := Vector3(-tb.y, 0, tb.x) * 8.6
			b.col = Color(0, 0, 0)
			var i := b.vert(p[k] - la, Vector3.UP, Vector2(-1, k * 24.0))
			b.vert(p[k] + la, Vector3.UP, Vector2(1, k * 24.0))
			b.vert(p[e] + lb, Vector3.UP, Vector2(1, e * 24.0))
			b.vert(p[e] - lb, Vector3.UP, Vector2(-1, e * 24.0))
			b.tri_i(i, i + 1, i + 2)
			b.tri_i(i, i + 2, i + 3)
			for m in range(k, e):
				var a := p[m]
				var c := p[m + 1]
				var mid := (a + c) * 0.5
				var bed := Terra.base_h(mid.x, mid.z)
				if mid.y - bed < 6.0: continue
				b.col = Color(0.5, 0, 0)
				var tm := Wild._tan(p, m)
				var l := Vector3(-tm.y, 0, tm.x) * 8.7
				for s: float in [-1.0, 1.0]:
					b.quad(a + l * s + Vector3(0, 0.9, 0), c + l * s + Vector3(0, 0.9, 0), c + l * s - Vector3(0, 1.7, 0), a + l * s - Vector3(0, 1.7, 0), l * s)
				if m % 2 == 0:
					var pe := Terra.base_h(a.x, a.z) - 1.0
					b.xf = Transform3D(Basis(Vector3.UP, atan2(-l.z, l.x)), Vector3(a.x, 0, a.z))
					b.box(Vector3(0, (a.y + pe) * 0.5 - 0.8, 0), Vector3(12.0, a.y - pe - 1.6, 2.0))
					b.xf = Transform3D.IDENTITY
				if m % 14 == 7:
					b.col = Color(0.75, 0, 0)
					b.xf = Transform3D(Basis(Vector3.UP, atan2(-l.z, l.x)), Vector3(a.x, 0, a.z))
					for s: float in [-1.0, 1.0]: b.box(Vector3(s * 10.4, (a.y + 42.0 + bed) * 0.5, 0), Vector3(2.2, a.y + 42.0 - bed, 2.6))
					for y: float in [12.0, 38.0]: b.box(Vector3(0, a.y + y, 0), Vector3(20.8, 1.8, 1.6))
					b.xf = Transform3D.IDENTITY
			k = e
		_fitas.append(b)
	var b := MB.new()
	b.col = Color(1, 0, 0)
	for q in Terra.airs.size():
		var o: Vector2 = Terra.airs[q].r.position
		var y: float = Terra.airs[q].y
		var rs: Array = [Rect2(-4250, 455, 1900, 50), Rect2(-3750, 150, 1470, 180), Rect2(-4234, 328, 28, 128), Rect2(-3314, 328, 28, 128), Rect2(-2424, 328, 28, 128)] if q == 0 else [Rect2(o.x + 40, o.y + 252, 1120, 36), Rect2(o.x, o.y + 55, 1200, 10), Rect2(o.x + 420, o.y + 65, 360, 125), Rect2(o.x + 440, o.y + 190, 22, 62), Rect2(o.x + 738, o.y + 190, 22, 62)]
		for k in rs.size():
			var r: Rect2 = rs[k]
			b.col = Color(1.0 if k == 0 else 0.25, 0, 0)
			for x in range(roundi(r.position.x / 120.0), roundi(r.end.x / 120.0) + 1): # um pedaço por quadra, como em Wild._tarmac
				for z in range(roundi(r.position.y / 120.0), roundi(r.end.y / 120.0) + 1):
					var c := r.intersection(Rect2(x * 120.0 - 60.0, z * 120.0 - 60.0, 120, 120))
					if c.size.x < 0.5 or c.size.y < 0.5: continue
					b.u2 = _dona(Vector3(x * 120.0, 0, z * 120.0))
					var i := b.v.size()
					for v: Vector2 in [c.position, Vector2(c.end.x, c.position.y), c.end, Vector2(c.position.x, c.end.y)]:
						b.vert(Vector3(v.x, y + 0.1, v.y), Vector3.UP, Vector2((v.y - r.position.y) / r.size.y * 2.0 - 1.0, v.x - r.position.x))
					b.tri_i(i, i + 1, i + 2)
					b.tri_i(i, i + 2, i + 3)
	_fitas.append(b)

# ---------------------------------------------------------------- casas em volta da câmera
func _process(dt: float) -> void:
	if G.cam == null: return
	var p := G.cam.global_position
	RenderingServer.global_shader_parameter_set("g_cam", p)
	if G.player: RenderingServer.global_shader_parameter_set("g_pe", G.player.global_position)
	_t -= dt
	if _t <= 0.0:
		_t = 0.2
		var acesa: bool = G.sky.night > 0.06
		if acesa != _shown or luzes.is_empty():
			_shown = acesa
			for l in luzes: l.visible = acesa
		_alcance(p.y)
		_planeja(p)
	_monta()

static func _dist(k: Vector2i, p: Vector3) -> float:
	var c := (Vector2(k) * 5.0 + Vector2(2, 2)) * 120.0
	return Vector2(maxf(absf(p.x - c.x) - 300.0, 0.0), maxf(absf(p.z - c.y) - 300.0, 0.0)).length()

## ladrilho com casas gravadas ou com terra onde plantar mato
func _existe(k: Vector2i) -> bool:
	if ix.has(k): return true
	if _vazio.has(k): return false
	for x in 5:
		for z in 5:
			var c := Vector2i(k.x * 5 + x, k.y * 5 + z)
			if absi(c.x) <= MapData.HX and absi(c.y) <= MapData.HZ and Terra.shore(c.x * 120.0, c.y * 120.0) < 60.0:
				ix[k] = [0, 0, 0, 0]
				return true
	_vazio[k] = true
	return false
var _vazio := {}

var _plano := Vector3(1e9, 0, 0)
func _planeja(p: Vector3) -> void:
	_plano = p
	var r := sqrt(maxf(raio * raio - maxf(p.y, 0.0) * p.y, 0.0))
	var perto := raio
	var pede: Array = []
	if r > 0.0:
		var a := Vector2i(floori((p.x - r - 160.0 + 60.0) / 600.0), floori((p.z - r - 160.0 + 60.0) / 600.0))
		var b := Vector2i(floori((p.x + r + 160.0 + 60.0) / 600.0), floori((p.z + r + 160.0 + 60.0) / 600.0))
		for x in range(a.x, b.x + 1):
			for z in range(a.y, b.y + 1):
				var k := Vector2i(x, z)
				if casas.has(k) or not _existe(k): continue
				var e := _dist(k, p)
				if e > r + 160.0: continue
				perto = minf(perto, Vector2(e, maxf(p.y - 60.0, 0.0)).length())
				if not fila.has(k): pede.append([e, k])
	pede.sort_custom(func(q: Array, s: Array) -> bool: return q[0] < s[0])
	for q: Array in pede:
		if fila.size() >= 4: break
		fila[q[1]] = WorkerThreadPool.add_task(_gera.bind(q[1]), false, "casas")
	# as casas só somem dos blocos quando já existem uma a uma
	var alvo := minf(perto, raio)
	var novo := alvo if alvo < rb else minf(alvo, rb + 260.0)
	if absf(novo - rb) > 1.0:
		rb = novo
		for m: String in ["city", "city_far", "arvore"]: Mats.m[m].set_shader_parameter("r_b", rb)
	for k: Vector2i in casas:
		if _dist(k, p) > raio + 500.0:
			for n: Node in casas[k]: n.queue_free()
			casas.erase(k)
			break

static func _cor(v: int) -> float: # rgb565 -> 24 bits em um float
	return float(((v >> 11) * 255 / 31) << 16 | (((v >> 5) & 63) * 255 / 63) << 8 | ((v & 31) * 255 / 31))

func _gera(k: Vector2i) -> void:
	var e: Array = ix[k]
	var o := (Vector2(k) * 5.0 + Vector2(2, 2)) * 120.0
	var b: PackedByteArray = d.b
	var c := PackedFloat32Array()
	c.resize(e[1] * 16)
	for q: int in e[1]:
		var i: int = (e[0] + q) * 16
		var w := q * 16
		var a := b[i + 10] * TAU / 256.0
		var cs := cos(a)
		var sn := sin(a)
		var sx := b[i + 6] * 0.25
		var sz := b[i + 7] * 0.25
		c[w] = cs * sx
		c[w + 2] = sn * sz
		c[w + 3] = o.x + b.decode_s16(i) * 0.0625
		c[w + 5] = b[i + 8] * 0.5
		c[w + 7] = b.decode_s16(i + 4) * 0.03125
		c[w + 8] = -sn * sx
		c[w + 10] = cs * sz
		c[w + 11] = o.y + b.decode_s16(i + 2) * 0.0625
		c[w + 12] = _cor(b.decode_u16(i + 12))
		c[w + 13] = _cor(b.decode_u16(i + 14))
		c[w + 14] = b[i + 11] + minf(b[i + 9] / 320.0, 0.98)
		c[w + 15] = fmod(q * 0.6180339, 1.0)
	b = d.a
	var t := PackedFloat32Array()
	t.resize(e[3] * 16)
	for q: int in e[3]:
		var i: int = (e[2] + q) * 8
		var w := q * 16
		var s := b[i + 6] * 0.01
		t[w] = s
		t[w + 3] = o.x + b.decode_s16(i) * 0.0625
		t[w + 5] = s
		t[w + 7] = b.decode_s16(i + 4) * 0.03125
		t[w + 10] = s
		t[w + 11] = o.y + b.decode_s16(i + 2) * 0.0625
		t[w + 12] = b[i + 7] & 15
		t[w + 13] = fmod(q * 0.6180339, 1.0)
		t[w + 14] = (b[i + 7] >> 4) / 8.0
	for x in 5:
		for z in 5: t.append_array(_mato(k.x * 5 + x, k.y * 5 + z))
	mutex.lock()
	feitos.append([k, c, t])
	mutex.unlock()

## árvores do mato de uma quadra, no mesmo sorteio do chunk completo
static func _mato(x: int, z: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if absi(x) > MapData.HX or absi(z) > MapData.HZ or MapData.node_ok(x, z): return out
	var c := ChunkData.new(x, z)
	if MapData.in_cap(c.o) or Terra.shore(c.o.x, c.o.y) > 230.0 or Terra.biome(c.o.x, c.o.y) == Terra.B.FAVELA: return out
	c.buildings_only = true
	Wild._flora(c, Terra.air_at(c.o, 60.0) >= 0)
	for k: String in c.props: out.append_array(cartoes(c.props[k], Flora.LONGE.find(k)))
	return out

## instâncias de planta (12 xf + 4 custom) -> cartões para far_tree.gdshader
static func cartoes(b: PackedFloat32Array, especie: int) -> PackedFloat32Array:
	var t := PackedFloat32Array()
	t.resize(b.size())
	for i in range(0, b.size(), 16):
		var s := b[i + 5]
		t[i] = s
		t[i + 3] = b[i + 3]
		t[i + 5] = s
		t[i + 7] = b[i + 7]
		t[i + 10] = s
		t[i + 11] = b[i + 11]
		t[i + 12] = especie
		t[i + 13] = b[i + 12]
		t[i + 14] = b[i + 13]
	return t

## um ladrilho pronto por quadro
func _monta() -> void:
	mutex.lock()
	var f: Array = feitos.pop_front() if not feitos.is_empty() else []
	mutex.unlock()
	if f.is_empty(): return
	WorkerThreadPool.wait_for_task_completion(fila[f[0]])
	fila.erase(f[0])
	var ns := []
	if not f[1].is_empty(): ns.append(_mm(Props.mesh.casa, Mats.m.city, f[1]))
	if not f[2].is_empty():
		ns.append(_mm(Props.mesh.ponto, Mats.m.arvore, f[2]))
		ns[-1].extra_cull_margin = COPA_MARGEM
	casas[f[0]] = ns

## tudo que cabe no raio já está na tela
func pronto() -> bool: return fila.is_empty() and rb >= raio - 1.0 and G.cam != null and _plano.distance_to(G.cam.global_position) < 40.0

func _exit_tree() -> void:
	for k: Vector2i in fila: WorkerThreadPool.wait_for_task_completion(fila[k])
	fila.clear()
