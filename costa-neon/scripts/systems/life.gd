class_name Life
extends Node3D
## Mundo vivo fora da IA humana: bichos por bioma, bandos de aves, aviões e helicópteros no céu e barcos no mar.

const HERD := {
	Terra.B.CAMPO: ["vaca", "vaca", "cavalo", "capivara", "cabra"],
	Terra.B.MATA: ["veado", "veado", "javali", "capivara", "onca"],
	Terra.B.ROCHA: ["cabra", "cabra", "veado", "onca"],
	Terra.B.DESERTO: ["cabra", "javali", "cavalo"],
	Terra.B.LAVOURA: ["vaca", "cavalo", "javali", "cachorro"],
}
const PELT := {"onca": 1200, "javali": 260, "veado": 320, "capivara": 90, "vaca": 150, "cavalo": 150, "cabra": 110, "cachorro": 0}

var active: Array[Animal] = []
var free_list: Array[Animal] = []
var flocks: Array[MultiMeshInstance3D] = []
var sky: Array = []     ## {n, v, spin, kind}
var boats: Array = []   ## {n, c, r, a, w}
var enabled := true
var _t := 0.0
var _ri := 0
var _tick := 0
var _tip := false

func max_animals() -> int: return 16 if G.ultra else 7

func _ready() -> void:
	for i in 16:
		var a := Animal.new()
		add_child(a)
		_sleep(a)
		free_list.append(a)
	var wing := MB.new()
	for s: float in [-1.0, 1.0]:
		wing.u2 = Vector2(0, 0)
		var i := wing.vert(Vector3(0, 0, -0.16), Vector3.UP)
		wing.vert(Vector3(0, 0, 0.14), Vector3.UP)
		wing.u2 = Vector2(0.4, 0)
		wing.vert(Vector3(s * 0.38, 0, -0.14), Vector3.UP)
		wing.vert(Vector3(s * 0.38, 0, 0.10), Vector3.UP)
		wing.u2 = Vector2(1.0, 0)
		wing.vert(Vector3(s * 0.85, 0, 0.10), Vector3.UP)
		wing.ix.append_array([i, i + 1, i + 2, i + 1, i + 3, i + 2, i + 2, i + 3, i + 4])
	wing.tri(Vector3(0, 0.02, -0.34), Vector3(-0.06, 0.02, 0.0), Vector3(0.06, 0.02, 0.0), Vector3.UP)
	wing.tri(Vector3(0, 0.02, 0.0), Vector3(-0.09, 0.02, 0.30), Vector3(0.09, 0.02, 0.30), Vector3.UP)
	for f in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = wing.commit(Mats.m.bird)
		mm.instance_count = 18
		for i in 18:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * randf_range(0.8, 1.2)), Vector3.ZERO))
			mm.set_instance_custom_data(i, Color(randf_range(10, 34), randf(), randf_range(0.22, 0.42), randf_range(-5, 7)))
			mm.set_instance_color(i, Color.WHITE)
		mm.custom_aabb = AABB(Vector3(-50, -14, -50), Vector3(100, 28, 100))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		n.position = Vector3(0, -500, 0)
		flocks.append(n)
	for k: String in ["jato", "helico", "cessna"]:
		var m := _model(k, 5000.0)
		sky.append({n = m, v = Vector3.ZERO, spin = 0.0, kind = k, t = randf_range(2.0, 25.0)})
	for k in 4: boats.append({n = _model(["catarina", "lancha", "pesca", "iate"][k], 1500.0), c = Vector3.INF, r = 90.0, a = 0.0, w = 0.0})

func _model(k: String, vr: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = CarMesh.get_mesh(k)
	m.set_instance_shader_parameter("paint", Color.from_hsv(randf(), 0.25, 0.95))
	m.set_instance_shader_parameter("paint2", Color.from_hsv(randf(), 0.8, 0.9))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = vr
	m.visible = false
	add_child(m)
	return m

func _sleep(a: Animal) -> void:
	a.visible = false
	a.cs.disabled = true
	a.global_position = Vector3(0, -450, 0)

func drop(a: Animal) -> void:
	active.erase(a)
	_sleep(a)
	free_list.append(a)

func take(k: String, p: Vector3) -> Animal:
	if free_list.is_empty(): return null
	var a: Animal = free_list.pop_back()
	a.visible = true
	a.spawn(k, p)
	active.append(a)
	return a

func solid(p: Vector3, d: Vector3, sp: float) -> bool:
	if sp < 2.0 and _tick % 8 != 0: return false
	var o := p + Vector3.UP * 0.7
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * (1.0 + sp * 0.15), 1)).is_empty()

