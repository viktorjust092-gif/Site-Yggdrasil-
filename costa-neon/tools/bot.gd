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
	if out != "": RenderingServer.render_loop_enabled = false # sem GPU: só desenha na hora da foto (exige --fixed-fps)
	await G.main.play()
	await wait(0.5)
	for t in list:
		print("== ", t)
		await call("t_" + t)
		print("   nós %d, órfãos %d, RAM %.0f MB, pico %.0f MB" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), OS.get_static_memory_usage() / 1048576.0, OS.get_static_memory_peak_usage() / 1048576.0])
	print("RESULTADO: %d verificações, %d falhas" % [checks, fails])
	# com janela, o Godot 4.5.1 às vezes trava ao encerrar as threads internas; as fotos já estão salvas
	if DisplayServer.get_name() != "headless": OS.kill(OS.get_process_id())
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

## espera os chunks em tempo real: sem desenhar, os quadros passam rápido demais para as threads
func loaded(ms := 15000) -> void:
	var t := Time.get_ticks_msec()
	while not (G.world.all_loaded() and G.world.horizonte.pronto() and G.relva.pronto()) and Time.get_ticks_msec() - t < ms: await get_tree().process_frame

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
	RenderingServer.render_loop_enabled = true
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	RenderingServer.render_loop_enabled = false
	print("   foto %s  draws %d  prims %d  vram %.0f MB  capim %d" % [n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, G.relva.tufos])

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
	for i in Weapons.DB.size(): pl.weapons.own(i)
	pl.weapons.give_ammo(1.0)
	for q in 8:
		await tap("weapon_%d" % (q + 1))
		ok(pl.weapons.w().slot == q, "tecla %d abre %s (%s)" % [q + 1, Weapons.SLOTS[q], pl.weapons.w().nome])
	var bad := []
	Input.action_press("aim")
	pl.pitch = 0.15
	for i in Weapons.DB.size():
		pl.weapons.select(i)
		pl.weapons.cd = 0.0
		var d: Dictionary = Weapons.DB[i]
		await wait(0.1)
		var c: int = pl.weapons.clip[i]
		await hold("fire", 1.0 if d.id in ["minigun", "gatlaser"] else 0.3)
		immortal()
		if d.modo == "melee":
			if pl.weapons.cd <= 0.0 and pl.weapons.punch_t <= 0.0: bad.append(d.nome + ": não golpeia")
			continue
		if pl.weapons.clip[i] >= c and pl.weapons.reloading <= 0.0: bad.append(d.nome + ": não atira")
		pl.weapons.reloading = 0.0
		pl.weapons.clip[i] = 0
		pl.weapons.start_reload()
		await wait(d.reload + 0.15)
		if pl.weapons.clip[i] <= 0: bad.append(d.nome + ": não recarrega")
		immortal()
	Input.action_release("aim")
	ok(bad.is_empty(), "%d armas atiram e recarregam %s" % [Weapons.DB.size(), bad])
	G.save_game()
	ok(G.owned.has("w_vector") and G.owned.has("w_parafal"), "arsenal salvo")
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

func _eixo(menos: String, mais: String, x: float) -> void:
	for q: Array in [[menos, -x], [mais, x]]:
		if q[1] > 0.02: Input.action_press(q[0], minf(q[1], 1.0))
		elif Input.is_action_pressed(q[0]): Input.action_release(q[0])

func _solta() -> void:
	for q: String in ["move_forward", "move_back", "move_left", "move_right", "handbrake", "crouch", "sprint", "fire"]: Input.action_release(q)

## piloto do robô: só mexe nos mesmos comandos do jogador
func _pilota(v: Vehicle, alvo: Vector3, vel: float, vy_max := 9.0) -> void:
	var p := v.global_position
	var V := v.linear_velocity
	var d := Vector2(alvo.x - p.x, alvo.z - p.z)
	var pr := Vector2(V.x, V.z) if V.length() > 5.0 else Vector2(-v.global_basis.z.x, -v.global_basis.z.z)
	var e := wrapf(atan2(-d.x, -d.y) - atan2(-pr.x, -pr.y), -PI, PI)
	var r := clampf(e * 2.0, -1.0, 1.0)
	_eixo("move_right", "move_left", signf(r) * pow(absf(r), 0.71))
	var vy := clampf((alvo.y - p.y) / maxf(d.length() / maxf(V.length(), 5.0), 2.5), -vy_max, vy_max)
	var n := clampf(vy / maxf(V.length(), 8.0) / 0.60 + (vy - V.y) * 0.03, -1.0, 1.0)
	_eixo("crouch", "handbrake", signf(n) * pow(absf(n), 0.71))
	_eixo("move_back", "move_forward", clampf((vel - V.length()) * 0.25 - v.acc_l.y * 0.0, -1.0, 1.0) if absf(vel - V.length()) > 1.0 else 0.0)

func t_voo() -> void: ## toda aeronave decola, sobe, curva, estola, faz manobra e pousa na pista
	G.police.suspended = true
	G.traffic.enabled = false
	G.pop.enabled = false
	var tr := OS.get_cmdline_user_args().has("--trace")
	var so := ""
	var parte := 0
	var partes := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--so="): so = a.substr(5)
		if a.begins_with("--parte="):
			parte = int(a.substr(8).get_slice("/", 0))
			partes = int(a.substr(8).get_slice("/", 1))
	await go(Vector3(-2520, 0.5, 440))
	G.traffic.clear_near(pl.global_position, 1e6)
	var i := -1
	for k: String in Catalog.ids("air"):
		i += 1
		if so != "" and k != so: continue
		if i % partes != parte: continue
		var spec: Dictionary = CarMesh.SPECS[k]
		var heli: bool = spec.has("heli")
		await go(Vector3(-2520, 0.5, 440))
		var v: Vehicle = G.traffic.take(k, Vector3(-2400, 0.4, 480), PI * 0.5)
		var o := v.voo
		pl.enter_vehicle(v)
		await wait(2.5)
		var y0 := v.global_position.y
		ok(v.global_basis.y.y > 0.98 and v.linear_velocity.length() < 0.3 and absf(y0 - 0.12) < 0.35, "%s parada na pista: y %.2f, vel %.2f" % [spec.nome, y0, v.linear_velocity.length()])
		if heli:
			await _voo_heli(v, tr)
			continue
		var vs: float = spec.voo[0]
		if not OS.get_cmdline_user_args().has("--so-pouso"): await _voo_aviao(v, k, spec, vs, tr)
		if v.dead: continue
		# pouso: aproximação de 3 km pelo oeste
		immortal()
		var D := maxf(1700.0, vs * 60.0)
		v.global_position = Vector3(-4180.0 - D, 40.0 + D * 0.07, 480.0)
		G.main.world.focus = v.global_position
		v.global_basis = Basis(Vector3.UP, -PI * 0.5)
		v.linear_velocity = Vector3(vs * 1.7, 0, 0)
		v.angular_velocity = Vector3.ZERO
		v._pv = v.linear_velocity
		o.gas = 0.4
		o.solo = false
		o.no_ar = 20.0
		v.spool = 1.0
		await wait(0.1)
		var tq := 0.0
		var hp0 := v.hp
		for q in 60 * 110:
			if v.hp < hp0 - 0.5:
				print("      batida: casco ", v.hp, " em ", v.global_position, " alt ", o.alt, " v ", v.linear_velocity)
				hp0 = v.hp
			var P := v.global_position
			var fal := -4120.0 - P.x
			if o.solo: break
			if fal > 0.0: _pilota(v, Vector3(P.x + 260.0, maxf(8.0 + fal * 0.07, 6.0), 480.0), vs * 1.35, 10.0)
			else: # sobre a pista: corta o motor e deixa descer
				_pilota(v, Vector3(P.x + 260.0, -30.0, 480.0), vs * 1.05, 3.0)
			if tr and q % 120 == 0: print("      final ", P.round(), " alt ", snappedf(o.alt, 0.1), " v ", snappedf(v.linear_velocity.length() / vs, 0.01), " vy ", snappedf(v.linear_velocity.y, 0.1), " gas ", snappedf(o.gas, 0.01), " ", o.aviso)
			await get_tree().physics_frame
		_solta()
		var xt := v.global_position.x
		tq = o.toque
		Input.action_press("move_back")
		if tr:
			var pv := v.linear_velocity
			for q in 60 * 6:
				await get_tree().physics_frame
				var dv := v.linear_velocity - pv
				pv = v.linear_velocity
				if q < 1 or dv.length() > 1.2 or q % 60 == 0: print("      solo ", q, " ", v.global_position, " v ", pv, " dv ", dv, " alt ", o.alt, " solo ", o.solo, " gas ", o.gas, " rot ", v.global_rotation)
		var parou := await until(func() -> bool: return v.linear_velocity.length() < 1.0, 50.0)
		_solta()
		ok(parou and v.hp > 85.0 and tq < 3.2 and absf(v.global_position.z - 480.0) < 28.0 and v.global_position.x < -2280.0, "%s pousa em x %.0f a %.1f m/s, para em %.0f m, z %.0f, casco %.0f" % [spec.nome, xt, tq, v.global_position.x - xt, v.global_position.z, v.hp])
		pl.exit_vehicle(true)
		G.traffic.release(v)
		immortal()

