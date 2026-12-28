class_name GameMenu
extends CanvasLayer
## Menus: principal (sobre a cidade viva), pausa, opções, mapa, lojas com prévia 3D, guarda-roupa e telas de fim.

var root: Control
var page: Control
var shade: ColorRect
var fade: ColorRect
var load_l: Label
var sv: SubViewport
var turn: Node3D
var prev_car: MeshInstance3D
var prev_man: HumanBody
var prev_cam: Camera3D
var _drag := 0.0
var draft := {}
var _free := false
var _title := ""
var _back := Callable()
var _shop: Dictionary = {}
var _cat := ""

func _ready() -> void:
	layer = 10
	process_mode = PROCESS_MODE_ALWAYS
	shade = ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.0, 0.09, 0.55)
	shade.visible = false
	add_child(shade)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UI.theme
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	fade = ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color("0d0316")
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	load_l = UI.label("COSTA NEON", 54, UI.PINK, true)
	load_l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	load_l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	load_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fade.add_child(load_l)

func build_preview() -> void:
	sv = SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.size = Vector2i(560, 480)
	sv.msaa_3d = Viewport.MSAA_2X
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(sv)
	var we := WorldEnvironment.new()
	var en := Environment.new()
	en.background_mode = Environment.BG_COLOR
	en.background_color = Color(0, 0, 0, 0)
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(0.85, 0.75, 0.95)
	en.ambient_light_energy = 0.75
	we.environment = en
	sv.add_child(we)
	for q: Array in [[Vector3(-0.7, -0.8, 0.0), Color(1, 0.93, 0.85), 1.5], [Vector3(-0.2, 2.4, 0.0), Color(1.0, 0.35, 0.7), 0.7]]:
		var l := DirectionalLight3D.new()
		l.rotation = q[0]
		l.light_color = q[1]
		l.light_energy = q[2]
		l.shadow_enabled = false
		sv.add_child(l)
	turn = Node3D.new()
	turn.rotation.y = PI + 0.5
	sv.add_child(turn)
	prev_car = MeshInstance3D.new()
	turn.add_child(prev_car)
	prev_man = HumanBody.new()
	prev_man.make_accessories()
	turn.add_child(prev_man)
	prev_cam = Camera3D.new()
	prev_cam.fov = 32.0
	sv.add_child(prev_cam)

func _process(dt: float) -> void:
	if sv == null: return
	if sv.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
		turn.rotation.y += dt * 0.5 + _drag
		_drag = 0.0
		if prev_man.visible: prev_man.pose(dt, "move", 0.0)
	var on: bool = is_instance_valid(page) and page.visible
	shade.visible = on and G.state != G.S.MENU

func _input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		if G.state == G.S.PLAY: open_pause()
		elif G.state == G.S.PAUSE:
			if _back.is_valid(): _back.call()
			else: close()
		elif G.state == G.S.MENU and _back.is_valid(): _back.call()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("map"):
		if G.state == G.S.PLAY:
			_pause()
			open_map(close)
		elif G.state == G.S.PAUSE and _back == Callable(close): close()

func _pause() -> void:
	G.set_state(G.S.PAUSE)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close() -> void:
	_clear()
	get_tree().paused = false
	G.set_state(G.S.PLAY)
	G.main.capture()
	G.save_game()

func _clear() -> void:
	if is_instance_valid(page): page.queue_free()
	page = null
	_back = Callable()
	if sv: sv.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _new(back: Callable) -> Control:
	_clear()
	page = Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(page)
	_back = back
	return page

func _focus(c: Control) -> void:
	if not G.opt.touch: c.grab_focus.call_deferred()

func do_fade(to: float, t := 0.5) -> Tween:
	load_l.visible = false
	var tw := create_tween()
	tw.tween_property(fade, "color:a", to, t)
	return tw

