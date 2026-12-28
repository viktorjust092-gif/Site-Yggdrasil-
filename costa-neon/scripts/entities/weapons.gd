class_name Weapons
extends Node
## Arsenal do jogador: punhos, pistola, SMG, escopeta e o raio secreto.

const DB: Array[Dictionary] = [
	{nome = "Punhos", snd = "punch", dmg = 20.0, rate = 0.42, mag = 0, auto = false, two = false},
	{nome = "Pistola M9", snd = "pistol", dmg = 30.0, rate = 0.20, mag = 14, auto = false, two = false, spread = 0.9, range = 130.0, kick = 1.3, pellets = 1, reload = 1.1, max = 168},
	{nome = "SMG Vespa", snd = "smg", dmg = 17.0, rate = 0.078, mag = 32, auto = true, two = false, spread = 2.1, range = 90.0, kick = 0.75, pellets = 1, reload = 1.5, max = 320},
	{nome = "Escopeta 12", snd = "shotgun", dmg = 15.0, rate = 0.82, mag = 6, auto = false, two = true, spread = 4.6, range = 45.0, kick = 4.2, pellets = 8, reload = 2.0, max = 48},
	{nome = "Fuzil Tormenta", snd = "pistol", dmg = 34.0, rate = 0.115, mag = 30, auto = true, two = true, spread = 1.1, range = 170.0, kick = 1.15, pellets = 1, reload = 1.9, max = 270},
	{nome = "Raio Estelar", snd = "ray", dmg = 90.0, rate = 0.55, mag = 8, auto = true, two = true, spread = 0.2, range = 220.0, kick = 1.8, pellets = 1, reload = 1.6, max = 9999, ray = true},
]

var cur := 1
var clip: Array[int] = [0, 14, 32, 6, 30, 8]
var res: Array[int] = [0, 70, 96, 18, 60, 9999]
var cd := 0.0
var reloading := 0.0
var punch_t := 0.0
var bloom := 0.0
var meshes: Array[ArrayMesh] = []
var gun: MeshInstance3D
var pl: Node3D
var _press := false

signal changed

func _init(player: Node3D) -> void: pl = player

func _ready() -> void:
	meshes = [null, _gun([[0.03, 0.05, 0.20, 0.03, -0.10], [0.03, 0.12, 0.05, -0.05, 0.0]]), _gun([[0.045, 0.07, 0.30, 0.04, -0.12], [0.035, 0.13, 0.05, -0.05, 0.0], [0.03, 0.20, 0.045, -0.08, -0.14], [0.02, 0.02, 0.12, 0.05, -0.32]]),
		_gun([[0.045, 0.06, 0.40, 0.04, -0.12], [0.035, 0.035, 0.42, 0.055, -0.50], [0.05, 0.05, 0.18, 0.015, -0.45], [0.04, 0.11, 0.26, -0.01, 0.20]]),
		_gun([[0.045, 0.075, 0.42, 0.04, -0.12], [0.02, 0.02, 0.34, 0.05, -0.48], [0.03, 0.17, 0.06, -0.09, -0.18], [0.04, 0.10, 0.24, 0.0, 0.18]]), _raygun()]
	gun = MeshInstance3D.new()
	pl.vis.add_child(gun)
	pl.vis.gun = gun
	if G.ammo_save.has("clip") and (G.ammo_save.clip as Array).size() == 6:
		clip.assign(G.ammo_save.clip)
		res.assign(G.ammo_save.res)
	select(1)

func dump() -> Dictionary: return {clip = clip, res = res}

func _gun(bs: Array) -> ArrayMesh:
	var b := MB.new()
	var i := 0
	for q: Array in bs:
		b.col = Color(0.07, 0.07, 0.08) if i != bs.size() - 1 or bs.size() < 4 else Color(0.32, 0.17, 0.08)
		b.box(Vector3(0, q[3], q[4]), Vector3(q[0], q[1], q[2]))
		i += 1
	return b.commit(Mats.m.prop)

func _raygun() -> ArrayMesh:
	var b := MB.new()
	b.col = Color(0.72, 0.76, 0.80)
	b.tube(Vector3(0, 0.05, 0.12), Vector3(0, 0.05, -0.42), 0.075, 0.03, 10)
	b.box(Vector3(0, -0.05, 0.02), Vector3(0.035, 0.14, 0.05))
	b.col = Color(0.15, 1.0, 0.5); b.u2 = Vector2(1.5, 0)
	for k in 3: b.tube(Vector3(0, 0.05, -0.08 - k * 0.1), Vector3(0, 0.05, -0.105 - k * 0.1), 0.10 - k * 0.018, 0.10 - k * 0.018, 10)
	b.ball(Vector3(0, 0.05, -0.45), Vector3.ONE * 0.04, 6, 4)
	return b.commit(Mats.m.prop)

func w() -> Dictionary: return DB[cur]

func has(i: int) -> bool: return i < 4 or (i == 4 and G.owned.get("fuzil", false)) or (i == 5 and G.has_raygun)

func select(i: int) -> void:
	if i < 0 or i >= DB.size() or not has(i): return
	cur = i
	reloading = 0.0
	gun.mesh = meshes[i]
	gun.visible = i > 0
	changed.emit()

