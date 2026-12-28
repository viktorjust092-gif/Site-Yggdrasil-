extends Node3D
## Direcao do jogo: mundo, campanha, eventos, fendas, contratos e fluxo de telas.
const SOL_T := Vector3(-.905, 0, -.425)
const FLUX := ["Um banco vazio. Você senta. Por um instante, nada dói.","As flores crescem viradas para o sol que não se move. Elas também esperam.","Você apoia a cabeça na pedra. Alguém, um dia, fez o mesmo aqui.","O vento conta o nome de todas as vilas que não existem mais."]
var heroi: MeshInstance3D
var mundo: Mundo
var palco: Palco
var fx: FX
var cb: Combate
var jog: Jogador
var hud
var pc
var menus
var estado := "titulo"
var t := 0.0
var visto := {}
var usados := {}
var terra := ""
var b_at := 0
var perto_pi := {}
var npcs := {}
var ev := {}
var fen := {}
var seq := 0
var seq_t := 0.0
var salva_t := 0.0
var chefe: Inim = null
var alvo_m = null
var ocup := false
var pais_t := 0.0
var bonus := {}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	get_tree().set_quit_on_go_back(false)
	Terra.inicia()
	mundo = Mundo.new()
	add_child(mundo)
	palco = Palco.new(mundo)
	palco.qual = int(G.op.qual)
	add_child(palco)
	fx = FX.new()
	fx.palco = palco
	fx.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(fx)
	cb = Combate.new()
	cb.process_mode = Node.PROCESS_MODE_PAUSABLE
	cb.j = self
	cb.mundo = mundo
	cb.fx = fx
	cb.palco = palco
	add_child(cb)
	jog = Jogador.new()
	jog.process_mode = Node.PROCESS_MODE_PAUSABLE
	jog.j = self
	jog.cb = cb
	cb.jog = jog
	jog.mundo = mundo
	jog.fx = fx
	jog.palco = palco
	add_child(jog)
	jog.visible = false
	var cl := CanvasLayer.new()
	cl.layer = 5
	add_child(cl)
	hud = load("res://src/hud.gd").new()
	hud.j = self
	hud.visible = false
	cl.add_child(hud)
	menus = load("res://src/menus.gd").new()
	menus.j = self
	cl.add_child(menus)
	mundo.bloco_novo.connect(_bloco)
	mundo.bloco_fora.connect(_bloco_fora)
	G.nivel.connect(_nivel)
	G.mudou.connect(func(): if jog.visible: jog.veste())
	pc = load("res://src/pc.gd").new()
	pc.j = self
	add_child(pc)
	aplica_op()
	titulo()
	if OS.get_cmdline_user_args().size() > 0 and ResourceLoader.exists("res://tools/bot.gd"):
		var b = load("res://tools/bot.gd").new()
		b.j = self
		add_child(b)
## so considera a etapa vencida depois de alguns segundos de imagem na tela
func _estavel(n: String) -> void:
	await get_tree().create_timer(4.0).timeout
	if G.etapa_at == n:
		G.etapa("")
func aplica_op() -> void:
	Engine.max_fps = int(G.op.fps)
	if OS.get_cmdline_user_args().is_empty():
		pc.aplica()
	palco.qualidade(int(G.op.qual))
	mundo.raio = 2 if estado == "titulo" or int(G.op.qual) > 1 else 1
	mundo.centro = Vector2i(99999, 0)
	fx.dens = [.45, .75, 1.0, 1.0][int(G.op.qual)]
	palco.dist_a = G.op.zoom
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST:
		if estado == "jogo":
			guarda()
		get_tree().quit()
	elif w == NOTIFICATION_APPLICATION_PAUSED:
		if estado == "jogo":
			guarda()
	elif w == NOTIFICATION_WM_GO_BACK_REQUEST:
		if menus:
			menus.volta()
func guarda() -> void:
	if fen.is_empty() and jog.vivo and estado == "jogo":
		G.S.pos = [jog.p.x, jog.p.y]
	G.salva()
