extends Control
## Todos os menus: titulo, modos, lojas, melhorias, mapa, sintonia, escolhas.
const BR := Color(.86, .64, .34)
const CY := Color(.42, .92, .92)
var main
var world
var hud
var stack: Control
var cover := false        # tela cheia sem jogo atras
var esc_ok := true
var on_close := Callable()
var th := Theme.new()
var tab := ""

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	th.default_font = load("res://assets/font/barlow6.woff2"); th.default_font_size = 22
	var mk := func(bg: Color, bd: Color, w := 2) -> StyleBoxFlat:
		var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = bd; s.set_border_width_all(w); s.corner_radius_top_left = 12; s.corner_radius_bottom_right = 12; s.content_margin_left = 18; s.content_margin_right = 18; s.content_margin_top = 11; s.content_margin_bottom = 11; return s
	th.set_stylebox("normal", "Button", mk.call(Color(.07, .13, .15, .95), BR.darkened(.45))); th.set_stylebox("hover", "Button", mk.call(Color(.12, .22, .24), CY)); th.set_stylebox("focus", "Button", mk.call(Color(0, 0, 0, 0), CY)); th.set_stylebox("pressed", "Button", mk.call(Color(.5, .33, .14), BR)); th.set_stylebox("disabled", "Button", mk.call(Color(.06, .08, .09, .8), Color(.2, .22, .22)))
	th.set_color("font_color", "Button", Color(.98, .93, .82)); th.set_color("font_disabled_color", "Button", Color(.5, .52, .5)); th.set_stylebox("panel", "PanelContainer", mk.call(Color(.04, .08, .1, .94), BR.darkened(.3)))
	theme = th
func is_open() -> bool: return is_instance_valid(stack)
func _shell(title: String, full := false, closable := true) -> VBoxContainer:
	_kill(); get_tree().paused = true; esc_ok = closable; cover = full
	if hud: hud.release_all()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	stack = Control.new(); stack.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(stack)
	var bg := ColorRect.new(); bg.color = Color(.02, .05, .065, 1 if full else .86); bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT); stack.add_child(bg)
	var mg := MarginContainer.new(); mg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for s in ["left", "right"]: mg.add_theme_constant_override("margin_" + s, 60)
	for s in ["top", "bottom"]: mg.add_theme_constant_override("margin_" + s, 26)
	stack.add_child(mg); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); mg.add_child(v)
	var h := HBoxContainer.new(); v.add_child(h); h.add_child(lab(title, 42, Color(1, .86, .6), true)); var sp := Control.new(); sp.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(sp)
	if not G.s.is_empty() and not full: h.add_child(lab("%d engrenagens    %d Éter" % [G.s.money, G.s.ether], 23, CY))
	if closable: var b := btn("Fechar", close); h.add_child(b); b.grab_focus.call_deferred()
	return v
func _scroll(v: Control) -> VBoxContainer:
	var s := ScrollContainer.new(); s.size_flags_vertical = SIZE_EXPAND_FILL; s.size_flags_horizontal = SIZE_EXPAND_FILL; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.scroll_deadzone = 12; v.add_child(s); var c := VBoxContainer.new(); c.size_flags_horizontal = SIZE_EXPAND_FILL; c.add_theme_constant_override("separation", 9); s.add_child(c); return c
func _grid(v: Control, n := 2) -> GridContainer: var g := GridContainer.new(); g.columns = n; g.size_flags_horizontal = SIZE_EXPAND_FILL; g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 10); v.add_child(g); return g
func lab(t: String, sz := 22, c := Color(.94, .92, .86), title := false) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", c); if title: l.add_theme_font_override("font", load("res://assets/font/smythe.woff2"))
	return l
