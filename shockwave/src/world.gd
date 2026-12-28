class_name World extends Node3D
var dist: District
var player: Player
var look: Look
var mis: Mission
var hud
var menus
var main
var fx: FX
var id := ""
var def := {}
var room := -1
var zoneh := 0
var safe := false
var last_safe := Vector3.ZERO
var rings: Array = []
var respawn_t := 0.0
var kills := 0
var t_run := 0.0
var wave := 0
var wave_left := 0
var wave_wait := 0.0
var floor_n := 1
var run_time := 60.0
var beacons := 0
var boss_n := 0
var spawn_q: Array = []
var ended := false
var fight_t := 0.0

func load_district(id_: String, step: Callable) -> void:
	G.world = self; id = id_; fx = FX.new(); add_child(fx); dist = District.new(); add_child(dist)
	var camp: bool = G.mode == "campanha"
	if id == "hub":
		safe = true; def = {id = "hub", n = "Estação Zero", sub = "O último lugar com café", main = [], side = [], ros = ["rasteiro"], act = 0}; await dist.build("hub", 4242, [6], "radial", false, step)
	elif camp:
		def = G.ddef(id); await dist.build(def.th, hash(id) % 100000 + G.s.volta * 5000, def.rooms, def.style, false, step)
	else:
		var th: String = ["cobre", "neon", "olho", "forja", "cassino", "catedral", "jardim", "palacio", "clinica", "linha"][floor_n % 10 if G.mode == "descida" else {"sobrevivencia":3, "chefes":5, "corrida":9}[G.mode]]
		var rm: Array = {"sobrevivencia":[6], "chefes":[2], "descida":[5 + mini(3, floor_n / 3)], "corrida":[14]}[G.mode]
		var pool := ["rasteiro", "vigia", "cao", "saltador", "granadeiro", "caldeireiro", "drone", "ausente", "fornalha", "geleiro", "corista", "automato"]
		def = {id = "modo", n = {"sobrevivencia":"Turno Extra", "chefes":"Galeria dos Regentes", "descida":"A Descida — nível %d" % floor_n, "corrida":"Corrida da Linha"}[G.mode], sub = "", main = [], side = [], ros = pool.slice(0, clampi(3 + (floor_n if G.mode == "descida" else 3), 3, 12)), act = 1 + (floor_n % 3)}
		await dist.build(th, randi() % 99999, rm, "mixed" if G.mode != "corrida" else "spine", G.mode == "descida", step)
	player = Player.new(); player.w = self; add_child(player)
	var r0: Rect2i = dist.g.rooms[0].r; var c0: Vector2i = dist.g.near_free(r0.position + r0.size / 2); player.global_position = dist.g.center(c0) + Vector3.UP * .2; last_safe = player.global_position
	if not dist.g.rooms[0].links.is_empty(): var c: Rect2i = dist.g.rooms[dist.g.rooms[0].links[0]].r; var v := dist.g.center(c.position + c.size / 2) - player.global_position; player.yaw = atan2(-v.x, -v.z)
	hud.world = self; hud.start(); await step.call(.93, "Dando corda nos relógios")
	look = Look.new(); add_child(look); look.setup(self); _furnish(); mis = Mission.new(); add_child(mis)
	if camp and id != "hub": mis.start(self, def, G.dist(id)); _populate()
	else: mis.w = self; mis.def = def; mis.st = {obj = 0, prog = 0, zone = 9, side = {}}; dist.open_zone(9, true); _mode_start()
	Snd.music(dist.th.m)
	hud.banner(def.n, def.sub)
	if camp and id != "hub":
		var ds: Dictionary = G.dist(id)
		if not ds.has("intro"):
			ds.intro = true; for q in def.ini: hud.radio(q[0], q[1])
			if G.s.volta > 1 and id == "cais": for q in Story.VOLTA: hud.radio(q[0], q[1])
			G.s.hp = maxf(G.s.hp, G.max_hp() * .6)

## ---- mobilia funcional
func add_use(kind: String, t: Transform3D, data := {}, need := "") -> Usable:
	var u := Usable.new(); u.kind = kind; u.data = data; u.need = need; u.transform = t; add_child(u); return u
func _spot(kinds: Array, z := -1):
	for r in dist.g.rooms:
		if (kinds.is_empty() or r.kind in kinds) and (z < 0 or r.zone == z) and not r.spots.is_empty(): return r.spots.pop_back()
	return null
func _put(kind: String, kinds: Array, z := -1, data := {}) -> Usable:
	var t = _spot(kinds, z)
	if t == null: t = _spot([], z)
	return add_use(kind, t, data) if t != null else null
