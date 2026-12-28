class_name Enemy extends CharacterBody3D
## Inimigo comum e chefe. IA por estados, movimento pela malha AStar do setor.
var id := "rasteiro"
var d: Dictionary
var boss := false
var elite := false
var hp := 50.0
var mhp := 50.0
var st := "ronda"         # ronda, busca, luta, carga, fim
var w                     # mundo
var P: Dictionary
var mat: ShaderMaterial
var vis: Node3D
var t_atk := 1.0
var t_wind := 0.0
var t_path := 0.0
var t_see := 0.0
var t_lost := 0.0
var t_stun := 0.0
var t_burn := 0.0
var t_ice := 0.0
var t_lift := 0.0
var t_charm := 0.0
var t_swarm := 0.0
var t_flash := 0.0
var t_dot := 0.0
var t_light := 0.0
var path := PackedVector3Array()
var pi := 0
var home := Vector3.ZERO
var sees := false
var phase := 0.0
var knock := Vector3.ZERO
var tag := ""
var lvl := 1.0
var pat := ""
var pat_t := 0.0
var pat_n := 0
var bphase := 0
var shield_up := false
var dir := Vector3.ZERO
var angry := true
var hacked := false
var beam_node: MeshInstance3D
var burn_src := 1.0
var last_step := 0.0
var alive_t := 0.0

func setup(world, id_: String, level: float, bs := false, el := false) -> void:
	w = world; id = id_; boss = bs; elite = el; lvl = level; d = DB.BOSSES[id] if boss else DB.ENEMIES[id]
	var k: float = G.df().hp * (1.0 + (level - 1) * (.55 if boss else .8)) * (2.2 if elite else 1.0)
	mhp = float(d.hp) * k; hp = mhp; angry = not d.get("neutral", false)
	collision_layer = 4; collision_mask = 1 | 4; add_to_group("foe"); floor_snap_length = .5; safe_margin = .02
	var sz: float = d.get("size", 1.0); var fly: bool = d.get("ai", "") == "fly"
	var cs := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = minf(.4 * sz, 1.0); c.height = 1.85 * sz if not fly else .8
	if d.get("quad", false): c.height = 1.0; c.radius = .45
	cs.shape = c; cs.position.y = c.height / 2 if not fly else 0.0; add_child(cs)
	var gl: Color = d.get("glow", {"fogo": Color(1, .5, .15), "gelo": Color(.6, .95, 1), "choque": Color(.4, .8, 1)}.get(d.get("elem", ""), Color(1, .75, .3)))
	var m = Models.creature(id, d, gl); vis = m.root; mat = m.mat; P = m.parts; add_child(vis)
	if elite: vis.scale *= 1.18
	if d.get("ghost", false) or id == "choque": vis.scale.x *= .94
	t_atk = randf_range(.4, 1.5); t_see = randf() * .3; phase = randf() * 6
func height() -> float: return 1.7 * float(d.get("size", 1.0)) if d.get("ai", "") != "fly" else .2
func mid() -> Vector3: return global_position + Vector3.UP * height() * .6
func head_y() -> float: return global_position.y + height() * .87
func dead() -> bool: return st == "fim"

func target():
	if t_charm > 0 or hacked:
		var b = null; var bd := 22.0
		for e in get_tree().get_nodes_in_group("foe"):
			if e == self or e.dead() or e.t_charm > 0 or e.hacked or not e.angry: continue
			var q: float = e.global_position.distance_to(global_position)
			if q < bd: bd = q; b = e
		return b
	if t_swarm > 0: return null
	return w.player
func tpos(t) -> Vector3: return t.eye() if t == w.player else t.mid()

func _physics_process(dt: float) -> void:
	if st == "fim": return
	alive_t += dt
	var pl = w.player; var dist := global_position.distance_to(pl.global_position)
	if dist > 62 and not boss: return
	t_light -= dt
	if t_light <= 0: t_light = .4; var l: Color = w.dist.light_at(global_position); mat.set_shader_parameter("amb", Vector3(l.r, l.g, l.b) * .6 + Vector3.ONE * .2)
	if t_flash > 0:
		t_flash -= dt; mat.set_shader_parameter("flash", Color(.5, .5, .5) if t_flash > 0 else _tint())
	_status(dt)
	if st == "fim": return
	if t_stun > 0 or t_ice > 0 or t_lift > 0:
		_phys(dt, Vector3.ZERO); return
	t_atk -= dt
	t_see -= dt
	var tg = target()
	if t_see <= 0: t_see = .22 + randf() * .1; sees = tg != null and _sight(tg)
	if boss: _boss(dt, tg)
	elif not angry: _wander(dt)
	else: _brain(dt, tg)
	_anim(dt)