# ---------------------------------------------------------------- telas
func titulo() -> void:
	estado = "titulo"
	hud.visible = false
	jog.visible = false
	cb.limpa()
	G.S = {}
	get_tree().paused = false
	palco.titulo = true
	mundo.raio = 2
	palco.cine_a = 0
	var b := 0
	var p := Terra.centros[b] + Vector2(int(OS.get_environment("TX")) if OS.has_environment("TX") else 46, int(OS.get_environment("TZ")) if OS.has_environment("TZ") else 20)
	if heroi == null:
		heroi = MeshInstance3D.new()
		add_child(heroi)
	var m := ShaderMaterial.new()
	m.shader = G.sh("criatura")
	m.set_shader_parameter("unico", true)
	heroi.mesh = Jogador.faz_malha({c1 = 2, c2 = -1, eq = {arma = {t = "foice", r = 4}, capa = {r = 0, sd = 0}, elmo = {sd = 1, r = 0}}}, m)
	heroi.material_override = m
	for c in heroi.get_children():
		c.free()
	Mundo.sombra_de(heroi)
	heroi.rotation.y = atan2(SOL_T.x, SOL_T.z)
	heroi.visible = true
	mundo.agua.visible = false
	palco.bioma(b, true)
	palco.foco = Vector3(p.x, 0, p.y)
	palco.preto = 1
	palco.preto_a = 0
	Som.musica("titulo")
	_estavel("mundo")
	menus.abre("titulo")
func carrega_em(p: Vector2, b: int) -> void:
	ocup = true
	G.etapa("reino (terreno)")
	palco.preto_a = 1
	while palco.preto < .98:
		await get_tree().process_frame
	cb.limpa()
	chefe = null
	ev = {}
	_tira_npcs()
	jog.p = p
	palco.titulo = false
	mundo.raio = 2 if int(G.op.qual) > 1 else 1
	heroi.visible = false
	mundo.agua.visible = true
	palco.cam.fov = 34
	palco.bioma(b, true)
	hud.carga = 0.0
	mundo.atualiza(p)
	var n := Time.get_ticks_msec()
	while mundo.ocupado() or mundo.blocos.size() < 9:
		mundo.atualiza(p)
		await get_tree().process_frame
		if Time.get_ticks_msec() - n > 25000:
			break
	if mundo.duro(p):
		for i in 520:
			var q := p + Vector2(cos(i * 2.4), sin(i * 2.4)) * i * .13
			if not mundo.duro(q):
				p = q
				break
	jog.poe(p)
	palco.foco = jog.position
	hud.carga = -1.0
	palco.preto_a = 0
	G.etapa("reino (imagem)")
	_estavel("reino (imagem)")
	ocup = false
	terra = ""
func comeca(nova: bool) -> void:
	estado = "jogo"
	menus.fecha()
	visto.clear()
	usados.clear()
	fen = {}
	jog.cds.clear()
	jog.buffs.clear()
	jog.orbs = {}
	G.extra = {}
	G.calc()
	jog.ass = ""
	jog.veste()
	if nova:
		await menus.narra(Hist.INTRO)
	var p := Vector2(G.S.pos[0], G.S.pos[1])
	if nova or p == Vector2.ZERO:
		p = Terra.centros[0] + Vector2(1, 5)
	await carrega_em(p, Terra.cel_em(p).b)
	jog.revive()
	jog.visible = true
	hud.visible = true
	if nova:
		abertura(0)
		G.salva()
func abertura(a: int) -> void:
	hud.titulo(Hist.A[a].ab[0], Hist.A[a].ab[1], 5.0)
	Som.toca("sino")
func morreu() -> void:
	G.S.mortes += 1
	Som.musica("sombra")
	var perda := int(G.S.ouro * .08)
	G.S.ouro -= perda
	await get_tree().create_timer(2.0).timeout
	if estado != "jogo":
		return
	menus.abre("morte", perda)
func renasce() -> void:
	menus.fecha()
	var b := mini(G.S.livre - 1, Terra.reino(jog.p) if jog.p.x < Terra.FENDA else int(fen.get("b", 0)))
	fen = {}
	ev = {}
	await carrega_em(Terra.centros[b] + Vector2(1, 5), b)
	jog.revive()
	G.salva()
func viaja(b: int) -> void:
	menus.fecha()
	fen = {}
	await carrega_em(Terra.centros[b] + Vector2(-3, 7), b)
	if not b in G.S.vistos:
		G.S.vistos.append(b)
	hud.titulo(MD.B[b].n, "Níveis %d a %d" % [MD.NIV[b][0], MD.NIV[b][1]])
	guarda()
# ---------------------------------------------------------------- povoamento
func _bloco_fora(b: Dictionary) -> void:
	for q in b.get("pi", []):
		if npcs.has(q):
			npcs[q].queue_free()
			npcs.erase(q)
