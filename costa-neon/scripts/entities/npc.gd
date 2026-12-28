class_name Npc
extends CharacterBody3D
## Pessoa do mundo: civil, policial ou membro de gangue. Lógica pesada roda em think() escalonado por Population.

enum R { CIV, COP, GANG }
enum St { WALK, IDLE, PANIC, FIGHT, DOWN, ARREST }

var vis: HumanBody
var gun: MeshInstance3D
var role := R.CIV
var state := St.WALK
var hp := 60.0
var path := PackedVector2Array()
var path_i := 0
var node_a := -1
var node_b := -1
var side := 1.0
var speed := 1.3
var timer := 0.0
var threat := Vector3.ZERO
var dir := Vector3.FORWARD
var beach := false
var home := Vector3.ZERO
var cash := 20
var shoot_t := 0.0
var strafe := 1.0
var heavy := false
var mission := false
var los := false
var acc := 0.0
var _down := 0.0
var _vy := 0.0
var _arrest := 0.0
var _cur := 0.0

func _init() -> void:
	collision_layer = 8
	collision_mask = 1 | 4
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.34
	c.height = 1.76
	cs.shape = c
	cs.position.y = 0.9
	add_child(cs)
	floor_max_angle = deg_to_rad(56)
	vis = HumanBody.new()
	vis.visibility_range_end = 120.0
	add_child(vis)
	gun = MeshInstance3D.new()
	gun.visible = false
	vis.add_child(gun)
	vis.gun = gun

func is_down() -> bool: return state == St.DOWN

func spawn(r: R, p: Vector3, rng: RandomNumberGenerator) -> void:
	role = r
	state = St.WALK if r == R.CIV else St.FIGHT
	global_position = p
	velocity = Vector3.ZERO
	vis.transform = Transform3D.IDENTITY
	_down = 0.0
	_arrest = 0.0
	_cur = 0.0
	mission = false
	heavy = false
	beach = false
	los = false
	cash = rng.randi_range(8, 60)
	speed = rng.randf_range(1.0, 1.7)
	timer = rng.randf_range(4.0, 20.0)
	strafe = 1.0 if rng.randf() < 0.5 else -1.0
	shoot_t = rng.randf_range(0.6, 1.8)
	vis.phase = rng.randf() * TAU
	vis.randomize_look(rng)
	gun.visible = r != R.CIV
	match r:
		R.CIV: hp = 55.0
		R.COP:
			hp = 95.0
			vis.colors(HumanBody.SKINS[rng.randi() % 6], Color("1b2f63"), Color("10182e"), Color("0e1530"))
			vis.dress(0, 1, 0, 0.6, Color("c9d2e0"), Color("101010"))
			gun.mesh = G.player.weapons.meshes[1]
		R.GANG:
			hp = 80.0
			vis.colors(HumanBody.SKINS[rng.randi() % 6], Color("5a1f8f"), Color("17131f"), Color("c8f03c"))
			vis.dress(3, rng.randi() % 3, 0, 0.5, Color("c8f03c"), Color("e8e8e8"))
			gun.mesh = G.player.weapons.meshes[[1, 1, 2, Weapons.IX.mp40, Weapons.IX.ak47, Weapons.IX.uzi][rng.randi() % 6]]
			cash = rng.randi_range(60, 180)

func make_heavy() -> void:
	heavy = true
	hp = 190.0
	vis.colors(HumanBody.SKINS[1], Color("15171c"), Color("15171c"), Color("15171c"))
	vis.dress(0, 2, 0, 1.0, Color("333333"), Color("0a0a0a"))
	gun.mesh = G.player.weapons.meshes[Weapons.IX.m4]

func set_walk(a: int, b: int, s: float) -> void:
	node_a = a
	node_b = b
	side = s
	path = PackedVector2Array()
	var e := MapData.edge_pts(a, b)
	var n := e.size()
	for i in n:
		var d := (e[mini(i + 1, n - 1)] - e[maxi(i - 1, 0)]).normalized()
		var p := e[i]
		if i == 0: p += d * 9.2
		elif i == n - 1: p -= d * 9.2
		path.append(p + Vector2(-d.y, d.x) * side * 9.3)
	path_i = 1

func _next_walk() -> void:
	# contorna a esquina sem atravessar a rua sempre que possível
	var a := MapData.nodes[node_a]
	var b := MapData.nodes[node_b]
	var d := (b - a).normalized()
	var best := node_a
	var bs := -9.0
	for c in MapData.adj[node_b]:
		if c == node_a or MapData.hw_edge.has(Vector2i(node_b, c)): continue
		var e := MapData.edge_pts(node_b, c)
		var nd := (e[1] - e[0]).normalized()
		var sc := d.cross(nd) * side + randf() * 0.35
		if sc > bs:
			bs = sc
			best = c
	if best == node_a: set_walk(node_b, node_a, -side)
	else: set_walk(node_b, best, side)

