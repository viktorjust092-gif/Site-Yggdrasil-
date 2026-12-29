class_name Player
extends CharacterBody3D
## Jogador em 3ª pessoa: a pé, nadando, mirando ou dirigindo; dono da câmera com SpringArm3D.

const WALK := 5.0
const SPRINT := 8.6
const CROUCH := 2.3
const GRAV := 16.0

var vis: HumanBody
var weapons: Weapons
var rig: Node3D
var arm: SpringArm3D
var cam: Camera3D
var yaw := 0.0
var pitch := -0.12
var hp := 100.0
var armor := 0.0
var vehicle: Vehicle
var aiming := false
var crouching := false
var swimming := false
var sprinting := false
var dead := false
var locked := false           ## trava de controle (cenas, prisão)
var speed := 0.0
var last_look := 0.0
var _coyote := 0.0
var _vy := 0.0
var _kick := 0.0
var _steer := 0.0
var cam_mode := 0             ## 0 perto, 1 longe, 2 capô ou cabine, 3 ponta da asa
var _orb := Vector2.ZERO      ## olhar em volta dentro da aeronave
var _cb := Basis.IDENTITY     ## orientação amortecida da câmera de voo
var rastro: Rastro
var _cam_off := Vector2.ZERO
var _drift_t := 0.0
var _drift_a := 0.0
var _shake := 0.0
var _step := 0.0
var _hurt_t := 0.0
var _enter_t := 0.0
var _fire_face := 0.0
var _prompt_t := 0.0
var _prompt: Dictionary = {}
var _skid := [Vector3.ZERO, Vector3.ZERO]
var _air_y := 0.0
var _jump_from := Vector3.ZERO
var _cs: CollisionShape3D
var chute: MeshInstance3D

static func _make_chute() -> MeshInstance3D:
	var b := MB.new()
	for i in 12: # velame em gomos coloridos
		var a := lerpf(-1.15, 1.15, i / 12.0)
		var e := lerpf(-1.15, 1.15, (i + 1) / 12.0)
		b.col = [Color("ff3d7f"), Color("ffd24a"), Color("19c8c4")][i % 3]
		var p0 := Vector3(sin(a) * 3.1, 2.6 + cos(a) * 3.1, 0)
		var p1 := Vector3(sin(e) * 3.1, 2.6 + cos(e) * 3.1, 0)
		var z := Vector3(0, 0, 1.0)
		var n := Vector3(sin((a + e) * 0.5), cos((a + e) * 0.5), 0)
		b.quad(p0 - z, p1 - z, p1 + z, p0 + z, n)
		b.quad(p0 - z - n * 0.14, p1 - z - n * 0.14, p1 + z - n * 0.14, p0 + z - n * 0.14, -n)
		if i % 3 == 0:
			b.col = Color(0.15, 0.15, 0.17)
			for s: float in [-0.9, 0.9]: b.tube(Vector3(signf(a) * 0.18, 1.45, 0), p0 + Vector3(0, 0, s), 0.012, 0.012, 4, false)
	var m := MeshInstance3D.new()
	m.mesh = b.commit(Mats.m.prop)
	m.visible = false
	return m

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	floor_max_angle = deg_to_rad(56)
	floor_snap_length = 0.35
	_cs = CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.32
	c.height = 1.76
	_cs.shape = c
	_cs.position.y = 0.89
	add_child(_cs)
	vis = HumanBody.new()
	vis.make_accessories()
	add_child(vis)
	apply_look()
	chute = _make_chute()
	vis.add_child(chute)
	weapons = Weapons.new(self)
	add_child(weapons)
	rig = Node3D.new()
	rig.top_level = true
	add_child(rig)
	arm = SpringArm3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.22
	arm.shape = sh
	arm.collision_mask = 1
	arm.margin = 0.08
	arm.spring_length = 4.2
	arm.add_excluded_object(get_rid())
	rig.add_child(arm)
	cam = Camera3D.new()
	cam.fov = 68.0
	cam.near = 0.12
	cam.far = 52000.0
	arm.add_child(cam)
	rastro = Rastro.new()
	add_child(rastro)

func apply_look() -> void:
	vis.apply_style(G.style)

func center() -> Vector3:
	if vehicle: return vehicle.global_position + Vector3.UP * 1.0
	return global_position + Vector3.UP * (0.75 if crouching else 1.15)

func is_down() -> bool: return dead

func vel() -> Vector3: return vehicle.linear_velocity if vehicle else velocity

func place(p: Vector3, y := 0.0) -> void:
	if vehicle: exit_vehicle(true)
	global_position = p
	velocity = Vector3.ZERO
	if chute: chute.visible = false
	yaw = y
	vis.rotation.y = y
	rig.global_position = p + Vector3.UP * 1.5

func look(d: Vector2) -> void:
	if locked: return
	var s: float = 0.0042 * G.opt.sens * ((0.55 if not weapons.w().has("zoom") else weapons.w().zoom / 75.0) if aiming else 1.0)
	if vehicle and vehicle.is_air:
		_orb = Vector2(wrapf(_orb.x - d.x * s, -PI, PI), clampf(_orb.y - d.y * s * (-1.0 if G.opt.invert_y else 1.0), -1.1, 1.2))
		last_look = G.time
		return
	yaw = wrapf(yaw - d.x * s, -PI, PI)
	pitch = clampf(pitch - d.y * s * (-1.0 if G.opt.invert_y else 1.0), -1.25, 0.85)
	last_look = G.time

