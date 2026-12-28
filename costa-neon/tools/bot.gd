extends Node
## Robô de testes automatizados. Uso: godot --headless --fixed-fps 60 -- --bot=andar,dirigir,...
## Com --shots=pasta grava capturas dos cenários visuais.

var out := ""
var fails := 0
var checks := 0
var pl: Player

func _ready() -> void:
	pl = G.player
	var list: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot="): list = a.substr(6).split(",")
		if a.begins_with("--shots="): out = a.substr(8)
	seed(7)
	if out != "": get_viewport().disable_3d = true # só desenha o 3D na hora da foto
	await G.main.play()
	await wait(0.5)
	for t in list:
		print("== ", t)
		await call("t_" + t)
		print("   nós %d, órfãos %d, RAM %.0f MB, pico %.0f MB" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), OS.get_static_memory_usage() / 1048576.0, OS.get_static_memory_peak_usage() / 1048576.0])
	print("RESULTADO: %d verificações, %d falhas" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)

func ok(c: bool, t: String) -> void:
	checks += 1
	if not c: fails += 1
	print("   [%s] %s" % ["ok" if c else "FALHA", t])

func wait(s: float) -> void:
	for i in int(s * 60.0): await get_tree().physics_frame

func until(f: Callable, s: float) -> bool:
	for i in int(s * 60.0):
		if f.call(): return true
		await get_tree().physics_frame
	return f.call()

func hold(a: String, s: float) -> void:
	Input.action_press(a)
	await wait(s)
	Input.action_release(a)

func tap(a: String) -> void: await hold(a, 0.08)

func go(p: Vector3, y := 0.0) -> void:
	pl.place(p, y)
	G.main.world.focus = p
	G.main.world.force_load(p)
	await wait(0.4)

func shot(n: String) -> void:
	if out == "": return
	get_viewport().disable_3d = false
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	get_viewport().disable_3d = true
	print("   foto %s  draws %d  prims %d  vram %.0f MB" % [n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])

func immortal() -> void:
	pl.hp = 100.0
	if pl.vehicle: pl.vehicle.hp = 100.0

# ---------------------------------------------------------------- mecânicas
func t_andar() -> void:
	G.police.suspended = true
	await go(Main.START)
	var p0 := pl.global_position
	await hold("move_forward", 2.0)
	var d1 := pl.global_position.distance_to(p0)
	ok(d1 > 6.0, "andou %.1f m em 2 s" % d1)
	p0 = pl.global_position
	Input.action_press("sprint")
	await hold("move_forward", 2.0)
	Input.action_release("sprint")
	ok(pl.global_position.distance_to(p0) > d1 * 1.3, "corrida %.1f m em 2 s" % pl.global_position.distance_to(p0))
	var y0 := pl.global_position.y
	await tap("jump")
	await wait(0.15)
	ok(pl.global_position.y > y0 + 0.4, "pulo")
	await wait(1.0)
	await tap("crouch")
	ok(pl.crouching, "agachou")
	await tap("crouch")
	await go(Vector3(1300, 0.0, 200))
	await wait(1.5)
	ok(pl.swimming, "nadando, y=%.2f" % pl.global_position.y)
	p0 = pl.global_position
	await hold("move_forward", 2.0)
	ok(pl.global_position.distance_to(p0) > 2.0, "nado avança")

func t_armas() -> void:
	G.police.suspended = true
	G.owned.fuzil = true
	G.has_raygun = true
	await go(Vector3(10.5, 0.3, 12))
	Input.action_press("aim")
	for i in range(0, 6):
		await tap("weapon_%d" % (i + 1))
		ok(pl.weapons.cur == i, "seleciona arma %d" % (i + 1))
		var c: int = pl.weapons.clip[i]
		await hold("fire", 0.5)
		if i > 0:
			ok(pl.weapons.clip[i] < c, "atira: %s %d -> %d" % [pl.weapons.w().nome, c, pl.weapons.clip[i]])
			await tap("reload")
			await wait(2.4)
			ok(pl.weapons.clip[i] == pl.weapons.w().mag, "recarrega")
	Input.action_release("aim")
	# alvo humano
	pl.weapons.select(1)
	var n: Npc = G.pop.take(Npc.R.CIV, pl.global_position + Vector3(0, 0, -6))
	n.state = Npc.St.IDLE
	pl.yaw = 0.0
	pl.pitch = -0.05
	Input.action_press("aim")
	await wait(0.5)
	var killed := false
	for i in 14:
		var to: Vector3 = n.global_position + Vector3.UP * 1.1 - pl.cam.global_position
		pl.yaw = atan2(-to.x, -to.z)
		pl.pitch = asin(to.normalized().y)
		await tap("fire")
		await wait(0.2)
		if n.is_down(): killed = true; break
	Input.action_release("aim")
	ok(killed, "acerta e derruba pedestre")
	ok(G.pop.pick.items.any(func(q: Variant) -> bool: return q.life > 0.0), "pedestre solta itens")