func _voo_aviao(v: Vehicle, k: String, spec: Dictionary, vs: float, tr: bool) -> void:
	var o := v.voo
	var x0 := v.global_position.x
	var t0 := G.time
	Input.action_press("move_forward")
	var foi := await until(func() -> bool: return v.linear_velocity.length() > vs * 1.10, 60.0)
	Input.action_press("handbrake", 0.8)
	var subiu := await until(func() -> bool: return o.alt > 4.0, 12.0)
	var dist := absf(v.global_position.x - x0)
	ok(foi and subiu and dist < 1650.0, "%s decola em %.0f m, %.1f s, a %.0f km/h" % [spec.nome, dist, G.time - t0, v.linear_velocity.length() * 3.6])
	await wait(8.0)
	var hs := v.global_position.y
	await wait(3.0)
	var sub := (v.global_position.y - hs) / 3.0
	await until(func() -> bool: return o.alt > 170.0, 40.0)
	_solta()
	await wait(3.0)
	var h1 := v.global_position.y
	ok(sub > 1.2 and o.alt > 60.0 and not v.dead, "%s sobe a %.1f m/s, altura %.0f m, %.0f km/h, trem %.1f" % [spec.nome, sub, o.alt, v.linear_velocity.length() * 3.6, o.trem])
	# solta tudo: segue reto e nivelado
	await wait(4.0)
	ok(absf(v.global_rotation.z) < 0.12 and absf(v.global_position.y - h1) < 60.0, "%s nivela sozinha: inclinação %.2f, variou %.0f m em 4 s" % [spec.nome, v.global_rotation.z, v.global_position.y - h1])
	# curva
	var yy := v.global_rotation.y
	Input.action_press("move_left")
	await wait(5.0)
	Input.action_release("move_left")
	var gy := absf(angle_difference(yy, v.global_rotation.y))
	ok(gy > 0.6, "%s curva %.0f graus em 5 s (%.0f km/h, %.1f g)" % [spec.nome, rad_to_deg(gy), v.linear_velocity.length() * 3.6, o.carga])
	# velocidade máxima nivelado
	Input.action_press("move_forward")
	for q in 60 * 25:
		var P := v.global_position
		_pilota(v, Vector3(P.x * 0.98, maxf(h1, 160.0), P.z + (-P.z) * 0.02 - v.global_basis.z.z * 400.0) - v.global_basis.z * Vector3(1, 0, 1) * 900.0, 999.0)
		await get_tree().physics_frame
		if q % 200 == 0 and tr: print("      ", k, " ", P.round(), " v ", v.linear_velocity.length() * 3.6)
	var vm := v.linear_velocity.length()
	ok(vm > float(spec.top) * 0.80, "%s máxima %.0f km/h (anunciada %.0f)" % [spec.nome, vm * 3.6, float(spec.top) * 3.6])
	_solta()
	# estol e recuperação
	var h2 := v.global_position.y
	Input.action_press("move_back")
	Input.action_press("handbrake", 0.5)
	var est := await until(func() -> bool: return o.estol > 0.5, 40.0)
	var ha := v.global_position.y
	await wait(1.0)
	var av := o.aviso
	_solta()
	Input.action_press("move_forward")
	await wait(9.0)
	_solta()
	ok(est and not v.dead and v.linear_velocity.length() > vs * 1.1, "%s estola (%s) e recupera perdendo %.0f m" % [spec.nome, av, ha - v.global_position.y])
	# manobras
	if spec.has("acro") or k == "jato":
		Input.action_press("move_forward")
		for q in 60 * 9:
			_pilota(v, v.global_position - v.global_basis.z * Vector3(1, 0, 1) * 900.0 + Vector3.UP * (260.0 - v.global_position.y), 999.0)
			await get_tree().physics_frame
		_solta()
		Input.action_press("move_forward")
		Input.action_press("sprint")
		Input.action_press("handbrake")
		var t1 := G.time
		var inv := await until(func() -> bool: return v.global_basis.y.y < -0.8, 14.0)
		var volta := await until(func() -> bool: return v.global_basis.y.y > 0.9, 14.0)
		ok(inv and volta and not v.dead, "%s looping em %.1f s, %.1f g" % [spec.nome, G.time - t1, o.carga])
		Input.action_release("handbrake")
		await wait(1.0)
		Input.action_press("move_left")
		t1 = G.time
		inv = await until(func() -> bool: return v.global_basis.y.y < -0.8, 8.0)
		volta = await until(func() -> bool: return v.global_basis.y.y > 0.9, 8.0)
		ok(inv and volta, "%s tonneau em %.1f s" % [spec.nome, G.time - t1])
		_solta()
		await wait(3.0)
		ok(absf(v.global_rotation.z) < 0.15, "%s desvira sozinha ao soltar" % spec.nome)

func _voo_heli(v: Vehicle, _tr: bool) -> void:
	var o := v.voo
	Input.action_press("handbrake")
	var s := await until(func() -> bool: return o.alt > 40.0, 15.0)
	_solta()
	await wait(2.5)
	ok(s and v.linear_velocity.length() < 1.5, "%s sobe e para no ar: %.0f m, %.1f m/s" % [v.spec.nome, o.alt, v.linear_velocity.length()])
	Input.action_press("move_forward")
	await wait(12.0)
	ok(v.linear_velocity.length() > float(v.spec.top) * 0.75, "%s avança a %.0f km/h" % [v.spec.nome, v.linear_velocity.length() * 3.6])
	var yy := v.global_rotation.y
	Input.action_press("move_left")
	await wait(3.0)
	_solta()
	var gy := absf(angle_difference(yy, v.global_rotation.y))
	ok(gy > 1.2, "%s curva %.0f graus em 3 s" % [v.spec.nome, rad_to_deg(gy)])
	await until(func() -> bool: return v.linear_velocity.length() < 2.0, 12.0)
	Input.action_press("crouch")
	var p := await until(func() -> bool: return o.solo, 40.0)
	await wait(1.0)
	_solta()
	ok(p and v.hp > 95.0 and v.global_basis.y.y > 0.9, "%s pousa a %.1f m/s, casco %.0f" % [v.spec.nome, o.toque, v.hp])
	pl.exit_vehicle(true)
	G.traffic.release(v)
	immortal()

