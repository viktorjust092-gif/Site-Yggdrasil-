extends Control
## Todas as telas: titulo, criacao, bolsa, habilidades, constelacao, mapa, diario, servicos e dialogos.
const OURO := Color(.80,.64,.36)
const OSSO := Color(.93,.88,.78)
const CINZA := Color(.64,.61,.57)
const ABAS := [["personagem","Personagem"],["bolsa","Bolsa"],["habilidades","Habilidades"],["arvore","Constelação"],["mapa","Mapa"],["diario","Diário"],["opcoes","Opções"]]
signal seguiu(i: int)
var j
var aberto := false
var pausa := true
var tela := ""
var arg = null
var ft: Font = load("res://assets/font/titulo.woff2")
var fx: Font = load("res://assets/font/texto.woff2")
var fn: Font = load("res://assets/font/negrito.woff2")
var raiz: Control
var sel: Dictionary = {}
var sel_c := 0
var sel_h := ""
var av := ""
var vp: SubViewport
var bon: MeshInstance3D
var cen: Node3D
var mat: ShaderMaterial
var t := 0.0
var mapa_tx: ImageTexture
var nome_n := ""
var arv_z := 34.0
var arv_o := Vector2.ZERO
var arv_s := 0
var estoque := []
var est_t := -9999.0
var modal := false
var fila := []
var sair_ok := false
var filtro_b := 0
var f_n := 0
var rolagem := 0
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = _tema()
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.size = Vector2i(440, 600)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	vp.positional_shadow_atlas_size = 0
	vp.msaa_3d = Viewport.MSAA_DISABLED if OS.has_feature("mobile") else Viewport.MSAA_2X
	cen = Node3D.new()
	vp.add_child(cen)
	var c := Camera3D.new()
	c.fov = 30
	cen.add_child(c)
	c.look_at_from_position(Vector3(0, 1.45, 4.7), Vector3(0, 1.02, 0))
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0,0,0,0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.42,.44,.58)
	e.ambient_light_energy = .8
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.3
	c.environment = e
	mat = ShaderMaterial.new()
	mat.shader = G.sh("criatura")
	mat.set_shader_parameter("unico", true)
	mat.set_shader_parameter("estudio", true)
	bon = MeshInstance3D.new()
	cen.add_child(bon)
func _process(dt: float) -> void:
	t += dt
	if aberto and vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
		bon.rotation.y = sin(t * .5) * .55 + .1
		mat.set_shader_parameter("dados", Vector4(t * .9, 0, 5.0 + fposmod(t, 6.0) if fposmod(t, 6.0) < .95 else 0.0, 0))
# ---------------------------------------------------------------- tema e pecas
func _sb(bg: Color, bd: Color, w := 1, m := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = bd
	s.set_border_width_all(w)
	s.set_corner_radius_all(3)
	s.set_content_margin_all(m)
	return s
func _tema() -> Theme:
	var h := Theme.new()
	h.default_font = fx
	h.default_font_size = 18
	h.set_color("font_color", "Label", OSSO)
	for x in [["normal", Color(.10,.085,.10,.92), Color(OURO,.45)], ["hover", Color(.18,.14,.12,.95), Color(OURO,.9)], ["pressed", Color(.30,.22,.12,1), OURO], ["disabled", Color(.06,.055,.065,.8), Color(.3,.28,.27,.4)], ["focus", Color(0,0,0,0), Color(OURO,.0)]]:
		h.set_stylebox(x[0], "Button", _sb(x[1], x[2], 1, 10))
	h.set_font("font", "Button", fn)
	h.set_color("font_color", "Button", OSSO)
	h.set_color("font_hover_color", "Button", Color(1,.95,.82))
	h.set_color("font_disabled_color", "Button", Color(.45,.43,.42))
	h.set_stylebox("panel", "PanelContainer", _sb(Color(.045,.038,.055,.90), Color(OURO,.32), 1, 16))
	h.set_stylebox("normal", "LineEdit", _sb(Color(.05,.045,.06,.95), Color(OURO,.6), 1, 12))
	h.set_stylebox("focus", "LineEdit", _sb(Color(0,0,0,0), OURO, 1, 12))
	h.set_color("font_color", "LineEdit", OSSO)
	h.set_stylebox("scroll", "VScrollBar", _sb(Color(.08,.07,.09,.6), Color(0,0,0,0), 0, 4))
	h.set_stylebox("grabber", "VScrollBar", _sb(Color(OURO,.45), Color(0,0,0,0), 0, 4))
	h.set_stylebox("grabber_highlight", "VScrollBar", _sb(Color(OURO,.7), Color(0,0,0,0), 0, 4))
	h.set_stylebox("grabber_pressed", "VScrollBar", _sb(OURO, Color(0,0,0,0), 0, 4))
	return h
func lb(s: String, g := 18, c := OSSO, f: Font = null, quebra := false) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", g)
	l.add_theme_color_override("font_color", c)
	l.add_theme_font_override("font", f if f else fx)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	if quebra:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = SIZE_EXPAND_FILL
	return l
func bt(s: String, f: Callable, w := 0, on := true, marca := false) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(w, 46)
	b.disabled = not on
	b.focus_mode = FOCUS_NONE
	b.pressed.connect(func(): Som.toca("ui", -8); f.call())
	if marca:
		b.add_theme_stylebox_override("normal", _sb(Color(.32,.23,.11,.95), OURO, 1, 10))
	return b
func cx(v := true, sep := 10) -> BoxContainer:
	var c: BoxContainer = VBoxContainer.new() if v else HBoxContainer.new()
	c.add_theme_constant_override("separation", sep)
	return c
func pn(p: Node, w := 0, exp := true) -> VBoxContainer:
	var q := PanelContainer.new()
	q.custom_minimum_size.x = w
	if exp:
		q.size_flags_horizontal = SIZE_EXPAND_FILL
	q.size_flags_vertical = SIZE_EXPAND_FILL
	p.add_child(q)
	var v := cx()
	q.add_child(v)
	return v
func rol(p: Node) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = SIZE_EXPAND_FILL
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(s)
	var v := cx(true, 8)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	s.add_child(v)
	s.name = "Rol"
	return v
func des(w: Vector2, f: Callable, clique = null) -> Control:
	var c := Control.new()
	c.custom_minimum_size = w
	c.draw.connect(func(): f.call(c))
	if clique != null:
		var ini := [Vector2.ZERO]
		c.mouse_filter = MOUSE_FILTER_PASS
		c.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed:
					ini[0] = e.global_position
				elif e.global_position.distance_to(ini[0]) < 16:
					Som.toca("ui", -8)
					clique.call()
		)
	else:
		c.mouse_filter = MOUSE_FILTER_IGNORE
	return c
func boneco(p: Node, S: Dictionary, w := Vector2(330, 450)) -> void:
	bon.mesh = Jogador.faz_malha(S, mat)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var r := TextureRect.new()
	r.texture = vp.get_texture()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = w
	r.size_flags_vertical = SIZE_EXPAND_FILL
	r.size_flags_horizontal = SIZE_EXPAND_FILL
	r.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(r)
# ---------------------------------------------------------------- abrir e fechar
func abre(n: String, a = null) -> void:
	if modal:
		return
	if n != tela:
		rolagem = 0
		av = ""
		sair_ok = false
		if n == "bolsa":
			sel = {}
	tela = n
	arg = a
	aberto = true
	pausa = n != "titulo" and n != "novo" and n != "saves"
	_monta()
func fecha() -> void:
	aberto = false
	tela = ""
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if raiz:
		raiz.queue_free()
		raiz = null
	mouse_filter = MOUSE_FILTER_IGNORE
	if j.estado == "jogo" and not G.S.is_empty():
		j.guarda()
