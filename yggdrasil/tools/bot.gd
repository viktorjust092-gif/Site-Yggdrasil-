extends Node
## Teste automatico: joga e fotografa. args: roteiro [n]
var j
var t := 0.0
var out := OS.get_environment("BOT_OUT") + "/" if OS.has_environment("BOT_OUT") else "user://"
var dir := Vector2(1, 0)
var td := 0.0
var bot := false
var log_t := 0.0
var preso := 0.0
var min_hp := 1.0
var ult := Vector2.ZERO
var god := false
var para_pular := false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.render_loop_enabled = false
	_roda.call_deferred()
func esp(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
func foto(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + n + ".png")
	print("foto ", n)
	# so desenha perto das fotos; exige --fixed-fps 60
	RenderingServer.render_loop_enabled = false
func _pula() -> void:
	while true:
		await esp(.05)
		if j.menus.modal and not para_pular:
			j.menus.seguiu.emit(0)
func comeca(c: int, nv := 1) -> void:
	_pula()
	G.vaga = 5
	G.novo("Teste", c)
	j.comeca(true)
	while j.ocup or not j.hud.visible:
		await get_tree().process_frame
	if nv > 1:
		sobe(nv)
func sobe(nv: int) -> void:
	G.S.nv = nv
	G.S.pa = 0
	for k in G.S.at:
		G.S.at[k] = 5 + int(nv * 1.25)
	for s in Itens.SLOTS:
		var sl: String = "anel" if s.begins_with("anel") else s
		G.S.eq[s] = Itens.gera(nv, 3 if nv > 60 else 2, sl, Classes.C[G.S.c1].armas[0] if s == "arma" else "")
	for i in 6:
		if nv >= j.menus.nv_h(i):
			G.S.hb["%d:%d" % [G.S.c1, i]] = maxi(1, nv / 9)
			G.S.barra[i] = "%d:%d" % [G.S.c1, i]
	G.calc()
	j.jog.hp = G.st.hpmax
	j.jog.esp = G.st.espmax
func _roda() -> void:
	var a := OS.get_cmdline_user_args()
	await call(a[0], a.slice(1))
	print("fim")
	get_tree().quit()
func tela1(_a) -> void:
	await esp(6)
	await foto("t_titulo")
	j.menus._nova()
	await esp(1.5)
	await foto("t_novo")
	await comeca(2, 20)
	await esp(2.5)
	await foto("t_vila")
func _physics_process(dt: float) -> void:
	if not bot or not j.jogando():
		return
	var g: Jogador = j.jog
	td -= dt
	if god:
		g.hp = G.st.hpmax
	var e: Inim = j.cb.proximo(g.p, 75.0)
	min_hp = minf(min_hp, g.hp / G.st.hpmax)
	log_t += dt
	if log_t > 1.2:
		preso = 2.2 if g.p.distance_to(ult) < .8 and (not e or e.p.distance_to(g.p) > 5) else 0.0
		ult = g.p
		log_t = 0
	preso -= dt
	if preso > 0:
		e = null
	var w: Dictionary = Itens.ARMAS[G.st.tw]
	var al := 2.6 if w.modo == "arco" else 9.0
	j.hud.set_process(true)
	if e:
		var d := e.p - g.p
		var m := d.normalized() if d.length() > al else (-d.normalized() if al > 5 and d.length() < 4 else Vector2.ZERO)
		mv(m)
		g.tem_mira = false
		g.in_atq = d.length() < maxf(al, w.r)
		if d.length() < 11:
			for i in 6:
				g.usa(i)
		if d.length() < 11 and G.S.c2 >= 0:
			g.usa_fusao()
		for q in j.cb.atr:
			if q.has("dano") and q.p.distance_to(g.p) < q.r and randf() < .1:
				g.esquiva()
	else:
		if td <= 0:
			td = 4.0
			dir = Vector2.from_angle(randf() * TAU)
		mv(dir)
		g.in_atq = false
		if randf() < dt * .5:
			td = 0
	if g.hp < G.st.hpmax * .45:
		g.pocao()
	if G.S.inv.size() > 20:
		j.menus._melhores()
		j.menus.fecha()
		G.S.inv.clear()
func mv(v: Vector2) -> void:
	j.jog.in_mov = Vector2(v.x - v.y, v.x + v.y) * .7071
func _gasta() -> void:
	if G.S.ph > 0:
		var ids: Array = G.S.barra.filter(func(x): return x != "")
		for i in 6:
			var id := "%d:%d" % [G.S.c1, i]
			if G.S.nv >= j.menus.nv_h(i) and G.rk(id) == 0 and G.S.ph > 0:
				G.S.hb[id] = 1
				G.S.barra[i] = id
				G.S.ph -= 1
		while G.S.ph > 0:
			var id: String = ids.pick_random()
			G.S.hb[id] = G.rk(id) + 1
			G.S.ph -= 1
	while G.S.pa > 0:
		G.S.at[["for","vit"].pick_random()] += 1
		G.S.pa -= 1
	G.calc()
func luta(a) -> void:
	var c := int(a[0])
	await comeca(c, int(a[1]))
	j.hud.process_mode = Node.PROCESS_MODE_ALWAYS
	j.hud._entrada_off = true
	bot = true
	G.S.livre = 12
	j.jog.poe(j.jog.p)
	await j.carrega_em(Terra.centros[int(a[2])] + Vector2(75, 50), int(a[2]))
	for i in int(a[3]):
		await esp(4)
		await foto("l%d_%d" % [c, i])
		print("nv ", G.S.nv, " abates ", G.S.abates, " mortes ", G.S.mortes, " hp ", int(j.jog.hp), "/", int(G.st.hpmax), " ini ", j.cb.ini.size(), " fps ", Engine.get_frames_per_second())

func tela0(_a) -> void:
	await esp(6)
	await foto("tt_%s" % OS.get_environment("TX"))

## mede o ritmo: classe nivel reino segundos
func mede(a) -> void:
	await comeca(int(a[0]), int(a[1]))
	bot = true
	G.S.livre = 12
	j.hud._entrada_off = true
	await j.carrega_em(Terra.centros[int(a[2])] + Vector2(75, 50), int(a[2]))
	var n := int(a[3])
	for i in 3:
		var a0: int = G.S.abates
		var n0: int = G.S.nv
		var m0: int = G.S.mortes
		min_hp = 1.0
		for z in n / 3:
			await esp(1)
			if not j.jog.vivo:
				await esp(2.5)
				j.renasce()
				await esp(1)
			_gasta()
		print("c%s r%s: nv %d->%d abates %d mortes %d hp %d%% min %d%% dps %s pocoes %d ouro %s" % [a[0], a[2], n0, G.S.nv, G.S.abates - a0, G.S.mortes - m0, int(j.jog.hp / G.st.hpmax * 100), int(min_hp * 100), Combate.fmt(G.dps()), G.S.po, Combate.fmt(G.S.ouro)])

func onde(a) -> void:
	await comeca(2, 5)
	bot = true
	G.S.livre = 12
	j.hud._entrada_off = true
	await j.carrega_em(Terra.centros[int(a[0])] + Vector2(75, 50), int(a[0]))
	for i in 40:
		await esp(.5)
		var e: Inim = j.cb.proximo(j.jog.p, 26)
		print(j.jog.p.snapped(Vector2(.1, .1)), " duro ", j.mundo.duro(j.jog.p), " mov ", j.jog.in_mov.snapped(Vector2(.1, .1)), " atq ", j.jog.in_atq, " perto ", j.cb.perto(j.jog.p, 15).size(), " e ", [e.nome, e.p.distance_to(j.jog.p), e.acor, e.est] if e else null, " hp ", int(j.jog.hp), " preso ", snappedf(preso, .1), " ab ", G.S.abates)

## luta contra o guardiao: classe nivel reino [classe2]
func guardiao(a) -> void:
	await comeca(int(a[0]), int(a[1]))
	var r := int(a[2])
	G.S.livre = 12
	G.S.ato = r
	G.S.passo = Hist.A[r].passos.size() - 1
	if a.size() > 3:
		j.menus._funde(int(a[3]), 0)
	j.hud._entrada_off = true
	var p: Vector2 = j.objetivo()
	await j.carrega_em(p + Vector2(1, 1), r)
	j._perto()
	print("ponto ", j.perto_pi, " em ", j.jog.p, " alvo ", p, " pi ", j.lista_pi().size(), " passo ", j.passo_at())
	j.interage()
	await esp(2)
	await foto("g%d_0" % r)
	await esp(1.5)
	bot = true
	var i := 0
	while i < 90 and j.chefe:
		await esp(1)
		i += 1
		if i in [6, 14]:
			await foto("g%d_%d" % [r, 1 if i == 6 else 2])
		G.S.po = mini(G.S.po, 5)
		if not j.jog.vivo:
			print("morreu em ", i, " chefe ", int(j.chefe.hp / j.chefe.mx * 100), "%")
			break
	if j.chefe:
		print([j.chefe.p, j.jog.p, j.chefe.est, j.chefe.emp, j.chefe.vel, j.chefe.gelado, j.mundo.duro(j.chefe.p), j.jog.in_atq, G.S.eq.arma.t])
	print("guardiao ", r, " c", a[0], " tempo ", i, " vivo ", j.jog.vivo, " min ", int(min_hp * 100), " itens ", j.cb.itens.size(), " fase ", j.chefe.fz if j.chefe else -1, " hp ", int(j.chefe.hp / j.chefe.mx * 100) if j.chefe else 0)
	await esp(8)
	print("ato ", G.S.ato, " passo ", G.S.passo, " livre ", G.S.livre, " nv ", G.S.nv)
func menus(a) -> void:
	await comeca(int(a[0]), 260)
	j.menus._funde(int(a[1]), 0)
	G.S.ouro = 1e7
	G.S.pa = 40
	G.S.ph = 60
	G.S.parv = 12
	G.S.livre = 5
	for i in 30:
		G.S.inv.append(Itens.gera(240 + randi() % 40, [0, 1, 1, 2, 2, 3, 3, 4, 5].pick_random()))
	G.S.mem = [1, 4, 7]
	await esp(4)
	for n in a.slice(2):
		if n == "bolsa" or n == "loja" or n == "ferreiro":
			j.menus.abre(n)
			j.menus.sel = G.S.inv.filter(func(x): return x.r >= 4)[0]
			j.menus.re()
		else:
			j.menus.abre(n)
		await esp(.6)
		await foto("m_" + n)
		j.menus.fecha()

## dano real por segundo, em "vidas de monstro": classes, separadas por virgula; niveis
func boneco(a) -> void:
	var cs := (a[0] as String).split(",")
	await comeca(int(cs[0]), 5)
	G.S.livre = 12
	j.hud._entrada_off = true
	var p: Vector2 = Terra.centros[0] + Vector2(0, -480)
	await j.carrega_em(p, 0)
	bot = true
	god = true
	for c in cs:
		var lin := "c%s:" % c
		for n in (a[1] as String).split(","):
			var nv := int(n)
			G.S.c1 = int(c)
			G.S.hb = {}
			G.S.eq = {}
			sobe(nv)
			j.jog.cds.clear()
			j.cb.limpa()
			var e: Inim = j.cb.chefe(Hist.A[0].chefe, p, nv, ["cone"])
			e.mx = 1e30
			e.hp = 1e30
			e.dano = 0
			j.jog.poe(p + Vector2(2, 2))
			j.cb.total = 0.0
			await esp(15)
			lin += "  nv%d %.1f" % [nv, j.cb.total / 15.0 / G.vida_monstro(nv)]
		print(lin)

## arte do icone a partir da cena de titulo (janela 1024x1024)
func icone(_a) -> void:
	await esp(6)
	j.menus.raiz.visible = false
	j.set_process(false)
	var h: Vector3 = j.heroi.position
	var s: Vector3 = j.SOL_T
	j.palco.cam.fov = 40
	j.palco.cam.look_at_from_position(Vector3(h.x, h.y + 1.0, h.z) - s * 6.0 + s.cross(Vector3.UP) * .1, h + Vector3(0, 2.75, 0) + s.cross(Vector3.UP) * .45)
	await foto("icone")

## joga a campanha: ato inicial, quantos atos
func historia(a) -> void:
	await comeca(int(a[0]), 30)
	j.hud._entrada_off = true
	G.S.ato = int(a[1])
	G.S.livre = G.S.ato + 1
	bot = true
	var fim := G.S.ato + int(a[2]) as int
	var u := ""
	var pr := 0
	while G.S.ato < fim and G.S.ato < 12:
		god = true
		var k := "%d:%d:%s" % [G.S.ato, G.S.passo, j.passo_at().get("t", "-")]
		if k != u:
			print(k, " ", j.texto_obj(), " nv ", G.S.nv)
			u = k
			if G.S.nv < MD.NIV[G.S.ato][0]:
				sobe(MD.NIV[G.S.ato][0])
		var s: Dictionary = j.passo_at()
		if s.is_empty():
			await esp(1)
			continue
		if s.t == "caca":
			if G.S.prog == pr:
				await j.carrega_em(Terra.centros[G.S.ato] + Vector2.from_angle(randf() * TAU) * 300, G.S.ato)
			pr = G.S.prog
			await esp(8)
			continue
		if j.ev.size() > 0 or (j.chefe and j.chefe.vivo()):
			await esp(1)
			continue
		var o = j.objetivo()
		if o == null:
			await esp(.5)
			continue
		await j.carrega_em(o + Vector2(1, 1), G.S.ato)
		j._perto()
		if j.perto_pi.is_empty():
			print("SEM PONTO em ", o, " ", s)
			await esp(1)
			continue
		await j.interage()
		await esp(.5)
	await esp(9)
	print("ATO ", G.S.ato, " passo ", G.S.passo, " livre ", G.S.livre, " final ", G.S.final, " nv ", G.S.nv)
func fenda(a) -> void:
	await comeca(int(a[0]), 300)
	j.menus._funde(int(a[1]), 0)
	j.hud._entrada_off = true
	bot = true
	god = true
	await j.entra_fenda(int(a[2]))
	print("fenda ", MD.B[j.fen.b].n, " em ", j.jog.p)
	await esp(5)
	await foto("fe1")
	var z := 0
	while not j.fen.has("saida") and z < 200:
		await esp(1)
		z += 1
	print("fim fenda ", z, "s almas ", j.fen.k, "/", j.fen.q, " saida ", j.fen.get("saida"), " recorde ", G.S.fenda)
	if j.fen.has("saida"):
		bot = false
		j.jog.poe(j.fen.saida)
		await esp(.5)
		await j.interage()
		await esp(1)
		print("voltou ", j.jog.p, " fen ", j.fen)
	var antes := JSON.stringify([G.S.nv, G.S.ouro, G.S.inv.size(), G.S.eq.keys(), G.S.hb, G.st.hpmax, G.st.base])
	G.salva()
	G.S = {}
	print(antes)
	print("save ok ", G.carrega(G.vaga), " igual ", antes == JSON.stringify([G.S.nv, G.S.ouro, G.S.inv.size(), G.S.eq.keys(), G.S.hb, G.st.hpmax, G.st.base]))
	print(JSON.stringify([G.S.nv, G.S.ouro, G.S.inv.size(), G.S.eq.keys(), G.S.hb, G.st.hpmax, G.st.base]))
func salva(_a) -> void:
	await comeca(3, 777)
	j.menus._funde(8, 0)
	for i in 9:
		G.S.inv.append(Itens.gera(700, i % 6))
	G.calc()
	var antes := JSON.stringify([G.S.nv, G.S.ouro, G.S.inv.size(), G.S.eq.keys(), G.S.hb, G.st.hpmax, G.st.base])
	G.salva()
	G.S = {}
	print(antes)
	print("save ok ", G.carrega(G.vaga))
	print(JSON.stringify([G.S.nv, G.S.ouro, G.S.inv.size(), G.S.eq.keys(), G.S.hb, G.st.hpmax, G.st.base]))
func toque(a) -> void:
	await comeca(int(a[0]), 300)
	j.menus._funde(int(a[1]), 0)
	j.hud.toque = true
	await esp(6)
	G.S.livre = 12
	bot = true
	god = true
	j.hud._entrada_off = true
	await j.carrega_em(Terra.centros[int(a[2])] + Vector2(75, 50), int(a[2]))
	await esp(float(a[3]))
	await foto("tq%s" % a[2])
	await esp(3)
	await foto("tq%sb" % a[2])

func perf(a) -> void:
	await comeca(int(a[0]), 300)
	j.menus._funde(int(a[1]), 0)
	G.S.livre = 12
	j.hud._entrada_off = true
	bot = true
	god = true
	await j.carrega_em(Terra.centros[int(a[2])] + Vector2(75, 50), int(a[2]))
	var ph := 0.0
	var pr := 0.0
	var mx := 0.0
	var n := 0
	for i in 900:
		await get_tree().process_frame
		var x: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000
		ph += x
		mx = maxf(mx, x)
		pr += Performance.get_monitor(Performance.TIME_PROCESS) * 1000
		n += 1
	print("r", a[2], " fisica ms medio %.2f max %.2f processo %.2f ini %d ati %d" % [ph / n, mx, pr / n, j.cb.ini.size(), j.cb.ati.size()])
	for q in 3:
		G.op.qual = q
		j.aplica_op()
		RenderingServer.render_loop_enabled = true
		for i in 25:
			await get_tree().process_frame
		print("qual ", q, " desenhos ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " primitivas ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " tex MB ", int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6))
		RenderingServer.render_loop_enabled = false
	G.op.qual = 2
