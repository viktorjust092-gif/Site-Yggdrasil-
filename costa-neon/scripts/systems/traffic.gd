class_name Traffic
extends Node3D
## Tráfego em pool seguindo o grafo viário: mão direita, distância entre carros, semáforos e reação a batidas.

const LANE := 1.9
const POOL := 62

var pool: Array[Vehicle] = []
var free_list: Array[Vehicle] = []
var cars: Array[Vehicle] = []      ## em circulação (modo TRAFFIC ou batidos com motorista)
var loose: Array[Vehicle] = []     ## estacionados/abandonados/especiais
var rng := RandomNumberGenerator.new()
var _t := 0.0
var _tick := 0
var enabled := true
const BOAT_SPOTS := [Vector3(1118, -1.2, 60), Vector3(1118, -1.2, 86), Vector3(-430, -1.2, 1075), Vector3(1010, -1.2, -960), Vector3(-1075, -1.2, 60)]
const BOAT_KINDS := ["lancha", "jet", "pesca", "lancha", "jet"]

func _ready() -> void:
	rng.randomize()
	for i in POOL:
		var v := Vehicle.new()
		add_child(v)
		_park_node(v)
		pool.append(v)
		free_list.append(v)
	G.world.chunk_ready.connect(_on_chunk)

func max_cars() -> int: return (20 if G.ultra else 8) if G.police == null or G.police.stars < 2 else (9 if G.ultra else 5) # perseguição esvazia as ruas
func max_parked() -> int: return 13 if G.ultra else 5

func _park_node(v: Vehicle) -> void:
	v.set_mode(Vehicle.M.PARKED)
	v.process_mode = Node.PROCESS_MODE_DISABLED
	v.visible = false
	v.global_position = Vector3(0, -300 - randf() * 50, 0)

func take(kind: String, p: Vector3, yaw: float, color := Color.TRANSPARENT) -> Vehicle:
	if free_list.is_empty():
		# recicla o abandonado mais distante
		var far: Vehicle = null
		var fd := 60.0
		for v in loose:
			var d := v.global_position.distance_to(G.player.global_position)
			if d > fd and not v.mission_lock and not v.get_meta("owned", false):
				fd = d
				far = v
		if far == null: return null
		drop(far)
	var v: Vehicle = free_list.pop_back()
	v.process_mode = Node.PROCESS_MODE_INHERIT
	v.visible = true
	v.global_transform = Transform3D(Basis(Vector3.UP, yaw), p)
	v.setup(kind, color)
	if v.has_meta("stolen"): v.remove_meta("stolen")
	for m: String in ["turbo", "gid", "route", "want", "livre"]:
		if v.has_meta(m): v.remove_meta(m)
	v.set_meta("owned", false)
	v.reset_physics_interpolation()
	return v

func drop(v: Vehicle) -> void:
	if v == G.player.vehicle: return
	cars.erase(v)
	loose.erase(v)
	if G.police: G.police.units.erase(v)
	v.reset_state()
	_park_node(v)
	if not free_list.has(v): free_list.append(v)

func release(v: Vehicle) -> void:
	cars.erase(v)
	loose.erase(v)
	if G.police: G.police.units.erase(v)

func adopt(v: Vehicle) -> void:
	if not loose.has(v): loose.append(v)

func all() -> Array[Vehicle]:
	var a: Array[Vehicle] = []
	a.append_array(cars)
	a.append_array(loose)
	if G.police: a.append_array(G.police.units)
	if G.player.vehicle: a.append(G.player.vehicle)
	return a

func nearest(p: Vector3, r: float) -> Vehicle:
	var best: Vehicle = null
	var bd := r
	for v in all():
		if v.dead: continue
		var loc := v.global_transform.affine_inverse() * p
		var d := Vector2(maxf(absf(loc.x) - v.spec.w * 0.5, 0.0), maxf(absf(loc.z) - v.spec.l * 0.5, 0.0)).length()
		if absf(loc.y) > 3.5 or d >= bd: continue
		if v.linear_velocity.length() > 9.0: continue
		bd = d
		best = v
	return best if bd < r - 1.2 else null