func volta() -> void:
	if modal:
		seguiu.emit(-1)
		return
	if j.estado == "titulo":
		if tela != "titulo":
			abre("titulo")
		else:
			get_tree().quit()
		return
	if tela == "morte" or j.ocup:
		return
	if aberto:
		fecha()
	else:
		abre("opcoes")
func re() -> void:
	_monta()
func _unhandled_key_input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo or not aberto:
		return
	if modal:
		if e.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_F, KEY_E, KEY_ESCAPE]:
			seguiu.emit(-1)
			get_viewport().set_input_as_handled()
		return
	if e.physical_keycode == KEY_ESCAPE:
		volta()
		get_viewport().set_input_as_handled()
	elif j.estado == "jogo" and e.physical_keycode in [KEY_I, KEY_B, KEY_C, KEY_K, KEY_T, KEY_M, KEY_J, KEY_TAB] and tela != "morte":
		fecha()
		get_viewport().set_input_as_handled()
func _base(fundo := .62) -> void:
	if raiz:
		var s = raiz.find_child("Rol", true, false)
		if s:
			rolagem = s.scroll_vertical
		raiz.visible = false
		raiz.queue_free()
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	raiz = Control.new()
	raiz.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(raiz)
	mouse_filter = MOUSE_FILTER_STOP
	var f := ColorRect.new()
	f.color = Color(.015,.012,.02,fundo)
	f.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	raiz.add_child(f)
func _corpo(ab := true, tit := "") -> BoxContainer:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for s in ["left","right"]:
		m.add_theme_constant_override("margin_" + s, 34)
	m.add_theme_constant_override("margin_top", 16)
	m.add_theme_constant_override("margin_bottom", 18)
	raiz.add_child(m)
	var v := cx(true, 12)
	m.add_child(v)
	var h := cx(false, 6)
	v.add_child(h)
	if ab:
		for a in ABAS:
			var x: String = a[0]
			var n := {"personagem":G.S.pa,"habilidades":G.S.ph,"arvore":G.S.parv}.get(x, 0) as int
			h.add_child(bt(a[1] + ("  •" if n > 0 else ""), func(): abre(x), 0, true, tela == x))
	else:
		h.add_child(lb(tit, 38, OSSO, ft))
	var e := Control.new()
	e.size_flags_horizontal = SIZE_EXPAND_FILL
	e.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(e)
	if j.estado == "jogo":
		var o := lb(Combate.fmt(G.S.ouro) + " de ouro", 19, OURO, fn)
		o.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(o)
	h.add_child(bt("Fechar" if j.estado == "jogo" else "Voltar", volta, 90))
	var c := cx(false, 14)
	c.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(c)
	return c
func _monta() -> void:
	call("_t_" + tela)
	if rolagem > 0:
		var s = raiz.find_child("Rol", true, false)
		if s:
			await get_tree().process_frame
			if is_instance_valid(s):
				s.scroll_vertical = rolagem
# ---------------------------------------------------------------- titulo, saves, criacao
func _t_titulo() -> void:
	_base(.10)
	var v := cx(true, 10)
	v.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	v.offset_left = 84
	v.offset_right = 760
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	raiz.add_child(v)
	var a := lb("Cinzas de", 46, Color(.86,.78,.64), ft)
	v.add_child(a)
	var b := lb("Yggdrasil", 124, OSSO, ft)
	b.add_theme_constant_override("line_spacing", -20)
	b.add_theme_color_override("font_shadow_color", Color(1,.45,.12,.35))
	b.add_theme_constant_override("shadow_offset_y", 3)
	b.add_theme_constant_override("shadow_outline_size", 22)
	v.add_child(b)
	v.add_child(lb("O sol parou no horizonte. Alguém precisa apagá-lo.", 21, Color(.82,.76,.70)))
	if G.ult_queda != "":
		v.add_child(lb("Modo compatível: o jogo havia parado em \"%s\"." % G.ult_queda, 16, CINZA))
	var e := Control.new()
	e.custom_minimum_size.y = 18
	v.add_child(e)
	var ul := -1
	var ut := 0
	for i in G.VAGAS:
		if FileAccess.file_exists(G.arq(i)):
			var mt := FileAccess.get_modified_time(G.arq(i))
			if mt >= ut:
				ut = mt
				ul = i
	var bs := []
	if ul >= 0:
		var d := G.le(ul)
		if not d.is_empty():
			bs.append(bt("Continuar  ·  %s, nível %d" % [d.nome, d.nv], func(): if G.carrega(ul): j.comeca(false), 380, true, true))
	bs.append(bt("Nova jornada", func(): _nova(), 380, true, bs.is_empty()))
	if ul >= 0:
		bs.append(bt("Heróis", func(): abre("saves"), 380))
	bs.append(bt("Opções", func(): abre("opcoes"), 380))
	if not OS.has_feature("mobile"):
		bs.append(bt("Sair", func(): get_tree().quit(), 380))
	for x in bs:
		x.size_flags_horizontal = SIZE_SHRINK_BEGIN
		v.add_child(x)
func _nova() -> void:
	for i in G.VAGAS:
		if not FileAccess.file_exists(G.arq(i)):
			G.vaga = i
			sel_c = 2
			abre("novo")
			return
	av = "Todas as vagas estão ocupadas. Apague um herói."
	abre("saves")
func _t_saves() -> void:
	_base(.55)
	var c := _corpo(false, "Heróis")
	var l := rol(c)
	if av != "":
		l.add_child(lb(av, 18, Color(1,.6,.4)))
	for i in G.VAGAS:
		var d := G.le(i)
		if d.is_empty():
			continue
		var p := PanelContainer.new()
		l.add_child(p)
		var h := cx(false, 14)
		p.add_child(h)
		var v := cx(true, 2)
		v.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(lb(d.nome, 28, OSSO, ft))
		v.add_child(lb("%s  ·  nível %d  ·  ato %d  ·  %s" % [Classes.fusao(int(d.c1), int(d.c2)), d.nv, mini(12, int(d.ato) + 1), tempo(d.tempo)], 17, CINZA))
		h.add_child(bt("Jogar", func(): if G.carrega(i): j.comeca(false), 120, true, true))
		h.add_child(bt("Apagar?" if arg == i else "Apagar", func():
			if arg == i:
				G.apaga(i)
				arg = null
				re()
			else:
				arg = i
				re()
		, 110))
static func tempo(s: float) -> String:
	return "%dh %02dmin" % [int(s / 3600), int(s / 60) % 60]
func _t_novo() -> void:
	_base(.60)
	var c := _corpo(false, "Quem você foi?")
	var C: Dictionary = Classes.C[sel_c]
	var cor: Color = Classes.EL[C.el].c
	var g := pn(c, 360, false)
	var gr := GridContainer.new()
	gr.columns = 2
	gr.add_theme_constant_override("h_separation", 8)
	gr.add_theme_constant_override("v_separation", 6)
	rol(g).add_child(gr)
	for i in 18:
		var b := bt(Classes.C[i].n, func(): sel_c = i; re(), 154, true, i == sel_c)
		b.add_theme_color_override("font_color", (Classes.EL[Classes.C[i].el].c as Color).lerp(OSSO, .5))
		gr.add_child(b)
	var S := {c1 = sel_c, c2 = -1, eq = {arma = {t = C.armas[0], r = 3}}}
	var mv := cx()
	c.add_child(mv)
	mv.size_flags_horizontal = SIZE_EXPAND_FILL
	boneco(mv, S, Vector2(300, 380))
	var v := pn(c, 440, false)
	v.add_child(lb(C.n, 40, OSSO, ft))
	v.add_child(lb("%s  ·  %s" % [Classes.EL[C.el].n, ", ".join(C.armas.map(func(x): return Itens.ARMAS[x].n))], 17, cor.lerp(OSSO, .3), fn))
	v.add_child(lb(C.d, 19, Color(.86,.80,.72), null, true))
	var r := rol(v)
	for i in 6:
		var id := "%d:%d" % [sel_c, i]
		var h := cx(false, 10)
		r.add_child(h)
		h.add_child(des(Vector2(46, 46), func(k): Icone.hab(k, id, Vector2(23, 23), 21)))
		var w := cx(true, 0)
		w.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(w)
		w.add_child(lb(C.h[i][0], 18, OSSO, fn))
		w.add_child(lb(C.h[i][6], 15, CINZA, null, true))
	var ed := LineEdit.new()
	ed.placeholder_text = "Nome"
	ed.text = nome_n
	ed.max_length = 16
	ed.custom_minimum_size.y = 46
	ed.text_changed.connect(func(s): nome_n = s)
	v.add_child(ed)
	v.add_child(bt("Acordar", func(): G.novo(nome_n.strip_edges() if nome_n.strip_edges() != "" else "Enlutado", sel_c); nome_n = ""; j.comeca(true), 0, true, true))
	v.add_child(lb("No nível 10 você funde uma segunda classe: 153 combinações.", 15, CINZA, null, true))