func _tira_npcs() -> void:
	for n in npcs.values():
		n.queue_free()
	npcs.clear()
func nv_em(p: Vector2, b: int) -> int:
	return maxi(1, G.S.nv) if fen.size() > 0 else maxi(1, G.nivel_reino(b))
func _bloco(b: Dictionary) -> void:
	if estado != "jogo":
		return
	for q in b.get("pi", []):
		if q.t == "npc":
			_npc(q, b.lugar.b)
	var c := Vector2(b.k.x * 32 + 16, b.k.y * 32 + 16)
	if visto.has(b.k) and t - visto[b.k] < 200.0 or b.livre < 260:
		return
	var re := Terra.reino(c) if fen.is_empty() else int(fen.b)
	if fen.is_empty():
		for z in Terra.centros:
			if z.distance_to(c) < 52:
				return
	visto[b.k] = t
	var nv := nv_em(c, re)
	var L: Dictionary = b.get("lugar", {})
	var bi: int = b.c.b
	if L.size() > 0:
		if L.t in ["busca","defesa","chefe","santuario","jardim","memoria","juramento","poco","mercador","fenda","obeliscos","raizv"]:
			if L.t in ["busca","santuario","fenda"]:
				cb.bando(bi, L.p + Vector2(0, 9), 5, nv, 1 if randf() < .3 else 0)
			return
		match L.t:
			"campo", "ruina":
				cb.bando(bi, L.p, 8, nv, 1 + int(randf() < .3))
				cb.bando(bi, L.p + Vector2(6, 4), 5, nv)
				return
			"nemesis":
				var e := cb.bando(bi, L.p, 1, nv + 2, 3)
				cb.bando(bi, L.p + Vector2(4, 3), 6, nv)
				return
			"cemiterio", "laminas", "caravana", "tita":
				cb.bando(bi, L.p + Vector2(3, 3), 9, nv, int(randf() < .5))
				return
	var n := 2 if fen.size() > 0 or fposmod(b.ini * 97.0, 1.0) < .45 else 1
	for i in n:
		if b.ini < .38 + .34 * b.c.dens or fen.size() > 0:
			for z in 12:
				var p := c + Vector2(randf_range(-13, 13), randf_range(-13, 13))
				if not mundo.duro(p) and p.distance_to(jog.p) > 17:
					cb.bando(bi, p, randi_range(4, 8) + int(G.S.nv > 100) * 2, nv, (0 if randf() > .22 else 1 if randf() < .75 else 2 if randf() < .85 else 3))
					break
func _npc(q: Dictionary, b: int) -> void:
	var a: Dictionary = Hist.A[b]
	var m := MeshInstance3D.new()
	var mt := ShaderMaterial.new()
	mt.shader = G.sh("criatura")
	mt.set_shader_parameter("unico", true)
	mt.set_shader_parameter("dados", Vector4(b * 2.0, 0, 0, 0))
	var c: Color = a.npc[2]
	var h := Malha.new()
	Modelos.humano(h, {c1 = c * .55, c2 = c * .8, traje = ["manto","couro","placa","manto"][b % 4], elmo = ["nu","chapeu","elmo","capuz","mascara"][b % 5], arma = "sino" if b % 3 == 0 else "", capa = c * .5, g = Color(1,.8,.4), q = 1})
	m.mesh = h.fim(mt)
	m.position = Vector3(q.p.x, mundo.altura(q.p), q.p.y)
	m.rotation.y = .7
	add_child(m)
	Mundo.sombra_de(m, Vector4(b * 2.0, 0, 0, 0))
	npcs[q] = m
	q.x = "Falar com " + a.npc[0]
# ---------------------------------------------------------------- laco
func bioma_atual() -> int:
	return b_at
func xp_mult() -> float:
	return (1.0 + minf(.5, seq * .01)) * (1.0 + fen.get("n", 0) * .06) * (1.3 if bonus.get("xp", 0.0) > t else 1.0)
func jogando() -> bool:
	return estado == "jogo" and not menus.aberto and not ocup and jog.vivo