func _furnish() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = hash(id) + G.s.volta; var camp: bool = G.mode == "campanha"; var ds: Dictionary = G.dist(id) if camp else {got = {}}
	if id == "hub":
		for k in ["bonde", "loja", "bancada", "tear", "valvulas", "medico", "quadro"]: _put(k, ["inicio", "praca"])
		_put("npc", ["praca"], -1, {n = "Benício Tull", who = "B", head = 1, col = Color(.4, .28, .2)}); _put("npc", ["praca"], -1, {n = "Iara Tull", who = "I", head = 0, col = Color(.2, .4, .42)}); _put("npc", [], -1, {n = "Quitéria", who = "Q", head = 4, col = Color(.5, .25, .32)}); _put("loja", ["loja", "deposito"]); return
	_put("bonde" if camp else "resson", ["inicio"])
	var zs: int = dist.g.rooms[-1].zone if dist.g.rooms[-1].kind != "cofre" else 2
	for z in range(0, mini(3, zs + 1)):
		if camp or G.mode != "corrida": _put("loja", ["loja", "praca"], z)
		if camp: _put("resson", ["praca", "salao"], z); _put("medico", ["aposento", "salao"], z)
	if G.mode != "corrida": _put("bancada", ["oficina"]); _put("tear", ["salao"]); if not camp: _put("medico", []); _put("valvulas", [])
	if camp:
		for i in def.logs.size(): _put("diario", [], [0, 1, 1, 2][i], {i = i, n = "Diário: " + def.logs[i][0]})
	# fechaduras de cofre
	for d in dist.doors:
		if d.cor.lock != 2: continue
		var k := "cofre%d" % dist.doors.find(d)
		if ds.got.has(k): dist.open_door(d, true); continue
		var ax: int = d.cor.ax; var a: Dictionary = dist.g.rooms[d.cor.a if dist.g.rooms[d.cor.b].kind == "cofre" else d.cor.b]; var c: Rect2i = a.r; var mid := Vector3((c.position.x + c.size.x / 2.0) * 3, d.p.y, (c.position.y + c.size.y / 2.0) * 3)
		var off := Vector3.ZERO; off[0 if ax == 0 else 2] = signf(mid[0 if ax == 0 else 2] - d.p[0 if ax == 0 else 2]) * .45
		var u := add_use("chave", Transform3D(Basis(Vector3.UP, atan2(-off.x, -off.z)), d.p + off)); u.on_use = func(q): menus.hack(_vault.bind(q, d, k), true)
	# caixas, itens, barris
	var n := 0
	for i in dist.g.rooms.size():
		var r: Dictionary = dist.g.rooms[i]
		if r.kind == "cofre":
			for j in 2: if not r.spots.is_empty(): _box("cofre", r.spots.pop_back(), "v%d_%d" % [i, j], ds)
			if not ds.got.has("vv%d" % i): drop(dist.g.center(r.r.position + Vector2i(1, 1)), "valve", _valve(rng), 1, "vv%d" % i)
			continue
		if r.has("balcony") and not ds.got.has("bal%d" % i): drop(r.balcony, "ether", "", 40, "bal%d" % i); drop(r.balcony + Vector3(1, 0, 0), "money", "", 60, "balm%d" % i)
		if r.spots.size() > 2 and rng.randf() < .75: _box("caixa", r.spots.pop_back(), "c%d" % i, ds)
		var fc: Array = dist.g.free_cells(i)
		if fc.is_empty(): continue
		for j in 1 + int(r.big):
			if rng.randf() < .55: n += 1; var k := "i%d_%d" % [i, j]; var p := dist.g.center(fc[rng.randi_range(0, fc.size() - 1)]); if not ds.got.has(k): _loot_at(p + Vector3(.6, 0, .6), rng.randf(), k)
		if r.kind != "inicio" and rng.randf() < .55:
			var b := Things.Barrel.new(); b.el = ["explosao", "explosao", "choque", "gelo"][rng.randi_range(0, 3)]; var bp = _corner(fc, rng); if bp != null: b.position = bp; add_child(b)
			else: b.free()
	# arma nova a cada setor (ordem fixa garante o arsenal completo)
	if camp:
		var order := {fundicao = "costureira", rebite = "trovao", mercado = "pomar", maquinas = "agulha", vesper = "fole", teatro = "arpao", mnemo = "tesla", cassino = "meridiano"}
		if order.has(id) and not G.s.w.has(order[id]): drop(mis_pt(1), "weapon", order[id], 1)
