class_name Police
extends Node3D
## Nível de procurado (1-5), viaturas com perseguição por rota, bloqueios, tropa pesada e resfriamento.

signal changed

const HEAT := {"tiro": 0.34, "civil": 0.75, "policial": 1.15, "roubo": 0.8, "roubo_viatura": 1.6, "explosao": 0.9}
const CARS := [0, 1, 2, 3, 4, 5]
const FOOT := [0, 2, 3, 4, 6, 8]

var heat := 0.0
var stars := 0
var seen := false
var cool := 0.0
var cool_max := 1.0
var last_pos := Vector3.ZERO
var units: Array[Vehicle] = []
var siren_pos := Vector3.INF
var _t := 0.0
var _los_t := 0.0
var _unseen := 0.0
var _block_t := 10.0
var _crime_cd := {}
var suspended := false
var _pin := 0.0      ## tempo com o jogador encurralado no carro
var _relief := 0.0   ## viaturas próximas recuam para abrir uma fuga

func crime(kind: String, p: Vector3) -> void:
	if suspended or G.player.dead: return
	var now: float = G.time
	if now - _crime_cd.get(kind, -10.0) < (0.8 if kind != "tiro" else 1.6): return
	_crime_cd[kind] = now
	set_heat(heat + HEAT[kind] * (1.0 if stars < 3 else 0.55))
	if stars == 0 and kind in ["civil", "policial", "roubo", "roubo_viatura"]: set_heat(1.0)
	last_pos = p
	_unseen = 0.0

func heard(p: Vector3) -> void:
	if stars > 0 and p.distance_to(last_pos) < 120.0:
		last_pos = p
		_unseen = 0.0

func set_heat(h: float) -> void:
	heat = clampf(h, 0.0, 5.99)
	var s := mini(int(heat), 5)
	if s != stars:
		if s > stars: Sfx.ui("star")
		stars = s
		cool_max = 8.0 + stars * 5.0
		cool = cool_max
		changed.emit()

func clear() -> void:
	set_heat(0.0)
	seen = false
	siren_pos = Vector3.INF
	changed.emit()

func _physics_process(dt: float) -> void:
	if not G.is_play(): return
	_t -= dt
	_los_t -= dt
	if _los_t <= 0.0:
		_los_t = 0.25
		_check_seen()
	if stars > 0:
		if seen:
			_unseen = 0.0
			cool = cool_max
			last_pos = G.player.global_position
		else:
			_unseen += dt
			if _unseen > 1.5:
				cool -= dt
				if cool <= 0.0:
					clear()
					G.say("DESPISTOU A POLÍCIA", "Nível de procurado zerado")
					G.missions.on_cleared()
		_block_t -= dt
	if _t <= 0.0:
		_t = 0.5
		_manage()
	var pv: Vehicle = G.player.vehicle
	_relief -= dt
	if stars in [1, 2, 3, 4] and pv and absf(pv.throttle) > 0.3 and pv.linear_velocity.length() < 2.5: _pin += dt
	else: _pin = maxf(_pin - dt * 2.0, 0.0)
	if _pin > 3.0:
		_pin = 0.0
		_relief = 2.6
	for u: Vehicle in units.duplicate(): _drive(u, dt)

func _check_seen() -> void:
	var pl: Player = G.player
	seen = false
	siren_pos = Vector3.INF
	if stars == 0: return
	var bd := 1e9
	for u in units:
		var d := u.global_position.distance_to(pl.global_position)
		if u.npc_driver and not u.dead and d < bd:
			bd = d
			siren_pos = u.global_position
		if d < 80.0 and u.npc_driver and not seen:
			var ex: Array[RID] = [u.get_rid()]
			if pl.vehicle: ex.append(pl.vehicle.get_rid())
			var q := PhysicsRayQueryParameters3D.create(u.global_position + Vector3.UP * 1.6, pl.center() + Vector3.UP * 0.3, 1, ex)
			if get_world_3d().direct_space_state.intersect_ray(q).is_empty(): seen = true
	for n: Npc in G.pop.active:
		if n.role == Npc.R.COP and not n.is_down() and n.los: seen = true