func _tint() -> Color:
	if t_ice > 0: return Color(.25, .5, .6)
	if t_charm > 0 or hacked: return Color(.05, .3, .1)
	if t_burn > 0: return Color(.4, .14, .02)
	if shield_up: return Color(.1, .3, .45)
	if elite: return Color(.22, .03, .12)
	return Color.BLACK
func _status(dt: float) -> void:
	t_dot -= dt
	if t_burn > 0 or t_swarm > 0:
		t_burn -= dt; t_swarm -= dt
		if t_dot <= 0:
			t_dot = .4
			if t_burn > 0: hurt(burn_src, "fogo", mid(), false, pl_or(), true); FX.bits(mid(), Color(1, .5, .1), 3, 2)
			if t_swarm > 0 and st != "fim": hurt(burn_src, "fisico", mid(), false, pl_or(), true); FX.bits(mid(), Color(1, .85, .3), 3, 2)
	if t_stun > 0: t_stun -= dt
	if t_ice > 0:
		t_ice -= dt
		if t_ice <= 0: mat.set_shader_parameter("flash", _tint())
	if t_charm > 0:
		t_charm -= dt
		if t_charm <= 0: mat.set_shader_parameter("flash", _tint())
	if t_lift > 0:
		t_lift -= dt; velocity.y = 1.2 if t_lift > .4 else -6.0; vis.rotation.z += dt * 2
		if t_lift <= 0: vis.rotation.z = 0; hurt(burn_src * 2, "fisico", mid(), false, pl_or())
func pl_or(): return w.player

func _sight(t) -> bool:
	var a := global_position + Vector3.UP * height() * .85; var b := tpos(t); var ds := a.distance_to(b)
	if ds > (40.0 if st == "luta" or boss else 24.0) * (.5 if t == w.player and w.player.crouch and st != "luta" else 1.0): return false
	if st == "ronda" and not boss and ds > 5 and (-global_basis.z).dot((b - a).normalized()) < -.1: return false
	return w.clear(a, b)

func alert(share := true) -> void:
	if st != "ronda": t_lost = 0; return
	st = "luta"; t_lost = 0; Snd.at("alert", global_position, -4)
	if share: for e in get_tree().get_nodes_in_group("foe"):
		if e != self and e.angry and not e.boss and e.global_position.distance_to(global_position) < 13: e.alert(false)

func _brain(dt: float, tg) -> void:
	var ai: String = d.ai
	if tg == null: _wander(dt); return
	var to := tpos(tg) - (global_position + Vector3.UP * height() * .7); var ds := to.length()
	if st == "ronda":
		if sees: alert()
		else: _wander(dt); return
	if sees: t_lost = 0
	else:
		t_lost += dt
		if t_lost > 9: st = "ronda"; path.clear(); return
	if ai == "turret": _turret(dt, tg, to, ds); return
	_face(to, dt)
	if t_wind > 0:
		t_wind -= dt; _phys(dt, Vector3.ZERO)
		if t_wind <= 0: _strike(tg)
		return
	var rng_: float = d.range; var move := Vector3.ZERO
	if ai == "fly":
		var goal := tpos(tg) + Vector3(sin(phase * .7) * 5, 1.6 + sin(phase), cos(phase * .7) * 5); phase += dt
		velocity = velocity.lerp((goal - global_position).limit_length(1) * float(d.spd), dt * 2) if sees else velocity.lerp(_chase(dt, tg) * float(d.spd) * .8 + Vector3.UP * clampf(w.dist.g.h_at(global_position) + 2.2 - global_position.y, -1, 1), dt * 3)
		move_and_slide()
		if sees and t_atk <= 0 and ds < rng_: t_wind = d.wind; t_atk = float(d.cd) + randf() * .6
		return
	var want: float = rng_ * .82 if ai in ["melee", "brute"] else (rng_ * .5 if ai in ["shoot", "lob", "heal"] else rng_ * .7)
	if sees and ds < want and ai in ["shoot", "lob", "heal"]:
		var side := global_basis.x * (1 if fmod(phase, 6.0) < 3.0 else -1); phase += dt
		move = side * .6
		if ds < 5: move -= to.normalized() * .9
	elif not sees or ds > want: move = _chase(dt, tg)
	_phys(dt, move * float(d.spd) * (1.1 if elite else 1.0))
	if t_atk <= 0:
		if ai == "blink" and sees and ds > 3.2:
			_blink_near(tg); t_atk = .5; return
		if sees and (ds < rng_ or (ai == "blink" and ds < 3.4)):
			t_wind = float(d.wind); t_atk = float(d.cd) * randf_range(.85, 1.25)
			if ai in ["shoot", "lob"]: FX.burst(_muzzle(), Color(1, .8, .3), .25, .2)
			elif ai == "leap": Snd.at("alert", global_position, -6, 1.5)