func _vault(ok: bool, q, d: Dictionary, k: String) -> void:
	if ok and q.active: q.active = false; G.dist(id).got[k] = true; dist.open_door(d); q.queue_free()
## quina onde nenhuma rota passa na diagonal
func _corner(fc: Array, rng: RandomNumberGenerator):
	for t in 12:
		var c: Vector2i = fc[rng.randi_range(0, fc.size() - 1)]; var sx := rng.randi_range(0, 1) * 2 - 1; var sy := rng.randi_range(0, 1) * 2 - 1
		if dist.g.nav.is_point_solid(c + Vector2i(sx, 0)) or dist.g.nav.is_point_solid(c + Vector2i(0, sy)): return dist.g.center(c) + Vector3(sx * 1.08, 0, sy * 1.08)
	return null
func mis_pt(z: int) -> Vector3:
	for i in dist.g.rooms.size():
		if dist.g.rooms[i].zone == z and dist.g.rooms[i].kind != "cofre": var fc: Array = dist.g.free_cells(i); return dist.g.center(fc[fc.size() / 3])
	return player.global_position
func _valve(rng: RandomNumberGenerator) -> String:
	var l := DB.VALVES.keys().filter(func(v): return not G.s.valves.has(v)); return l[rng.randi_range(0, l.size() - 1)] if not l.is_empty() else "catador"
func reward_valve() -> void: var r := RandomNumberGenerator.new(); r.randomize(); drop(player.global_position + player.fwd() * 2, "valve", _valve(r), 1)
func _box(kind: String, t: Transform3D, key: String, ds: Dictionary) -> void:
	var u := add_use(kind, t); if ds.got.has(key): u.active = false
	u.data.key = key
	if kind == "cofre": u.on_use = func(q): menus.hack(func(ok): if ok and q.active: _open_box(q, true, ds))
	else: u.on_use = func(q): _open_box(q, false, ds)
func _open_box(q, rich: bool, ds: Dictionary) -> void:
	q.active = false; ds.got[q.data.key] = true; Snd.at("door", q.global_position, -8, 1.8); var f: Vector3 = q.global_position - q.global_basis.z
	drop(f, "money", "", randi_range(60, 130) if rich else randi_range(8, 30))
	for i in 3 if rich else 1: _loot_at(f + Vector3(randf_range(-.6, .6), 0, randf_range(-.6, .6)), randf(), "")
	if rich: drop(f - q.global_basis.z * .4, "ether", "", 25)
func drop(p: Vector3, kind: String, id_: String, n: int, key := "") -> Things.Drop:
	var d := Things.Drop.new(); d.kind = kind; d.id = id_; d.n = n; d.position = p; add_child(d)
	d.key = key
	return d
func _loot_at(p: Vector3, r: float, key: String) -> void:
	var L: float = G.df().loot
	if r < .28 * L: _ammo_drop(p, key)
	elif r < .28 * L + .16 * L: drop(p, "kit", "", 1, key)
	elif r < .28 * L + .34 * L: drop(p, "pilha", "", 1, key)
	else: drop(p, "money", "", randi_range(10, 26), key)
func _ammo_drop(p: Vector3, key := "") -> void:
	var l: Array = G.s.w.keys().filter(func(x): return x != "gancho")
	if l.is_empty(): drop(p, "money", "", 12, key); return
	var id_: String = G.s.cw if G.s.cw != "gancho" and randf() < .45 else l[randi() % l.size()]; var sub := 0 if randf() < .72 else randi_range(1, 2)
	var d := drop(p, "ammo", id_, maxi(1, int(DB.WEAPONS[id_].mag * (1.1 if sub == 0 else .5) * (1 + G.attr("ammo")))), key); d.sub = sub
func drop_ammo(p: Vector3, id_: String, sub: int, n: int) -> void: var d := drop(p - Vector3.UP * .4, "ammo", id_, n); d.sub = sub

## ---- inimigos
func level() -> float:
	if G.mode == "campanha": return 1.0 + G.dindex(id) * .13 + (G.s.volta - 1) * 1.1
	if G.mode == "sobrevivencia": return 1.0 + wave * .11
	if G.mode == "descida": return 1.0 + (floor_n - 1) * .22
	return 1.0 + boss_n * .14
func spawn(k: String, p: Vector3, el := false) -> Enemy:
	var e := Enemy.new(); e.setup(self, k, level(), false, el); e.position = p + Vector3.UP * (.15 if DB.ENEMIES[k].ai != "fly" else 2.0); e.home = p; e.rotation.y = randf() * TAU; add_child(e); return e