func _manage() -> void:
	var pl: Player = G.player
	var lite := 1 if not G.ultra else 0
	# remove unidades distantes ou destruídas
	for u: Vehicle in units.duplicate():
		var d := u.global_position.distance_to(pl.global_position)
		if stars == 0 and d > 60.0 and G.traffic.hidden_spot(u.global_position, 70.0): G.traffic.drop(u)
		elif d > 260.0: G.traffic.drop(u)
		elif u.dead or (not u.npc_driver and u.mode != Vehicle.M.DYN):
			units.erase(u)
			G.traffic.adopt(u)
	if stars == 0: return
	var crew := 0
	for u in units:
		if u.npc_driver: crew += 1
	if crew < CARS[stars] - lite * int(stars > 2) and _crowd(30.0, false) < 5: _spawn_unit()
	if G.pop.count(Npc.R.COP) < FOOT[stars] - lite * 2 and not pl.vehicle and stars >= 2: _spawn_foot()
	if stars >= 3 and pl.vehicle and _block_t <= 0.0: _roadblock()

func _spot(rmin: float, rmax: float, ahead := false) -> Array:
	var pl: Player = G.player
	# reforços vão para onde o jogador foi visto por último, não para onde ele está escondido
	var ct := pl.global_position if seen or _unseen < 3.0 else last_pos
	var c := Vector2(ct.x, ct.z)
	var v := pl.vel()
	var vd := Vector2(v.x, v.z)
	for k in 10:
		var a := randf() * TAU
		if ahead and vd.length() > 4.0: a = vd.angle() + randf_range(-0.5, 0.5)
		var r := MapData.nearest_road(c + Vector2.from_angle(a) * randf_range(rmin, rmax))
		var p: Vector2 = r[0]
		var p3 := Vector3(p.x, MapData.road_y(p), p.y)
		var d := p.distance_to(c)
		if d < rmin * 0.7 or d > rmax * 1.3 or not G.world.is_loaded(p3): continue
		if not G.traffic.hidden_spot(p3, 85.0 if not ahead else 100.0): continue
		var ok := true
		for u: Vehicle in G.traffic.all():
			if u.global_position.distance_squared_to(p3) < 90.0: ok = false
		if ok: return [p3, r[1]]
	return []

func _spawn_unit() -> void:
	var s := _spot(75.0, 150.0)
	if s.is_empty(): return
	var kind := "viatura"
	if stars >= 5 and randf() < 0.5: kind = "blindado_pm"
	elif stars >= 3 and randf() < 0.4: kind = "viatura_suv"
	elif stars <= 3 and randf() < 0.25: kind = "policial"
	var to: Vector3 = G.player.global_position - s[0]
	var d: Vector2 = s[1]
	if d.dot(Vector2(to.x, to.z)) < 0.0: d = -d
	var u: Vehicle = G.traffic.take(kind, s[0] + Vector3.UP * 0.1, atan2(-d.x, -d.y))
	if u == null: return
	u.is_cop = true
	u.npc_driver = true
	u.siren = true
	u.lights = true
	if u.is_moto:
		u.show_driver(true)
		u.driver_vis.colors(HumanBody.SKINS[2], Color("1b2f63"), Color("10182e"), Color("f2f2f2"))
	u.set_mode(Vehicle.M.DYN)
	u.set_meta("route_t", 0.0)
	u.set_meta("crew", 2 if stars >= 2 else 1)
	units.append(u)

func _spawn_foot() -> void:
	var s := _spot(38.0, 70.0)
	if s.is_empty(): return
	var d: Vector2 = s[1]
	var n: Npc = G.pop.take(Npc.R.COP, s[0] + Vector3(-d.y * 8.6, 0.2, d.x * 8.6))
	if n and stars >= 5: n.make_heavy()

