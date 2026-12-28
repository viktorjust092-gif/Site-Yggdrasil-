extends Node
## Teste automatico. --bot [--volta=N] [--from=a --to=b]: joga cada setor; --shots: capturas.
var main
var fails := 0
var walked := 0.0
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k + "="): return a.split("=")[1]
	return d
func _ready() -> void:
	main = get_parent()
	if OS.get_cmdline_user_args().has("--sim"): _sim()
	elif OS.get_cmdline_user_args().has("--shots"): _shots()
	else: _run()
func bad(s: String) -> void: fails += 1; print("FALHA: ", s)
func wait(n := 1) -> void: for i in n: await get_tree().physics_frame
func reach(p: Vector3, what: String) -> void:
	var w: World = main.world; var g := w.dist.g; var a := g.near_free(g.cell(w.player.global_position)); var b := g.near_free(g.cell(p)); var q := g.nav.get_id_path(a, b)
	if q.is_empty(): bad("%s: sem caminho ate %s (obj %d)" % [w.id, what, w.mis.st.obj]); return
	var L := q.size() * 3.0; walked += L; w.player.global_position = g.center(b) + Vector3.UP * .15; w.player.velocity = Vector3.ZERO; await wait(2)
func _run() -> void:
	var v0 := int(arg("volta", "1")); var a := int(arg("from", "0")); var b := int(arg("to", "15")); Engine.time_scale = 4; Engine.max_fps = 0; var t0 := Time.get_ticks_msec()
	G.mode = arg("mode", "campanha")
	if G.mode != "campanha": await _mode(); return
	G.s = G.fresh(1); G.s.volta = v0; G.s.hub = true
	for d in Story.D: G.s.open.append(d.id)
	if a == 0:
		await main.enter("hub")
		var kinds := {}
		for u in get_tree().get_nodes_in_group("use"): kinds[u.kind] = 1
		for k in ["loja", "tear", "bancada", "valvulas", "bonde", "quadro", "medico", "npc"]: if not kinds.has(k): bad("hub sem " + k)
		_menus_all()
	for i in range(a, b + 1): await _district(Story.D[i].id)
	print("RESULTADO volta=%d setores=%d-%d falhas=%d caminho_principal=%dm em %ds" % [v0, a, b, fails, int(walked), (Time.get_ticks_msec() - t0) / 1000]); get_tree().quit(1 if fails else 0)
func _menus_all() -> void:
	var m = main.menus
	for f in [m.shop, m.loom, m.bench, func(): m.valves(true), m.travel, m.board, m.journal, m.map, m.arsenal, m.pause]: f.call(); if not m.is_open(): bad("menu nao abriu")
	m.close()