# ---------------------------------------------------------------- IA escalonada
func think(dt: float) -> void:
	var pl: Player = G.player
	timer -= dt
	match state:
		St.WALK:
			if timer <= 0.0:
				state = St.IDLE
				timer = randf_range(3.0, 9.0)
			# desvia de carro vindo em cima
			if pl.vehicle and pl.vehicle.linear_velocity.length() > 9.0:
				var to := global_position - pl.vehicle.global_position
				if to.length() < 14.0 and pl.vehicle.linear_velocity.normalized().dot(to.normalized()) > 0.85: scare(pl.vehicle.global_position, 3.0)
		St.IDLE:
			if timer <= 0.0:
				state = St.WALK
				timer = randf_range(10.0, 30.0)
		St.PANIC:
			if timer <= 0.0:
				if role == R.CIV: _calm()
				else: state = St.FIGHT
			else:
				var aw := global_position - threat
				aw.y = 0.0
				dir = aw.normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5)) if aw.length() > 0.1 else Vector3.RIGHT
				if _blocked(dir): dir = dir.rotated(Vector3.UP, (1.2 if randf() < 0.5 else -1.2))
		St.FIGHT, St.ARREST:
			los = _see(pl)
			if randf() < 0.12: strafe = -strafe
	if role == R.CIV and state != St.DOWN and not beach and global_position.y < -8.0: hp = 0.0

func _blocked(d: Vector3) -> bool:
	var o := global_position + Vector3.UP * 0.9
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 2.2, 1 | 4)).is_empty()

func _see(pl: Player) -> bool:
	if pl.dead: return false
	var o := global_position + Vector3.UP * 1.5
	var t := pl.center() + Vector3.UP * 0.2
	if o.distance_to(t) > 75.0: return false
	var ex: Array[RID] = [get_rid()]
	if pl.vehicle: ex.append(pl.vehicle.get_rid())
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, t, 1, ex)).is_empty()

func _calm() -> void:
	state = St.WALK
	timer = randf_range(8.0, 20.0)
	if beach: return
	var n := MapData.nearest_node(Vector2(global_position.x, global_position.z))
	if MapData.adj[n].size() > 0: set_walk(n, MapData.adj[n][randi() % MapData.adj[n].size()], side)

func scare(p: Vector3, t := 9.0) -> void:
	if state == St.DOWN or role != R.CIV: return
	if state != St.PANIC and randf() < 0.45: Sfx.play("scream%d" % (randi() % 2), global_position, -8.0, randf_range(0.9, 1.2))
	threat = p
	state = St.PANIC
	timer = t + randf() * 4.0
	var aw := global_position - p
	aw.y = 0.0
	dir = aw.normalized() if aw.length() > 0.1 else Vector3.RIGHT

# ---------------------------------------------------------------- movimento (dt pode ser acumulado)
func step(dt: float) -> void:
	match state:
		St.WALK: _walk(dt)
		St.IDLE:
			_cur = 0.0
			vis.pose(dt, "talk" if int(vis.phase) % 2 == 0 else "move", 0.0)
		St.PANIC:
			_slide(dir * 5.6, dt)
			_face(dir, dt * 10.0)
			vis.pose(dt, "panic", 5.6)
		St.FIGHT, St.ARREST: _fight(dt)
		St.DOWN:
			_down += dt
			var t := minf(_down * 2.6, 1.0)
			vis.rotation.x = -PI * 0.5 * t * t
			vis.position.y = 0.16 * t
			vis.pose(dt, "dead")
			if _down < 1.2: _slide(velocity * 0.9, dt)

func _walk(dt: float) -> void:
	var p := Vector2(global_position.x, global_position.z)
	if path_i >= path.size():
		if beach:
			var a := randf() * TAU
			var q := Vector2(home.x, home.z) + Vector2.from_angle(a) * randf_range(3, 14)
			if MapData.ring_s(q) < 14.0 or MapData.shore_d(q) > -6.0: q = Vector2(home.x, home.z)
			path = PackedVector2Array([q])
			path_i = 0
			state = St.IDLE
			timer = randf_range(4, 14)
			return
		_next_walk()
		return
	var to := path[path_i] - p
	if to.length() < 0.5:
		path_i += 1
		return
	var d := to.normalized()
	p += d * speed * dt
	global_position = Vector3(p.x, (MapData.height(p.x, p.y) if beach else 0.10), p.y)
	_face(Vector3(d.x, 0, d.y), dt * 6.0)
	vis.pose(dt, "move", speed)