func _process(dt: float) -> void:
	t += dt
	var lp := jog.position + Vector3(.9, 3, .9)
	palco.lampada = Vector4(lp.x, lp.y, lp.z, 1.5 if jog.visible else 0.0)
	if estado == "titulo":
		var f := palco.foco
		mundo.atualiza(Vector2(f.x, f.z))
		palco.cam.fov = 46
		# a camera fica baixa, atras do Enlutado, olhando para o sol que nao se poe
		var a := sin(t * .07) * .10
		var h := mundo.altura(Vector2(f.x, f.z))
		heroi.position = Vector3(f.x, h, f.z)
		heroi.material_override.set_shader_parameter("dados", Vector4(t * .8, 0, 0, 0))
		palco.cam.look_at_from_position(Vector3(f.x, h + 1.25 + sin(t * .11) * .12, f.z) + SOL_T.rotated(Vector3.UP, a) * -5.6 , Vector3(f.x, h + 2.05, f.z) + SOL_T.cross(Vector3.UP) * -1.5)
		return
	get_tree().paused = menus.aberto and menus.pausa or ocup
	if ocup:
		return
	mundo.atualiza(jog.p)
	var ah := Vector2(sin(jog.ang), cos(jog.ang)) * jog.mv * .9
	palco.foco = palco.foco.lerp(jog.position + Vector3(ah.x, -jog.position.y * .3, ah.y), 1 - exp(-dt * 7))
	if get_tree().paused:
		return
	G.S.tempo += dt
	_ritmo(dt)
	salva_t += dt
	if salva_t > 45:
		salva_t = 0
		guarda()
	seq_t -= dt
	if seq_t <= 0:
		seq = 0
	pais_t -= dt
	if pais_t <= 0:
		pais_t = .4
		_lugar()
	_perto()
	_evento(dt)
	_musica()
## primeiro ajusta a resolucao; so troca de qualidade se nem no minimo o aparelho acompanha
func _ritmo(dt: float) -> void:
	if palco.ritmo(dt) or int(G.op.qual) == 0 or Engine.get_frames_per_second() > 26:
		return
	G.op.qual = int(G.op.qual) - 1
	G.grava_op()
	aplica_op()
	hud.aviso("Qualidade ajustada para %s. Mude em Opções." % ["Leve", "Média", "Alta"][int(G.op.qual)], 5.0)
func _musica() -> void:
	if not jog.vivo:
		return
	if chefe and chefe.vivo():
		Som.musica("chefe")
	elif jog.calma < 5 and cb.ati.filter(func(e): return e.acor).size() > 3:
		Som.musica("luta")
	elif jog.calma > 7:
		Som.musica("sombra" if fen.size() > 0 or b_at in [3, 6, 8, 10, 11] else "mundo")
func _lugar() -> void:
	var c := Terra.cel_em(jog.p)
	b_at = c.b
	palco.bioma(c.b)
	palco.chuva = 1.0 if MD.B[c.b].umi > .75 else 0.0
	if fen.size() > 0:
		return
	# o Veu: reinos ainda selados pela campanha
	var re := Terra.reino(jog.p)
	if re >= G.S.livre:
		var m := 1e18
		var ce := Vector2.ZERO
		for i in G.S.livre:
			var d := Terra.centros[i].distance_squared_to(jog.p)
			if d < m:
				m = d
				ce = Terra.centros[i]
		jog.dash = [(ce - jog.p).normalized() * 30, .4]
		fx.explode(jog.p, 4, Color(.6,.5,1))
		hud.aviso("O Véu sela este reino. Avance na história para abri-lo.")
		return
	var n := Terra.nome(c)
	if n != terra:
		terra = n
		hud.lugar(n, MD.B[c.re].n)
	if not re in G.S.vistos:
		G.S.vistos.append(re)
func _perto() -> void:
	perto_pi = {}
	var m := 3.0
	for q in lista_pi():
		var d: float = q.p.distance_to(jog.p)
		if d < m and pode(q):
			m = d
			perto_pi = q
	alvo_m = objetivo()
func lista_pi() -> Array:
	var o := []
	var k := Vector2i(int(floor(jog.p.x / 32)), int(floor(jog.p.y / 32)))
	for z in range(-1, 2):
		for x in range(-1, 2):
			var b = mundo.blocos.get(k + Vector2i(x, z))
			if b:
				o.append_array(b.get("pi", []))
	if fen.has("saida"):
		o.append({t = "saida", p = fen.saida, x = "Sair da Fenda", i = 0})
	return o
func ch(q: Dictionary) -> String:
	return "%s:%d:%d:%d" % [q.t, int(q.p.x), int(q.p.y), q.i]
func fixo(q: Dictionary) -> Dictionary:
	return Terra.lugar(Terra.lote(q.p))
func passo_at() -> Dictionary:
	return Hist.A[G.S.ato].passos[G.S.passo] if G.S.ato < 12 and G.S.passo < Hist.A[G.S.ato].passos.size() else {}