## fotos em voo com painel: --fv=nome:tipo:x,z,alt:proa:vel:hora:cam[:gesto]|...   gesto: curva, looping, solo, tiro, toque
func t_fv() -> void:
	G.police.suspended = true
	G.traffic.enabled = false
	var spec := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--fv="): spec = a.substr(5)
	for q in spec.split("|"):
		var s := q.split(":")
		var f := s[2].split_floats(",")
		var ge: PackedStringArray = s[7].split("+") if s.size() > 7 else PackedStringArray()
		var y := maxf(MapData.height(f[0], f[1]), 0.0) + f[2]
		var p := Vector3(f[0], y, f[1])
		G.sky.hour = s[5].to_float()
		G.set_opt("touch", "toque" in ge)
		G.main.world.focus = p
		await go(Vector3(p.x, y + 0.5, p.z))
		var v: Vehicle = G.traffic.take(s[1], p, deg_to_rad(-s[3].to_float()))
		pl.enter_vehicle(v)
		pl.cam_mode = int(s[6])
		G.hud._tt = 0.0
		var vel := s[4].to_float()
		if vel > 0.0:
			v.linear_velocity = -v.global_basis.z * vel
			v._pv = v.linear_velocity
			v.spool = 1.0
			v.voo.gas = 0.75
			v.voo.solo = false
			v.voo.no_ar = 10.0
			v.voo.trem = 1.0
		await loaded()
		if "acelera" in ge: Input.action_press("move_forward")
		await wait(1.0)
		if "fumaca" in ge: pl.rastro.fumaca = true
		if "curva" in ge: Input.action_press("move_left")
		if "sobe" in ge: Input.action_press("handbrake")
		if "desce" in ge: Input.action_press("crouch")
		if "looping" in ge:
			Input.action_press("sprint")
			Input.action_press("handbrake")
		if "dorso" in ge:
			Input.action_press("sprint")
			Input.action_press("move_right")
			await until(func() -> bool: return v.global_basis.y.y < -0.9, 5.0)
			Input.action_release("move_right")
			await wait(0.3)
		await wait(1.6 if ge.size() > 0 else 0.6)
		if "longo" in ge: await wait(3.0)
		G.hud._tt = 0.0
		await shot(s[0])
		_solta()
		pl.exit_vehicle(true)
		G.traffic.release(v)
		await wait(0.1)
	G.set_opt("touch", false)

func t_salto() -> void: ## míssil do caça e paraquedas
	G.police.suspended = true
	G.traffic.enabled = false
	await go(Vector3(-2520, 0.5, 440))
	var v: Vehicle = G.traffic.take("caca", Vector3(-2450, 300.0, 480), PI * 0.5)
	pl.enter_vehicle(v)
	v.linear_velocity = Vector3(-120, 0, 0)
	v._pv = v.linear_velocity
	v.voo.gas = 0.7
	v.spool = 1.0
	await wait(1.0)
	await hold("fire", 0.3)
	ok(pl.weapons.shots.any(func(q: Dictionary) -> bool: return q.on), "caça dispara míssil")
	pl.exit_vehicle(true)
	await wait(1.5)
	await tap("jump")
	ok(pl.chute.visible, "paraquedas abre")
	await wait(1.5)
	var y1 := pl.global_position.y
	await wait(2.0)
	ok((y1 - pl.global_position.y) / 2.0 < 7.5, "desce devagar: %.1f m/s" % ((y1 - pl.global_position.y) / 2.0))
	immortal()

func t_vida() -> void: ## bichos por bioma, caça, onça, aves, barcos, aviões
	G.police.suspended = true
	var seen := {}
	for b: int in [Terra.B.CAMPO, Terra.B.MATA, Terra.B.LAVOURA, Terra.B.DESERTO]:
		var r := RandomNumberGenerator.new()
		r.seed = b * 7
		for i in 20000:
			var p := Vector2(r.randf_range(-19000, 19000), r.randf_range(-12000, 12000))
			if Terra.biome(p.x, p.y) != b or Terra.shore(p.x, p.y) > -300.0 or Terra.road_at(p).x < 100.0 or Terra.biome(p.x + 80, p.y) != b or Terra.biome(p.x - 80, p.y) != b: continue
			await go(Vector3(p.x, Terra.height(p.x, p.y) + 0.5, p.y))
			break
		for i in 12:
			await wait(1.0)
			immortal()
		for a: Animal in G.life.active: seen[a.kind] = true
		ok(G.life.active.size() >= 2, "%s: %d bichos" % [Terra.BIO[b], G.life.active.size()])
	print("   espécies vistas: ", seen.keys())
	G.life.clear()
	G.life.enabled = false
	var f := pl.global_position
	var a: Animal = G.life.take("veado", Vector3(f.x, MapData.height(f.x, f.z - 12), f.z - 12))
	await wait(2.0)
	ok(a.global_position.distance_to(f) > 16.0 or a.state == Animal.St.FLEE, "veado foge")
	a.hit(500.0, a.global_position, Vector3.FORWARD, true)
	ok(a.is_down() and G.stats.get("caca", 0) >= 1, "caça registrada")
	var o: Animal = G.life.take("onca", Vector3(f.x, MapData.height(f.x, f.z - 10), f.z - 10))
	pl.hp = 100.0
	await wait(5.0)
	ok(pl.hp < 100.0 or pl.dead, "onça ataca (vida %.0f, %s)" % [pl.hp, o.state])
	immortal()
	G.life.enabled = true
	ok(G.life.sky.any(func(q: Dictionary) -> bool: return q.n.visible), "tráfego aéreo")
	await go(Vector3(1090, 0.5, 40))
	await wait(2.0)
	ok(G.life.boats.any(func(q: Dictionary) -> bool: return q.n.visible), "barcos navegando")

func t_mapa() -> void: ## mapa-múndi, táxi e lojas das cidades
	G.menu.open_map(G.menu.close)
	await wait(0.2)
	ok(Places.LIST.size() >= 18 + Terra.towns.size() * 4, "%d lojas e casas no arquipélago" % Places.LIST.size())
	var t: Dictionary = Terra.towns[8]
	G.money = 100000
	G.hud.waypoint = Vector3(t.pos.x, 0, t.pos.y)
	G.menu._upd_taxi()
	ok(not G.menu._taxi.disabled, G.menu._taxi.text)
	G.menu._call_taxi()
	await get_tree().create_timer(3.0, true, false, true).timeout
	ok(G.state == G.S.PLAY and Vector2(pl.global_position.x, pl.global_position.z).distance_to(t.pos) < 400.0, "táxi chegou a " + t.nome)
	ok(G.money < 100000, "corrida cobrada")
	var miss := []
	for e: Array in Places.LIST:
		if absf(G.places.pos[e[1]].x) < 1500.0 and absf(G.places.pos[e[1]].z) < 1500.0: continue
		if e[1].ends_with("_t8"):
			await go(G.places.pos[e[1]] + Vector3.UP * 0.4)
			await wait(0.4)
			if G.places.prompt_at(pl.global_position, e[0] == "oficina").is_empty(): miss.append(e[2])
	ok(miss.is_empty(), "lojas de %s acessíveis %s" % [t.nome, miss])
	pl.global_position = Vector3(t.pos.x, 0.5, t.pos.y)
	G.main.game_over("wasted")
	await get_tree().create_timer(5.0, true, false, true).timeout
	ok(Vector2(pl.global_position.x, pl.global_position.z).distance_to(t.pos) < 400.0 or G.spawn_home != "", "renasce na cidade mais próxima")

func t_veiculos() -> void: ## todos os 96 veículos aceleram e continuam de pé
	G.police.suspended = true
	G.traffic.enabled = false
	G.pop.enabled = false
	var bad := []
	var slow := []
	var ids := CarMesh.SPECS.keys()
	var land := ids.filter(func(k: String) -> bool: return not CarMesh.SPECS[k].has("boat") and not CarMesh.SPECS[k].has("air"))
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