func next(d: int) -> void:
	var i := posmod(cur + d, DB.size())
	while not has(i): i = posmod(i + d, DB.size())
	select(i)
	Sfx.ui("click", -8.0)

func give_ammo(f := 1.0) -> void:
	for i in range(1, 5): res[i] = mini(res[i] + int(DB[i].mag * 3 * f), DB[i].max)
	changed.emit()

func muzzle_xf() -> Transform3D:
	return gun.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.045, [0.0, -0.22, -0.40, -0.72, -0.66, -0.48][cur]))

func start_reload() -> void:
	var d := w()
	if cur == 0 or reloading > 0.0 or clip[cur] >= d.mag or res[cur] <= 0: return
	reloading = d.reload
	Sfx.ui("reload", -6.0)
	changed.emit()

func tick(dt: float, fire: bool, can: bool) -> void:
	cd -= dt
	punch_t = maxf(punch_t - dt * 3.2, 0.0)
	bloom = move_toward(bloom, 0.0, dt * 7.0)
	if reloading > 0.0:
		reloading -= dt
		if reloading <= 0.0:
			var need: int = w().mag - clip[cur]
			var t := mini(need, res[cur])
			clip[cur] += t
			if cur != 5: res[cur] -= t
			changed.emit()
	var edge := fire and not _press
	_press = fire
	if not can or not fire or cd > 0.0 or reloading > 0.0: return
	var d := w()
	if not d.auto and not edge: return
	if cur == 0: _melee(d)
	elif clip[cur] <= 0:
		if edge: Sfx.ui("empty")
		cd = 0.2
		start_reload()
	else: _shoot(d)

func _melee(d: Dictionary) -> void:
	cd = d.rate
	punch_t = 1.0
	var fw: Vector3 = -pl.vis.global_basis.z.normalized()
	var o: Vector3 = pl.center()
	var best: Node3D = null
	var bd := 1.9
	for n: Node3D in G.pop.active:
		var to: Vector3 = n.global_position + Vector3.UP - o
		if to.length() < bd and to.normalized().dot(fw) > 0.35 and not n.is_down():
			bd = to.length()
			best = n
	if best:
		best.hit(d.dmg, best.global_position + Vector3.UP * 1.2, fw, true)
		Sfx.play("punch", o)
		G.vibrate(30)
	else:
		var q := PhysicsRayQueryParameters3D.create(o, o + fw * 1.4, 4)
		var h := pl.get_world_3d().direct_space_state.intersect_ray(q)
		if h and h.collider is Vehicle:
			h.collider.hit(8.0, h.position, fw, true)
			Sfx.play("crash", h.position, -12.0, 1.6)
		else: Sfx.ui("step", -10.0, 1.6)

func _shoot(d: Dictionary) -> void:
	cd = d.rate
	clip[cur] -= 1
	bloom = minf(bloom + d.kick * 0.5, 4.0)
	Sfx.play(d.snd, pl.center(), 2.0, randf_range(0.94, 1.06))
	var cam: Camera3D = G.cam
	var cb := cam.global_basis
	var mz := muzzle_xf()
	var ss := pl.get_world_3d().direct_space_state
	var ex: Array[RID] = [pl.get_rid()]
	if pl.vehicle: ex.append(pl.vehicle.get_rid())
	for k: int in d.pellets:
		var sp: float = deg_to_rad((d.spread + bloom) * (0.45 if pl.aiming else 1.0) * (0.7 if pl.crouching else 1.0))
		var dir := (-cb.z + cb.x * randfn(0.0, sp * 0.5) + cb.y * randfn(0.0, sp * 0.5)).normalized()
		# do olho da câmera, começando à frente do jogador
		var skip: float = maxf((pl.center() - cam.global_position).dot(-cb.z), 0.0) * 0.9
		var q := PhysicsRayQueryParameters3D.create(cam.global_position + dir * skip, cam.global_position + dir * d.range, 1 | 4 | 8 | 16, ex)
		q.collide_with_areas = true
		var h := ss.intersect_ray(q)
		var end: Vector3 = h.position if h else cam.global_position + dir * d.range
		# confirma linha do cano até o alvo
		var q2 := PhysicsRayQueryParameters3D.create(pl.center() + Vector3.UP * 0.4, end + dir * 0.15, 1 | 4 | 8 | 16, ex)
		q2.collide_with_areas = true
		var h2 := ss.intersect_ray(q2)
		if h2: h = h2; end = h2.position
		G.fx.tracer(mz.origin, end, d.has("ray"))
		if d.has("ray"): G.fx.explosion(end, 4.0, true, true)
		if h: apply_hit(h, d.dmg * (1.0 + 0.2 * G.owned.get("dano", 0)), dir, true)
	G.fx.muzzle(mz, d.has("ray"))
	pl.kick(d.kick)
	G.vibrate(18)
	G.pop.alarm(pl.global_position, 45.0, true)
	changed.emit()

static func apply_hit(h: Dictionary, dmg: float, dir: Vector3, by_player: bool) -> void:
	var c: Object = h.collider
	if c.has_method("hit"): c.hit(dmg, h.position, dir, by_player)
	else:
		G.fx.spark(h.position, h.normal)