func blast(p: Vector3, r: float, by_player: bool) -> void:
	for v in all():
		var d := v.global_position.distance_to(p)
		if d < r + 2.0 and d > 0.05 and not v.dead:
			if v.mode != Vehicle.M.DYN: v.set_mode(Vehicle.M.DYN)
			var k := 1.0 - d / (r + 2.0)
			v.apply_central_impulse(((v.global_position - p).normalized() + Vector3.UP * 0.7) * v.mass * 9.0 * k)
			v.damage(k * 130.0, false, by_player)

func clear_near(p: Vector3, r: float) -> void:
	for v: Vehicle in cars.duplicate() + loose.duplicate():
		if v.global_position.distance_to(p) < r and not v.mission_lock and not v.get_meta("owned", false): drop(v)

func hidden_spot(p: Vector3, min_vis := 125.0) -> bool:
	var cam: Camera3D = G.cam
	var d := cam.global_position.distance_to(p)
	return d > min_vis or not cam.is_position_in_frustum(p + Vector3.UP)

# ---------------------------------------------------------------- spawn
func _on_chunk(c: Chunk) -> void:
	if not enabled: return
	for q: Array in c.parked:
		if q.size() > 2:
			_spawn_parked(q)
			continue
		if rng.randf() > 0.4 or _parked_count() >= max_parked(): continue
		_spawn_parked(q)

func _parked_count() -> int:
	var n := 0
	for v in loose:
		if v.mode == Vehicle.M.PARKED: n += 1
	return n

func _spawn_parked(q: Array) -> void:
	for v in all():
		if v.global_position.distance_squared_to(q[0]) < 49.0: return
	if q.size() < 3 and not hidden_spot(q[0], 90.0): return
	var k: String = q[2] if q.size() > 2 else Catalog.traffic_pick(MapData.district(Vector2(q[0].x, q[0].z)))
	if q.size() < 3 and CarMesh.SPECS[k].has("big"): return
	var v := take(k, q[0], q[1])
	if v == null: return
	loose.append(v)
	if v.is_air and not v.is_cop: v.set_meta("livre", true) # avião de aeroclube: pode pegar sem virar caso de polícia

func _spawn_car() -> void:
	var pp: Vector3 = G.player.global_position
	var c := Vector2(pp.x, pp.z)
	for tries in 6:
		var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(70, 165 if G.ultra else 110)
		var a := MapData.nearest_node(p)
		if MapData.adj[a].is_empty(): continue
		var b := MapData.adj[a][rng.randi() % MapData.adj[a].size()]
		var e := MapData.edge_pts(a, b)
		var m := e[e.size() / 2]
		if e.size() == 2: m = e[0].lerp(e[1], rng.randf_range(0.3, 0.7))
		var d := m.distance_to(c)
		if d < 55.0 or d > 190.0: continue
		var p3 := Vector3(m.x, MapData.road_y(m), m.y)
		if not hidden_spot(p3) or not G.world.is_loaded(p3): continue
		var ok := true
		for v in all():
			if v.global_position.distance_squared_to(p3) < 260.0: ok = false; break
		if not ok: continue
		var k := Catalog.traffic_pick(MapData.district(m))
		if small_street(a, b) and CarMesh.SPECS[k].has("big"): continue
		var v := take(k, p3, 0.0)
		if v == null: return
		v.node_a = a
		v.node_b = b
		v.path = _lane(a, b)
		# avança até o ponto escolhido
		var i := 0
		var bi := 0
		var bd := 1e9
		while i < v.path.size():
			var dd := v.path[i].distance_squared_to(m)
			if dd < bd: bd = dd; bi = i
			i += 1
		if e.size() == 2:
			v.path[0] = v.path[0].lerp(v.path[1], 0.5)
			bi = 0
		v.path_i = mini(bi + 1, v.path.size() - 1)
		var s := v.path[bi]
		var f := (v.path[v.path_i] - s).normalized() if v.path_i != bi else Vector2.RIGHT
		v.global_transform = Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.y)), Vector3(s.x, p3.y + 0.02, s.y))
		v.npc_driver = true
		v.cruise = rng.randf_range(9.0, 14.5)
		v.t_speed = v.cruise * 0.7
		v.set_mode(Vehicle.M.TRAFFIC)
		if v.is_moto or v.spec.get("open", false): v.show_driver(true, rng)
		cars.append(v)
		return