func pode(q: Dictionary) -> bool:
	if ev.size() > 0 and q.t in ["defesa","juramento","chefe","obelisco","fenda"]:
		return false
	if q.t in ["busca","defesa","chefe"]:
		var L := fixo(q)
		if L.b != G.S.ato or passo_at().get("t", "") != q.t:
			return q.t == "chefe" and L.b < G.S.ato and (chefe == null or not chefe.vivo())
		return not G.S.feitos.has("%d:%d:%d" % [G.S.ato, G.S.passo, L.i]) and not (q.t == "chefe" and chefe != null and chefe.vivo())
	if q.t == "memoria":
		return not G.S.feitos.has(ch(q))
	return not usados.has(ch(q)) or q.t in ["ferreiro","loja","fusao","viagem","contrato","npc","jardim","saida","sorte"]
# ---------------------------------------------------------------- campanha
func objetivo() -> Variant:
	if fen.size() > 0:
		return fen.get("saida")
	var s := passo_at()
	if s.is_empty():
		return null
	var c := Terra.centros[G.S.ato]
	match s.t:
		"fala":
			return c + Vector2(2.6, 1.6)
		"caca":
			return null if Terra.reino(jog.p) == G.S.ato else c
		"busca":
			var m := 1e18
			var o = null
			for L in Terra.fixos.values():
				if L.b == G.S.ato and L.t == "busca" and not G.S.feitos.has("%d:%d:%d" % [G.S.ato, G.S.passo, L.i]):
					var d: float = L.p.distance_to(jog.p)
					if d < m:
						m = d
						o = L.p
			return o
		_:
			for L in Terra.fixos.values():
				if L.b == G.S.ato and L.t == s.t:
					return L.p
	return null
func texto_obj() -> String:
	var s := passo_at()
	if fen.size() > 0:
		return "Fenda %d: %d de %d almas" % [fen.n, mini(fen.k, fen.q), fen.q] if not fen.has("chefe") else ("Derrote o Eco da Fenda" if not fen.has("saida") else "A Fenda se aquietou. Pegue o que é seu.")
	if s.is_empty() and G.S.ato < 12:
		return "O Guardião descansa."
	if s.is_empty():
		return "A história acabou. A cinza, não. Fendas e contratos esperam."
	if s.t == "caca":
		return "%s (%d/%d)" % [s.o, G.S.prog, s.q]
	if s.t == "busca":
		return "%s (%d/3)" % [s.o, G.S.prog]
	return s.o
func avanca() -> void:
	G.S.passo += 1
	G.S.prog = 0
	G.ganha_xp(G.xp_nivel(G.S.nv) * .6)
	Som.toca("nivel", -4)
	if G.S.passo >= Hist.A[G.S.ato].passos.size():
		await _fim_ato()
	else:
		hud.aviso(passo_at().o, 4.0)
	guarda()
func _fim_ato() -> void:
	var a: int = G.S.ato
	ocup = false
	await get_tree().create_timer(2.5).timeout
	await menus.narra(Hist.A[a].fim)
	G.S.ato += 1
	G.S.passo = 0
	G.S.livre = maxi(G.S.livre, mini(12, G.S.ato + 1))
	if G.S.ato >= 12:
		var r = await menus.escolha("A semente", "Ela pulsa na sua mão. O mundo inteiro prende a respiração.", ["Plantar a semente", "Deixar o mundo descansar"])
		G.S.final = "A" if r == 0 else "B"
		await menus.narra(Hist.FINAL_A if r == 0 else Hist.FINAL_B)
		await menus.narra(["Cinzas de Yggdrasil\n\nObrigado por ficar até o fim.", "Mas ainda há Fendas abertas, e nomes por colher.\nO nível 10.000 espera quem não sabe parar."])
		G.S.livre = 12
	else:
		hud.titulo("O Véu se rasga", MD.B[G.S.ato].n + " está aberto. Use o Portal das Raízes.", 5.0)
	guarda()
