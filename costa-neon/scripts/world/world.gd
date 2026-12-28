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
var far: MeshInstance3D
var sky_mm: MultiMeshInstance3D
var sky_buf := PackedFloat32Array()
var sky_ix := {}                ## Vector2i -> [início, qtd]
var sky_hidden := {}
var sky_task := -1
var sky_done := false
var _scan := 0.0

signal chunk_ready(c: Chunk)
signal chunk_gone(k: Vector2i)

func _ready() -> void:
	_build_ocean()
	_build_far()
	sky_task = WorkerThreadPool.add_task(_gen_skyline, false, "skyline")

func radius() -> int: return G.opt.radius

func key_of(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / MapData.CH), roundi(p.z / MapData.CH))

func _process(dt: float) -> void:
	ocean.global_position = Vector3(snappedf(focus.x, 4.0), MapData.WATER_Y, snappedf(focus.z, 4.0))
	if sky_task >= 0 and WorkerThreadPool.is_task_completed(sky_task):
		WorkerThreadPool.wait_for_task_completion(sky_task)
		sky_task = -1
		_make_skyline()
	var k := key_of(focus)
	_scan -= dt
	if k != center or _scan <= 0.0:
		center = k
		_scan = 0.5
		_update_set()
	_pump()

func _want(k: Vector2i) -> bool:
	if absi(k.x) > MapData.HALF or absi(k.y) > MapData.HALF: return false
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

## no máximo uma etapa de montagem e uma remoção por frame
func _pump() -> void:
	if not building.is_empty():
		var c := building[0]
		if c.step():
			building.pop_front()
			_sky_hide(c.key, true)
			chunk_ready.emit(c)
			_update_set()
		return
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
			_sky_hide(k, false)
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
	return sky_done

## carrega tudo imediatamente ao redor de p (tela de carregamento / teleporte)
func force_load(p: Vector3) -> void:
	focus = p
	center = key_of(p)
	for x in range(-1, 2):
		for z in range(-1, 2):
			var k := center + Vector2i(x, z)
			if chunks.has(k) or absi(k.x) > MapData.HALF or absi(k.y) > MapData.HALF: continue
			if pending.has(k): continue
			var c := Chunk.new()
			c.setup(ChunkData.new(k.x, k.y).build())
			chunks[k] = c
			add_child(c)
			while not c.step(): pass
			_sky_hide(k, true)
			chunk_ready.emit(c)
	while not building.is_empty():
		if building[0].step():
			var c: Chunk = building.pop_front()
			_sky_hide(c.key, true)
			chunk_ready.emit(c)

# ---------------------------------------------------------------- skyline
func _gen_skyline() -> void:
	var n := 0
	for x in range(-8, 9):
		for z in range(-8, 9):
			var cd := ChunkData.new(x, z)
			cd.buildings_only = true
			cd.build()
			var q := cd.big.size() / 20
			if q == 0: continue
			sky_ix[Vector2i(x, z)] = [n, q]
			sky_buf.append_array(cd.big)
			n += q

func _make_skyline() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = Props.mesh.box
	mm.instance_count = sky_buf.size() / 20
	mm.buffer = sky_buf
	mm.custom_aabb = AABB(Vector3(-1100, -5, -1100), Vector3(2200, 180, 2200))
	sky_mm = MultiMeshInstance3D.new()
	sky_mm.multimesh = mm
	sky_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky_mm)
	sky_done = true
	for k: Vector2i in chunks:
		if not building.has(chunks[k]): _sky_hide(k, true)

func _sky_hide(k: Vector2i, hide_it: bool) -> void:
	if not sky_done or not sky_ix.has(k) or sky_hidden.get(k, false) == hide_it: return
	sky_hidden[k] = hide_it
	var r: Array = sky_ix[k]
	for i in range(r[0], r[0] + r[1]):
		if hide_it: sky_mm.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
		else:
			var b := i * 20
			sky_mm.multimesh.set_instance_transform(i, Transform3D(
				Vector3(sky_buf[b], sky_buf[b + 4], sky_buf[b + 8]), Vector3(sky_buf[b + 1], sky_buf[b + 5], sky_buf[b + 9]),
				Vector3(sky_buf[b + 2], sky_buf[b + 6], sky_buf[b + 10]), Vector3(sky_buf[b + 3], sky_buf[b + 7], sky_buf[b + 11])))

# ---------------------------------------------------------------- oceano e terreno distante
func _build_ocean() -> void:
	var b := MB.new()
	var rad: Array[float] = [0.5, 4, 8, 13, 19, 27, 37, 50, 68, 92, 125, 170, 240, 350, 550, 900, 1600, 2600]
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
	ocean.custom_aabb = AABB(Vector3(-2600, -3, -2600), Vector3(5200, 6, 5200))
	ocean.sorting_offset = -500.0
	add_child(ocean)

func _build_far() -> void:
	var b := MB.new()
	var n := 64
	var cell := 2700.0 / n
	for j in n + 1:
		for i in n + 1:
			var p := Vector2(-1350 + i * cell, -1350 + j * cell)
			b.vert(Vector3(p.x, MapData.height(p.x, p.y) - 0.6 - (2.0 if p.distance_to(MapData.HILL) < 330.0 else 0.0), p.y), MapData.normal(p.x, p.y))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			b.tri_i(a, a + 1, a + n + 2)
			b.tri_i(a, a + n + 2, a + n + 1)
	far = MeshInstance3D.new()
	far.mesh = b.commit(Mats.m.far)
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(far)

func _exit_tree() -> void:
	if sky_task >= 0: WorkerThreadPool.wait_for_task_completion(sky_task)
	for k: Vector2i in pending: WorkerThreadPool.wait_for_task_completion(pending[k])

## altura do chão jogável: relevo + calçadas; para spawns
static func ground_y(p: Vector3) -> float:
	return MapData.height(p.x, p.z)
