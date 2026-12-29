class_name Secrets
extends Node3D
## Segredos: clareira alienígena com disco voador e raio experimental, Leviatã, rampas, grafites e flamingos dourados.

const HILL := MapData.HILL
const FLAMINGOS := [Vector2(480, -110), Vector2(-55.4, 33), Vector2(906, 470), Vector2(-486, 500), Vector2(-850, 100), Vector2(1052, -210), Vector2(250, 1010), Vector2(-304.6, 694), Vector2(604, 604), Vector2(-700, -700), Vector2(130, -840), Vector2(884, -930)]
const GRAF := [[Vector3(131.2, 2.2, 260), "O MAR LEMBRA"], [Vector3(-228, 2.2, 611), "ELES VOLTAM ÀS 21H"], [Vector3(611, 2.2, -260), "NÃO NADE À NOITE"], [Vector3(-611, 2.2, 370), "TUCANO SABE"], [Vector3(371, 2.2, -131), "OLHE PRO MORRO"], [Vector3(-131, 2.2, -371), "O FAROL PISCA 3X"]]

var ufo: Node3D
var ufo_beam: MeshInstance3D
var beams: Array[MeshInstance3D] = []
var alien: Node3D
var gun_item: MeshInstance3D
var flam: Array[Node3D] = []
var monster: Node3D
var segs: Array[MeshInstance3D] = []
var tents: Array = []
var monster_hp := 1600.0
var monster_on := 0.0          ## 0 submerso .. 1 emerso
var monster_t := 0.0
var force_monster := false
var _roar_t := 0.0
var _atk_t := 3.0
var _deep_t := 0.0
var _abduct := 0.0
var _retreat := 0.0
var hit_area: Area3D

func _ready() -> void:
	_build_alien()
	_build_monster()
	_build_collect()

func _h(p: Vector2) -> Vector3:
	var y := MapData.height(p.x, p.y)
	if absf(p.x) < 360.0 and absf(p.y - 1024.0) < 31.0: y = maxf(y, 0.15) # plataforma do cais
	return Vector3(p.x, y, p.y)

func found(id: String, title: String, sub: String, money: int) -> bool:
	if G.secrets.has(id): return false
	G.secrets[id] = true
	Sfx.ui("secret")
	if money > 0: G.add_money(money)
	G.say(title, sub + ("  •  +$%s" % Hud.fmt(money) if money > 0 else ""))
	G.save_game()
	return true