# ---------------------------------------------------------------- principal
func open_main() -> void:
	var p := _new(Callable())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var g := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0.07, 0.0, 0.13, 0.9))
	gr.set_color(1, Color(0.07, 0.0, 0.13, 0.0))
	gt.gradient = gr
	gt.width = 128
	gt.height = 8
	g.texture = gt
	g.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	g.offset_right = 760
	g.stretch_mode = TextureRect.STRETCH_SCALE
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.add_child(g)
	var v := VBoxContainer.new()
	p.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.offset_left = 74
	var t := UI.label("COSTA", 92, UI.WHITE, true)
	t.add_theme_constant_override("line_spacing", -20)
	var t2 := UI.label("NEON", 118, UI.PINK, true)
	for l: Label in [t, t2]:
		l.add_theme_color_override("font_shadow_color", Color(0.1, 0.8, 0.95, 0.55))
		l.add_theme_constant_override("shadow_offset_x", 4)
		l.add_theme_constant_override("shadow_offset_y", 3)
		v.add_child(l)
	v.add_theme_constant_override("separation", 6)
	t2.add_theme_constant_override("line_spacing", 0)
	t.custom_minimum_size.y = 84
	t.clip_text = false
	t2.custom_minimum_size.y = 100
	v.add_child(UI.label("Sol, asfalto molhado e segredos no mar", 21, UI.DIM))
	var sp := Control.new()
	sp.custom_minimum_size.y = 14
	v.add_child(sp)
	var fresh: bool = G.missions_done.is_empty() and G.money == 250 and G.owned.is_empty()
	var b := UI.button("Jogar" if fresh else "Continuar", func() -> void: G.main.play(), 320)
	v.add_child(b)
	v.add_child(UI.button("Personagem", func() -> void: open_wardrobe("Personagem", true, open_main, true), 320))
	v.add_child(UI.button("Opções", func() -> void: open_options(open_main), 320))
	v.add_child(UI.button("Controles", func() -> void: open_controls(open_main), 320))
	if not fresh: v.add_child(UI.button("Novo jogo", func() -> void: _ask("Apagar todo o progresso e começar de novo?", func() -> void: G.main.new_game(), open_main), 320))
	if not OS.has_feature("web"): v.add_child(UI.button("Sair", func() -> void: G.save_game(); get_tree().quit(), 320))
	_focus(b)

func _ask(t: String, yes: Callable, no: Callable) -> void:
	var c := _panel("Tem certeza?", 560, no)
	c.add_child(UI.label(t, 20, UI.DIM))
	var h := HBoxContainer.new()
	c.add_child(h)
	h.add_child(UI.button("Sim, apagar", yes, 220))
	var n := UI.button("Cancelar", no, 220)
	h.add_child(n)
	_focus(n)

func _panel(title: String, w: float, back: Callable) -> VBoxContainer:
	var p := _new(back)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(cc)
	var pc := PanelContainer.new()
	pc.custom_minimum_size.x = w
	cc.add_child(pc)
	var v := VBoxContainer.new()
	pc.add_child(v)
	v.add_child(UI.label(title, 38, UI.PINK, true))
	return v

# ---------------------------------------------------------------- pausa
func open_pause() -> void:
	if G.state == G.S.DEAD: return
	_pause()
	var v := _panel("Pausa", 420, close)
	var b := UI.button("Voltar ao jogo", close)
	v.add_child(b)
	v.add_child(UI.button("Mapa", func() -> void: open_map(open_pause)))
	v.add_child(UI.button("Progresso", open_stats))
	v.add_child(UI.button("Opções", func() -> void: open_options(open_pause)))
	v.add_child(UI.button("Controles", func() -> void: open_controls(open_pause)))
	if G.missions.is_active(): v.add_child(UI.button("Abandonar missão", func() -> void: close(); G.missions.fail("Missão abandonada")))
	v.add_child(UI.button("Menu principal", func() -> void: G.main.to_menu()))
	_focus(b)

func open_stats() -> void:
	var v := _panel("Progresso", 620, open_pause)
	var s: Dictionary = G.stats
	var n := 0
	for m: Dictionary in Missions.INFO: if G.missions_done.has(m.id): n += 1
	for q: Array in [["Missões concluídas", "%d de %d" % [n, Missions.INFO.size()]], ["Segredos encontrados", "%d de %d" % [G.secrets.size(), G.secret_sys.total()]], ["Melhor corrida", "%.1f s" % G.best_race if G.best_race > 0.0 else "sem tempo"],
		["Veículos na garagem", "%d de %d vagas" % [G.garage.size(), G.places.slots()]], ["Veículos roubados", str(s.stolen)], ["Saltos longos", str(s.jumps)], ["Derrubados", str(s.kills)], ["Vezes preso", str(s.busted)], ["Vezes no hospital", str(s.wasted)]]:
		var h := HBoxContainer.new()
		var a := UI.label(q[0], 20, UI.DIM)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(UI.label(q[1], 20, UI.WHITE, true))
		v.add_child(h)
	var b := UI.button("Voltar", open_pause)
	v.add_child(b)
	_focus(b)

