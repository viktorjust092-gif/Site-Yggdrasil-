class_name Population
extends Node3D
## Pool de pessoas com ciclo de vida por distância e IA em rodízio (poucos think() por frame).

const POOL := 40

var free_list: Array[Npc] = []
var active: Array[Npc] = []
var rng := RandomNumberGenerator.new()
var enabled := true
var pick: Pickups
var _t := 0.0
var _ri := 0
var _tick := 0

signal died(n: Npc, by_player: bool)

func _ready() -> void:
	rng.randomize()
	pick = Pickups.new()
	add_child(pick)
	for i in POOL:
		var n := Npc.new()
		add_child(n)
		_sleep(n)
		free_list.append(n)

func max_civ() -> int: return 32 if G.ultra else 11

func _sleep(n: Npc) -> void:
	n.process_mode = Node.PROCESS_MODE_DISABLED
	n.visible = false
	n.global_position = Vector3(randf() * 40, -400, randf() * 40)

func take(r: Npc.R, p: Vector3) -> Npc:
	if free_list.is_empty():
		var far: Npc = null
		var fd := 0.0
		for n in active:
			if n.mission or n.role != Npc.R.CIV: continue
			var d := n.global_position.distance_to(G.player.global_position)
			if d > fd: fd = d; far = n
		if far == null: return null
		drop(far)
	var n: Npc = free_list.pop_back()
	n.process_mode = Node.PROCESS_MODE_INHERIT
	n.visible = true
	n.spawn(r, p, rng)
	active.append(n)
	return n

func drop(n: Npc) -> void:
	active.erase(n)
	_sleep(n)
	if not free_list.has(n): free_list.append(n)

func count(r: Npc.R) -> int:
	var c := 0
	for n in active:
		if n.role == r and not n.is_down(): c += 1
	return c

func _spawn_civ() -> void:
	var pp: Vector3 = G.player.global_position
	var c := Vector2(pp.x, pp.z)
	var vmax := 95.0 if G.ultra else 60.0
	for tries in 5:
		var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(26, vmax)
		if MapData.district(p) == MapData.D.PRAIA and MapData.ring_s(p) > 22.0 and MapData.shore_d(p) < -8.0 and G.sky.night < 0.6:
			var b3 := Vector3(p.x, MapData.height(p.x, p.y), p.y)
			if not G.traffic.hidden_spot(b3, 70.0): continue
			var n := take(Npc.R.CIV, b3)
			if n:
				n.beach = true
				n.home = b3
				n.vis.dress(0 if rng.randf() < 0.5 else 2, 0, 1, rng.randf_range(-0.2, 0.8), Color.from_hsv(rng.randf(), 0.7, 0.9), HumanBody.SKINS[2])
				n.path = PackedVector2Array()
				n.path_i = 0
			return
		var a := MapData.nearest_node(p)
		var ad := MapData.adj[a]
		if ad.is_empty(): continue
		var b := ad[rng.randi() % ad.size()]
		if MapData.hw_edge.has(Vector2i(a, b)): continue
		var e := MapData.edge_pts(a, b)
		var i := rng.randi() % (e.size() - 1)
		var q := e[i].lerp(e[i + 1], rng.randf_range(0.15, 0.85))
		var d := q.distance_to(c)
		if d < 22.0 or d > vmax + 15.0 or not G.world.is_loaded(Vector3(q.x, 0, q.y)): continue
		var s := 1.0 if rng.randf() < 0.5 else -1.0
		var dv := (e[i + 1] - e[i]).normalized()
		q += Vector2(-dv.y, dv.x) * s * 9.3
		var p3 := Vector3(q.x, 0.1, q.y)
		if not G.traffic.hidden_spot(p3, 70.0): continue
		var n := take(Npc.R.CIV, p3)
		if n:
			n.set_walk(a, b, s)
			n.path_i = clampi(i + 1, 1, n.path.size() - 1)
			var f := n.path[n.path_i] - q
			n.rotation.y = atan2(-f.x, -f.y)
		return