# ---------------------------------------------------------------- alienígenas
func _build_alien() -> void:
	alien = Node3D.new()
	alien.position = _h(HILL)
	add_child(alien)
	var b := MB.new()
	# círculo na plantação + monólitos + obelisco
	b.col = Color(0.10, 0.12, 0.13)
	for k in 7:
		var a := TAU * k / 7.0
		var p := Vector2(cos(a), sin(a)) * 17.0
		var y := MapData.height(HILL.x + p.x, HILL.y + p.y) - alien.position.y
		b.box(Vector3(p.x, y + 1.6, p.y), Vector3(0.9, 3.6 + (k % 3) * 0.7, 0.9))
	b.tube(Vector3(0, -0.3, 0), Vector3(0, 0.5, 0), 2.2, 1.9, 6)
	b.tube(Vector3(1.3, 0.5, 0), Vector3(1.3, 3.6, 0), 0.35, 0.10, 4)
	b.col = Color(0.1, 1.0, 0.45)
	b.u2 = Vector2(1.6, 0)
	for k in 7:
		var a := TAU * k / 7.0
		var p := Vector2(cos(a), sin(a)) * 16.5
		var y := MapData.height(HILL.x + p.x, HILL.y + p.y) - alien.position.y
		b.box(Vector3(p.x, y + 2.0, p.y), Vector3(0.16, 1.4, 0.16))
	for k in 48:
		var a := TAU * k / 48.0
		for r: float in [9.0, 13.0]:
			var p := Vector2(cos(a), sin(a)) * r
			b.box(Vector3(p.x, MapData.height(HILL.x + p.x, HILL.y + p.y) - alien.position.y + 0.03, p.y), Vector3(0.7, 0.04, 0.7))
	b.tube(Vector3(0, 0.5, 0), Vector3(0, 0.56, 0), 1.3, 1.3, 6)
	var m := MeshInstance3D.new()
	m.mesh = b.commit(Mats.m.prop)
	m.visibility_range_end = 420.0
	alien.add_child(m)
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		var bm := MeshInstance3D.new()
		bm.mesh = Props.mesh.cone_beam
		bm.material_override = Mats.m.beam_far
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bm.position = Vector3(cos(a) * 12.0, 0.0, sin(a) * 12.0)
		bm.set_instance_shader_parameter("beam_color", Color(0.12, 1.0, 0.42))
		bm.set_instance_shader_parameter("strength", 0.55)
		bm.set_instance_shader_parameter("night_only", 1.0)
		alien.add_child(bm)
		beams.append(bm)
	ufo = Node3D.new()
	add_child(ufo)
	var u := MB.new()
	u.col = Color(0.48, 0.52, 0.56)
	var rs := []
	for q: Array in [[-0.9, 1.6], [-0.55, 4.2], [0.0, 7.0], [0.35, 6.6], [0.9, 3.4], [1.1, 2.2]]: rs.append(MB.ring(Vector3(0, q[0], 0), q[1], q[1], 28))
	u.loft(rs)
	u.col = Color(0.16, 0.9, 0.75); u.u2 = Vector2(0.8, 0)
	u.ball(Vector3(0, 1.1, 0), Vector3(2.1, 1.5, 2.1), 16, 8)
	u.col = Color(0.2, 1.0, 0.5); u.u2 = Vector2(2.4, 0)
	for k in 14:
		var a := TAU * k / 14.0
		u.ball(Vector3(cos(a) * 6.6, -0.05, sin(a) * 6.6), Vector3.ONE * 0.28, 6, 4)
	u.tube(Vector3(0, -0.92, 0), Vector3(0, -1.0, 0), 1.3, 1.1, 16)
	var um := MeshInstance3D.new()
	um.mesh = u.commit(Mats.m.prop)
	ufo.add_child(um)
	ufo_beam = MeshInstance3D.new()
	ufo_beam.mesh = Props.mesh.cone_beam
	ufo_beam.material_override = Mats.m.beam_far
	ufo_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ufo_beam.scale = Vector3(6.5, 27, 6.5)
	ufo_beam.position.y = -0.8
	ufo_beam.set_instance_shader_parameter("beam_color", Color(0.15, 1.0, 0.5))
	ufo_beam.set_instance_shader_parameter("strength", 1.3)
	ufo.add_child(ufo_beam)
	var hl := MeshInstance3D.new()
	hl.mesh = Props.mesh.bquad
	hl.material_override = Mats.m.halo_any
	hl.scale = Vector3.ONE * 24.0
	hl.set_instance_shader_parameter("glow_color", Color(0.1, 1.0, 0.45, 0.35))
	ufo.add_child(hl)
	gun_item = MeshInstance3D.new()
	gun_item.scale = Vector3.ONE * 1.6
	alien.add_child(gun_item)

func _alien_tick(dt: float) -> void:
	var on: bool = G.sky.night > 0.55
	ufo.visible = on
	for k in beams.size():
		beams[k].visible = on
		if on:
			var a: float = G.time * 0.35 + k * 1.3
			# base no chão, aponta ao céu com leve varredura
			beams[k].basis = Basis(Vector3.RIGHT, sin(a) * 0.22) * Basis(Vector3.BACK, cos(a * 0.8) * 0.22) * Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(9, 240, 9))
	var pp: Vector3 = G.player.global_position
	var near := pp.distance_to(alien.position) < 260.0
	gun_item.visible = on and not G.has_raygun
	if gun_item.mesh == null: gun_item.mesh = G.player.weapons.meshes[5]
	gun_item.position = Vector3(0, 1.4 + sin(G.time * 2.0) * 0.12, 0)
	gun_item.rotation.y += dt * 1.4
	if not on:
		Sfx.loop("ufo", 0.0)
		return
	ufo.position = alien.position + Vector3(sin(G.time * 0.4) * 1.5, 25.0 + sin(G.time * 0.9) * 0.9, cos(G.time * 0.33) * 1.5)
	ufo.rotation.y += dt * 0.7
	Sfx.loop("ufo", 0.8 if near else 0.0, 1.0, ufo.position)
	# abdução curta: ficar parado no feixe
	var pl: Player = G.player
	var flat := Vector2(pp.x - alien.position.x, pp.z - alien.position.z).length()
	if flat < 5.5 and pp.y - alien.position.y < 16.0 and pl.vehicle == null and not pl.dead and pl.vel().length() < 1.5 and G.has_raygun:
		_abduct += dt
		if _abduct > 4.0:
			pl.velocity.y = 9.0
			if _abduct > 5.2:
				_abduct = 0.0
				found("abducao", "ABDUZIDO!", "Eles devolveram você com troco", 3000)
				pl.velocity = Vector3(8, 6, 8)
	else: _abduct = 0.0