func abateu(e: Inim) -> void:
	seq += 1
	seq_t = 4.0
	if e.elite >= 2 and not e.chefe:
		hud.aviso(e.nome + " caiu.", 2.5)
	var s := passo_at()
	if fen.is_empty() and s.get("t", "") == "caca" and Terra.reino(e.p) == G.S.ato:
		G.S.prog += 1
		if G.S.prog >= s.q:
			avanca()
	var k: Dictionary = G.S.contrato
	if k.size() > 0 and not k.get("ok", false):
		if k.t == "abates" or k.t == "elites" and e.elite > 0 or k.t == "chefes" and (e.chefe or e.elite == 3):
			k.n += 1
			if k.n >= k.q:
				k.ok = true
				hud.aviso("Contrato cumprido! Volte a um quadro de contratos.", 4.0)
				Som.toca("nivel", -3)
	if fen.size() > 0:
		if e.chefe:
			_fim_fenda(e)
		else:
			fen.k += 1 + e.elite * 3
			if fen.k >= fen.q and not fen.has("chefe"):
				_chefe_fenda()
	elif e.chefe:
		chefe = null
		var L := Terra.lugar(Terra.lote(e.p))
		if e.grupo == "chefe" and passo_at().get("t", "") == "chefe" and e.has_meta("ato") and e.get_meta("ato") == G.S.ato:
			hud.fala_chefe(e.nome, e.falas[2])
			G.ganha_xp(G.xp_nivel(G.S.nv) * 1.5)
			avanca()
func _nivel(n: int) -> void:
	hud.titulo("Nível " + Combate.fmt(n), "+5 atributos  ·  +1 habilidade" + ("  ·  +1 constelação" if n % 5 == 0 and n <= 700 else ""), 2.2)
	jog.hp = G.st.hpmax
	jog.esp = G.st.espmax
	Som.toca("nivel")
	fx.anel(jog.p, 6, Color(1,.85,.45), 2.5, .8)
	fx.luz(jog.position + Vector3.UP * 2, Color(1,.85,.45), 10, 1.0, 12)
	fx.estouro(jog.position, Color(1,.85,.45), 40, 7, .16, 1.1, 4, -2)
	if n == 10 and G.S.c2 < 0:
		hud.aviso("O Altar da Fusão, no acampamento, já pode unir outra classe à sua.", 6.0)
func pega(it: Dictionary) -> bool:
	if int(G.op.filtro) > it.r:
		G.S.ouro += int(Itens.preco(it) * .35)
		return true
	if G.S.inv.size() >= G.BOLSA:
		hud.aviso("Bolsa cheia")
		return false
	G.S.inv.append(it)
	hud.item(it)
	Som.toca("item" if it.r < 3 else "sagrado", -7)
	return true
# ---------------------------------------------------------------- interacoes
func interage() -> void:
	if perto_pi.is_empty() or not jogando():
		return
	var q := perto_pi
	Som.toca("ui", -4)
	match q.t:
		"ferreiro","loja","fusao","viagem","contrato":
			menus.abre(q.t)
		"npc":
			_conversa(q)
		"saida":
			var b: int = fen.b0
			var v: Vector2 = fen.volta
			fen = {}
			await carrega_em(v, b)
			guarda()
		"busca":
			var L := fixo(q)
			G.S.feitos["%d:%d:%d" % [G.S.ato, G.S.passo, L.i]] = 1
			var s := passo_at()
			await menus.fala("", "", [s.f[mini(G.S.prog, s.f.size() - 1)]] if s.has("f") else ["Você guarda o que encontrou."])
			G.S.prog += 1
			if G.S.prog >= 3:
				avanca()
		"defesa":
			ev = {t = "defesa", p = q.p, n = 0, q = passo_at().q, e = 1.5}
			hud.titulo("Segure o fogo", "%d ondas" % ev.q)
		"chefe":
			_chama(q)
		"santuario":
			usados[ch(q)] = 1
			var L: Array = [["Fúria da Raiz", {"dano":.4}], ["Casca da Raiz", {"armad":.6,"res":.2}], ["Vento da Raiz", {"vel":.25,"vatq":.25}], ["Memória da Raiz", {"xp":.5}], ["Olho da Raiz", {"crit":.15,"critd":.5}]]
			var x: Array = L.pick_random()
			jog.buffs["santuario"] = [90.0, x[1], 1.0]
			hud.titulo(x[0], "Bênção por 90 segundos")
			Som.toca("sagrado")
			fx.explode(jog.p, 5, Color(1,.85,.4))
		"seiva":
			usados[ch(q)] = 1
			jog.cura(G.st.hpmax)
			jog.esp = G.st.espmax
			G.S.po = mini(30, G.S.po + 3)
			G.ganha_xp(G.xp_nivel(G.S.nv) * .15)
			hud.aviso("A seiva é amarga e quente. Vida restaurada, +3 poções.")
			Som.toca("cura")
		"obelisco":
			usados[ch(q)] = 1
			var L := fixo(q)
			var k := "ob:%s" % str(L.p)
			usados[k] = usados.get(k, 0) + 1
			for e in cb.bando(b_at, q.p + Vector2(4, 4), 5, nv_em(q.p, Terra.reino(q.p)), int(randf() < .4)):
				e.acor = true
			fx.explode(q.p, 3, Color(.6,.5,1))
			Som.toca("arcano")
			if usados[k] >= 4:
				hud.titulo("Os quatro cantam", "O altar se abre")
				premio(L.p, 3, 2)
			else:
				hud.aviso("Obelisco desperto (%d/4)" % usados[k])
		"memoria":
			G.S.feitos[ch(q)] = 1
			var i := int(Terra.hs(int(q.p.x), int(q.p.y), 31) * Hist.MEMORIAS.size())
			if not i in G.S.mem:
				G.S.mem.append(i)
			G.ganha_xp(G.xp_nivel(G.S.nv) * .35)
			await menus.fala("", "Memória", [Hist.MEMORIAS[i]])
		"juramento":
			usados[ch(q)] = 1
			ev = {t = "juramento", p = q.p, n = 0, q = 3, e = 1.0}
			hud.titulo("Juramento aceito", "Três elites. Nenhuma misericórdia.")
		"sorte":
			var pr := 20 + int(pow(G.S.nv, 1.15) * 4)
			if G.S.ouro < pr:
				hud.aviso("O poço pede %s de ouro" % Combate.fmt(pr))
				return
			G.S.ouro -= pr
			Som.toca("ouro")
			if randf() < .5:
				premio(q.p, 1, 1 if randf() < .7 else 3)
			else:
				hud.aviso(["A moeda cai. Nenhum som.", "Plim. Alguém embaixo diz obrigado.", "O pedido era o mesmo de todos."].pick_random())
		"jardim":
			jog.cura(G.st.hpmax)
			guarda()
			await menus.fala("", "", [FLUX.pick_random()])
		"fenda":
			menus.abre("fenda")