func _district(id: String) -> void:
	var t := Time.get_ticks_msec(); await main.enter(id); var w: World = main.world; var g := w.dist.g; var before := walked; var f0 := fails
	G.s.hp = 99999; var gs := {"loja":0, "resson":0, "bonde":0, "diario":0}
	for u in get_tree().get_nodes_in_group("use"): if gs.has(u.kind): gs[u.kind] += 1
	if gs.loja < 3 or gs.resson < 2 or gs.bonde < 1 or gs.diario < 4: bad("%s: faltam objetos %s" % [id, gs])
	var guard := 0
	while is_instance_valid(w) and w.mis.st.obj < w.def.main.size() and guard < 1500 and not w.ended:
		guard += 1; G.s.hp = 99999; G.s.charge = 100; w.player.alive = true; var o = w.mis.cur(); var n0: int = w.mis.st.obj
		if w.mis.hold_t > 0:
			w.mis.hold_t = minf(w.mis.hold_t, 4.0); await wait(20)
		elif o[0] in ["matar", "chefe"]:
			var L := get_tree().get_nodes_in_group("foe").filter(func(e): return not e.dead() and (e.boss if o[0] == "chefe" else e.angry and w.mis.reachable(e) and (not o[5].has("e") or e.id == o[5].e)))
			if L.is_empty():
				if w.mis.target_pos != null: await reach(w.mis.target_pos, "arena")
				await wait(6)
				if guard > 900 and o[0] == "matar": bad("%s: sem inimigos" % id); return
			else:
				var e = L[0]; await reach(e.global_position, e.id)
				if is_instance_valid(e) and not e.dead(): e.hurt(e.mhp * .4 if e.boss else 99999, "explosao", e.mid(), false, w.player); await wait(25 if e.boss else 2)
				if is_instance_valid(e) and e.boss and e.shield_up: for q in get_tree().get_nodes_in_group("nodo"): q.hurt(9999, "", q.position, false, null)
		elif o[0] == "ir": await reach(w.mis.target_pos, "destino"); await wait(4)
		else:
			if w.mis.things.is_empty(): await wait(4); continue
			var q = w.mis.things[0]; var p: Vector3 = q.global_position; await reach(p, "objeto")
			if not is_instance_valid(q): continue
			if q is Usable:
				var ds: float = w.player.global_position.distance_to(p); if ds > 5.0: bad("%s: objeto longe %.1f (%s)" % [id, ds, q.data.n])
				w.player.cam.look_at(q.global_position + Vector3.UP * q.eye_h); w.player._focus()
				if q.need != "": q.element(q.need)
				else: q.use(w.player)
			else: q.global_position = w.player.global_position
			await wait(4)
	if not is_instance_valid(w): print("%-10s ok=%s final alcancado" % [id, fails == f0]); return
	if w.mis.st.obj < w.def.main.size() and not w.ended: bad("%s: travou no objetivo %d %s" % [id, w.mis.st.obj, w.mis.cur()])
	for i in w.mis.side.size(): # secundarias alcancaveis
		var s: Dictionary = w.mis.side[i]
		if s.t == "pegar":
			var c := get_tree().get_nodes_in_group("drop").filter(func(q): return q.id == "side%d" % i)
			if c.size() + s.have < s.need: bad("%s: secundaria %s incompleta" % [id, s.n])
			for q in c: if g.nav.get_id_path(g.near_free(g.cell(w.player.global_position)), g.near_free(g.cell(q.global_position))).is_empty(): bad("%s: item %s inalcancavel" % [id, s.n])
	print("%-10s ok=%s salas=%d caminho=%dm  carga+teste=%.1fs" % [id, fails == f0, g.rooms.size(), int(walked - before), (Time.get_ticks_msec() - t) / 1000.0])
