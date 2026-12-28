class_name Vehicle
extends RigidBody3D
## Veículo arcade: suspensão por 4 raycasts, pneus com aderência limitada e três modos.
## TRAFFIC = cinemático (guiado por Traffic), PARKED = congelado, DYN = física completa.

enum M { PARKED, TRAFFIC, DYN }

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
var _pv := Vector3.ZERO
var _comp := PackedFloat32Array([0, 0, 0, 0])
var _flip := 0.0
var _susp := 0.0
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
	angular_damp = 1.6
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
	vis.position = Vector3.ZERO
	vis.rotation = Vector3.ZERO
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
	if is_moto:
		var tl := clampf(-steer * absf(fwd_speed) * 0.035, -0.62, 0.62) if mode == M.DYN else 0.0
		lean = lerpf(lean, tl if grounded > 0 or mode != M.DYN else 0.0, minf(dt * 6.0, 1.0))
		vis.rotation.z = lean
		var rd: Node3D = driver.vis if driver else driver_vis
		if rd and rd.get_parent() == self:
			var sp := seat()
			rd.position = Vector3(sin(-lean) * sp.y, cos(lean) * sp.y, sp.z)
			rd.rotation.z = lean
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
	vis.set_instance_shader_parameter("fx", Vector4(1.0 if siren else 0.0, 1.0 if dead else clampf((70.0 - hp) / 100.0, 0.0, 0.7), _susp, 1.0 if driver or npc_driver else 0.0))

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
	var dv := (linear_velocity - _pv).length()
	if dv > 4.5 and _pv.length() > 3.0:
		damage((dv - 3.5) * (2.2 if driver == G.player else 3.0), false)
		G.fx.crash(global_position + Vector3.UP * 0.6, dv)
		if driver == G.player: G.vibrate(int(dv * 6.0))
		if driver == G.player and dv > 14.0: G.player.hurt((dv - 14.0) * 1.6, global_position)
	_pv = linear_velocity
	if dead or driver != null or npc_driver: return
	if linear_velocity.length_squared() < 0.05 and grounded >= 3 and spool <= 0.0: set_mode(M.PARKED)

func _car(dt: float) -> void:
	var up := global_basis.y
	var fw := -global_basis.z
	var rt := global_basis.x
	var ss := get_world_3d().direct_space_state
	var r: float = spec.r
	var rest := 0.42
	var speed := fw.dot(linear_velocity)
	# esterço reduz com a velocidade
	var ms: float = spec.steer * lerpf(1.0, 0.26, clampf(absf(speed) / 42.0, 0.0, 1.0))
	st = move_toward(st, steer * ms, dt * (3.2 if absf(steer) > 0.05 else 4.5))
	grounded = 0
	slip = 0.0
	var avg := 0.0
	var wx: float = spec.w * 0.5 - 0.13 if not is_moto else 0.30
	for i in 4:
		var front := i < 2
		var lp := Vector3(wx if i % 2 == 0 else -wx, r + rest, spec.zf if front else spec.zr)
		var from := global_transform * lp
		var q := PhysicsRayQueryParameters3D.create(from, from - up * (rest + r + 0.12), 1)
		var hit := ss.intersect_ray(q)
		if hit.is_empty():
			_comp[i] = 0.0
			continue
		grounded += 1
		var d: float = from.distance_to(hit.position) - r
		var x := clampf(rest - d + 0.13, 0.0, 0.5)
		var cv := (x - _comp[i]) / dt if _comp[i] > 0.0 else 0.0
		_comp[i] = x
		avg += x
		var ks := mass * 9.8 / 4.0 / 0.13
		var load := maxf(ks * x + mass * 2.6 * clampf(cv, -4.0, 4.0), 0.0)
		load = minf(load, mass * 14.0)
		var rp := from - up * (d) - global_position
		apply_force(up * load, rp)
		# base do pneu no plano do chão
		var n: Vector3 = hit.normal
		var wf := fw.rotated(up, st) if front else fw
		wf = (wf - n * wf.dot(n)).normalized()
		var wr := wf.cross(n).normalized()
		var pv := linear_velocity + angular_velocity.cross(rp - global_basis * center_of_mass)
		var vl := pv.dot(wr)
		var gr: float = spec.grip * (0.42 if hand and not front else 1.0) * (1.0 if n.y > 0.7 else 0.5)
		var maxf_ := gr * mass * 9.8 / 4.0 * 1.15
		var fl := clampf(-vl * mass / 4.0 / dt * 0.42, -maxf_, maxf_)
		slip = maxf(slip, absf(vl) if absf(fl) >= maxf_ * 0.98 else 0.0)
		var fz := 0.0
		if not dead and hp > 0.0:
			var tl: float = 1.0 - clampf(absf(speed) / spec.top, 0.0, 1.0)
			if throttle > 0.0: fz += throttle * spec.acc * mass / 4.0 * (0.25 + 0.75 * tl) * (1.0 if speed < spec.top else 0.0) * (1.6 if speed < 0.0 else 1.0)
			elif throttle < 0.0:
				if speed > 1.5: fz += throttle * mass * 15.0 / 4.0
				else: fz += throttle * spec.acc * 0.6 * mass / 4.0 * (1.0 if speed > -11.0 else 0.0)
		fz -= signf(speed) * minf(absf(speed) * mass / 4.0 / dt * 0.3, brake * mass * 14.0 / 4.0 + (mass * 4.5 / 4.0 if hand and not front else 0.0))
		if absf(throttle) < 0.05: fz -= clampf(speed, -1.0, 1.0) * mass * 0.9 / 4.0
		# aplica perto do CG em altura para não capotar à toa
		var ap := rp + up * 0.30
		apply_force(wr * fl, ap)
		apply_force(wf * fz, ap)
	_susp = lerpf(_susp, clampf(0.13 - avg / 4.0, -0.10, 0.10) * 0.0, 0.2)
	apply_central_force(-linear_velocity * linear_velocity.length() * 0.0016 * mass * clampf(3000.0 / mass, 0.2, 1.0))
	if is_moto: apply_torque(global_basis.x.cross(Vector3(global_basis.x.x, 0, global_basis.x.z).normalized()) * mass * 9.0 - angular_velocity.project(fw) * mass * 1.2)
	if grounded >= 2:
		air_time = 0.0
		apply_central_force(-up * absf(speed) * mass * 0.05)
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