func premio(p: Vector2, n: int, r: int) -> void:
	Som.toca("lendario")
	fx.explode(p, 5, Color(1,.8,.35), 1.5)
	for i in n:
		cb.solta_item(Itens.gera(G.S.nv, mini(5, r + int(randf() < .3) + int(randf() < .06))), p)
func _conversa(q: Dictionary) -> void:
	var b: int = fixo(q).b
	var a: Dictionary = Hist.A[b]
	var s := passo_at()
	if b == G.S.ato and s.get("t", "") == "fala":
		await menus.fala(a.npc[0], a.npc[1], s.f, a.npc[2])
		avanca()
	else:
		await menus.fala(a.npc[0], a.npc[1], [a.get("fala", ["Vá com cuidado. E volte, se der.", "A fogueira ainda está acesa. É tudo o que eu sei prometer.", "Você dorme? Eu também não."].pick_random())] if not a.get("fala") is Array else [a.fala.pick_random()], a.npc[2])
const PAT := [["cone","onda","carga","chuva"],["leque","espiral","teleporta","chuva"],["cone","invoca","carga","cruz","onda"],["chuva","leque","invoca","onda"],["carga","leque","teleporta","cruz"],["cruz","espiral","invoca","chuva"],["onda","salto","chuva","cruz"],["teleporta","espiral","carga","leque"],["salto","invoca","onda","chuva"],["espiral","cruz","teleporta","leque"],["salto","carga","onda","chuva","cruz"],["cone","espiral","teleporta","chuva","cruz","onda","carga"]]
func _chama(q: Dictionary) -> void:
	var L := fixo(q)
	var d: Array = Hist.A[L.b].chefe
	ocup = false
	for e in cb.ini:
		if e.p.distance_to(L.p) < 30:
			e.hp = 0
			e.morto = .5
	palco.cine_a = 1
	hud.cine = true
	chefe = cb.chefe(d, L.p + Vector2(-5, -5), G.nivel_reino(L.b), PAT[L.b], d[5])
	chefe.set_meta("ato", L.b)
	chefe.cd = 3.4
	jog.inv = 3.4
	palco.tremor = 1
	Som.toca("rugido")
	fx.explode(chefe.p, 7, Classes.EL[d[3]].c, 2)
	hud.titulo(d[0], d[1], 3.2)
	Som.musica("chefe")
	await get_tree().create_timer(3.0).timeout
	palco.cine_a = 0
	hud.cine = false
	hud.fala_chefe(d[0], d[5][0])
