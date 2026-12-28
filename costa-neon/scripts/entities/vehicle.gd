class_name Vehicle
extends RigidBody3D
## Veículo arcade: suspensão por 4 raycasts, pneus com aderência limitada e três modos.
## TRAFFIC = cinemático (guiado por Traffic), PARKED = congelado, DYN = física completa.

enum M { PARKED, TRAFFIC, DYN }

const NG := {"sport": 6, "coupe": 5, "sedan": 5, "hatch": 5, "wagon": 5, "suv": 6, "pickup": 5, "van": 5, "truck": 8, "bus": 6, "moto": 6, "police": 6}
const ELETRIC: Array[String] = ["aurora", "lumen", "bolha", "eletrica"]
const FWD: Array[String] = ["hatch", "sedan", "wagon", "van"]
const OFF: Array[String] = ["suv", "pickup"]
## maciez da carroceria: graus por m/s²
const SOFT := {"sport": 0.16, "coupe": 0.30, "sedan": 0.36, "hatch": 0.34, "wagon": 0.38, "suv": 0.46, "pickup": 0.48, "van": 0.52, "truck": 0.55, "bus": 0.60, "police": 0.30}
const PAINTS: Array[Color] = [Color("e8154f"), Color("0fb5ba"), Color("f7b11d"), Color("f2f0ea"), Color("15161a"), Color("5a2bd0"), Color("ff6a1f"), Color("2a63e8"), Color("9ba3ab"), Color("18794a"), Color("ff7ab0")]

var kind := "sedan"
var spec: Dictionary
var mode := M.PARKED
var vis: MeshInstance3D
var beams: MeshInstance3D
var pool: MeshInstance3D
var driver: Node3D            ## jogador ou null
var npc_driver := false       ## há um civil/policial ao volante
var is_cop := false
var is_boat := false
var is_moto := false
var is_air := false
var hd := false
var lift := 0.0               ## comando de subida (aeronaves)
var spool := 0.0              ## rotação do motor 0..1
var gun_cd := 0.0
var gun_side := 1.0
var by_pl := 0.0              ## segundos desde o último dano causado pelo jogador (regressivo)
var lean := 0.0
var hp := 100.0
var dead := false
var burn := 0.0
var lights := false
var siren := false
var mission_lock := false
# comandos
var throttle := 0.0
var steer := 0.0
var brake := 0.0
var hand := false
# estado
var spin := 0.0
var st := 0.0
var fwd_speed := 0.0
var grounded := 0
var air_time := 0.0
var slip := 0.0
var beta := 0.0               ## ângulo de derrapagem da carroceria (rad, + = traseira saindo à direita)
var gear := 1
var gears := 5                ## 1 = elétrico
var rpm := 0.0                ## 0..1
var shift_t := 0.0
var acc_l := Vector2.ZERO     ## aceleração filtrada: x lateral, y para a frente (m/s²)
var tilt := Vector3.ZERO      ## arfagem, -, rolagem da carroceria (só visual)
var wheelie := 0.0
var surf := 0                 ## 0 asfalto, 1 terra/grama, 2 areia
var assist := 1.0             ## 1 = controle de estabilidade completo
var _tilt_v := Vector3.ZERO
var _tv := 0.0
var _surf_t := 0.0
var _whl := Vector4.ZERO
var _pv := Vector3.ZERO
var _comp := PackedFloat32Array([0, 0, 0, 0])
var _flip := 0.0
var _cs: CollisionShape3D
var _cs2: CollisionShape3D
var driver_vis: HumanBody
# dados de tráfego (gerenciados por Traffic)
var path := PackedVector2Array()
var path_i := 0
var node_a := -1
var node_b := -1
var cruise := 11.0
var t_speed := 0.0
var stuck := 0.0
var panic := 0.0

func _init() -> void:
	collision_layer = 4
	collision_mask = 1 | 4 | 2
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	can_sleep = true
	vis = MeshInstance3D.new()
	vis.visibility_range_end = 300.0
	add_child(vis)
	beams = MeshInstance3D.new()
	beams.mesh = CarMesh.beams()
	beams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beams.visibility_range_end = 130.0
	add_child(beams)
	beams.set_instance_shader_parameter("beam_color", Color(1.0, 0.92, 0.72))
	beams.set_instance_shader_parameter("strength", 0.42)
	beams.set_instance_shader_parameter("night_only", 1.0)
	pool = MeshInstance3D.new()
	pool.mesh = Props.mesh.quad
	pool.material_override = Mats.m.pool_car
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.visibility_range_end = 130.0
	pool.scale = Vector3(7, 1, 15)
	pool.set_instance_shader_parameter("glow_color", Color(1.0, 0.86, 0.62, 0.42))
	add_child(pool)
	_cs = CollisionShape3D.new()
	_cs.shape = BoxShape3D.new()
	add_child(_cs)
	_cs2 = CollisionShape3D.new()
	_cs2.shape = BoxShape3D.new()
	add_child(_cs2)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.25
	pm.bounce = 0.12
	physics_material_override = pm
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.9
	linear_damp = 0.02