func t_pista() -> void: ## pista de testes: mede aceleração, frenagem, curva, slalom e derrapagem de todos os veículos de rua
	G.police.suspended = true
	G.traffic.enabled = false
	G.pop.enabled = false
	var plate := StaticBody3D.new()
	plate.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(60000, 10, 60000)
	cs.shape = bx
	plate.add_child(cs)
	add_child(plate)
	plate.global_position = Vector3(0, 2995, 0)
	var ids := CarMesh.SPECS.keys().filter(func(k: String) -> bool: return not CarMesh.SPECS[k].has("boat") and not CarMesh.SPECS[k].has("air"))
	for a in OS.get_cmdline_user_args(): if a.begins_with("--kinds="): ids = Array(a.substr(8).split(","))
	var vs: Array[Vehicle] = []
	for k: String in ids:
		var v := Vehicle.new()
		add_child(v)
		v.setup(k)
		v.npc_driver = true
		vs.append(v)
	var n := vs.size()
	var R := []
	for i in n: R.append({})
	var put := func(sp: float) -> void:
		for i in n:
			var v := vs[i]
			v.set_mode(Vehicle.M.PARKED)
			v.global_transform = Transform3D(Basis.IDENTITY, Vector3((i % 12) * 900.0 - 5000.0, 3000.12, (i / 12) * 2400.0 - 5000.0))
			v.throttle = 0.0; v.steer = 0.0; v.brake = 0.0; v.hand = false; v.st = 0.0
			v.hp = 100.0; v.dead = false; v.burn = 0.0
			v.set_mode(Vehicle.M.DYN)
			v.linear_velocity = Vector3(0, 0, -minf(sp, v.spec.top * 0.97))
			v.angular_velocity = Vector3.ZERO
			v._pv = v.linear_velocity
	var ff := func(v: Vehicle) -> float: return rad_to_deg(absf(Vector2(v.fwd_speed, v.global_basis.x.dot(v.linear_velocity)).angle())) if v.linear_velocity.length() > 3.0 else 0.0
	# 1) arrancada
	put.call(0.0)
	await wait(0.5)
	for v in vs: v.throttle = 1.0
	for f in 60 * 30:
		await get_tree().physics_frame
		for i in n:
			var kmh := vs[i].speed_kmh()
			for q: int in [50, 100]: if kmh >= q and not R[i].has("t%d" % q): R[i]["t%d" % q] = f / 60.0
	for i in n:
		R[i].vmax = vs[i].speed_kmh()
		R[i].desv = absf(vs[i].global_position.x - ((i % 12) * 900.0 - 5000.0))
	# 2) frenagem de 100
	put.call(27.8)
	await wait(0.2)
	for i in n: R[i].z0 = vs[i].global_position.z
	for v in vs: v.throttle = -1.0; v.brake = 1.0
	for f in 60 * 8:
		await get_tree().physics_frame
		for i in n: if vs[i].fwd_speed < 0.6 and not R[i].has("freio"): R[i].freio = R[i].z0 - vs[i].global_position.z
	# 3) volante no batente a 60, 100 e máxima
	for q: Array in [["c60", 16.7], ["c100", 27.8], ["cmax", 200.0]]:
		put.call(q[1])
		await wait(0.3)
		var up := []
		var sl := []
		var g := []
		for i in n: up.append(1.0); sl.append(0.0); g.append(0.0)
		for v in vs: v.steer = 1.0; v.throttle = 0.6
		for f in 60 * 3:
			await get_tree().physics_frame
			for i in n:
				up[i] = minf(up[i], vs[i].global_basis.y.y)
				sl[i] = maxf(sl[i], ff.call(vs[i]))
				if f > 30: g[i] = maxf(g[i], absf(vs[i].angular_velocity.y) * vs[i].linear_velocity.length() / 9.8)
		for i in n: R[i][q[0]] = [snappedf(g[i], 0.01), int(sl[i]), snappedf(up[i], 0.01), snappedf(absf(vs[i].angular_velocity.y), 0.01)]
	# 4) slalom a 90
	put.call(25.0)
	await wait(0.3)
	var su := []
	var ss := []
	for i in n: su.append(1.0); ss.append(0.0)
	for f in 60 * 7:
		await get_tree().physics_frame
		for i in n:
			vs[i].steer = 1.0 if (f / 45) % 2 == 0 else -1.0
			vs[i].throttle = 0.5
			su[i] = minf(su[i], vs[i].global_basis.y.y)
			ss[i] = maxf(ss[i], ff.call(vs[i]))
	for i in n: R[i].slalom = [int(ss[i]), snappedf(su[i], 0.01)]
	# 5) freio de mão a 80 e retomada
	put.call(22.2)
	await wait(0.3)
	var dm := []
	var rec := []
	for i in n: dm.append(0.0); rec.append(-1.0)
	for f in 60 * 5:
		var t := f / 60.0
		for i in n:
			var v := vs[i]
			v.hand = t < 0.9
			v.steer = 1.0 if t < 0.9 else 0.0
			v.throttle = 0.3 if t < 0.9 else 1.0
			var a: float = ff.call(v)
			dm[i] = maxf(dm[i], a)
			if t > 1.0 and a < 10.0 and rec[i] < 0.0: rec[i] = t - 0.9
			if a > 25.0: rec[i] = -1.0
		await get_tree().physics_frame
	for i in n: R[i].drift = [int(dm[i]), snappedf(rec[i], 0.01), snappedf(vs[i].global_basis.y.y, 0.01), int(vs[i].speed_kmh())]
	# 6) drift sustentado: puxa a mão, solta e segura volante e acelerador
	put.call(20.0)
	await wait(0.3)
	var seg := []
	for i in n: seg.append(0.0)
	for f in 60 * 5:
		var t := f / 60.0
		for i in n:
			vs[i].hand = t < 0.5
			vs[i].steer = 1.0 if t < 0.5 else (0.6 if t < 3.5 else 0.0)
			vs[i].throttle = 1.0
			if ff.call(vs[i]) > 14.0: seg[i] += 1.0 / 60.0
		await get_tree().physics_frame
	for i in n: R[i].segura = [snappedf(seg[i], 0.1), int(ff.call(vs[i])), int(vs[i].speed_kmh())]
	print("   id            0-50  0-100  vmax(ficha)  desvio | 100-0 m | 60: g/desl/pé/giro | 100 | máx | slalom | mão: âng/volta/pé/km/h")
	for i in n:
		var r: Dictionary = R[i]
		print("   %-12s %5.1f %6.1f %5d(%d) %6.1f | %5.1f | %s | %s | %s | %s | %s | drift %s" % [ids[i], r.get("t50", 99.0), r.get("t100", 99.0), int(r.vmax), int(vs[i].spec.top * 3.6), r.desv, r.get("freio", 999.0), r.c60, r.c100, r.cmax, r.slalom, r.drift, r.segura])
	var ruim := []
	for i in n:
		var r: Dictionary = R[i]
		for k: String in ["c60", "c100", "cmax"]: if r[k][2] < 0.7: ruim.append("%s capota %s" % [ids[i], k])
		if r.slalom[1] < 0.7: ruim.append(ids[i] + " capota slalom")
		if r.drift[2] < 0.7: ruim.append(ids[i] + " capota mão")
		if r.vmax < vs[i].spec.top * 3.6 * 0.82: ruim.append("%s lento %d" % [ids[i], int(r.vmax)])
	ok(ruim.is_empty(), "nenhum capota ou fica devendo velocidade %s" % [ruim])
	for v in vs: v.queue_free()
	plate.queue_free()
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
	var stk := 0.0
	var rev := 0.0
	var side := 1.0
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
		# preso: dá ré longa esterçando e depois contorna pelo outro lado, como um jogador faria
		stk = stk + 1.0 / 60.0 if absf(v.fwd_speed) < 1.5 and rev <= 0.0 else maxf(stk - 0.05, 0.0)
		if stk > 1.4:
			stk = 0.0
			rev = 4.0
			side = -side
		rev -= 1.0 / 60.0
		if rev > 2.0:
			v.brake = 0.0
			v.throttle = -1.0
			v.steer = side
		else: v.ai_drive(Vector3(tg.x, 0, tg.y) + Vector3(-dv.y, 0, dv.x) * (side * 5.0 if rev > 0.0 else 0.0), sp, 1.0 / 60.0)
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
	print("   etapa %d, tempo restante %.0f, pos %s, em pé %.2f, vida do furgão %.0f" % [G.missions.si, G.missions.time_left, pl.global_position, pl.vehicle.global_basis.y.y if pl.vehicle else 9.0, pl.vehicle.hp if pl.vehicle else -1.0])
	ok(G.missions.si == 2 or G.missions_done.has("carga"), "entregou")
	if pl.vehicle: pl.exit_vehicle(true)
	await go(Vector3(-480, 70.5, -440))
	G.police.last_pos = Vector3(700, 0, 700)
	ok(await until(func() -> bool: immortal(); return G.missions_done.has("carga"), 70.0), "missão concluída")
	print("   estrelas %d calor %.1f frio %.1f visto %s último %s jogador %s policiais %s" % [G.police.stars, G.police.heat, G.police.cool, G.police.seen, G.police.last_pos.round(), pl.global_position.round(), G.pop.active.filter(func(n: Npc) -> bool: return n.role == Npc.R.COP).map(func(n: Npc) -> int: return int(n.global_position.distance_to(pl.global_position)))])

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
		if MapData.height(pl.global_position.x, pl.global_position.z) > pl.global_position.y + 0.5 or pl.global_position.distance_to(G.places.pos[e[1]]) > 2.0: bad.append(e[1])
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

