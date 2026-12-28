class_name World
extends Node3D
## Streaming de chunks (geração em WorkerThreadPool + montagem escalonada), skyline distante e oceano.

var chunks := {}                ## Vector2i -> Chunk
var pending := {}               ## Vector2i -> task id
var done: Array = []            ## ChunkData prontos
var building: Array[Chunk] = []
var mutex := Mutex.new()
var center := Vector2i(999, 999)
var focus := Vector3.ZERO
var ocean: MeshInstance3D
var far: Array[MeshInstance3D] = []
var far_task := -1
var far_out: Array = []
var far_at := Vector2(1e9, 1e9)
var far_want := Vector2.ZERO
var mask: Image                 ## chunks montados, 32x32 toroidal
var mask_tex: ImageTexture
var mask_dirty := false
var _scan := 0.0

signal chunk_ready(c: Chunk)
signal chunk_gone(k: Vector2i)

func _ready() -> void:
	_build_ocean()
	mask = Image.create(32, 32, false, Image.FORMAT_R8)
	mask_tex = ImageTexture.create_from_image(mask)
	Mats.m.far.set_shader_parameter("mask_tex", mask_tex)
	for k in 3:
		var mi := MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		far.append(mi)
	_far_gen(Vector2.ZERO)
	_far_apply()

func radius() -> int: return G.opt.radius

func key_of(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / MapData.CH), roundi(p.z / MapData.CH))

func _process(dt: float) -> void:
	ocean.global_position = Vector3(snappedf(focus.x, 4.0), MapData.WATER_Y, snappedf(focus.z, 4.0))
	if far_task >= 0:
		if WorkerThreadPool.is_task_completed(far_task):
			WorkerThreadPool.wait_for_task_completion(far_task)
			far_task = -1
			_far_apply()
	else:
		var f2 := Vector2(focus.x, focus.z)
		if f2.distance_to(far_at) > 150.0: far_task = WorkerThreadPool.add_task(_far_gen.bind(f2), false, "far")
	if mask_dirty:
		mask_dirty = false
		mask_tex.update(mask)
	var k := key_of(focus)
	_scan -= dt
	if k != center or _scan <= 0.0:
		center = k
		_scan = 0.5
		_update_set()
	_pump()

func _want(k: Vector2i) -> bool:
	if absi(k.x) > MapData.HX or absi(k.y) > MapData.HZ: return false
	var r := radius()
	var d := k - center
	return d.x * d.x + d.y * d.y <= r * r + r

func _update_set() -> void:
	var r := radius()
	var list: Array[Vector2i] = []
	for x in range(-r, r + 1):
		for z in range(-r, r + 1):
			var k := center + Vector2i(x, z)
			if _want(k) and not chunks.has(k) and not pending.has(k): list.append(k)
	list.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - center).length_squared() < (b - center).length_squared())
	for k in list:
		if pending.size() >= 3: break
		var cd := ChunkData.new(k.x, k.y)
		pending[k] = WorkerThreadPool.add_task(_gen.bind(cd), false, "chunk")

func _gen(cd: ChunkData) -> void:
	cd.build()
	mutex.lock()
	done.append(cd)
	mutex.unlock()

## monta por etapas até gastar a fatia de tempo do quadro; no máximo uma remoção por quadro
const FATIA := 1800 ## µs
func _pump() -> void:
	if not building.is_empty():
		var t0 := Time.get_ticks_usec()
		var c := building[0]
		while true:
			if c.step():
				building.pop_front()
				if c.has_ground: _mask(c.key, true)
				chunk_ready.emit(c)
				_update_set()
				return
			if Time.get_ticks_usec() - t0 > FATIA: return
	mutex.lock()
	var cd: ChunkData = done.pop_front() if not done.is_empty() else null
	mutex.unlock()
	if cd:
		var k := Vector2i(cd.cx, cd.cz)
		WorkerThreadPool.wait_for_task_completion(pending[k])
		pending.erase(k)
		if _want(k):
			var c := Chunk.new()
			c.setup(cd)
			chunks[k] = c
			add_child(c)
			building.append(c)
		else: _update_set()
		return
	for k: Vector2i in chunks:
		var d := k - center
		var r := radius() + 1
		if d.x * d.x + d.y * d.y > r * r + r:
			chunks[k].queue_free()
			chunks.erase(k)
			_mask(k, false)
			chunk_gone.emit(k)
			break

func is_loaded(p: Vector3) -> bool:
	var c: Chunk = chunks.get(key_of(p))
	return c != null and c.stage > 0

func all_loaded() -> bool:
	if not pending.is_empty() or not building.is_empty() or not done.is_empty(): return false
	var r := radius()
	for x in range(-r, r + 1):
		for z in range(-r, r + 1):
			var k := center + Vector2i(x, z)
			if _want(k) and not chunks.has(k): return false
	return true

## carrega tudo imediatamente ao redor de p (tela de carregamento / teleporte)
func force_load(p: Vector3) -> void:
	focus = p
	center = key_of(p)
	for x in range(-1, 2):
		for z in range(-1, 2):
			var k := center + Vector2i(x, z)
			if chunks.has(k) or absi(k.x) > MapData.HX or absi(k.y) > MapData.HZ: continue
			var c := Chunk.new()
			c.setup(_take(k) if pending.has(k) else ChunkData.new(k.x, k.y).build())
			chunks[k] = c
			add_child(c)
			while not c.step(): pass
			if c.has_ground: _mask(k, true)
			chunk_ready.emit(c)
	while not building.is_empty():
		if building[0].step():
			var c: Chunk = building.pop_front()
			if c.has_ground: _mask(c.key, true)
			chunk_ready.emit(c)