static func small_street(a: int, b: int) -> bool: return MapData.kind[a] == MapData.K.CORNER or MapData.kind[b] == MapData.K.CORNER

## faixa da direita da aresta, sem o miolo dos cruzamentos
func _lane(a: int, b: int) -> PackedVector2Array:
	var e := MapData.edge_pts(a, b)
	var ta := MapData.trim(a, b)
	var tb := MapData.trim(b, a)
	var o := PackedVector2Array()
	var n := e.size()
	for i in n:
		var d := (e[mini(i + 1, n - 1)] - e[maxi(i - 1, 0)]).normalized()
		var r := Vector2(-d.y, d.x) * LANE
		var p := e[i]
		if i == 0: p += d * ta
		elif i == n - 1: p -= d * tb
		elif e[0].distance_to(p) < ta + 0.5 or e[n - 1].distance_to(p) < tb + 0.5: continue
		o.append(p + r)
	return o

func _extend(v: Vehicle) -> void:
	var opts: Array[int] = []
	for c in MapData.adj[v.node_b]:
		if c != v.node_a and not (v.spec.has("big") and MapData.kind[c] == MapData.K.CORNER): opts.append(c)
	var nx := v.node_a if opts.is_empty() else opts[rng.randi() % opts.size()]
	var ln := _lane(v.node_b, nx)
	var p0 := v.path[v.path.size() - 1]
	var p1 := ln[0]
	var d0 := (p0 - v.path[v.path.size() - 2]).normalized()
	var d1 := (ln[1] - ln[0]).normalized()
	var h := p0.distance_to(p1) * 0.42
	var np := PackedVector2Array([p0])
	for i in range(1, 6): np.append(p0.bezier_interpolate(p0 + d0 * h, p1 - d1 * h, p1, i / 6.0))
	np.append_array(ln)
	v.path = np
	v.path_i = 1
	v.node_a = v.node_b
	v.node_b = nx

## verdade se o semáforo do nó está fechado para a direção
func red(node: int, dir: Vector2) -> bool:
	if not MapData.tem_semaforo(node): return false
	return fmod(G.time / 24.0 + (0.5 if absf(dir.x) > absf(dir.y) else 0.0), 1.0) > 0.42

# ---------------------------------------------------------------- laço principal
func _physics_process(dt: float) -> void:
	if G.state == G.S.PAUSE: return
	_tick += 1
	_t -= dt
	if _t <= 0.0:
		_t = 0.35
		if enabled and cars.size() < max_cars(): _spawn_car()
		_cull()
	for i in range(cars.size() - 1, -1, -1):
		var v := cars[i]
		if v.mode == Vehicle.M.TRAFFIC: _follow(v, dt, (_tick + i) % 5 == 0)
		elif v.mode == Vehicle.M.DYN: _recover(v, dt)
		elif v.npc_driver: _bail(v)
		else:
			cars.remove_at(i)
			loose.append(v)
	_wake_near()