# ---------------------------------------------------------------- arquipélago
func t_mundo() -> void: ## 15 cidades, rodovias contínuas, relevo e grafo
	G.police.suspended = true
	var comp := MapData.astar.get_id_path(0, 0)
	var lost := []
	for t: Dictionary in Terra.towns:
		comp = MapData.astar.get_id_path(MapData.nearest_node(Vector2.ZERO), MapData.nearest_node(t.pos))
		if comp.is_empty(): lost.append(t.nome)
	ok(lost.is_empty(), "todas as cidades ligadas por rodovia à capital %s" % [lost])
	var bad := 0
	for k in Terra.seg_a.size():
		var m := (Terra.seg_a[k] + Terra.seg_b[k]) * 0.5
		if MapData.height(m.x, m.z) > m.y + 0.05: bad += 1
	ok(bad == 0, "terreno nunca cobre o asfalto (%d de %d trechos)" % [bad, Terra.seg_a.size()])
	for q in [0, 4, 8, 11]:
		var t: Dictionary = Terra.towns[q]
		await go(Vector3(t.pos.x + 9.0, t.y + 0.4, t.pos.y + 9.0))
		await wait(1.0)
		ok(pl.is_on_floor() and absf(pl.global_position.y - t.y) < 1.0, "%s: em pé na calçada (y %.2f)" % [t.nome, pl.global_position.y])
		var ok_c := await until(func() -> bool: return G.traffic.cars.size() >= 4 and G.pop.count(Npc.R.CIV) >= 6, 25.0)
		ok(ok_c, "%s: %d carros e %d pedestres" % [t.nome, G.traffic.cars.size(), G.pop.count(Npc.R.CIV)])

func t_estrada() -> void: ## dirige da capital até outra cidade pela ponte e pela rodovia
	G.police.suspended = true
	G.traffic.enabled = false
	G.traffic.clear_near(pl.global_position, 1e6)
	await go(Vector3(700, 0.4, -606))
	var v: Vehicle = G.traffic.take("zenite", Vector3(720, 0.3, -600), -PI * 0.5)
	pl.enter_vehicle(v)
	pl.set_physics_process(false)
	var dst := Vector2(Terra.towns[3].pos)
	var rt := MapData.route(Vector2(720, -600), dst)
	var i := 0
	var top := 0.0
	var low := 1e9
	var gap := 0
	for f in 60 * 230:
		var p := Vector2(v.global_position.x, v.global_position.z)
		while i < rt.size() - 1 and (rt[i].distance_to(p) < 20.0 or (rt[i + 1] - rt[i]).dot(p - rt[i]) > 0.0): i += 1
		if i >= rt.size() - 1: break
		v.ai_drive(Vector3(rt[i].x, 0, rt[i].y), 34.0, 1.0 / 60.0)
		pl.global_position = v.global_position
		top = maxf(top, v.global_position.y)
		var ry := MapData.road_y(p)
		low = minf(low, v.global_position.y - ry)
		if not G.world.is_loaded(v.global_position): gap += 1
		immortal()
		if f % 1200 == 0: print("   %3d s  ponto %d/%d  %s  %.0f km/h" % [f / 60, i, rt.size(), v.global_position.round(), v.speed_kmh()])
		await get_tree().physics_frame
	pl.set_physics_process(true)
	var d := Vector2(v.global_position.x, v.global_position.z).distance_to(dst)
	ok(d < 600.0, "chegou a %s pela rodovia (faltam %.0f m, ponto %d/%d, y %.1f)" % [Terra.towns[3].nome, d, i, rt.size(), v.global_position.y])
	ok(low > -1.5, "sem buracos no asfalto (mínimo %.2f m)" % low)
	ok(gap == 0, "chunks sempre carregados à frente (%d quadros sem chão)" % gap)
	ok(top > 6.0, "ponte sobe a %.1f m" % top)

func _view(n: String, p: Vector3, look: Vector3, h := 17.2) -> void:
	G.main.sky.hour = h
	G.traffic.enabled = true
	pl.place(p)
	G.main.world.focus = p
	G.main.world.force_load(p)
	pl.visible = false
	var c := Camera3D.new()
	c.far = 52000.0
	c.fov = 68.0
	add_child(c)
	c.look_at_from_position(p, look)
	G.cam = c
	c.make_current()
	G.hud.visible = false
	pl.process_mode = PROCESS_MODE_DISABLED
	await until(func() -> bool: return G.main.world.all_loaded() and G.main.world.far_task < 0 and G.main.world.far_at.distance_to(Vector2(p.x, p.z)) < 160.0, 30.0)
	await wait(1.5)
	await shot(n)
	G.cam = pl.cam
	c.queue_free()

func t_v1() -> void:
	await _view("ponte", Vector3(1090, 16, -640), Vector3(1700, 14, -590))
	await _view("vulcao", Vector3(1400, 230, -1900), Vector3(1100, 330, -4400), 16.0)
	await _view("aereo", Vector3(-1500, 420, 2300), Vector3(200, 0, 0), 16.5)
func t_v2() -> void:
	var t: Dictionary = Terra.towns[0]
	await _view("serrano", Vector3(t.pos.x - 200, 60, t.pos.y + 700), Vector3(t.pos.x, 15, t.pos.y), 17.0)
	await _view("aeroporto", Vector3(-3200, 40, 560), Vector3(-3300, 0, 200), 15.0)
	await _view("noite", Vector3(t.pos.x + 9, 5, t.pos.y + 100), Vector3(t.pos.x, 6, t.pos.y), 21.5)
func _road_view(n: String, id: int, h: float) -> void:
	var a := Terra.seg_a[id]
	var b := Terra.seg_b[id]
	await _view(n, a + Vector3(0, 4.0, 0) - (b - a) * 0.3 + (b - a).cross(Vector3.UP).normalized() * 3.0, b + (b - a) * 3.0 + Vector3(0, 2, 0), h)
func t_v3() -> void:
	var want := {3: "mata", 6: "lavoura", 5: "sertao"}
	for id in range(100, Terra.seg_a.size(), 7):
		var m := Terra.seg_a[id]
		var b := Terra.biome(m.x, m.z)
		if want.has(b) and not Terra.seg_bridge[id] and Terra.biome(m.x + 60, m.z + 60) == b and Terra.biome(m.x - 60, m.z - 60) == b:
			await _road_view("bio_" + want[b], id, 15.5)
			want.erase(b)

func _hold_gun(id: String, n: String, act := "aim", s := 0.25) -> void:
	pl.weapons.own(Weapons.IX[id])
	pl.weapons.select(Weapons.IX[id])
	pl.weapons.res[Weapons.IX[id]] = 500
	pl.pitch = -0.06
	Input.action_press("aim")
	await wait(0.6)
	if act != "aim": Input.action_press(act)
	await wait(s)
	await shot(n)
	Input.action_release(act)
	Input.action_release("aim")