# ---------------------------------------------------------------- opções
func open_options(back: Callable) -> void:
	var v := _panel("Opções", 860, back)
	var mode := HBoxContainer.new()
	v.add_child(mode)
	for u: bool in [true, false]:
		var b := UI.button("Ultra Snapdragon 7s" if u else "Modo Leve", func() -> void: G.set_ultra(u); open_options(back), 405)
		b.toggle_mode = true
		b.button_pressed = G.ultra == u
		mode.add_child(b)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(820, 400)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(grid)
	_tog(grid, "Reflexos nas poças", "reflections")
	_tog(grid, "Brilho (glow)", "glow")
	_tog(grid, "Feixes de luz", "beams")
	_tog(grid, "Cor cinematográfica", "grade")
	_cyc(grid, "Sombras", "shadows", [0, 1, 2], ["Desligadas", "Simples", "Completas"])
	_cyc(grid, "Distância de blocos", "radius", [1, 2, 3, 4], ["120 m", "240 m", "360 m", "480 m"])
	_sld(grid, "Escala 3D", "scale", 0.5, 1.0, 0.05)
	_tog(grid, "Resolução dinâmica", "dynamic_res")
	_tog(grid, "Controles de toque", "touch")
	_tog(grid, "Contador de FPS e RAM", "show_fps")
	_sld(grid, "Sensibilidade", "sens", 0.3, 2.5, 0.05)
	_tog(grid, "Inverter eixo Y", "invert_y")
	_sld(grid, "Volume geral", "volume", 0.0, 1.0, 0.05)
	_sld(grid, "Volume da música", "music", 0.0, 1.0, 0.05)
	_sld(grid, "Minutos por dia", "day_minutes", 6.0, 60.0, 2.0)
	_tog(grid, "Vibração", "vibrate")
	var b := UI.button("Voltar", func() -> void: G.save_game(); back.call())
	v.add_child(b)
	_focus(b)

func _row(g: Container, t: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.custom_minimum_size = Vector2(380, 44)
	var l := UI.label(t, 18)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	g.add_child(h)
	return h

func _tog(g: Container, t: String, k: String) -> void:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = G.opt[k]
	b.text = "Sim" if G.opt[k] else "Não"
	b.custom_minimum_size = Vector2(130, 40)
	b.add_theme_font_size_override("font_size", 18)
	b.toggled.connect(func(on: bool) -> void:
		G.set_opt(k, on)
		b.text = "Sim" if on else "Não"
		Sfx.ui("click"))
	_row(g, t).add_child(b)

func _cyc(g: Container, t: String, k: String, vals: Array, names: Array) -> void:
	var b := Button.new()
	b.text = names[maxi(vals.find(G.opt[k]), 0)]
	b.custom_minimum_size = Vector2(130, 40)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(func() -> void:
		var i := (vals.find(G.opt[k]) + 1) % vals.size()
		G.set_opt(k, vals[i])
		b.text = names[i]
		Sfx.ui("click"))
	_row(g, t).add_child(b)

func _sld(g: Container, t: String, k: String, a: float, z: float, st: float) -> void:
	var s := HSlider.new()
	s.min_value = a
	s.max_value = z
	s.step = st
	s.value = G.opt[k]
	s.custom_minimum_size = Vector2(150, 40)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := UI.label("%.2f" % s.value if z < 5.0 else "%d" % int(s.value), 18, UI.CYAN, true)
	l.custom_minimum_size.x = 46
	s.value_changed.connect(func(v: float) -> void:
		G.set_opt(k, v)
		l.text = "%.2f" % v if z < 5.0 else "%d" % int(v))
	var h := _row(g, t)
	h.add_child(s)
	h.add_child(l)

func open_controls(back: Callable) -> void:
	var v := _panel("Controles", 900, back)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 24)
	v.add_child(g)
	for q: Array in [["W A S D", "Andar / dirigir"], ["Mouse", "Câmera"], ["Shift", "Correr"], ["Espaço", "Pular / freio de mão"], ["C ou Ctrl", "Agachar"], ["Botão direito", "Mirar"], ["Botão esquerdo", "Atirar / socar"], ["R", "Recarregar"], ["1 a 6 ou roda", "Trocar arma"], ["E ou F", "Entrar, sair, interagir"],
		["H", "Buzina ou sirene"], ["Q", "Trocar rádio"], ["L", "Faróis"], ["M ou Tab", "Mapa com GPS"], ["F1", "Controles de toque"], ["F2", "Ultra / Leve"], ["F3", "FPS e RAM"], ["Esc", "Pausa"]]:
		g.add_child(UI.label(q[0], 19, UI.CYAN, true))
		g.add_child(UI.label(q[1], 19))
	v.add_child(UI.label("No toque: joystick à esquerda, arraste à direita para olhar, botões mudam ao entrar em um veículo.", 17, UI.DIM))
	var b := UI.button("Voltar", back)
	v.add_child(b)
	_focus(b)