func _roadblock() -> void:
	var s := _spot(110.0, 170.0, true)
	if s.is_empty():
		_block_t = 3.0
		return
	_block_t = 26.0 - stars * 2.0
	var d: Vector2 = s[1]
	var r := Vector3(-d.y, 0, d.x)
	for sg: float in [-1.0, 1.0]:
		var u: Vehicle = G.traffic.take("viatura" if stars < 5 else "blindado_pm", s[0] + r * sg * 3.1 + Vector3.UP * 0.05, atan2(-r.x, -r.z) + 0.25 * sg)
		if u == null: continue
		u.siren = true
		u.lights = true
		G.traffic.adopt(u)
		var n: Npc = G.pop.take(Npc.R.COP, s[0] + r * sg * 6.4 + Vector3.UP * 0.2)
		if n and stars >= 4: n.make_heavy()

func _drive(u: Vehicle, dt: float) -> void:
	if u.dead or not u.npc_driver: return
	if u.mode != Vehicle.M.DYN: u.set_mode(Vehicle.M.DYN)
	var pl: Player = G.player
	var goal := pl.global_position if seen or stars >= 4 else last_pos
	var d := u.global_position.distance_to(goal)
	if stars == 0:
		u.siren = false
		u.throttle = 0.0
		u.brake = 1.0
		return
	if _relief > 0.0 and d < 17.0:
		u.throttle = -1.0
		u.brake = 0.0
		u.steer = 0.0
		return
	var tgt := goal
	var want: float = 15.0 + stars * 5.5
	if d > 45.0:
		# segue as ruas; rota recalculada a cada ~1.2 s
		var rt: float = u.get_meta("route_t", 0.0) - dt
		if rt <= 0.0 or not u.has_meta("route"):
			rt = 1.2 + randf() * 0.4
			u.set_meta("route", MapData.route(Vector2(u.global_position.x, u.global_position.z), Vector2(goal.x, goal.z)))
			u.set_meta("ri", 0)
		u.set_meta("route_t", rt)
		var route: PackedVector2Array = u.get_meta("route")
		var ri: int = u.get_meta("ri")
		var p := Vector2(u.global_position.x, u.global_position.z)
		while ri < route.size() - 1 and (route[ri].distance_to(p) < 13.0 or (route[ri + 1] - route[ri]).dot(p - route[ri]) > 0.0): ri += 1
		u.set_meta("ri", ri)
		if ri < route.size(): tgt = Vector3(route[ri].x, 0, route[ri].y)
		var dn := tgt.distance_to(u.global_position)
		if dn < 34.0 and ri < route.size() - 1: want = minf(want, 13.0)
	elif pl.vehicle:
		tgt = goal + pl.vel() * 0.45
		if stars < 3: want = minf(want, pl.vel().length() + 6.0)
		if pl.vel().length() < 3.0 and d < 11.0: want = 0.0
		elif pl.vel().length() < 3.0 and d < 24.0 and _crowd(12.0, false) >= 2: want = 0.0 # cerca de longe
	else:
		want = clampf((d - 11.0) * 1.2, 0.0, want) if stars < 4 else want
	u.ai_drive(tgt, want, dt)
	if want < 0.5 or (d < 16.0 and not pl.vehicle):
		u.brake = 1.0
		if u.linear_velocity.length() < 3.0 and pl.vel().length() < 6.0: _dismount(u)

## viaturas (com ou sem motorista) coladas no jogador, para não virar um muro
func _crowd(r: float, empty: bool) -> int:
	var n := 0
	for v: Vehicle in G.traffic.all():
		if v.is_cop and not v.dead and v != G.player.vehicle and (not empty or not v.npc_driver) and v.global_position.distance_to(G.player.global_position) < r: n += 1
	return n

func _dismount(u: Vehicle) -> void:
	if G.player.vehicle and _crowd(26.0, true) >= 2: return # já há viaturas vazias demais em volta
	var c: int = u.get_meta("crew", 1)
	u.npc_driver = false
	u.show_driver(false)
	u.throttle = 0.0
	u.brake = 1.0
	for k in c:
		var n: Npc = G.pop.take(Npc.R.COP, u.global_transform * Vector3((-1.0 if k == 0 else 1.0) * (u.spec.w * 0.5 + 0.7), 0.2, 0.0))
		if n and (stars >= 5 or u.kind == "blindado_pm"): n.make_heavy()
	units.erase(u)
	G.traffic.adopt(u)