func t_g1() -> void: ## capturas do arsenal: por trás e de lado
	G.police.suspended = true
	G.main.sky.hour = 19.6
	await go(Vector3(966, 0.3, 262))
	await _hold_gun("rifflaser", "g_laser", "fire", 0.2)
	await _hold_gun("vector", "g_vector", "aim", 0.1)
	pl.weapons.own(Weapons.IX.sabre)
	pl.weapons.select(Weapons.IX.sabre)
	await wait(0.4)
	await shot("g_sabre")
	var c := Camera3D.new()
	c.fov = 45.0
	add_child(c)
	c.look_at_from_position(pl.global_position + Vector3(2.6, 1.5, -2.4), pl.global_position + Vector3(0, 1.1, 0))
	c.make_current()
	Input.action_press("fire")
	await wait(0.12)
	await shot("g_sabre2")
	Input.action_release("fire")

func t_g2() -> void:
	G.police.suspended = true
	G.main.sky.hour = 16.0
	await go(Vector3(966, 0.3, 262))
	for q: Array in [["parafal", "g_parafal", "aim", 0.1], ["chamas", "g_chamas", "fire", 0.5], ["awp", "g_awp", "aim", 0.6]]: await _hold_gun(q[0], q[1], q[2], q[3])

func t_g3() -> void: ## armas e aeronaves na loja, mapa-múndi
	G.police.suspended = true
	G.money = 5000000
	for i in Weapons.DB.size(): pl.weapons.own(i)
	await go(Vector3(966, 0.3, 262))
	for q: Array in [["Submetralhadoras", "loja_smg"], ["Energia", "loja_energia"]]:
		G.menu._cat = q[0]
		G.menu._title = "Seu arsenal"
		G.places.arsenal()
		await get_tree().create_timer(0.3, true).timeout
		await shot(q[1])
		G.menu.close()
	G.menu.open_map(G.menu.close)
	await shot("mapa_perto")
	G.menu._mc = Vector2.ZERO
	G.menu._mz = 0.03
	G.hud.waypoint = Vector3(3480, 0, -7320)
	G.menu._upd_taxi()
	for m: Control in G.menu.page.find_children("*", "Control", true, false): m.queue_redraw()
	await shot("mapa_mundo")

func t_g4() -> void: ## aeronaves
	G.police.suspended = true
	G.main.sky.hour = 16.5
	await go(Vector3(-3300, 0.5, 285))
	G.traffic.clear_near(pl.global_position, 1e6)
	pl.visible = false
	var ks := Catalog.ids("air")
	for i in ks.size(): G.traffic.take(ks[i], Vector3(-3330.0 + (i % 5) * 24.0, 0.3, 255.0 + (i / 5) * 32.0), PI * 0.8)
	var c := Camera3D.new()
	c.far = 52000.0
	c.fov = 62.0
	add_child(c)
	c.look_at_from_position(Vector3(-3282, 14, 322), Vector3(-3282, 1, 262))
	c.make_current()
	await wait(1.0)
	await shot("aviao_patio")
	c.queue_free()
	pl.visible = true
	var v: Vehicle = G.traffic.take("helico", Vector3(-2300, 160, 300), -1.2)
	pl.enter_vehicle(v)
	v.spool = 1.0
	Input.action_press("move_forward")
	await wait(3.0)
	await shot("aviao_heli")
	Input.action_release("move_forward")

func t_g5() -> void: ## bichos de perto
	G.police.suspended = true
	G.life.enabled = false
	G.main.sky.hour = 16.5
	await go(Vector3(-3300, 0.5, 620))
	G.life.clear()
	var ks := Animal.KINDS.keys()
	pl.visible = false
	var y := MapData.height(-3300, 640)
	for i in ks.size():
		var a: Animal = G.life.take(ks[i], Vector3(-3300 + (i - 3.5) * 2.4, 0, 640))
		a.global_position.y = MapData.height(a.global_position.x, 640)
		a.set_physics_process(false)
		a.rotation.y = 0.9
	G.life.process_mode = Node.PROCESS_MODE_DISABLED
	var c := Camera3D.new()
	c.fov = 55.0
	add_child(c)
	c.look_at_from_position(Vector3(-3300, y + 3.0, 627), Vector3(-3300, y + 0.7, 640))
	c.make_current()
	await wait(0.4)
	await shot("bichos")
	await _view("aeroporto", Vector3(-3250, 60, 760), Vector3(-3200, 0, 250), 17.0)

func t_g6() -> void: ## vitrine com todas as malhas de arma
	G.main.sky.hour = 12.0
	await go(Vector3(966, 0.3, 262))
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(0, 900, 0)
	for i in range(1, Weapons.DB.size()):
		var m := MeshInstance3D.new()
		m.mesh = pl.weapons.meshes[i]
		root.add_child(m)
		var a := m.mesh.get_aabb()
		var k := 0.92 / maxf(a.size.z, 0.35)
		m.transform = Transform3D(Basis(Vector3.UP, -1.35).scaled(Vector3.ONE * k), Vector3(((i - 1) % 8 - 3.5) * 1.15, (2.5 - (i - 1) / 8) * 0.85, 0))
		m.position -= m.basis * a.get_center()
	pl.visible = false
	var c := Camera3D.new()
	c.fov = 50.0
	add_child(c)
	c.look_at_from_position(Vector3(0, 900, 6.6), Vector3(0, 900, 0))
	c.make_current()
	G.hud.visible = false
	await wait(0.2)
	await shot("armas")

func t_g7() -> void:
	G.police.suspended = true
	G.hud.waypoint = Vector3(3480, 0, -7320)
	G.money = 9000
	G.menu.open_map(G.menu.close)
	await shot("mapa_perto")
	G.menu._mc = Vector2.ZERO
	G.menu._mz = 0.03
	G.menu._upd_taxi()
	for m: Control in G.menu.page.find_children("*", "Control", true, false): m.queue_redraw()
	await shot("mapa_mundo")

func t_v5() -> void: await _view("vulcao", Vector3(1400, 230, -1900), Vector3(1100, 330, -4400), 16.0)

func t_g8() -> void: ## controles de toque no helicóptero e modo Leve
	G.police.suspended = true
	G.set_opt("touch", true)
	await go(Vector3(300, 0.5, 260))
	var v: Vehicle = G.traffic.take("helico_pm", Vector3(420, 110, 700), 0.4)
	pl.enter_vehicle(v)
	v.spool = 1.0
	Input.action_press("move_forward")
	await wait(1.5)
	await shot("toque_ar")
	Input.action_release("move_forward")
	pl.exit_vehicle(true)
	await wait(1.6)
	await tap("jump")
	await wait(0.8)
	G.set_ultra(false)
	await wait(0.2)
	await shot("paraquedas_leve")
	G.set_ultra(true)
	G.set_opt("touch", false)

# ---------------------------------------------------------------- vitrine visual (antes/depois dos efeitos)
## câmera livre com o jogo rodando; o jogador continua no mundo
func _cam(p: Vector3, look: Vector3, fov := 45.0) -> Camera3D:
	var c := Camera3D.new()
	c.far = 52000.0
	c.near = 0.05
	c.fov = fov
	add_child(c)
	c.look_at_from_position(p, look)
	G.cam = c
	c.make_current()
	return c

func _uncam(c: Camera3D) -> void:
	G.cam = pl.cam
	pl.cam.make_current()
	c.queue_free()

func t_k1() -> void: ## pessoas de perto
	G.police.suspended = true
	G.main.sky.hour = 16.3
	await go(Vector3(972, 0.3, 262), -PI * 0.5)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 3:
		var h := HumanBody.new(i % 2 == 1)
		add_child(h)
		h.randomize_look(r)
		h.position = pl.global_position + Vector3(0.0, 0, (i + 1) * 0.85)
		h.rotation.y = -PI * 0.5
		h.pose(1.0, "move", 0.0)
	await wait(1.0)
	G.hud.visible = false
	var f := pl.global_position
	var c := _cam(f + Vector3(2.5, 1.55, 1.3), f + Vector3(0, 1.15, 1.25), 48.0)
	await shot("k_gente")
	c.look_at_from_position(f + Vector3(0.95, 1.62, 0.22), f + Vector3(0, 1.58, 0.0))
	c.fov = 34.0
	await shot("k_rosto")
	G.hud.visible = true