func _chase(dt: float, tg) -> Vector3:
	t_path -= dt; var goal: Vector3 = tg.global_position
	if sees and absf(goal.y - global_position.y) < 1.2 and global_position.distance_to(goal) < 9 and w.walkable(global_position, goal): path.clear(); return _flat(goal - global_position).normalized()
	if t_path <= 0 or path.is_empty(): t_path = randf_range(.6, 1.0); path = w.dist.g.path(global_position, goal); pi = 1 if path.size() > 1 else 0
	return _follow()
func _follow() -> Vector3:
	while pi < path.size() and _flat(path[pi] - global_position).length() < .7: pi += 1
	if pi >= path.size(): return Vector3.ZERO
	return _flat(path[pi] - global_position).normalized()
func _flat(v: Vector3) -> Vector3: return Vector3(v.x, 0, v.z)
func _wander(dt: float) -> void:
	if d.get("ai", "") == "turret": if is_instance_valid(P.get("body")): P.body.rotation.y += dt * .6; return
	t_path -= dt
	if path.is_empty() or pi >= path.size():
		if t_path <= 0:
			t_path = randf_range(3, 8); var c: Vector2i = w.dist.g.cell(home) + Vector2i(randi_range(-3, 3), randi_range(-3, 3))
			if w.dist.g.at(c) != 0 and not w.dist.g.nav.is_point_solid(c): path = w.dist.g.path(global_position, w.dist.g.center(c)); pi = 1
	var m := _follow()
	if m != Vector3.ZERO: _face(m, dt)
	if d.get("ai", "") == "fly": velocity = velocity.lerp(m * 2 + Vector3.UP * clampf(w.dist.g.h_at(global_position) + 2.4 - global_position.y, -1, 1), dt * 2); move_and_slide()
	else: _phys(dt, m * float(d.spd) * .4)
func _face(to: Vector3, dt: float) -> void: rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), minf(1, dt * (4.0 if id == "caldeireiro" else 9.0)))
func _phys(dt: float, mv: Vector3) -> void:
	knock = knock.lerp(Vector3.ZERO, minf(1, dt * 4))
	velocity.x = mv.x + knock.x; velocity.z = mv.z + knock.z
	if d.get("ai", "") == "turret": return
	if t_lift <= 0 and (d.get("ai", "") != "fly" or t_stun > 0): velocity.y = velocity.y - 18 * dt if not is_on_floor() else maxf(velocity.y, -1.0)
	move_and_slide()
	if global_position.y < -25: global_position = w.dist.g.center(w.dist.g.near_free(w.dist.g.cell(home)))
func _muzzle() -> Vector3: return global_position + Vector3.UP * height() * .68 - global_basis.z * .8 * float(d.get("size", 1.0)) + global_basis.x * .25
func dm() -> float: return float(d.dmg) * (1.0 + (lvl - 1) * .5) * (1.35 if elite else 1.0) * (.62 if boss else 1.0)
func _hit(t, k := 1.0) -> void:
	if t == null: return
	if t == w.player: t.damage(dm() * k, d.get("elem", "fisico"), self)
	else: t.hurt(dm() * k * 2.0, d.get("elem", "fisico"), t.mid(), false, self)