func prompt_at(p: Vector3) -> Dictionary:
	if gun_item.visible and p.distance_to(alien.position) < 4.0: return {text = "Pegar o Raio Estelar", call = _take_gun}
	for i in GRAF.size():
		if not G.secrets.has("graf%d" % i) and p.distance_to(GRAF[i][0]) < 4.5: return {text = "Fotografar grafite", call = func() -> void: found("graf%d" % i, "GRAFITE SECRETO", "“%s”" % GRAF[i][1], 750)}
	return {}

func _take_gun() -> void:
	G.has_raygun = true
	G.player.weapons.select(5)
	found("raio", "RAIO ESTELAR", "Tecnologia que não é daqui (tecla 6)", 0)

# ---------------------------------------------------------------- Leviatã
func _build_monster() -> void:
	monster = Node3D.new()
	monster.visible = false
	add_child(monster)
	var skin := Color(0.05, 0.16, 0.17)
	for i in 13: # cabeça + dorso articulado com barbatanas
		var b := MB.new()
		var r := 2.6 * sin(PI * (i + 1.6) / 15.6) + 0.5
		b.col = skin.lerp(Color(0.10, 0.28, 0.24), i / 13.0)
		b.ball(Vector3.ZERO, Vector3(r, r * 0.9, r * 1.35), 12, 8)
		b.col = Color(0.05, 0.4, 0.42)
		b.tri(Vector3(0, r * 0.7, -r * 0.6), Vector3(0, r * 0.7, r * 0.7), Vector3(0, r * 1.9, r * 0.6), Vector3.RIGHT)
		b.tri(Vector3(0.01, r * 0.7, -r * 0.6), Vector3(0.01, r * 0.7, r * 0.7), Vector3(0.01, r * 1.9, r * 0.6), Vector3.LEFT)
		b.u2 = Vector2(0.9, 0)
		b.col = Color(0.05, 0.9, 0.8)
		for sg: float in [-1.0, 1.0]: b.ball(Vector3(sg * r * 0.93, 0.1, 0), Vector3(0.10, 0.22, r * 0.5), 5, 3)
		if i == 0:
			b.u2 = Vector2.ZERO
			b.col = skin
			b.ball(Vector3(0, -0.5, -2.2), Vector3(1.5, 0.9, 2.2), 12, 7) # focinho
			b.col = Color(0.35, 0.05, 0.08); b.ball(Vector3(0, -1.05, -2.5), Vector3(1.2, 0.35, 1.9), 10, 5)
			b.col = Color(0.92, 0.90, 0.80)
			for k in 7:
				for sg: float in [-1.0, 1.0]: b.tube(Vector3(sg * (1.25 - k * 0.09), -0.75, -1.6 - k * 0.42), Vector3(sg * (1.2 - k * 0.09), -1.55, -1.7 - k * 0.42), 0.13, 0.01, 5)
			b.u2 = Vector2(2.2, 0); b.col = Color(1.0, 0.78, 0.1)
			for sg: float in [-1.0, 1.0]: b.ball(Vector3(sg * 1.35, 0.85, -1.5), Vector3(0.34, 0.34, 0.34), 8, 5)
		var m := MeshInstance3D.new()
		m.mesh = b.commit(Mats.m.prop)
		monster.add_child(m)
		segs.append(m)
	var tb := MB.new()
	tb.col = Color(0.07, 0.22, 0.21)
	tb.tube(Vector3(0, -0.15, 0), Vector3(0, 1.15, 0), 0.5, 0.42, 8)
	tb.col = Color(0.75, 0.40, 0.45)
	for k in 3: tb.ball(Vector3(0, 0.2 + k * 0.35, -0.44), Vector3(0.16, 0.13, 0.08), 6, 4)
	var tm := tb.commit(Mats.m.prop)
	for t in 5:
		var arr: Array[MeshInstance3D] = []
		for k in 9:
			var m := MeshInstance3D.new()
			m.mesh = tm
			monster.add_child(m)
			arr.append(m)
		tents.append(arr)
	hit_area = MonsterHit.new()
	hit_area.owner_sys = self
	hit_area.collision_layer = 16
	hit_area.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 4.2
	cs.shape = sp
	hit_area.add_child(cs)
	monster.add_child(hit_area)

class MonsterHit extends Area3D:
	var owner_sys: Node
	func hit(d: float, p: Vector3, dir: Vector3, by_player: bool) -> void: owner_sys.monster_hit(d, p, dir, by_player)