func prims(a) -> void:
	await comeca(2, 5)
	await j.carrega_em(Terra.centros[int(a[0])] + Vector2(75, 50), int(a[0]))
	var l := []
	for k in j.mundo.mms:
		var i: MultiMeshInstance3D = j.mundo.mms[k]
		var m: Mesh = i.multimesh.mesh
		var v := 0
		for s in m.get_surface_count():
			v += m.surface_get_array_index_len(s) / 3
		l.append([v * i.multimesh.instance_count, k, v, i.multimesh.instance_count])
	l.sort_custom(func(x, y): return x[0] > y[0])
	for x in l.slice(0, 14):
		print(x)

func perfil(a) -> void:
	await comeca(int(a[0]), 300)
	G.S.livre = 12
	j.hud._entrada_off = true
	bot = true
	god = true
	await j.carrega_em(Terra.centros[int(a[1])] + Vector2(75, 50), int(a[1]))
	await esp(3)
	for x in [["tudo", null], ["sem hud", j.hud], ["sem fisica cb", 1], ["sem fx", j.fx], ["sem palco", j.palco], ["sem combate _process", j.cb], ["sem jogo", j], ["sem mapa", j.hud.mapa], ["tudo", null]]:
		if x[1] is int:
			j.cb.set_physics_process(false)
		elif x[1]:
			if x[0] == "sem mapa":
				x[1].visible = false
			else:
				x[1].set_process(false)
		var s := Time.get_ticks_usec()
		for i in 240:
			await get_tree().process_frame
		s = Time.get_ticks_usec() - s
		if x[1] is int:
			j.cb.set_physics_process(true)
		elif x[1]:
			x[1].set_process(true)
		print(x[0], " %.2f ms/quadro, ativos %d" % [s / 240000.0, j.cb.ati.size()])