func _slide(v: Vector3, dt: float) -> void:
	velocity.x = v.x
	velocity.z = v.z
	velocity.y = (velocity.y - 16.0 * dt) if not is_on_floor() else -0.5
	move_and_slide()
	var h := MapData.height(global_position.x, global_position.z)
	if global_position.y < h - 0.6: global_position.y = h + 0.1

func _face(d: Vector3, f: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), minf(f, 1.0))

func _fight(dt: float) -> void:
	var pl: Player = G.player
	var to := pl.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var dist := flat.length()
	var fd := flat / maxf(dist, 0.01)
	var arrest: bool = role == R.COP and G.police.stars <= 1 and not mission
	if role == R.COP and G.police.stars == 0 and not mission:
		# patrulha encerrada: caminha para longe
		_slide(-fd * 1.3, dt); _face(-fd, dt * 5.0); vis.pose(dt, "move", 1.3)
		return
	var want := Vector3.ZERO
	var sp := 5.6
	var pref := 1.2 if arrest else (9.0 if heavy else 13.0)
	if dist > pref + 3.0 or not los: want = fd
	elif not arrest and dist < pref - 5.0: want = -fd * 0.6
	else: want = fd.cross(Vector3.UP) * strafe * 0.45
	if want.length() > 0.1 and _cur > 0.8 and get_slide_collision_count() > 0 and is_on_wall(): want = (want + fd.cross(Vector3.UP) * strafe * 1.4).normalized()
	_cur = move_toward(_cur, want.length() * sp, dt * 12.0)
	_slide(want.normalized() * _cur, dt)
	var aim := not arrest and los and dist < 48.0
	_face(fd if aim or arrest else (want if want.length() > 0.1 else fd), dt * 9.0)
	if arrest:
		vis.pose(dt, "move" if dist > 2.5 else "aim1", _cur)
		if dist < 2.0 and pl.vel().length() < 1.6 and not pl.dead and not pl.vehicle:
			_arrest += dt
			if _arrest > 1.3: G.main.game_over("busted")
		elif dist < 3.2 and pl.vehicle and pl.vehicle.linear_velocity.length() < 1.0:
			_arrest += dt
			if _arrest > 2.2: G.main.game_over("busted")
		else: _arrest = 0.0
		return
	vis.pose(dt, "aim1" if aim else "move", _cur, atan2(to.y, dist) if aim else 0.0)
	shoot_t -= dt
	if aim and shoot_t <= 0.0: _fire(pl, dist)

func _fire(pl: Player, dist: float) -> void:
	shoot_t = randf_range(0.14, 0.2) if heavy and randf() < 0.75 else randf_range(0.7, 1.5)
	var mz := gun.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, -0.25))
	var acc_ := clampf(0.62 - dist * 0.010 - pl.vel().length() * 0.022, 0.08, 0.6) * (0.75 if role == R.COP else 0.7)
	var t := pl.center() + Vector3.UP * 0.2
	var ok := randf() < acc_
	if not ok: t += Vector3(randf() - 0.5, randf() - 0.2, randf() - 0.5) * 2.4
	Sfx.play("smg" if heavy else "pistol", global_position, -3.0, randf_range(0.92, 1.08))
	G.fx.muzzle(mz)
	G.fx.tracer(mz.origin, t)
	if ok:
		var d := randf_range(4.5, 8.0)
		if pl.vehicle: pl.vehicle.damage(d * 0.5); pl.hurt(d * 0.5, global_position)
		else: pl.hit(d, t, (t - mz.origin).normalized())

# ---------------------------------------------------------------- dano
func hit(d: float, point: Vector3, dv: Vector3, by_player: bool) -> void:
	if state == St.DOWN: return
	var head := point.y - global_position.y > 1.52
	hp -= d * (2.6 if head else 1.0)
	G.fx.hit_person(point, dv)
	vis.hit_flash()
	if by_player:
		G.hud.hitmark(hp <= 0.0)
		if role == R.COP: G.police.crime("policial", global_position)
		elif role == R.CIV: G.police.crime("civil", global_position)
	if hp <= 0.0: die(dv * 3.0, by_player)
	elif role == R.CIV: scare(G.player.global_position if by_player else point)

func run_over(v: Vector3) -> void:
	if state == St.DOWN: return
	Sfx.play("punch", global_position, 3.0, 0.7)
	G.police.crime("policial" if role == R.COP else "civil", global_position)
	hp -= v.length() * 7.0
	if hp <= 0.0: die(v * 0.7 + Vector3.UP * 2.5, true)
	else:
		velocity = v * 0.5
		scare(global_position - v)

func die(v: Vector3, by_player: bool) -> void:
	state = St.DOWN
	_down = 0.0
	timer = 14.0
	velocity = v
	gun.visible = false
	G.pop.on_death(self, by_player)