# ---------------------------------------------------------------- personagem
func _t_personagem() -> void:
	_base()
	var c := _corpo()
	var S := G.S
	var st := G.st
	var e := pn(c, 350, false)
	e.add_child(lb(S.nome, 32, OSSO, ft))
	e.add_child(lb("%s  ·  nível %d de 10.000" % [G.nome_classe(), S.nv], 17, OURO, fn))
	boneco(e, S, Vector2(310, 330))
	e.add_child(lb("Experiência: %s / %s" % [Combate.fmt(S.xp), Combate.fmt(G.xp_nivel(S.nv))], 16, CINZA))
	e.add_child(lb("%s abates  ·  %d mortes  ·  %s" % [Combate.fmt(S.abates), S.mortes, tempo(S.tempo)], 16, CINZA))
	var a := pn(c, 400, false)
	var h := cx(false)
	a.add_child(h)
	var tt := lb("Atributos", 26, OSSO, ft)
	tt.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(tt)
	h.add_child(lb("%d pontos" % S.pa, 18, OURO, fn))
	for k in G.ATR:
		var x: Array = G.ATR[k]
		var l := cx(false, 6)
		a.add_child(l)
		var n := cx(true, 0)
		n.size_flags_horizontal = SIZE_EXPAND_FILL
		l.add_child(n)
		n.add_child(lb("%s  %d" % [x[0], S.at[k]], 20, OSSO, fn))
		n.add_child(lb(x[1], 14, CINZA, null, true))
		for q in [1, 10, 100000]:
			var b := bt("+1" if q == 1 else "+10" if q == 10 else "Tudo", func(): var m := mini(q, S.pa); S.pa -= m; S.at[k] += m; G.calc(); re(), 46, S.pa >= (q if q < 100 else 1))
			l.add_child(b)
	a.add_child(bt("Redistribuir (%s de ouro)" % Combate.fmt(S.nv * 30), func():
		S.ouro -= S.nv * 30
		for k in S.at:
			S.pa += S.at[k] - 5
			S.at[k] = 5
		G.calc()
		re()
	, 0, S.ouro >= S.nv * 30 and S.at.values().any(func(x): return x > 5)))
	var d := pn(c, 300)
	d.add_child(lb("Poder", 26, OSSO, ft))
	var r := rol(d)
	var pc := func(v: float) -> String:
		return ("%.1f%%" % (v * 100)).replace(".", ",")
	var L := [["Dano da arma por segundo", Combate.fmt(G.dps())], ["Dano base", Combate.fmt(st.base)], ["Vida", Combate.fmt(st.hpmax)], ["Regeneração por segundo", Combate.fmt(st.reg)], ["Espírito", str(int(st.espmax))], ["Armadura", "%s (-%s)" % [Combate.fmt(st.arm), pc.call(G.mitiga(S.nv))]], ["Resistências", pc.call(st.res)], ["Esquiva", pc.call(st.esq)], ["Chance crítica", pc.call(st.crit)], ["Dano crítico", "+" + pc.call(st.critd)], ["Velocidade de ataque", "+" + pc.call(st.vatq)], ["Velocidade", "+" + pc.call(st.vel)], ["Redução de recarga", pc.call(st.cdr)], ["Área de efeito", "+" + pc.call(st.area)], ["Roubo de vida", pc.call(st.leech)], ["Dano de servos", "+" + pc.call(st.servo)], ["Sorte", "+" + pc.call(st.sorte)], ["Experiência", "+" + pc.call(st.xp)], ["Ouro", "+" + pc.call(st.ouro)]]
	for k in Classes.ELS:
		if absf(st["d_" + k]) > .001:
			L.append(["Dano: " + Classes.EL[k].n, "+" + pc.call(st["d_" + k])])
	for x in L:
		_par(r, x[0], x[1])
func _par(p: Node, a: String, b: String, c := OSSO) -> void:
	var h := cx(false)
	p.add_child(h)
	var l := lb(a, 17, CINZA)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(lb(b, 17, c, fn))
# ---------------------------------------------------------------- bolsa
func _cel(it, tam: float, f: Callable, marc := false, vazio := "") -> Control:
	return des(Vector2(tam, tam), func(c: Control):
		var r := Rect2(0, 0, tam, tam)
		var k: Color = Itens.RAR[it.r][1] if it else Color(.4,.37,.33)
		c.draw_rect(r, Color(.05,.045,.06).lerp(k, .16 if it else 0.0))
		c.draw_rect(r.grow(-1), Color(k, 1.0 if marc else .55 if it else .22), false, 3.0 if marc else 1.4)
		if it:
			Icone.item(c, it, r.size * .5, tam * .33)
			if it.up > 0:
				c.draw_string(fn, Vector2(4, tam - 5), "+%d" % it.up, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, OURO)
			if G.compara(it) > .02 and it in G.S.inv:
				c.draw_colored_polygon(PackedVector2Array([Vector2(tam - 14, 13), Vector2(tam - 9, 5), Vector2(tam - 4, 13)]), Color(.5,1,.45))
		elif vazio != "":
			c.draw_string(fx, Vector2(0, tam * .55), vazio, HORIZONTAL_ALIGNMENT_CENTER, tam, 12, Color(.5,.47,.43))
	, f)
func _equip(p: Node, tam := 74.0) -> void:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	p.add_child(g)
	for s in Itens.SLOTS:
		var it = G.S.eq.get(s)
		g.add_child(_cel(it, tam, func(): if it: sel = it; re(), it != null and is_same(sel, it), Itens.SLOT_N[s]))
func _grade(p: Node, tam := 64.0, col := 8) -> void:
	var g := GridContainer.new()
	g.columns = col
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	rol(p).add_child(g)
	for it in G.S.inv:
		g.add_child(_cel(it, tam, func(): sel = it; re(), is_same(sel, it)))
	for i in maxi(0, 24 - G.S.inv.size()):
		g.add_child(_cel(null, tam, func(): pass))
func _detalhe(v: Node, it: Dictionary) -> void:
	var k: Color = Itens.RAR[it.r][1]
	v.add_child(lb(it.n + (" +%d" % it.up if it.up else ""), 25, k.lerp(OSSO, .25), ft, true))
	v.add_child(lb("%s %s  ·  nível %d" % [Itens.ARMAS[it.t].n if it.s == "arma" else Itens.SLOT_N[it.s], Itens.RAR[it.r][0].to_lower(), it.l], 16, CINZA))
	if it.s == "arma":
		_par(v, "Dano por golpe", Combate.fmt(Itens.dano(it)))
		_par(v, "Golpes por segundo", ("%.1f" % Itens.ARMAS[it.t].v).replace(".", ","))
	elif Itens.armadura(it) > 0:
		_par(v, "Armadura", Combate.fmt(Itens.armadura(it)))
	for a in it.af:
		_par(v, Itens.AFX[a][0], ("+%.1f%%" % (Itens.valor(it, a) * 100)).replace(".", ","), Color(.72,.82,1))
	for q in ["pw","pw2"]:
		if it.has(q):
			v.add_child(lb(Itens.PODER[it[q]][1], 17, Color(1,.70,.36), fn, true))
			v.add_child(lb("“%s”" % Itens.PODER[it[q]][2], 15, CINZA, null, true))