func t_veiculos() -> void: ## todos os 96 veículos aceleram e continuam de pé
	G.police.suspended = true
	G.traffic.enabled = false
	G.pop.enabled = false
	var bad := []
	var slow := []
	var ids := CarMesh.SPECS.keys()
	var land := ids.filter(func(k: String) -> bool: return not CarMesh.SPECS[k].has("boat"))
	print("   tipos: ", ids.size())
	ok(ids.size() >= 80, "80+ tipos de veículos")
	for b in range(0, land.size(), 7):
		await go(Vector3(0, 0.3, -30))
		for v: Vehicle in G.traffic.all().duplicate(): G.traffic.drop(v)
		var vs: Array[Vehicle] = []
		for j in mini(7, land.size() - b):
			var v: Vehicle = G.traffic.take(land[b + j], Vector3(-1.9 if j % 2 == 0 else 1.9, 0.15, -20.0 - j * 24.0 + (j % 2) * 10.0), PI if j % 2 == 0 else 0.0)
			G.traffic.adopt(v)
			v.npc_driver = true
			v.mission_lock = true
			v.set_mode(Vehicle.M.DYN)
			vs.append(v)
		await wait(0.7)
		var p0 := vs.map(func(v: Vehicle) -> Vector3: return v.global_position)
		for v in vs: v.throttle = 1.0
		await wait(2.2)
		for j in vs.size():
			var v := vs[j]
			if v.global_basis.y.y < 0.75 or absf(v.global_position.y) > 2.5: bad.append("%s up=%.2f y=%.2f" % [v.kind, v.global_basis.y.y, v.global_position.y])
			if v.fwd_speed < 4.0: slow.append("%s %.1f" % [v.kind, v.fwd_speed])
	ok(bad.is_empty(), "estáveis %s" % [bad])
	ok(slow.is_empty(), "aceleram %s" % [slow])
	G.traffic.enabled = true
	G.pop.enabled = true

func t_dirigir() -> void:
	G.police.suspended = true
	for k: String in ["sedan", "solar", CarMesh.SPECS.keys().filter(func(q: String) -> bool: return CarMesh.SPECS[q].has("moto"))[3]]:
		G.traffic.enabled = false
		for v: Vehicle in G.traffic.all().duplicate(): G.traffic.drop(v)
		await go(Vector3(980, 0.4, 130))
		G.traffic.clear_near(Vector3(980, 0, 130), 300.0)
		var v: Vehicle = G.traffic.take(k, Vector3(980, 0.15, 124), 0.0)
		G.traffic.adopt(v)
		pl.place(v.door())
		await wait(0.3)
		await tap("interact")
		ok(pl.vehicle == v, "entrou: " + v.spec.nome)
		await wait(0.6)
		await hold("move_forward", 5.0)
		ok(v.speed_kmh() > 55.0, "%s: %d km/h em 5 s, up %.2f" % [k, v.speed_kmh(), v.global_basis.y.y])
		Input.action_press("move_forward")
		var y0 := v.global_rotation.y
		await hold("move_right", 0.7)
		Input.action_release("move_forward")
		ok(angle_difference(y0, v.global_rotation.y) < -0.05, "vira à direita %.2f" % angle_difference(y0, v.global_rotation.y))
		Input.action_press("handbrake")
		await wait(3.5)
		Input.action_release("handbrake")
		ok(v.speed_kmh() < 45.0, "freio de mão %d km/h" % v.speed_kmh())
		v.linear_velocity = Vector3.ZERO
		await wait(0.2)
		await tap("interact")
		ok(pl.vehicle == null, "saiu")
		await wait(0.5)
	# barco
	await go(Vector3(1200, 0, 60))
	var b: Vehicle = G.traffic.take("lancha", Vector3(1200, -1.2, 60), -PI * 0.5)
	G.traffic.adopt(b)
	pl.enter_vehicle(b)
	await wait(0.8)
	await hold("move_forward", 4.0)
	ok(b.speed_kmh() > 25.0 and b.global_basis.y.y > 0.6, "lancha %d km/h, up %.2f, y %.2f" % [b.speed_kmh(), b.global_basis.y.y, b.global_position.y])
	pl.exit_vehicle(true)
	G.traffic.enabled = true