func spawn_near(k: String, p: Vector3) -> void:
	var g := dist.g; var c := g.cell(p); var best := c
	for i in 24:
		var q := c + Vector2i(randi_range(-7, 7), randi_range(-7, 7))
		if g.at(q) == 0 or g.nav.is_point_solid(q) or g.center(q).distance_to(player.global_position) < 8: continue
		var pt := g.nav.get_id_path(q, g.near_free(c)); if pt.is_empty() or pt.size() > 14: continue
		best = q
		if not clear(g.center(q) + Vector3.UP * 1.5, player.eye()): break
	var e := spawn(k, g.center(g.near_free(best)), randf() < .06 + .02 * G.s.volta); e.st = "luta"; FX.burst(e.mid(), Color(.4, .9, 1), 1.4)
func spawn_add(k: String, p: Vector3) -> void: spawn_near(k, p)
func spawn_boss(k: String, p: Vector3) -> Enemy:
	var e := Enemy.new(); e.setup(self, k, level(), true); e.position = p + Vector3.UP * .2; e.home = p; e.st = "luta"; e.t_atk = 2.5; add_child(e); hud.boss_intro(e); Snd.music("chefe"); Snd.play("roar"); shake(.6); return e
func _populate() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = hash(id) + G.s.volta * 77 + int(G.s.kills)
	var full: bool = not G.dist(id).done
	for i in dist.g.rooms.size():
		var r: Dictionary = dist.g.rooms[i]
		if r.kind in ["inicio", "cofre", "chefe"]: continue
		var n := (3 + int(G.dindex(id) / 6) if r.big else rng.randi_range(1, 2)); if not full: n = n / 2 + 1
		var fc: Array = dist.g.free_cells(i)
		if fc.is_empty(): continue
		for j in n: spawn(def.ros[rng.randi_range(0, def.ros.size() - 1)], dist.g.center(fc[rng.randi_range(0, fc.size() - 1)]), rng.randf() < .05 + .05 * G.s.volta)
	if G.dindex(id) > 0 and G.dist(id).bell == 0:
		var b: Array = mis._rooms(1, "praca"); if b.is_empty(): b = mis._rooms(1)
		var fc: Array = dist.g.free_cells(b[0]); spawn("colosso", dist.g.center(fc[fc.size() / 2]))
	for i in rng.randi_range(1, 2) if G.dindex(id) > 3 else 0:
		var t = _spot([], 1 + i % 2)
		if t != null: var e := spawn("torre", t.origin); e.rotation.y = t.basis.get_euler().y
func on_kill(e: Enemy, by) -> void:
	if e.t_charm > 0 and by != player: pass
	kills += 1; G.s.kills += 1; G.s.scan[e.id] = int(G.s.scan.get(e.id, 0)) + 1
	if int(G.s.scan[e.id]) in [8, 16, 24] and not e.boss: hud.toast("Estudo de %s: +10%% de dano" % e.d.n)
	mis.killed(e)
	if e.boss:
		hud.boss_end(); clear_nodes(); G.ether(120); G.money(200 + 30 * boss_n); Snd.music(dist.th.m); shake(.8)
		for q in get_tree().get_nodes_in_group("foe"): if q.st == "luta" and q != e: q.hurt(9999, "explosao", q.mid(), false, player)
		if G.mode == "chefes": boss_n += 1; wave_wait = 14.0; G.record("chefes", boss_n); if boss_n >= DB.BORDER.size(): _mode_end(true)
		return
	var p := e.global_position; var L: float = G.df().loot
	if randf() < .8: drop(p, "money", "", int(e.d.pay * randf_range(.7, 1.3) * (2.5 if e.elite else 1.0)))
	if randf() < .34 * L: _ammo_drop(p + Vector3(.5, 0, .3))
	if randf() < .09 * L: drop(p + Vector3(-.5, 0, .2), "kit", "", 1)
	if randf() < .13 * L: drop(p + Vector3(.2, 0, -.5), "pilha", "", 1)
	if e.elite: drop(p + Vector3(.3, 0, .6), "ether", "", 12)
	if e.id == "colosso":
		var u := add_use("eco", Transform3D(Basis(), p + Vector3(0, 0, .8)))
		u.on_use = func(q): menus.choice("O sino se parte e um eco sai, piscando. Onde ele vai morar na Estação Zero?", ["Na Oficina: +3% de dano das armas", "No Jardim de Iara: +8 de vida máxima", "Na Rádio: +4% de dano das Centelhas"], _echo.bind(q, p))
	if G.attr("nova") > 0 and randf() < G.attr("nova"): element(e.mid(), "choque", 20); FX.burst(e.mid(), Color(.4, .9, 1), 4); for q in foes_near(e.mid(), 5): q.hurt.call_deferred(30, "choque", q.mid(), false, null)
	if G.mode in ["sobrevivencia", "descida"]: wave_left -= 1