func _t_bolsa() -> void:
	_base()
	var c := _corpo()
	var e := pn(c, 190, false)
	_equip(e)
	var m := pn(c)
	m.add_child(lb("Bolsa  %d/%d" % [G.S.inv.size(), G.BOLSA], 24, OSSO, ft))
	_grade(m)
	var h := cx(false, 8)
	m.add_child(h)
	h.add_child(bt("Equipar os melhores", _melhores, 0, G.S.inv.size() > 0))
	h.add_child(bt("Desmanchar até " + Itens.RAR[filtro_b][0], func(): _desmancha(filtro_b), 0, G.S.inv.size() > 0))
	h.add_child(bt("Mudar", func(): filtro_b = (filtro_b + 1) % 4; re()))
	var d := pn(c, 330, false)
	if sel.is_empty():
		d.add_child(lb("Toque em um item para ver o que ele lembra.", 18, CINZA, null, true))
		return
	_detalhe(rol(d), sel)
	if sel in G.S.inv:
		var q := G.compara(sel)
		d.add_child(lb("%s%d%% de poder" % ["+" if q >= 0 else "", int(q * 100)], 20, Color(.55,1,.5) if q >= 0 else Color(1,.5,.42), fn))
		d.add_child(bt("Equipar", func(): G.equipa(sel); re(), 0, true, true))
		d.add_child(bt("Desmanchar (%s de ouro)" % Combate.fmt(Itens.preco(sel) * .35), func(): G.S.ouro += int(Itens.preco(sel) * .35); _tira(sel); sel = {}; re()))
	else:
		d.add_child(bt("Retirar", func(): for s in G.S.eq: if is_same(G.S.eq[s], sel): G.S.eq.erase(s); G.S.inv.append(sel); G.calc(); re(); return, 0, G.S.inv.size() < G.BOLSA and sel.s != "arma"))
func _tira(it: Dictionary) -> void:
	for i in G.S.inv.size():
		if is_same(G.S.inv[i], it):
			G.S.inv.remove_at(i)
			return
func _melhores() -> void:
	var usa: Array = Classes.C[G.S.c1].armas.duplicate()
	if G.S.c2 >= 0:
		usa.append_array(Classes.C[G.S.c2].armas)
	for z in 30:
		var b = null
		var m := .001
		for it in G.S.inv:
			if it.s != "arma" or it.t in usa:
				var q := G.compara(it)
				if q > m:
					m = q
					b = it
		if b == null:
			break
		G.equipa(b)
	re()
func _desmancha(r: int) -> void:
	var o := 0
	for i in range(G.S.inv.size() - 1, -1, -1):
		var it: Dictionary = G.S.inv[i]
		if it.r <= r and G.compara(it) <= .02:
			o += int(Itens.preco(it) * .35)
			G.S.inv.remove_at(i)
	G.S.ouro += o
	sel = {}
	if o > 0:
		Som.toca("ouro")
	re()
# ---------------------------------------------------------------- habilidades
func _t_habilidades() -> void:
	_base()
	var c := _corpo()
	var S := G.S
	var l := pn(c, 470, false)
	var tt := cx(false)
	l.add_child(tt)
	var tl := lb(G.nome_classe(), 26, OSSO, ft)
	tl.size_flags_horizontal = SIZE_EXPAND_FILL
	tt.add_child(tl)
	tt.add_child(lb("%d pontos" % S.ph, 18, OURO, fn))
	var r := rol(l)
	if sel_h == "" or not int(sel_h.split(":")[0]) in G.classes():
		sel_h = "%d:0" % S.c1
	for k in G.classes():
		var C: Dictionary = Classes.C[k]
		r.add_child(lb(C.n, 20, (Classes.EL[C.el].c as Color).lerp(OSSO, .4), fn))
		var g := GridContainer.new()
		g.columns = 6
		r.add_child(g)
		g.add_theme_constant_override("h_separation", 6)
		for i in 6:
			var id := "%d:%d" % [k, i]
			g.add_child(des(Vector2(66, 84), func(q): Icone.hab(q, id, Vector2(33, 33), 29, G.rk(id) > 0); q.draw_arc(Vector2(33, 33), 30, 0, TAU, 40, OSSO if sel_h == id else Color(OURO, .5), 3 if sel_h == id else 1, true); q.draw_string(fn, Vector2(0, 80), str(G.rk(id)) if G.rk(id) > 0 else "—" if S.nv >= nv_h(i) else "nv %d" % nv_h(i), HORIZONTAL_ALIGNMENT_CENTER, 66, 15, OURO), func(): sel_h = id; re()))
		for i in 4:
			var p: Array = C.p[i]
			var id := "%d:%d" % [k, i]
			var h := cx(false, 6)
			r.add_child(h)
			var n := lb("%s  %d" % [p[0], S.ps.get(id, 0)], 17, OSSO, fn)
			n.custom_minimum_size.x = 170
			h.add_child(n)
			var q := lb("%s +%s%%" % [Itens.AFX[p[1]][0] if Itens.AFX.has(p[1]) else Itens.EXTRA[p[1]], ("%.2f" % (p[2] * S.ps.get(id, 0) * 100)).replace(".", ",")], 15, CINZA)
			q.size_flags_horizontal = SIZE_EXPAND_FILL
			q.clip_text = true
			h.add_child(q)
			for w in [1, 10]:
				h.add_child(bt("+%d" % w, func(): S.ph -= w; S.ps[id] = S.ps.get(id, 0) + w; G.calc(); re(), 44, S.ph >= w))
	var d := pn(c)
	var id := sel_h
	var hb := G.hab(id)
	var rk := G.rk(id)
	var el := G.hab_el(id)
	var tx := rol(d)
	var hh := cx(false, 14)
	tx.add_child(hh)
	hh.add_child(des(Vector2(84, 84), func(q): Icone.hab(q, id, Vector2(42, 42), 40)))
	var vv := cx(true, 0)
	hh.add_child(vv)
	vv.add_child(lb(hb[0], 32, OSSO, ft))
	vv.add_child(lb("%s, %s  ·  grau %d" % [Classes.EL[el].n, Classes.EL[el].d, rk], 17, (Classes.EL[el].c as Color).lerp(OSSO, .35), fn))
	tx.add_child(lb(hb[6], 19, OSSO, null, true))
	var mu := (1.0 + maxf(0, rk - 1) * .04)
	if hb[2] > 0:
		_par(tx, "Dano por acerto", Combate.fmt(G.st.base * hb[2] * mu * G.mult_el(el)))
	_par(tx, "Custo de espírito", str(int(hb[3] * (1 + rk * .002))))
	_par(tx, "Recarga", ("%.1f s" % (hb[4] * (1 - G.st.cdr))).replace(".", ",") if hb[4] > 0 else "nenhuma")
	var hs := cx(false, 8)
	tx.add_child(hs)
	var pode_a: bool = S.nv >= nv_h(int(id.split(":")[1]))
	for w in [1, 10, 100]:
		hs.add_child(bt(("Aprender" if rk == 0 else "+1") if w == 1 else "+%d" % w, func():
			S.ph -= w
			S.hb[id] = S.hb.get(id, 0) + w
			if rk == 0:
				for i in 6:
					if S.barra[i] == "":
						S.barra[i] = id
						break
			re()
		, 80, S.ph >= w and pode_a, rk == 0)); if rk == 0: break
	if rk == 0:
		return
	tx.add_child(lb("Barra", 20, OURO, fn))
	var hb2 := cx(false, 6)
	tx.add_child(hb2)
	for i in 6:
		hb2.add_child(des(Vector2(58, 58), func(q):
			if S.barra[i] != "":
				Icone.hab(q, S.barra[i], Vector2(29, 29), 26)
				else:
					q.draw_circle(Vector2(29, 29), 26, Color(.06,.055,.07))
				q.draw_arc(Vector2(29, 29), 26, 0, TAU, 36, OURO if S.barra[i] == id else Color(OURO, .35), 2, true)
		, func():
			var o := S.barra.find(id) as int
			if o >= 0:
				S.barra[o] = S.barra[i]
				S.barra[i] = id
				re()
		))
	var ru: Array = S.ru.get(id, [])
	var vagas := 0
	for x in Classes.SLOTS_RUNA:
		vagas += int(rk >= x)
	tx.add_child(lb("Runas  %d/%d   (vagas nos graus 5, 25 e 100)" % [ru.size(), vagas], 20, OURO, fn))
	var gr := GridContainer.new()
	gr.columns = 2
	gr.add_theme_constant_override("h_separation", 6)
	gr.add_theme_constant_override("v_separation", 6)
	tx.add_child(gr)
	for x in Classes.RUNAS:
		var on: bool = x in ru
		var b := bt("%s\n%s" % [Classes.RUNAS[x][0], Classes.RUNAS[x][1]], func():
			if on:
				ru.erase(x)
				else:
					ru.append(x)
				S.ru[id] = ru
				re()
		, 270, on or ru.size() < vagas, on); b.add_theme_font_size_override("font_size", 15); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; gr.add_child(b)