func _unhandled_input(e: InputEvent) -> void:
	if not G.is_play(): return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: look(e.relative)
	elif e.is_action_pressed("weapon_next"): weapons.next(1)
	elif e.is_action_pressed("weapon_prev"): weapons.next(-1)

func _process(dt: float) -> void:
	if vehicle: _sit()
	if not G.is_play() and not dead: return
	var g := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if g.length() > 0.05: look(g * dt * 650.0)
	for i in 8:
		if Input.is_action_just_pressed("weapon_%d" % (i + 1)): weapons.select_slot(i)
	if Input.is_action_just_pressed("arsenal") and not dead: G.places.arsenal()
	if Input.is_action_just_pressed("camera") and vehicle:
		cam_mode = (cam_mode + 1) % (3 if not vehicle.is_air or vehicle.spec.has("heli") else 4)
		_orb = Vector2.ZERO
		G.hint.emit(["Câmera próxima", "Câmera distante", "Câmera no capô" if not vehicle.is_air else "Dentro da cabine", "Câmera na asa"][cam_mode])
	if not dead and not locked:
		if Input.is_action_just_pressed("reload"): weapons.start_reload()
		_prompt_t -= dt
		if _prompt_t <= 0.0:
			_prompt_t = 0.12
			_scan()
		if Input.is_action_just_pressed("interact") and _enter_t <= 0.0: _interact()
	_enter_t -= dt
	_hurt_t += dt
	if _hurt_t > 7.0 and hp < 50.0 and not dead: hp = minf(50.0, hp + dt * 4.0)
	if vehicle and vehicle.is_air: _camera_ar(dt)
	else: _camera(dt)
	_ambience()

func _physics_process(dt: float) -> void:
	if not G.is_play() and not dead: return
	var ctl := not dead and not locked
	aiming = ctl and Input.is_action_pressed("aim") and not swimming
	var fire := ctl and Input.is_action_pressed("fire")
	if vehicle:
		_drive(dt, ctl)
		weapons.gun.visible = false
		weapons.tick(dt, fire, weapons.drive_by())
		return
	weapons.gun.visible = weapons.cur > 0 and not swimming and not dead
	var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if ctl else Vector2.ZERO
	var b := Basis(Vector3.UP, yaw)
	var dir := b * Vector3(iv.x, 0, iv.y)
	var wy := MapData.wave(global_position.x, global_position.z, G.time)
	var off := MapData.shore_d(Vector2(global_position.x, global_position.z)) > -8.0
	var deep := off and wy - global_position.y > (1.15 if not swimming else 0.95)
	if deep != swimming:
		swimming = deep
		if deep:
			if velocity.y < -3.0: G.fx.splash(global_position, 1.4)
			crouching = false
	if swimming:
		sprinting = Input.is_action_pressed("sprint") and iv.length() > 0.1
		var sp := 5.4 if sprinting else 3.0
		velocity.x = lerpf(velocity.x, dir.x * sp, dt * 4.0)
		velocity.z = lerpf(velocity.z, dir.z * sp, dt * 4.0)
		velocity.y = lerpf(velocity.y, clampf((wy - 1.22 - global_position.y) * 5.0, -3.0, 3.0), dt * 6.0)
		speed = Vector2(velocity.x, velocity.z).length()
		if speed > 0.3: _face(atan2(-dir.x, -dir.z), dt * 5.0)
		vis.pose(dt, "swim" if not dead else "dead", speed)
		move_and_slide()
		weapons.tick(dt, false, false)
		return
	if ctl and Input.is_action_just_pressed("crouch"): crouching = not crouching
	sprinting = ctl and Input.is_action_pressed("sprint") and iv.length() > 0.3 and not aiming
	if sprinting: crouching = false
	var sp := CROUCH if crouching else (SPRINT if sprinting else (2.9 if aiming else WALK))
	var tv := dir * sp
	var ac := 12.0 if is_on_floor() else 2.6
	velocity.x = lerpf(velocity.x, tv.x, minf(dt * ac, 1.0))
	velocity.z = lerpf(velocity.z, tv.z, minf(dt * ac, 1.0))
	if is_on_floor():
		if _vy < -15.0: hurt((-_vy - 14.0) * 7.0, global_position)
		if _vy < -5.0: Sfx.ui("step", -6.0, 0.7)
		_coyote = 0.12
		velocity.y = -1.0
	else:
		_coyote -= dt
		velocity.y -= GRAV * dt
	if ctl and Input.is_action_just_pressed("jump") and _coyote > 0.0:
		velocity.y = 6.4
		_coyote = 0.0
		crouching = false
	if not is_on_floor() and velocity.y < -9.0 and ctl and Input.is_action_just_pressed("jump") and not chute.visible:
		chute.visible = true
		Sfx.ui("splash", -4.0, 0.6)
	if chute.visible:
		var cv := dir * 9.0 - vis.global_basis.z * 3.0
		velocity.x = lerpf(velocity.x, cv.x, dt * 2.0)
		velocity.z = lerpf(velocity.z, cv.z, dt * 2.0)
		velocity.y = move_toward(velocity.y, -4.6, dt * 40.0)
		if is_on_floor() or dead: chute.visible = false
	_vy = velocity.y
	move_and_slide()
	speed = Vector2(velocity.x, velocity.z).length()
	_fire_face = maxf(_fire_face - dt, 0.0)
	if fire: _fire_face = 0.9
	var armed: bool = weapons.w().modo != "melee"
	var shooting := (aiming or _fire_face > 0.0) and armed
	if aiming or _fire_face > 0.0: _face(yaw, dt * 18.0)
	elif iv.length() > 0.1: _face(atan2(-dir.x, -dir.z), dt * 11.0)
	weapons.tick(dt, fire, not dead)
	# pose
	if dead: vis.pose(dt, "dead")
	elif weapons.punch_t > 0.0 and weapons.w().modo == "melee": vis.pose(dt, "punch", speed, 0.0, 1.0 - weapons.punch_t)
	elif shooting: vis.pose(dt, "aim2" if weapons.w().two else "aim1", speed, pitch, 1.0 if crouching else 0.0)
	elif not is_on_floor() and _coyote <= 0.0: vis.pose(dt, "air")
	elif crouching: vis.pose(dt, "crouch", speed)
	else: vis.pose(dt, "move", speed)
	_step += speed * dt
	if _step > (2.3 if sprinting else 1.7) and is_on_floor():
		_step = 0.0
		Sfx.ui("step", -20.0 if crouching else -13.0, randf_range(0.85, 1.15))
		if sprinting and MapData.district(Vector2(global_position.x, global_position.z)) == MapData.D.PRAIA: G.fx.dust(global_position, 0.6, Color(0.9, 0.78, 0.56, 0.35))
	if global_position.y < -26.0: _rescue()