# ---------------------------------------------------------------- mapa
func open_map(back: Callable) -> void:
	var p := _new(back)
	var m := Control.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_child(m)
	m.draw.connect(func() -> void: _draw_map(m))
	m.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var r := _map_rect(m)
			if r.has_point(e.position):
				var w: Vector2 = (e.position - r.position) / r.size * (MAPR * 2.0) - Vector2(MAPR, MAPR)
				var wp := Vector3(w.x, 0, w.y)
				G.hud.waypoint = Vector3.INF if G.hud.waypoint != Vector3.INF and G.hud.waypoint.distance_to(wp) < 60.0 else wp
				Sfx.ui("click")
				m.queue_redraw())
	var b := UI.button("Voltar", back, 160)
	p.add_child(b)
	b.position = Vector2(24, 24)
	_focus(b)

func _map_rect(m: Control) -> Rect2:
	var s := minf(m.size.y - 40.0, m.size.x - 480.0)
	return Rect2(Vector2(m.size.x - s - 24.0, (m.size.y - s) * 0.5), Vector2(s, s))

func _draw_map(m: Control) -> void:
	var r := _map_rect(m)
	m.draw_rect(r.grow(4), UI.PINK)
	var px := 500.0 * (1500.0 - MAPR) / 3000.0
	m.draw_texture_rect_region(Radar.map_tex, r, Rect2(px, px, 500.0 - px * 2.0, 500.0 - px * 2.0))
	var to := func(w: Vector3) -> Vector2: return r.position + (Vector2(w.x, w.z) + Vector2(MAPR, MAPR)) / (MAPR * 2.0) * r.size
	for q: Array in [["Praia do Flamingo", 1060, -120], ["Centro Prisma", 60, -110], ["Porto Ferrugem", 0, 900], ["Jardim Tucano", -700, 260], ["Morro do Sussurro", -480, -480], ["Orla Flamingo", 800, 520], ["Parque das Garças", 480, -190], ["Farol", 905, -985]]:
		UI.text(m, to.call(Vector3(q[1], 0, q[2])) - Vector2(120, 0), q[0], 15, UI.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 240)
	if G.missions.route.size() > 1:
		var pts := PackedVector2Array()
		for q: Vector2 in G.missions.route: pts.append(to.call(Vector3(q.x, 0, q.y)))
		m.draw_polyline(pts, UI.CYAN, 3.0, true)
	var y := 120.0
	UI.text(m, Vector2(28, y), "COSTA NEON", 34, UI.PINK)
	for k: String in Places.ICON:
		y += 34
		m.draw_rect(Rect2(30, y - 13, 14, 14), Places.COLORS[k])
		UI.text(m, Vector2(56, y), Places.ICON[k].capitalize(), 19, UI.WHITE)
	y += 34
	m.draw_circle(Vector2(37, y - 6), 7, UI.GOLD)
	UI.text(m, Vector2(56, y), "Missão", 19, UI.WHITE)
	y += 34
	m.draw_circle(Vector2(37, y - 6), 7, UI.PINK)
	UI.text(m, Vector2(56, y), "Seu destino", 19, UI.WHITE)
	UI.text(m, Vector2(28, y + 50), "Toque no mapa para traçar rota.", 17, UI.DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, false)
	UI.text(m, Vector2(28, y + 74), "Toque de novo no destino para limpar.", 17, UI.DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, false)
	for e: Array in Places.LIST:
		var c: Vector2 = to.call(G.places.pos[e[1]])
		m.draw_rect(Rect2(c - Vector2(7, 7), Vector2(14, 14)), Color(0, 0, 0, 0.7))
		m.draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), Color.WHITE if G.owned.has(e[1]) else Places.COLORS[e[0]])
	for q: Dictionary in Missions.INFO:
		var c: Vector2 = to.call(q.pos)
		m.draw_circle(c, 9, Color(0, 0, 0, 0.7))
		m.draw_circle(c, 7, UI.GOLD if not G.missions_done.has(q.id) else Color(0.5, 0.8, 0.5))
		UI.text(m, c + Vector2(12, 5), q.nome, 14, UI.GOLD)
	if G.hud.waypoint != Vector3.INF:
		m.draw_circle(to.call(G.hud.waypoint), 9, Color.BLACK)
		m.draw_circle(to.call(G.hud.waypoint), 7, UI.PINK)
	var c: Vector2 = to.call(G.player.global_position)
	var h: float = G.player.vehicle.global_rotation.y if G.player.vehicle else G.player.vis.global_rotation.y
	var d := Vector2(0, -1).rotated(-h)
	var s := d.orthogonal()
	m.draw_colored_polygon(PackedVector2Array([c + d * 15, c - d * 10 + s * 10, c - d * 5, c - d * 10 - s * 10]), Color.WHITE)

