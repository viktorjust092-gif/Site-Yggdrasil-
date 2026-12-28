class_name Mission extends Node
## Motor de missoes: principal, secundarias e contratos do setor atual.
var w
var def: Dictionary
var st: Dictionary
var things: Array = []      # objetos do objetivo principal
var side: Array = []        # {def, need, have, done, objs, id}
var hold_t := 0.0
var hold_obj: Usable
var hold_wave := 0.0
var rng := RandomNumberGenerator.new()
var target_pos = null       # para a bussola
var room := -1
var boss_e = null
var busy := false

func start(world, d: Dictionary, state: Dictionary) -> void:
	w = world; def = d; st = state; rng.seed = hash(d.id) + G.s.volta * 101
	for i in def.get("side", []).size(): _side(i)
	for c in G.s.contracts:
		if c.d == def.id and not c.ok: _contract(c)
	w.dist.open_zone(st.zone, true); begin()
func cur():
	return def.main[st.obj] if st.obj < def.get("main", []).size() else null
func text() -> String:
	var o = cur()
	if o == null: return "Setor concluído. Pegue o bonde da Linha." if G.mode == "campanha" else ""
	var tail := " (%d/%d)" % [st.prog, o[1]] if o[1] > 1 and o[0] != "segurar" else ""
	if o[0] == "segurar" and hold_t > 0: tail = " — %ds" % int(ceil(hold_t))
	return o[2] + tail
func _rooms(z: int, tag := "") -> Array:
	var o := []
	for i in w.dist.g.rooms.size():
		var r: Dictionary = w.dist.g.rooms[i]
		if r.zone == z and r.kind not in ["cofre", "inicio"] and (tag == "" or r.kind == tag): o.append(i)
	return o
func pick_spots(z: int, n: int) -> Array:
	var rs := _rooms(z); var out := []
	for i in range(rs.size() - 1, 0, -1): var j := rng.randi_range(0, i); var t = rs[i]; rs[i] = rs[j]; rs[j] = t
	var k := 0
	while out.size() < n and k < 60:
		var r: Dictionary = w.dist.g.rooms[rs[k % rs.size()]]; k += 1
		if not r.spots.is_empty(): out.append(r.spots.pop_back())
	while out.size() < n: # sem parede livre: usa o chao
		var fc: Array = w.dist.g.free_cells(rs[rng.randi_range(0, rs.size() - 1)]); out.append(Transform3D(Basis(), w.dist.g.center(fc[rng.randi_range(0, fc.size() - 1)])))
	return out
func floor_pts(z: int, n: int) -> Array:
	var rs := _rooms(z); var out := []
	for i in n:
		var fc: Array = w.dist.g.free_cells(rs[(i * 3 + rng.randi_range(0, 1)) % rs.size()]); out.append(w.dist.g.center(fc[rng.randi_range(0, fc.size() - 1)]))
	return out
func _pay(z: int) -> void: w.dist.open_zone(z); st.zone = maxi(st.zone, z)

func begin() -> void:
	things.clear(); target_pos = null; room = -1; boss_e = null; hold_t = 0; hold_obj = null
	var o = cur()
	if o == null: return
	rng.seed = hash(def.id) + st.obj * 31 + G.s.volta * 1009
	w.hud.radio(o[3], o[4]); w.hud.objective(o[2])
	var op: Dictionary = o[5]; var z: int = op.get("z", 0); var left: int = maxi(1, o[1] - st.prog)
	match String(o[0]):
		"ir":
			var rs := _rooms(z); room = rs[mini(rs.size() - 1, 0 if z > 0 else 0)]
			for r in rs: if w.dist.g.rooms[r].big: room = r
			var r: Rect2i = w.dist.g.rooms[room].r; target_pos = w.dist.g.center(w.dist.g.near_free(r.position + r.size / 2))
		"pegar":
			if op.has("weapon") or op.has("power"): _device(op, pick_spots(z, 1), "")
			else: for p in floor_pts(z, left): things.append(w.drop(p, "quest", "main", 1))
		"usar", "falar", "escolha", "final": _device(op, pick_spots(z, left if o[0] == "usar" else 1), "")
		"sintonizar": _device(op, pick_spots(z, left), "hack")
		"energia": _device(op, pick_spots(z, left), "", "choque")
		"incendio": _device(op, pick_spots(z, left), "", "fogo")
		"gelo": _device(op, pick_spots(z, left), "", "gelo")
		"matar": _ensure_foes(z, left, op.get("e", ""))
		"segurar": _device(op, pick_spots(z, 1), "hold")
		"chefe":
			var rs := _rooms(z, "chefe"); room = rs[0] if not rs.is_empty() else _rooms(z)[-1]; var r: Rect2i = w.dist.g.rooms[room].r; target_pos = w.dist.g.center(w.dist.g.near_free(r.position + r.size / 2))
	# Centelha necessaria e sempre entregue antes do uso
	if op.has("power") and not G.s.p.has(op.power) and o[0] != "pegar":
		var pw: String = op.power; var sp: Array = pick_spots(z, 1); var u: Usable = w.add_use("dispositivo", sp[0], {n = "Relicário: Centelha %s" % DB.POWERS[pw].n}); things.push_front(u)
		u.on_use = func(q): G.give_power(pw); q.active = false; things.erase(q); Snd.play("done"); w.hud.banner(DB.POWERS[pw].n, DB.POWERS[pw].d); q.queue_free()