func _physics_process(dt: float) -> void:
	if G.state == G.S.PAUSE: return
	_tick += 1
	_t -= dt
	if _t <= 0.0:
		_t = 0.2
		var night_f := 0.6 if G.sky.night > 0.8 and G.sky.hour < 5.0 else 1.0
		if enabled and count(Npc.R.CIV) < int(max_civ() * night_f): _spawn_civ()
		_cull()
	# rodízio: no máximo 3 think por tick
	for k in mini(3, active.size()):
		_ri = (_ri + 1) % active.size()
		active[_ri].think(dt * active.size() / 3.0)
	var pp: Vector3 = G.player.global_position
	var pv: Vehicle = G.player.vehicle
	var fast := pv != null and pv.linear_velocity.length() > 4.5
	for i in range(active.size() - 1, -1, -1):
		var n := active[i]
		# LOD de movimento: longe atualiza a cada 2 ou 4 ticks
		var d := n.global_position.distance_squared_to(pp)
		var every := 1 if d < 900.0 else (2 if d < 3600.0 else 4)
		n.acc += dt
		if (_tick + i) % every == 0:
			n.step(n.acc)
			n.acc = 0.0
		if fast and d < 80.0 and not n.is_down():
			var loc := pv.global_transform.affine_inverse() * n.global_position
			if absf(loc.x) < pv.spec.w * 0.5 + 0.3 and absf(loc.z) < pv.spec.l * 0.5 + 0.4 and absf(loc.y) < 1.6: n.run_over(pv.linear_velocity)

func _cull() -> void:
	var pp: Vector3 = G.player.global_position
	var lim := 125.0 if G.ultra else 85.0
	for n: Npc in active.duplicate():
		if n.is_down():
			n.timer -= 0.2
			if n.timer <= 0.0 and (G.traffic.hidden_spot(n.global_position, 40.0) or n.timer < -20.0): drop(n)
			continue
		if n.mission: continue
		var d := n.global_position.distance_to(pp)
		if d > lim or n.global_position.y < -12.0: drop(n)
		elif n.role == Npc.R.COP and G.police.stars == 0 and d > 45.0 and G.traffic.hidden_spot(n.global_position, 60.0): drop(n)

# ---------------------------------------------------------------- eventos
func alarm(p: Vector3, r: float, shot: bool) -> void:
	if shot: G.life.alarm(p, r * 1.6)
	var seen := false
	for n in active:
		if n.is_down() or n.role != Npc.R.CIV: continue
		if n.global_position.distance_squared_to(p) < r * r:
			n.scare(p, 9.0 if shot else 2.0)
			seen = true
	if shot and seen: G.police.crime("tiro", p)
	elif shot: G.police.heard(p)

func witness(p: Vector3, r: float) -> bool:
	for n in active:
		if not n.is_down() and n.role != Npc.R.GANG and n.global_position.distance_to(p) < r: return true
	return false

func blast(p: Vector3, r: float, by_player: bool) -> void:
	alarm(p, r * 6.0, false)
	for n: Npc in active.duplicate():
		var d := n.global_position.distance_to(p)
		if d < r and not n.is_down():
			n.hit((1.0 - d / r) * 160.0, n.global_position + Vector3.UP, (n.global_position - p).normalized() + Vector3.UP * 0.6, by_player)

func eject_driver(v: Vehicle) -> void:
	v.npc_driver = false
	v.show_driver(false)
	if v.dead: return
	var n := take(Npc.R.COP if v.is_cop else Npc.R.CIV, v.door())
	if n:
		if v.is_cop: G.police.crime("policial", v.global_position)
		else: n.scare(v.global_position, 10.0)

func on_death(n: Npc, by_player: bool) -> void:
	if by_player: G.stats.kills += 1
	if n.cash > 0: pick.spawn("cash", n.global_position + Vector3(randf() - 0.5, 0.4, randf() - 0.5), n.cash)
	if n.role != Npc.R.CIV: pick.spawn("ammo", n.global_position + Vector3(randf() - 0.5, 0.4, 0.8), 1)
	alarm(n.global_position, 25.0, false)
	died.emit(n, by_player)