## caiu fora do mundo: volta para a rua mais próxima
func _rescue() -> void:
	var r: Vector2 = MapData.nearest_road(Vector2(global_position.x, global_position.z))[0]
	place(Vector3(r.x, MapData.road_y(r) + 1.0, r.y))

func _face(y: float, f: float) -> void:
	vis.rotation.y = lerp_angle(vis.rotation.y, y, minf(f, 1.0))

# ---------------------------------------------------------------- veículo
func _drive(dt: float, ctl: bool) -> void:
	var v := vehicle
	global_position = v.global_position + Vector3.UP * 0.2
	var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if ctl else Vector2.ZERO
	if ctl and G.touch_ui and G.touch_ui.visible and G.touch_ui.drive_axis() != 0.0: iv.y = -G.touch_ui.drive_axis()
	if v.is_air:
		_fly(v, iv, ctl)
		return
	v.throttle = clampf(-iv.y * 1.3, -1.0, 1.0)
	# volante com resposta progressiva: fino no centro, cheio na ponta; mais calmo em alta velocidade
	var sx := -iv.x
	if G.touch_ui and G.touch_ui.visible and ctl: sx = -G.touch_ui.steer_axis(iv.x)
	sx = signf(sx) * pow(absf(sx), 1.45) * clampf(G.opt.steer_k, 0.5, 1.6)
	var fast := clampf(absf(v.fwd_speed) / 50.0, 0.0, 1.0)
	var ks := lerpf(9.0, 3.6, fast) * (1.8 if absf(sx) < absf(_steer) or sx * _steer < 0.0 else 1.0)
	_steer = move_toward(_steer, clampf(sx, -1.0, 1.0), dt * ks)
	v.steer = _steer
	v.assist = [0.35, 1.0][int(G.opt.assist)]
	v.hand = ctl and Input.is_action_pressed("handbrake")
	v.brake = 1.0 if (v.throttle < -0.1 and v.fwd_speed > 1.0) or v.hand else 0.0
	if ctl and Input.is_action_just_pressed("headlights"): v.lights = not v.lights
	if ctl and Input.is_action_just_pressed("horn"):
		if v.is_cop: v.siren = not v.siren
		else:
			Sfx.play("horn", v.global_position, 0.0, 0.85 if v.mass > 2000.0 else 1.0)
			G.pop.alarm(v.global_position, 9.0, false)
	if ctl and Input.is_action_just_pressed("radio"): G.hint.emit(Sfx.next_station())
	vis.grips = v.grips()
	vis.pose(dt, v.seat_pose(), 0.0, 0.0, clampf(v.st / 0.35, -1.0, 1.0))
	if not v.is_boat: _style(v, dt)
	# derrapagem: marcas e fumaça
	if not v.is_boat:
		var sk := v.slip > 2.6 and v.grounded >= 2
		Sfx.loop("skid", clampf((v.slip - 2.0) * 0.16, 0.0, 0.7) if v.grounded >= 2 and v.surf == 0 else 0.0, 0.9 + v.slip * 0.02)
		for i in 2:
			var p := v.global_transform * Vector3((-1 if i == 0 else 1) * (v.spec.w * 0.5 - 0.13), 0.0, v.spec.zr)
			if sk:
				if _skid[i] != Vector3.ZERO and v.surf == 0: G.fx.skid(_skid[i], p)
				if randf() < 0.35: G.fx.dust(p, 1.2, Color(0.8, 0.8, 0.82, 0.30) if v.surf == 0 else Color(0.62, 0.50, 0.36, 0.34))
				_skid[i] = p
			else: _skid[i] = Vector3.ZERO
		# salto cinematográfico
		if v.grounded == 0:
			if v.air_time < 0.05: _jump_from = v.global_position
			_air_y = maxf(_air_y, v.air_time)
		elif _air_y > 0.0:
			var dist := Vector2(v.global_position.x - _jump_from.x, v.global_position.z - _jump_from.z).length()
			if _air_y > 1.1 and dist > 18.0:
				G.stats.jumps += 1
				G.add_money(int(dist * 4.0))
				G.say("SALTO INSANO!", "%.0f m  •  %.1f s no ar  •  +$%d" % [dist, _air_y, int(dist * 4.0)])
				if G.secret_sys: G.secret_sys.on_jump(_jump_from, dist)
			_air_y = 0.0