func t_k2() -> void: ## carros de perto
	G.police.suspended = true
	G.main.sky.hour = 16.8
	await go(Vector3(972, 0.3, 230))
	pl.visible = false
	G.hud.visible = false
	var a: Vehicle = G.traffic.take("solar", Vector3(980.0, 0.1, 222), 0.5, Color("e8154f"))
	var b: Vehicle = G.traffic.take(Catalog.ids("sport")[0], Vector3(983.6, 0.1, 218), 0.5, Color("f7b11d"))
	for v: Vehicle in [a, b]: G.traffic.adopt(v); v.mission_lock = true
	await wait(0.8)
	var p := a.global_position
	var c := _cam(a.global_transform * Vector3(-2.6, 1.35, -4.4), p + Vector3(0.4, 0.55, 0), 46.0)
	await shot("k_carro")
	c.look_at_from_position(b.global_transform * Vector3(2.8, 1.2, 4.2), b.global_position + Vector3(0, 0.55, 0))
	await shot("k_carro2")
	c.look_at_from_position(b.global_transform * Vector3(-1.9, 0.75, -2.3), b.global_transform * Vector3(-0.8, 0.5, -1.2))
	await shot("k_roda")

func t_k3() -> void: ## rua de dia
	G.police.suspended = true
	G.main.sky.hour = 15.2
	pl.visible = false
	G.hud.visible = false
	await go(Vector3(130.5, 0.3, 40))
	var c := _cam(Vector3(128.4, 1.75, 44), Vector3(131.5, 5.0, 0), 66.0)
	await wait(2.0)
	await shot("k_centro")
	await go(Vector3(966, 0.3, 262))
	c.look_at_from_position(Vector3(972, 1.9, 262), Vector3(946, 6.0, 226))
	await wait(1.5)
	await shot("k_orla")
	await go(Vector3(-370, 0.3, 610))
	c.look_at_from_position(Vector3(-367, 1.8, 616), Vector3(-392, 3.0, 580))
	await wait(1.5)
	await shot("k_bairro")

func t_k4() -> void: ## velocidade ao pôr do sol
	G.police.suspended = true
	G.main.sky.hour = 18.0
	await go(Vector3(120, 0.4, 340))
	var v: Vehicle = G.traffic.take(Catalog.ids("sport")[0], Vector3(121.8, 0.15, 330), 0.0, Color("ff2f86"))
	G.traffic.adopt(v)
	pl.enter_vehicle(v)
	Input.action_press("move_forward")
	await wait(1.0)
	v.linear_velocity = -v.global_basis.z * 44.0
	await wait(0.5)
	await shot("k_veloz")
	print("   velocidade %.0f km/h, desfoque %.2f" % [v.speed_kmh(), G.lens.amount])
	Input.action_release("move_forward")

func t_k5() -> void: ## noite: postes, faróis, neon
	G.police.suspended = true
	G.main.sky.hour = 21.3
	await go(Vector3(128, 0.4, 300))
	var v: Vehicle = G.traffic.take("solar", Vector3(121.8, 0.15, 290), 0.0, Color("19c8c4"))
	G.traffic.adopt(v)
	pl.enter_vehicle(v)
	v.lights = true
	await wait(1.2)
	await shot("k_noite")
	pl.yaw = v.global_rotation.y + 2.6
	pl.last_look = G.time
	await wait(0.05)
	await shot("k_noite2")

func t_k6() -> void: ## sol atrás das palmeiras
	G.police.suspended = true
	G.main.sky.hour = 18.15
	pl.visible = false
	G.hud.visible = false
	await go(Vector3(960, 0.3, 200))
	var d: Vector3 = G.sky.sun.global_basis.z
	var p := Vector3(948, 2.2, 214)
	var c := _cam(p, p + Vector3(d.x, 0.13, d.z) * 10.0, 62.0)
	await wait(1.5)
	await shot("k_sol")
	await go(Vector3(-240, 0.3, 120))
	p = Vector3(-300, 2.4, 120)
	c.look_at_from_position(p, p + Vector3(d.x, 0.16, 0) * 10.0)
	await wait(1.5)
	await shot("k_sol2")

func t_n1() -> void: ## direção: câmera, rolagem da carroceria, derrapagem e capô
	G.police.suspended = true
	G.traffic.enabled = false
	G.sky.hour = 16.4
	for q: Array in [["muscle", 0], ["suv", 1], ["ninja", 2]]:
		await go(Vector3(980, 0.4, 330))
		for v: Vehicle in G.traffic.all().duplicate(): G.traffic.drop(v)
		var v: Vehicle = G.traffic.take(q[0], Vector3(976, 0.15, 330), 0.0)
		pl.enter_vehicle(v)
		await wait(0.4)
		v.linear_velocity = Vector3(0, 0, -21)
		Input.action_press("move_forward")
		await wait(0.9)
		Input.action_press("move_left")
		if q[1] != 1: Input.action_press("handbrake")
		await wait(0.55)
		await shot("n1_" + q[0])
		if q[1] == 0:
			pl.cam_mode = 2
			await wait(0.1)
			await shot("n1_capo")
			pl.cam_mode = 0
		for a: String in ["move_left", "handbrake", "move_forward"]: Input.action_release(a)
		pl.exit_vehicle(true)

## fotos livres: --ver=nome:x,z,alt:x,z,alt:hora[:abertura]|...  (altura acima do chão local)
func t_ver() -> void:
	G.police.suspended = true
	var spec := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--ver="): spec = a.substr(6)
	pl.visible = false
	G.hud.visible = false
	var c: Camera3D = null
	for q in spec.split("|"):
		var s := q.split(":")
		var pt := func(t: String) -> Vector3:
			var f := t.split_floats(",")
			return Vector3(f[0], maxf(maxf(MapData.height(f[0], f[1]), Terra.town_y(Vector2(f[0], f[1]))), -1.4) + f[2], f[1])
		var p: Vector3 = pt.call(s[1])
		var l: Vector3 = pt.call(s[2])
		G.sky.hour = s[3].to_float()
		pl.place(Vector3(p.x, maxf(MapData.height(p.x, p.z), Terra.town_y(Vector2(p.x, p.z))) + 0.6, p.z), 0.0)
		G.main.world.focus = p
		G.main.world.force_load(p)
		if c == null: c = _cam(p, l)
		c.look_at_from_position(p, l)
		c.fov = s[4].to_float() if s.size() > 4 else 60.0
		await loaded()
		await wait(0.8)
		await shot(s[0])
		if "--semchunk" in OS.get_cmdline_user_args(): # a mesma vista só com o horizonte, para comparar cor e volume
			for k: Vector2i in G.world.chunks: G.world.chunks[k].visible = false
			G.field.visible = false
			G.world.mask.fill(Color(0, 0, 0))
			G.world.mask_tex.update(G.world.mask)
			await shot(s[0] + "_longe")
			for k: Vector2i in G.world.chunks: G.world.chunks[k].visible = true
			G.field.visible = true
			for k: Vector2i in G.world.chunks: G.world._mask(k, G.world.chunks[k].has_ground)
	pl.visible = true
	G.hud.visible = true

## encerra no meio do carregamento: as threads em andamento não podem derrubar o programa
## capim 3D: nasce no campo, no morro e no gramado; nunca no asfalto, na areia nem dentro das casas
func t_relva() -> void:
	for q: Array in [["campo", Vector2(1440, -1920), 400], ["morro da capital", Vector2(-330, -300), 300], ["mata", Vector2(-1920, 1560), 300], ["bairro com jardim", Vector2(-600, 360), 60]]:
		var n := 0
		var ruim := 0
		var k := Vector2i((q[1] / 120.0).round())
		var t := Time.get_ticks_usec()
		var c := ChunkData.new(k.x, k.y).build()
		var a := Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		if not c.verde.is_empty():
			for x in 6:
				for z in 6:
					var b := Relva.semear(Vector2i(k.x * 6 - 3 + x, k.y * 6 - 3 + z), c.verde)
					n += b.size() / 16
					for i in range(0, b.size(), 16):
						if absf(b[i + 7] + 0.03 - MapData.height(b[i + 3], b[i + 11])) > 1.6: ruim += 1
		ok(n > q[2] and ruim * 50 <= n, "capim em %s: %d tufos, %d fora do chão (chunk %d us, capim %d us)" % [q[0], n, ruim, a, Time.get_ticks_usec() - t])