static func nv_h(i: int) -> int:
	return [1, 2, 4, 7, 12, 20][i]
# ---------------------------------------------------------------- constelacao
func _t_arvore() -> void:
	_base()
	var c := _corpo()
	var S := G.S
	var v := pn(c)
	var ar := Control.new()
	ar.size_flags_vertical = SIZE_EXPAND_FILL
	ar.clip_contents = true
	v.add_child(ar)
	var A := G.arvore
	var est := {ini = Vector2.ZERO, mov = 0.0}
	var ps := func(n: Dictionary) -> Vector2:
		return ar.size * .5 + arv_o + Vector2(n.x, n.y) * arv_z
	ar.draw.connect(func():
		for i in A.size():
			var n: Dictionary = A[i]
			if n.p >= 0:
				var on: bool = i in S.arv and n.p in S.arv
				ar.draw_line(ps.call(n), ps.call(A[n.p]), Color(1,.80,.45,.9) if on else Color(.45,.42,.50,.45), 2.5 if on else 1.2, true)
		for i in A.size():
			var n: Dictionary = A[i]
			var p: Vector2 = ps.call(n)
			var on: bool = i in S.arv
			var pode: bool = not on and n.p in S.arv
			var r: float = [0, 7.0, 11.0, 17.0][n.g] * arv_z / 34.0
			if on:
				ar.draw_circle(p, r * 2.2, Color(1,.7,.3,.14))
			ar.draw_circle(p, r, Color(1,.84,.52) if on else Color(.40,.38,.46) if pode else Color(.17,.16,.20))
			if n.g == 3:
				ar.draw_arc(p, r + 4, 0, TAU, 24, Color(OURO, .9 if on or pode else .4), 1.5, true)
			if i == arv_s:
				ar.draw_arc(p, r + 7, 0, TAU, 28, OSSO, 2, true)
	)
	ar.gui_input.connect(func(e):
		if e is InputEventMouseButton:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP:
				arv_z = minf(70, arv_z * 1.12)
				ar.queue_redraw()
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				arv_z = maxf(16, arv_z / 1.12)
				ar.queue_redraw()
			elif e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed:
					est.mov = 0.0
				elif est.mov < 14:
					var m := 30.0
					for i in A.size():
						var d: float = ps.call(A[i]).distance_to(e.position)
						if d < m:
							m = d
							arv_s = i
					re()
		elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			est.mov += e.relative.length()
			arv_o += e.relative
			ar.queue_redraw()
	)
	var d := pn(c, 330, false)
	var h := cx(false)
	d.add_child(h)
	var tt := lb("Constelação", 26, OSSO, ft)
	tt.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(tt)
	h.add_child(lb("%d pontos" % S.parv, 18, OURO, fn))
	d.add_child(lb("Um ponto a cada 5 níveis, até o 700. As estrelas grandes mudam as regras.", 16, CINZA, null, true))
	var n: Dictionary = A[arv_s]
	d.add_child(lb(n.get("n", "Estrela"), 28, OSSO, ft, true))
	if n.has("ks"):
		for k in G.KS[n.ks][1]:
			var q: float = G.KS[n.ks][1][k]
			_par(d, Itens.AFX[k][0], "%s%d%%" % ["+" if q > 0 else "", int(q * 100)], Color(.6,1,.55) if q > 0 else Color(1,.5,.42))
	else:
		_par(d, Itens.AFX[n.k][0], ("+%.1f%%" % (n.v * (1.0 if G.TETO.has(n.k) else 1.0 + S.nv * .0008) * 100)).replace(".", ","), Color(.72,.82,1))
	d.add_child(bt("Acender" if not arv_s in S.arv else "Acesa", func(): S.parv -= 1; S.arv.append(arv_s); Som.toca("sagrado", -8); G.calc(); re(), 0, S.parv > 0 and not arv_s in S.arv and A[arv_s].p in S.arv, true))
	var z := cx(false, 8)
	d.add_child(z)
	z.add_child(bt("Aproximar", func(): arv_z = minf(70, arv_z * 1.25); ar.queue_redraw()))
	z.add_child(bt("Afastar", func(): arv_z = maxf(16, arv_z / 1.25); ar.queue_redraw()))
	var pr: int = S.nv * 120
	d.add_child(bt("Apagar tudo (%s de ouro)" % Combate.fmt(pr), func(): S.ouro -= pr; S.parv += S.arv.size() - 1; S.arv = [0]; G.calc(); re(), 0, S.arv.size() > 1 and S.ouro >= pr))