func _echo(i: int, q, p: Vector3) -> void:
	q.active = false; q.queue_free(); G.ether(90); FX.burst(p + Vector3.UP, Color(.5, 1, .95), 3, .6); Snd.play("heal")
	var k: String = ["gun", "hp", "power"][i]; G.s.free += 1
	if G.mode == "campanha":
		G.s.eco[k] = int(G.s.eco.get(k, 0)) + 1; G.dist(id).bell = 1; G.save_game()
		hud.radio("I", ["Chegou alguém na Oficina. Já está reclamando das ferramentas. Bom sinal.", "Tem um eco novo regando o girassol. Regando com luz. Está funcionando.", "Papai deu um microfone ao recém-chegado. Agora são dois que não param de falar."][i])

## ---- fisica auxiliar
func ray(a: Vector3, b: Vector3, mask: int, ex = null) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask); var l: Array[RID] = []
	for e in (ex if ex is Array else [ex]): if e is CollisionObject3D and is_instance_valid(e): l.append(e.get_rid())
	q.exclude = l; return get_world_3d().direct_space_state.intersect_ray(q)
func clear(a: Vector3, b: Vector3) -> bool: return ray(a, b, 1).is_empty()
func walkable(a: Vector3, b: Vector3) -> bool:
	var n := int(a.distance_to(b) / 1.0) + 1
	for i in range(1, n + 1):
		var c := dist.g.cell(a.lerp(b, float(i) / n)); if dist.g.at(c) == 0 or dist.g.nav.is_point_solid(c): return false
	return true
func foes_near(p: Vector3, r: float) -> Array: return get_tree().get_nodes_in_group("foe").filter(func(e): return not e.dead() and e.mid().distance_to(p) < r + (e.d.get("size", 1.0) - 1.0))
func shake(v: float) -> void: player.shake_ = minf(1.2, player.shake_ + v)
func noise(p: Vector3, r: float) -> void:
	for e in get_tree().get_nodes_in_group("foe"): if e.st == "ronda" and e.angry and e.global_position.distance_to(p) < r and absf(e.global_position.y - p.y) < 6: e.st = "luta"; e.t_lost = 0
func explode(p: Vector3, r: float, dmg: float, el: String, foe: bool, by) -> void:
	var c: Color = {"choque": Color(.4, .85, 1), "gelo": Color(.7, .95, 1)}.get(el, Color(1, .55, .15)); FX.burst(p, c, r, .35); FX.burst(p, Color(1, .95, .8), r * .5, .2); FX.flash(p, c, 5, r * 3, .3); FX.bits(p, c, 14, 8); Snd.at("boom", p, 2); shake(clampf(1.2 - p.distance_to(player.global_position) / 14.0, 0, .7)); element(p, el if el != "explosao" else "fogo", dmg)
	for e in foes_near(p, r):
		if foe and e == by: continue
		var k: float = 1.0 - .55 * clampf(e.mid().distance_to(p) / r, 0, 1); e.hurt(dmg * k * (.5 if foe else 1.0), el, e.mid(), false, by if is_instance_valid(by) else null)
		if not e.dead(): e.push((e.mid() - p).normalized() * 8 + Vector3.UP * 4); if el == "gelo": e.freeze(4)
	var d := player.eye().distance_to(p)
	if d < r and (foe or true): player.damage(dmg * (1.0 - .6 * d / r) * (1.0 if foe else .35), el, by if foe else null)
	for b in get_tree().get_nodes_in_group("barril"): if not b.gone and b.global_position.distance_to(p) < r and not b.held: get_tree().create_timer(.12, false).timeout.connect(func(): if is_instance_valid(b): b.blow())
