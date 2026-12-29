class_name Hud
extends CanvasLayer
## HUD em jogo: radar, vida/colete, dinheiro, procurado, arma, velocímetro, objetivo, avisos, mira, vinheta e botões de modo/pausa.

var root: Control
var paint: Control
var radar: Radar
var vig: ColorRect
var mode_b: Button
var pause_b: Button
var fps_l: Label
var waypoint := Vector3.INF
var _prompt := ""
var _obj := ""
var _title := ""
var _sub := ""
var _tt := 0.0
var _hint := ""
var _ht := 0.0
var _big := ""
var _bt := 0.0
var _hurt := 0.0
var _hitm := 0.0
var _kill := false
var _dm := 0
var _dmt := 0.0
var _shown := 0.0
var _ft := 0.0
var _zone := ""
var _zt := 0.0
var _ct := 0.0
var _draw_t := 0.0

static func fmt(v: int) -> String:
	var s := str(absi(v))
	var o := ""
	while s.length() > 3:
		o = "." + s.right(3) + o
		s = s.left(-3)
	return ("-" if v < 0 else "") + s + o

func _ready() -> void:
	layer = 5
	process_mode = PROCESS_MODE_ALWAYS
	vig = ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = load("res://shaders/vignette.gdshader")
	vig.material = vm
	add_child(vig)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UI.theme
	add_child(root)
	radar = Radar.new()
	root.add_child(radar)
	radar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	radar.offset_left = 26; radar.offset_top = -242; radar.offset_right = 218; radar.offset_bottom = -50
	paint = Control.new()
	paint.set_anchors_preset(Control.PRESET_FULL_RECT)
	paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paint.draw.connect(_paint)
	root.add_child(paint)
	var hb := HBoxContainer.new()
	root.add_child(hb)
	hb.position = Vector2(24, 18)
	pause_b = UI.button("II", func() -> void: G.menu.open_pause(), 48)
	mode_b = UI.button("ULTRA", func() -> void: G.set_ultra(not G.ultra), 96)
	for b: Button in [pause_b, mode_b]:
		b.focus_mode = Control.FOCUS_NONE
		hb.add_child(b)
	fps_l = UI.label("", 16, UI.CYAN, true)
	hb.add_child(fps_l)
	G.notice.connect(func(t: String, s: String) -> void: _title = t; _sub = s; _tt = 4.0)
	G.hint.connect(func(t: String) -> void: _hint = t; _ht = 6.0)
	G.money_changed.connect(func(_v: int, d: int) -> void:
		_dm = _dm + d if _dmt > 0.0 else d
		_dmt = 2.6)
	G.state_changed.connect(_state)
	G.quality_changed.connect(_quality)
	_shown = G.money
	_quality()
	_state()

func _quality() -> void:
	mode_b.text = "ULTRA" if G.ultra else "LEVE"
	(vig.material as ShaderMaterial).set_shader_parameter("amount", 0.36 if G.opt.grade else 0.0)
	fps_l.visible = G.opt.show_fps

func _state() -> void:
	root.visible = G.state == G.S.PLAY or G.state == G.S.DEAD
	vig.visible = G.state != G.S.PAUSE

func prompt(t: String) -> void: _prompt = t
func objective(t: String) -> void: _obj = t
func big(t: String) -> void: _big = t; _bt = 1.6
func hurt_flash(k: float) -> void: _hurt = maxf(_hurt, k)
func hitmark(killed: bool) -> void: _hitm = 0.22; _kill = killed
func car_name() -> void: _ct = 3.0

func _process(dt: float) -> void:
	if not root.visible: return
	for b: String in ["_tt", "_ht", "_bt", "_hitm", "_dmt", "_zt", "_ct"]: set(b, maxf(get(b) - dt, 0.0))
	_hurt = maxf(_hurt - dt * 1.6, 0.0)
	var low: float = clampf((35.0 - G.player.hp) / 60.0, 0.0, 0.5)
	(vig.material as ShaderMaterial).set_shader_parameter("hurt", maxf(_hurt * 0.8, low))
	vig.visible = G.opt.grade or _hurt > 0.0 or low > 0.0
	_shown = lerpf(_shown, G.money, minf(dt * 8.0, 1.0)) if absf(_shown - G.money) > 1.0 else float(G.money)
	_ft -= dt
	if _ft <= 0.0:
		_ft = 0.5
		if G.opt.show_fps:
			fps_l.text = "%d FPS  %d draws  %.0f MB RAM  %.0f MB VRAM" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), OS.get_static_memory_usage() / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0]
		var z: String = MapData.place(Vector2(G.player.global_position.x, G.player.global_position.z))
		if z != _zone:
			_zone = z
			_zt = 4.0
	_draw_t -= dt
	if _draw_t <= 0.0:
		_draw_t = 0.03
		paint.queue_redraw()