func _device(op: Dictionary, spots: Array, how: String, need := "") -> void:
	for t in spots:
		var u: Usable = w.add_use("dispositivo", t, {n = op.get("o", "Dispositivo")}, need); things.append(u)
		u.on_use = func(q):
			if how == "hack": w.menus.hack(func(ok): if ok: _used(q))
			elif how == "hold": q.active = false; hold_t = float(cur()[1]); hold_obj = q; hold_wave = 2.0; w.hud.banner("Resista", "Eles estão vindo"); Snd.play("alarm")
			else: _used(q)
func _used(q) -> void:
	if not is_instance_valid(q) or not q.active: return
	q.active = false; things.erase(q); FX.burst(q.global_position + Vector3.UP * 1.2, Color(.4, 1, .9), 1.6); Snd.play("done", -5)
	var o = cur(); var op: Dictionary = o[5]
	if op.has("weapon"): var nw := G.give_weapon(op.weapon); if nw: w.player.equip(op.weapon)
	if op.has("power"): G.give_power(op.power); w.hud.banner(DB.POWERS[op.power].n, DB.POWERS[op.power].d)
	if o[0] == "escolha": w.menus.choice(o[2], op.esc, func(i): _choose(i)); return
	if o[0] == "final": w.ending(); return
	step()
func _choose(i: int) -> void:
	G.s.choice["%s%d" % [def.id, G.s.volta]] = i
	if i == 0: G.s.free += 2; G.ether(60); w.hud.radio("I", "Obrigada. Eles também agradecem. À maneira deles.")
	else: G.s.drain += 2; G.ether(150); w.hud.radio("I", "Entendo por quê. Só não me peça para achar bonito.")
	step()
func got(d) -> void:
	if d.id == "main": things.erase(d); step()
	elif d.id.begins_with("side"): _side_step(int(d.id.substr(4)))
	elif d.id.begins_with("ctr"): _ctr_step(d.id)
func step(n := 1) -> void:
	var o = cur()
	if o == null: return
	st.prog += n
	if st.prog >= o[1] or o[0] in ["segurar", "chefe", "ir"]: finish()
	else: Snd.play("ui"); w.hud.objective(o[2])
func finish() -> void:
	var o = cur(); var op: Dictionary = o[5]
	if op.has("abre"): _pay(op.abre); w.hud.toast("Uma nova área foi aberta")
	for t in things: if is_instance_valid(t): t.queue_free()
	things.clear(); st.obj += 1; st.prog = 0; G.money(25 + 5 * G.dindex(def.id)); Snd.play("done")
	if st.obj >= def.main.size(): w.district_done()
	else: begin()
	G.save_game()
func reachable(e) -> bool:
	var r: int = w.dist.g.room_at(e.global_position)
	return r < 0 or w.dist.g.rooms[r].zone <= st.zone and w.dist.g.rooms[r].kind != "cofre"
func _ensure_foes(z: int, n: int, e: String) -> void:
	var have := 0
	for f in w.get_tree().get_nodes_in_group("foe"):
		if f.angry and reachable(f) and (e == "" or f.id == e): have += 1
	for i in maxi(0, n - (have if e != "" else mini(have, n / 2))):
		var p: Vector3 = floor_pts(z, i + 1)[-1]; var k: String = e if e != "" else def.ros[rng.randi_range(0, def.ros.size() - 1)]; w.spawn(k, p)
func killed(e) -> void:
	var o = cur()
	if o != null:
		if o[0] == "matar" and not e.boss and (not o[5].has("e") or o[5].e == e.id): step()
		if o[0] == "chefe" and e == boss_e: step()
	for i in side.size():
		var q: Dictionary = side[i]
		if not q.done and q.t == "matar" and q.get("e", "") in ["", e.id]: _side_step(i)
		if not q.done and q.t == "elite" and e.elite: _side_step(i)
		if not q.done and q.t == "sineiro" and e.id == "colosso": _side_step(i)