func monster_hit(d: float, p: Vector3, dir: Vector3, by_player: bool) -> void:
	if monster_on < 0.5 or not by_player: return
	G.fx.hit_person(p, dir)
	monster_hp -= d
	G.hud.hitmark(monster_hp <= 0.0)
	if monster_hp <= 0.0:
		_retreat = 60.0
		Sfx.play("roar", monster.position, 8.0, 0.7)
		if not found("leviata", "LEVIATÃ DERROTADO", "O mar de Gangster City está em paz... por ora", 30000): G.add_money(5000)

func _monster_tick(dt: float) -> void:
	var pl: Player = G.player
	var pp := pl.global_position
	var sd := MapData.shore_d(Vector2(pp.x, pp.z))
	var deep := sd > 235.0 and pp.y < 14.0 # quem passa voando alto não chama o bicho
	if pp.y > 22.0: _deep_t = 0.0
	_retreat = maxf(_retreat - dt, 0.0)
	_deep_t = _deep_t + dt if deep else maxf(_deep_t - dt * 2.0, 0.0)
	var want := (force_monster and sd > 90.0 and pp.y < 30.0) or (_deep_t > 6.0 and _retreat <= 0.0)
	if want and monster_on <= 0.0 and _retreat <= 0.0:
		monster_hp = 1600.0
		monster_t = randf() * TAU
		_roar_t = 0.5
		_atk_t = 5.0
		found("avistou", "ALGO SE MOVE NAS PROFUNDEZAS", "Você encontrou o Leviatã", 1500)
	monster_on = move_toward(monster_on, 1.0 if want else 0.0, dt * 0.35)
	monster.visible = monster_on > 0.01
	if not monster.visible: return
	monster_t += dt * 0.32
	var R := 24.0
	var ce := Vector3(pp.x, 0, pp.z)
	if monster.position == Vector3.ZERO or monster.position.distance_to(ce) > 90.0: monster.position = ce
	monster.position = monster.position.lerp(ce, minf(dt * 0.7, 1.0))
	monster.position.y = 0.0
	var t: float = G.time
	for i in segs.size():
		var a := monster_t - i * 0.135
		var r := R + sin(a * 2.0) * 4.0
		var y := MapData.WATER_Y + sin(t * 1.5 - i * 0.75) * 2.1 - 0.7 - (1.0 - monster_on) * 9.0
		if i == 0: y += 3.4 + sin(t * 1.1) * 0.8
		elif i == 1: y += 1.6
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		segs[i].position = p
		var a2 := a + 0.05
		var nx := Vector3(cos(a2) * r, y + cos(t * 1.5 - i * 0.75) * 0.5, sin(a2) * r)
		if i == 0: nx = p.lerp(Vector3(0, 0.5, 0), 0.4) if _atk_t < 1.2 else nx
		segs[i].basis = Basis.looking_at(nx - p, Vector3.UP)
	hit_area.position = segs[0].position
	for q in tents.size():
		var a := monster_t * -0.5 + TAU * q / 5.0
		var base := Vector3(cos(a) * 13.0, MapData.WATER_Y - 2.0 - (1.0 - monster_on) * 12.0, sin(a) * 13.0)
		var bas := Basis(Vector3.UP, -a + PI * 0.5)
		var slam := clampf(1.0 - absf(_atk_t - 0.25) * 2.2, 0.0, 1.0) if q == int(monster_t * 7.0) % 5 else 0.0
		var p := base
		for k in 9:
			var bend := sin(t * 1.7 + q * 1.9 - k * 0.55) * 0.20 + slam * 0.26
			bas = bas * Basis(Vector3.RIGHT, bend) * Basis(Vector3.BACK, cos(t * 1.2 + q - k * 0.4) * 0.10)
			var sc := 1.25 - k * 0.12
			tents[q][k].transform = Transform3D(bas.scaled_local(Vector3(sc, 1.25, sc)), p)
			p += bas.y * 1.25
	_roar_t -= dt
	if _roar_t <= 0.0:
		_roar_t = randf_range(6.0, 10.0)
		Sfx.play("roar", monster.position + segs[0].position, 8.0, randf_range(0.7, 0.95))
		pl.shake(0.5)
		G.fx.splash(monster.position + segs[0].position, 5.0)
	_atk_t -= dt
	if _atk_t <= 0.0 and want:
		_atk_t = randf_range(3.2, 5.0)
		G.fx.splash(pp, 4.0)
		pl.shake(0.8)
		if pl.vehicle:
			pl.vehicle.damage(9.0, false)
			pl.vehicle.apply_central_impulse(Vector3(randf() - 0.5, 0.5, randf() - 0.5) * pl.vehicle.mass * 7.0)
			pl.hurt(12.0, monster.position)
		else: pl.hurt(24.0, monster.position)