func _cull() -> void:
	var pp: Vector3 = G.player.global_position
	for v: Vehicle in cars.duplicate():
		var d := v.global_position.distance_to(pp)
		if d > 215.0 or (d > 140.0 and not G.ultra) or v.global_position.y < -20.0: drop(v)
	for v: Vehicle in loose.duplicate():
		if v.mission_lock: continue
		var own: bool = v.get_meta("owned", false)
		var d := v.global_position.distance_to(pp)
		if d > (700.0 if v.is_air else (400.0 if own or v.is_boat else 200.0)) or (v.dead and d > 70.0 and hidden_spot(v.global_position)): drop(v)
	G.places.berths()
	# barcos ancorados
	for i in BOAT_SPOTS.size():
		var b: Vector3 = BOAT_SPOTS[i]
		if b.distance_to(pp) > 260.0: continue
		var has := false
		for v in all():
			if v.is_boat and v.global_position.distance_to(b) < 30.0: has = true
		if not has and hidden_spot(b, 60.0):
			var v := take(BOAT_KINDS[i], b, PI * 0.5)
			if v:
				v.global_rotation.y = -PI * 0.5
				loose.append(v)

func _follow(v: Vehicle, dt: float, think: bool) -> void:
	var p := Vector2(v.global_position.x, v.global_position.z)
	var tgt := v.path[v.path_i]
	var to := tgt - p
	var d := to.length()
	while d < 1.6:
		v.path_i += 1
		if v.path_i >= v.path.size(): _extend(v)
		tgt = v.path[v.path_i]
		to = tgt - p
		d = to.length()
	var fw3 := -v.global_basis.z
	var fw := Vector2(fw3.x, fw3.z)
	if think:
		var want := v.cruise * (1.7 if v.panic > 0.0 else 1.0) * (1.75 if MapData.hw_edge.has(Vector2i(v.node_a, v.node_b)) else 1.0)
		var ang := absf(fw.angle_to(to))
		want *= lerpf(1.0, 0.38, clampf(ang / 0.7, 0.0, 1.0))
		if small_street(v.node_a, v.node_b): # rua de bairro: devagar, e quase para antes de entrar na principal
			want = minf(want, 7.5 if v.panic <= 0.0 else 13.0)
			if v.path_i == v.path.size() - 1 and d < 14.0 and MapData.kind[v.node_b] == MapData.K.MID and v.panic <= 0.0: want = minf(want, 1.6 + d * 0.35)
		# semáforo: a retenção é o fim da faixa
		if v.path_i == v.path.size() - 1 and v.panic <= 0.0:
			var rem: float = d - v.spec.l * 0.5
			if rem < 20.0 and red(v.node_b, fw): want = minf(want, maxf(rem - 0.8, 0.0) * 0.7)
		# obstáculos à frente
		var look: float = 6.0 + v.t_speed * 1.1 + v.spec.l * 0.5
		for o in all():
			if o == v: continue
			var od := Vector2(o.global_position.x, o.global_position.z) - p
			var al := od.dot(fw)
			if al > 0.0 and al < look + o.spec.l * 0.5 and absf(od.cross(fw)) < 1.9:
				want = minf(want, maxf(al - o.spec.l * 0.5 - v.spec.l * 0.5 - 1.8, 0.0) * 0.8)
		if not G.player.vehicle:
			var od := Vector2(G.player.global_position.x, G.player.global_position.z) - p
			if od.dot(fw) > 0.0 and od.dot(fw) < look and absf(od.cross(fw)) < 1.7: want = minf(want, maxf(od.dot(fw) - v.spec.l * 0.5 - 1.5, 0.0) * 0.8)
		if v.panic <= 0.0:
			for n: Node3D in G.pop.active:
				var od := Vector2(n.global_position.x, n.global_position.z) - p
				if od.length_squared() < look * look and od.dot(fw) > 0.0 and absf(od.cross(fw)) < 1.6 and not n.is_down():
					want = minf(want, maxf(od.dot(fw) - v.spec.l * 0.5 - 1.5, 0.0) * 0.8)
		v.set_meta("want", want)
		v.lights = G.sky.night > 0.2
		if want < 0.4 and v.t_speed < 0.4:
			v.stuck += 5.0 * dt
			if v.stuck > 7.0 and v.stuck < 7.1: Sfx.play("horn", v.global_position, -8.0, randf_range(0.9, 1.2))
		else: v.stuck = 0.0
	v.panic -= dt
	var want: float = v.get_meta("want", v.cruise)
	var ac := 5.0 if want > v.t_speed else 13.0
	v.brake = 1.0 if want < v.t_speed - 0.7 or v.t_speed < 0.3 else 0.0
	v.t_speed = move_toward(v.t_speed, want, dt * ac)
	var dir := to / d
	var ny := atan2(-dir.x, -dir.y)
	var cy := v.global_rotation.y
	var y := lerp_angle(cy, ny, minf(dt * (1.2 + v.t_speed * 0.42), 1.0))
	v.st = clampf(wrapf(ny - cy, -PI, PI) * 1.4, -0.5, 0.5)
	p += dir * v.t_speed * dt
	var rd := Terra.road_at(p)
	var bs := Basis(Vector3.UP, y)
	var gy := Terra.town_y(p) + 0.02
	if rd.x < 9.0: # rodovia: altura e inclinação do asfalto
		gy = rd.y + 0.02
		var a := Terra.seg_a[int(rd.w)]
		var b := Terra.seg_b[int(rd.w)]
		var f3 := -bs.z
		bs = bs * Basis(Vector3.RIGHT, atan(rd.z) * signf(f3.x * (b.x - a.x) + f3.z * (b.z - a.z)))
	v.global_transform = Transform3D(bs, Vector3(p.x, gy, p.y))
	# atropela o jogador a pé
	if v.t_speed > 4.0 and not G.player.vehicle and not G.player.dead:
		var loc := v.global_transform.affine_inverse() * (G.player.global_position as Vector3)
		if absf(loc.x) < v.spec.w * 0.5 + 0.3 and absf(loc.z) < v.spec.l * 0.5 + 0.35 and absf(loc.y) < 1.2:
			G.player.hurt(v.t_speed * 2.6, v.global_position)
			G.player.velocity = fw3 * v.t_speed * 1.2 + Vector3.UP * 4.0
			Sfx.play("punch", G.player.global_position)
			v.t_speed = 0.0

