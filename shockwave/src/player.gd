class_name Player extends CharacterBody3D
var w
var cam: Camera3D
var gunm: MeshInstance3D
var handm: MeshInstance3D
var torch: SpotLight3D
var col: CollisionShape3D
var yaw := 0.0
var pitch := 0.0
var crouch := false
var look := Vector2.ZERO     # acumulado pelo toque/mouse
var stick := Vector2.ZERO    # analogico virtual
var t_fire := 0.0
var t_reload := 0.0
var t_power := 0.0
var t_hold := 0.0
var holding := false
var t_shield := 0.0
var t_inv := 0.0
var dome := 0.0
var zoom := false
var kick := 0.0
var sway := Vector2.ZERO
var bob := 0.0
var stepd := 0.0
var held: Node3D
var rail: Array = []
var rail_t := 0.0
var rail_dir := 1.0
var fall_v := 0.0
var alive := true
var t_melee := 0.0
var second_used := false
var focus: Node3D            # interativo na mira
var shake_ := 0.0
var fx_boost := 0.0
var air_jump := 0.0
var push_v := Vector3.ZERO

func _ready() -> void:
	collision_layer = 2; collision_mask = 1 | 4 | 8; floor_snap_length = .4
	col = CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = .38; c.height = 1.75; col.shape = c; col.position.y = .875; add_child(col)
	cam = Camera3D.new(); cam.position.y = 1.62; cam.near = .04; cam.far = 170; add_child(cam); cam.current = true
	var mt := Kit.mat_dyn(6.0); mt.set_shader_parameter("amb", Vector3.ONE * .4); gunm = MeshInstance3D.new(); gunm.material_override = mt; cam.add_child(gunm); gunm.scale = Vector3.ONE * .74; handm = MeshInstance3D.new(); handm.mesh = Models.hand(); handm.material_override = mt; cam.add_child(handm); handm.scale = Vector3.ONE * .72
	torch = SpotLight3D.new(); torch.light_color = Color(1, .9, .72); torch.light_energy = 1.7; torch.spot_range = 22; torch.spot_angle = 34; torch.position = Vector3(.2, -.1, 0); cam.add_child(torch)
	equip(G.s.cw)
func eye() -> Vector3: return global_position + Vector3.UP * (1.05 if crouch else 1.6)
func fwd() -> Vector3: return -cam.global_basis.z
func W() -> Dictionary: return DB.WEAPONS[G.s.cw]
func equip(id: String) -> void:
	if not G.s.w.has(id): return
	G.s.cw = id; t_reload = 0; t_fire = .25; zoom = false; gunm.mesh = Models.gun(id); sway.y = -1.2; G.changed.emit()
func cycle(dirn := 1) -> void:
	var have := DB.WORDER.filter(func(x): return G.s.w.has(x)); equip(have[(have.find(G.s.cw) + dirn + have.size()) % have.size()]); Snd.play("ui")
func cycle_p(dirn := 1) -> void:
	var have := DB.PORDER.filter(func(x): return G.s.p.has(x)); G.s.cp = have[(have.find(G.s.cp) + dirn + have.size()) % have.size()]; Snd.play("ui"); G.changed.emit()