func para(t: String, sz := 21, c := Color(.82, .86, .84)) -> Label: var l := lab(t, sz, c); l.add_theme_font_override("font", load("res://assets/font/barlow.woff2")); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = SIZE_EXPAND_FILL; return l
func btn(t: String, f: Callable, dis := false) -> Button: var b := Button.new(); b.text = t; b.disabled = dis; b.custom_minimum_size.y = 50; b.mouse_filter = MOUSE_FILTER_PASS; b.pressed.connect(func(): Snd.play("ui"); f.call()); return b
## cartao: nome, descricao e botao de acao
func card(g: Control, n: String, d: String, act: String, f: Callable, dis := false) -> Button:
	var p := PanelContainer.new(); p.size_flags_horizontal = SIZE_EXPAND_FILL; p.mouse_filter = MOUSE_FILTER_PASS; g.add_child(p); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); p.add_child(h); var v := VBoxContainer.new(); v.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(v); v.add_child(lab(n, 23, Color(1, .88, .66))); v.add_child(para(d, 18))
	if act == "": return null
	var b := btn(act, f, dis); b.custom_minimum_size.x = 120; b.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(b); return b
func _kill() -> void: if is_instance_valid(stack): stack.queue_free(); stack = null
func close() -> void:
	_kill(); cover = false; var f := on_close; on_close = Callable()
	if f.is_valid(): f.call(); return
	get_tree().paused = false; G.save_game()
	if not G.touch and world != null and is_instance_valid(world): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _unhandled_input(e: InputEvent) -> void:
	for a in ["pausa", "arsenal", "mapa"]:
		if e.is_action_pressed(a): get_viewport().set_input_as_handled(); key(a); return
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_GO_BACK_REQUEST: key("pausa")
	elif w == NOTIFICATION_APPLICATION_PAUSED and world != null and is_instance_valid(world): G.save_game(); if not is_open(): pause()
func key(a: String) -> void:
	if is_open():
		if esc_ok and not cover: close()
		return
	if world == null or not is_instance_valid(world) or not is_instance_valid(world.player) or not world.player.alive: return
	match a:
		"pausa": pause()
		"arsenal": arsenal()
		"mapa": map()

## repinta o menu depois da acao
func _re(f: Callable, again: Callable) -> Callable: return func(): f.call(); again.call()
func _up_power(id: String, c: int) -> void:
	G.s.ether -= c; Snd.play("done")
	if G.s.p.has(id): G.s.p[id] += 1
	else: G.give_power(id)
func _tog_valve(id: String, on: bool) -> void:
	if on: G.s.eq.erase(id)
	else: G.s.eq.append(id)
	G.s.hp = minf(G.s.hp, G.max_hp())
func _ctr_end(q: Dictionary) -> void:
	G.s.contracts.erase(q)
	if not q.ok: return
	G.money(q.pay); G.ether(q.eth); G.s.cdone += 1; Snd.play("vend")
	if G.s.cdone % 5 == 0: world.reward_valve()
func _boon(m: Dictionary, f: Callable) -> void:
	for k in m: G.boon[k] = float(G.boon.get(k, 0)) + m[k]
	G.s.hp = minf(G.max_hp(), G.s.hp + 35); close(); f.call()
func _next(i: Array, L: Array, p: Label, done: Callable) -> void:
	i[0] += 1
	if i[0] >= L.size(): done.call(); return
	p.text = L[i[0]]; p.modulate.a = 0; create_tween().tween_property(p, "modulate:a", 1.0, .6)
func _hacked(ok: bool, f: Callable) -> void:
	close()
	if ok: Snd.play("vend", -4); G.toast.emit("Sintonizado")
	else: Snd.play("shock"); world.player.damage(18, "choque", null)
	f.call(ok)