func setup(k: String, color := Color.TRANSPARENT) -> void:
	kind = k
	spec = CarMesh.SPECS[k]
	is_boat = spec.has("boat")
	is_cop = spec.has("police")
	is_air = spec.has("air")
	vis.visibility_range_end = 1500.0 if is_air else 300.0
	physics_material_override.friction = (0.5 if spec.has("heli") else 0.02) if is_air else 0.25
	vis.mesh = CarMesh.get_mesh(k)
	hd = false
	mass = spec.mass
	gears = 1 if kind in ELETRIC else NG.get(spec.fam, 5)
	var c := color if color.a > 0.0 else PAINTS[randi() % PAINTS.size()]
	if is_cop: c = Color("0c1230")
	vis.set_instance_shader_parameter("paint", c)
	vis.set_instance_shader_parameter("paint2", Color("f4f4f0"))
	var h: float = spec.get("roof", 1.3)
	var b: float = spec.get("belt", 1.0)
	(_cs.shape as BoxShape3D).size = Vector3(spec.w * 0.96, b - 0.30, spec.l * 0.97)
	_cs.position = Vector3(0, 0.30 + (b - 0.30) * 0.5, 0)
	(_cs2.shape as BoxShape3D).size = Vector3(spec.w * 0.7, h - b + 0.1, spec.l * 0.42)
	_cs2.position = Vector3(0, (h + b) * 0.5, 0.35)
	is_moto = spec.has("moto")
	if is_moto:
		(_cs.shape as BoxShape3D).size = Vector3(0.42, 0.62, spec.l * 0.92)
		_cs.position = Vector3(0, 0.62, 0)
		(_cs2.shape as BoxShape3D).size = Vector3(0.40, 0.5, 0.5)
		_cs2.position = Vector3(0, 1.1, 0.25)
	elif spec.has("big"):
		(_cs.shape as BoxShape3D).size = Vector3(spec.w * 0.98, spec.roof - 0.45, spec.l * 0.98)
		_cs.position = Vector3(0, 0.45 + (spec.roof - 0.45) * 0.5, 0)
		(_cs2.shape as BoxShape3D).size = Vector3(0.5, 0.3, 0.5)
		_cs2.position = Vector3(0, 1.2, 0)
	if is_air:
		(_cs.shape as BoxShape3D).size = Vector3(spec.w * 1.1, spec.roof * 0.72, spec.l * 0.72)
		_cs.position = Vector3(0, spec.roof * 0.36 + 0.02, -spec.l * 0.05)
		(_cs2.shape as BoxShape3D).size = Vector3(spec.w * 0.5, 0.6, spec.l * 0.3)
		_cs2.position = Vector3(0, spec.roof * 0.6, spec.l * 0.32)
	center_of_mass = Vector3(0, 0.38 if not is_moto else 0.30, 0.05) if not is_boat else Vector3(0, 0.1, 0.4)
	vis.transform = Transform3D.IDENTITY
	vis.set_instance_shader_parameter("whl", Vector4.ZERO)
	vis.set_instance_shader_parameter("tilt", Vector4.ZERO)
	beams.position = Vector3(0, spec.get("nose", 0.8) - 0.08, -spec.l * 0.5 - 0.02)
	beams.set_instance_shader_parameter("floor_h", beams.position.y)
	pool.position = Vector3(0, 0.07, -spec.l * 0.5 - 8.0)
	reset_state()

func set_hd(on: bool) -> bool: ## malha de perto; falso enquanto ainda está sendo montada
	if on == hd: return hd
	var m := CarMesh.hd(kind) if on else CarMesh.get_mesh(kind)
	if m == null: return false
	vis.mesh = m
	hd = on
	return hd

func reset_state() -> void:
	hp = 100.0
	dead = false
	burn = 0.0
	throttle = 0.0; steer = 0.0; brake = 0.0; hand = false
	siren = false; lights = false; npc_driver = false; driver = null; mission_lock = false
	lift = 0.0; spool = 0.0; gun_cd = 0.0; by_pl = 0.0
	panic = 0.0; stuck = 0.0; t_speed = 0.0; st = 0.0; _flip = 0.0
	gear = 1; rpm = 0.0; shift_t = 0.0; beta = 0.0; slip = 0.0; wheelie = 0.0; surf = 0; _surf_t = 0.0
	acc_l = Vector2.ZERO; tilt = Vector3.ZERO; _tilt_v = Vector3.ZERO; _whl = Vector4.ZERO
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_pv = Vector3.ZERO
	show_driver(false)
	_push_state()

func set_mode(m: M) -> void:
	if m == mode and freeze == (m != M.DYN): return
	var v := -global_basis.z * t_speed if mode == M.TRAFFIC else Vector3.ZERO
	mode = m
	freeze = m != M.DYN
	if m == M.DYN:
		sleeping = false
		linear_velocity = v
		_pv = v

func show_driver(v: bool, r: RandomNumberGenerator = null) -> void:
	if v and driver_vis == null:
		driver_vis = HumanBody.new()
		driver_vis.visibility_range_end = 60.0
		add_child(driver_vis)
	if driver_vis:
		driver_vis.visible = v
		if v:
			driver_vis.position = seat()
			if r: driver_vis.randomize_look(r)
			driver_vis.scale = Vector3.ONE * 0.92
			driver_vis.grips = grips()
			driver_vis.pose(1.0, seat_pose())