## manobras com estilo rendem trocado: derrapagem longa e empinada
func _style(v: Vehicle, dt: float) -> void:
	var on := false
	var a := 0.0
	if v.is_moto:
		on = v.wheelie > 0.3 and v.fwd_speed > 6.0
		a = rad_to_deg(v.wheelie)
	else:
		on = absf(v.beta) > 0.26 and v.linear_velocity.length() > 8.0 and v.grounded >= 3
		a = rad_to_deg(absf(v.beta))
	if on:
		_drift_t += dt
		_drift_a = maxf(_drift_a, a)
	elif _drift_t > 0.0:
		_drift_t -= dt * 3.0 if _drift_t < 1.6 else 0.0
		if _drift_t >= 1.6:
			var m := int(_drift_t * (18.0 + _drift_a * 0.5))
			G.add_money(m)
			G.hint.emit("%s  %.1f s  •  %d°  •  +$%d" % ["EMPINADA" if v.is_moto else "DERRAPAGEM", _drift_t, int(_drift_a), m])
			_drift_t = 0.0
		if _drift_t <= 0.0:
			_drift_t = 0.0
			_drift_a = 0.0

## Avião: W/S mexem na manete, A/D inclinam, espaço e C (ou as setas) puxam e empurram o nariz, Shift libera as manobras.
## Helicóptero: W/S avançam, A/D giram, espaço sobe, C desce, Shift desliza de lado.
func _fly(v: Vehicle, iv: Vector2, ctl: bool) -> void:
	var o := v.voo
	var dn := Input.get_action_strength("handbrake") - Input.get_action_strength("crouch") if ctl else 0.0
	var man := -iv.y
	var inv := -1.0 if G.opt.manche_inv else 1.0
	var t: TouchUi = G.touch_ui if G.touch_ui and G.touch_ui.visible else null
	if v.spec.has("plane") and ctl:
		var setas := float(Input.is_physical_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_DOWN))
		if t and (t.stick != Vector2.ZERO or t.drive_axis() != 0.0):
			dn += -t.stick.y * inv
			man = t.drive_axis()
		elif setas != 0.0:
			dn += setas * inv
			man = float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
		elif absf(Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)) > 0.2 or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER) or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER):
			dn += -Input.get_joy_axis(0, JOY_AXIS_LEFT_Y) * inv
			man = float(Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER)) - float(Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER))
	var fino := func(x: float) -> float: return signf(x) * pow(minf(absf(x), 1.0), 1.4)
	o.manete = clampf(man, -1.0, 1.0)
	o.nariz = fino.call(dn)
	o.rola = fino.call(-iv.x)
	var sh := ctl and Input.is_action_pressed("sprint")
	o.manobra = sh and v.spec.has("plane")
	o.lado = sh and v.spec.has("heli")
	if ctl and Input.is_action_just_pressed("radio"): G.hint.emit(Sfx.next_station())
	if ctl and Input.is_action_just_pressed("headlights"): v.lights = not v.lights
	if ctl and Input.is_action_just_pressed("horn"):
		if v.spec.has("acro"):
			rastro.fumaca = not rastro.fumaca
			G.hint.emit("Fumaça de show ligada" if rastro.fumaca else "Fumaça de show desligada")
		elif v.kind == "helico_pm": v.siren = not v.siren
	vis.pose(1.0 / 60.0, v.seat_pose(), 0.0, 0.0, o.rola)
	if v.spec.has("armed") and ctl and Input.is_action_pressed("fire") and v.gun_cd <= 0.0:
		v.gun_cd = 0.55
		v.gun_side = -v.gun_side
		var cab: Vector3 = {"caca": Vector3(2.45, 1.1, 0.4), "asa": Vector3(1.0, 1.0, -1.6)}.get(v.kind, Vector3(v.spec.w * 0.8, 0.75, -1.6))
		var p := v.global_transform * Vector3(cab.x * v.gun_side, cab.y, cab.z)
		var d := -v.global_basis.z if v.spec.has("plane") else (weapons._aim_point(600.0) - p).normalized()
		weapons.fire_projectile(MISSIL, p, d * (150.0 + v.linear_velocity.length()))
		Sfx.play("boom", p, -6.0, 1.9)
		G.pop.alarm(p, 60.0, true)

const MISSIL := {id = "missil", dmg = 180.0, fl = {raio = "8.5", vel = "150"}}