## ---- fora do jogo
func title() -> void:
	var v := _shell("", true, false); v.get_child(0).queue_free(); stack.get_child(0).queue_free(); var art := preload("res://src/title_art.gd").new(); art.set_anchors_and_offsets_preset(PRESET_FULL_RECT); stack.add_child(art); stack.move_child(art, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(lab("SHOCKWAVE", 118, Color(1, .88, .64), true)); v.add_child(lab("A luz ainda está acesa", 27, CY)); var g := Control.new(); g.custom_minimum_size.y = 14; v.add_child(g)
	var add := func(t: String, f: Callable) -> void: var b := btn(t, f); b.custom_minimum_size = Vector2(330, 56); b.size_flags_horizontal = SIZE_SHRINK_BEGIN; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; v.add_child(b)
	if G.has_save(): add.call("Continuar", main.cont)
	add.call("Nova campanha", new_game); add.call("Modos extras", modes); add.call("Opções", func(): options(title)); if not OS.has_feature("mobile"): add.call("Sair", func(): get_tree().quit())
	Snd.music("menu")
func new_game() -> void:
	var v := _shell("Nova campanha", true, false); if G.has_save(): v.add_child(para("Isto substitui a campanha salva.", 22, Color(1, .5, .4)))
	var g := _grid(v)
	for i in DB.DIFF.size(): card(g, DB.DIFF[i].n, DB.DIFF[i].d, "Começar", func(): main.new_campaign(i))
	v.add_child(btn("Voltar", title))
func modes() -> void:
	var v := _shell("Modos extras", true, false); var g := _grid(v); var r := G.rec
	card(g, "Turno Extra", "Ondas sem fim, com lojas entre os turnos. Recorde: turno %d" % r.get("sobrevivencia", 0), "Jogar", func(): main.start_mode("sobrevivencia"))
	card(g, "Galeria dos Regentes", "Os doze chefes em sequência. Recorde: %d derrotados" % r.get("chefes", 0), "Jogar", func(): main.start_mode("chefes"))
	card(g, "A Descida", "Níveis aleatórios e uma bênção a cada nível; uma vida só. Recorde: nível %d" % r.get("descida", 0), "Jogar", func(): main.start_mode("descida"))
	card(g, "Corrida da Linha", "Corra de farol em farol antes que o tempo acabe. Recorde: %d faróis" % r.get("corrida", 0), "Jogar", func(): main.start_mode("corrida"))
	v.add_child(para("Os modos extras têm equipamento próprio e não alteram a campanha.")); v.add_child(btn("Voltar", title))
func options(back: Callable) -> void:
	var v := _shell("Opções", back == Callable(title), false); var c := _scroll(v)
	for q in [["sens", "Sensibilidade", .3, 3.0], ["sfx", "Efeitos sonoros", 0.0, 1.0], ["mus", "Música", 0.0, 1.0], ["fov", "Campo de visão", 60.0, 100.0], ["scale", "Resolução 3D", .4, 1.0]]:
		var h := HBoxContainer.new(); var l := lab(q[1]); l.custom_minimum_size.x = 290; h.add_child(l); var s := HSlider.new(); s.min_value = q[2]; s.max_value = q[3]; s.step = .05 if q[0] != "fov" else 1.0; s.value = G.opt[q[0]]; s.custom_minimum_size = Vector2(420, 46); s.value_changed.connect(func(x): G.opt[q[0]] = x; G.apply_opt(); if q[0] == "mus": Snd.refresh()); h.add_child(s); c.add_child(h)
	for q in [["mirror", "Reflexos reais no chão"], ["shaft", "Feixes de luz e poeira"], ["glow", "Brilho neon"], ["grade", "Cor de cinema"], ["auto", "Reduzir gráficos sozinho se o celular ficar lento"], ["assist", "Ajuda de mira no toque"], ["invert", "Inverter eixo vertical"], ["left", "Controles para canhotos"], ["voz", "Ler falas do rádio em voz alta (voz do aparelho)"]]:
		var k := CheckButton.new(); k.text = q[1]; k.button_pressed = G.opt[q[0]]; k.custom_minimum_size.y = 50; k.toggled.connect(func(x): G.opt[q[0]] = x); c.add_child(k)
	v.add_child(btn("Salvar e voltar", _save_opt.bind(back)))
func _save_opt(back: Callable) -> void:
	G.save_opt(); Look.tuned.clear()
	if is_instance_valid(world) and world.look: world.look._apply()
	back.call()
func pages(L: Array, done: Callable, head := "") -> void:
	var i := [0]; var v := _shell(head, true, false); v.alignment = BoxContainer.ALIGNMENT_CENTER; var p := para(L[0], 34, Color(.95, .93, .86)); p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; p.size_flags_vertical = SIZE_EXPAND_FILL; p.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; v.add_child(p); var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h)
	h.add_child(btn("Pular", done)); h.add_child(btn("Continuar", _next.bind(i, L, p, done)))