func _spawn() -> void:
	var pp: Vector3 = G.player.global_position
	for tries in 4:
		var q := Vector2(pp.x, pp.z) + Vector2.from_angle(randf() * TAU) * randf_range(55.0, 125.0 if G.ultra else 85.0)
		var h := MapData.height(q.x, q.y)
		var p := Vector3(q.x, h, q.y)
		if h < 0.6 or not G.world.is_loaded(p): continue
		var kinds: Array = []
		var cap := MapData.in_cap(q)
		if cap or Terra.town_at(q) >= 0:
			var ds := MapData.district(q)
			if ds in [MapData.D.PARQUE, MapData.D.JARDIM] or randf() < 0.12: kinds = ["cachorro", "cachorro", "capivara"] if ds == MapData.D.PARQUE else ["cachorro"]
			if active.size() >= 4: return
		else: kinds = HERD.get(Terra.biome(q.x, q.y), [])
		if kinds.is_empty() or Terra.road_at(q).x < 14.0 or not G.traffic.hidden_spot(p, 75.0): continue
		var ss := get_world_3d().direct_space_state
		if not ss.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 30.0, p + Vector3.UP * 1.6, 1)).is_empty(): continue
		var k: String = kinds[randi() % kinds.size()]
		var n := 1 if k in ["onca", "cachorro"] else randi_range(2, 4)
		for i in n:
			if active.size() >= max_animals(): return
			var o := p + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7))
			o.y = MapData.height(o.x, o.z)
			if o.y > 0.4: take(k, o)
		return

func _physics_process(dt: float) -> void:
	if G.state == G.S.PAUSE: return
	_tick += 1
	_t -= dt
	if _t <= 0.0:
		_t = 0.6
		if enabled and active.size() < max_animals() and G.state == G.S.PLAY: _spawn()
		_cull()
		_birds()
		_sail()
	var pp: Vector3 = G.player.global_position
	var pv: Vehicle = G.player.vehicle
	for i in active.size():
		var a := active[i]
		var every := 1 if a.global_position.distance_squared_to(pp) < 1600.0 else 3
		if (_tick + i) % every == 0: a.step(dt * every)
		if pv and not a.is_down() and pv.linear_velocity.length() > 5.0:
			var loc := pv.global_transform.affine_inverse() * a.global_position
			if absf(loc.x) < pv.spec.w * 0.5 + 0.5 and absf(loc.z) < pv.spec.l * 0.5 + 0.5 and absf(loc.y) < 1.8:
				a.hit(pv.linear_velocity.length() * 9.0, a.global_position + Vector3.UP * 0.5, pv.linear_velocity.normalized(), true)
				pv.apply_central_impulse(-pv.linear_velocity * pv.mass * 0.12)

func _process(dt: float) -> void:
	var f: Vector3 = G.world.focus
	for s: Dictionary in sky:
		s.t -= dt
		if not s.n.visible:
			if s.t > 0.0: continue
			var a := randf() * TAU
			var h := {"jato": 420.0, "helico": 130.0, "cessna": 240.0}[s.kind] as float
			var d := Vector3(cos(a), 0, sin(a))
			var r := 2600.0 if s.kind == "jato" else 1300.0
			s.n.position = Vector3(f.x, maxf(MapData.height(f.x, f.z), 0.0) + h, f.z) - d * r + d.cross(Vector3.UP) * randf_range(-260, 260)
			s.v = d * {"jato": 95.0, "helico": 34.0, "cessna": 45.0}[s.kind]
			s.n.rotation = Vector3(0, atan2(-d.x, -d.z), 0)
			s.n.visible = true
		s.n.position += s.v * dt
		var clear: float = MapData.height(s.n.position.x + s.v.x * 3.0, s.n.position.z + s.v.z * 3.0) + 70.0
		if s.n.position.y < clear: s.n.position.y = move_toward(s.n.position.y, clear, dt * 30.0)
		s.spin = fmod(s.spin + dt * 24.0, TAU)
		s.n.set_instance_shader_parameter("state", Vector4(s.spin, 0, G.sky.night, 0))
		if s.n.position.distance_to(f) > 3200.0:
			s.n.visible = false
			s.t = randf_range(8.0, 40.0)
	for b: Dictionary in boats:
		if not b.n.visible: continue
		b.a += b.w * dt
		b.n.position = b.c + Vector3(cos(b.a) * b.r, sin(G.time * 0.9 + b.r) * 0.12, sin(b.a) * b.r)
		b.n.rotation = Vector3(sin(G.time * 0.8 + b.r) * 0.02, -b.a + (PI if b.w > 0.0 else 0.0), sin(G.time * 0.6) * 0.035)