func t_policia() -> void:
	await go(Vector3(10.5, 0.3, 14))
	await wait(2.0)
	for i in 5: G.police.crime("policial", pl.global_position)
	G.police.set_heat(1.5)
	ok(G.police.stars == 1, "1 estrela")
	var mx := [0, 0]
	for h: float in [2.5, 3.5, 5.5]:
		G.police.set_heat(h)
		for i in 60 * 14:
			immortal()
			mx[0] = maxi(mx[0], G.police.units.size())
			mx[1] = maxi(mx[1], G.pop.count(Npc.R.COP))
			G.police.heat = maxf(G.police.heat, h)
			await get_tree().physics_frame
		print("   procurado %.1f: viaturas %d, policiais %d" % [h, mx[0], mx[1]])
	ok(mx[0] >= 3 and mx[1] >= 3, "escalada de força")
	pl.hp = 1.0
	pl.armor = 0.0
	pl.hurt(50.0, Vector3.ZERO)
	ok(G.state == G.S.DEAD, "derrubado")
	ok(await until(func() -> bool: return G.state == G.S.PLAY, 20.0), "volta do hospital")
	ok(G.police.stars == 0 and pl.hp >= 99.0 and not pl.dead, "ficha limpa e vida cheia")
	G.police.set_heat(1.5)
	G.main.game_over("busted")
	ok(await until(func() -> bool: return G.state == G.S.PLAY, 20.0), "volta da delegacia")
	# despistar
	G.police.set_heat(1.2)
	await go(Vector3(-480, 70.5, -440))
	G.police.last_pos = Vector3(700, 0, 700)
	ok(await until(func() -> bool: return G.police.stars == 0, 60.0), "despistou pelo tempo")

# ---------------------------------------------------------------- missões
func autopilot(dst: Callable, sp0: float, t: float, done: Callable) -> bool:
	var sp := sp0
	for i in int(t * 60.0):
		if done.call(): return true
		immortal()
		if i % 900 == 0: print("   rota pos %s v %.1f alvo %.0f m rota %d unidades %s" % [pl.global_position.round(), pl.vehicle.fwd_speed if pl.vehicle else 0.0, pl.global_position.distance_to(dst.call()), G.missions.route.size(), G.police.units.map(func(u: Vehicle) -> Vector3: return (u.global_position - pl.global_position).round())])
		var v := pl.vehicle
		if v == null: return done.call()
		var d: Vector3 = dst.call()
		var p := Vector2(v.global_position.x, v.global_position.z)
		var r: PackedVector2Array = G.missions.route
		var tg := Vector2(d.x, d.z)
		if r.size() > 0: tg = r[0]
		if r.size() > 1 and tg.distance_to(p) < 13.0: tg = r[1]
		if tg.distance_to(p) < 40.0 and r.size() > 1: sp = 11.0
		else: sp = sp0
		pl.set_physics_process(false)
		var dv := (tg - p).normalized() # mantém a mão direita
		tg += Vector2(-dv.y, dv.x) * 2.0
		if absf(v.fwd_speed) < 0.5 and i % 120 == 0:
			for o: Vehicle in G.traffic.all(): if o != v and o.global_position.distance_to(v.global_position) < 8.0: print("      bloqueio: ", o.kind, " modo ", o.mode, " policial ", o.is_cop, " ", (o.global_position - v.global_position).round())
		v.ai_drive(Vector3(tg.x, 0, tg.y), sp, 1.0 / 60.0)
		pl.global_position = v.global_position
		await get_tree().physics_frame
	return done.call()