func seat() -> Vector3:
	if is_moto: return Vector3(0, 0.66 - (0.14 if "chopper" in spec.fl else 0.0), 0.34)
	if kind == "jet": return Vector3(0, 0.80, 0.45)
	if is_air: return Vector3(-0.22 * spec.w if spec.w > 1.5 else 0.0, spec.roof * 0.22, -spec.l * (0.17 if spec.has("heli") else 0.2))
	if is_boat: return Vector3(-0.45 * spec.w / 2.4, 0.98, 1.0 + spec.l * 0.5 - 3.6)
	if spec.has("big"): return Vector3(-spec.w * 0.24, 1.05, -spec.l * 0.5 + 0.95)
	return CarHD.seat_pos(spec)

## onde as mãos do condutor seguram (espaço do corpo sentado, escala 0,92); vazio = pose padrão
func grips() -> PackedVector3Array:
	var o := PackedVector3Array()
	var se := seat()
	if is_moto:
		var b := HDParts.bar_pos(spec)
		for sg: float in [-1.0, 1.0]:
			var p := Vector3(0.335 * sg, 0.045, 0.10)
			o.append((b + Vector3(p.x * cos(st) + p.z * sin(st), p.y, -p.x * sin(st) + p.z * cos(st)) - se) / 0.92)
	elif spec.get("open", false) and not is_boat and not is_air:
		var ax := Vector3(0, sin(0.42), cos(0.42))
		for sg: float in [-1.0, 1.0]:
			o.append((Vector3(0, 0.545, -0.50) + Basis(ax, clampf(st * 1.8, -1.0, 1.0)) * Vector3(0.17 * sg, 0.045, 0.02)) / 0.92)
	return o

func seat_pose() -> String:
	if is_moto or kind == "jet": return "ride"
	return "sitlow" if spec.get("open", false) and not is_boat and not is_air else "sit"

func door() -> Vector3:
	return global_transform * Vector3(-spec.w * 0.5 - 0.75, 0.2, 0.2)

func speed_kmh() -> float: return absf(fwd_speed) * 3.6

func _process(dt: float) -> void:
	if mode == M.PARKED and driver == null and burn <= 0.0 and not npc_driver:
		return
	fwd_speed = -global_basis.z.dot(linear_velocity) if mode == M.DYN else t_speed
	if is_air:
		spin = fmod(spin + spool * 23.0 * dt, TAU)
		fwd_speed = linear_velocity.length() * signf(fwd_speed)
	elif not is_boat: spin = fmod(spin - fwd_speed / spec.r * dt, TAU)
	var close := G.cam != null and G.cam.global_position.distance_squared_to(global_position) < 8100.0
	if is_moto:
		var tl := 0.0
		if mode == M.DYN and grounded > 0: tl = clampf(atan(angular_velocity.y * fwd_speed / 9.8), -0.92, 0.92)
		elif mode == M.TRAFFIC: tl = clampf(st * absf(fwd_speed) * 0.10, -0.45, 0.45)
		lean = lerpf(lean, tl, minf(dt * 7.0, 1.0))
		# empinada gira em torno do eixo de trás; freada forte, do da frente
		var ax: float = spec.zr if wheelie >= 0.0 else spec.zf
		var pv := Vector3(0, spec.r, ax)
		var bs := Basis(Vector3.BACK, lean) * Basis(Vector3.RIGHT, wheelie)
		vis.transform = Transform3D(bs, Vector3(0, spec.r, ax) - bs * pv) if absf(wheelie) > 0.002 else Transform3D(bs, Vector3.ZERO)
		var rd: Node3D = driver.vis if driver else driver_vis
		if rd and rd.get_parent() == self: rd.transform = vis.transform * Transform3D(Basis.from_scale(Vector3.ONE * 0.92), seat())
	elif not is_air and not is_boat and close: _body(dt)
	_push_state()
	var near := G.cam != null and G.cam.global_position.distance_squared_to(global_position) < 22500.0
	var on: bool = lights and not dead and near and not is_air and G.sky.night > 0.15
	beams.visible = on
	pool.visible = on and grounded > 0 or on and mode == M.TRAFFIC
	if hp < 32.0 and not dead and near: G.fx.smoke(global_transform * Vector3(0, 1.0, -spec.l * 0.36), hp < 12.0)
	if burn > 0.0:
		burn -= dt
		if burn <= 0.0 and not dead: explode()

func _push_state() -> void:
	vis.set_instance_shader_parameter("state", Vector4(spin, st, 1.0 if lights and not dead else 0.0, clampf(brake, 0.0, 1.0)))
	vis.set_instance_shader_parameter("fx", Vector4(1.0 if siren else 0.0, 1.0 if dead else clampf((70.0 - hp) / 100.0, 0.0, 0.7), 0.0, 1.0 if driver or npc_driver else 0.0))

