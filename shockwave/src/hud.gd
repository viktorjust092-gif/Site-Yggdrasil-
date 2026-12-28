extends Control
## HUD desenhado + controles de toque.
const BR := Color(.86, .64, .34)
const CY := Color(.42, .92, .92)
const INK := Color(.03, .06, .08, .72)
const RD := Color(.95, .34, .26)
var world
var menus
var F: Font
var F6: Font
var FT: Font
var radios: Array = []
var cur_radio := []
var r_t := 0.0
var toasts: Array = []
var ban := ["", ""]
var ban_t := 0.0
var hm := 0.0
var hm_c := false
var hurts: Array = []
var boss = null
var boss_v := 0.0
var dead_ := false
var dead_t := 0.0
var mode_s := ""
var warn_t := 0.0
var warn_s := ""
var obj_t := 0.0
var touches := {}      # indice -> {k, p0, p}
var btns: Array = []
var S := Vector2(1280, 720)
var side_i := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; F = load("res://assets/font/barlow.woff2"); F6 = load("res://assets/font/barlow6.woff2"); FT = load("res://assets/font/smythe.woff2"); G.toast.connect(toast)
func start() -> void: radios.clear(); cur_radio = []; toasts.clear(); boss = null; mode_s = ""; dead_ = false; ban_t = 0; _layout()
func toast(t: String) -> void: toasts.append([t, 2.6]); if toasts.size() > 4: toasts.pop_front()
func banner(a: String, b: String) -> void: ban = [a, b]; ban_t = 4.5
func objective(_t: String) -> void: obj_t = 1.0
func radio(who: String, t: String, now := false) -> void:
	if now: radios.clear(); cur_radio = []
	radios.append([Story.NPC.get(who, who), t])
func log_(who: String, t: String) -> void: cur_radio = []; radios.push_front(["Diário — " + who, t])
func say_boss(n: String, ph: int) -> void: toast("%s: fase %d" % [n, ph + 1])
func boss_intro(e) -> void: boss = e; boss_v = 0; banner(e.d.n, e.d.t)
func boss_hp(e) -> void: if boss == null and e.boss: boss = e
func boss_end() -> void: boss = null; banner("Regravação interrompida", "")
func has_boss() -> bool: return is_instance_valid(boss)
func hitmark(c: bool) -> void: hm = .16; hm_c = c
func hurt_from(p: Vector3) -> void: hurts.append([p, .9]); if hurts.size() > 5: hurts.pop_front()
func dome(_t: float) -> void: pass
func dead(v: bool) -> void: dead_ = v; dead_t = 0
func mode_text(t: String) -> void: mode_s = t
func warn(t: String) -> void: warn_s = t; warn_t = .3
func playing() -> bool: return world != null and is_instance_valid(world) and is_instance_valid(world.player) and not menus.is_open()

func _process(dt: float) -> void:
	S = size
	visible = world != null and is_instance_valid(world) and not menus.is_open()
	if not visible: return
	if not get_tree().paused:
		for t in toasts: t[1] -= dt
		toasts = toasts.filter(func(t): return t[1] > 0); ban_t -= dt; hm -= dt; warn_t -= dt; obj_t = maxf(0, obj_t - dt * .5); dead_t += dt
		for h in hurts: h[1] -= dt
		hurts = hurts.filter(func(h): return h[1] > 0)
		if cur_radio.is_empty() and not radios.is_empty():
			cur_radio = radios.pop_front(); r_t = 0; Snd.play("radio", -10)
			if G.opt.voz and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
				var v := DisplayServer.tts_get_voices_for_language("pt"); if not v.is_empty(): DisplayServer.tts_stop(); DisplayServer.tts_speak(cur_radio[1], v[absi(hash(cur_radio[0])) % v.size()], 70, .8 + (absi(hash(cur_radio[0])) % 5) * .12)
		if not cur_radio.is_empty(): r_t += dt; if r_t > cur_radio[1].length() / 32.0 + 2.8: cur_radio = []
		if is_instance_valid(boss): boss_v = lerpf(boss_v, boss.hp / boss.mhp, dt * 6)
	queue_redraw()