func t_m1() -> void:
	G.police.suspended = true
	await go(Vector3(966.5, 0.3, 331))
	await tap("interact")
	ok(G.missions.is_active(), "corrida iniciada")
	await wait(0.5)
	pl.enter_vehicle(G.missions.mcar)
	ok(await until(func() -> bool: return G.missions.si == 2, 8.0), "largada")
	var cpv := func() -> Vector3:
		var p := Vector2(pl.vehicle.global_position.x, pl.vehicle.global_position.z)
		var q := MapData.ring_pts[posmod(MapData.ring_index(p) - 3, MapData.ring_pts.size())]
		return Vector3(q.x, 0, q.y)
	for i in 60 * 150:
		if not G.missions.is_active(): break
		if pl.vehicle == null: break
		pl.vehicle.ai_drive(cpv.call(), 41.0, 1.0 / 60.0)
		pl.set_physics_process(false)
		pl.global_position = pl.vehicle.global_position
		immortal()
		await get_tree().physics_frame
	pl.set_physics_process(true)
	print("   tempo %.1f s, checkpoint %d" % [G.missions.race_t, G.missions.cp])
	ok(G.missions_done.has("corrida"), "corrida vencida, dinheiro %d" % G.money)
	G.police.suspended = false
	if pl.vehicle: pl.exit_vehicle(true)

func t_m2() -> void:
	await go(Vector3(-120, 0.3, 612))
	await tap("interact")
	ok(G.missions.is_active(), "carga iniciada")
	await wait(0.5)
	pl.enter_vehicle(G.missions.mcar)
	await wait(0.6)
	ok(G.missions.si == 1 and G.police.stars >= 2, "perseguição: %d estrelas" % G.police.stars)
	await autopilot(func() -> Vector3: return G.missions.target, 24.0, 165.0, func() -> bool: return G.missions.si != 1)
	pl.set_physics_process(true)
	print("   etapa %d, tempo restante %.0f, pos %s" % [G.missions.si, G.missions.time_left, pl.global_position])
	ok(G.missions.si == 2 or G.missions_done.has("carga"), "entregou")
	if pl.vehicle: pl.exit_vehicle(true)
	await go(Vector3(-480, 70.5, -440))
	G.police.last_pos = Vector3(700, 0, 700)
	ok(await until(func() -> bool: immortal(); return G.missions_done.has("carga"), 70.0), "missão concluída")

func t_m3() -> void:
	await go(Vector3(156, 0.3, 731))
	await tap("interact")
	ok(G.missions.is_active(), "emboscada iniciada")
	await go(Vector3(60, 0.4, 1022))
	for w in 2:
		ok(await until(func() -> bool: return G.missions._foes_left() > 0, 5.0), "onda %d: %d inimigos" % [w + 1, G.missions._foes_left()])
		var st: int = G.missions.si
		var h0 := pl.hp
		await wait(5.0)
		print("   vida após 5 s sob fogo: %.0f -> %.0f" % [h0, pl.hp])
		for f in G.missions.foes.duplicate():
			immortal()
			var k := 0
			while not f.is_down() and k < 20:
				f.hit(30.0, f.global_position + Vector3.UP, Vector3.FORWARD, true)
				k += 1
			await wait(0.1)
		ok(await until(func() -> bool: return G.missions.si > st, 3.0), "onda limpa")
	await wait(0.3)
	await go(Vector3(62, 0.4, 1040))
	ok(await until(func() -> bool: return G.missions.si == 4, 4.0), "maleta")
	await go(Vector3(156, 0.3, 731))
	ok(await until(func() -> bool: return G.missions_done.has("porto"), 4.0), "missão concluída")

func t_m4() -> void:
	G.police.suspended = true
	await go(G.missions.ground(Vector3(880, 0, -868)) + Vector3.UP * 0.3)
	await tap("interact")
	await wait(0.3)
	ok(G.missions.is_active() and G.sky.night > 0.5, "investigação iniciada à noite")
	for i in 3:
		await go(G.missions.target + Vector3(1.2, 0.4, 0))
		ok(G.missions.prompt_at(pl.global_position, false).has("text"), "pista %d em %s, jogador %s" % [i + 1, G.missions.target, pl.global_position])
		await tap("interact")
		await wait(0.3)
	ok(G.missions.si == 3, "pistas completas")
	var b: Vehicle = G.traffic.nearest(Vector3(1118, -1.2, 60), 12.0)
	ok(b != null and b.is_boat, "barco no píer")
	if b == null: return
	pl.enter_vehicle(b)
	G.missions.prompt_at(Vector3.ZERO, true)
	for i in 60 * 60:
		if G.missions.si != 3: break
		var to: Vector3 = G.missions.target - b.global_position
		var a := wrapf(atan2(-to.x, -to.z) - b.global_rotation.y, -PI, PI)
		Input.action_press("move_forward")
		if a > 0.1: Input.action_press("move_left"); Input.action_release("move_right")
		elif a < -0.1: Input.action_press("move_right"); Input.action_release("move_left")
		else: Input.action_release("move_right"); Input.action_release("move_left")
		await get_tree().physics_frame
	for q: String in ["move_forward", "move_left", "move_right"]: Input.action_release(q)
	ok(G.missions.si == 4, "chegou à boia de barco")
	for i in 60 * 50:
		if G.missions.si != 4: break
		immortal()
		if i == 300:
			ok(G.secret_sys.monster_on > 0.9, "Leviatã emergiu")
			await shot("leviata")
		await get_tree().physics_frame
	ok(G.missions.si == 5, "sobreviveu ao Leviatã")
	pl.exit_vehicle(true)
	await go(G.missions.target + Vector3.UP * 0.5)
	await wait(0.4)
	ok(G.missions.si == 6, "topo do morro")
	await go(G.missions.target + Vector3(2.6, 0.8, 0.6))
	await wait(0.3)
	await tap("interact")
	await wait(0.3)
	ok(G.missions_done.has("luzes"), "missão concluída")