func loading(t: String) -> Array:
	var v := _shell("", true, false); v.alignment = BoxContainer.ALIGNMENT_CENTER; var a := lab(t, 60, Color(1, .86, .6), true); a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(a); var l := lab("", 22, CY); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l); var b := ProgressBar.new(); b.max_value = 1; b.show_percentage = false; b.custom_minimum_size = Vector2(500, 12); b.size_flags_horizontal = SIZE_SHRINK_CENTER; v.add_child(b)
	var tips := ["Água conduz: um Arco na poça atordoa todos dentro dela.", "Congelado quebra. Use o Gancho.", "Segure o botão da Centelha (nível 2) para deixar uma armadilha.", "Sineiros só lutam se você começar.", "O Vórtice levanta até quem tem escudo.", "A Mão de Cobre devolve granadas.", "Contratos na Estação Zero pagam bem e nunca acabam.", "Matar vários do mesmo tipo revela a fraqueza dele."]
	var tl := para(tips[randi() % tips.size()], 21); tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(tl); return [b, l]

## ---- durante o jogo
func pause() -> void:
	var v := _shell("Pausa"); v.add_child(para("%s    Volta %d    %s    Tempo %s    Ecos libertos %d" % [world.def.n, G.s.volta, G.df().n, G.fmt_time(G.s.time), G.s.free])); var g := _grid(v)
	for q in [["Continuar", close], ["Arsenal", arsenal], ["Mapa e missões", map], ["Diários e estudos", journal], ["Válvulas", func(): valves(false)], ["Opções", func(): options(pause)]]: var b := btn(q[0], q[1]); b.size_flags_horizontal = SIZE_EXPAND_FILL; g.add_child(b)
	if G.mode == "campanha" and (G.s.hub): var b := btn("Voltar à Estação Zero", func(): main.go("hub")); b.size_flags_horizontal = SIZE_EXPAND_FILL; g.add_child(b)
	var q := btn("Salvar e sair ao título" if G.mode == "campanha" else "Abandonar partida", main.quit_title); q.size_flags_horizontal = SIZE_EXPAND_FILL; g.add_child(q)
func arsenal() -> void:
	var v := _shell("Arsenal"); var h := HBoxContainer.new(); h.size_flags_vertical = SIZE_EXPAND_FILL; h.add_theme_constant_override("separation", 20); v.add_child(h); var a := _scroll(h); var b := _scroll(h); a.add_child(lab("Armas", 27, BR, true)); b.add_child(lab("Centelhas", 27, BR, true)); var p: Player = world.player
	for id in DB.WORDER:
		if not G.s.w.has(id): continue
		var W: Dictionary = DB.WEAPONS[id]; var t: String = W.n; if id != "gancho": var q: Dictionary = G.s.w[id]; t += "   %d + %d" % [q.mag, G.s.ammo[id][q.sel]]
		a.add_child(btn(("▶ " if id == G.s.cw else "") + t, func(): p.equip(id); close()))
		if id == G.s.cw and id != "gancho":
			var r := HBoxContainer.new(); a.add_child(r)
			for i in 3: var k := btn("%s %d" % [W.ammo[i], G.s.ammo[id][i]], func(): G.s.ammo[id][G.s.w[id].sel] += G.s.w[id].mag; G.s.w[id].mag = 0; G.s.w[id].sel = i; p.reload(); close(), G.s.ammo[id][i] <= 0 or G.s.w[id].sel == i); k.add_theme_font_size_override("font_size", 17); r.add_child(k)
	for id in DB.PORDER:
		if G.s.p.has(id): b.add_child(btn(("▶ " if id == G.s.cp else "") + "%s   nível %d   custo %d" % [DB.POWERS[id].n, G.s.p[id], int(p.pcost(id))], func(): G.s.cp = id; G.changed.emit(); close())); b.add_child(para(DB.POWERS[id].d, 17))