## carroceria sobre molas: rola nas curvas, mergulha na freada e senta na arrancada. As rodas ficam no chão (shader)
func _body(dt: float) -> void:
	if mode == M.TRAFFIC:
		var al := (t_speed - _tv) / maxf(dt, 0.001)
		_tv = t_speed
		acc_l = acc_l.lerp(Vector2(-st * t_speed * t_speed * 0.22, clampf(al, -9.0, 6.0)), minf(dt * 5.0, 1.0))
	var so := deg_to_rad(SOFT.get(spec.fam, 0.34))
	var goal := Vector3(clampf(acc_l.y * so * 0.62, -0.075, 0.06), 0.0, clampf(acc_l.x * so, -0.11, 0.11))
	var n := 2 if dt > 0.02 else 1
	for i in n:
		var h := minf(dt, 0.05) / n
		_tilt_v += ((goal - tilt) * 130.0 - _tilt_v * 8.5) * h
		tilt += _tilt_v * h
	var pv := Vector3(0, spec.r, 0)
	var b := Basis.from_euler(Vector3(tilt.x, 0, tilt.z))
	vis.transform = Transform3D(b, pv - b * pv)
	if mode != M.DYN: _whl = _whl.lerp(Vector4.ZERO, minf(dt * 8.0, 1.0))
	vis.set_instance_shader_parameter("whl", _whl)
	vis.set_instance_shader_parameter("tilt", Vector4(tilt.x, spec.r, tilt.z, 0.0))

func _physics_process(dt: float) -> void:
	if mode != M.DYN: return
	by_pl -= dt
	if not is_air: # colisões empilhadas não catapultam carros
		var lv := linear_velocity
		if lv.y > 16.0: linear_velocity.y = 16.0
	if is_air:
		_fly(dt)
	elif is_boat:
		_boat(dt)
	else:
		_car(dt)
	var da := (linear_velocity - _pv) / dt
	acc_l = acc_l.lerp(Vector2(clampf(global_basis.x.dot(da), -16.0, 16.0), clampf(-global_basis.z.dot(da), -16.0, 16.0)), 0.14)
	var dv := (linear_velocity - _pv).length()
	if dv > 4.5 and _pv.length() > 3.0:
		damage((dv - 3.5) * (2.2 if driver == G.player else 3.0), false)
		G.fx.crash(global_position + Vector3.UP * 0.6, dv)
		if driver == G.player: G.vibrate(int(dv * 6.0))
		if driver == G.player and dv > 14.0: G.player.hurt((dv - 14.0) * 1.6, global_position)
	_pv = linear_velocity
	if dead or driver != null or npc_driver: return
	if linear_velocity.length_squared() < 0.05 and grounded >= 3 and spool <= 0.0: set_mode(M.PARKED)

## câmbio e motor: devolve a aceleração disponível (m/s²) com o pé no fundo
func _engine(dt: float, av: float, th: float, top: float) -> float:
	shift_t = maxf(shift_t - dt, 0.0)
	var t := 0.0
	if gears == 1: t = av / spec.top
	else:
		var hi: float = spec.top * 1.03 * pow(float(gear) / gears, 0.84)
		if av > hi * 0.96 and gear < gears and shift_t <= 0.0 and th > 0.1:
			gear += 1
			shift_t = 0.16
		elif gear > 1 and av < spec.top * 1.03 * pow(float(gear - 1) / gears, 0.84) * (0.80 if th > 0.8 else 0.66):
			gear -= 1
			shift_t = 0.07
		t = av / hi
	if hand and th > 0.3 and av < 4.0 or grounded == 0: t = maxf(t, th * 0.95)
	rpm = lerpf(rpm, clampf(t, 0.10, 1.04), minf(dt * 12.0, 1.0))
	var x := clampf(av / top, 0.0, 1.2)
	return spec.acc * maxf(1.0 - x * x, -0.4) * (0.74 + 0.26 * (1.0 - minf(x, 1.0))) * (0.5 if shift_t > 0.0 and gears > 1 else 1.0)

## tipo de piso sob o veículo, consultado poucas vezes por segundo
func _surface(dt: float) -> void:
	_surf_t -= dt
	if _surf_t > 0.0: return
	_surf_t = 0.22
	var p := Vector2(global_position.x, global_position.z)
	surf = 0
	if Terra.road_at(p).x < 9.5 or Terra.AIR.has_point(p): return
	var s := MapData.ring_s(p)
	if s < 16.0 and p.distance_to(MapData.HILL) > MapData.HILL_R: return
	if global_position.y > MapData.height(p.x, p.y) + 1.2: return # píer, rampa, viaduto
	surf = 2 if MapData.shore_d(p) > -70.0 else 1