# ---------------------------------------------------------------- lojas
func _preview_rect() -> TextureRect:
	var t := TextureRect.new()
	t.texture = sv.get_texture()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	t.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: _drag += e.relative.x * 0.012)
	return t

func _show_car(k: String, c: Color) -> void:
	prev_man.visible = false
	prev_car.visible = true
	prev_car.mesh = CarMesh.get_mesh(k)
	prev_car.set_instance_shader_parameter("paint", Color("0c1230") if CarMesh.SPECS[k].has("police") else c)
	prev_car.set_instance_shader_parameter("paint2", Color("f4f4f0"))
	var sp: Dictionary = CarMesh.SPECS[k]
	var d: float = maxf(sp.l * 1.62, 4.2) + 1.2
	prev_cam.look_at_from_position(Vector3(0, d * 0.30 + 0.4, d), Vector3(0, sp.get("roof", 1.4) * 0.42, 0))

func _show_man(s: Dictionary) -> void:
	prev_car.visible = false
	prev_man.visible = true
	prev_man.apply_style(s)
	prev_cam.look_at_from_position(Vector3(0, 1.25, 4.1), Vector3(0, 0.93, 0))

func _shell(title: String, back: Callable, lw := 620.0) -> Array: ## [coluna esquerda, coluna direita, rótulo de dinheiro]
	var p := _new(back)
	var mg := MarginContainer.new()
	mg.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k: String in ["left", "right", "top", "bottom"]: mg.add_theme_constant_override("margin_" + k, 28)
	p.add_child(mg)
	var pc := PanelContainer.new()
	mg.add_child(pc)
	var v := VBoxContainer.new()
	pc.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	var tl := UI.label(title, 38, UI.PINK, true)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tl)
	var ml := UI.label("$" + Hud.fmt(G.money), 28, Color("8df0a0"), true)
	top.add_child(ml)
	top.add_child(UI.button("Fechar", back, 130))
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var l := VBoxContainer.new()
	l.custom_minimum_size.x = lw
	h.add_child(l)
	var r := VBoxContainer.new()
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(r)
	return [l, r, ml]