func shop() -> void:
	var v := _shell("Mascate Automático"); v.add_child(para("«Quem compra de Mascate volta. Quem não compra, também volta, mas mais pobre.»", 19, BR)); var g := _grid(_scroll(v))
	for id in DB.ITEMS: var I: Dictionary = DB.ITEMS[id]; var c := G.price(I.price); card(g, "%s  (%d/%d)" % [I.n, G.s.item[id], I.max], I.d, str(c), _re(func(): if G.give_item(id) and not G.pay(c): G.s.item[id] -= 1, shop), G.s.item[id] >= I.max or G.s.money < c)
	for id in DB.WORDER:
		if id == "gancho" or not G.s.w.has(id): continue
		var W: Dictionary = DB.WEAPONS[id]
		for k in 3: var c := G.price(int((14 + W.dmg * W.pel * .12 + W.mag * .3) * (1.0 if k == 0 else 1.7))); var n := maxi(1, int(W.mag * (1.5 if k == 0 else .8))); var mx := int(W.max * (1.0 if k == 0 else .5)); card(g, "%s: %s" % [W.n, W.ammo[k]], "+%d    você tem %d/%d" % [n, G.s.ammo[id][k], mx], str(c), _re(func(): if G.pay(c): G.give_ammo(id, k, n), shop), G.s.money < c or G.s.ammo[id][k] >= mx)
func loom() -> void:
	var v := _shell("Tear de Éter"); var g := _grid(_scroll(v))
	card(g, "Fibra Vital  %d/8" % G.s.hpup, "+20 de vida máxima", str(60 + G.s.hpup * 25), func(): var c: int = 60 + G.s.hpup * 25; G.s.ether -= c; G.s.hpup += 1; G.s.hp += 20; Snd.play("heal"); loom(), G.s.hpup >= 8 or G.s.ether < 60 + G.s.hpup * 25)
	card(g, "Fibra de Carga  %d/8" % G.s.chup, "+20 de Carga máxima", str(50 + G.s.chup * 25), func(): var c: int = 50 + G.s.chup * 25; G.s.ether -= c; G.s.chup += 1; Snd.play("heal"); loom(), G.s.chup >= 8 or G.s.ether < 50 + G.s.chup * 25)
	for id in DB.PORDER:
		var X: Dictionary = DB.POWERS[id]; var lv: int = G.s.p.get(id, 0); var c: int = X.price if lv == 0 else (110 if lv == 1 else 220)
		card(g, X.n + ("   nível %d" % lv if lv else "   (nova)"), X.d + ("" if lv == 0 else ("  Próximo: +dano, alcance e armadilha." if lv == 1 and X.trap != "" else ("  Próximo: +dano e duração." if lv < 3 else "  No máximo."))), str(c) if lv < 3 else "Máx.", _re(_up_power.bind(id, c), loom), lv >= 3 or G.s.ether < c)
func bench() -> void:
	var v := _shell("Bancada de Armas"); var g := _grid(_scroll(v))
	for id in DB.WORDER:
		if not G.s.w.has(id): 
			var W: Dictionary = DB.WEAPONS[id]; var c := G.price(W.price); card(g, W.n, W.d, str(c), _re(func(): if G.pay(c): G.give_weapon(id); world.player.equip(id), bench), G.s.money < c); continue
		for u in DB.WUP:
			if id == "gancho" and u == "pente": continue
			var lv: int = G.s.w[id].up.get(u, 0); var c := G.price(90 + lv * 110); card(g, "%s: %s  %d/3" % [DB.WEAPONS[id].n, DB.WUP[u][0], lv], DB.WUP[u][1], str(c) if lv < 3 else "Máx.", _re(func(): if G.pay(c): G.s.w[id].up[u] = lv + 1; Snd.play("metal"), bench), lv >= 3 or G.s.money < c)
func valves(sell: bool) -> void:
	var v := _shell("Válvulas  %d/%d" % [G.s.eq.size(), G.s.slots]); var g := _grid(_scroll(v))
	for id in G.s.valves: var on: bool = G.s.eq.has(id); card(g, DB.VALVES[id].n, DB.VALVES[id].d, "Retirar" if on else "Usar", _re(_tog_valve.bind(id, on), valves.bind(sell)), not on and G.s.eq.size() >= G.s.slots)
	if G.s.valves.is_empty() and not sell: v.add_child(para("Nenhuma Válvula ainda. Elas ficam em cofres, missões secundárias e no mostruário."))
	if sell:
		for id in DB.VALVES: if not G.s.valves.has(id): var c := G.price(DB.VALVES[id].price); card(g, DB.VALVES[id].n, DB.VALVES[id].d, str(c), _re(func(): if G.pay(c): G.s.valves.append(id), valves.bind(true)), G.s.money < c)