func element(p: Vector3, el: String, dmg: float) -> void:
	for u in get_tree().get_nodes_in_group("use"): if u.need == el and u.global_position.distance_to(p) < 3.0: u.element(el)
	for q in dist.puddles:
		if Vector2(q.p.x - p.x, q.p.z - p.z).length() > q.r + .8 or absf(q.p.y - p.y) > 2.5: continue
		if q.k == "agua" and el == "choque":
			q.mt.set_shader_parameter("hot", 1.0); get_tree().create_timer(1.5, false).timeout.connect(func(): q.mt.set_shader_parameter("hot", 0.0)); Snd.at("shock", q.p)
			for e in foes_near(q.p, q.r + 1): e.hurt(dmg * 1.4, "choque", e.mid(), false, player); if not e.boss: e.t_stun = 3.5
			if player.global_position.distance_to(q.p) < q.r: player.damage(10, "choque", null)
		elif q.k == "oleo" and el == "fogo" and q.t <= 0: q.t = 7.0; Snd.at("fire", q.p)
func ignite_at(p: Vector3, el: String) -> void: if el in ["fogo", "choque"]: element(p, el, 14)
func add_trap(p: Vector3, k: String, d: float, c: Color) -> void:
	var l := get_tree().get_nodes_in_group("trap"); if l.size() > 5: l[0].queue_free()
	var t := Things.Trap.new(); t.kind = k; t.dmg = d; t.c = c; t.position = p; add_child(t)
func shockring(p: Vector3, r: float, d: float, c: Color) -> void: FX.ring(p, c, r, r / 11.0); rings.append({p = p, r = 0.5, m = r, d = d, hit = false})
func mortar(p: Vector3, d: float, c: Color) -> void:
	p.y = dist.g.h_at(p); FX.ring(p, c, 3.0, .95, .08); Snd.at("launcher", p, -6)
	get_tree().create_timer(1.05, false).timeout.connect(func(): if is_inside_tree(): FX.line(p + Vector3.UP * 14, p, c, .15, .15); explode(p + Vector3.UP * .3, 3.2, d, "explosao", true, null))
func spawn_nodes(b: Enemy) -> void:
	clear_nodes(); var g := dist.g; var c := g.cell(b.home)
	for i in 3:
		var n := Things.Node_.new(); n.hp = 45 * G.df().hp * level(); var q := g.near_free(c + [Vector2i(4, 0), Vector2i(-3, 3), Vector2i(-2, -4)][i]); n.position = g.center(q); add_child(n)
	hud.toast("Destrua os três nodos do escudo!")
func nodes_left() -> int: return get_tree().get_nodes_in_group("nodo").size()
func clear_nodes() -> void: for n in get_tree().get_nodes_in_group("nodo"): n.remove_from_group("nodo"); n.queue_free()

func _physics_process(dt: float) -> void:
	if not is_instance_valid(player) or mis == null: return
	for q in rings:
		q.r += dt * 11; var ds := Vector2(player.global_position.x - q.p.x, player.global_position.z - q.p.z).length()
		if not q.hit and absf(ds - q.r) < .7 and player.global_position.y < q.p.y + .55 and player.global_position.y > q.p.y - 2: q.hit = true; player.damage(q.d, "choque", null); player.shove((player.global_position - q.p).normalized() * 6 + Vector3.UP * 3)
	rings = rings.filter(func(q): return q.r < q.m)
	for q in dist.puddles:
		if q.t <= 0: continue
		q.t -= dt
		if Engine.get_physics_frames() % 14 == 0:
			for i in 3: FX.burst(q.p + Vector3(randf_range(-q.r, q.r) * .7, .3, randf_range(-q.r, q.r) * .7), Color(1, .45, .1), .8, .4)
			for e in foes_near(q.p, q.r + .4): e.ignite(3, 7 * level())
			if player.global_position.distance_to(q.p) < q.r: player.damage(3, "fogo", null, true)
func _process(dt: float) -> void:
	if ended or not is_instance_valid(player) or mis == null: return
	G.s.time += dt; t_run += dt; var r := dist.g.room_at(player.global_position)
	if r >= 0 and r != room:
		room = r; var q: Dictionary = dist.g.rooms[r]
		if not q.seen: q.seen = true; if G.mode == "campanha" and id != "hub" and not G.dist(id).seen.has(r): G.dist(id).seen.append(r); G.money(4)
	var hot := get_tree().get_nodes_in_group("foe").any(func(e): return e.st == "luta" and e.angry and e.sees)
	fight_t = 5.0 if hot else fight_t - dt
	if not hud.has_boss(): Snd.music("luta" if fight_t > 0 and not safe else dist.th.m)
	if G.mode == "campanha" and not safe:
		respawn_t += dt
		if respawn_t > 50:
			respawn_t = 0
			if get_tree().get_nodes_in_group("foe").size() < 12:
				var rs := []
				for i in dist.g.rooms.size():
					var q: Dictionary = dist.g.rooms[i]; if q.zone <= mis.st.zone and q.kind not in ["inicio", "cofre", "chefe"] and i != room and not dist.g.rooms[i].links.has(room): rs.append(i)
				if not rs.is_empty(): var fc: Array = dist.g.free_cells(rs[randi() % rs.size()]); if not fc.is_empty(): spawn(def.ros[randi() % def.ros.size()], dist.g.center(fc[randi() % fc.size()]), randf() < .1)
	elif G.mode != "campanha": _mode(dt)
	if not is_instance_valid(player): return
	player.torch.visible = dist.light_at(player.global_position).v < .75