func enter_vehicle(v: Vehicle) -> void:
	var occupied := v.npc_driver
	if occupied:
		G.pop.eject_driver(v)
		G.police.crime("roubo_viatura" if v.is_cop else "roubo", v.global_position)
	elif not v.mission_lock and v.get_meta("owned", false) == false and not v.get_meta("livre", false):
		if v.is_cop: G.police.crime("roubo_viatura", v.global_position)
		elif G.pop.witness(v.global_position, 22.0): G.police.crime("roubo", v.global_position)
	if not v.has_meta("stolen"):
		v.set_meta("stolen", true)
		G.stats.stolen += 1
	G.traffic.release(v)
	v.npc_driver = false
	v.driver = self
	v.lights = G.sky.night > 0.2
	v.set_mode(Vehicle.M.DYN)
	vehicle = v
	arm.add_excluded_object(v.get_rid())
	_cs.disabled = true
	v.show_driver(false)
	reparent_vis(true)
	_enter_t = 0.6
	crouching = false
	aiming = false
	velocity = Vector3.ZERO
	yaw = v.global_rotation.y
	last_look = -10.0
	_steer = 0.0
	_cam_off = Vector2.ZERO
	if v.is_air:
		_cb = v.global_basis.orthonormalized()
		_orb = Vector2.ZERO
		if cam_mode == 3: cam_mode = 0
		rastro.liga(v)
		if not G.owned.has("dica_voo_" + ("h" if v.spec.has("heli") else "a")):
			G.owned["dica_voo_" + ("h" if v.spec.has("heli") else "a")] = true
			var tq: bool = G.touch_ui and G.touch_ui.visible
			if v.spec.has("heli"): G.say("HELICÓPTERO", "SOBE e DESCE controlam a altura, o joystick avança e gira" if tq else "Espaço sobe, C desce, W e S avançam, A e D giram")
			else: G.say("DECOLAGEM", "Segure ACELERA até correr na pista e leve o joystick para cima" if tq else "Segure W até correr na pista e aperte espaço para subir")
	_drift_t = 0.0
	Sfx.play("crash", v.global_position, -14.0, 1.9)
	if G.missions: G.missions.on_enter(v)
	G.hud.car_name()

func reparent_vis(inside: bool) -> void:
	vis.top_level = inside
	if inside: _sit()
	else: vis.transform = Transform3D.IDENTITY

func _sit() -> void: ## acompanha o banco (e a inclinação das motos) sem trocar de pai
	vis.global_transform = vehicle.vis.global_transform * Transform3D(Basis.from_scale(Vector3.ONE * 0.92), vehicle.seat())

func exit_vehicle(forced := false) -> void:
	var v := vehicle
	if v == null: return
	if not forced and v.linear_velocity.length() > 14.0 and not (v.is_air and v.grounded == 0):
		G.hint.emit("Reduza a velocidade para sair")
		return
	reparent_vis(false)
	vis.visible = true
	if v.is_air:
		yaw = v.global_rotation.y
		pitch = -0.12
		cam_mode = mini(cam_mode, 1)
		rastro.desliga()
	vehicle = null
	v.driver = null
	v.throttle = 0.0; v.steer = 0.0; v.brake = 0.4; v.hand = true
	if not v.is_boat: v.lights = false
	arm.remove_excluded_object(v.get_rid())
	_cs.disabled = false
	var p := v.door()
	# tenta esquerda, direita, topo
	var ss := get_world_3d().direct_space_state
	for c: Vector3 in [v.door(), v.global_transform * Vector3(v.spec.w * 0.5 + 0.75, 0.2, 0.2), v.global_position + Vector3.UP * 2.0]:
		var q := PhysicsRayQueryParameters3D.create(v.global_position + Vector3.UP * 1.0, c + Vector3.UP * 0.8, 1 | 4, [v.get_rid()])
		p = c
		if ss.intersect_ray(q).is_empty(): break
	p.y = maxf(p.y, MapData.height(p.x, p.z) + 0.1)
	global_position = p
	velocity = v.linear_velocity * 0.4
	velocity.y = 1.0
	if v.is_air and v.grounded == 0: G.hint.emit("Aperte PULO no ar para abrir o paraquedas")
	vis.rotation.y = v.global_rotation.y
	_enter_t = 0.5
	for q: String in ["engine", "rotor", "helice", "turbina", "alarme"]: Sfx.loop(q, 0.0)
	Sfx.loop("skid", 0.0)
	Sfx.loop("music", 0.0)
	G.traffic.adopt(v)
	if G.missions: G.missions.on_exit(v)

# ---------------------------------------------------------------- interação
func _scan() -> void:
	_prompt = {}
	if vehicle:
		if vehicle.linear_velocity.length() < 2.0 and G.missions: _prompt = G.missions.prompt_at(global_position, true)
	else:
		if G.missions: _prompt = G.missions.prompt_at(global_position, false)
		if _prompt.is_empty() and G.secret_sys: _prompt = G.secret_sys.prompt_at(global_position)
		if _prompt.is_empty():
			var v: Vehicle = G.traffic.nearest(global_position, 3.4)
			if v: _prompt = {text = ("Roubar " if v.npc_driver else "Entrar: ") + v.spec.nome, call = enter_vehicle.bind(v)}
	G.hud.prompt(_prompt.get("text", ""))