func travel() -> void:
	if G.mode != "campanha": return
	var v := _shell("Bonde da Linha"); var c := _scroll(v); if G.s.hub: card(c, "Estação Zero", "Refúgio, lojas, contratos e conversa", "Embarcar" if world.id != "hub" else "Aqui", func(): main.go("hub"), world.id == "hub")
	var act := 0
	for d in Story.D:
		if d.act != act: act = d.act; c.add_child(lab(["", "Primeiro anel: Cobre", "Segundo anel: Néon", "Terceiro anel: Tempestade"][act], 29, BR, true))
		var op: bool = G.s.open.has(d.id); var ds: Dictionary = G.s.dist.get(d.id, {}); var inf: String = d.sub if op else "Conclua o setor anterior"
		if not ds.is_empty(): inf += "    %s    secundárias %d/%d" % ["Concluído" if ds.done else "Missão %d/%d" % [ds.obj + 1, d.main.size()], range(d.side.size()).filter(func(i): return ds.side.get(i, 0) >= d.side[i][2]).size(), d.side.size()]
		var nc: int = G.s.contracts.filter(func(q): return q.d == d.id and not q.ok).size(); if nc: inf += "    contratos: %d" % nc
		card(c, d.n if op else "• • •", inf, "Aqui" if world.id == d.id else "Embarcar", func(): main.go(d.id), not op or world.id == d.id)
func board() -> void:
	var v := _shell("Quadro de Contratos"); var c := _scroll(v); c.add_child(para("Contratos cumpridos: %d. A cada cinco, a dificuldade e o pagamento sobem." % G.s.cdone)); var L: Array = G.s.contracts
	for q in L.duplicate(): card(c, q.n, q.txt + "    %d/%d" % [q.have, q.need], "Receber %d" % q.pay if q.ok else "Largar", _re(_ctr_end.bind(q), board))
	c.add_child(lab("Disponíveis", 27, BR, true)); var rng := RandomNumberGenerator.new(); var tier := int(G.s.cdone / 5)
	for i in 4:
		rng.seed = G.s.cdone * 977 + i * 31 + G.s.volta * 7 + int(G.s.day / 6); var T: Array = Story.CONTRACTS[rng.randi_range(0, 5)]; var d: Dictionary = G.ddef(G.s.open[rng.randi_range(0, G.s.open.size() - 1)]); var n: int = {"matar":10 + tier * 2, "pegar":5, "sintonizar":4, "segurar":60 + tier * 5, "elite":3 + tier, "sineiro":1}[T[1]]; var pay := int((110 + 14 * G.dindex(d.id)) * (1 + tier * .15))
		var k := {n = T[0], t = T[1], d = d.id, need = n, have = 0, ok = false, txt = T[2].format({n = n, d = d.n}), pay = pay, eth = 25 + tier * 4, seed = rng.randi()}; if L.any(func(q): return q.seed == k.seed): continue
		card(c, T[0], k.txt + "    paga %d engrenagens e %d Éter" % [pay, k.eth], "Aceitar", func(): L.append(k); board(), L.size() >= 3)
func journal() -> void:
	var v := _shell("Diários e estudos"); var c := _scroll(v); c.add_child(lab("Estudos de campo", 28, BR, true))
	for id in DB.ENEMIES: if G.s.scan.has(id): var e: Dictionary = DB.ENEMIES[id]; var M: Dictionary = DB.MULT[e.body]; var best := M.keys(); best.sort_custom(func(a, b): return M[a] > M[b]); card(c, "%s   abates %d" % [e.n, G.s.scan[id]], e.lore + ("  Fraqueza: %s." % best[0] if G.s.scan[id] >= 8 else ""), "", Callable())
	c.add_child(lab("Diários  %d/%d" % [G.s.logs.size(), Story.D.size() * 4], 28, BR, true))
	for d in Story.D: for i in 4: if G.s.logs.has("%s%d" % [d.id, i]): card(c, "%s — %s" % [d.logs[i][0], d.n], d.logs[i][1], "", Callable())