# ---------------------------------------------------------------- mapa, diario, opcoes
func _mapa_img() -> void:
	if mapa_tx:
		return
	var n := 200
	var im := Image.create(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			var p := Vector2(x - n * .5 + .5, y - n * .5 + .5) * (44000.0 / n)
			var b := Terra.reino(p + Vector2(Terra.n4.get_noise_2d(p.x * .06, p.y * .06), Terra.n4.get_noise_2d(p.y * .06 + 900, p.x * .06)) * 1500.0)
			var c: Color = MD.B[b].gra
			c = c.lerp((MD.B[b].fol[1] as Color), .35).lerp(Color(.35,.30,.26), .25) * (.55 + .30 * Terra.n4.get_noise_2d(p.x * .2, p.y * .2))
			im.set_pixel(x, y, Color(c.r, c.g, c.b))
	mapa_tx = ImageTexture.create_from_image(im)
func _t_mapa() -> void:
	_mapa_img()
	_base()
	var c := _corpo()
	var v := pn(c)
	var m := Control.new()
	m.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(m)
	m.draw.connect(func():
		var L := minf(m.size.y, m.size.x)
		var o := m.size * .5
		var e := L / 44000.0
		m.draw_texture_rect(mapa_tx, Rect2(o - Vector2(L, L) * .5, Vector2(L, L)), false)
		m.draw_rect(Rect2(o - Vector2(L, L) * .5, Vector2(L, L)), Color(OURO, .7), false, 2)
		for i in 12:
			var p := o + Terra.centros[i] * e
			var ab: bool = i < G.S.livre
			if not ab:
				m.draw_circle(p, L * .10, Color(.02,.02,.04,.55))
			m.draw_circle(p, 6, OURO if ab else Color(.4,.38,.42))
			m.draw_string_outline(fn, p + Vector2(-100, -11), MD.B[i].n, HORIZONTAL_ALIGNMENT_CENTER, 200, 15, 5, Color(0,0,0,.8))
			m.draw_string(fn, p + Vector2(-100, -11), MD.B[i].n, HORIZONTAL_ALIGNMENT_CENTER, 200, 15, OSSO if ab else CINZA)
			m.draw_string_outline(fx, p + Vector2(-100, 20), "%d a %d" % MD.NIV[i] if ab else "selado", HORIZONTAL_ALIGNMENT_CENTER, 200, 13, 4, Color(0,0,0,.8))
			m.draw_string(fx, p + Vector2(-100, 20), "%d a %d" % MD.NIV[i] if ab else "selado", HORIZONTAL_ALIGNMENT_CENTER, 200, 13, CINZA)
		if j.fen.is_empty():
			m.draw_circle(o + j.jog.p * e, 5, Color(1,.3,.15))
			m.draw_arc(o + j.jog.p * e, 9, 0, TAU, 24, OSSO, 2, true)
	)
	var d := pn(c, 330, false)
	d.add_child(lb("Os Doze Reinos", 28, OSSO, ft))
	d.add_child(lb("44 por 44 quilômetros. 1.936 km² de cinza, cada légua com um nome.", 17, CINZA, null, true))
	if j.fen.is_empty():
		_par(d, "Você está em", MD.B[Terra.reino(j.jog.p)].n)
		d.add_child(lb(j.terra, 22, OURO, ft, true))
	d.add_child(bt("Voltar ao acampamento", func(): j.viaja(mini(G.S.livre - 1, Terra.reino(j.jog.p) if j.fen.is_empty() else int(j.fen.b0))), 0, j.jog.calma > 3 and j.ev.is_empty(), true))
	if j.jog.calma <= 3:
		d.add_child(lb("Saia do combate para usar as raízes.", 16, CINZA, null, true))
	d.add_child(lb("O Véu cede quando cada Guardião descansa. O acampamento de cada reino tem um Portal das Raízes para viajar entre eles.", 17, OSSO, null, true))
func _t_diario() -> void:
	_base()
	var c := _corpo()
	var l := rol(pn(c))
	var a: int = G.S.ato
	l.add_child(lb("Jornada", 28, OSSO, ft))
	for i in mini(12, a + 1):
		var A: Dictionary = Hist.A[i]
		l.add_child(lb(A.ab[0], 21, OURO, fn, true))
		if i < a:
			l.add_child(lb(A.fim[0], 17, CINZA, null, true))
		else:
			l.add_child(lb(A.ab[1], 17, CINZA, null, true))
			for k in A.passos.size():
				if k <= G.S.passo:
					l.add_child(lb(("✓ " if k < G.S.passo else "• ") + (A.passos[k].o if k < G.S.passo else j.texto_obj()) if j.fen.is_empty() or k < G.S.passo else "• " + A.passos[k].o, 18, OSSO if k == G.S.passo else CINZA, null, true))
	var r := pn(c)
	r.add_child(lb("Memórias  %d/%d" % [G.S.mem.size(), Hist.MEMORIAS.size()], 28, OSSO, ft))
	var q := rol(r)
	if G.S.mem.is_empty():
		q.add_child(lb("Procure os pontos azuis no minimapa. Coisas esquecidas ainda falam.", 17, CINZA, null, true))
	for i in G.S.mem:
		q.add_child(lb(Hist.MEMORIAS[i], 17, Color(.84,.79,.72), null, true))
func _t_opcoes() -> void:
	_base(.55 if j.estado == "titulo" else .62)
	var c := _corpo(j.estado == "jogo", "Opções")
	var l := rol(pn(c))
	var o := G.op
	var salva := func():
		G.grava_op()
		j.aplica_op()
		re()
	var op := func(n: String, k: String, vs: Array, ns: Array) -> void:
		var h := cx(false, 6)
		l.add_child(h)
		var x := lb(n, 19)
		x.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(x)
		for i in vs.size():
			h.add_child(bt(ns[i], func(): o[k] = vs[i]; salva.call(), 92, true, str(o[k]) == str(vs[i]) or (o[k] is float and absf(float(o[k]) - float(vs[i])) < .01)))
	var celular := OS.has_feature("mobile")
	op.call("Qualidade gráfica", "qual", [0, 1, 2] if celular else [0, 1, 2, 3], ["Leve", "Média", "Alta", "Ultra"])
	op.call("Quadros por segundo", "fps", [30, 60, 120] if celular else [30, 60, 120, 0], ["30", "60", "120", "Livre"])
	if not celular:
		op.call("Tela  (F11)", "tela", [1, 0], ["Cheia", "Janela"])
		op.call("V-Sync", "vs", [true, false], ["Sim", "Não"])
	op.call("Música", "mus", [0.0, .35, .7, 1.0], ["Muda", "Baixa", "Média", "Alta"])
	op.call("Efeitos sonoros", "sfx", [0.0, .4, .8, 1.0], ["Mudos", "Baixos", "Médios", "Altos"])
	op.call("Distância da câmera", "zoom", [15.0, 18.5, 23.0], ["Perto", "Normal", "Longe"])
	op.call("Números de dano", "num", [true, false], ["Sim", "Não"])
	op.call("Desmanchar ao coletar", "filtro", [0, 1, 2, 3], ["Nada", "Comuns", "Mágicos", "Raros"])
	l.add_child(lb("Vídeo: %s · cena em %dx%d · %d qps" % [G.chip(), j.palco.vj.size.x, j.palco.vj.size.y, Engine.get_frames_per_second()], 15, CINZA, null, true))
	if not G.sem.is_empty():
		l.add_child(lb("Alguns efeitos estão desligados porque o jogo fechou ao usá-los neste aparelho: %s." % ", ".join(G.sem.keys()), 17, CINZA, null, true))
		l.add_child(bt("Religar tudo na próxima abertura", func(): G.esquece_quedas(); G.op.qual = 1; G.grava_op(); av = "Feche e abra o jogo para valer."; re(), 330))
		if av != "" and j.estado != "jogo":
			l.add_child(lb(av, 17, OURO))
	if j.estado == "jogo":
		var h := cx(false, 8)
		l.add_child(h)
		h.add_child(bt("Salvar", func(): j.guarda(); av = "Jornada salva."; re(), 150))
		h.add_child(bt("Salvar e ir ao título", func(): j.guarda(); fecha(); j.titulo(), 220))
		if av != "":
			l.add_child(lb(av, 17, OURO))
	var d := pn(c, 430, false)
	var q := rol(d)
	q.add_child(lb("Controles", 26, OSSO, ft))
	var ct := [["Mover","WASD  ·  analógico esquerdo"],["Mirar","Mouse  ·  analógico direito"],["Atacar","Clique esquerdo  ·  RT"],["Habilidades","Clique direito, 1 a 5  ·  LT, LB, RB, X, Y, B"],["Esquivar","Espaço  ·  A"],["Poção","Q  ·  direcional para baixo"],["Fusão Suprema","R  ·  apertar um analógico"],["Interagir","F  ·  direcional para cima"],["Menus","I, C, K, T, M, J, Esc  ·  Start"],["Câmera","Roda do mouse"]]
	for x in ct if not celular and not j.hud.toque else [["Mover","Lado esquerdo da tela  ·  WASD"],["Atacar","Botão grande  ·  clique esquerdo"],["Habilidades","Botões  ·  clique direito, 1 a 5"],["Mirar","Arraste o botão  ·  mouse"],["Esquivar","Seta tripla  ·  espaço"],["Poção","Frasco  ·  Q"],["Fusão Suprema","Dois círculos  ·  R"],["Interagir","Seta central  ·  F"]]:
		q.add_child(lb(x[0], 17, OURO, fn))
		q.add_child(lb(x[1], 16, CINZA, null, true))
# ---------------------------------------------------------------- servicos
func _t_ferreiro() -> void:
	_base()
	var c := _corpo(false, "Forja")
	var e := pn(c, 190, false)
	_equip(e)
	var m := pn(c)
	m.add_child(lb("Bolsa", 24, OSSO, ft))
	_grade(m, 64, 6)
	var d := pn(c, 380, false)
	if sel.is_empty():
		d.add_child(lb("O ferreiro não fala. Aponta para a bigorna, depois para você.", 18, CINZA, null, true))
		return
	_detalhe(rol(d), sel)
	var pr := int(Itens.preco(sel) * .5 * pow(1.38, sel.up)) + 10
	d.add_child(bt("Reforçar para +%d (%s)" % [sel.up + 1, Combate.fmt(pr)], func(): G.S.ouro -= pr; sel.up += 1; Som.toca("crit"); G.calc(); re(), 0, sel.up < 20 and G.S.ouro >= pr, true))
	var p2 := Itens.preco(sel) * 2
	d.add_child(bt("Refazer afixos (%s)" % Combate.fmt(p2), func(): G.S.ouro -= p2; var n := Itens.gera(sel.l, sel.r, sel.s, sel.t); sel.af = n.af; Som.toca("fogo"); G.calc(); re(), 0, G.S.ouro >= p2))
	var p3 := int(Itens.preco(sel) * 1.5 + G.S.nv * 20)
	d.add_child(bt("Elevar ao seu nível (%s)" % Combate.fmt(p3), func(): G.S.ouro -= p3; sel.l = G.S.nv; Som.toca("nivel"); G.calc(); re(), 0, G.S.ouro >= p3 and sel.l < G.S.nv))
func _t_loja() -> void:
	if j.t - est_t > 420 or estoque.is_empty():
		est_t = j.t
		estoque = []
		for i in 12:
			estoque.append(Itens.gera(maxi(1, G.S.nv + randi_range(-2, 2)), 1 if randf() < .45 else 2 if randf() < .7 else 3 if randf() < .85 else 4, "arma" if i < 3 else "", Classes.C[G.S.c1 if G.S.c2 < 0 or i % 2 else G.S.c2].armas.pick_random() if i < 3 else ""))
	_base()
	var c := _corpo(false, "Mercadora")
	var m := pn(c)
	m.add_child(lb("À venda", 24, OSSO, ft))
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	m.add_child(g)
	for it in estoque:
		g.add_child(_cel(it, 72, func(): sel = it; re(), is_same(sel, it)))
	var pp := 8 + int(pow(G.S.nv, 1.15) * 1.5)
	m.add_child(bt("Poção (%s)  ·  você tem %d/30" % [Combate.fmt(pp), G.S.po], func(): G.S.ouro -= pp; G.S.po += 1; re(), 0, G.S.ouro >= pp and G.S.po < 30))
	m.add_child(lb("Sua bolsa", 24, OSSO, ft))
	_grade(m, 60, 9)
	var d := pn(c, 340, false)
	if sel.is_empty():
		d.add_child(lb("“Tudo aqui foi de alguém. Leve com carinho.”", 18, CINZA, null, true))
		return
	_detalhe(rol(d), sel)
	var no := estoque.any(func(x): return is_same(x, sel))
	if no:
		var pr := Itens.preco(sel) * 4
		d.add_child(lb("%s%d%% de poder" % ["+" if G.compara(sel) >= 0 else "", int(G.compara(sel) * 100)], 19, OURO, fn))
		d.add_child(bt("Comprar (%s)" % Combate.fmt(pr), func():
			G.S.ouro -= pr
			G.S.inv.append(sel)
			for i in estoque.size():
				if is_same(estoque[i], sel):
					estoque.remove_at(i)
					break
			sel = {}
			Som.toca("ouro")
			re()
		, 0, G.S.ouro >= pr and G.S.inv.size() < G.BOLSA, true))
	elif sel in G.S.inv:
		d.add_child(bt("Vender (%s)" % Combate.fmt(Itens.preco(sel)), func(): G.S.ouro += Itens.preco(sel); _tira(sel); sel = {}; Som.toca("ouro"); re(), 0, true, true))
func _t_fusao() -> void:
	_base()
	var c := _corpo(false, "Altar da Fusão")
	var S := G.S
	var g := pn(c, 360, false)
	var gr := GridContainer.new()
	gr.columns = 2
	gr.add_theme_constant_override("h_separation", 8)
	gr.add_theme_constant_override("v_separation", 6)
	rol(g).add_child(gr)
	if sel_c == S.c1:
		sel_c = (S.c1 + 1) % 18
	for i in 18:
		if i != S.c1:
			gr.add_child(bt(Classes.C[i].n, func(): sel_c = i; re(), 154, true, i == sel_c))
	var T: Dictionary = S.duplicate()
	T.c2 = sel_c
	var mv := cx()
	mv.size_flags_horizontal = SIZE_EXPAND_FILL
	c.add_child(mv)
	boneco(mv, T, Vector2(300, 380))
	var C: Dictionary = Classes.C[sel_c]
	var v := pn(c, 430, false)
	v.add_child(lb("%s + %s" % [Classes.C[S.c1].n, C.n], 18, CINZA))
	v.add_child(lb(Classes.fusao(S.c1, sel_c), 42, OURO, ft, true))
	v.add_child(lb(C.d, 18, OSSO, null, true))
	var r := rol(v)
	for i in 6:
		var id := "%d:%d" % [sel_c, i]
		var h := cx(false, 10)
		r.add_child(h)
		h.add_child(des(Vector2(42, 42), func(k): Icone.hab(k, id, Vector2(21, 21), 19)))
		var w := cx(true, 0)
		w.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(w)
		w.add_child(lb(C.h[i][0], 17, OSSO, fn))
		w.add_child(lb(C.h[i][6], 14, CINZA, null, true))
	var pr = 0 if S.c2 < 0 else S.nv * 400
	v.add_child(lb("Você ganha as 6 habilidades e 4 passivas desta classe, as armas dela e a Fusão Suprema, que troca os elementos das duas.", 16, CINZA, null, true))
	v.add_child(bt("Disponível no nível 10" if S.nv < 10 else "Fundir" if pr == 0 else "Trocar fusão (%s de ouro)" % Combate.fmt(pr), func(): _funde(sel_c, pr), 0, S.nv >= 10 and S.ouro >= pr and sel_c != S.c2, true))
func _funde(k: int, pr: int) -> void:
	var S := G.S
	S.ouro -= pr
	if S.c2 >= 0:
		var a := "%d:" % S.c2
		for d in ["hb","ps"]:
			for id in S[d].keys():
				if id.begins_with(a):
					S.ph += S[d][id]
					S[d].erase(id)
		for i in 6:
			if S.barra[i].begins_with(a):
				S.barra[i] = ""
	S.c2 = k
	S.hb["%d:0" % k] = 1
	for i in 6:
		if S.barra[i] == "":
			S.barra[i] = "%d:0" % k
			break
	G.calc()
	fecha()
	j.jog.veste()
	j.jog.cd_fus = 0
	j.hud.titulo(G.nome_classe(), "Duas mortes, um só passo", 5.0)
	Som.toca("lendario")
	Som.toca("sino")
	j.fx.explode(j.jog.p, 7, Classes.EL[Classes.C[S.c1].el].c, 2)
	j.fx.explode(j.jog.p, 4, Classes.EL[Classes.C[k].el].c, 2)
	j.palco.clar = .35
	j.palco.tremor = .6
func _t_viagem() -> void:
	_base()
	var c := _corpo(false, "Portal das Raízes")
	var l := rol(pn(c))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	l.add_child(g)
	for i in 12:
		var b := bt("%s\n%s" % [MD.B[i].n, "Níveis %d a %d" % MD.NIV[i] if i < G.S.livre else "Selado pelo Véu"], func(): j.viaja(i), 380, i < G.S.livre, i == G.S.ato)
		b.custom_minimum_size.y = 84
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		g.add_child(b)
func _t_contrato() -> void:
	_base()
	var c := _corpo(false, "Quadro de contratos")
	var l := rol(pn(c))
	var k: Dictionary = G.S.contrato
	var N := {"abates":"Liberte %d almas","elites":"Derrube %d elites","chefes":"Vença %d nêmesis ou Guardiões","fendas":"Silencie %d fendas"}
	if k.size() > 0:
		l.add_child(lb(N[k.t] % k.q, 26, OSSO, ft))
		l.add_child(lb("%d de %d" % [mini(k.n, k.q), k.q], 20, OURO, fn))
		if k.get("ok", false):
			l.add_child(bt("Receber a recompensa", func():
				G.S.contrato = {}
				G.S.ouro += int(k.ouro)
				G.ganha_xp(G.xp_nivel(G.S.nv) * k.xp)
				for i in int(k.itens):
					var it := Itens.gera(G.S.nv, 3 + int(randf() < .25))
					if G.S.inv.size() < G.BOLSA:
						G.S.inv.append(it)
					Som.toca("lendario")
					re()
			, 300, true, true))
		else:
			l.add_child(bt("Rasgar o contrato", func(): G.S.contrato = {}; re(), 300))
		return
	l.add_child(lb("Os pregos seguram mais nomes do que papel. Escolha um.", 18, CINZA))
	for x in [["abates", 60, .8, 1], ["elites", 8, 1.0, 2], ["chefes", 2, 1.4, 3], ["fendas", 2, 2.0, 3], ["abates", 400, 5.0, 5]]:
		var h := cx(false, 12)
		l.add_child(h)
		var v := cx(true, 0)
		v.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(lb(N[x[0]] % x[1], 21, OSSO, fn))
		var ou := int((40 + pow(G.S.nv, 1.2) * 12) * x[2])
		v.add_child(lb("%s de ouro, %d%% de um nível e %d %s" % [Combate.fmt(ou), int(x[2] * 100), x[3], "item épico" if x[3] == 1 else "itens épicos"], 16, CINZA))
		h.add_child(bt("Aceitar", func(): G.S.contrato = {t = x[0], q = x[1], n = 0, xp = x[2], itens = x[3], ouro = ou}; fecha(), 130, true, true))
func _t_fenda() -> void:
	if f_n == 0 or f_n > G.S.fenda:
		f_n = G.S.fenda
	_base()
	var c := _corpo(false, "Fenda")
	var v := pn(c)
	v.add_child(lb("Do outro lado, um pedaço de reino que não existe mais. Ele é diferente a cada vez.", 20, OSSO, null, true))
	var h := cx(false, 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	for x in [-10, -1]:
		h.add_child(bt(str(x), func(): f_n = maxi(1, f_n + x); re(), 64, f_n > 1))
	var n := lb("Fenda %d" % f_n, 46, OURO, ft)
	n.custom_minimum_size.x = 260
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(n)
	for x in [1, 10]:
		h.add_child(bt("+%d" % x, func(): f_n = mini(G.S.fenda, f_n + x); re(), 64, f_n < G.S.fenda))
	_par(v, "Vida dos inimigos", "+%d%%" % (f_n * 10), Color(1,.6,.5))
	_par(v, "Dano dos inimigos", "+%d%%" % (f_n * 4), Color(1,.6,.5))
	_par(v, "Experiência", "+%d%%" % (f_n * 6), Color(.6,1,.55))
	_par(v, "Recorde", "Fenda %d" % (G.S.fenda - 1))
	v.add_child(bt("Atravessar", func(): j.entra_fenda(f_n), 0, true, true))
func _t_morte() -> void:
	_base(.55)
	var v := cx(true, 14)
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	raiz.add_child(v)
	for x in [["Você descansou por um instante", 56, OSSO, ft], ["O mundo não deixou. A cinza chama de volta.", 21, CINZA, fx], ["%s de ouro ficaram para trás" % Combate.fmt(arg if arg else 0), 18, OURO, fx]]:
		var l := lb(x[0], x[1], x[2], x[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var b := bt("Levantar", func(): j.renasce(), 260, true, true)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(b)
# ---------------------------------------------------------------- narracao e dialogo
func _modal(ini: bool) -> void:
	modal = ini
	aberto = ini
	pausa = true
	if not ini:
		if raiz:
			raiz.visible = false
			raiz.queue_free()
			raiz = null
		mouse_filter = MOUSE_FILTER_IGNORE
func _toque(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		seguiu.emit(-1)
func _escreve(l: Label, v := 46.0) -> void:
	l.visible_ratio = 0
	var n := maxf(.4, l.text.length() / v)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(l, "visible_ratio", 1.0, n)
	await seguiu
	if l.visible_ratio < .98:
		tw.kill()
		l.visible_ratio = 1.0
		await seguiu
func narra(ls: Array) -> void:
	while modal:
		await get_tree().process_frame
	if aberto:
		fecha()
	_modal(true)
	for s in ls:
		_base(.93)
		raiz.get_child(0).gui_input.connect(_toque)
		var l := lb(s, 30, OSSO, ft)
		l.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.offset_left = 120
		l.offset_right = -120
		raiz.add_child(l)
		_dica()
		await _escreve(l, 34)
	_modal(false)
func _dica() -> void:
	var d := lb("Toque para continuar", 15, Color(CINZA, .7))
	d.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	d.offset_top = -44
	d.offset_bottom = -20
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(d)
func fala(nome: String, tit: String, ls: Array, cor := OURO) -> void:
	while modal:
		await get_tree().process_frame
	if aberto:
		fecha()
	_modal(true)
	for s in ls:
		_base(.18)
		raiz.get_child(0).gui_input.connect(_toque)
		var p := PanelContainer.new()
		p.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		p.offset_left = 170
		p.offset_right = -170
		p.offset_top = -230
		p.offset_bottom = -52
		p.mouse_filter = MOUSE_FILTER_IGNORE
		raiz.add_child(p)
		var v := cx(true, 8)
		v.mouse_filter = MOUSE_FILTER_IGNORE
		p.add_child(v)
		if nome + tit != "":
			var h := cx(false, 12)
			h.mouse_filter = MOUSE_FILTER_IGNORE
			v.add_child(h)
			if nome != "":
				h.add_child(lb(nome, 30, (cor as Color).lerp(OSSO, .4), ft))
			var q := lb(tit, 17, CINZA)
			q.size_flags_vertical = SIZE_SHRINK_CENTER
			h.add_child(q)
		var l := lb(s, 23, OSSO, null, true)
		v.add_child(l)
		_dica()
		await _escreve(l)
	_modal(false)
func escolha(tit: String, txt: String, ops: Array) -> int:
	while modal:
		await get_tree().process_frame
	_modal(true)
	_base(.88)
	var v := cx(true, 20)
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	raiz.add_child(v)
	for x in [[tit, 48, ft], [txt, 22, fx]]:
		var l := lb(x[0], x[1], OSSO, x[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	for i in ops.size():
		var b := bt(ops[i], func(): seguiu.emit(i), 380, true, true)
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		v.add_child(b)
	var r := -1
	while r < 0:
		r = await seguiu
	_modal(false)
	return r