func _interact() -> void:
	_scan()
	if not _prompt.is_empty(): (_prompt.call as Callable).call()
	elif vehicle: exit_vehicle()

# ---------------------------------------------------------------- dano
func hurt(d: float, _from: Vector3) -> void:
	if dead or not G.is_play(): return
	if vehicle: d *= 0.45
	_hurt_t = 0.0
	var a := minf(armor, d * 0.75)
	armor -= a
	hp -= d - a
	vis.hit_flash()
	G.hud.hurt_flash(clampf(d / 25.0, 0.25, 1.0))
	G.vibrate(40)
	if hp <= 0.0:
		hp = 0.0
		dead = true
		if vehicle: exit_vehicle(true)
		G.main.game_over("wasted")

## chamado por tiros de NPC
func hit(d: float, point: Vector3, dir: Vector3, _bp := false) -> void:
	if weapons.w().fl.has("luz") and not vehicle and randf() < 0.65: # sabre rebate tiros
		weapons.punch_t = maxf(weapons.punch_t, 0.55)
		G.fx.zap(center() + vis.global_basis.z * -0.7, Weapons.SABRE_CORES[G.owned.get("sabre_cor", 0)])
		Sfx.play("sabre", center(), -4.0, 1.5)
		return
	G.fx.hit_person(point, dir)
	hurt(d, point - dir * 10.0)

func revive(p: Vector3) -> void:
	dead = false
	locked = false
	hp = 100.0
	armor = 0.0
	swimming = false
	place(p)

func kick(k: float) -> void:
	_kick += k
	yaw += deg_to_rad(randf_range(-0.3, 0.3) * k)

func shake(s: float) -> void: _shake = maxf(_shake, s)

# ---------------------------------------------------------------- câmera e som ambiente
func _camera(dt: float) -> void:
	var tp: Vector3
	var ln: float
	var fov := 68.0
	var side := 0.0
	var roll := 0.0
	if vehicle:
		var v := vehicle
		var s := v.linear_velocity.length()
		var hood := cam_mode == 2 and not v.is_air and not aiming
		var far := 1.45 if cam_mode == 1 else 1.0
		var vf := -v.global_basis.z
		if hood:
			var hz: float = v.spec.get("c0", -v.spec.l * 0.2) if not v.spec.has("big") else -v.spec.l * 0.5
			tp = v.vis.global_transform * (Vector3(0, v.spec.get("belt", 1.0) + 0.34, hz - 0.25) if not v.is_moto else Vector3(0, 1.32, -0.35))
			ln = 0.0
			fov = lerpf(72.0, 88.0, clampf(s / 55.0, 0.0, 1.0))
		else:
			tp = v.global_position + Vector3.UP * maxf(1.7 if not v.is_boat else 2.3, v.spec.roof * 0.98) * lerpf(1.0, far, 0.5)
			ln = (5.4 + s * 0.028 + (2.6 if v.is_boat else (4.0 if v.is_air else 0.0)) + maxf(v.spec.l - 4.8, 0.0) * 0.85) * far
			fov = lerpf(66.0, 86.0, pow(clampf(s / 55.0, 0.0, 1.0), 1.15))
			# a câmera fica para trás na arrancada e chega perto na freada
			_cam_off = _cam_off.lerp(Vector2(clampf(v.acc_l.y * 0.055, -0.55, 0.75), clampf(v.angular_velocity.y * s * 0.016, -0.55, 0.55)), minf(dt * 3.2, 1.0))
			if not v.is_air: ln += _cam_off.x
		if aiming:
			ln = 4.2
			fov = 55.0
		elif G.time - last_look > (1.4 if not hood else 0.5) and (s > 2.0 or hood):
			var back := v.fwd_speed < -2.0 and not hood
			var ty := atan2(-vf.x, -vf.z) + (PI if back else 0.0)
			var k := lerpf(2.4, 5.2, clampf(s / 38.0, 0.0, 1.0))
			if not v.is_air and not hood and not back:
				# olha para onde o carro vai: mistura nariz, trajetória da derrapagem e a curva que vem
				if s > 5.0: ty -= clampf(v.beta, -0.9, 0.9) * 0.55
				ty += clampf(v.angular_velocity.y * 0.20, -0.24, 0.24)
			if hood: k = 16.0
			yaw = lerp_angle(yaw, ty, minf(dt * k, 1.0))
			var sl := asin(clampf(vf.y, -0.7, 0.7)) * (1.0 if not back else -1.0) if not v.is_air else 0.0
			pitch = lerpf(pitch, (-0.13 if not hood else -0.03) * (1.0 if cam_mode != 1 else 1.4) + sl * (0.75 if not hood else 1.0), minf(dt * (2.4 if not hood else 14.0), 1.0))
		if hood:
			rig.global_position = tp
			roll = v.vis.global_rotation.z * 0.6
		else: # vertical macia: a câmera ignora lombadas
			var y := lerpf(rig.global_position.y, tp.y, minf(dt * (11.0 + absf(v.linear_velocity.y) * 1.2), 1.0))
			if absf(y - tp.y) > 4.0 or v.is_air: y = tp.y
			rig.global_position = Vector3(tp.x, y, tp.z)
		if s > 30.0 and not v.is_air and v.grounded > 0: # vibração de alta velocidade
			var am := (s - 30.0) * 0.00042
			cam.h_offset = sin(G.time * 47.0) * am + sin(G.time * 31.3) * am * 0.7
			cam.v_offset = cos(G.time * 53.0) * am
		elif _shake <= 0.0:
			cam.h_offset = 0.0
			cam.v_offset = 0.0
	else:
		tp = global_position + Vector3.UP * (1.05 if crouching else (1.45 if not swimming else 1.75))
		if dead: tp = global_position + Vector3.UP * 0.8
		ln = 2.1 if aiming else (4.6 if sprinting else 3.9)
		side = 0.82 if aiming else 0.32
		fov = weapons.w().get("zoom", 50.0) if aiming else (74.0 if sprinting else 68.0)
		if aiming: tp.y += 0.24
		rig.global_position = Vector3(lerpf(rig.global_position.x, tp.x, minf(dt * 24.0, 1.0)), lerpf(rig.global_position.y, tp.y, minf(dt * 14.0, 1.0)), lerpf(rig.global_position.z, tp.z, minf(dt * 24.0, 1.0)))
		if rig.global_position.distance_to(tp) > 6.0: rig.global_position = tp
	_kick = lerpf(_kick, 0.0, minf(dt * 9.0, 1.0))
	pitch = clampf(pitch + deg_to_rad(_kick) * dt * 5.0, -1.25, 0.85)
	arm.position.x = 0.0
	rig.rotation = Vector3(0, yaw, 0)
	arm.rotation = Vector3(pitch, 0, roll)
	arm.position = Vector3(lerpf(arm.position.x, side, 1.0), 0, 0)
	arm.spring_length = lerpf(arm.spring_length, ln, minf(dt * 9.0, 1.0)) if ln > 0.0 else 0.0
	cam.fov = lerpf(cam.fov, fov, minf(dt * 8.0, 1.0))
	# plano próximo o mais longe possível: a precisão de profundidade ao longe depende só dele
	var alto := rig.global_position.y - MapData.height(rig.global_position.x, rig.global_position.z)
	cam.near = 1.0 if vehicle and vehicle.is_air else (0.5 if alto > 90.0 else (0.25 if vehicle and cam_mode != 2 else 0.12))
	cam.far = G.alcance()
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - dt * 1.7)
		cam.h_offset = randf_range(-1, 1) * _shake * 0.22
		cam.v_offset = randf_range(-1, 1) * _shake * 0.22