func _strike(tg) -> void:
	if tg == null: return
	var to := tpos(tg) - _muzzle(); var ds := global_position.distance_to(tg.global_position); var kc: Color = {"gelo": Color(.6, .95, 1), "choque": Color(.4, .8, 1), "fogo": Color(1, .5, .15)}.get(d.get("elem", ""), Color(1, .75, .35))
	match String(d.ai):
		"melee", "blink", "brute":
			Snd.at("swing", global_position)
			if ds < float(d.range if d.ai != "blink" else 3.4) + .8 and sees: _hit(tg)
			if d.ai == "brute": FX.ring(global_position, Color(1, .7, .3), 4.5, .3); Snd.at("boom", global_position, -6)
		"shoot", "fly", "turret":
			var n: int = d.get("shots", 3)
			for i in n:
				get_tree().create_timer(i * .11, false).timeout.connect(func():
					if not is_inside_tree() or st == "fim" or t_stun > 0 or t_ice > 0: return
					var v = tpos(tg) if is_instance_valid(tg) else _muzzle() - global_basis.z * 9
					var sp := .06 if G.s.diff > 1 else .09; var dr: Vector3 = (v - _muzzle()).normalized() + Vector3(randf_range(-sp, sp), randf_range(-sp, sp) * .6, randf_range(-sp, sp))
					Proj.shoot(w, _muzzle(), dr.normalized() * 24, {dmg = dm(), el = d.get("elem", "fisico"), foe = t_charm <= 0 and not hacked, src = self, col = kc}); Snd.at("pistol", global_position, -7, .85))
		"lob":
			var t := clampf(ds / 13.0, .5, 1.4); Snd.at("launcher", global_position)
			Proj.shoot(w, _muzzle(), Vector3(to.x / t, to.y / t + 5.0 * t, to.z / t), {dmg = dm(), el = "explosao", foe = t_charm <= 0, src = self, grav = 10.0, blast = 3.4, bounce = 1, col = Color(1, .35, .1), rad = .16})
		"leap":
			var t := clampf(ds / 14.0, .3, .7); knock = Vector3(to.x, 0, to.z) / t * 1.35; velocity.y = 9 * t; move_and_slide(); Snd.at("swing", global_position)
			get_tree().create_timer(t, false).timeout.connect(func(): if is_inside_tree() and st != "fim" and is_instance_valid(tg) and global_position.distance_to(tg.global_position) < 2.6: _hit(tg))
		"flame":
			if ds < float(d.range) + 1: _hit(tg, .55)
			for i in 2: FX.burst(_muzzle() + to.normalized() * (i * 2.2 + randf() * 1.5), Color(1, .45, .1), .8, .25)
			Snd.at("flame", global_position, -6); t_wind = 0; t_atk = float(d.cd) if randf() < .93 else 1.6
		"heal":
			Snd.at("charm", global_position)
			for e in get_tree().get_nodes_in_group("foe"):
				if e != self and not e.dead() and e.global_position.distance_to(global_position) < 13 and e.hp < e.mhp: e.hp = minf(e.mhp, e.hp + e.mhp * .22); FX.line(mid(), e.mid(), Color(1, .4, .6), .03, .4, true)
			Proj.shoot(w, _muzzle(), to.normalized() * 11, {dmg = dm(), el = "choque", foe = t_charm <= 0, src = self, col = Color(1, .3, .6), homing = 1.2, life = 4.0, rad = .2})
func _blink_near(tg) -> void:
	FX.burst(mid(), Color(.3, .9, 1), 1.2, .25); Snd.at("dash", global_position)
	var g: Gen = w.dist.g; var c: Vector2i = g.cell(tg.global_position)
	for i in 8:
		var q := c + Vector2i(randi_range(-1, 1), randi_range(-1, 1))
		if g.at(q) != 0 and not g.nav.is_point_solid(q): global_position = g.center(q) + Vector3.UP * .1; break
	FX.burst(mid(), Color(.3, .9, 1), 1.2, .25)
func _turret(dt: float, tg, to: Vector3, ds: float) -> void:
	P.body.rotation.y = lerp_angle(P.body.rotation.y, atan2(-to.x, -to.z) - rotation.y, dt * 4); P.body.rotation.x = lerp_angle(P.body.rotation.x, 0, dt * 4)
	if t_wind > 0:
		t_wind -= dt
		if t_wind <= 0: _strike(tg)
	elif sees and t_atk <= 0 and ds < float(d.range): t_wind = d.wind; t_atk = d.cd; Snd.at("ui", global_position)