func open_shop(title: String, pages: Dictionary, refresh: Callable) -> void:
	_pause()
	if title != _title:
		_cat = ""
		turn.rotation.y = PI + 0.6
	_title = title
	if not pages.has(_cat): # nomes com contagem mudam; mantém a aba de mesmo prefixo
		var pre := _cat.get_slice(" ", 0)
		_cat = pages.keys()[0]
		for k: String in pages: if pre != "" and k.begins_with(pre): _cat = k
	var c := _shell(title, close)
	var tabs := HFlowContainer.new()
	c[0].add_child(tabs)
	for k: String in pages:
		var b := UI.button(k, func() -> void: _cat = k; open_shop(title, pages, refresh))
		b.toggle_mode = true
		b.button_pressed = k == _cat
		b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size.y = 38
		tabs.add_child(b)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	c[0].add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	var pv := _preview_rect()
	c[1].add_child(pv)
	var nm := UI.label("", 30, UI.WHITE, true)
	var ds := UI.label("", 18, UI.DIM)
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var buy := UI.button("Comprar", func() -> void: pass)
	buy.custom_minimum_size.y = 58
	c[1].add_child(nm)
	c[1].add_child(ds)
	c[1].add_child(buy)
	var sel := {it = {}}
	var pick := func(it: Dictionary) -> void:
		sel.it = it
		nm.text = it.nome
		ds.text = it.desc
		buy.text = "Comprar  $" + Hud.fmt(it.preco) if it.preco > 0 else "Confirmar"
		buy.disabled = it.preco > G.money
		if it.preview is Dictionary:
			pv.visible = true
			sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			_show_car(it.preview.car, it.preview.cor)
		else:
			pv.visible = true
			sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			_show_man(G.style)
	buy.pressed.connect(func() -> void: _buy(sel.it, title, pages, refresh, c[2]))
	var first: Button = null
	for it: Dictionary in pages[_cat]:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 46
		b.text = it.nome
		b.add_theme_font_size_override("font_size", 19)
		var pr := UI.label(it.tag if it.tag != "" else ("$" + Hud.fmt(it.preco) if it.preco > 0 else ""), 19, UI.CYAN if it.tag != "" else (Color("8df0a0") if it.preco <= G.money else Color("ff7a7a")), true)
		pr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pr.offset_right = -16
		pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(pr)
		b.pressed.connect(func() -> void: Sfx.ui("click"); pick.call(it))
		b.focus_entered.connect(func() -> void: pick.call(it))
		list.add_child(b)
		if first == null: first = b
	if first:
		pick.call(pages[_cat][0])
		_focus(first)
	else:
		list.add_child(UI.label("Nada por aqui ainda.", 20, UI.DIM))
		buy.disabled = true

func _buy(it: Dictionary, title: String, pages: Dictionary, refresh: Callable, ml: Label) -> void:
	if it.is_empty(): return
	if G.money < it.preco:
		Sfx.ui("empty")
		return
	var pg := page
	if not (it.act as Callable).call(): return
	if it.preco > 0:
		G.add_money(-it.preco)
		Sfx.ui("cash")
	G.save_game()
	if page != pg or G.state != G.S.PAUSE: return # a ação trocou de tela
	ml.text = "$" + Hud.fmt(G.money)
	if refresh.is_valid(): refresh.call()
	else: open_shop(title, pages, refresh)

# ---------------------------------------------------------------- guarda-roupa
const MAPR := 1240.0 ## meia extensão mostrada no mapa (m)
const PAL_CLOTH: Array[Color] = [Color("ff3d7f"), Color("ff8a3d"), Color("ffd24a"), Color("35c46a"), Color("19c8c4"), Color("2a63e8"), Color("6a35d6"), Color("f2f0ea"), Color("8b8f98"), Color("1b1c22"), Color("7a1f2c"), Color("1d2740"), Color("c9a06a"), Color("ffb6d3")]
const PRICE := {corpo = 0, pele = 0, porte = 0, cabelo = 80, estampa = 180, manga = 60, camisa = 60, camisa2 = 40, bermuda = 90, calca = 70, tenis = 150, chapeu = 220, oculos = 160, costas = 600, cor_acc = 40}

func open_wardrobe(title: String, free: bool, back := Callable(), body := false) -> void:
	if G.state == G.S.PLAY: _pause()
	draft = G.style.duplicate()
	turn.rotation.y = PI - 0.4
	_free = free
	_wardrobe(title, back if back.is_valid() else close, body)

func _cost() -> int:
	if _free: return 0
	var n := 0
	for k: String in PRICE: if draft[k] != G.style[k]: n += PRICE[k]
	return n