func cycle_ammo() -> void:
	var id: String = G.s.cw
	if id == "gancho": return
	for i in 3:
		var n: int = (G.s.w[id].sel + 1 + i) % 3
		if n != G.s.w[id].sel and G.s.ammo[id][n] > 0:
			G.s.ammo[id][G.s.w[id].sel] += G.s.w[id].mag; G.s.w[id].mag = 0; G.s.w[id].sel = n; reload(); G.toast.emit(W().ammo[n]); return
	G.toast.emit("Sem outra munição"); Snd.play("deny")

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: look += e.relative * .0022
	elif e is InputEventMouseButton and e.pressed and not G.touch:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: cycle(-1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: cycle(1)

func _physics_process(dt: float) -> void:
	if not alive: return
	var js := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if js.length() > .15: look += js * js.length() * dt * 2.6
	var z := cam.fov / float(G.opt.fov)
	yaw -= look.x * G.opt.sens * z; pitch = clampf(pitch - look.y * G.opt.sens * z * (-1 if G.opt.invert else 1), -1.45, 1.45); sway = sway.lerp(look * -6, minf(1, dt * 9)); look = Vector2.ZERO
	rotation.y = yaw
	kick = lerpf(kick, 0, minf(1, dt * 9)); shake_ = maxf(0, shake_ - dt * 1.6)
	cam.rotation = Vector3(pitch + kick * .02 + randf_range(-1, 1) * shake_ * .02, randf_range(-1, 1) * shake_ * .02, -sway.x * .01)
	for t in ["t_fire", "t_power", "t_shield", "t_inv", "t_melee", "fx_boost"]: set(t, get(t) - dt)
	if dome > 0: dome -= dt
	_move(dt); _view(dt); _guns(dt); _powers(dt); _regen(dt); _focus()

func _move(dt: float) -> void:
	if not rail.is_empty(): _ride(dt); return
	var i := Input.get_vector("esq", "dir", "frente", "tras") + stick; i = i.limit_length(1)
	var jl := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if jl.length() > .2: i = (i + jl).limit_length(1)
	var run := (Input.is_action_pressed("correr") or stick.length() > .97 and stick.y < -.8) and i.y < -.3 and not crouch and not zoom
	var sp := (7.6 if run else 5.3) * (1.0 + attr("speed")) * (.5 if crouch else 1.0) * (.55 if zoom else 1.0) * (.75 if is_instance_valid(held) else 1.0)
	var wish := (global_basis * Vector3(i.x, 0, i.y)) * sp
	var acc := 11.0 if is_on_floor() else 3.5
	push_v = push_v.lerp(Vector3.ZERO, minf(1, dt * 3))
	velocity.x = lerpf(velocity.x, wish.x + push_v.x, minf(1, dt * acc)); velocity.z = lerpf(velocity.z, wish.z + push_v.z, minf(1, dt * acc))
	if is_on_floor():
		if fall_v < -13 and attr("jump") <= 0: damage((-fall_v - 13) * 4, "queda", null)
		if fall_v < -8:
			Snd.play("step", 4)
			for e in w.foes_near(global_position, 3.2): e.hurt(-fall_v * 3, "fisico", e.mid(), false, self); e.push((e.global_position - global_position).normalized() * 7 + Vector3.UP * 3)
		fall_v = 0
		if Input.is_action_just_pressed("pular"): velocity.y = 6.6 * (1.0 + attr("jump")); set_crouch(false)
	else: velocity.y -= 17 * dt; fall_v = velocity.y
	if Input.is_action_just_pressed("agachar"): set_crouch(not crouch)
	move_and_slide()
	var v := Vector2(velocity.x, velocity.z).length()
	if is_on_floor(): bob += v * dt * 1.7; stepd += v * dt
	if stepd > 2.3: stepd = 0; Snd.play("step", -13 if crouch else -6)
	if global_position.y < -30: global_position = w.last_safe; velocity = Vector3.ZERO; damage(10, "queda", null)
func set_crouch(on: bool) -> void:
	if not on and crouch and w.ray(global_position + Vector3.UP * .9, global_position + Vector3.UP * 1.85, 1, self): return
	crouch = on; col.shape.height = 1.1 if on else 1.75; col.position.y = col.shape.height / 2
func shove(v: Vector3) -> void: push_v = Vector3(v.x, 0, v.z); velocity.y = v.y
## cabos magneticos
func try_rail() -> bool:
	for pts in w.dist.cables:
		var b := -1; var bd := 9.0
		for i in pts.size():
			var ds: float = pts[i].distance_to(global_position)
			if ds < bd: bd = ds; b = i
		if b >= 0:
			rail = pts; rail_t = b; var d: Vector3 = pts[(b + 1) % pts.size()] - pts[b]; rail_dir = 1.0 if d.dot(fwd()) > 0 else -1.0
			FX.line(eye(), pts[b], Color(.4, .9, 1), .03, .2); Snd.play("harpoon"); set_crouch(false); return true
	return false
func _ride(dt: float) -> void:
	var n := rail.size(); var i := int(floor(rail_t)); var a: Vector3 = rail[posmod(i, n)]; var b: Vector3 = rail[posmod(i + 1, n)]
	rail_t += rail_dir * dt * 13.0 / maxf(.5, a.distance_to(b)); var p := a.lerp(b, rail_t - i) - Vector3.UP * 2.0
	var o := global_position; global_position = global_position.lerp(p, minf(1, dt * 12)); velocity = (global_position - o) / dt; fall_v = 0
	if fmod(rail_t, .5) < dt * 6: Snd.play("step", -12, 2)
	if Input.is_action_just_pressed("agachar"): rail_dir *= -1
	if Input.is_action_just_pressed("pular") or Input.is_action_just_pressed("usar"): rail = []; velocity = fwd() * 11 + Vector3.UP * 4; push_v = Vector3(velocity.x, 0, velocity.z); fx_boost = 2.0

func attr(k: String) -> float: return G.attr(k)
func _view(dt: float) -> void:
	cam.position.y = lerpf(cam.position.y, (.95 if crouch else 1.62) + sin(bob) * .03, minf(1, dt * 12))
	var tf: float = W().get("zoom", 55.0) if zoom else G.opt.fov; cam.fov = lerpf(cam.fov, tf, minf(1, dt * 10))
	sway.y = lerpf(sway.y, 0, minf(1, dt * 7)); var rl := sin(clampf(t_reload, 0, 1) * PI) * .16
	var g := Vector3(.205 + sin(bob * .5) * .008, -.165 + sin(bob) * .006 - rl + sway.y * .12, -.385 + kick * .02)
	if G.s.cw == "gancho": g = Vector3(.27, -.235 + sway.y * .1, -.5); gunm.rotation = Vector3(-.3 - maxf(0, t_fire) * 3.4, .3 - maxf(0, t_fire) * 1.2, .15)
	else: gunm.rotation = Vector3(kick * .05 - rl * 2 + sway.y * .4, .04 + sway.x * .02, rl)
	if zoom: g = Vector3(0, -.07, -.36)
	gunm.position = gunm.position.lerp(g, minf(1, dt * 16)); gunm.visible = not (zoom and W().get("zoom", 55.0) < 30)
	var cast := clampf(t_power * 2.5, 0, 1); handm.position = handm.position.lerp(Vector3(-.29, -.27 + cast * .12 + sin(bob * .5 + 1) * .008, -.42 - cast * .14), minf(1, dt * 14)); handm.rotation = Vector3(.2 + cast * .8, -.15, .1); handm.visible = not zoom
	if Engine.get_physics_frames() % 12 == 0:
		var l: Color = w.dist.light_at(global_position); var am := Vector3(l.r, l.g, l.b) * .55 + Vector3.ONE * .16; gunm.material_override.set_shader_parameter("amb", am)
		if is_on_floor(): w.last_safe = global_position
func _regen(dt: float) -> void:
	if t_shield <= 0 and G.s.shield < G.max_shield():
		if G.s.shield <= 0: Snd.play("shield", -10, 1.4)
		G.s.shield = minf(G.max_shield(), G.s.shield + dt * 22)
	if attr("regen") > 0: G.s.charge = minf(G.max_charge(), G.s.charge + attr("regen") * dt)
	if G.s.charge < 14: G.s.charge = minf(14.0, G.s.charge + dt * .9) # nunca trava num objeto de Centelha

## ---- armas
func _guns(dt: float) -> void:
	if Input.is_action_just_pressed("arma+"): cycle()
	if Input.is_action_just_pressed("municao"): cycle_ammo()
	if Input.is_action_just_pressed("mirar"): zoom = not zoom and G.s.cw != "gancho"
	if Input.is_action_just_pressed("golpe"): melee()
	if t_reload > 0:
		t_reload -= dt * (1.0 + attr("reload")) / 1.5
		if t_reload <= 0: _load()
		return
	if Input.is_action_just_pressed("recarregar"): reload()
	var W_ := W(); var hold := Input.is_action_pressed("atirar") if W_.get("auto", false) else Input.is_action_just_pressed("atirar") or (Input.is_action_pressed("atirar") and G.touch)
	if hold and t_fire <= 0: fire()
func reload() -> void:
	var id: String = G.s.cw
	if id == "gancho" or t_reload > 0 or G.s.w[id].mag >= G.mag_size(id): return
	if G.s.ammo[id][G.s.w[id].sel] <= 0: return
	t_reload = 1; zoom = false; Snd.play("reload")
func _load() -> void:
	var id: String = G.s.cw; var g: Dictionary = G.s.w[id]; var n := mini(G.mag_size(id) - int(g.mag), G.s.ammo[id][g.sel]); g.mag += n; G.s.ammo[id][g.sel] -= n; t_reload = 0; G.changed.emit()
func aim(rng_: float) -> Vector3:
	# ajuda de mira no toque: puxa o tiro para o alvo mais proximo do centro
	if not (G.touch and G.opt.assist): return fwd()
	var b := fwd(); var best := .9965
	for e in get_tree().get_nodes_in_group("foe"):
		if e.t_charm > 0 or e.hacked or not e.angry: continue
		for q in [e.mid(), Vector3(e.global_position.x, e.head_y(), e.global_position.z)]:
			var v: Vector3 = q - cam.global_position
			if v.length() > rng_: continue
			var c := v.normalized().dot(fwd())
			if c > best and w.clear(cam.global_position, q): best = c; b = v.normalized()
	return b
func dmg_of(id: String) -> float: return float(DB.WEAPONS[id].dmg) * (1.0 + .2 * int(G.s.w[id].up.get("dano", 0))) * (1.0 + attr("gun")) * (1.0 + .1 * (G.s.volta - 1))
func is_crit(id: String) -> bool: return randf() < .03 + attr("crit") + .1 * int(G.s.w[id].up.get("foco", 0))
func melee() -> void:
	if t_melee > 0: return
	t_melee = .5; sway.y = -.7; Snd.play("swing"); _swing(18.0 * (1 + attr("melee")))
func _swing(d: float) -> void:
	var hit: Dictionary = w.ray(cam.global_position, cam.global_position + fwd() * 3.1, 1 | 4 | 8, self); var e = hit.collider if hit else null
	if not (e and e.has_method("hurt")):
		for q in w.foes_near(cam.global_position + fwd() * 1.5, 2.0):
			if (q.mid() - cam.global_position).normalized().dot(fwd()) > .6: e = q; hit = {position = q.mid()}; break
	if e and e.has_method("hurt"):
		var k := 3.0 if e is Enemy and (e.t_stun > 0 or e.st == "ronda") else 1.0
		e.hurt(d * k, "fisico", hit.position, k > 1, self); Snd.play("hit"); kick = 1
		if e is Enemy: e.push(fwd() * 4)
		if attr("leech") > 0: heal(attr("leech"))
	elif hit: Snd.play("metal", -6); FX.bits(hit.position, Color(1, .8, .4), 5)
func fire() -> void:
	var id: String = G.s.cw; var X := W(); var g: Dictionary = G.s.w[id]; t_fire = float(X.rate) / (1.0 + .12 * int(g.up.get("cadencia", 0)))
	if id == "gancho": Snd.play("swing"); _swing(dmg_of(id) * (1 + attr("melee"))); return
	if g.mag <= 0:
		if G.s.ammo[id][g.sel] > 0: reload()
		else:
			Snd.play("empty"); t_fire = .3
			for i in 3:
				if G.s.ammo[id][i] > 0: cycle_ammo(); return
		return
	g.mag -= 1; G.changed.emit(); kick = minf(5, kick + float(X.rec)); pitch += float(X.rec) * .006; Snd.play(X.snd)
	var el: String = X.el[g.sel]; var from := cam.global_position; var mz := gunm.global_position - cam.global_basis.z * .5 + cam.global_basis.y * .04; var a := aim(X.range); var kc: Color = {"fisico": Color(1, .85, .5), "perfura": Color(1, 1, .8), "choque": Color(.4, .85, 1), "fogo": Color(1, .5, .15), "gelo": Color(.65, .95, 1), "explosao": Color(1, .6, .2)}[el]
	if X.mode != "cone": FX.flash(mz, kc, 2.2, 9, .07); FX.burst(mz, kc, .13, .06)
	w.noise(global_position, 22)
	match String(X.mode):
		"ray":
			for i in X.pel:
				var sp := deg_to_rad(X.spread) * (.5 if zoom or crouch else 1.0); var d := a.rotated(cam.global_basis.x, randf_range(-sp, sp)).rotated(cam.global_basis.y, randf_range(-sp, sp))
				var h: Dictionary = w.ray(from, from + d * float(X.range), 1 | 4 | 8, self); var e: Vector3 = h.position if h else from + d * float(X.range)
				if i % 3 == 0: FX.line(mz, e, kc, .012, .06)
				if h: _impact(h, dmg_of(id), el, id)
		"rail":
			var ex := [self]; var p := from; var end := from + a * float(X.range)
			for i in 7:
				var h: Dictionary = w.ray(p, end, 1 | 4 | 8, ex)
				if not h: break
				if h.collider.has_method("hurt"): _impact(h, dmg_of(id), el, id); ex.append(h.collider); p = h.position
				else: end = h.position; break
			FX.line(mz, end, Color(.4, .95, 1), .06, .3); w.shake(.25)
		"chain":
			var cur: Vector3 = mz; var done := []; var nx = null; var h: Dictionary = w.ray(from, from + a * float(X.range), 1 | 4 | 8, self)
			if h and h.collider is Enemy: nx = h.collider
			else:
				var bb := .86
				for e in w.foes_near(from + a * 9, 12):
					var c: float = (e.mid() - from).normalized().dot(a)
					if c > bb and w.clear(from, e.mid()): bb = c; nx = e
			if nx == null: FX.line(mz, h.position if h else from + a * 14, kc, .02, .1, true)
			for i in 4:
				if nx == null: break
				FX.line(cur, nx.mid(), kc, .03, .12, true); nx.hurt(dmg_of(id) * pow(.75, i), el, nx.mid(), is_crit(id), self); done.append(nx); cur = nx.mid(); var best = null; var bd := 7.0
				for e in w.foes_near(cur, 7):
					if not done.has(e) and e.global_position.distance_to(cur) < bd: bd = e.global_position.distance_to(cur); best = e
				nx = best
		"cone":
			FX.burst(mz + a * randf_range(1.0, 5.5) + Vector3(randf_range(-.4, .4), randf_range(-.4, .4), 0), kc, randf_range(.5, 1.1), .28); if randf() < .3: FX.flash(mz + a * 2, kc, 1.6, 8, .12)
			for e in w.foes_near(from + a * 4.5, 5.5):
				var v: Vector3 = e.mid() - from
				if v.length() < 9.5 and v.normalized().dot(a) > .82 and w.clear(from, e.mid()): e.hurt(dmg_of(id), el, e.mid(), false, self); if el == "gelo" and randf() < .05: e.freeze(3)
			w.ignite_at(from + a * 4, el)
		"lob": Proj.shoot(w, mz, a * 19 + Vector3.UP * 3, {dmg = dmg_of(id), el = el, foe = false, src = self, grav = 13.0, blast = 4.6, bounce = 1, col = kc, rad = .13})
		"bolt": Proj.shoot(w, mz, a * 58, {dmg = dmg_of(id) * (2.0 if is_crit(id) else 1.0), el = el, foe = false, src = self, stick = true, col = kc, rad = .05, life = 2.0})
	if g.mag <= 0 and G.s.ammo[id][g.sel] > 0: get_tree().create_timer(.25, false).timeout.connect(func(): if is_inside_tree() and G.s.cw == id: reload())
func _impact(h: Dictionary, d: float, el: String, id: String) -> void:
	var c = h.collider
	if el == "explosao": w.explode(h.position, 2.6, d * .8, "explosao", false, self)
	if c.has_method("hurt"):
		var cr := is_crit(id)
		if c is Enemy and h.position.y > c.global_position.y + c.height() * .8 and c.d.get("ai", "") not in ["fly", "turret"]: cr = true
		if el != "explosao": c.hurt(d, el, h.position, cr, self)
		w.hud.hitmark(cr)
	else: FX.bits(h.position + h.normal * .05, Color(1, .8, .5), 4, 3); w.ignite_at(h.position, el)

## ---- Centelhas
func P_() -> Dictionary: return DB.POWERS[G.s.cp]
func pdmg(id: String) -> float: return float(DB.POWERS[id].dmg[int(G.s.p[id]) - 1]) * (1 + attr("power")) * (1.0 + .1 * (G.s.volta - 1))
func _powers(dt: float) -> void:
	if Input.is_action_just_pressed("poder+"): cycle_p()
	if Input.is_action_just_pressed("kit"): use_item("kit")
	if Input.is_action_just_pressed("pilha"): use_item("pilha")
	if is_instance_valid(held): held.global_position = held.global_position.lerp(cam.global_position + fwd() * 2.0 - Vector3.UP * .2, minf(1, dt * 14))
	if Input.is_action_just_pressed("poder"): holding = true; t_hold = 0
	if holding:
		t_hold += dt
		var trap: String = P_().trap
		if t_hold > .45 and trap != "" and int(G.s.p[G.s.cp]) >= 2: holding = false; cast(true)
		elif not Input.is_action_pressed("poder"): holding = false; cast(false)
func pcost(id: String) -> float: return float(DB.POWERS[id].cost) * (1.0 - minf(.6, attr("cost")))
func cast(trap: bool) -> void:
	if t_power > 0: return
	var id: String = G.s.cp; var X := P_(); var a := aim(30.0); var from := cam.global_position
	if id == "mao" and is_instance_valid(held): _throw(a); return
	var cost := pcost(id) * (1.4 if trap else 1.0)
	if G.s.charge < cost:
		if G.s.item.pilha > 0 and G.touch: use_item("pilha")
		else: Snd.play("deny"); G.toast.emit("Sem Carga")
		if G.s.charge < cost: return
	G.s.charge -= cost; t_power = .42; Snd.play(X.snd); var hp_ := handm.global_position - cam.global_basis.z * .15; FX.flash(hp_, X.col, 2.4, 9, .2); G.changed.emit(); w.noise(global_position, 14)
	var h: Dictionary = w.ray(from, from + a * 30, 1 | 4 | 8, self); var p: Vector3 = h.position if h else from + a * 30; var c = h.collider if h else null; var dm := pdmg(id); var lv: int = G.s.p[id]
	if trap: w.add_trap(p + (h.normal * .1 if h else Vector3.ZERO), X.trap, dm * 1.6, X.col); return
	match id:
		"arco":
			FX.line(hp_, p, X.col, .035, .16, true); w.element(p, "choque", dm)
			if c and c.has_method("hurt"):
				c.hurt(dm, "choque", p, false, self)
				if c is Enemy and not c.boss: c.t_stun = maxf(c.t_stun, 2.2 + lv * .6)
				if lv >= 2 and c is Enemy:
					var k := 0
					for e in w.foes_near(p, 6):
						if e != c and k < lv: k += 1; FX.line(p, e.mid(), X.col, .02, .16, true); e.hurt(dm * .6, "choque", e.mid(), false, self)
		"brasa":
			FX.line(hp_, p, X.col, .05, .12); FX.burst(p, X.col, 1.2 + lv * .4); w.element(p, "fogo", dm)
			for e in w.foes_near(p, 1.6 + lv * .7): e.hurt(dm, "fogo", e.mid(), false, self); if not e.dead() and not e.boss: e.ignite(5, dm * .22)
		"geada":
			FX.line(hp_, p, X.col, .05, .14); FX.burst(p, X.col, 1.0 + lv * .4); w.element(p, "gelo", dm)
			for e in w.foes_near(p, 1.0 + lv * .8): e.hurt(dm, "gelo", e.mid(), false, self); if not e.dead(): e.freeze(3.0 + lv)
		"pulso":
			FX.ring(global_position + fwd() * 2, X.col, 6, .3, 1.0); w.shake(.3)
			for e in w.foes_near(global_position, 8.0 + lv):
				var v: Vector3 = e.mid() - eye()
				if v.normalized().dot(fwd()) > .45 and w.clear(eye(), e.mid()): e.hurt(dm, "explosao", e.mid(), false, self); e.push(v.normalized() * (13 + lv * 3) + Vector3.UP * 5)
			for q in get_tree().get_nodes_in_group("proj"):
				if q.foe and q.global_position.distance_to(eye()) < 7: q.vel = fwd() * q.vel.length(); q.foe = false; q.src = self
			for b in get_tree().get_nodes_in_group("barril"): if b.global_position.distance_to(global_position) < 7: b.vel = fwd() * 13 + Vector3.UP * 3; b.live = true
		"mao": _grab(a)
		"vespas":
			var n := 0
			for e in w.foes_near(p, 9):
				if n > lv or e.boss and n > 0: break
				n += 1; e.t_swarm = 4.0 + lv * 1.5; e.burn_src = maxf(e.burn_src, dm * .6); FX.line(hp_, e.mid(), X.col, .03, .3, true); e.hurt(dm, "fisico", e.mid(), false, self)
			if n == 0: G.toast.emit("As vespas não acharam alvo")
		"dominio":
			if c is Enemy and not c.boss and c.id != "colosso": c.t_charm = 8.0 + lv * 5; c.mat.set_shader_parameter("flash", c._tint()); c.st = "luta"; FX.line(hp_, p, X.col, .03, .3, true)
			else: G.s.charge += pcost(id) * .7; G.toast.emit("Domínio não encontrou alvo")
		"fenda":
			var d := fwd(); var best := global_position; var step := 9.0 + lv * 2
			var hh: Dictionary = w.ray(eye(), eye() + d * step, 1, self); var end: Vector3 = (hh.position - d * .7 if hh else eye() + d * step) - Vector3.UP * 1.0
			if hh and hh.normal.y < .3: # borda: tenta subir na sacada
				var up: Dictionary = w.ray(hh.position + d * .8 + Vector3.UP * 3.0, hh.position + d * .8, 1, self)
				if up and up.normal.y > .7 and w.dist.g.at(w.dist.g.cell(up.position)) != 0: end = up.position + Vector3.UP * .1
			if w.dist.g.at(w.dist.g.cell(end)) != 0: best = end; best.y = maxf(best.y, w.dist.g.h_at(best) + .1)
			FX.line(eye(), best + Vector3.UP, X.col, .1, .3); t_inv = .35
			if lv > 1:
				for e in w.foes_near((best + global_position) / 2, step / 2): e.hurt(dm, "choque", e.mid(), false, self)
			global_position = best; velocity = d * 3; fall_v = 0; rail = []
		"redoma": dome = 2.5 + lv; w.hud.dome(dome)
		"vortice":
			FX.burst(p, X.col, 3.4, .5); FX.ring(p, X.col, 5, .5)
			for e in w.foes_near(p, 3.4 + lv * .6): e.hurt(dm, "fisico", e.mid(), false, self); if not e.boss and e.d.get("ai", "") != "turret" and e.id != "colosso": e.t_lift = 2.6 + lv * .7; e.burn_src = maxf(e.burn_src, dm)
func _grab(a: Vector3) -> void:
	var b = null; var bc := .93
	for q in get_tree().get_nodes_in_group("barril") + get_tree().get_nodes_in_group("proj"):
		if q is Proj and (not q.foe or q.blast <= 0): continue
		var v: Vector3 = q.global_position - cam.global_position
		if v.length() < 22 and v.normalized().dot(a) > bc: bc = v.normalized().dot(a); b = q
	for q in get_tree().get_nodes_in_group("drop"):
		var v: Vector3 = q.global_position - cam.global_position
		if v.length() < 20 and v.normalized().dot(a) > .93: q.pull = true
	if b == null: G.s.charge += pcost("mao") * .8; G.toast.emit("Nada para puxar"); return
	if b is Proj: b.foe = false; b.src = self; b.vel = a * 26 + Vector3.UP * 2; b.life = 4; FX.line(cam.global_position, b.global_position, P_().col, .03, .2); return
	held = b; b.held = true; FX.line(handm.global_position, b.global_position, P_().col, .04, .2)
func _throw(a: Vector3) -> void: held.held = false; held.live = true; held.dmg = maxf(held.dmg, pdmg("mao")); held.vel = a * 25 + Vector3.UP * 1.5; held = null; t_power = .35; Snd.play("pulse")
func absorb(q: Proj) -> void: G.s.charge = minf(G.max_charge(), G.s.charge + float(DB.POWERS.redoma.dmg[int(G.s.p.get("redoma", 1)) - 1]) * 1.5); FX.burst(q.global_position, Color(.4, 1, .9), .5); Snd.play("shield", -8, 1.5)

func use_item(id: String) -> void:
	if G.s.item[id] <= 0: Snd.play("deny"); G.toast.emit("Sem %s" % DB.ITEMS[id].n); return
	if id == "kit":
		if G.s.hp >= G.max_hp(): return
		heal(60)
	else:
		if G.s.charge >= G.max_charge(): return
		G.s.charge = minf(G.max_charge(), G.s.charge + 60)
	G.s.item[id] -= 1; Snd.play("heal"); G.changed.emit()
func heal(n: float) -> void: G.s.hp = minf(G.max_hp(), G.s.hp + n)
func damage(n: float, el: String, by, tick := false) -> void:
	if not alive or t_inv > 0 or w.safe: return
	if el != "queda" and dome > 0: n *= .15
	n *= float(G.df().dmg) * (1 - minf(.6, attr("armor"))) * (1.0 + .25 * (G.s.volta - 1)); t_shield = 4.5
	if el != "queda" and G.s.shield > 0:
		var q := minf(G.s.shield, n); G.s.shield -= q; n -= q; Snd.play("shield", -4)
		if G.s.shield <= 0: FX.flash(eye(), Color(.4, .8, 1), 3, 6, .2); w.hud.toast("Blindagem rompida")
	G.s.hp -= n
	if is_instance_valid(by) and by is Node3D: w.hud.hurt_from(by.global_position)
	else: w.hud.hurt_from(global_position)
	if not tick: Snd.play("hit", -2, .8); shake_ = minf(1, shake_ + .3)
	if G.opt.get("vib", true) and not tick and G.touch: Input.vibrate_handheld(30)
	if G.s.hp <= 0:
		if attr("second") > 0 and not second_used: second_used = true; G.s.hp = G.max_hp() * .5; t_inv = 2; FX.ring(global_position, Color(1, .8, .4), 9, .5); G.toast.emit("Segundo Fôlego!"); return
		G.s.hp = 0; alive = false; rail = []; w.player_died()

func _focus() -> void:
	focus = null; var best := .72
	for q in get_tree().get_nodes_in_group("use"):
		var v: Vector3 = q.global_position + Vector3.UP * q.eye_h - cam.global_position; var l := v.length()
		if l > 3.6 or not q.active: continue
		var c := v.normalized().dot(fwd()) + (.25 if l < 1.9 else 0.0)
		if c > best: best = c; focus = q
	if Input.is_action_just_pressed("usar") and rail.is_empty():
		if focus: focus.use(self)
		else: try_rail()