func t_segredos() -> void:
	G.police.suspended = true
	G.sky.hour = 23.0
	await wait(0.3)
	await go(MapDataHill() + Vector3(2.8, 0.6, 0.4))
	await wait(0.4)
	ok(G.secret_sys.ufo.visible, "disco voador visível à noite")
	pl._scan()
	ok(pl._prompt.get("text", "") == "Pegar o Raio Estelar", "item do raio: " + str(pl._prompt.get("text", "")))
	await tap("interact")
	ok(G.has_raygun and pl.weapons.cur == 5, "raio experimental")
	await shot("ovni")
	await go(G.secret_sys.flam[0].position + Vector3(0.5, 0.4, 0))
	ok(G.secrets.has("flam0"), "flamingo dourado")
	for i in Secrets.GRAF.size():
		await go(Secrets.GRAF[i][0] + Vector3(1.6, -1.2, 1.6))
		pl._scan()
		ok(pl._prompt.get("text", "").begins_with("Fotografar"), "grafite %d (%s)" % [i, pl._prompt.get("text", "")])
	# rampa secreta
	G.traffic.enabled = false
	await go(Landmarks.RAMP_TOP + Vector3(0, -3.0, 70))
	var v: Vehicle = G.traffic.take("solar", Vector3(1003, 0.6, 640), 0.0)
	G.traffic.adopt(v)
	pl.enter_vehicle(v)
	await wait(0.5)
	v.linear_velocity = Vector3(0, 0, -36)
	Input.action_press("move_forward")
	await until(func() -> bool: v.global_position.x = lerpf(v.global_position.x, 1003.0, 0.05); return G.secrets.has("rampa"), 7.0)
	Input.action_release("move_forward")
	ok(G.secrets.has("rampa"), "salto cinematográfico, parou em %s" % v.global_position)
	pl.exit_vehicle(true)
	G.traffic.enabled = true
	# derrotar o Leviatã
	await go(Vector3(1400, 0, 0))
	ok(await until(func() -> bool: immortal(); return G.secret_sys.monster_on > 0.9, 15.0), "Leviatã aparece em mar profundo")
	for i in 40: G.secret_sys.hit_area.hit(60.0, pl.global_position, Vector3.UP, true)
	ok(G.secrets.has("leviata"), "Leviatã derrotado")

func MapDataHill() -> Vector3: return G.secret_sys.alien.position