func _car(dt: float) -> void:
	var up := global_basis.y
	var fw := -global_basis.z
	var rt := global_basis.x
	var ss := get_world_3d().direct_space_state
	var r: float = spec.r
	var rest := 0.42
	var speed := fw.dot(linear_velocity)
	var lat := rt.dot(linear_velocity)
	var av := absf(speed)
	_surface(dt)
	var off: bool = spec.fam in OFF or "dirt" in spec.fl or kind == "rally"
	var gk := 1.0 if surf == 0 else ((0.94 if off else 0.80) if surf == 1 else (0.88 if off else 0.70))
	var top: float = spec.top * (1.0 if surf == 0 else ((0.92 if off else 0.70) if surf == 1 else (0.80 if off else 0.52)))
	var ga: float = spec.grip * 9.8 * gk
	var lb: float = spec.zr - spec.zf
	beta = atan2(lat, maxf(av, 3.0)) if linear_velocity.length_squared() > 9.0 else 0.0
	# batente do volante = o que o pneu aguenta nessa velocidade, mais o ângulo de escorregamento
	var lock: float = minf(spec.steer, atan(lb * ga / maxf(speed * speed, 1.0)) + 0.105)
	var want: float = steer * lock
	# segurar o volante para dentro da curva com o pé embaixo mantém o carro de lado
	var hold := clampf(steer * signf(beta) * 1.6, 0.0, 1.0) * clampf(throttle * 1.6 - 0.6, 0.0, 1.0) * (0.0 if spec.has("big") else (0.4 if spec.fam in FWD else 1.0)) if absf(beta) > 0.16 and speed > 6.0 and not is_moto else 0.0
	if speed > 5.0 and absf(beta) > 0.07 and not is_moto: # contraesterço automático na derrapagem
		want = clampf(want - signf(beta) * (absf(beta) - 0.07) * (0.72 + 0.35 * hold) * assist, -spec.steer, spec.steer)
	st = move_toward(st, want, dt * lerpf(3.6, 1.5, clampf(av / 45.0, 0.0, 1.0)) * (1.5 if want * st < 0.0 or absf(want) < absf(st) else 1.0))
	var th := throttle if hp > 0.0 and not dead else 0.0
	var pw := _engine(dt, av, th, top)
	# pedais: para a frente, freio ou ré
	var drive := 0.0
	var brk := brake
	if th > 0.0:
		if speed < -1.0: brk = maxf(brk, th)
		else: drive = th * pw
	elif th < 0.0:
		if speed > 1.0: brk = maxf(brk, -th)
		elif speed > -minf(12.0, spec.top * 0.3): drive = th * spec.acc * 0.55
	var burnout := hand and th > 0.3 and av < 5.0 and not is_moto
	if burnout: drive *= 0.12
	grounded = 0
	slip = 0.0
	var avg := 0.0
	var wx: float = spec.w * 0.5 - 0.13 if not is_moto else 0.24
	var stat: float = mass * 9.8 / 4.0
	var fwd_d: bool = spec.fam in FWD
	var share := Vector2(0.9, 0.1) if fwd_d else (Vector2(0.4, 0.6) if off or spec.fam == "police" else Vector2(0.1, 0.9)) # tração: frente, trás
	for i in 4:
		var front := i < 2
		var lp := Vector3(wx if i % 2 == 0 else -wx, r + rest, spec.zf if front else spec.zr)
		var from := global_transform * lp
		var q := PhysicsRayQueryParameters3D.create(from, from - up * (rest + r + 0.12), 1)
		var hit := ss.intersect_ray(q)
		if hit.is_empty():
			_comp[i] = 0.0
			_whl[i] = lerpf(_whl[i], -0.10, 0.25)
			continue
		grounded += 1
		var d: float = from.distance_to(hit.position) - r
		var x := clampf(rest - d + 0.13, 0.0, 0.5)
		var cv := (x - _comp[i]) / dt if _comp[i] > 0.0 else 0.0
		_comp[i] = x
		_whl[i] = lerpf(_whl[i], clampf(x - 0.13, -0.10, 0.16), 0.6)
		avg += x
		var ks := stat / 0.13
		var load := maxf(ks * x + mass * 2.6 * clampf(cv, -4.0, 4.0), 0.0)
		load = minf(load, mass * 14.0)
		var rp := from - up * (d) - global_position
		apply_force(up * load, rp)
		if is_moto: continue # tratada em _two
		# base do pneu no plano do chão
		var n: Vector3 = hit.normal
		var wf := fw.rotated(up, st) if front else fw
		wf = (wf - n * wf.dot(n)).normalized()
		var wr := wf.cross(n).normalized()
		var pv := linear_velocity + angular_velocity.cross(rp - global_basis * center_of_mass)
		var vl := pv.dot(wr)
		var vf := absf(pv.dot(wf))
		var mu: float = ga * (1.0 if n.y > 0.7 else 0.5) * mass / 4.0 * clampf(lerpf(1.0, load / stat, 0.35), 0.4, 1.35)
		# longitudinal
		var fz := drive * mass * 0.5 * (share.x if front else share.y)
		var use := clampf(absf(fz) / (mu * (2.4 if front else 1.75)), 0.0, 0.72)
		var lock_r := hand and not front
		if lock_r: fz = -signf(speed) * minf(av * mass / 4.0 / dt * 0.3, mu * (0.50 if not burnout else 0.05))
		elif brk > 0.0: fz -= signf(speed) * minf(av * mass / 4.0 / dt * 0.3, brk * mu * (1.12 if front else 0.80))
		# curva do pneu: cresce, tem pico e cai suave quando escorrega
		var sa := absf(atan2(vl, maxf(vf, 3.0))) / (0.115 if front else 0.098)
		var cv_ := 2.0 * sa / (1.0 + sa * sa) if sa < 1.0 else lerpf(1.0, 0.80, smoothstep(1.0, 4.5, sa))
		var cap := mu * cv_ * sqrt(1.0 - use * use) * (0.46 if lock_r else 1.0) * (1.04 if front else lerpf(1.10, 0.80 if not fwd_d else 0.98, hold))
		var fl := -signf(vl) * minf(absf(vl) * mass / 4.0 / dt * 0.42, cap)
		if sa > 1.7 or lock_r: slip = maxf(slip, absf(vl) + (av * 0.35 if lock_r else 0.0))
		# aplica perto do CG em altura para não capotar à toa
		var ap := rp + up * 0.30
		apply_force(wr * fl, ap)
		apply_force(wf * fz, ap)
	if grounded >= 2:
		if is_moto: _two(dt, up, fw, rt, speed, lat, ga, drive, brk, lock)
		else:
			# estabilidade: a guinada segue o volante, mas o freio de mão solta a traseira
			var ref := clampf(speed * tan(st) / lb, -ga / maxf(av, 4.0), ga / maxf(av, 4.0))
			var rn := angular_velocity.dot(up)
			var k := (0.7 if hand else lerpf(4.2, 0.5, hold)) * assist
			angular_velocity += up * (ref - rn) * minf(k * dt, 1.0)
			if hand and speed > 5.0: angular_velocity += up * steer * dt * 1.9 * clampf(spec.grip, 0.9, 1.4) / maxf(lb / 2.6, 1.0) * clampf(1.3 - absf(beta) * 1.4, 0.0, 1.0)
			var lim := 0.52 if hand else lerpf(0.42, 0.56, hold)
			if hold > 0.0 and not hand: angular_velocity += up * signf(beta) * hold * clampf(0.52 - absf(beta), 0.0, 0.3) * dt * (15.0 if not fwd_d else 5.0)
			if absf(beta) > lim and speed > 2.0: angular_velocity += up * -signf(beta) * (absf(beta) - lim) * dt * (26.0 if hand else 16.0)
			# acelerador sustenta a derrapagem em vez de morrer de lado
			if absf(beta) > 0.18 and th > 0.2 and speed > 4.0:
				apply_central_force(linear_velocity.normalized() * th * mass * minf(absf(beta) * 7.0, 3.6) * clampf(1.0 - av / top, 0.0, 1.0))
		if burnout: slip = maxf(slip, 5.0 * th)
		elif th > 0.85 and speed > 0.3 and speed < 7.0 and spec.acc * th > 9.5: slip = maxf(slip, 3.0)
	# rolamento, freio-motor e excesso de velocidade
	var rr := 0.0
	if grounded > 0:
		if absf(th) < 0.05: rr = 0.5 + 2.4 * av / spec.top + (0.8 if surf > 0 else 0.0)
		if av > top: rr += (av - top) * 0.7
		if av < 0.6 and absf(th) < 0.05: rr = 3.0
	apply_central_force(-linear_velocity.normalized() * minf(rr, linear_velocity.length() / dt * 0.5) * mass)
	if is_moto: apply_torque(global_basis.x.cross(Vector3(global_basis.x.x, 0, global_basis.x.z).normalized()) * mass * 9.0 - angular_velocity.project(fw) * mass * 1.2)
	if grounded >= 2:
		air_time = 0.0
		apply_central_force(-up * av * mass * 0.05)
	else:
		air_time += dt
		# controle leve no ar e autoalinhamento
		var ax := up.cross(Vector3.UP)
		apply_torque(ax * mass * 2.6 + Vector3.UP * steer * mass * 0.6 - angular_velocity * mass * 0.5)
	if up.y < 0.35 and linear_velocity.length() < 3.0:
		_flip += dt
		if _flip > 1.6:
			_flip = 0.0
			var yaw := atan2(global_basis.z.x, global_basis.z.z)
			global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position + Vector3.UP * 1.0)
			linear_velocity = Vector3.ZERO
			angular_velocity = Vector3.ZERO
	else: _flip = 0.0
	_drown()