func tx(p: Vector2, s: String, sz: int, c: Color, f: Font = null, al := 0) -> float:
	f = f if f else F6; var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x; var q := p - Vector2(w * (.5 if al == 1 else (1.0 if al == 2 else 0.0)), 0)
	draw_string_outline(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 5, Color(0, .02, .03, .75 * c.a)); draw_string(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c); return w
func bar(r: Rect2, v: float, c: Color, n := 1) -> void:
	draw_rect(r.grow(2), INK); draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v, 0, 1), r.size.y)), c); draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v, 0, 1), r.size.y * .35)), c.lightened(.35))
	for i in range(1, n): draw_line(r.position + Vector2(r.size.x * i / n, 0), r.position + Vector2(r.size.x * i / n, r.size.y), INK, 2)
	draw_rect(r.grow(2), BR.darkened(.25), false, 1.5)
func fold(s: String, w: float, sz: int, f: Font) -> Array:
	var o := []; var l := ""
	for q in s.split(" "):
		var t := q if l == "" else l + " " + q
		if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w and l != "": o.append(l); l = q
		else: l = t
	if l != "": o.append(l)
	return o

func _draw() -> void:
	if world == null or not is_instance_valid(world) or not is_instance_valid(world.player): return
	var p: Player = world.player; var s := G.s; var ctr := S / 2; var m := 26.0
	var ks := DisplayServer.get_display_safe_area() if G.touch and OS.has_feature("mobile") else Rect2i()
	if ks.size.x > 0: m = maxf(26.0, ks.position.x * S.x / maxf(1, DisplayServer.screen_get_size().x) + 12)
	if s.hp < 35 and not dead_: for i in 5: draw_rect(Rect2(Vector2.ZERO, S).grow(-i * 9), Color(.8, .1, .05, (.14 + .06 * sin(Time.get_ticks_msec() * .006)) * (1 - i / 5.0)), false, 10)
	if p.dome > 0: draw_arc(ctr, S.y * .47, 0, TAU, 64, Color(CY, minf(.6, p.dome)), 5)
	if p.zoom and p.W().get("zoom", 55.0) < 45:
		draw_arc(ctr, S.y * .42, 0, TAU, 64, Color(0, 0, 0, .85), 60); draw_arc(ctr, S.y * .38, 0, TAU, 64, BR, 3); draw_line(ctr - Vector2(S.y * .38, 0), ctr + Vector2(S.y * .38, 0), Color(0, 0, 0, .6), 1); draw_line(ctr - Vector2(0, S.y * .38), ctr + Vector2(0, S.y * .38), Color(0, 0, 0, .6), 1)
	# mira
	var g := 7.0 + p.kick * 5 + Vector2(p.velocity.x, p.velocity.z).length()
	for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: draw_line(ctr + d * g, ctr + d * (g + 8), Color(0, 0, 0, .5), 4); draw_line(ctr + d * g, ctr + d * (g + 8), Color(1, .95, .85, .9), 2)
	if hm > 0: for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: draw_line(ctr + d * 9, ctr + d * 17, Color(1, .8, .3) if hm_c else Color.WHITE, 3)
	for h in hurts:
		var v: Vector3 = p.cam.global_transform.affine_inverse() * h[0]; var a := atan2(v.x, -v.z) - PI / 2; draw_arc(ctr, 130, a - .3, a + .3, 14, Color(RD, h[1]), 9)
	# vitais
	var y := 30.0; bar(Rect2(m + 4, y, 250, 9), s.shield / G.max_shield(), Color(.45, .8, 1)); bar(Rect2(m + 4, y + 16, 250, 19), s.hp / G.max_hp(), Color(.82, .26, .18), int(G.max_hp() / 25)); bar(Rect2(m + 4, y + 42, 250, 15), s.charge / G.max_charge(), Color(.24, .78, .82), int(G.max_charge() / 20))
	tx(Vector2(m + 262, y + 33), str(int(ceil(s.hp))), 21, Color.WHITE); tx(Vector2(m + 262, y + 56), str(int(s.charge)), 18, CY)
	tx(Vector2(m + 4, y + 80), "Estojos %d    Pilhas %d" % [s.item.kit, s.item.pilha], 18, Color(.9, .86, .78)); tx(Vector2(m + 4, y + 102), "%d engrenagens    %d Éter" % [s.money, s.ether], 18, BR.lightened(.2))
	# arma e centelha
	var bx := S.x - m - 4; var by := 34.0; var W: Dictionary = p.W(); var id: String = s.cw
	if not G.touch: by = S.y - 92
	tx(Vector2(bx, by + 14), W.n, 23, Color(1, .95, .85), FT, 2)
	if id != "gancho":
		var gg: Dictionary = s.w[id]; var am := "%d / %d" % [gg.mag, s.ammo[id][gg.sel]]; tx(Vector2(bx, by + 44), am if p.t_reload <= 0 else "Recarregando", 28, RD if gg.mag == 0 else Color.WHITE, F6, 2); tx(Vector2(bx, by + 64), W.ammo[gg.sel], 17, BR, F6, 2)
	var P_: Dictionary = p.P_(); tx(Vector2(bx, by + 88), "%s  nv %d  (%d)" % [P_.n, s.p[s.cp], int(p.pcost(s.cp))], 20, P_.col if s.charge >= p.pcost(s.cp) else Color(.55, .55, .55), F6, 2)
	_objective(m, p); _marker(p, ctr); _boss(); _radio(m); _focus(p, ctr)
	for i in toasts.size(): tx(Vector2(ctr.x, S.y * .66 + i * 25), toasts[i][0], 21, Color(1, .92, .75, minf(1, toasts[i][1])), F6, 1)
	if ban_t > 0:
		var a := clampf(ban_t, 0, 1) * clampf((4.5 - ban_t) * 3, 0, 1); var w := FT.get_string_size(ban[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x
		tx(Vector2(ctr.x, S.y * .3), ban[0], 58, Color(1, .86, .6, a), FT, 1); draw_line(Vector2(ctr.x - w / 2, S.y * .3 + 14), Vector2(ctr.x + w / 2, S.y * .3 + 14), Color(CY, a), 2)
		var L := fold(ban[1], S.x * .6, 23, F)
		for i in L.size(): tx(Vector2(ctr.x, S.y * .3 + 44 + i * 26), L[i], 23, Color(.92, .96, .95, a), F, 1)
	if warn_t > 0: tx(Vector2(ctr.x, S.y * .22), warn_s, 28, RD, F6, 1)
	if mode_s != "": tx(Vector2(ctr.x, 44), mode_s, 28, Color(1, .9, .7), FT, 1)
	if G.touch and playing(): _touch_draw(p)
	if dead_: draw_rect(Rect2(Vector2.ZERO, S), Color(.02, .06, .08, clampf(dead_t, 0, .92))); tx(ctr, "A gravação falhou", 54, Color(CY, clampf(dead_t - .3, 0, 1)), FT, 1); tx(ctr + Vector2(0, 40), "Procurando o Ressonador mais próximo" if G.mode == "campanha" else "", 22, Color(1, 1, 1, clampf(dead_t - .6, 0, 1)), F, 1)
func _objective(m: float, _p) -> void:
	var t: String = world.mis.text() if world.mis else ""
	if world.id == "hub": t = "Pegue o bonde para escolher o próximo setor"
	if t == "": return
	var y := 160.0; var L := fold(t, 300, 21, F6); draw_rect(Rect2(m, y - 4, 4, L.size() * 24 + 8), BR.lerp(Color.WHITE, obj_t))
	for i in L.size(): tx(Vector2(m + 14, y + 16 + i * 24), L[i], 21, Color(1, .93, .8).lerp(CY, obj_t), F6)
	y += L.size() * 24 + 14; var act: Array = world.mis.side.filter(func(q): return not q.done)
	for i in mini(2, act.size()): var q: Dictionary = act[i]; tx(Vector2(m + 14, y + 14 + i * 21), "%s  %d/%d" % [q.n, q.have, q.need if q.t != "segurar" else 1], 17, Color(.7, .85, .85))
func _marker(p: Player, ctr: Vector2) -> void:
	if world.mis == null or dead_: return
	var t = world.mis.marker()
	if t == null: return
	var w3: Vector3 = t + Vector3.UP * 1.9; var d := int(p.global_position.distance_to(t)); var v: Vector3 = p.cam.global_transform.affine_inverse() * w3; var q: Vector2
	if v.z < -.1: q = p.cam.unproject_position(w3)
	else: q = ctr + Vector2(v.x, -v.y).normalized() * 2000
	q = q.clamp(Vector2(330, 110), S - Vector2(330, 190)); var c := Color(1, .82, .4, .9)
	draw_colored_polygon(PackedVector2Array([q + Vector2(0, -11), q + Vector2(9, 0), q + Vector2(0, 11), q + Vector2(-9, 0)]), c); draw_arc(q, 16, 0, TAU, 20, Color(c, .5), 2); tx(q + Vector2(0, 34), "%d m" % d, 17, c, F6, 1)
func _boss() -> void:
	if not is_instance_valid(boss): return
	var w := minf(560, S.x * .42); var x := S.x / 2 - w / 2; tx(Vector2(S.x / 2, 74 if mode_s != "" else 38), boss.d.n, 28, Color(1, .88, .7), FT, 1); bar(Rect2(x, 84 if mode_s != "" else 48, w, 13), boss_v, Color(.3, .75, 1) if boss.shield_up else Color(.85, .3, .2), 3)
func _radio(m: float) -> void:
	if cur_radio.is_empty(): return
	var n := int(r_t * 48); var w := minf(620, S.x * (.42 if G.touch else .5)); var L := fold(cur_radio[1], w - 40, 22, F); var h := L.size() * 26 + 42; var x := S.x / 2 - w / 2; var y := S.y - h - (24.0 if not G.touch else 18.0)
	draw_rect(Rect2(x, y, w, h), Color(.02, .05, .07, .82)); draw_line(Vector2(x, y), Vector2(x + w, y), BR, 2)
	for i in 14: var a := absf(sin(r_t * 11 + i * 1.7)) * 9 * float(n < cur_radio[1].length()) + 2; draw_line(Vector2(x + w - 90 + i * 5, y + 20 - a), Vector2(x + w - 90 + i * 5, y + 20 + a), Color(CY, .8), 2)
	draw_string(F6, Vector2(x + 18, y + 25), cur_radio[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, CY); var k := 0
	for i in L.size():
		if n > k: draw_string(F, Vector2(x + 18, y + 51 + i * 26), L[i].substr(0, n - k), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(.96, .95, .9))
		k += L[i].length()
func _focus(p: Player, ctr: Vector2) -> void:
	var t := ""
	if is_instance_valid(p.focus): t = p.focus.label()
	elif not p.rail.is_empty(): t = "Pular: soltar   Agachar: inverter"
	elif is_instance_valid(p.held): t = "Centelha: arremessar"
	elif world.dist.cables.any(func(c): return c.any(func(q): return q.distance_to(p.global_position) < 8.0)): t = "Usar: enganchar no cabo"
	if t != "": tx(ctr + Vector2(0, 78), t if G.touch or not is_instance_valid(p.focus) else "[E] " + t, 23, Color(1, .95, .8), F6, 1)

## ---- toque
func _layout() -> void:
	btns = [["atirar", Vector2(-150, -170), 66, "Fogo"], ["poder", Vector2(-300, -120), 52, "Centelha"], ["pular", Vector2(-70, -300), 42, "Pular"], ["agachar", Vector2(-62, -66), 36, "Agachar"], ["recarregar", Vector2(-272, -240), 34, "Recarga"], ["golpe", Vector2(-180, -300), 36, "Golpe"], ["mirar", Vector2(-62, -400), 32, "Mira"], ["usar", Vector2(-400, -230), 44, "Usar"],
		["arma+", Vector2(-190, 172), 34, "Arma"], ["poder+", Vector2(-272, 172), 34, "Poder"], ["municao", Vector2(-108, 172), 34, "Munição"], ["arsenal", Vector2(-360, 60), 32, "Arsenal"], ["mapa", Vector2(-440, 60), 32, "Mapa"], ["pausa", Vector2(-520, 60), 32, "Pausa"], ["kit", Vector2(70, 330), 34, "Estojo"], ["pilha", Vector2(152, 330), 34, "Pilha"]]
func _bpos(b: Array) -> Vector2:
	var o: Vector2 = b[1]; var q := Vector2(o.x if o.x > 0 else S.x + o.x, o.y if o.y > 0 else S.y + o.y)
	return Vector2(S.x - q.x, q.y) if G.opt.left else q
func _touch_draw(p: Player) -> void:
	for b in btns:
		if b[0] == "usar" and not is_instance_valid(p.focus) and p.rail.is_empty() and not world.dist.cables.any(func(c): return c.any(func(q): return q.distance_to(p.global_position) < 8.0)): continue
		var q := _bpos(b); var on := Input.is_action_pressed(b[0]); var c: Color = {"atirar": RD, "poder": p.P_().col, "usar": CY}.get(b[0], BR)
		draw_circle(q, b[2], Color(.03, .07, .09, .42 if not on else .7)); draw_arc(q, b[2], 0, TAU, 36, Color(c, .85 if on else .55), 3); draw_arc(q, b[2] - 6, 0, TAU, 36, Color(c, .2), 1)
		tx(q + Vector2(0, 6), b[3], 20 if b[2] > 48 else 15, Color(1, .95, .88, .95 if on else .75), F6, 1)
	for t in touches.values():
		if t.k == "stick": draw_arc(t.p0, 82, 0, TAU, 40, Color(BR, .5), 3); draw_circle(t.p0 + (t.p - t.p0).limit_length(82), 32, Color(BR, .45))
	if not touches.values().any(func(t): return t.k == "stick"): var q := Vector2(170 if not G.opt.left else S.x - 170, S.y - 170); draw_arc(q, 82, 0, TAU, 40, Color(BR, .25), 3); draw_circle(q, 30, Color(BR, .16))
func release_all() -> void:
	touches.clear()
	for b in btns: Input.action_release(b[0])
	if world and is_instance_valid(world) and is_instance_valid(world.player): world.player.stick = Vector2.ZERO
func _input(e: InputEvent) -> void:
	if not G.touch or world == null or not is_instance_valid(world) or not is_instance_valid(world.player): return
	if not playing(): return
	if e is InputEventScreenTouch:
		var sc := get_viewport().get_final_transform().affine_inverse() if false else Transform2D(); var pos: Vector2 = sc * e.position
		if e.pressed:
			for b in btns:
				if pos.distance_to(_bpos(b)) < b[2] + 9: touches[e.index] = {k = b[0], p0 = pos, p = pos}; _press(b[0]); return
			var left := pos.x < S.x * .42
			if G.opt.left: left = pos.x > S.x * .58
			touches[e.index] = {k = "stick" if left and pos.y > S.y * .3 and not touches.values().any(func(t): return t.k == "stick") else "look", p0 = pos, p = pos}
		elif touches.has(e.index):
			var k: String = touches[e.index].k; touches.erase(e.index)
			if k == "stick": world.player.stick = Vector2.ZERO
			elif k != "look": Input.action_release(k)
	elif e is InputEventScreenDrag and touches.has(e.index):
		var t: Dictionary = touches[e.index]; t.p = e.position
		if t.k == "stick":
			var v: Vector2 = (t.p - t.p0) / 82.0; world.player.stick = v.limit_length(1) if v.length() > .12 else Vector2.ZERO
		elif t.k in ["look", "atirar", "poder", "mirar"]: world.player.look += e.relative * .0046
func _press(a: String) -> void:
	if a in ["arsenal", "mapa", "pausa"]: menus.key(a); return
	Input.action_press(a)