## leva os bandos para perto do jogador: gaivotas no litoral, urubus e papagaios no interior
func _birds() -> void:
	var f: Vector3 = G.world.focus
	for i in flocks.size():
		var n := flocks[i]
		n.visible = G.sky.night < 0.7 and (G.ultra or i == 0)
		if n.position.distance_to(f) < 330.0 and n.position.y > -100.0: continue
		var q := Vector2(f.x, f.z) + Vector2.from_angle(randf() * TAU) * randf_range(60, 240)
		var h := maxf(MapData.height(q.x, q.y), 0.0)
		n.position = Vector3(q.x, h + randf_range(22, 55), q.y)
		var sea := Terra.shore(q.x, q.y) > -250.0
		var c: Color = Color(0.92, 0.93, 0.95) if sea else ([Color(0.08, 0.07, 0.07), Color(0.75, 0.12, 0.10), Color(0.12, 0.55, 0.20)][i] as Color)
		for k in n.multimesh.instance_count: n.multimesh.set_instance_color(k, c)

## barcos em círculo largo onde o mar é fundo
func _sail() -> void:
	var f: Vector3 = G.world.focus
	for b: Dictionary in boats:
		if b.n.visible and b.c.distance_to(f) < 1300.0: continue
		b.n.visible = false
		var q := Vector2(f.x, f.z) + Vector2.from_angle(randf() * TAU) * randf_range(260, 1000)
		if minf(Terra.shore(q.x, q.y), minf(Terra.shore(q.x + 130, q.y), minf(Terra.shore(q.x - 130, q.y), minf(Terra.shore(q.x, q.y + 130), Terra.shore(q.x, q.y - 130))))) < 60.0 or Terra.road_at(q).x < 150.0: continue
		b.c = Vector3(q.x, MapData.WATER_Y, q.y)
		b.r = randf_range(50, 95)
		b.a = randf() * TAU
		b.w = randf_range(3.0, 9.0) / b.r * (1.0 if randf() < 0.5 else -1.0)
		b.n.visible = true

func _cull() -> void:
	var pp: Vector3 = G.player.global_position
	for a: Animal in active.duplicate():
		if a.is_down(): a.t -= 0.6
		if a.global_position.distance_to(pp) > (165.0 if G.ultra else 110.0) or (a.is_down() and a.t <= 0.0): drop(a)

func clear() -> void:
	for a: Animal in active.duplicate(): drop(a)

func blast(p: Vector3, r: float, by_player: bool) -> void:
	for a: Animal in active.duplicate():
		var d := a.global_position.distance_to(p)
		if d < r and not a.is_down(): a.hit((1.0 - d / r) * 200.0, a.global_position + Vector3.UP * 0.5, (a.global_position - p).normalized(), by_player)
		elif d < r * 9.0: a.scare(p)

## tiros assustam os bichos em volta
func alarm(p: Vector3, r: float) -> void:
	for a in active: if a.kind != "onca" and a.global_position.distance_squared_to(p) < r * r: a.scare(p)

func on_kill(a: Animal) -> void:
	G.stats.caca = G.stats.get("caca", 0) + 1
	var v: int = PELT[a.kind]
	if v > 0: G.pop.pick.spawn("cash", a.global_position + Vector3(0.6, 0.4, 0), v)
	if v > 0 and not _tip:
		_tip = true
		G.hint.emit("Caça: %s rende $%d" % [Animal.KINDS[a.kind][0], v])