## Câmera de voo: persegue a orientação inteira da aeronave (não vira do avesso no looping), inclina junto e abre com a velocidade.
func _camera_ar(dt: float) -> void:
	var v := vehicle
	var o := v.voo
	var b := v.global_basis.orthonormalized()
	var f := -b.z
	var V := v.linear_velocity
	var s := V.length()
	var heli: bool = v.spec.has("heli")
	if G.time - last_look > 1.6: _orb = _orb.lerp(Vector2.ZERO, minf(dt * 3.0, 1.0))
	var olhar := Basis(Vector3.UP, _orb.x) * Basis(Vector3.RIGHT, _orb.y)
	var dentro := cam_mode == 2
	vis.visible = not dentro
	arm.position = Vector3.ZERO
	arm.rotation = Vector3.ZERO
	var fov := lerpf(66.0, 84.0, clampf(s / 130.0, 0.0, 1.0)) + 5.0 * o.fogo
	if dentro:
		var vb := v.vis.global_transform.orthonormalized()
		var olho: Vector3 = AirMesh.ASSENTO[v.kind] + Vector3(0, AirMesh.OLHO + (0.62 if v.kind == "bis" else 0.0), 0.02)
		rig.global_transform = Transform3D(vb.basis * Basis(Vector3.UP, _orb.x) * Basis(Vector3.RIGHT, _orb.y * 0.8 - 0.05), vb * olho)
		arm.spring_length = 0.0
		fov = 76.0
		cam.near = 0.2
	elif cam_mode == 3:
		var pt: Vector3 = AirMesh.info[v.kind].pontas[0] * Vector3(0.96, 1.0, 1.0) + Vector3(0, 0.55, 0.5)
		rig.global_transform = Transform3D(b * Basis(Vector3.UP, -0.62) * olhar * Basis(Vector3.RIGHT, -0.10), v.vis.global_transform * pt)
		arm.spring_length = 0.0
		fov = 72.0
		cam.near = 0.25
	else:
		var dir := f if s < 6.0 else f.lerp(V / s, 0.30).normalized()
		if heli:
			var ch := Vector3(f.x, 0, f.z).normalized()
			dir = (ch + Vector3.UP * clampf(V.y * 0.012, -0.30, 0.20)).normalized()
		var wu := lerpf(0.0 if heli else 0.30, 1.0, o.livre)
		wu = maxf(wu, smoothstep(0.75, 0.96, absf(dir.y)))
		var up := Vector3.UP.lerp(b.y, wu)
		if b.y.y < 0.0 and o.livre < 0.5: up = _cb.y.lerp(Vector3.UP, 0.5) # desvirando
		up -= dir * up.dot(dir)
		if up.length_squared() < 0.0004: up = _cb.y - dir * _cb.y.dot(dir)
		up = up.normalized()
		_cb = _cb.orthonormalized().slerp(Basis(dir.cross(up), up, -dir), 1.0 - exp(-dt * lerpf(3.2, 6.5, clampf(s / 90.0 + o.livre * 0.4, 0.0, 1.0))))
		var longe := 1.55 if cam_mode == 1 else 1.0
		var env: float = float(v.spec.voo[4]) if not heli else float(v.spec.l) * 0.5
		var ln: float = (v.spec.l * 0.78 + env * 0.55 + 2.6 + s * 0.022) * longe
		_cam_off = _cam_off.lerp(Vector2(clampf(v.acc_l.y * 0.12, -1.2, 1.6), 0.0), minf(dt * 2.4, 1.0))
		rig.global_transform = Transform3D(_cb * olhar * Basis(Vector3.RIGHT, -0.15), v.global_position + b.y * (float(v.spec.roof) * 0.55) + _cb.y * (0.5 + v.spec.l * 0.045) * longe)
		arm.spring_length = lerpf(arm.spring_length, ln + _cam_off.x, minf(dt * 6.0, 1.0))
		cam.near = 1.0
	yaw = atan2(b.z.x, b.z.z)
	pitch = -0.12
	cam.fov = lerpf(cam.fov, fov, minf(dt * 5.0, 1.0))
	cam.far = G.alcance()
	var tr := o.estol * 0.10 + clampf(s - 60.0, 0.0, 130.0) * 0.00035 * clampf(1.4 - o.alt / 90.0, 0.25, 1.0) + maxf(o.carga - 3.0, 0.0) * 0.006 + (clampf(s / 40.0, 0.0, 1.0) * 0.012 if o.solo and not heli else 0.0)
	cam.h_offset = (sin(G.time * 41.0) + sin(G.time * 67.0) * 0.6) * tr * 0.5
	cam.v_offset = (cos(G.time * 53.0) + sin(G.time * 37.0) * 0.7) * tr
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - dt * 1.7)
		cam.h_offset += randf_range(-1, 1) * _shake * 0.22
		cam.v_offset += randf_range(-1, 1) * _shake * 0.22