## ---- secundarias
func _side(i: int) -> void:
	var s: Array = def.side[i]; var have: int = st.side.get(i, 0)
	side.append({n = s[0], t = s[1], need = s[2], txt = s[3], e = s[4].get("e", ""), end = s[5], have = have, done = have >= s[2], key = i})
	if have >= s[2]: return
	rng.seed = hash(def.id) + 7000 + i * 97 + G.s.volta
	if s[1] == "pegar":
		for j in s[2] - have: w.drop(floor_pts([0, 1, 2, 1, 0, 2, 1, 2][(j + have) % 8], 1)[0], "quest", "side%d" % i, 1)
	elif s[1] == "sintonizar":
		for j in s[2] - have:
			var t: Transform3D = pick_spots([0, 1, 2][(j + have) % 3], 1)[0]; var u: Usable = w.add_use("dispositivo", t, {n = s[4].get("o", "Aparelho") + " (secundária)"})
			u.on_use = func(q): w.menus.hack(func(ok): if ok and q.active: q.active = false; _side_step(i))
	elif s[1] == "matar" and s[4].has("e"):
		for j in s[2] - have: w.spawn(s[4].e, floor_pts([0, 1, 2][(j + have) % 3], 1)[0])
func _contract(c: Dictionary) -> void:
	var i := side.size(); side.append({n = "Contrato: " + c.n, t = c.t, need = c.need, txt = c.txt, e = "", end = "Contrato cumprido. Receba no quadro da Estação Zero.", have = c.have, done = false, ctr = c})
	rng.seed = c.seed
	match String(c.t):
		"pegar": for j in c.need - c.have: w.drop(floor_pts(mini(st.zone, j % 3), 1)[0], "quest", "side%d" % i, 1)
		"sintonizar":
			for j in c.need - c.have:
				var u: Usable = w.add_use("dispositivo", pick_spots(mini(st.zone, j % 3), 1)[0], {n = "Repetidora (contrato)"}); u.on_use = func(q): w.menus.hack(func(ok): if ok and q.active: q.active = false; _side_step(i))
		"segurar":
			var u: Usable = w.add_use("dispositivo", pick_spots(0, 1)[0], {n = "Transformador (contrato)"})
			u.on_use = func(q): if hold_t <= 0: q.active = false; hold_t = c.need; hold_obj = q; hold_wave = 1; q.data.ctr = i; Snd.play("alarm")
		"elite": for j in c.need - c.have: w.spawn(def.ros[rng.randi_range(0, def.ros.size() - 1)], floor_pts(mini(st.zone, j % 3), 1)[0], true)
		"sineiro": w.spawn("colosso", floor_pts(0, 1)[0])
func _side_step(i: int) -> void:
	var q: Dictionary = side[i]
	if q.done: return
	q.have += 1
	if q.has("ctr"): q.ctr.have = q.have
	else: st.side[q.key] = q.have
	if q.have >= q.need or q.t == "segurar":
		q.done = true; w.hud.banner(q.n, q.end); Snd.play("done")
		if q.has("ctr"): q.ctr.ok = true
		else: G.money(140 + 20 * G.dindex(def.id)); G.ether(45); w.reward_valve()
		G.save_game()
	else: w.hud.toast("%s: %d/%d" % [q.n, q.have, q.need])
func _ctr_step(_id: String) -> void: pass

func _process(dt: float) -> void:
	if w == null or not is_instance_valid(w.player) or not w.player.alive: return
	if hold_t > 0:
		if not is_instance_valid(hold_obj): hold_t = 0; return
		hold_t -= dt; hold_wave -= dt; var near: bool = w.player.global_position.distance_to(hold_obj.global_position) < 26
		if not near: hold_t += dt; w.hud.warn("Volte para %s" % hold_obj.data.n)
		if hold_wave <= 0:
			hold_wave = 9.0; for i in 2 + mini(2, G.dindex(def.id) / 5): w.spawn_near(def.ros[randi() % def.ros.size()], hold_obj.global_position)
		if hold_t <= 0:
			if hold_obj.data.has("ctr"): _side_step(hold_obj.data.ctr)
			else: finish()
		return
	var o = cur()
	if o == null or busy: return
	var at: int = w.room
	if o[0] == "ir" and at == room and room >= 0: step()
	elif o[0] == "chefe" and boss_e == null and at == room: boss_e = w.spawn_boss(def.boss, target_pos)
func marker():
	if hold_t > 0 and is_instance_valid(hold_obj): return hold_obj.global_position
	if is_instance_valid(boss_e): return boss_e.global_position
	if target_pos != null: return target_pos
	var b = null; var bd := INF; var pool: Array = things
	if cur() != null and cur()[0] == "matar": pool = w.get_tree().get_nodes_in_group("foe").filter(func(e): return e.angry and reachable(e) and (not cur()[5].has("e") or cur()[5].e == e.id))
	for t in pool:
		if not is_instance_valid(t): continue
		if cur() != null and cur()[5].has("power") and not G.s.p.has(cur()[5].power): return things[0].global_position
		var q: float = t.global_position.distance_squared_to(w.player.global_position)
		if q < bd: bd = q; b = t.global_position
	return b