func _anim(dt: float) -> void:
	if not vis: return
	var v := Vector2(velocity.x, velocity.z).length()
	if d.get("ai", "") == "fly":
		for s_ in ["wing1", "wing-1"]: P[s_].rotation.z = sin(alive_t * 45) * .5
		return
	if not P.has("legL"): return
	phase += dt * (v * 1.7 + .3); var a := sin(phase * 1.5) * clampf(v / 4, 0, .75)
	P.legL.rotation.x = a; P.legR.rotation.x = -a
	var wind := t_wind > 0 or (boss and pat_t > 0)
	if d.get("quad", false): P.armL.rotation.x = -a; P.armR.rotation.x = a; P.body.rotation.x = -.35 if t_wind > 0 else 0.0
	else:
		var gun: bool = d.get("arm", "") in ["arma", "fole"]; var up := 1.45 if gun and st == "luta" else (2.5 if wind else a * -.8 + .12)
		P.armR.rotation.x = lerpf(P.armR.rotation.x, up, minf(1, dt * 10)); P.armL.rotation.x = lerpf(P.armL.rotation.x, 1.2 if gun and st == "luta" else (1.0 if d.get("arm", "") == "escudo" else a * .8), minf(1, dt * 10))
		P.body.rotation.x = lerpf(P.body.rotation.x, -.22 if v > 3 or wind else -.05, dt * 6); P.head.rotation.z = sin(alive_t * 1.3 + phase) * .06; P.body.position.y = .95 + absf(sin(phase * 1.5)) * .04
	if v > 1 and alive_t - last_step > 1.7 / maxf(v, 1.0): last_step = alive_t; Snd.at("step", global_position, -9 if float(d.get("size", 1.0)) < 1.3 else 2.0, .8)

## ---- dano
func hurt(dmg: float, el: String, p: Vector3, crit: bool, by, dot := false) -> void:
	if st == "fim" or alive_t < .05: return
	if not angry and by == w.player and not dot: angry = true; Snd.at("roar", global_position, 4)
	var k: float = DB.MULT[d.body].get(el, 1.0)
	if d.get("elem", "") == el and el != "fisico": k *= .25
	if shield_up:
		if not dot: FX.burst(p, Color(.4, .8, 1), .6); Snd.at("shield", p)
		k *= .12
	if d.get("shieldf", false) and not dot and t_stun <= 0 and t_ice <= 0 and by != null and is_instance_valid(by) and (-global_basis.z).dot(_flat(by.global_position - global_position).normalized()) > .35 and el not in ["explosao", "choque"]:
		k *= .15; Snd.at("metal", p)
	if t_ice > 0 and not dot: k *= 3.0 if not boss else 1.5
	if t_stun > 0 and not dot: k *= 1.3
	if by == w.player:
		k *= 1.0 + .1 * mini(3, int(G.s.scan.get(id, 0) / 8)) # estudo: abates revelam fraquezas
	if crit: k *= 2.0
	var v := dmg * k; hp -= v; t_flash = .07
	if not dot or v > 3: FX.num(p + Vector3.UP * .2, str(int(maxf(1, v))), Color(1, .85, .3) if crit else (Color(1, .5, .2) if k > 1.3 else (Color(.6, .65, .7) if k < .7 else Color.WHITE)), crit)
	if not dot:
		if st == "ronda": st = "luta"; alert(); st = "luta"
		FX.bits(p, Color(.4, .9, 1) if d.body == "eco" else (Color(1, .75, .3) if d.body in ["maquina", "blindado"] else Color(.75, .35, .2)), 5)
		if el == "choque" and not boss: t_stun = maxf(t_stun, (.9 if d.body != "maquina" else 1.6) * (1.0 if randf() < .8 else 0.0))
		if el == "fogo" and not boss and d.get("elem", "") != "fogo": ignite(3.0, dmg * .22)
	if boss: w.hud.boss_hp(self)
	if hp <= 0: die(by)
func ignite(t: float, dps: float) -> void: t_burn = maxf(t_burn, t); burn_src = maxf(dps, 2.0)
func freeze(t: float) -> void:
	if boss: t_atk += .6; return
	if d.get("elem", "") == "gelo": return
	t_ice = maxf(t_ice, t * (.5 if elite or id == "colosso" else 1.0)); t_burn = 0; mat.set_shader_parameter("flash", _tint())