## carros cinemáticos viram dinâmicos pouco antes de uma batida
func _wake_near() -> void:
	var movers: Array[Vehicle] = []
	if G.player.vehicle: movers.append(G.player.vehicle)
	movers.append_array(G.police.units)
	for m in movers:
		var mv := m.linear_velocity
		if mv.length_squared() < 1.5 and absf(m.throttle) > 0.3: mv = -m.global_basis.z * signf(m.throttle) * 1.5 # empurrando parado
		if mv.length_squared() < 1.0: continue
		for list: Array in [cars, loose]:
			for v: Vehicle in list:
				if v.mode == Vehicle.M.DYN or v == m: continue
				var to := v.global_position - m.global_position
				var r: float = (m.spec.l + v.spec.l) * 0.5 + 0.8 + mv.length() * 0.05
				if to.length_squared() < r * r and mv.dot(to) > 0.0: v.set_mode(Vehicle.M.DYN)

func _recover(v: Vehicle, dt: float) -> void:
	v.throttle = 0.0
	v.steer = 0.0
	v.brake = 1.0
	if not v.npc_driver or v.dead: 
		if v.linear_velocity.length() < 0.6:
			cars.erase(v)
			loose.append(v)
		return
	if v.linear_velocity.length() < 0.8 and v.grounded >= 3:
		v.stuck += dt
		if v.stuck > 1.5:
			v.stuck = 0.0
			var p := Vector2(v.global_position.x, v.global_position.z)
			# volta para a faixa se estiver perto e inteiro, senão motorista abandona
			var q := Geometry2D.get_closest_point_to_segment(p, v.path[maxi(v.path_i - 1, 0)], v.path[v.path_i])
			if q.distance_to(p) < 5.0 and v.hp > 45.0 and v.global_basis.y.y > 0.9:
				v.panic = 6.0
				v.t_speed = 0.0
				v.set_mode(Vehicle.M.TRAFFIC)
			else: _bail(v)

func _bail(v: Vehicle) -> void:
	G.pop.eject_driver(v)
	v.npc_driver = false
	cars.erase(v)
	loose.append(v)