func _wardrobe(title: String, back: Callable, body: bool) -> void:
	var c := _shell(title, back, 640)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	c[0].add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	c[1].add_child(_preview_rect())
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var buy := Button.new()
	buy.custom_minimum_size.y = 58
	var upd := func() -> void:
		_show_man(draft)
		var v := _cost()
		buy.text = "Vestir" if v == 0 else "Comprar visual  $" + Hud.fmt(v)
		buy.disabled = v > G.money
	_opt_row(list, "Corpo", "corpo", ["Masculino", "Feminino"], upd)
	_col_row(list, "Pele", "pele", HumanBody.SKINS, upd)
	_sld_row(list, "Porte físico", "porte", upd)
	_col_row(list, "Cabelo", "cabelo", HumanBody.HAIRS, upd)
	_opt_row(list, "Camisa", "estampa", HumanBody.PATTERNS, upd)
	_opt_row(list, "Mangas", "manga", HumanBody.SLEEVES, upd)
	_col_row(list, "Cor principal", "camisa", PAL_CLOTH, upd)
	_col_row(list, "Cor secundária", "camisa2", PAL_CLOTH, upd)
	_opt_row(list, "Parte de baixo", "bermuda", ["Calça", "Bermuda"], upd)
	_col_row(list, "Cor da calça", "calca", PAL_CLOTH, upd)
	_col_row(list, "Tênis", "tenis", PAL_CLOTH, upd)
	if not body:
		_opt_row(list, "Cabeça", "chapeu", HumanBody.HATS, upd)
		_opt_row(list, "Óculos", "oculos", HumanBody.GLASSES, upd)
		_opt_row(list, "Costas e pescoço", "costas", HumanBody.BACKS, upd)
		_col_row(list, "Cor do acessório", "cor_acc", PAL_CLOTH, upd)
	else: list.add_child(UI.label("Chapéus, óculos e acessórios: nas lojas de roupa da cidade.", 17, UI.DIM))
	buy.pressed.connect(func() -> void:
		var v := _cost()
		if v > G.money: return
		if v > 0: G.add_money(-v)
		G.style = draft.duplicate()
		G.player.apply_look()
		Sfx.ui("pickup")
		G.save_game()
		back.call())
	c[1].add_child(buy)
	upd.call()
	_focus(buy)

func _opt_row(p: Container, t: String, k: String, names: Array, upd: Callable) -> void:
	var h := _row(p, t)
	var l := UI.label(names[draft[k]], 19, UI.CYAN, true)
	l.custom_minimum_size.x = 170
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ch := func(d: int) -> void:
		draft[k] = posmod(draft[k] + d, names.size())
		l.text = names[draft[k]]
		upd.call()
	h.add_child(UI.button("<", ch.bind(-1), 52))
	h.add_child(l)
	h.add_child(UI.button(">", ch.bind(1), 52))

func _col_row(p: Container, t: String, k: String, cols: Array, upd: Callable) -> void:
	var h := _row(p, t)
	var fl := HFlowContainer.new()
	fl.custom_minimum_size.x = 390
	fl.add_theme_constant_override("h_separation", 6)
	fl.add_theme_constant_override("v_separation", 6)
	h.add_child(fl)
	var bs: Array[Button] = []
	for c: Color in cols:
		var b := Button.new()
		b.custom_minimum_size = Vector2(46, 36)
		for st: String in ["normal", "hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(st, UI.box(c, 6, Color.WHITE if st.ends_with("pressed") else Color(1, 1, 1, 0.25), 3 if st.ends_with("pressed") else 1, 0))
		b.toggle_mode = true
		b.button_pressed = c.is_equal_approx(draft[k])
		bs.append(b)
		b.pressed.connect(func() -> void:
			for o in bs: o.button_pressed = o == b
			draft[k] = c
			Sfx.ui("click")
			upd.call())
		fl.add_child(b)

func _sld_row(p: Container, t: String, k: String, upd: Callable) -> void:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = draft[k]
	s.custom_minimum_size = Vector2(290, 40)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(v: float) -> void: draft[k] = v; upd.call())
	_row(p, t).add_child(s)

# ---------------------------------------------------------------- fim
func open_down(kind: String, cost: int) -> void:
	var p := _new(Callable())
	var v := VBoxContainer.new()
	p.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	var a := UI.label("APAGOU" if kind == "wasted" else "PRESO", 110, Color("ff4a5e") if kind == "wasted" else Color("5aa8ff"), true)
	var b := UI.label(("Conta do hospital: $%s" if kind == "wasted" else "Fiança: $%s") % Hud.fmt(cost), 24)
	for l: Label in [a, b]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
