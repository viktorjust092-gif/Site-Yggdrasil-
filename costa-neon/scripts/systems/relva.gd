class_name Relva
extends MultiMeshInstance3D
## Capim em 3D em volta da câmera, em blocos de 20 m gerados em thread a partir do chão de cada chunk (Chunk.verde).
## Um desenho só; a altura de cada tufo encolhe com a distância até sumir na textura do chão.

const BL := 20.0
const R := 30.0
const CEL := 2.0
const POR := 6                  ## tufos por célula de 2 m

var blocos := {}                ## Vector2i -> PackedFloat32Array
var fila := {}                  ## Vector2i -> tarefa
var feitos: Array = []
var mutex := Mutex.new()
var _em := Vector3(1e9, 0, 0)
var _sujo := true
var tufos := 0

func _ready() -> void:
	process_priority = 891
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = Props.mesh.relva
	multimesh.custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 3e3, 2e5))
	material_override = Mats.m.relva
	Mats.m.relva.set_shader_parameter("alcance", R - 2.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	G.world.chunk_ready.connect(func(_c: Chunk) -> void: _sujo = true)
	G.world.chunk_gone.connect(_saiu)

static func quadra(b: Vector2i) -> Vector2i: return Vector2i(floori((b.x + 3) / 6.0), floori((b.y + 3) / 6.0))

func _saiu(k: Vector2i) -> void:
	for b: Vector2i in blocos.keys(): if quadra(b) == k: blocos.erase(b)
	_sujo = true

func _process(_dt: float) -> void:
	if G.cam == null: return
	var cp := G.cam.global_position
	visible = G.opt.detail and tufos > 0
	mutex.lock()
	var f := feitos
	feitos = []
	mutex.unlock()
	for q: Array in f:
		WorkerThreadPool.wait_for_task_completion(fila[q[0]])
		fila.erase(q[0])
		blocos[q[0]] = q[1]
		_sujo = true
	if not G.opt.detail or cp.y - MapData.height(cp.x, cp.z) > 55.0:
		if tufos > 0: tufos = 0
		_em = Vector3(1e9, 0, 0)
		return
	var andou := cp.distance_squared_to(_em)
	if andou < 9.0 and not _sujo: return
	_sujo = false
	_em = cp
	_juntar(cp)

func _juntar(cp: Vector3) -> void:
	var buf := PackedFloat32Array()
	var r := R + 4.0
	for x in range(floori((cp.x - r) / BL), floori((cp.x + r) / BL) + 1):
		for z in range(floori((cp.z - r) / BL), floori((cp.z + r) / BL) + 1):
			var dx := maxf(absf(cp.x - (x + 0.5) * BL) - BL * 0.5, 0.0)
			var dz := maxf(absf(cp.z - (z + 0.5) * BL) - BL * 0.5, 0.0)
			if dx * dx + dz * dz > r * r: continue
			var b := Vector2i(x, z)
			if blocos.has(b): buf.append_array(blocos[b])
			elif not fila.has(b):
				var c: Chunk = G.world.chunks.get(quadra(b))
				if c == null or c.stage < 2: continue
				if c.verde.is_empty(): blocos[b] = PackedFloat32Array()
				else: fila[b] = WorkerThreadPool.add_task(_tarefa.bind(b, c.verde), false, "relva")
	tufos = buf.size() / 16
	if blocos.size() > 90:
		for b: Vector2i in blocos.keys(): if Vector2(b.x * BL - cp.x, b.y * BL - cp.z).length() > 120.0: blocos.erase(b)
	if tufos == 0: return
	if multimesh.instance_count < tufos: multimesh.instance_count = maxi(1024, nearest_po2(tufos))
	buf.resize(multimesh.instance_count * 16)
	multimesh.buffer = buf
	multimesh.visible_instance_count = tufos

func _tarefa(b: Vector2i, v: Dictionary) -> void:
	var out := semear(b, v)
	mutex.lock()
	feitos.append([b, out])
	mutex.unlock()

## tufos de um bloco; v = {o, h, g, rects, cols, vias} montado por ChunkData._verde()
static func semear(b: Vector2i, v: Dictionary) -> PackedFloat32Array:
	var o := Vector2(b) * BL
	var q := Rect2(o, Vector2(BL, BL))
	var ch: Vector2 = v.o
	var h: PackedFloat32Array = v.h
	var gw: PackedFloat32Array = v.g
	# só o que toca este bloco
	var rects: Array[Rect2] = []
	var rg := PackedFloat32Array()
	var ry := PackedFloat32Array()
	var rs: PackedFloat32Array = v.rects
	for i in range(0, rs.size(), 6):
		var r := Rect2(rs[i], rs[i + 1], rs[i + 2] - rs[i], rs[i + 3] - rs[i + 1])
		if not r.intersects(q): continue
		rects.append(r)
		ry.append(rs[i + 4])
		rg.append(rs[i + 5])
	var cs: PackedFloat32Array = v.cols
	var cols := PackedFloat32Array()
	for i in range(0, cs.size(), 6):
		var e := cs[i + 2] + cs[i + 3] + 0.6
		if absf(cs[i] - o.x - BL * 0.5) < BL * 0.5 + e and absf(cs[i + 1] - o.y - BL * 0.5) < BL * 0.5 + e: cols.append_array(cs.slice(i, i + 6))
	var vs: PackedFloat32Array = v.vias
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(b)
	var out := PackedFloat32Array()
	var n := int(BL / CEL)
	for j in n:
		for i in n:
			for t in POR:
				var x := o.x + (i + rng.randf()) * CEL
				var z := o.y + (j + rng.randf()) * CEL
				var sd := rng.randf()
				var a := rng.randf() * TAU
				var g := 0.0
				var y := 0.0
				var bravo := 0.0
				if not h.is_empty():
					var fx := clampf((x - ch.x + 60.0) * 0.1, 0.0, 11.999)
					var fz := clampf((z - ch.y + 60.0) * 0.1, 0.0, 11.999)
					var ix := int(fx)
					var iz := int(fz)
					fx -= ix
					fz -= iz
					var k := iz * 13 + ix
					# mesmos triângulos da malha do chão
					if fx > fz:
						y = h[k] * (1.0 - fx) + h[k + 1] * (fx - fz) + h[k + 14] * fz
						g = gw[k] * (1.0 - fx) + gw[k + 1] * (fx - fz) + gw[k + 14] * fz
					else:
						y = h[k] * (1.0 - fz) + h[k + 13] * (fz - fx) + h[k + 14] * fx
						g = gw[k] * (1.0 - fz) + gw[k + 13] * (fz - fx) + gw[k + 14] * fx
					bravo = 1.0
				var p := Vector2(x, z)
				for r in rects.size():
					if rects[r].has_point(p):
						g = rg[r]
						y = ry[r]
						bravo = 0.0
				if g < 0.12 or sd > g * 1.4: continue
				var livre := true
				for c in range(0, cols.size(), 6):
					var dx := x - cols[c]
					var dz := z - cols[c + 1]
					if absf(dx * cols[c + 4] - dz * cols[c + 5]) < cols[c + 2] + 0.22 and absf(dx * cols[c + 5] + dz * cols[c + 4]) < cols[c + 3] + 0.22:
						livre = false
						break
				if not livre: continue
				for s in range(0, vs.size(), 4):
					if Geometry2D.get_closest_point_to_segment(p, Vector2(vs[s], vs[s + 1]), Vector2(vs[s + 2], vs[s + 3])).distance_squared_to(p) < 100.0:
						livre = false
						break
				if not livre: continue
				# altura: gramado aparado na cidade, capim em manchas no campo
				var m := sin(x * 0.13 + sin(z * 0.07) * 2.0) * sin(z * 0.11 + 1.3)
				var alto := lerpf(0.17 + 0.07 * sd, 0.34 + 0.30 * sd + 0.26 * maxf(m, 0.0), bravo)
				var larg := lerpf(0.75, 1.0 + 0.35 * fmod(sd * 7.0, 1.0), bravo)
				var flor := 1.0 if bravo > 0.5 and m < -0.42 and rng.randf() < 0.22 else 0.0
				var ca := cos(a) * larg
				var sa := sin(a) * larg
				out.append_array([ca, 0.0, sa, x, 0.0, alto, 0.0, y - 0.03, -sa, 0.0, ca, z, sd, flor, bravo, a])
	return out

## tudo em volta já plantado (testes e fotos)
func pronto() -> bool: return fila.is_empty() and not _sujo

func _exit_tree() -> void:
	for b: Vector2i in fila: WorkerThreadPool.wait_for_task_completion(fila[b])
	fila.clear()