func push(v: Vector3) -> void:
	if d.get("ai", "") == "turret" or boss: return
	var k := 1.0 / maxf(1, float(d.get("size", 1.0)) * float(d.get("size", 1.0))); knock += Vector3(v.x, 0, v.z) * k; velocity.y = maxf(velocity.y, v.y * k); t_stun = maxf(t_stun, .5 * k)
func die(by) -> void:
	if st == "fim": return
	st = "fim"; collision_layer = 0; collision_mask = 0; remove_from_group("foe"); Snd.at("die", global_position)
	if t_ice > 0: FX.burst(mid(), Color(.7, .95, 1), 2); FX.bits(mid(), Color(.8, .97, 1), 22, 7); Snd.at("ice", global_position); vis.visible = false
	w.on_kill(self, by)
	if is_instance_valid(beam_node): beam_node.queue_free()
	var t := create_tween()
	if d.get("ai", "") in ["fly", "turret"] or d.body == "maquina": FX.burst(mid(), Color(1, .6, .2), 1.6); FX.bits(mid(), Color(1, .8, .4), 14, 6); Snd.at("boom", global_position, -8, 1.5); t.tween_property(vis, "scale", Vector3.ONE * .01, .15)
	else: t.tween_property(vis, "rotation:x", (PI / 2) * (1 if randf() < .7 else -1), .45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); t.parallel().tween_property(vis, "position:y", .18, .45); t.tween_interval(6.0 if not boss else 3.0); t.tween_property(vis, "position:y", -1.2, 1.2)
	t.tween_callback(queue_free)