## duas rodas: a guinada segue o guidão até o limite de inclinação, sem rodopiar
func _two(dt: float, up: Vector3, fw: Vector3, rt: Vector3, speed: float, lat: float, ga: float, drive: float, brk: float, lock: float) -> void:
	var av := absf(speed)
	var slide := hand and absf(steer) > 0.25 and av > 5.0
	var lb: float = spec.zr - spec.zf
	var lim := ga * 0.92 / maxf(av, 2.5)
	var ref := clampf(speed * tan(st) / lb, -lim, lim)
	if slide: ref = steer * minf(2.3, 16.0 / maxf(av, 5.0) + 0.6)
	if absf(beta) > 0.45 and speed > 2.0: ref -= signf(beta) * (absf(beta) - 0.45) * 7.0
	var rn := angular_velocity.dot(up)
	angular_velocity += up * (ref - rn) * minf(dt * (9.0 if not slide else 5.0), 1.0)
	var cap := ga * mass * (0.42 if slide else 1.1)
	var fl := clampf(-lat * mass / dt * 0.30, -cap, cap)
	if slide: slip = maxf(slip, 3.2 + absf(lat))
	elif absf(fl) >= cap * 0.98: slip = maxf(slip, absf(lat))
	var fz := drive * mass
	if brk > 0.0: fz -= signf(speed) * minf(av * mass / dt * 0.3, brk * ga * 0.86 * mass)
	elif hand and not slide and drive <= 0.0: fz -= signf(speed) * minf(av * mass / dt * 0.3, ga * 0.45 * mass)
	apply_central_force(rt * fl + fw * fz)
	# empinar: freio de mão + acelerador em linha reta; motos fortes levantam sozinhas na arrancada
	var g := 0.0
	if speed > 1.5 and throttle > 0.6 and brk <= 0.0:
		if hand and not slide: g = 0.62
		elif spec.acc > 13.0 and speed < spec.top * 0.42: g = clampf((spec.acc - 12.0) * 0.028, 0.0, 0.17) * throttle
	elif brk > 0.7 and speed > 9.0 and spec.acc > 9.0: g = -0.10
	wheelie = lerpf(wheelie, g, minf(dt * (3.4 if absf(g) > absf(wheelie) else 5.0), 1.0))