## ---- modos extras
func _mode_start() -> void:
	match G.mode:
		"campanha": pass
		"sobrevivencia", "chefes": wave_wait = 12; hud.toast("Prepare-se: compre o que precisar")
		"descida":
			wave_left = 0
			for i in range(1, dist.g.rooms.size()):
				var fc := dist.g.free_cells(i)
				if fc.is_empty() or dist.g.rooms[i].kind == "cofre": continue
				for j in 2 + mini(3, floor_n / 3): spawn(def.ros[randi() % def.ros.size()], dist.g.center(fc[randi() % fc.size()]), randf() < .06 + floor_n * .015); wave_left += 1
			G.record("descida", floor_n)
		"corrida": run_time = 45; _beacon()
func _beacon() -> void:
	var l := range(1, dist.g.rooms.size()).filter(func(x): return x != room and dist.g.rooms[x].kind != "cofre"); var i: int = l[randi() % l.size()]
	var fc := dist.g.free_cells(i); mis.target_pos = dist.g.center(fc[randi() % fc.size()]); FX.ring(mis.target_pos, Color(.4, 1, .9), 3, 1.0); if beacons % 2 == 1: spawn_near(def.ros[randi() % def.ros.size()], mis.target_pos)
func _mode(dt: float) -> void:
	match G.mode:
		"sobrevivencia":
			if wave_wait > 0:
				wave_wait -= dt; hud.mode_text("Próximo turno em %d" % int(ceil(wave_wait)))
				if wave_wait <= 0:
					wave += 1; G.record("sobrevivencia", wave); hud.banner("Turno %d" % wave, ""); Snd.play("alarm"); var n := 4 + int(wave * 1.6); wave_left = n; var pool := ["rasteiro", "vigia", "cao", "granadeiro", "saltador", "drone", "caldeireiro", "fornalha", "ausente", "geleiro", "corista", "automato"].slice(0, mini(12, 2 + wave)); spawn_q.clear()
					for i in n: spawn_q.append(pool[randi() % pool.size()])
					if wave % 5 == 0: spawn_boss(DB.BORDER[(wave / 5 - 1) % DB.BORDER.size()], dist.g.center(dist.g.near_free(dist.g.cell(player.global_position) + Vector2i(4, 2))))
			else:
				hud.mode_text("Turno %d — restam %d" % [wave, maxi(0, wave_left)])
				if not spawn_q.is_empty() and get_tree().get_nodes_in_group("foe").size() < 11 and Engine.get_process_frames() % 25 == 0: spawn_near(spawn_q.pop_back(), player.global_position)
				if spawn_q.is_empty() and get_tree().get_nodes_in_group("foe").is_empty(): wave_wait = 16; G.money(60 + wave * 12); G.ether(15 + wave * 3); Snd.play("done"); hud.toast("Turno vencido. As lojas estão abertas.")
		"chefes":
			if wave_wait > 0:
				wave_wait -= dt; hud.mode_text("Próximo regente em %d" % int(ceil(wave_wait)))
				if wave_wait <= 0: var r: Rect2i = dist.g.rooms[1].r; spawn_boss(DB.BORDER[boss_n], dist.g.center(dist.g.near_free(r.position + r.size / 2)))
			else: hud.mode_text("Regente %d de %d" % [boss_n + 1, DB.BORDER.size()])
		"descida":
			hud.mode_text("Nível %d — restam %d" % [floor_n, maxi(0, wave_left)])
			if wave_left <= 0: ended = true; Snd.play("done"); menus.boons(func(): main.next_floor(floor_n + 1))
			else: mis.target_pos = null; var f := get_tree().get_nodes_in_group("foe"); if wave_left <= 4 and not f.is_empty(): mis.target_pos = f[0].global_position
		"corrida":
			run_time -= dt; hud.mode_text("%.1fs — %d faróis" % [maxf(0, run_time), beacons])
			if player.global_position.distance_to(mis.target_pos) < 2.6: beacons += 1; run_time += maxf(5, 15 - beacons * .35); G.record("corrida", beacons); Snd.play("coin"); G.s.charge = minf(G.max_charge(), G.s.charge + 25); _beacon()
			if run_time <= 0: _mode_end(false)