## ---- chefes: sorteiam ataques da fase atual
func _boss(dt: float, tg) -> void:
	if tg == null: tg = w.player
	var to := tpos(tg) - mid(); var ds := _flat(to).length(); var np := 2 if hp < mhp * .34 else (1 if hp < mhp * .67 else 0)
	if d.pat.size() > 3 and hp < mhp * .15: np = 3
	if np > bphase:
		bphase = np; pat = ""; pat_t = 0; t_atk = 1.4; Snd.at("roar", global_position, 6); FX.ring(global_position, d.glow, 12, .6); FX.flash(mid(), d.glow, 6, 16, .6); w.hud.say_boss(d.n, bphase); w.shake(.5)
		for i in 2: w.spawn_add(d.add, global_position)
	if pat == "":
		_face(to, dt); _phys(dt, (_chase(dt, tg) if ds > 5.5 or not sees else (global_basis.x * sin(alive_t)) * .6) * float(d.spd))
		if ds < 3.4 and t_wind <= 0 and fmod(alive_t, 1.6) < dt: _hit(tg, .7); Snd.at("swing", global_position)
		if t_atk <= 0:
			var L: Array = d.pat[mini(bphase, d.pat.size() - 1)]; pat = L[randi() % L.size()]; pat_t = 0.001; pat_n = 0; dir = _flat(to).normalized(); _tele(pat)
		return
	pat_t += dt; var sp := 1.0 + bphase * .18
	match pat:
		"carga":
			if pat_t < .75 / sp: _face(to, dt); dir = _flat(to).normalized(); _phys(dt, Vector3.ZERO)
			elif pat_t < 1.9:
				_phys(dt, dir * float(d.spd) * 4.2)
				if global_position.distance_to(w.player.global_position) < 2.6 and pat_n == 0: pat_n = 1; _hit(w.player, 1.3); w.player.shove(dir * 13 + Vector3.UP * 4)
				if is_on_wall() and pat_t > 1.0: w.shake(.6); Snd.at("boom", global_position); t_stun = 1.6; _done(1.0)
			else: _done(1.0)
		"onda":
			_phys(dt, Vector3.ZERO)
			if pat_t > .6 + pat_n * .75 / sp:
				pat_n += 1; w.shockring(global_position, 15.0, dm() * .8, d.glow); Snd.at("boom", global_position); w.shake(.35)
				if pat_n > bphase + 1: _done(1.3)
		"rajada":
			_face(to, dt); _phys(dt, Vector3.ZERO)
			if pat_t > .5 + pat_n * .14:
				pat_n += 1; var a = (tpos(tg) + tg.velocity * .25 - _muzzle()).normalized()
				for q in [-.12, 0, .12]: _bul(a.rotated(Vector3.UP, q), 19 * sp, .5)
				if pat_n > 9 + bphase * 4: _done(1.4)
		"espiral":
			_phys(dt, Vector3.ZERO); rotation.y += dt * 4
			if pat_t > .5 + pat_n * .09:
				pat_n += 1; var y = (w.player.eye().y - mid().y) / maxf(ds, 4)
				for q in 3 + bphase: _bul(Vector3(cos(pat_n * .27 + q * TAU / (3 + bphase)), y, sin(pat_n * .27 + q * TAU / (3 + bphase))), 9.5, .45)
				if pat_n > 30: _done(1.4)
		"raio":
			_phys(dt, Vector3.ZERO)
			if pat_t < .9: _face(to, dt); dir = to.normalized(); FX.line(mid(), mid() + dir * 30, Color(d.glow, .5), .015, .04)
			elif pat_t < 3.0:
				dir = dir.slerp((w.player.eye() - mid()).normalized(), dt * (1.1 + bphase * .3)).normalized(); _face(dir, dt)
				var hit: Dictionary = w.ray(mid(), mid() + dir * 45, 1 | 2, self); var e: Vector3 = hit.position if hit else mid() + dir * 45; FX.line(mid(), e, d.glow, .12, .05)
				if hit and hit.collider == w.player: w.player.damage(dm() * 1.5 * dt, d.elem, self, true)
				if fmod(pat_t, .25) < dt: Snd.at("tesla", global_position)
			else: _done(1.4)
		"morteiro":
			_phys(dt, Vector3.ZERO)
			if pat_t > .5 + pat_n * .28:
				pat_n += 1; w.mortar(w.player.global_position + _flat(w.player.velocity) * .5 + Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5)), dm(), d.glow)
				if pat_n > 5 + bphase * 2: _done(1.4)
		"invoca":
			_phys(dt, Vector3.ZERO)
			if pat_t > .8:
				if get_tree().get_nodes_in_group("foe").filter(func(e): return e.angry and e.st == "luta").size() < 6: for i in 2 + (1 if bphase > 1 else 0): w.spawn_add(d.add, global_position)
				_done(1.2)
		"teleporta": 
			if pat_t > .35:
				pat_n += 1; pat_t = 0.001; _blink_near(w.player); w.shockring(global_position, 6, dm() * .5, d.glow)
				if pat_n > 1 + bphase: _done(.7)
		"chamas":
			_face(to, dt); _phys(dt, _flat(to).normalized() * float(d.spd) * .9)
			if pat_t > .5 and fmod(pat_t, .12) < dt:
				var f := -global_basis.z
				for i in 3: FX.burst(_muzzle() + f * (1.5 + i * 2.2), d.glow, 1.1, .3)
				Snd.at("flame", global_position)
				if ds < 8.5 and f.dot(_flat(to).normalized()) > .8: _hit(w.player, .28)
			if pat_t > 3.2: _done(1.3)
		"escudo":
			shield_up = true; mat.set_shader_parameter("flash", _tint()); _phys(dt, Vector3.ZERO)
			if pat_n == 0: pat_n = 1; w.spawn_nodes(self)
			hp = minf(mhp, hp + mhp * .006 * dt)
			if w.nodes_left() == 0: shield_up = false; mat.set_shader_parameter("flash", _tint()); t_stun = 3.0; w.hud.toast("Defesa quebrada: ataque agora!"); _done(2.0)
			elif pat_t > 26: w.clear_nodes(); shield_up = false; mat.set_shader_parameter("flash", _tint()); _done(1.0)
			elif fmod(pat_t, 1.6) < dt: _bul((w.player.eye() - _muzzle()).normalized(), 16, .8)
func _tele(p: String) -> void:
	FX.flash(mid(), d.glow, 4, 12, .4); Snd.at("alert", global_position, 0, .6)
	if p in ["carga", "onda"]: Snd.at("roar", global_position)
func _bul(v: Vector3, s_: float, k: float) -> void: Proj.shoot(w, mid() + v.normalized() * float(d.size), v.normalized() * s_, {dmg = dm() * k, el = d.elem, foe = true, src = self, col = d.glow, rad = .19}); Snd.at("smg", global_position, -8, .7)
func _done(t: float) -> void: pat = ""; pat_t = 0; t_atk = t / (1.0 + bphase * .15) * randf_range(.8, 1.2)