func _drown() -> void:
	var wy := MapData.wave(global_position.x, global_position.z, G.time)
	if global_position.y < wy - 0.6 and MapData.shore_d(Vector2(global_position.x, global_position.z)) > -4.0:
		apply_central_force(Vector3.UP * mass * 7.0 - linear_velocity * mass * 1.6)
		if hp > 0.0 and not dead:
			hp = 0.0
			dead = true
			siren = false
			G.fx.splash(global_position, 3.0)
			if driver == G.player: G.player.exit_vehicle(true)

func altitude() -> float: return global_position.y - maxf(MapData.height(global_position.x, global_position.z), MapData.WATER_Y)

## voo assistido: a velocidade persegue o alvo e o corpo se inclina de acordo
func _fly(dt: float) -> void:
	var on := driver != null and not dead and hp > 0.0
	spool = move_toward(spool, 1.0 if on else 0.0, dt * (0.55 if on else 0.35))
	gun_cd -= dt
	var ss := get_world_3d().direct_space_state
	var o := global_position + Vector3.UP * 0.4
	var h := ss.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - Vector3.UP * 0.75, 1 | 4, [get_rid()]))
	grounded = 0 if h.is_empty() else 4
	var f := -global_basis.z
	var flat := Vector3(f.x, 0, f.z).normalized()
	var v := linear_velocity
	if dead or (not on and grounded == 0 and spool < 0.05):
		_drown()
		return
	var tp := 0.0 # inclinação, rolagem e guinada desejadas
	var tr := 0.0
	var ty := 0.0
	if spec.has("heli"):
		if spool > 0.75:
			var want: Vector3 = flat * throttle * spec.top * (1.0 if throttle > 0.0 else 0.45) + Vector3.UP * lift * (11.0 if lift > 0.0 else 9.0)
			if global_position.y > 1500.0: want.y = minf(want.y, 0.0)
			if grounded > 0 and lift <= 0.0: want = Vector3(0, -1, 0)
			if not on: want = Vector3(v.x * 0.9, -5.0, v.z * 0.9)
			var k := Vector3(0.55, 1.8, 0.55)
			apply_central_force((want - v) * k * mass + Vector3.UP * mass * 9.8)
			if grounded == 0:
				tp = -throttle * 0.30
				tr = steer * 0.32
				ty = steer * 1.35
		elif grounded == 0: apply_central_force(Vector3.UP * mass * 9.8 * spool)
	else:
		var sp := v.length() if grounded == 0 and f.dot(v) > 0.0 else maxf(f.dot(v), 0.0) # no ar a energia não se perde nas curvas
		var vt: float = spec.top * 0.36
		var air := clampf(sp / vt, 0.0, 1.0)
		var goal: float = (spec.top if throttle > 0.05 else (spec.top * 0.42 if throttle < -0.05 else maxf(sp, spec.top * 0.62))) if grounded == 0 else (spec.top if throttle > 0.05 else 0.0)
		var ac: float = spec.acc * spool * (1.0 if throttle >= -0.05 else 0.6)
		if on: sp = move_toward(sp, goal, dt * (ac if goal > sp else (7.0 if grounded > 0 else ac)))
		if grounded > 0 and throttle < -0.05 and sp < 1.0: sp = -3.0
		if grounded > 0 and not (lift > 0.0 and air > 0.95):
			v = flat * sp + Vector3.UP * minf(v.y, 0.5)
			ty = steer * clampf(sp / 9.0, -0.4, 1.0) * 0.8
		else:
			var dir := f
			if air < 0.95: dir = (f + Vector3.DOWN * (1.0 - air) * 1.4).normalized() # estol: o nariz cai
			v = v.lerp(dir * sp, minf(dt * 2.4, 1.0))
			if v.length() > 1.0: v = v.normalized() * sp
			tp = lift * 0.62 if air > 0.95 else -0.35
			if altitude() < spec.l * 0.6: tp = clampf(tp, -0.25, 0.16) # não raspa a cauda na decolagem
			if global_position.y > 2200.0: tp = minf(tp, 0.0)
			tr = steer * 0.95
			ty = steer * 0.75
			apply_central_force(Vector3.UP * mass * 9.8 * air)
		linear_velocity = v
	# controle de atitude: gira para a base alvo
	var yaw := atan2(global_basis.z.x, global_basis.z.z)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tp) * Basis(Vector3.BACK, tr)
	var q := (b * global_basis.inverse()).get_rotation_quaternion()
	var ang := q.get_angle()
	var ax := q.get_axis() if ang > 0.001 else Vector3.UP
	if ang > PI: ang -= TAU
	angular_velocity = angular_velocity.lerp(ax * ang * 3.2 + Vector3.UP * ty, minf(dt * 5.0, 1.0))
	if spool > 0.7 and altitude() < 6.0 and spec.has("heli") and Engine.get_physics_frames() % 5 == 0:
		var a := randf() * TAU
		G.fx.dust(Vector3(global_position.x + cos(a) * 4.0, global_position.y - altitude() + 0.3, global_position.z + sin(a) * 4.0), 1.6, Color(0.75, 0.70, 0.6, 0.22))
	_drown()