func _evento(dt: float) -> void:
	if chefe and chefe.vivo() and jog.p.distance_to(chefe.casa) > 70 and fen.is_empty():
		cb.ini.erase(chefe)
		chefe = null
		hud.aviso("O Guardião volta ao seu posto.")
	if ev.is_empty():
		return
	if jog.p.distance_to(ev.p) > 48:
		ev = {}
		hud.aviso("Você se afastou. O fogo se apagou.")
		return
	ev.e -= dt
	var viv := 0
	for e in cb.ini:
		if e.grupo == "ev" and e.vivo():
			viv += 1
	# depois de 40 s a onda seguinte vem mesmo que alguem tenha ficado preso no cenario
	if ev.e > 0 or viv > (2 if ev.t == "defesa" else 0) and ev.e > -40.0:
		return
	if ev.n >= ev.q:
		if viv > 0 and ev.e > -40.0:
			return
		var x := ev
		ev = {}
		if x.t == "defesa":
			premio(x.p, 3, 2)
			avanca()
		else:
			hud.titulo("Juramento cumprido", "")
			premio(x.p, 3, 3)
			G.ganha_xp(G.xp_nivel(G.S.nv) * .4)
		return
	ev.n += 1
	ev.e = 3.0
	var re := Terra.reino(ev.p)
	hud.aviso("Onda %d de %d" % [ev.n, ev.q])
	Som.toca("sino", -6)
	for k in (3 if ev.t == "defesa" else 1):
		var a := randf() * TAU
		var p: Vector2 = ev.p + Vector2(sin(a), cos(a)) * 15
		for e in cb.bando(b_at, p, 5 + ev.n / 2 if ev.t == "defesa" else 3, nv_em(p, re), (int(k == 0 and ev.n % 2 == 0)) if ev.t == "defesa" else ev.n, "ev"):
			e.acor = true
			fx.estouro(e.pos3(mundo, 1), Color(.6,.3,1), 8, 3)
# ---------------------------------------------------------------- fendas
func entra_fenda(n: int) -> void:
	menus.fecha()
	var volta := jog.p
	var b0 := Terra.reino(jog.p)
	Terra.fenda_b = randi() % 12
	Terra.fenda_s = randi() % 9999
	visto.clear()
	mundo.limpa()
	fen = {n = n, k = 0, q = 70 + mini(80, n * 2), b = Terra.fenda_b, volta = volta, b0 = b0}
	await carrega_em(Vector2(Terra.FENDA + 4000.0, 0), Terra.fenda_b)
	hud.titulo("Fenda %d" % n, "Eco de " + MD.B[Terra.fenda_b].n)
	Som.toca("vazio")
func _chefe_fenda() -> void:
	fen.chefe = 1
	var i := randi() % 12
	var d: Array = Hist.A[i].chefe
	var p := jog.p
	for z in 40:
		p = jog.p + Vector2(randfn(0,1), randfn(0,1)).normalized() * 11
		if not mundo.duro(p):
			break
	chefe = cb.chefe(d, p, G.S.nv, PAT[i], [])
	chefe.nome = "Eco de " + d[0].get_slice(",", 0)
	chefe.mx *= .6 * (1.0 + fen.n * .10)
	chefe.hp = chefe.mx
	chefe.cd = 2.5
	Som.toca("rugido")
	fx.explode(p, 7, Classes.EL[d[3]].c, 2)
	hud.titulo(chefe.nome, "Guardião da Fenda %d" % fen.n, 3)
func _fim_fenda(e: Inim) -> void:
	chefe = null
	fen.saida = e.p + Vector2(0, 2)
	G.S.fenda = maxi(G.S.fenda, fen.n + 1)
	premio(e.p, 2 + mini(4, fen.n / 10), 3)
	G.ganha_xp(G.xp_nivel(G.S.nv) * .8)
	hud.titulo("Fenda silenciada", "Fenda %d liberada" % (fen.n + 1))
	fx.marca(1, fen.saida, 2.2, 9999, Color(.6,.5,1), 1.5)
	G.S.contrato = G.S.contrato
	if G.S.contrato.get("t", "") == "fendas" and not G.S.contrato.get("ok", false):
		G.S.contrato.n += 1
		if G.S.contrato.n >= G.S.contrato.q:
			G.S.contrato.ok = true
	guarda()