func map() -> void:
	var v := _shell(world.def.n); var h := HBoxContainer.new(); h.size_flags_vertical = SIZE_EXPAND_FILL; h.add_theme_constant_override("separation", 20); v.add_child(h); var m := MapView.new(); m.w = world; m.custom_minimum_size = Vector2(620, 0); m.size_flags_vertical = SIZE_EXPAND_FILL; h.add_child(m); var c := _scroll(h); c.add_child(lab("Objetivo", 27, BR, true)); c.add_child(para(world.mis.text())); if not world.mis.side.is_empty(): c.add_child(lab("Secundárias", 27, BR, true))
	for q in world.mis.side: c.add_child(para("%s  %s  %d/%d" % ["✓" if q.done else "•", q.n + ": " + q.txt, q.have, q.need]))
class MapView extends Control:
	var w
	func _draw() -> void:
		var g: Gen = w.dist.g; var a := Vector2(999, 999); var b := Vector2.ZERO
		for r in g.rooms: a = a.min(Vector2(r.r.position)); b = b.max(Vector2(r.r.end))
		var k := minf(size.x / (b.x - a.x), size.y / (b.y - a.y)); draw_rect(Rect2(Vector2.ZERO, size), Color(.02, .06, .08)); var seen: Array = G.dist(w.id).seen if G.mode == "campanha" and w.id != "hub" else range(g.rooms.size())
		for q in g.cors: if seen.has(q.a) or seen.has(q.b): draw_rect(Rect2((Vector2(q.r.position) - a) * k, Vector2(q.r.size) * k), Color(.2, .34, .36) if q.lock == 0 else Color(.7, .35, .2))
		for i in g.rooms.size():
			var r: Dictionary = g.rooms[i]; var R := Rect2((Vector2(r.r.position) - a) * k, Vector2(r.r.size) * k)
			if seen.has(i): draw_rect(R, Color(.14, .27, .3) if r.zone % 2 == 0 else Color(.2, .25, .24)); draw_rect(R, BR, false, 2)
			elif g.rooms[i].links.any(func(x): return seen.has(x)): draw_rect(R, Color(.3, .4, .42, .35), false, 1)
		for u in w.get_tree().get_nodes_in_group("use"):
			var i := g.room_at(u.global_position); if not seen.has(i): continue
			var c = {"loja": Color(1, .4, .3), "tear": Color(.8, .55, 1), "bancada": BR, "medico": Color(1, .6, .6), "resson": CY, "bonde": Color(.4, 1, .6)}.get(u.kind); if c != null: var p := (Vector2(u.global_position.x, u.global_position.z) / 3 - a) * k; draw_circle(p, 6, c); draw_string(ThemeDB.fallback_font, p + Vector2(8, 5), {"loja":"Loja", "tear":"Tear", "bancada":"Oficina", "medico":"Reparo", "resson":"Ressonador", "bonde":"Bonde"}[u.kind], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, c)
		var t = w.mis.marker(); if t != null: draw_circle((Vector2(t.x, t.z) / 3 - a) * k, 8, Color(1, .85, .3))
		var pl: Player = w.player; var p := (Vector2(pl.global_position.x, pl.global_position.z) / 3 - a) * k; var f := Vector2(-sin(pl.yaw), -cos(pl.yaw)); draw_colored_polygon(PackedVector2Array([p + f * 13, p + f.orthogonal() * 7 - f * 6, p - f.orthogonal() * 7 - f * 6]), Color.WHITE)

func choice(t: String, o: Array, f: Callable) -> void:
	if G.bot: f.call(randi() % o.size()); return
	var v := _shell("", false, false); v.alignment = BoxContainer.ALIGNMENT_CENTER; var p := para(t, 34, Color(1, .92, .78)); p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(p)
	for i in o.size(): var b := btn(o[i], func(): close(); f.call(i)); b.custom_minimum_size = Vector2(560, 66); b.size_flags_horizontal = SIZE_SHRINK_CENTER; v.add_child(b)
func boons(f: Callable) -> void:
	var v := _shell("Escolha uma bênção", false, false); var L := DB.BOONS.duplicate(); L.shuffle()
	for i in 3: card(v, L[i][0], L[i][1], "Aceitar", _boon.bind(L[i][2], f))