func _boat(dt: float) -> void:
	var up := global_basis.y
	var fw := -global_basis.z
	var speed := fw.dot(linear_velocity)
	st = move_toward(st, steer, dt * 3.0)
	grounded = 0
	var t: float = G.time
	for i in 4:
		var lp := Vector3((0.35 if i % 2 == 0 else -0.35) * spec.w, 0.0, (-0.33 if i < 2 else 0.36) * spec.l)
		var p := global_transform * lp
		var dep := MapData.wave(p.x, p.z, t) - p.y + 0.12
		if dep > 0.0:
			grounded += 1
			var pv := linear_velocity + angular_velocity.cross(p - global_transform * center_of_mass)
			apply_force(Vector3.UP * (minf(dep, 1.2) * mass * 9.8 / 4.0 / 0.32 - pv.y * mass * 1.1), p - global_position)
	if grounded > 0:
		var g := grounded / 4.0
		if not dead:
			apply_central_force(fw * throttle * spec.acc * mass * (1.0 if throttle > 0.0 else 0.45) * g * (1.0 if speed < spec.top else 0.0))
			apply_torque(Vector3.UP * st * mass * 5.2 * clampf(speed / 7.0, -0.6, 1.0) * g)
			apply_torque(fw * -st * mass * 2.4 * clampf(speed / 18.0, 0.0, 1.0)) # inclina na curva
			apply_torque(global_basis.x * mass * 1.1 * clampf(throttle, 0.0, 1.0)) # proa sobe
		var lat := global_basis.x.dot(linear_velocity)
		apply_central_force(-global_basis.x * lat * mass * 2.2 * g)
		apply_central_force(-linear_velocity * mass * (0.16 + brake * 0.9) * g)
		apply_torque(-angular_velocity * mass * 2.6 * g)
		if speed > 7.0 and driver == G.player: G.fx.wake(global_transform * Vector3(0, 0.0, spec.l * 0.5), speed)
	apply_torque(up.cross(Vector3.UP) * mass * 6.0)

func damage(d: float, bullet := true, by_player := false) -> void:
	if dead: return
	if mission_lock and by_player: d *= 0.4
	if by_player: by_pl = 12.0
	hp -= d * (0.55 if bullet else 1.0)
	if by_player and is_cop and G.police: G.police.crime("policial", global_position)
	if hp <= 0.0 and burn <= 0.0:
		hp = 0.5
		burn = 3.5

func hit(d: float, point: Vector3, dir: Vector3, by_player: bool) -> void:
	G.fx.spark(point, -dir)
	damage(d * 0.45, true, by_player)
	if by_player:
		if mode == M.TRAFFIC: panic = 8.0
		if npc_driver and is_cop: G.police.crime("policial", global_position)
	if mode == M.DYN: apply_impulse(dir * d * 6.0, point - global_position)

func explode() -> void:
	if dead: return
	dead = true
	hp = 0.0
	burn = 0.0
	siren = false
	lights = false
	npc_driver = false
	show_driver(false)
	set_mode(M.DYN)
	apply_central_impulse(Vector3.UP * mass * 5.5)
	apply_torque_impulse(Vector3(randf() - 0.5, 0, randf() - 0.5) * mass * 3.0)
	_push_state()
	var p := global_position
	if driver == G.player: G.player.exit_vehicle(true); G.player.hurt(130.0, p)
	G.fx.explosion(p + Vector3.UP, 7.0, by_pl > 0.0)

# ---------------------------------------------------------------- piloto automático (polícia, rivais)
var ai_rev := 0.0
var ai_stuck := 0.0

func ai_drive(target: Vector3, want: float, dt: float) -> void:
	var to := target - global_position
	to.y = 0.0
	var loc := global_basis.inverse() * to
	var ang := atan2(-loc.x, -loc.z)
	if ai_rev > 0.0:
		ai_rev -= dt
		throttle = -0.9
		steer = -signf(ang)
		brake = 0.0
		return
	steer = clampf(ang * 1.9, -1.0, 1.0)
	var lim := want * lerpf(1.0, 0.32, clampf(absf(ang) / 1.1, 0.0, 1.0))
	throttle = clampf((lim - fwd_speed) * 0.35, -1.0, 1.0)
	brake = 1.0 if throttle < -0.4 else 0.0
	hand = absf(ang) > 1.0 and fwd_speed > 13.0
	if want > 3.0 and absf(fwd_speed) < 1.2:
		ai_stuck += dt
		if ai_stuck > 1.6:
			ai_stuck = 0.0
			ai_rev = 1.3
	else: ai_stuck = 0.0