func _mode() -> void:
	G.boon = {}; G.s = G.fresh(1, true); G.give_weapon("costureira"); await main.enter("modo"); var w: World = main.world; var end := Time.get_ticks_msec() + int(arg("secs", "40")) * 1000
	while Time.get_ticks_msec() < end:
		if main.loading or main.world == null: await wait(5); continue
		w = main.world
		if not is_instance_valid(w) or not is_instance_valid(w.player): await wait(5); continue
		G.s.hp = 99999; w.wave_wait = minf(w.wave_wait, 1.0); await wait(12)
		if w.ended and G.mode != "descida": break
		if main.menus.is_open() and G.mode == "descida" and not main.loading: main.menus._kill(); get_tree().paused = false; await main.next_floor(w.floor_n + 1); continue
		for e in get_tree().get_nodes_in_group("foe"): if not e.dead(): e.hurt(e.mhp * .35, "explosao", e.mid(), false, w.player); if e.shield_up: for q in get_tree().get_nodes_in_group("nodo"): q.hurt(9999, "", q.position, false, null)
		if G.mode == "corrida": await reach(w.mis.target_pos, "farol")
	w = main.world; print("MODO %s: onda=%d nivel=%d chefes=%d farois=%d falhas=%d" % [G.mode, w.wave, w.floor_n, w.boss_n, w.beacons, fails]); get_tree().quit(1 if fails else 0)
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true; for i in 5: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(arg("out", "/tmp") + "/" + n + ".png")
func _shots() -> void:
	RenderingServer.render_loop_enabled = false # quadros nao desenhados sao curtos: exige --fixed-fps 60; tirar se houver GPUParticles
	var L := arg("ids", "cais").split(","); G.mode = "campanha"; G.s = G.fresh(1, true); G.s.hub = true; for d in Story.D: G.s.open.append(d.id)
	for w in DB.WORDER: G.give_weapon(w) if w != "gancho" else null
	for p in DB.PORDER: G.s.p[p] = 2
	if L[0] == "titulo": main.menus.title(); await wait(20); await snap("titulo"); get_tree().quit(); return
	if L[0] in ["armas", "mobs", "chefes"]: await _vitrine(L[0]); return
	for id in L:
		await main.enter(id); G.s.hp = 9999; var w: World = main.world; var pl: Player = w.player; pl.equip(DB.WORDER[1 + hash(id) % 9]); await wait(25); await snap(id + "_1"); RenderingServer.render_loop_enabled = false
		for i in w.dist.g.rooms.size():
			if w.dist.g.rooms[i].kind == "praca":
				var r: Dictionary = w.dist.g.rooms[i]; var c := w.dist.g.near_free(r.r.position + Vector2i(1, 1)); pl.global_position = w.dist.g.center(c) + Vector3.UP * .1; var m := w.dist.g.center(r.r.position + r.r.size / 2) - pl.global_position; pl.yaw = atan2(-m.x, -m.z); pl.pitch = .1; break
		for e in get_tree().get_nodes_in_group("foe").slice(0, 4): e.global_position = w.dist.g.center(w.dist.g.near_free(w.dist.g.cell(pl.global_position + pl.fwd() * randf_range(6, 9) + pl.cam.global_basis.x * randf_range(-3, 3)))); e.st = "luta"
		await wait(14); if arg("fire", "") != "": pl.fire(); pl.cast(false)
		await wait(3); await snap(id + "_2"); RenderingServer.render_loop_enabled = false; print("DESENHO %s: %d chamadas, %d mil triangulos" % [id, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	if arg("menus", "") != "": for q in [["loja", main.menus.shop], ["mapa", main.menus.map], ["arsenal", main.menus.arsenal], ["bonde", main.menus.travel]]: q[1].call(); await get_tree().create_timer(.3).timeout; await snap("menu_" + q[0])
	if arg("menus", "") != "": G.bot = false; main.menus.hack(func(_x): pass); await get_tree().create_timer(.4).timeout; await snap("menu_sintonia")
	get_tree().quit()

func _clean() -> void:
	for e in get_tree().get_nodes_in_group("foe") + get_tree().get_nodes_in_group("proj") + get_tree().get_nodes_in_group("nodo") + get_tree().get_nodes_in_group("trap"): e.queue_free()
	await wait(3)
func _arena(w: World) -> Vector3:
	for i in w.dist.g.rooms.size():
		if w.dist.g.rooms[i].kind == "chefe": var r: Rect2i = w.dist.g.rooms[i].r; return w.dist.g.center(w.dist.g.near_free(r.position + r.size / 2))
	return w.player.global_position
func _sim() -> void:
	var part := arg("part", "inimigos")
	if part == "andar": await _walk(); return
	if part == "toque": await _touch(); return
	G.mode = "campanha"; G.s = G.fresh(1, true); G.s.hub = true; for d in Story.D: G.s.open.append(d.id)
	for x in DB.WORDER: if x != "gancho": G.give_weapon(x)
	for p in DB.PORDER: G.s.p[p] = 2
	G.save_game(); Engine.max_fps = 0; await main.enter("maquinas"); var w: World = main.world; w.dist.open_zone(9, true); w.set_process(false); w.mis.set_process(false); var pl: Player = w.player; var c := _arena(w); await _clean()
	if part == "inimigos" or part == "chefes":
		var L: Array = DB.ENEMIES.keys() if part == "inimigos" else DB.BORDER.slice(int(arg("from", "0")), int(arg("to", "12")))
		for id in L:
			pl.global_position = c + Vector3(0, .1, 0); pl.velocity = Vector3.ZERO; pl.push_v = Vector3.ZERO; pl.alive = true; var tot := 0.0; var used := {}; var secs := 0; var e: Enemy
			if part == "inimigos": e = w.spawn(id, c + Vector3(0, 0, -9)); e.angry = true; e.st = "luta"
			else: e = w.spawn_boss(id, c + Vector3(0, 0, -9))
			for t in (60 * 9 if part == "inimigos" else 60 * 24):
				G.s.hp = 1000; G.s.shield = 0; await get_tree().physics_frame; tot += 1000 - G.s.hp
				if part == "chefes" and is_instance_valid(e):
					if e.pat != "": used[e.pat] = 1
					if t == 60 * 8: e.hp = e.mhp * .6
					if t == 60 * 16: e.hp = e.mhp * .3
					if e.shield_up and e.pat_t > 4: for q in get_tree().get_nodes_in_group("nodo"): q.hurt(9999, "", q.position, false, null)
			if tot <= 0: bad("%s nao feriu o jogador" % id)
			print("SIM %-12s dano/s %.1f %s" % [id, tot / (9.0 if part == "inimigos" else 24.0), used.keys()]); await _clean()
	else:
		pl.global_position = c + Vector3(0, .1, 0); await wait(3)
		for id in (DB.WORDER if arg("so", "") == "" else []):
			for k in 3 if id != "gancho" else 1:
				var e := w.spawn("automato", c + Vector3(0, 0, -2.6 if id == "gancho" else -7)); e.alive_t = 1; e.set_physics_process(false); await wait(8); pl.global_position = c + Vector3(0, .1, 0); pl.velocity = Vector3.ZERO; var v := e.mid() - pl.eye(); pl.yaw = atan2(-v.x, -v.z); pl.pitch = asin(v.normalized().y); if id == "pomar": pl.pitch += .02
				pl.equip(id); if id != "gancho": G.s.w[id].sel = k; G.s.w[id].mag = 9; G.s.ammo[id][k] = 9
				pl.t_reload = 0; pl.t_fire = 0; await wait(4); pl.fire(); await wait(110); var d := e.mhp - e.hp if is_instance_valid(e) else 999.0
				if d <= 0: bad("%s/%d sem dano" % [id, k])
				print("SIM arma %-11s %-18s dano %.0f" % [id, DB.WEAPONS[id].ammo[k] if id != "gancho" else "-", d]); await _clean()
		for id in DB.PORDER:
			if id in ["redoma", "mao"]: continue
			var e := w.spawn("rasteiro", c + Vector3(0, 0, -6)); e.hp = 5000; e.mhp = 5000; e.alive_t = 1; e.set_physics_process(false); await wait(4); pl.global_position = c + Vector3(0, .1, 0); pl.velocity = Vector3.ZERO; pl.yaw = 0; pl.pitch = -.08; pl.t_power = 0; G.s.charge = 100; G.s.cp = id; await wait(3); var p0 := pl.global_position; pl.cast(false); await wait(20)
			var ok: bool = e.hp < 5000 or e.t_charm > 0 or (id == "fenda" and pl.global_position.distance_to(p0) > 3); if not ok: bad("centelha %s sem efeito" % id)
			print("SIM centelha %-9s dano %.0f est=[at %.1f gelo %.1f fogo %.1f ar %.1f dom %.1f]" % [id, 5000 - e.hp, e.t_stun, e.t_ice, e.t_burn, e.t_lift, e.t_charm]); await _clean()
		pl.global_position = c + Vector3(0, .1, 0); pl.t_power = 0; G.s.charge = 60; G.s.cp = "redoma"; G.s.hp = 100; G.s.shield = 0; pl.t_inv = 0; pl.cast(false); await wait(2); var ch: float = G.s.charge
		Proj.shoot(w, pl.eye() + Vector3(0, 0, -6), Vector3(0, 0, 14), {dmg = 30.0, foe = true}); await wait(60); print("SIM redoma: carga %.0f -> %.0f vida %.0f" % [ch, G.s.charge, G.s.hp]); if G.s.charge < ch + 3 or G.s.hp < 99: bad("redoma nao absorveu")
		var b := Things.Barrel.new(); b.position = c + Vector3(0, 0, -6); w.add_child(b); pl.global_position = c; pl.yaw = 0; pl.pitch = -.15; pl.t_power = 0; G.s.charge = 100; G.s.cp = "mao"; await wait(3); pl.cast(false); await wait(10); if pl.held == null: bad("mao nao puxou")
		var e2 := w.spawn("rasteiro", c + Vector3(0, 0, -9)); e2.hp = 5000; await wait(10); pl.t_power = 0; pl.pitch = -.05; pl.cast(false); await wait(70); if is_instance_valid(e2) and e2.hp >= 5000: bad("barril nao feriu")
		await _clean(); if w.dist.cables.is_empty(): bad("sem cabos")
		pl.global_position = w.dist.cables[0][0] - Vector3.UP * 5; if not pl.try_rail(): bad("cabo nao engata")
		await wait(120); print("SIM cabo: andou, segmento %.1f" % pl.rail_t); pl.rail = []
		pl.global_position = c; G.s.hp = 5; G.s.shield = 0; pl.t_inv = 0; pl.damage(500, "fisico", null); if pl.alive: bad("nao morreu")
		await get_tree().create_timer(2.6).timeout
		if not pl.alive or G.s.hp < 20: bad("nao renasceu alive=%s hp=%s pausa=%s menu=%s" % [pl.alive, G.s.hp, get_tree().paused, main.menus.is_open()])
		G.bot = false; G.s.money = 777; G.save_game(); G.s = {}; if not G.load_game() or G.s.money != 777: bad("salvamento")
		main.menus.shop(); main.menus.close()
	print("RESULTADO sim %s falhas=%d" % [part, fails]); get_tree().quit()

func _walk() -> void: # percorre todas as salas com fisica real
	G.mode = "campanha"; G.s = G.fresh(1, true); G.s.volta = int(arg("volta", "1")); G.s.hub = true; Engine.max_fps = 0; var tot := 0.0
	for i in range(int(arg("from", "0")), int(arg("to", "16"))):
		var id: String = Story.D[i].id; await main.enter(id); var w: World = main.world; w.dist.open_zone(9, true); w.mis.set_process(false); w.set_process(false); await _clean(); var pl: Player = w.player; var g := w.dist.g; var stuck := 0; var secs := 0.0; main.menus._kill(); get_tree().paused = false
		for r in g.rooms.size():
			if g.rooms[r].kind == "cofre": continue
			var q: Rect2i = g.rooms[r].r; var P := g.path(pl.global_position, g.center(g.near_free(q.position + q.size / 2))); var k := 0; var idle := 0
			while k < P.size() and idle < 240:
				var v := P[k] - pl.global_position; v.y = 0
				if v.length() < .8: k += 1; idle = 0; continue
				pl.yaw = atan2(-v.x, -v.z); pl.stick = Vector2(0, -1); idle += 1; secs += 1 / 60.0; await get_tree().physics_frame
			if idle >= 240: stuck += 1; bad("%s: preso perto de %s indo a sala %d" % [id, pl.global_position, r]); pl.global_position = P[mini(k, P.size() - 1)] + Vector3.UP * .2
		pl.stick = Vector2.ZERO; tot += secs; print("SIM andar %-10s salas %d presos %d tempo so correndo %.0fs" % [id, g.rooms.size(), stuck, secs])
	print("RESULTADO andar falhas=%d tempo=%.0fs" % [fails, tot]); get_tree().quit()
func _tap(p: Vector2, on: bool, i := 0) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = get_viewport().get_final_transform() * p; e.pressed = on; Input.parse_input_event(e)
func _drag(p: Vector2, r: Vector2, i := 0) -> void: var e := InputEventScreenDrag.new(); e.index = i; var x := get_viewport().get_final_transform(); e.position = x * p; e.relative = x.basis_xform(r); Input.parse_input_event(e)
func _touch() -> void:
	G.mode = "campanha"; G.s = G.fresh(1, true); await main.enter("cais"); var pl: Player = main.world.player; var h = main.hud; await wait(10); await get_tree().process_frame
	var sz: Vector2 = h.S; var xf := get_viewport().get_screen_transform() if false else Transform2D(); var p0 := pl.global_position; var a := Vector2(170, sz.y - 170)
	_tap(a, true); await wait(2); _drag(a - Vector2(0, 80), Vector2(0, -80)); await wait(50); if pl.global_position.distance_to(p0) < 2: bad("analogico nao move (%s)" % h.touches)
	var fire: Vector2 = h._bpos(h.btns[0]); var m0: int = G.s.w.faisca.mag; _tap(fire, true, 1); await wait(30); _tap(fire, false, 1); if G.s.w.faisca.mag >= m0: bad("fogo nao atira")
	_tap(a, false); await wait(3); if pl.stick != Vector2.ZERO: bad("analogico preso")
	var y0 := pl.yaw; var lk := Vector2(sz.x * .6, sz.y * .5); _tap(lk, true, 2); await wait(1); _drag(lk + Vector2(90, 0), Vector2(90, 0), 2); await wait(3); _tap(lk, false, 2); if absf(pl.yaw - y0) < .1: bad("olhar nao gira")
	var c0: float = G.s.charge; var pw: Vector2 = h._bpos(h.btns[1]); _tap(pw, true, 3); await wait(3); _tap(pw, false, 3); await wait(4); if G.s.charge >= c0: bad("centelha nao dispara")
	var ps := Vector2.ZERO; for b in h.btns: if b[0] == "pausa": ps = h._bpos(b)
	_tap(ps, true, 4); await get_tree().process_frame; await get_tree().process_frame; if not main.menus.is_open(): bad("pausa nao abre")
	print("RESULTADO toque falhas=%d tela=%s" % [fails, sz]); get_tree().quit()

func _vitrine(k: String) -> void:
	await main.enter("palacio"); var w: World = main.world; var pl: Player = w.player; G.s.hp = 9999; await wait(5); w.set_process(false); w.mis.set_process(false); w.dist.open_zone(9, true); await _clean(); main.hud.queue_free()
	var o := pl.global_position
	if k == "armas":
		for id in DB.WORDER:
			pl.equip(id); pl.zoom = arg("ads", "") != "" and id != "gancho"; await wait(50); await snap(("mira_" if pl.zoom else "arma_") + id); RenderingServer.render_loop_enabled = false
	else:
		var a := _arena(w); pl.global_position = a + Vector3(0, .1, 5.5); pl.yaw = 0; pl.pitch = .03 if k == "chefes" else -.02; pl.gunm.visible = false; pl.handm.visible = false; pl.set_physics_process(false); pl.set_process(false)
		var L: Array = DB.ENEMIES.keys() if k == "mobs" else DB.BORDER; var per := 3 if k == "mobs" else 2
		for i in range(0, L.size(), per):
			await _clean(); pl.global_position = a + Vector3(0, .1, 5.5 if k == "mobs" else 8.0); pl.rotation.y = 0; pl.cam.rotation.x = -.04
			for j in per:
				if i + j < L.size():
					var q := a + Vector3((j - (per - 1) * .5) * (1.9 if k == "mobs" else 4.6), 0, 2 if k == "mobs" else 0); var e: Enemy = w.spawn(L[i + j], q) if k == "mobs" else w.spawn_boss(L[i + j], q); e.set_physics_process(false); e.rotation.y = PI + .35 * (j - 1); e.global_position = q
			await wait(4); await snap("%s_%d" % [k, i / per]); RenderingServer.render_loop_enabled = false
	get_tree().quit()