func result(win: bool) -> void:
	var v := _shell("Vitória" if win else "Fim da partida", false, false); var m := {"sobrevivencia":"Turno alcançado: %d" % world.wave, "chefes":"Regentes derrotados: %d" % world.boss_n, "descida":"Nível alcançado: %d" % world.floor_n, "corrida":"Faróis: %d" % world.beacons}
	v.add_child(lab(m[G.mode], 34, CY)); v.add_child(lab("Recorde: %d" % G.rec.get(G.mode, 0), 27)); v.add_child(btn("Jogar de novo", func(): main.start_mode(G.mode))); v.add_child(btn("Título", main.quit_title))

## ---- Sintonia: casar a onda (frequencia x amplitude) antes do tempo
func hack(f: Callable, hard := false) -> void:
	if G.bot: f.call(true); return
	var v := _shell("Sintonia", false, false); v.add_child(para("Arraste para casar a sua onda com a onda da cidade e mantenha até travar.  Horizontal: frequência.  Vertical: amplitude.")); var h := Hack.new(); h.size_flags_vertical = SIZE_EXPAND_FILL; h.size_flags_horizontal = SIZE_EXPAND_FILL; h.hard = 1.0 + .3 * int(hard) + G.dindex(world.id if G.mode == "campanha" and not world.safe else "cais") * .05; h.f = _hacked.bind(f)
	v.add_child(h); var r := HBoxContainer.new(); v.add_child(r); r.add_child(btn("Autossintonizador (%d)" % G.s.item.gazua, func(): G.s.item.gazua -= 1; h.end(true), G.s.item.gazua <= 0)); r.add_child(btn("Desistir", func(): close()))
class Hack extends Control:
	var f: Callable
	var hard := 1.0
	var tg := Vector2.ZERO
	var me := Vector2(.5, .5)
	var lock := 0.0
	var t := 16.0
	var over := false
	var drift := Vector2.ZERO
	func _ready() -> void: tg = Vector2(randf_range(.12, .9), randf_range(.2, .9)); drift = Vector2.from_angle(randf() * TAU) * .025 * hard; t = 17.0 - hard; mouse_filter = MOUSE_FILTER_STOP
	func end(ok: bool) -> void: if not over: over = true; f.call(ok)
	func _gui_input(e: InputEvent) -> void: if e is InputEventMouseMotion and e.button_mask or e is InputEventMouseButton and e.pressed: me = (e.position / size).clamp(Vector2.ZERO, Vector2.ONE); me.y = 1 - me.y
	func _process(dt: float) -> void:
		if over: return
		var k := Input.get_vector("esq", "dir", "tras", "frente") + Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), -Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)); if k.length() > .2: me = (me + k * dt * .4).clamp(Vector2.ZERO, Vector2.ONE)
		tg += drift * dt; if tg.x < .08 or tg.x > .94: drift.x *= -1
		if tg.y < .15 or tg.y > .94: drift.y *= -1
		var tol := .085 * (1 + G.attr("hack")) / sqrt(hard); lock = lock + dt / 1.3 if me.distance_to(tg) < tol else maxf(0, lock - dt * .7); t -= dt; queue_redraw()
		if lock >= 1: end(true)
		elif t <= 0: end(false)
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(.02, .08, .09)); var c := size.y / 2
		for i in 13: draw_line(Vector2(size.x * i / 12, 0), Vector2(size.x * i / 12, size.y), Color(.2, .4, .4, .25), 1)
		for q in [[tg, Color(1, .75, .35, .9), 7.0], [me, Color(.4, 1, .95).lerp(Color.WHITE, lock), 4.0]]:
			var P := PackedVector2Array(); for i in 121: P.append(Vector2(size.x * i / 120, c + sin(i / 120.0 * TAU * (1.5 + q[0].x * 6) + t * 2) * q[0].y * c * .85))
			draw_polyline(P, q[1], q[2], true)
		draw_rect(Rect2(0, size.y - 12, size.x * lock, 12), Color(.4, 1, .6)); draw_rect(Rect2(0, 0, size.x * t / 16, 7), Color(.95, .4, .3)); draw_circle(Vector2(me.x, 1 - me.y) * size, 13, Color(.4, 1, .95, .7)); draw_rect(Rect2(Vector2.ZERO, size), BR, false, 3)