func t_sair() -> void:
	await go(Vector3(300, 1, 300))
	var alvo: Array = [Vector3(-8000, 1, 4000), Vector3(11000, 1, -5000), Vector3(3000, 1, 9000), Vector3(-13000, 41, -700)]
	for p: Vector3 in alvo:
		pl.global_position = p
		G.main.world.focus = p
		await wait(0.3)
	ok(true, "saída com tarefas em andamento")

## custo de gerar e montar chunks de cada tipo de lugar
func t_custo() -> void:
	G.traffic.enabled = false
	G.pop.enabled = false
	var sets := {}
	for k: Vector2i in Terra.tcell:
		var q: int = Terra.tcell[k]
		var n: String = MapData.D_NAMES[mini(MapData.district(Vector2(k) * 120.0), 7)]
		if not sets.has(n): sets[n] = []
		if sets[n].size() < 14 and hash(k) % 5 == 0: sets[n].append(k)
	sets["capital"] = []
	for x in range(-7, 8, 2): for z in range(-7, 8, 3): sets.capital.append(Vector2i(x, z))
	sets["favela"] = []
	for x in range(-18, -14): for z in range(86, 92): if Terra.biome(x * 120.0, z * 120.0) == Terra.B.FAVELA: sets.favela.append(Vector2i(x, z))
	sets["estrada"] = Terra.own.keys().slice(0, 4000, 150)
	sets["mata"] = []
	for x in range(-60, 60, 7): for z in range(-40, 40, 9): if Terra.biome(x * 120.0, z * 120.0) == Terra.B.MATA: sets.mata.append(Vector2i(x, z))
	for n: String in sets:
		var t0 := 0
		var worst := 0
		var mt := 0
		var mw := 0
		var steps := 0
		var tot := {box = 0, bits = 0, cyl = 0, props = 0, kits = 0, glows = 0, cols = 0, tris = 0}
		for k: Vector2i in sets[n]:
			var a := Time.get_ticks_usec()
			var cd := ChunkData.new(k.x, k.y).build()
			var d := Time.get_ticks_usec() - a
			t0 += d
			worst = maxi(worst, d)
			tot.box += cd.boxes.size() / 20
			tot.bits += cd.bits.size() / 20
			tot.cyl += cd.cyls.size() / 20
			tot.cols += cd.cols.size()
			for q: String in cd.props: tot.props += cd.props[q].size() / 16
			for q: String in cd.glows: tot.glows += cd.glows[q].size() / 16
			for z in cd.kits: for q: String in z: tot.kits += z[q].size() / 16
			if cd.ground: tot.tris += cd.ground.ix.size() / 3
			var c := Chunk.new()
			c.setup(cd)
			G.world.add_child(c)
			while true:
				a = Time.get_ticks_usec()
				var e := c.step()
				d = Time.get_ticks_usec() - a
				mt += d
				mw = maxi(mw, d)
				steps += 1
				if e: break
			c.queue_free()
			await get_tree().process_frame
		var m := maxi(sets[n].size(), 1)
		for q: String in tot: tot[q] /= m
		print("   %-20s %3d chunks  gera %.1f ms (pior %.1f)  monta %.2f ms em %d etapas (pior %.2f)  %s" % [n, sets[n].size(), t0 / 1000.0 / m, worst / 1000.0, mt / 1000.0 / m, steps / m, mw / 1000.0, tot])

## pontos fixos do jogo (missões, segredos, lojas, vagas) livres de paredes e com chão embaixo
func t_pontos() -> void:
	G.police.suspended = true
	G.traffic.enabled = false
	G.pop.enabled = false
	var pts := {}
	for m: Dictionary in Missions.INFO: pts["missão " + m.id] = m.pos
	pts["furgão"] = Vector3(-96, 0.1, 605.6)
	pts["entrega"] = Vector3(-606, 0.05, 240)
	pts["início"] = Main.START
	for i in Secrets.FLAMINGOS.size(): pts["flamingo %d" % i] = G.secret_sys._h(Secrets.FLAMINGOS[i])
	for e: Array in Places.LIST:
		pts["loja " + e[1]] = G.places.pos[e[1]]
		pts["vaga " + e[1]] = G.places.road[e[1]][0]
	var only := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--so="): only = a.substr(5)
	var sh := CapsuleShape3D.new()
	sh.radius = 0.36
	sh.height = 1.7
	var car := BoxShape3D.new()
	car.size = Vector3(1.9, 1.3, 4.6)
	var bad := []
	var part := 0
	var parts := 1
	for a in OS.get_cmdline_user_args(): if a.begins_with("--parte="): part = a.substr(8).split("/")[0].to_int(); parts = a.substr(8).split("/")[1].to_int()
	var n := 0
	for k: String in pts:
		n += 1
		if only != "" and not k.contains(only): continue
		if n % parts != part: continue
		var p: Vector3 = pts[k]
		G.world.focus = p
		G.world.force_load(p)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var q := PhysicsShapeQueryParameters3D.new()
		q.collision_mask = 1
		q.shape = car if k.begins_with("vaga") or k == "furgão" else sh
		q.transform = Transform3D(Basis(Vector3.UP, G.places.road[k.substr(5)][1] if k.begins_with("vaga") else (PI * 0.5 if k == "furgão" else 0.0)), p + Vector3(0, 1.1, 0))
		var hit := pl.get_world_3d().direct_space_state.intersect_shape(q, 4)
		if not hit.is_empty():
			var c: Object = hit[0].collider
			var d := ""
			if c is Chunk:
				var t := PhysicsServer3D.body_get_shape_transform(c.body, hit[0].shape)
				d = "%s %s" % [t.origin, PhysicsServer3D.shape_get_data(PhysicsServer3D.body_get_shape(c.body, hit[0].shape))]
			else: d = str(c)
			bad.append(k)
			print("   bloqueado: %s em %s por %s" % [k, p, d])
		var r := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 3.0, 1)
		var g := pl.get_world_3d().direct_space_state.intersect_ray(r)
		if g.is_empty() or absf(g.position.y - p.y) > 0.6:
			bad.append(k)
			print("   sem chão: %s em %s (%s)" % [k, p, g.get("position", "nada")])
		if n % 40 == 0: await get_tree().process_frame
	ok(bad.is_empty(), "%d pontos fixos acessíveis %s" % [pts.size(), bad])

## lista o que existe em volta de um ponto: --em=x,z[,raio]
func t_sonda() -> void:
	var f: PackedFloat64Array = []
	for a in OS.get_cmdline_user_args(): if a.begins_with("--em="): f = a.substr(5).split_floats(",")
	var p := Vector3(f[0], maxf(MapData.height(f[0], f[1]), MapData.road_y(Vector2(f[0], f[1]))) + 1.0, f[1])
	G.world.focus = p
	G.world.force_load(p)
	await get_tree().physics_frame
	await get_tree().physics_frame
	print("   relevo %.2f  estrada %s  bioma %d  lugar %s" % [MapData.height(p.x, p.z), Terra.road_at(Vector2(p.x, p.z)), Terra.biome(p.x, p.z), MapData.place(Vector2(p.x, p.z))])
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = f[2] if f.size() > 2 else 6.0
	q.shape = s
	q.transform.origin = p
	q.collision_mask = 1
	for h in pl.get_world_3d().direct_space_state.intersect_shape(q, 32):
		if h.collider is Chunk:
			var t := PhysicsServer3D.body_get_shape_transform(h.collider.body, h.shape)
			var d: Variant = PhysicsServer3D.shape_get_data(PhysicsServer3D.body_get_shape(h.collider.body, h.shape))
			print("   chunk %s forma %s giro %.2f %s" % [h.collider.key, t.origin, t.basis.get_euler().y, "relevo" if d is Dictionary and d.has("faces") else d])
		else: print("   ", h.collider)