func _ambience() -> void:
	var p := cam.global_position
	var sd := MapData.shore_d(Vector2(p.x, p.z))
	Sfx.loop("sea", clampf(1.0 - absf(sd) / 170.0, 0.0, 1.0) * 0.55 if sd < 0.0 else 0.5)
	var h := clampf(p.y / 60.0, 0.0, 1.0)
	var sp := vel().length()
	Sfx.loop("wind", clampf(0.10 + h * 0.5 + sp / 60.0, 0.0, 0.8), 0.8 + sp * 0.015)
	if vehicle and vehicle.is_air:
		var heli: bool = vehicle.spec.has("heli")
		var o := vehicle.voo
		var sq := vehicle.spool
		var ab := 0.62 if cam_mode == 2 else 1.0 # a cabine abafa
		Sfx.loop("rotor", sq * 0.85 * ab if heli else 0.0, 0.8 + sq * 0.35 + absf(o.carga - 1.0) * 0.05)
		var pq := clampf(pow(1200.0 / vehicle.mass, 0.16), 0.55, 1.35)
		var jato: bool = vehicle.spec.has("jet")
		Sfx.loop("helice", sq * (0.30 + 0.45 * o.gas) * ab if not heli and not jato else 0.0, pq * (0.42 + 0.40 * sq + 0.42 * o.gas + clampf(sp / float(vehicle.spec.top), 0.0, 1.2) * 0.20))
		Sfx.loop("turbina", sq * (0.28 + 0.42 * o.gas + 0.30 * o.fogo) * ab if jato else (sq * 0.10 if heli else 0.0), (0.45 + 0.35 * sq + 0.45 * o.gas) * (0.85 if vehicle.spec.has("big") else 1.0))
		Sfx.loop("alarme", 0.45 if o.estol > 0.35 or o.aviso == "SUBA!" else 0.0, 1.0 if o.estol > 0.35 else 1.35)
		Sfx.loop("music", 0.42 if Sfx.station < 2 else 0.0)
	elif vehicle and not vehicle.dead:
		var th: float = absf(vehicle.throttle)
		var cut := 0.45 if vehicle.shift_t > 0.0 and vehicle.gears > 1 else 1.0
		if vehicle.is_boat: Sfx.loop("engine", 0.34 + th * 0.30, 0.7 + sp / vehicle.spec.top * 0.7 + th * 0.2)
		else:
			var base := 0.62 if vehicle.spec.fam in ["coupe", "truck", "bus"] else (0.95 if vehicle.is_moto else 0.78)
			if vehicle.gears == 1: Sfx.loop("engine", (0.10 + th * 0.16 + vehicle.rpm * 0.1), 1.6 + vehicle.rpm * 2.0) # elétrico: zunido
			else: Sfx.loop("engine", (0.30 + th * 0.32) * cut, base * (0.72 + vehicle.rpm * 1.15) + th * 0.08)
		Sfx.loop("music", 0.42 if Sfx.station < 2 else 0.0)
	Sfx.loop("siren", 0.8 if vehicle and vehicle.siren else (0.9 if G.police.siren_pos != Vector3.INF else 0.0), 1.0, vehicle.global_position if vehicle and vehicle.siren else (G.police.siren_pos if G.police.siren_pos != Vector3.INF else p))