func t_lojas() -> void:
	G.police.suspended = true
	G.money = 50000000
	var bad := []
	for e: Array in Places.LIST:
		await go(G.places.pos[e[1]] + Vector3.UP * 0.4)
		if G.main.world.ground_y(pl.global_position) > pl.global_position.y + 0.5 or pl.global_position.distance_to(G.places.pos[e[1]]) > 2.0: bad.append(e[1])
		if e[0] == "oficina":
			var v: Vehicle = G.traffic.take("sedan", G.places.road[e[1]][0], G.places.road[e[1]][1])
			G.traffic.adopt(v)
			pl.enter_vehicle(v)
			await wait(0.4)
			v.global_position = G.places.pos[e[1]] + Vector3.UP * 0.3
			await wait(0.3)
		pl._scan()
		ok(pl._prompt.has("call"), "%s: %s" % [e[2], pl._prompt.get("text", "")])
		if not pl._prompt.has("call"): continue
		pl._interact()
		await get_tree().process_frame
		if e[0] == "casa":
			ok(G.owned.has(e[1]) and G.spawn_home == e[1], "comprou casa")
			pl._interact()
			await get_tree().process_frame
		ok(G.state == G.S.PAUSE and is_instance_valid(G.menu.page), "tela aberta")
		if e[1] in ["r1", "a1", "c1", "o1", "casa_mansao"]: await shot("loja_" + e[1])
		G.menu.close()
		if pl.vehicle: pl.exit_vehicle(true)
	ok(bad.is_empty(), "marcadores acessíveis %s" % [bad])
	# compra todos os tipos de veículo (vendendo em seguida)
	var n := 0
	for k: String in CarMesh.SPECS:
		if CarMesh.SPECS[k].fam == "police": continue
		if G.places._buy_car(k, Color.RED, Places.LIST[6]): n += 1
		G.garage.clear()
	ok(n >= 80, "compráveis: %d" % n)
	G.places._buy_car("sedan", Color.RED, Places.LIST[6])
	ok(G.garage.size() == 1, "garagem")
	await go(G.places.pos["casa_kit"] + Vector3.UP * 0.3)
	G.places._house(Places.LIST[12])
	await get_tree().process_frame
	await shot("casa")
	G.main.sleep_to(8.0)
	await until(func() -> bool: return G.state == G.S.PLAY, 6.0)
	ok(absf(G.sky.hour - 8.0) < 0.3, "dormiu até %s" % G.sky.clock())
	# guarda-roupa
	G.menu.open_wardrobe("Teste", false)
	await get_tree().process_frame
	G.menu.draft.chapeu = 2
	G.menu.draft.costas = 2
	var m0: int = G.money
	ok(G.menu._cost() == 220 + 600, "preço do visual %d" % G.menu._cost())
	await shot("guarda_roupa")
	G.menu.close()
	G.places._guns(Places.LIST[3])
	await get_tree().process_frame
	pl.weapons.res[1] = 0
	G.menu._buy(G.menu.page.get_meta("x", {}), "", {}, Callable(), null)
	G.menu.close()
	ok(G.money <= m0, "economia consistente")

func t_vitrine() -> void: ## telas das lojas para captura
	G.police.suspended = true
	G.money = 850000
	for i: int in [0, 3, 6]:
		var e: Array = Places.LIST[i]
		await go(G.places.pos[e[1]] + Vector3.UP * 0.4, 2.0)
		if i == 0: await shot("fachada")
		pl._scan()
		pl._interact()
		if i == 0:
			G.menu.draft.merge({chapeu = 2, costas = 2, estampa = 3, corpo = 1, oculos = 3, bermuda = 1}, true)
			G.menu._show_man(G.menu.draft)
		if i == 6: G.menu._cat = Catalog.FAM_NAMES[Catalog.ORDER[2]]; G.menu.open_shop(e[2], _pages(e), Callable())
		await wait(0.3)
		await shot("loja_%d" % i)
		G.menu.close()

func _pages(e: Array) -> Dictionary:
	var a := []
	for k: String in Catalog.ids(Catalog.ORDER[2]): a.append(G.places._it(CarMesh.SPECS[k].nome, CarMesh.SPECS[k].price, e[2], Callable(), {car = k, cor = Color("ff2f86")}))
	return {Catalog.FAM_NAMES[Catalog.ORDER[2]]: a}

func t_modos() -> void:
	for i in 6:
		G.set_ultra(i % 2 == 0)
		await wait(0.4)
	ok(not G.ultra and G.opt.shadows == 0 and not G.sky.env.glow_enabled and G.sky.env.tonemap_mode == Environment.TONE_MAPPER_LINEAR, "modo leve")
	G.set_ultra(true)
	await wait(0.2)
	ok(G.ultra and G.sky.env.glow_enabled and G.sky.sun.shadow_enabled, "modo ultra")
	var e: Environment = G.sky.env
	ok(not e.ssr_enabled and not e.ssao_enabled and not e.ssil_enabled and not e.sdfgi_enabled and not e.volumetric_fog_enabled, "efeitos pesados desligados")
	for f: Callable in [G.menu.open_pause, G.menu.open_stats, G.menu.open_options.bind(G.menu.open_pause), G.menu.open_controls.bind(G.menu.open_pause), G.menu.open_map.bind(G.menu.open_pause)]:
		f.call()
		await get_tree().process_frame
		await get_tree().process_frame
	G.menu.close()
	G.set_opt("touch", true)
	await wait(0.2)
	ok(G.touch_ui.visible, "toque visível")
	var s: Vector2 = G.touch_ui.paint.size
	var p0 := pl.global_position
	var y0 := pl.yaw
	await finger(0, Vector2(300, s.y - 200), true)
	await drag(0, Vector2(300, s.y - 300), Vector2(0, -100))
	await finger(1, Vector2(s.x * 0.6, 250), true)
	await drag(1, Vector2(s.x * 0.6 + 80, 250), Vector2(80, 0))
	await wait(1.5)
	ok(pl.global_position.distance_to(p0) > 3.0, "joystick move %.1f m" % pl.global_position.distance_to(p0))
	ok(absf(angle_difference(y0, pl.yaw)) > 0.1, "arraste olha")
	await finger(0, Vector2(300, s.y - 300), false)
	await finger(1, Vector2(s.x * 0.6, 250), false)
	var c: int = pl.weapons.clip[1]
	pl.weapons.select(1)
	await finger(2, s + Vector2(-120, -150), true)
	await wait(0.3)
	await finger(2, s + Vector2(-120, -150), false)
	ok(pl.weapons.clip[1] < c, "botão TIRO")
	await wait(0.1)
	ok(not Input.is_action_pressed("move_forward") and not Input.is_action_pressed("fire"), "soltou tudo")
	G.set_opt("touch", false)

