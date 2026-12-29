class_name World
extends Node3D
## Streaming de chunks (geração em WorkerThreadPool + montagem escalonada), horizonte e oceano.

var chunks := {}                ## Vector2i -> Chunk
var pending := {}               ## Vector2i -> task id
var done: Array = []            ## ChunkData prontos
var building: Array[Chunk] = []
var mutex := Mutex.new()
var center := Vector2i(999, 999)
var focus := Vector3.ZERO
var ocean: MeshInstance3D
var far: MeshInstance3D            ## grade de 30 m
var horizonte: Horizonte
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
	for k in Mats.MASCARA: Mats.m[k].set_shader_parameter("mask_tex", mask_tex)
	horizonte = Horizonte.new()
	add_child(horizonte)
	far = MeshInstance3D.new()
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far.set_instance_shader_parameter("fina", 1.0)
	add_child(far)
	_far_gen(Vector2.ZERO)
	_far_apply()

## visto do alto o detalhe da rua não aparece: menos chunks montados
func radius() -> int:
	var r: int = G.opt.radius
	return maxi(1, r - (2 if _alto > 420.0 else (1 if _alto > 210.0 else 0)))
var _alto := 0.0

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
	var y := focus.y - maxf(MapData.height(focus.x, focus.z), 0.0)
	if absf(y - _alto) > 25.0: _alto = y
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

## nenhuma thread pode continuar depois que a árvore é desmontada
func _exit_tree() -> void:
	for k: Vector2i in pending: WorkerThreadPool.wait_for_task_completion(pending[k])
	pending.clear()
	if far_task >= 0: WorkerThreadPool.wait_for_task_completion(far_task)
	far_task = -1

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
	var rad: Array[float] = [0.5, 4, 8, 13, 19, 27, 37, 50, 68, 92, 125, 170, 240, 350, 550, 900, 1600, 2800, 5200, 9000, 16000, 28000, 50000]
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
	ocean.custom_aabb = AABB(Vector3(-50000, -3, -50000), Vector3(100000, 6, 100000))
	ocean.sorting_offset = -500.0
	add_child(ocean)

## grade de 30 m em volta do jogador, em pedaços de uma quadra (o shader esconde os que já têm chunk);
## além dela valem os ladrilhos fixos de Horizonte
const PED := 10                 ## quadras para cada lado do centro

func _far_gen(c: Vector2) -> void:
	var ce := (c / 120.0).round()
	var n := (PED * 2 + 1) * 4
	var w := n + 3
	var o := ce * 120.0 - Vector2.ONE * (PED * 120.0 + 60.0)
	var hs := PackedFloat32Array()
	hs.resize(w * w)
	for j in w:
		for i in w: hs[j * w + i] = MapData.height(o.x + (i - 1) * 30.0, o.y + (j - 1) * 30.0)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var t := PackedInt32Array()
	for pz in PED * 2 + 1:
		for px in PED * 2 + 1:
			var base := v.size()
			var key := Vector2(posmod(int(ce.x) - PED + px, 32), posmod(int(ce.y) - PED + pz, 32))
			for j in 5:
				for i in 5:
					var k := (pz * 4 + j + 1) * w + px * 4 + i + 1
					# em vales e cristas a malha grossa passaria por cima da fina: rebaixa conforme a curvatura
					var av := (hs[k - 1] + hs[k + 1] + hs[k - w] + hs[k + w]) * 0.25
					v.append(Vector3(o.x + (px * 4 + i) * 30.0, hs[k] - 0.5 - minf(absf(av - hs[k]) * 0.9, 14.0), o.y + (pz * 4 + j) * 30.0))
					uv.append(key)
			for j in 4:
				for i in 4:
					var a := base + j * 5 + i
					if v[a].y < -14.0 and v[a + 1].y < -14.0 and v[a + 5].y < -14.0 and v[a + 6].y < -14.0: continue
					t.append_array([a, a + 1, a + 6, a, a + 6, a + 5])
			for e in 4: # saia na borda de fora
				if (e == 0 and pz > 0) or (e == 1 and pz < PED * 2) or (e == 2 and px > 0) or (e == 3 and px < PED * 2): continue
				for q in 4:
					var a := base + ((0 if e == 0 else 20) + q if e < 2 else q * 5 + (0 if e == 2 else 4))
					var b := a + (1 if e < 2 else 5)
					if v[a].y < -14.0 and v[b].y < -14.0: continue
					var i := v.size()
					v.append(v[a] - Vector3(0, 45, 0))
					v.append(v[b] - Vector3(0, 45, 0))
					uv.append(key)
					uv.append(key)
					if e == 0 or e == 3: t.append_array([a, i, i + 1, a, i + 1, b])
					else: t.append_array([a, i + 1, i, a, b, i + 1])
	far_out = [v, uv, t, ce * 120.0]
	far_at = c

func _far_apply() -> void:
	var m := ArrayMesh.new()
	if not far_out[2].is_empty():
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = far_out[0]
		arr[Mesh.ARRAY_TEX_UV] = far_out[1]
		arr[Mesh.ARRAY_INDEX] = far_out[2]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(0, Mats.m.far)
	far.mesh = m
	Mats.m.far.set_shader_parameter("perto", Vector3(far_out[3].x, far_out[3].y, PED * 120.0 + 60.0))
	far_out = []