func _bar(p: Vector2, w: float, k: float, c: Color) -> void:
	paint.draw_rect(Rect2(p, Vector2(w, 9)), Color(0.05, 0.0, 0.08, 0.7))
	paint.draw_rect(Rect2(p + Vector2(1, 1), Vector2((w - 2) * clampf(k, 0.0, 1.0), 7)), c)

func _paint() -> void:
	var s := paint.size
	var pl: Player = G.player
	var R := HORIZONTAL_ALIGNMENT_RIGHT
	var C := HORIZONTAL_ALIGNMENT_CENTER
	var touch: bool = G.touch_ui and G.touch_ui.visible
	# vida e colete sob o radar
	_bar(Vector2(28, s.y - 40), 188, pl.hp / 100.0, Color("5fe07a") if pl.hp > 35.0 else Color("ff4545"))
	if pl.armor > 0.0: _bar(Vector2(28, s.y - 28), 188, pl.armor / 100.0, Color("4db7ff"))
	# canto superior direito
	var x := s.x - 28.0
	UI.text(paint, Vector2(x - 300, 48), "$" + fmt(int(_shown)), 34, Color("8df0a0"), R, 300)
	if _dmt > 0.0 and _dm != 0: UI.text(paint, Vector2(x - 300, 76), ("+$" if _dm > 0 else "-$") + fmt(absi(_dm)), 20, Color(0.6, 1, 0.65, minf(_dmt, 1.0)) if _dm > 0 else Color(1, 0.4, 0.4, minf(_dmt, 1.0)), R, 300)
	UI.text(paint, Vector2(x - 460, 44), G.sky.clock(), 20, UI.DIM, R, 260)
	var pol: Police = G.police
	if pol.stars > 0:
		for i in 5:
			var on := i < pol.stars
			var c := UI.GOLD if on else Color(0.1, 0.05, 0.12, 0.55)
			if on and not pol.seen and fmod(G.time, 0.7) < 0.35: c = Color(1, 1, 1, 0.45)
			UI.star(paint, Vector2(x - 14 - (4 - i) * 32, 100), 16, Color(0, 0, 0, 0.6))
			UI.star(paint, Vector2(x - 14 - (4 - i) * 32, 100), 13, c)
		if not pol.seen:
			_bar(Vector2(x - 158, 122), 158, pol.cool / pol.cool_max, UI.CYAN)
			UI.text(paint, Vector2(x - 300, 150), "DESPISTANDO", 14, UI.CYAN, R, 300)
	# arma
	var w := pl.weapons
	if not pl.vehicle or w.drive_by():
		var wy := 186.0 if pol.stars > 0 else 108.0
		UI.text(paint, Vector2(x - 300, wy), w.w().nome, 18, UI.DIM, R, 300)
		if w.w().mag > 0: UI.text(paint, Vector2(x - 300, wy + 30), "%d / %s" % [w.clip[w.cur], str(w.res[w.cur]) if w.w().max < 9999 else "∞"] if w.reloading <= 0.0 else "RECARREGANDO", 26 if w.reloading <= 0.0 else 18, UI.WHITE if w.clip[w.cur] > 0 else Color("ff5a5a"), R, 300)
	# painel de voo ou velocímetro
	if pl.vehicle and pl.vehicle.is_air:
		_voo(Vector2(s.x - 196, s.y - 112) if not touch else Vector2(s.x * 0.5, s.y - 92), pl.vehicle)
		if _ct > 0.0: UI.text(paint, Vector2(s.x - 440, s.y - 232) if not touch else Vector2(s.x * 0.5 - 210, s.y - 206), pl.vehicle.spec.nome, 24, Color(1, 1, 1, minf(_ct, 1.0)), C if touch else R, 420)
	elif pl.vehicle:
		var v := pl.vehicle
		var c := Vector2(s.x - 120, s.y - 110) if not touch else Vector2(s.x * 0.5, s.y - 84)
		var top: float = v.spec.top * 3.6 * 1.1
		var k := clampf(v.speed_kmh() / top, 0.0, 1.0)
		paint.draw_arc(c, 66, PI * 0.75, PI * 2.25, 40, Color(0.06, 0.01, 0.1, 0.65), 13.0, true)
		if k > 0.01: paint.draw_arc(c, 66, PI * 0.75, PI * 0.75 + PI * 1.5 * k, 40, UI.CYAN.lerp(UI.PINK, k), 8.0, true)
		if not v.is_boat: # conta-giros e marcha
			var q := clampf(v.rpm, 0.0, 1.0)
			paint.draw_arc(c, 80, PI * 0.75, PI * 2.25, 40, Color(0.06, 0.01, 0.1, 0.55), 6.0, true)
			paint.draw_arc(c, 80, PI * 0.75, PI * 0.75 + PI * 1.5 * maxf(q, 0.01), 40, Color(1, 1, 1, 0.75) if q < 0.86 else Color("ff4545"), 4.0, true)
			UI.text(paint, c + Vector2(-60, -30), "R" if v.fwd_speed < -0.8 else ("E" if v.gears == 1 else ("N" if v.speed_kmh() < 1.0 and v.throttle == 0.0 else str(v.gear))), 20, UI.GOLD, C, 120)
		UI.text(paint, c + Vector2(-60, 12), str(int(v.speed_kmh())), 44, UI.WHITE, C, 120)
		UI.text(paint, c + Vector2(-60, 34), "nós" if v.is_boat else "km/h", 16, UI.DIM, C, 120)
		_bar(c + Vector2(-42, 56), 84, v.hp / 100.0, Color("ffb13d") if v.hp > 30.0 else Color("ff4545"))
		if _ct > 0.0: UI.text(paint, c + Vector2(-260, -84), v.spec.nome, 24, Color(1, 1, 1, minf(_ct, 1.0)), C if touch else R, 520 if touch else 350)
	# objetivo e tempo
	var ms: Missions = G.missions
	if _obj != "":
		UI.text(paint, Vector2(s.x * 0.5 - 420, s.y - 34 if not (touch and pl.vehicle) else 178.0), _obj, 23, UI.GOLD, C, 840)
	if ms.time_left > 0.0:
		var tc := UI.WHITE if ms.time_left > 12.0 else Color("ff5050")
		UI.text(paint, Vector2(s.x * 0.5 - 150, 56), "%d:%04.1f" % [int(ms.time_left / 60.0), fmod(ms.time_left, 60.0)], 40, tc, C, 300)
	if ms.target != Vector3.INF and ms.is_active():
		UI.text(paint, Vector2(28, s.y - 252), "%d m" % int(pl.global_position.distance_to(ms.target)), 18, UI.CYAN)
	if _zt > 0.0: UI.text(paint, Vector2(236, s.y - 34), _zone, 22, Color(1, 0.8, 0.9, minf(_zt, 1.0)))
	if _prompt != "":
		var key := "" if touch else "E  "
		var tw := UI.fb.get_string_size(key + _prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 36
		var pr := Rect2(s.x * 0.5 - tw * 0.5, s.y * 0.70, tw, 42)
		paint.draw_style_box(_pbox, pr)
		paint.draw_string(UI.fb, pr.position + Vector2(18, 29), key + _prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UI.WHITE)
	if _ht > 0.0: UI.text(paint, Vector2(s.x * 0.5 - 460, s.y * 0.30 + 96), _hint, 20, Color(1, 1, 1, minf(_ht, 1.0)), C, 920, false)
	if _tt > 0.0:
		var a := minf(_tt, 1.0) * minf((4.0 - _tt) * 5.0, 1.0)
		UI.text(paint, Vector2(s.x * 0.5 - 500, s.y * 0.30 + 24), _title, 52, Color(UI.PINK.lightened(0.15), a), C, 1000)
		UI.text(paint, Vector2(s.x * 0.5 - 500, s.y * 0.30 + 56), _sub, 23, Color(UI.WHITE, a), C, 1000)
	if _bt > 0.0: UI.text(paint, Vector2(s.x * 0.5 - 500, s.y * 0.48), _big, 84, Color(1, 0.9, 0.5, minf(_bt * 2.0, 1.0)), C, 1000)
	# mira
	var c := s * 0.5
	if (pl.aiming or (touch and not pl.vehicle and w.w().mag > 0)) and not pl.dead:
		if pl.aiming and w.w().get("zoom", 50.0) < 25.0 and pl.cam.fov < 32.0: _scope(c, s)
		var g := 6.0 + w.bloom * 5.0
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			paint.draw_line(c + d * g, c + d * (g + 9.0), Color(0, 0, 0, 0.5), 4.0)
			paint.draw_line(c + d * g, c + d * (g + 9.0), Color.WHITE, 2.0)
		paint.draw_circle(c, 1.6, Color.WHITE)
	if _hitm > 0.0:
		for q in 4:
			var d := Vector2.from_angle(PI * 0.25 + q * PI * 0.5)
			paint.draw_line(c + d * 9.0, c + d * 19.0, Color("ff4040") if _kill else Color.WHITE, 3.0)

const ROSA: Array[String] = ["N", "NE", "L", "SE", "S", "SO", "O", "NO"]

## instrumentos de voo: horizonte artificial entre a velocidade (com a faixa de estol) e a altitude, manete, trem, proa,
## avisos, mira dos armados e a pista mais próxima com o farol de rampa (2 brancas e 2 vermelhas = na medida)
func _voo(c: Vector2, v: Vehicle) -> void:
	var o := v.voo
	var heli: bool = v.spec.has("heli")
	var b := v.global_basis.orthonormalized()
	var V := v.linear_velocity
	var sp := V.length()
	var top: float = v.spec.top * 1.1
	var r := 56.0
	var C := HORIZONTAL_ALIGNMENT_CENTER
	var esc := Color(0.05, 0.02, 0.09, 0.72)
	paint.draw_style_box(_pbox, Rect2(c - Vector2(172, r + 14), Vector2(344, r * 2.0 + 30)))
	# horizonte
	var up := Vector2(b.x.y, -b.y.y)
	up = up.normalized() if up.length() > 0.02 else Vector2(0, -1)
	var pit := asin(clampf(-b.z.y, -1.0, 1.0))
	var h := clampf(pit * r / 0.62, -r * 0.9, r * 0.9)
	var a0 := acos(clampf(-h / r, -1.0, 1.0))
	for k in 2:
		var ax := up if k == 0 else -up
		var ab := a0 if k == 0 else PI - a0
		var pts := PackedVector2Array()
		for i in 25: pts.append(c + ax.rotated(lerpf(-ab, ab, i / 24.0)) * r)
		paint.draw_colored_polygon(pts, Color("2f86d8") if k == 0 else Color("7a4a26"))
	var sd := Vector2(-up.y, up.x)
	var hc := c - up * h
	var mw := sqrt(maxf(r * r - h * h, 0.0))
	paint.draw_line(hc - sd * mw, hc + sd * mw, Color.WHITE, 2.0, true)
	for g: int in [-30, -20, -10, 10, 20, 30]:
		var q := hc + up * deg_to_rad(g) * r / 0.62
		if q.distance_to(c) < r - 14.0: paint.draw_line(q - sd * (7.0 if absi(g) % 20 != 0 else 12.0), q + sd * (7.0 if absi(g) % 20 != 0 else 12.0), Color(1, 1, 1, 0.75), 1.5, true)
	paint.draw_arc(c, r + 1.0, 0, TAU, 48, Color(0.02, 0.01, 0.04, 0.9), 5.0, true)
	paint.draw_colored_polygon(PackedVector2Array([c + up * (r - 1.0), c + up * (r - 12.0) + sd * 5.0, c + up * (r - 12.0) - sd * 5.0]), Color.WHITE)
	for g: float in [-1.0, 1.0]:
		paint.draw_line(c + Vector2(g * 12, 0), c + Vector2(g * 32, 0), UI.GOLD, 4.0, true)
		paint.draw_line(c + Vector2(g * 12, 0), c + Vector2(g * 12, 6), UI.GOLD, 4.0, true)
	paint.draw_circle(c, 2.6, UI.GOLD)
	# velocidade à esquerda, com a faixa de estol
	var ty := c.y - r
	var bx := c.x - r - 20.0
	paint.draw_rect(Rect2(bx, ty, 9, r * 2.0), esc)
	var kv := clampf(sp / top, 0.0, 1.0)
	paint.draw_rect(Rect2(bx, ty + r * 2.0 * (1.0 - kv), 9, r * 2.0 * kv), UI.CYAN.lerp(UI.PINK, kv))
	if not heli:
		var ke: float = clampf(float(v.spec.voo[0]) / top, 0.0, 1.0)
		paint.draw_rect(Rect2(bx - 3, ty + r * 2.0 * (1.0 - ke), 3, r * 2.0 * ke), Color("ff4545"))
	UI.text(paint, Vector2(c.x - 164, c.y + 2), str(int(sp * 3.6)), 30, UI.WHITE if heli or o.solo or sp > float(v.spec.voo[0]) * 1.1 else Color("ff6a5a"), C, 84)
	UI.text(paint, Vector2(c.x - 164, c.y + 20), "km/h", 14, UI.DIM, C, 84)
	# altitude e subida à direita
	var alt := maxf(v.global_position.y, 0.0)
	UI.text(paint, Vector2(c.x + r + 14, c.y + 2), fmt(int(alt)), 30, UI.WHITE, C, 94)
	UI.text(paint, Vector2(c.x + r + 14, c.y + 20), "m", 14, UI.DIM, C, 94)
	var vy := clampf(V.y / 20.0, -1.0, 1.0)
	var ex := c.x + r + 11.0
	paint.draw_rect(Rect2(ex, ty, 5, r * 2.0), esc)
	paint.draw_rect(Rect2(ex, c.y - maxf(vy, 0.0) * r, 5, absf(vy) * r), Color("5fe07a") if vy > 0.0 else Color("ffb13d"))
	UI.text(paint, Vector2(c.x + r + 14, c.y + 46), "%+.0f m/s" % V.y if absf(V.y) > 0.5 else "nivelado", 14, UI.DIM, C, 94)
	# manete, trem e casco
	if not heli:
		paint.draw_rect(Rect2(c.x - 162, c.y + 34, 80, 8), esc)
		paint.draw_rect(Rect2(c.x - 162, c.y + 34, 80.0 * o.gas, 8), UI.GOLD if o.fogo < 0.1 else Color("ff7a2a"))
		UI.text(paint, Vector2(c.x - 164, c.y + 58), "motor %d%%" % roundi(o.gas * 100.0), 13, UI.DIM, C, 84)
	else: UI.text(paint, Vector2(c.x - 164, c.y + 46), "rotor %d%%" % roundi(v.spool * 100.0), 14, UI.DIM, C, 84)
	if not v.kind in Voo.FIXO and v.kind != "hidro": UI.text(paint, Vector2(c.x + r + 14, c.y - 34), "TREM", 13, Color("5fe07a") if o.trem < 0.05 else (UI.GOLD if o.trem < 0.95 else Color(1, 1, 1, 0.25)), C, 94)
	if o.carga > 2.4: UI.text(paint, Vector2(c.x - 164, c.y - 34), "%.1f g" % o.carga, 14, UI.GOLD if o.carga < 6.0 else Color("ff5a5a"), C, 84)
	_bar(Vector2(c.x - 42, c.y + r + 5), 84, v.hp / 100.0, Color("ffb13d") if v.hp > 30.0 else Color("ff4545"))
	var pr := fposmod(atan2(-b.z.x, b.z.z), TAU) # 0 = norte (-Z), cresce para leste
	UI.text(paint, Vector2(c.x - 60, c.y - r - 24), "%s %03d°" % [ROSA[roundi(pr / TAU * 8.0) % 8], roundi(rad_to_deg(pr)) % 360], 16, UI.CYAN, C, 120)
	var s := paint.size
	if o.aviso != "" and fmod(G.time, 0.5) < 0.34: UI.text(paint, Vector2(s.x * 0.5 - 400, s.y * 0.30), o.aviso, 34, UI.GOLD if o.aviso.begins_with("PUXE") else Color("ff4d4d"), C, 800)
	if G.player.cam_mode > 2: return
	if v.spec.has("armed") and not heli and not o.solo:
		var m := v.global_position - v.global_basis.z * 700.0
		if not G.cam.is_position_behind(m):
			var q := G.cam.unproject_position(m)
			paint.draw_arc(q, 15.0, 0, TAU, 28, Color(0.5, 1.0, 0.6, 0.85), 2.0, true)
			paint.draw_circle(q, 2.0, Color(0.5, 1.0, 0.6, 0.95))
	if not o.solo and o.alt > 20.0: _pista(v)

func _pista(v: Vehicle) -> void:
	var p := v.global_position
	var id := Voo.aeroporto(p)
	var a: Dictionary = Terra.airs[id]
	var f := Vector2(-v.global_basis.z.x, -v.global_basis.z.z).normalized()
	var e: Dictionary = {}
	for q: Dictionary in Voo.cabeceiras(id):
		var d := Vector2(q.p.x - p.x, q.p.z - p.z)
		if d.dot(q.d) > 60.0 and f.dot(q.d) > 0.55 and absf(d.cross(q.d)) < 240.0 + d.length() * 0.25: e = q
	var alvo: Vector3 = e.p if not e.is_empty() else Vector3(a.r.get_center().x, float(a.y) + 12.0, a.r.get_center().y)
	var d := alvo.distance_to(p)
	if d > 16000.0 or G.cam.is_position_behind(alvo): return
	var q := G.cam.unproject_position(alvo) - Vector2(0, 26)
	if not Rect2(Vector2.ZERO, paint.size).grow(-40.0).has_point(q): return
	var k := clampf((d - 250.0) / 300.0, 0.0, 1.0)
	if k <= 0.0: return
	UI.plane_icon(paint, q, 8.0, 0.0, Color(UI.CYAN, k))
	UI.text(paint, q + Vector2(-160, -16), "%s  %s" % [String(a.nome).trim_prefix("Aeroporto "), ("%.1f km" % (d / 1000.0)).replace(".", ",") if d > 950.0 else "%d m" % (int(d / 10.0) * 10)], 15, Color(1, 1, 1, k), HORIZONTAL_ALIGNMENT_CENTER, 320)
	if e.is_empty() or d > 7000.0 or v.spec.has("heli"): return
	var ang := rad_to_deg(atan2(p.y - alvo.y, Vector2(alvo.x - p.x, alvo.z - p.z).length() + 150.0))
	for i in 4:
		var branca: bool = ang > [2.6, 3.4, 4.6, 6.2][3 - i]
		paint.draw_circle(q + Vector2(-24 + i * 16, -44), 6.5, Color(0, 0, 0, 0.6 * k))
		paint.draw_circle(q + Vector2(-24 + i * 16, -44), 5.0, Color(1, 1, 1, k) if branca else Color(1, 0.2, 0.2, k))

## luneta: moldura preta com retículo
func _scope(c: Vector2, s: Vector2) -> void:
	var r := s.y * 0.44
	paint.draw_arc(c, r + s.x * 0.5, 0, TAU, 96, Color.BLACK, s.x, false)
	paint.draw_arc(c, r, 0, TAU, 96, Color(0.02, 0.02, 0.03), 10.0, true)
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		paint.draw_line(c + d * 22.0, c + d * r, Color(0, 0, 0, 0.85), 2.0)
		paint.draw_line(c + d * r * 0.5, c + d * r, Color(0, 0, 0, 0.9), 5.0)
	for k in range(1, 5): paint.draw_line(c + Vector2(-7, k * 26), c + Vector2(7, k * 26), Color(0, 0, 0, 0.8), 2.0)
	UI.text(paint, c + Vector2(r * 0.42, r * 0.5), "%d m" % int(G.player.weapons._aim_point(900.0).distance_to(G.player.global_position)), 18, Color(1, 0.25, 0.2))

var _pbox := UI.box(Color(0.10, 0.03, 0.16, 0.85), 8, Color(1, 0.35, 0.65, 0.8), 2)