func _mode_end(win: bool) -> void:
	if ended: return
	ended = true; menus.result(win)

func player_died() -> void:
	Snd.play("die"); hud.dead(true); G.s.deaths += 1
	if G.mode != "campanha": get_tree().create_timer(1.6).timeout.connect(func(): _mode_end(false)); return
	get_tree().create_timer(2.2).timeout.connect(_revive)
func _revive() -> void:
	if not is_inside_tree(): return
	var best := last_safe; var bd := INF
	for u in get_tree().get_nodes_in_group("use"):
		if u.kind != "resson": continue
		if dist.g.rooms[maxi(0, dist.g.room_at(u.global_position))].zone > mis.st.zone: continue
		var q: float = u.global_position.distance_to(player.global_position); if q < bd: bd = q; best = u.global_position - u.global_basis.z * 2.2
	var cost := int(G.s.money * (.25 if G.s.diff > 2 else .08)); G.s.money -= cost; G.s.hp = G.max_hp() * .6; G.s.charge = maxf(G.s.charge, 40); G.s.shield = G.max_shield(); player.global_position = best + Vector3.UP * .2; player.velocity = Vector3.ZERO; player.alive = true; player.t_inv = 3; player.rail = []; hud.dead(false); Snd.play("heal"); FX.ring(best, Color(.4, 1, .9), 5, .5); hud.toast("Regravado. A Linha cobrou %d engrenagens" % cost)
	for e in get_tree().get_nodes_in_group("foe"):
		if e.boss: e.hp = minf(e.mhp, e.hp + e.mhp * .15); hud.boss_hp(e)
		elif e.angry: e.st = "ronda"; e.path.clear()
	G.save_game()

func district_done() -> void:
	var ds := G.dist(id)
	if ds.done: return
	ds.done = true; ds.zone = 9; dist.open_zone(9); var i := G.dindex(id); G.ether(80); hud.banner("Setor concluído", def.n)
	if i + 1 < Story.D.size(): var nx: String = Story.D[i + 1].id; if not G.s.open.has(nx): G.s.open.append(nx)
	if id == "cais": G.s.hub = true; hud.radio("B", "O bonde está ligado. Venha para a Estação Zero. Tem café. Tem... explicações. Mais café do que explicações.")
	if i % 3 == 2: G.s.slots = mini(6, G.s.slots + 1); hud.toast("Novo encaixe de Válvula")
	G.save_game(); if G.bot: return
	get_tree().create_timer(3.5).timeout.connect(func(): if is_inside_tree(): menus.travel())
func ending() -> void:
	G.dist(id).done = true; ended = true
	var opts := ["Desligar: deixar todos descansarem", "Reinar: carregar a cidade em você"]; if G.s.volta >= 3: opts.append("Romper: terminar a frase")
	menus.choice("22h07. A mão na alavanca.", opts, _end)
func _end(i: int) -> void:
	var e: String = ["desligar", "reinar", "romper"][i]
	if not G.s.endings.has(e): G.s.endings.append(e)
	G.save_game(); main.show_ending(e)

func use(u: Usable) -> void:
	match u.kind:
		"loja": menus.shop()
		"tear": menus.loom()
		"bancada": menus.bench()
		"valvulas": menus.valves(true)
		"bonde": menus.travel()
		"quadro": menus.board()
		"medico":
			if G.s.hp >= G.max_hp() - 1: G.toast.emit("Você está inteiro"); return
			var c := 0 if safe else G.price(12); if c == 0 or G.pay(c): player.heal(9999); Snd.play("heal"); G.toast.emit("Reparado")
		"resson": G.save_game(); G.s.charge = maxf(G.s.charge, 30); Snd.play("charm"); G.toast.emit("Gravação atualizada" if G.mode == "campanha" else "O Ressonador zumbe")
		"diario":
			var l: Array = def.logs[u.data.i]; var k := "%s%d" % [id, u.data.i]; if not G.s.logs.has(k): G.s.logs.append(k); G.ether(10)
			hud.log_(l[0], l[1]); Snd.play("radio")
		"npc":
			var who: String = u.data.who; var L := Story.HUBTALK.filter(func(q): return q[0] == who); var q: Array = L[int(G.s.day) % L.size()]; G.s.day += 1; hud.radio(q[0], q[1], true)