## espera a thread que já está gerando o chunk k e fica com o resultado
func _take(k: Vector2i) -> ChunkData:
	WorkerThreadPool.wait_for_task_completion(pending[k])
	pending.erase(k)
	var out: ChunkData = null
	mutex.lock()
	for i in done.size():
		if done[i].cx == k.x and done[i].cz == k.y:
			out = done[i]
			done.remove_at(i)
			break
	mutex.unlock()
	return out

func _mask(k: Vector2i, on: bool) -> void:
	mask.set_pixel(k.x & 31, k.y & 31, Color(1.0 if on else 0.0, 0, 0))
	mask_dirty = true

# ---------------------------------------------------------------- oceano e terreno distante
func _build_ocean() -> void:
	var b := MB.new()
	var rad: Array[float] = [0.5, 4, 8, 13, 19, 27, 37, 50, 68, 92, 125, 170, 240, 350, 550, 900, 1600, 2800, 5200, 9000, 15000]
	var k := 56
	for r in rad.size():
		for q in k:
			var a := TAU * q / k
			b.vert(Vector3(cos(a) * rad[r], 0, sin(a) * rad[r]), Vector3.UP)
	for r in rad.size() - 1:
		for q in k:
			var a := r * k + q
			var c := r * k + (q + 1) % k
			b.tri_i(a, c, c + k)
			b.tri_i(a, c + k, a + k)
	ocean = MeshInstance3D.new()
	ocean.mesh = b.commit(Mats.m.water)
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean.custom_aabb = AABB(Vector3(-15000, -3, -15000), Vector3(30000, 6, 30000))
	ocean.sorting_offset = -500.0
	add_child(ocean)

## três grades concêntricas (30, 180 e 600 m) presas a posições fixas do mundo, para o horizonte não tremer
const FAR := [[30.0, 40], [180.0, 20], [600.0, 20]]

func _far_gen(c: Vector2) -> void:
	var out := []
	var hole := Rect2()
	for l in FAR.size():
		var cell: float = FAR[l][0]
		var n: int = FAR[l][1]
		var nxt: float = FAR[mini(l + 1, 2)][0]
		var o := (c / nxt).round() * nxt - Vector2(n, n) * cell
		var b := MB.new()
		var w := n * 2 + 1
		var hs := PackedFloat32Array()
		var land := false
		for j in w:
			for i in w:
				var p := o + Vector2(i, j) * cell
				var h := MapData.height(p.x, p.y) if absf(p.x) < 21000.0 and absf(p.y) < 13400.0 else -30.0
				hs.append(h)
				if h > -20.0: land = true
		for j in w:
			for i in w:
				var p := o + Vector2(i, j) * cell
				var k := j * w + i
				var nn := Vector3(hs[j * w + maxi(i - 1, 0)] - hs[j * w + mini(i + 1, w - 1)], 2.0 * cell, hs[maxi(j - 1, 0) * w + i] - hs[mini(j + 1, w - 1) * w + i]).normalized()
				b.col = Color(1.0 if not MapData.in_cap(p) and Terra.town_at(p) >= 0 else 0.0, 0, 0)
				# em vales e cristas a malha grossa passaria por cima da fina: rebaixa conforme a curvatura
				var av := (hs[j * w + maxi(i - 1, 0)] + hs[j * w + mini(i + 1, w - 1)] + hs[maxi(j - 1, 0) * w + i] + hs[mini(j + 1, w - 1) * w + i]) * 0.25
				b.vert(Vector3(p.x, hs[k] - 0.5 - l * 2.0 - minf(absf(av - hs[k]) * 0.9, 14.0), p.y), nn)
		for j in w - 1:
			for i in w - 1:
				var r := Rect2(o + Vector2(i, j) * cell, Vector2(cell, cell))
				if l > 0 and hole.encloses(r): continue
				var a := j * w + i
				if hs[a] < -20.0 and hs[a + 1] < -20.0 and hs[a + w] < -20.0 and hs[a + w + 1] < -20.0: continue
				b.tri_i(a, a + 1, a + w + 1)
				b.tri_i(a, a + w + 1, a + w)
		if l < 2: # saia na borda externa contra frestas entre níveis
			var dp := 45.0 if l == 0 else 130.0
			for e in 4:
				for q in w - 1:
					var a := (0 if e == 0 else w - 1) * w + q if e < 2 else q * w + (0 if e == 2 else w - 1)
					var c2 := a + (1 if e < 2 else w)
					if hs[a] < -8.0 and hs[c2] < -8.0: continue
					var i := b.v.size()
					b.col = b.c[a]
					for v: int in [a, c2]: b.vert(b.v[v], b.n[v])
					for v: int in [c2, a]: b.vert(b.v[v] - Vector3(0, dp, 0), b.n[v])
					for v: int in [i, i + 1, i + 2, i, i + 2, i + 3]: b.ix.append(v)
					for v: int in [i, i + 2, i + 1, i, i + 3, i + 2]: b.ix.append(v)
		hole = Rect2(o, Vector2(n, n) * cell * 2.0).grow(-FAR[mini(l + 1, 2)][0])
		out.append(b if land and not b.ix.is_empty() else null)
	far_out = out
	far_at = c

func _far_apply() -> void:
	for l in 3:
		var b: MB = far_out[l]
		far[l].mesh = b.commit(Mats.m.far) if b else null
	far_out = []

func _exit_tree() -> void:
	if far_task >= 0: WorkerThreadPool.wait_for_task_completion(far_task)
	for k: Vector2i in pending: WorkerThreadPool.wait_for_task_completion(pending[k])

## altura do chão jogável: relevo + calçadas; para spawns
static func ground_y(p: Vector3) -> float:
	return MapData.height(p.x, p.z)