func finger(i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = get_window().get_final_transform() * p
	e.pressed = on
	Input.parse_input_event(e)
	await get_tree().process_frame

func drag(i: int, p: Vector2, r: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = get_window().get_final_transform() * p
	e.relative = get_window().get_final_transform().basis_xform(r)
	Input.parse_input_event(e)
	await get_tree().process_frame

func t_longo() -> void: ## travessia da cidade: vazamentos e memória
	G.police.suspended = true
	var r := MapData.ring_pts
	var base := 0
	var m0 := 0.0
	for lap in 2:
		for i in 26:
			var a: Vector2 = r[int(i * r.size() / 26.0)] if i % 2 == 0 else MapData.nodes[(i * 7) % MapData.nodes.size()]
			await go(Vector3(a.x, MapData.height(a.x, a.y) + 1.0, a.y))
			if i % 4 == 0: G.fx.explosion(pl.global_position + Vector3(8, 1, 0), 4.0, false)
			pl.hp = 100.0
			await wait(1.0)
		var n := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var m := OS.get_static_memory_usage() / 1048576.0
		print("   volta %d: nós %d, objetos %d, RAM %.0f MB, carros %d, pessoas %d, chunks %d" % [lap, n, Performance.get_monitor(Performance.OBJECT_COUNT), m, G.traffic.cars.size(), G.pop.active.size(), G.main.world.chunks.size()])
		if lap == 0: base = n; m0 = m
		else:
			ok(absi(n - base) < 400, "sem vazamento de nós (%d)" % (n - base))
			ok(m - m0 < 40.0, "memória estável (+%.1f MB)" % (m - m0))
	ok(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) < 20, "órfãos %d" % Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	ok(OS.get_static_memory_peak_usage() / 1048576.0 < 900.0, "pico de RAM %.0f MB" % (OS.get_static_memory_peak_usage() / 1048576.0))

func t_transito() -> void:
	G.police.suspended = true
	await go(Vector3(130, 0.3, 14))
	await wait(6.0)
	var seen := {}
	var moved := 0
	var track := {}
	for i in 60 * 40:
		for v: Vehicle in G.traffic.cars:
			seen[v.kind] = true
			if i % 60 == 0:
				if track.has(v) and v.global_position.distance_to(track[v]) > 3.0: moved += 1
				track[v] = v.global_position
		await get_tree().physics_frame
	print("   tipos vistos %d, amostras em movimento %d, carros %d, pedestres %d" % [seen.size(), moved, G.traffic.cars.size(), G.pop.active.size()])
	ok(seen.size() >= 6 and moved > 60, "trânsito vivo")
	ok(G.pop.active.size() >= 8, "pedestres")
	var bad := 0
	for n: Npc in G.pop.active: if n.global_position.y < -3.0: bad += 1
	ok(bad == 0, "ninguém sob o chão")
	var c := 0
	for n: Npc in G.pop.active: if n.state == Npc.St.PANIC: c += 1
	G.pop.alarm(pl.global_position, 80.0, true)
	await wait(1.0)
	var c2 := 0
	for n: Npc in G.pop.active: if n.state == Npc.St.PANIC: c2 += 1
	ok(c2 > c, "pânico %d -> %d" % [c, c2])

# ---------------------------------------------------------------- fotos
func t_fotos() -> void:
	G.police.suspended = true
	await _fotos(0, 1)

func t_cais() -> void: await _fotos(3, 4)
func t_farol() -> void: await _fotos(4, 5)
func t_centro() -> void: await _fotos(1, 2)

func t_leviata() -> void:
	G.police.suspended = true
	G.sky.hour = 20.0
	await go(Vector3(1400, 0, 60))
	var b: Vehicle = G.traffic.take("lancha", Vector3(1400, -1.2, 60), -1.2)
	G.traffic.adopt(b)
	pl.enter_vehicle(b)
	G.secret_sys.force_monster = true
	for i in 60 * 5: immortal(); await get_tree().physics_frame
	var h: Vector3 = G.secret_sys.monster.position + G.secret_sys.segs[0].position - pl.global_position
	pl.yaw = atan2(-h.x, -h.z)
	pl.last_look = G.time
	pl.pitch = -0.02
	await wait(0.05)
	await shot("leviata")

func _fotos(a: int, b: int) -> void:
	G.police.suspended = true
	for q: Array in [["praia", Vector3(966, 0.3, 262), 0.35, 17.7], ["centro_noite", Vector3(10.5, 0.3, 40), 0.2, 21.5], ["pier", Vector3(1030, 1.2, 62), -1.7, 18.6], ["cais", Vector3(30, 0.4, 1008), -2.6, 12.0], ["farol", Vector3(905, 5, -860), 0.1, 20.5]].slice(a, b):
		G.sky.hour = q[3]
		await go(q[1], q[2])
		pl.pitch = -0.08
		await wait(2.5)
		await shot(q[0])

func t_fotos2() -> void:
	G.police.suspended = true
	G.sky.hour = 18.2
	await go(Vector3(980, 0.4, 130))
	var v: Vehicle = G.traffic.take("solar", Vector3(982, 0.15, 124), 0.0, Color("ff2f86"))
	G.traffic.adopt(v)
	pl.enter_vehicle(v)
	await hold("move_forward", 2.5)
	print("   vis ", pl.vis.is_visible_in_tree(), " ", pl.vis.global_position - v.global_position, " ", pl.vis.get_parent(), " ", v.seat(), pl.vis.lower, pl.vis.body)
	await shot("dirigindo")
	pl.yaw = v.global_rotation.y + 2.4
	pl.last_look = G.time
	pl.pitch = -0.1
	await wait(0.05)
	await shot("motorista")
	pl.exit_vehicle(true)

func t_motos() -> void:
	G.police.suspended = true
	G.sky.hour = 17.0
	var ms := CarMesh.SPECS.keys().filter(func(q: String) -> bool: return CarMesh.SPECS[q].has("moto"))
	var i := 0
	await go(Vector3(972, 0.4, 210), 0.0)
	for k: String in ms.slice(0, 8):
		var m: Vehicle = G.traffic.take(k, Vector3(974.5 + (i % 4) * 2.6, 0.15, 204 - (i / 4) * 4.0), 0.9)
		if m: G.traffic.adopt(m); m.mission_lock = true
		if m and i % 2 == 0: m.show_driver(true, RandomNumberGenerator.new())
		i += 1
	pl.pitch = -0.2
	pl.yaw = -0.7
	await wait(0.4)
	await shot("motos")

func t_tiro() -> void:
	G.sky.hour = 21.0
	await go(Vector3(10.5, 0.3, 14), 2.4)
	G.police.suspended = false
	G.police.set_heat(3.6)
	Input.action_press("aim")
	pl.weapons.select(2)
	for k in 60 * 6: immortal(); await get_tree().physics_frame
	Input.action_press("fire")
	await wait(0.15)
	await shot("tiroteio")
	Input.action_release("fire")
	Input.action_release("aim")
	G.police.clear()

func t_menus() -> void:
	G.main.to_menu()
	await wait(0.6)
	await shot("menu")
	G.menu.open_wardrobe("Personagem", true, G.menu.open_main, true)
	await wait(0.2)
	await shot("personagem")
	await G.main.play()
	G.menu.open_pause()
	await shot("pausa")
	G.menu.open_options(G.menu.open_pause)
	await shot("opcoes")
	G.menu._pause()
	G.menu.open_map(G.menu.close)
	await shot("mapa")
	G.menu.close()

func t_toque() -> void:
	G.set_opt("touch", true)
	G.set_opt("show_fps", true)
	await wait(0.4)
	await shot("toque")
	G.set_ultra(false)
	await wait(0.6)
	await shot("leve")