func dialogo(_a) -> void:
	await comeca(8, 14)
	await esp(5)
	para_pular = true
	j._perto()
	j.jog.poe(j.objetivo() + Vector2(1.2, .6))
	await esp(.3)
	j._perto()
	print(j.perto_pi)
	await foto("d1")
	j.interage()
	await esp(2.6)
	await foto("d2")
	j.menus.seguiu.emit(-1)
	j.menus.seguiu.emit(-1)
	para_pular = false
	await esp(1)
	j.menus.abre("viagem")
	await foto("d3")
	j.menus.fecha()
	j.menus.abre("contrato")
	await foto("d4")
func leve(a) -> void:
	G.op.qual = int(a[1])
	await comeca(4, 60)
	j.aplica_op()
	G.S.livre = 12
	j.hud._entrada_off = true
	j.hud.toque = true
	bot = true
	god = true
	await j.carrega_em(Terra.centros[int(a[0])] + Vector2(75, 50), int(a[0]))
	await esp(6)
	await foto("q%s" % a[1])
	G.op.qual = 2
	G.grava_op()

func _tq(i: int, p: Vector2, aperta: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = aperta
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await esp(.1)
func dedo(_a) -> void:
	await comeca(4, 30)
	para_pular = true
	await esp(1)
	var p0: Vector2 = j.jog.p
	await _tq(0, Vector2(150, 550), true)
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = Vector2(230, 550)
	Input.parse_input_event(d)
	await esp(1)
	print("andou ", (j.jog.p - p0).length() > 3, " ", j.jog.p - p0)
	for n in ["h0", "atq", "esq"]:
		var b: Array = j.hud.bot.filter(func(x): return x[0] == n)[0]
		var es: float = j.jog.esp
		j.cb.proj.clear()
		await _tq(1, b[1], true)
		await esp(.4)
		print(n, " esp ", es, "->", j.jog.esp, " projeteis ", j.cb.proj.size(), " esquiva ", j.jog.cd_esq)
		await _tq(1, b[1], false)
	await _tq(0, Vector2(230, 550), false)
	await esp(.5)
	print("parou ", j.jog.in_mov)
	var m: Array = j.hud.bot.filter(func(x): return x[0] == "menu")[0]
	await _tq(0, m[1], true)
	await _tq(0, m[1], false)
	await esp(.3)
	print("menu ", j.menus.aberto, " ", j.menus.tela)
	await _tq(0, Vector2(190, 38), true)
	await _tq(0, Vector2(190, 38), false)
	await esp(.3)
	print("aba ", j.menus.tela)
	await _tq(0, Vector2(1200, 38), true)
	await _tq(0, Vector2(1200, 38), false)
	await esp(.3)
	print("fechou ", not j.menus.aberto)

## bolsoes: a partir de pontos andaveis de cada reino, da para se afastar 60 m?
func bolsao(_a) -> void:
	await comeca(2, 5)
	bot = false
	j.mundo.raio = 3
	j.set_process(false)
	for r in 12:
		var preso_n := 0
		var tot := 0
		for k in 3:
			var c: Vector2 = Terra.centros[r] + Vector2.from_angle(k * 2.1 + r) * (90 + 330 * k)
			j.mundo.centro = Vector2i(99999, 0)
			j.mundo.atualiza(c, true)
			while j.mundo.ocupado():
				j.mundo.atualiza(c, true)
				await get_tree().process_frame
			for q in 12:
				var p := c + Vector2.from_angle(q * 2.4) * q * 2.2
				if j.mundo.duro(p):
					continue
				tot += 1
				var vis := {Vector2i(p): true}
				var fila := [Vector2i(p)]
				var ok := false
				while fila.size() > 0:
					var v: Vector2i = fila.pop_back()
					if Vector2(v).distance_to(p) > 60:
						ok = true
						break
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						if not vis.has(v + d) and not j.mundo.duro(Vector2(v + d)):
							vis[v + d] = true
							fila.append(v + d)
				if not ok:
					preso_n += 1
					print("  preso em ", p, " area ", vis.size())
		print("reino ", r, " presos ", preso_n, "/", tot)

## compara a imagem com e sem sombra e grava o mapa visto pelo sol. args: reino [qual]
func luz(a) -> void:
	await comeca(2, 30)
	var r := int(a[0])
	G.S.livre = 12
	await j.carrega_em(Terra.centros[r] + Vector2(float(a[2]) if a.size() > 2 else 8.0, float(a[3]) if a.size() > 3 else 8.0), r)
	if a.size() > 1:
		G.op.qual = int(a[1])
		j.aplica_op()
	await esp(5)
	await foto("luz%d_a" % r)
	j.palco.vs.get_texture().get_image().save_png(out + "luz%d_m.png" % r)
	if a.size() > 4:
		G.sem["sombra"] = 1
		await foto("luz%d_b" % r)
	print("cena ", j.palco.vj.size, " g_sx ", j.palco.cs.global_position, " foco ", j.palco.foco)

func tit(_a) -> void:
	await esp(4)
	await foto("ti_a")
	j.palco.vs.get_texture().get_image().save_png(out + "ti_m.png")
	print(j.palco.cs.global_transform, j.palco.foco, j.palco.cam.global_position)
	G.sem["sombra"] = 1
	await foto("ti_b")

## custo de desenho: tempo medio de um quadro renderizado por CPU (bom comparativo de peso por pixel)
func quadro(a) -> void:
	await comeca(2, 30)
	G.S.livre = 12
	G.op.qual = int(a[1])
	j.aplica_op()
	await j.carrega_em(Terra.centros[int(a[0])] + Vector2(8, 8), int(a[0]))
	await esp(2)
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	for i in 10:
		await RenderingServer.frame_post_draw
	print("QUADRO r%s q%s  %.0f ms  desenhos %d  triangulos %d  tex+buf MB %d" % [a[0], a[1], (Time.get_ticks_usec() - t0) / 10000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6)])
	if a.size() < 3:
		return
	var P = j.palco
	var off := func(x): return func(on): x.visible = on
	var up := func(v): return func(on): v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	var lista := {
		"reflexo": up.call(P.rv), "ar": up.call(P.va), "sombra": up.call(P.vs), "hud": off.call(j.hud), "clima": off.call(P.clima), "halos": off.call(j.mundo.halos),
		"brilho": func(on): P.env.glow_enabled = on, "filme": off.call(P.filme), "cena": up.call(P.vj),
		"fx": off.call(j.fx), "chao": func(on): for b in j.mundo.blocos.values(): b.no.visible = on,
		"props": func(on): for m in j.mundo.mms.values(): m.visible = on}
	for k in lista:
		lista[k].call(false)
		for i in 3:
			await RenderingServer.frame_post_draw
		t0 = Time.get_ticks_usec()
		for i in 5:
			await RenderingServer.frame_post_draw
		print("QUADRO  sem ", k, "  ", (Time.get_ticks_usec() - t0) / 5000, " ms  desenhos ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		lista[k].call(true)

## controle: simula botoes e analogicos com eventos reais
func _jb(b: int, ap: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = ap
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await esp(.1)
func controle(_a) -> void:
	await comeca(4, 30)
	para_pular = true
	await esp(1)
	await _jb(JOY_BUTTON_A, true)
	await _jb(JOY_BUTTON_A, false)
	print("esquiva ", j.jog.cd_esq > 0, " pad ", j.hud.pad)
	await esp(.5)
	await foto("pad1")
	await _jb(JOY_BUTTON_START, true)
	print("menu ", j.menus.aberto, " ", j.menus.tela)
	await _jb(JOY_BUTTON_RIGHT_SHOULDER, true)
	print("aba ", j.menus.tela)
	await _jb(JOY_BUTTON_LEFT_SHOULDER, true)
	print("aba ", j.menus.tela)
	j.pc.cur = Vector2(1200, 38)
	await _jb(JOY_BUTTON_A, true)
	await _jb(JOY_BUTTON_A, false)
	print("fechou com o cursor ", not j.menus.aberto)
	await _jb(JOY_BUTTON_BACK, true)
	print("opcoes ", j.menus.tela)
	j.hud.pad = false
	j.menus.re()
	await foto("pad2")
	await _jb(JOY_BUTTON_B, true)
	print("fechou com B ", not j.menus.aberto)
	var k := InputEventKey.new()
	k.keycode = KEY_F11
	k.pressed = true
	var antes := int(G.op.tela)
	Input.parse_input_event(k)
	Input.flush_buffered_events()
	await esp(.3)
	print("F11 ", antes, " -> ", G.op.tela, " modo ", DisplayServer.window_get_mode())
	G.op.qual = 3
	j.aplica_op()
	await foto("pad3")
	print("ultra ", j.palco.vj.size, " msaa ", j.palco.vj.msaa_3d)