# ---------------------------------------------------------------- colecionáveis e rampas
func _build_collect() -> void:
	var b := MB.new() # flamingo dourado
	b.col = Color(1.0, 0.72, 0.18)
	b.u2 = Vector2(0.35, 0)
	b.ball(Vector3(0, 0.72, 0.05), Vector3(0.16, 0.15, 0.26), 8, 6)
	b.tube(Vector3(0, 0, 0.03), Vector3(0, 0.62, 0.05), 0.02, 0.02, 5); b.tube(Vector3(0, 0, 0.03), Vector3(0, 0.02, -0.1), 0.02, 0.02, 4)
	for q: Array in [[Vector3(0, 0.78, -0.16), Vector3(0, 0.95, -0.28)], [Vector3(0, 0.95, -0.28), Vector3(0, 1.15, -0.22)], [Vector3(0, 1.15, -0.22), Vector3(0, 1.27, -0.27)]]: b.tube(q[0], q[1], 0.045, 0.038, 6)
	b.ball(Vector3(0, 1.28, -0.31), Vector3(0.05, 0.05, 0.08), 6, 4); b.tube(Vector3(0, 1.27, -0.38), Vector3(0, 1.20, -0.47), 0.03, 0.01, 5)
	var fm := b.commit(Mats.m.prop)
	for i in FLAMINGOS.size():
		var n := MeshInstance3D.new()
		n.mesh = fm
		n.position = _h(FLAMINGOS[i]) + Vector3.UP * 0.15
		n.visibility_range_end = 90.0
		var hl := MeshInstance3D.new()
		hl.mesh = Props.mesh.bquad
		hl.material_override = Mats.m.halo_any
		hl.position.y = 0.8
		hl.scale = Vector3.ONE * 2.2
		hl.set_instance_shader_parameter("glow_color", Color(1.0, 0.7, 0.2, 0.3))
		n.add_child(hl)
		add_child(n)
		n.visible = not G.secrets.has("flam%d" % i)
		flam.append(n)
	var gb := MB.new()
	gb.col = Color(0.32, 0.30, 0.31)
	gb.box(Vector3.ZERO, Vector3(5.2, 2.6, 0.25))
	var gm := gb.commit(Mats.m.prop)
	for i in GRAF.size():
		var root := Node3D.new()
		root.position = GRAF[i][0]
		root.rotation.y = PI * 0.5 if i in [0, 2, 3] else 0.0
		var w := MeshInstance3D.new()
		w.mesh = gm
		w.position.y = -0.8
		w.visibility_range_end = 160.0
		root.add_child(w)
		for sg: float in [-1.0, 1.0]:
			var l := Label3D.new()
			l.text = GRAF[i][1]
			l.font = load("res://assets/barlow6.woff2")
			l.font_size = 96
			l.pixel_size = 0.006
			l.outline_size = 24
			l.modulate = [Color(1, 0.2, 0.6), Color(0.1, 0.9, 1.0), Color(0.4, 1.0, 0.3)][i % 3]
			l.outline_modulate = Color(0.05, 0.02, 0.1)
			l.position = Vector3(0, -0.7, 0.14 * sg)
			l.rotation = Vector3(0, 0.0 if sg > 0 else PI, 0.06)
			l.visibility_range_end = 60.0
			root.add_child(l)
		add_child(root)

func on_jump(from: Vector3, dist: float) -> void:
	if from.distance_to(Landmarks.RAMP_TOP) < 16.0 and dist > 24.0: found("rampa", "SALTO CINEMATOGRÁFICO", "Você voou sobre a orla", 5000)

func _process(dt: float) -> void:
	if G.state == G.S.PAUSE: return
	_alien_tick(dt)
	_monster_tick(dt)
	var pp: Vector3 = G.player.global_position
	for i in flam.size():
		if flam[i].visible:
			flam[i].rotation.y += dt
			if G.is_play() and pp.distance_to(flam[i].position) < 2.6:
				flam[i].visible = false
				var n := 1
				for k: String in G.secrets: if k.begins_with("flam"): n += 1
				found("flam%d" % i, "FLAMINGO DOURADO %d/%d" % [n, flam.size()], "Colecionável raro", 1000)
				if n == flam.size(): found("todos_flam", "COLEÇÃO COMPLETA", "Todos os flamingos dourados", 50000)

func total() -> int: return FLAMINGOS.size() + GRAF.size() + 6
