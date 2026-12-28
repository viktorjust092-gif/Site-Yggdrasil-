extends Control
## Interface de jogo: globos, habilidades, toque, minimapa, chefes, numeros e textos.
const OURO := Color(.80,.64,.36)
const OSSO := Color(.93,.88,.78)
const CINZA := Color(.60,.57,.54)
const TINTA := Color(.035,.03,.045,.80)
var j
var ft: Font = load("res://assets/font/titulo.woff2")
var fx: Font = load("res://assets/font/texto.woff2")
var fn: Font = load("res://assets/font/negrito.woff2")
var toque := false
var pad := false
var carga := -1.0
var cine := false
var avisos := []
var tit := []
var lug := []
var boss_f := []
var itm := []
var t := 0.0
var W := 1280.0
var H := 720.0
var mapa: Control
var orbv: ColorRect
var orbe: ColorRect
var tex := {}
var dedos := {}
var joy := Vector2.ZERO
var joy_c := Vector2.ZERO
var joy_id := -1
var bot := []
var hpv := 1.0
var fps := false; var _entrada_off := false
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	toque = OS.has_feature("mobile")
	mapa = Control.new()
	mapa.mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type canvas_item; uniform vec2 c; uniform float r; varying vec2 q; void vertex(){ q=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; } void fragment(){ float d=length(q-c); if(d>r) discard; COLOR.rgb*=1.0-smoothstep(r*0.7,r,d)*0.6; COLOR.a*=1.0-smoothstep(r-2.0,r,d); }"
	mapa.material = m
	add_child(mapa)
	mapa.draw.connect(_mapa)
	for i in 2:
		var o := ColorRect.new()
		o.mouse_filter = MOUSE_FILTER_IGNORE
		o.show_behind_parent = true
		var s := ShaderMaterial.new()
		s.shader = _sh()
		s.set_shader_parameter("cor", Color(.75,.06,.08) if i == 0 else Color(.10,.34,.80))
		o.material = s
		add_child(o)
		if i == 0:
			orbv = o
		else:
			orbe = o
	j.mundo.bloco_novo.connect(_tex)
	j.mundo.bloco_fora.connect(func(b): tex.erase(b.k))
static var sh: Shader
func _sh() -> Shader:
	if sh == null:
		sh = Shader.new()
		sh.code = "shader_type canvas_item; uniform float v=1.0; uniform vec4 cor:source_color; float n(vec2 p){ return sin(p.x*3.1+TIME*1.3)*sin(p.y*4.3-TIME*1.7)*0.5+sin(p.x*7.0-p.y*5.0+TIME*2.1)*0.25; } void fragment(){ vec2 p=UV*2.0-1.0; float d=length(p); float h=1.0-v*2.0+sin(p.x*5.0+TIME*2.4)*0.025+sin(p.x*9.0-TIME*3.1)*0.015; vec3 c=vec3(0.03,0.025,0.035); float z=sqrt(max(0.0,1.0-d*d)); if(p.y>h){ vec2 q=p/(0.6+z*0.7); c=cor.rgb*(0.35+0.75*z+0.45*n(q*2.0)); c+=cor.rgb*smoothstep(0.10,0.0,p.y-h)*0.9; } c+=vec3(1.0)*smoothstep(0.35,0.0,length(p-vec2(-0.35,-0.45)))*0.28; c*=smoothstep(1.0,0.75,d)*0.75+0.25; COLOR=vec4(c,1.0-smoothstep(0.97,1.0,d)); }"
	return sh
func _tex(b: Dictionary) -> void:
	var im := Image.create(32, 32, false, Image.FORMAT_RGB8)
	var B: Dictionary = MD.B[b.c.b]
	var g: Color = (B.gra as Color).lerp(Color(.42,.38,.34), .45) * .9
	g.a = 1
	for y in 32:
		for x in 32:
			im.set_pixel(x, y, Color(.05,.045,.06) if b.bl[y * 33 + x] else g * (.86 + .14 * float((x ^ y) & 1)))
	for o: Vector3 in b.obs:
		var x = int(o.x) - b.k.x * 32
		var y = int(o.y) - b.k.y * 32
		if x >= 0 and y >= 0 and x < 32 and y < 32:
			im.set_pixel(x, y, g * .45)
	tex[b.k] = ImageTexture.create_from_image(im)
func aviso(s: String, d := 3.0) -> void:
	for a in avisos:
		if a[0] == s:
			a[1] = d
			return
	avisos.append([s, d])
	if avisos.size() > 3:
		avisos.pop_front()
func titulo(a: String, b: String, d := 3.0) -> void:
	tit = [a, b, 0.0, d]
func lugar(a: String, b: String) -> void:
	lug = [a, b, 0.0]
func fala_chefe(n: String, s: String) -> void:
	boss_f = [n, s, 5.5]
func item(it: Dictionary) -> void:
	itm.append([it, 0.0])
	if itm.size() > 5:
		itm.pop_front()
func _process(dt: float) -> void:
	if not visible:
		return
	modulate.a = 0.0 if j.menus.aberto and not j.menus.modal and j.menus.tela != "morte" else 1.0
	t += dt
	W = size.x
	H = size.y
	if not get_tree().paused:
		for l in [avisos, itm]:
			for i in range(l.size() - 1, -1, -1):
				l[i][1] += dt if l == itm else -dt
				if (l == avisos and l[i][1] <= 0) or (l == itm and l[i][1] > 4):
					l.remove_at(i)
		if tit.size() > 0:
			tit[2] += dt
			if tit[2] > tit[3]:
				tit = []
		if lug.size() > 0:
			lug[2] += dt
			if lug[2] > 4:
				lug = []
		if boss_f.size() > 0:
			boss_f[2] -= dt
			if boss_f[2] <= 0:
				boss_f = []
	if not G.st.is_empty():
		hpv = lerpf(hpv, j.jog.hp / G.st.hpmax, 1 - exp(-dt * 8))
		orbv.material.set_shader_parameter("v", hpv)
		orbe.material.set_shader_parameter("v", j.jog.esp / G.st.espmax)
	_layout()
	if not _entrada_off:
		_entrada()
	queue_redraw()
	if Engine.get_process_frames() % 2 == 0:
		mapa.queue_redraw()
func _layout() -> void:
	bot = []
	var ce := W * .5
	var ro := 46.0 if toque else 56.0
	var sp := 178.0 if toque else 262.0
	for o in [[orbv, ce - sp], [orbe, ce + sp]]:
		o[0].size = Vector2(ro, ro) * 2
		o[0].position = Vector2(o[1] - ro, H - ro * 2 - 8)
	mapa.material.set_shader_parameter("c", Vector2(W - 92, 92))
	mapa.material.set_shader_parameter("r", 74.0)
	mapa.visible = not cine
	orbv.visible = not cine
	orbe.visible = not cine
	bot.append(["menu", Vector2(W - 30, 184), 24.0])
	bot.append(["mapa", Vector2(W - 92, 92), 74.0])
	if toque:
		var a := Vector2(W - 104, H - 104)
		bot.append(["atq", a, 58.0])
		var L := [[-124,34],[-112,-66],[-30,-126],[-222,40],[-214,-52],[-172,-140]]
		for i in 6:
			bot.append(["h%d" % i, a + Vector2(L[i][0], L[i][1]), 39.0 if i < 3 else 36.0])
		bot.append(["esq", a + Vector2(62, -120), 35.0])
		bot.append(["po", Vector2(304, H - 56), 32.0])
		if G.S.c2 >= 0:
			bot.append(["fus", a + Vector2(-78, -218), 40.0])
		if j.perto_pi.size() > 0:
			bot.append(["int", Vector2(W * .5 + 150, H * .60), 38.0])
	else:
		var x := ce - 168
		for i in 6:
			bot.append(["h%d" % i, Vector2(x + i * 56, H - 44), 25.0])
		bot.append(["po", Vector2(x + 6 * 56, H - 44), 25.0])
		if G.S.c2 >= 0:
			bot.append(["fus", Vector2(ce, H - 112), 30.0])
# ---------------------------------------------------------------- entrada
func _acha(p: Vector2) -> String:
	for b in bot:
		if b[1].distance_to(p) < b[2] * 1.15:
			return b[0]
	return ""
func _toca_bot(n: String) -> void:
	match n:
		"menu":
			j.menus.abre("personagem")
		"mapa":
			j.menus.abre("mapa")
		"esq":
			j.jog.esquiva()
		"po":
			j.jog.pocao()
		"int":
			j.interage()
		"fus":
			j.jog.usa_fusao()
func _input(e: InputEvent) -> void:
	if not visible or j.menus.aberto or j.ocup:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			if not toque:
				toque = true
				_layout()
			var n := _acha(e.position)
			if n != "":
				dedos[e.index] = [n, e.position, e.position]
				_toca_bot(n)
			elif e.position.x < W * .48 and joy_id < 0:
				joy_id = e.index
				joy_c = e.position
				joy = Vector2.ZERO
		else:
			dedos.erase(e.index)
			if e.index == joy_id:
				joy_id = -1
				joy = Vector2.ZERO
	elif e is InputEventScreenDrag:
		if e.index == joy_id:
			joy = (e.position - joy_c) / 62.0
			if joy.length() > 1:
				joy_c = e.position - joy.normalized() * 62.0
				joy = joy.normalized()
		elif dedos.has(e.index):
			dedos[e.index][2] = e.position
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.pressed and not toque:
		if e.button_index == MOUSE_BUTTON_LEFT:
			var n := _acha(e.position)
			if n in ["menu","mapa","po","fus"]:
				_toca_bot(n)
				get_viewport().set_input_as_handled()
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			j.palco.dist_a = maxf(12, j.palco.dist_a - 1.2)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			j.palco.dist_a = minf(26, j.palco.dist_a + 1.2)
	elif e is InputEventKey and e.pressed and not e.echo:
		if toque and not OS.has_feature("mobile"):
			toque = false
		match e.physical_keycode:
			KEY_SPACE: j.jog.esquiva()
			KEY_Q: j.jog.pocao()
			KEY_F, KEY_E: j.interage()
			KEY_R: j.jog.usa_fusao()
			KEY_I, KEY_B: _abre("bolsa")
			KEY_C: _abre("personagem")
			KEY_K: _abre("habilidades")
			KEY_T: _abre("arvore")
			KEY_M, KEY_TAB: _abre("mapa")
			KEY_J: _abre("diario")
			KEY_ESCAPE: _abre("opcoes")
			KEY_F3: fps = not fps
func _abre(n: String) -> void:
	j.menus.abre(n)
	get_viewport().set_input_as_handled()
func _entrada() -> void:
	var g: Jogador = j.jog
	if not j.jogando() or cine:
		g.in_mov = Vector2.ZERO
		g.in_atq = false
		joy_id = -1 if j.menus.aberto else joy_id
		joy = joy if joy_id >= 0 else Vector2.ZERO
		if j.menus.aberto:
			dedos.clear()
		return
	var v := Vector2.ZERO
	for k in [[KEY_W,0,-1],[KEY_S,0,1],[KEY_A,-1,0],[KEY_D,1,0],[KEY_UP,0,-1],[KEY_DOWN,0,1],[KEY_LEFT,-1,0],[KEY_RIGHT,1,0]]:
		if Input.is_physical_key_pressed(k[0]):
			v += Vector2(k[1], k[2])
	g.in_mov = v.normalized() if v != Vector2.ZERO else joy
	g.tem_mira = false
	g.in_atq = false
	if pad:
		j.pc.joga(g)
	elif toque:
		for d in dedos.values():
			var n: String = d[0]
			var q: Vector2 = d[2] - d[1]
			var mir := q.length() > 26
			if mir:
				var w := Vector2(q.x + q.y, q.y - q.x) * .7071
				g.in_mira = g.p + w.normalized() * clampf(q.length() / 90.0, .3, 1.0) * 13.0
				g.tem_mira = true
			if n == "atq":
				g.in_atq = true
			elif n.begins_with("h"):
				g.usa(int(n.substr(1)))
	else:
		var mp := get_global_mouse_position()
		var ry: Array = j.palco.raio(mp)
		var o: Vector3 = ry[0]
		var d: Vector3 = ry[1]
		if absf(d.y) > .01:
			var k := (g.position.y + .6 - o.y) / d.y
			var q := o + d * k
			g.in_mira = Vector2(q.x, q.z)
			g.tem_mira = true
		g.in_atq = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _acha(mp) == ""
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			g.usa(0)
		for i in 5:
			if Input.is_physical_key_pressed(KEY_1 + i):
				g.usa(i + 1)
# ---------------------------------------------------------------- desenho
func txt(p: Vector2, s: String, g: int, c: Color, f: Font = null, al := HORIZONTAL_ALIGNMENT_CENTER, w := 700.0, ou := 5) -> void:
	if f == null:
		f = fx
	var x := p.x - (w * .5 if al == HORIZONTAL_ALIGNMENT_CENTER else w if al == HORIZONTAL_ALIGNMENT_RIGHT else 0.0)
	if ou > 0:
		draw_string_outline(f, Vector2(x, p.y), s, al, w, g, ou, Color(0,0,0,.75 * c.a))
	draw_string(f, Vector2(x, p.y), s, al, w, g, c)
func tela(p: Vector3) -> Vector2:
	return j.palco.na_tela(p)
func _draw() -> void:
	if carga >= 0:
		txt(Vector2(W * .5, H * .54), "As raízes se movem", 34, OURO, ft)
		for i in 3:
			draw_circle(Vector2(W * .5 - 18 + i * 18, H * .60), 3.5, Color(OURO, .3 + .7 * maxf(0, sin(t * 4 - i))))
		return
	if G.st.is_empty() or G.S.is_empty() or j.ocup:
		return
	_mundo()
	if tit.size() > 0:
		_titulo()
	if boss_f.size() > 0:
		txt(Vector2(W * .5, H * .78), "“" + boss_f[1] + "”", 27, Color(OSSO, minf(1, boss_f[2])), fx, HORIZONTAL_ALIGNMENT_CENTER, 1000)
	if cine:
		return
	_barra()
	_alvo()
	_missao()
	for i in avisos.size():
		txt(Vector2(W * .5, H * .30 + i * 28), avisos[i][0], 21, Color(OSSO, minf(1, avisos[i][1])), fn, HORIZONTAL_ALIGNMENT_CENTER, 900)
	for i in itm.size():
		var x: Array = itm[i]
		var a := clampf(4 - x[1], 0, 1)
		var y := H * .42 + i * 30
		Icone.item(self, x[0], Vector2(34, y), 11)
		txt(Vector2(54, y + 6), x[0].n, 17, Color(Itens.RAR[x[0].r][1], a), fn, HORIZONTAL_ALIGNMENT_LEFT, 380)
	if lug.size() > 0 and tit.is_empty():
		var a := minf(minf(1, lug[2] * 2), 4 - lug[2])
		txt(Vector2(W * .5, 110), lug[0], 38, Color(OSSO, a), ft)
		txt(Vector2(W * .5, 136), lug[1], 17, Color(OURO, a))
	draw_arc(Vector2(W - 92, 92), 75, 0, TAU, 64, Color(OURO, .75), 2, true)
	draw_arc(Vector2(W - 92, 92), 79, 0, TAU, 64, Color(0,0,0,.6), 4, true)
	if j.jog.hp < G.st.hpmax * .25 and j.jog.vivo:
		j.palco.dor = maxf(j.palco.dor, .25 + .15 * sin(t * 6))
	if fps:
		txt(Vector2(12, H - 12), "%d fps  %d inimigos" % [Engine.get_frames_per_second(), j.cb.ini.size()], 15, CINZA, fx, HORIZONTAL_ALIGNMENT_LEFT)
func _titulo() -> void:
	var a := minf(minf(1.0, tit[2] * 1.6), (tit[3] - tit[2]) * 1.4)
	var y := H * .27
	var c := Vector2(W * .5, y)
	var w: float = 260.0 * minf(1, tit[2] * 1.2)
	draw_rect(Rect2(0, y - 62, W, 120), Color(0,0,0,.0))
	txt(c, tit[0], 54, Color(OSSO, a), ft, HORIZONTAL_ALIGNMENT_CENTER, 1200, 9)
	draw_line(c + Vector2(-w, 18), c + Vector2(w, 18), Color(OURO, a * .8), 1.5)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-7, 18), c + Vector2(0, 11), c + Vector2(7, 18), c + Vector2(0, 25)]), Color(OURO, a))
	txt(c + Vector2(0, 48), tit[1], 20, Color(OURO.lerp(OSSO, .4), a), fx, HORIZONTAL_ALIGNMENT_CENTER, 1100)
func _mundo() -> void:
	var vr := Rect2(-40, -40, W + 80, H + 80)
	for x in j.cb.itens:
		if x.t == "item" and (x.it.r >= 2 or x.d.distance_to(j.jog.p) < 5):
			var p := tela(Vector3(x.d.x, j.mundo.altura(x.d) + .7, x.d.y))
			if vr.has_point(p):
				var s: String = x.it.n
				var w := fn.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14
				draw_rect(Rect2(p.x - w * .5, p.y - 13, w, 20), Color(.02,.02,.03,.72))
				txt(p + Vector2(0, 3), s, 15, Itens.RAR[x.it.r][1], fn, HORIZONTAL_ALIGNMENT_CENTER, w, 0)
	for e: Inim in j.cb.ati:
		if not e.vivo() or e.chefe or (e.hp >= e.mx and e.elite == 0):
			continue
		var p := tela(e.pos3(j.mundo, 2.25))
		if not vr.has_point(p):
			continue
		var w := 24.0 + 16.0 * e.elite
		draw_rect(Rect2(p.x - w - 1, p.y - 1, w * 2 + 2, 6 + e.elite), Color(0,0,0,.7))
		draw_rect(Rect2(p.x - w, p.y, w * 2 * clampf(e.hp / e.mx, 0, 1), 4 + e.elite), Color(.80,.12,.10) if e.elite == 0 else [Color.WHITE, Color(.35,.55,1), Color(1,.75,.2), Color(1,.2,.25)][e.elite])
		if e.elite > 0:
			txt(p + Vector2(0, -7), e.nome, 14 + e.elite, [Color.WHITE, Color(.6,.75,1), Color(1,.84,.4), Color(1,.45,.45)][e.elite], fn, HORIZONTAL_ALIGNMENT_CENTER, 360)
			if e.elite > 1:
				txt(p + Vector2(0, 20), ", ".join(e.afx.map(func(k): return MD.ELITE[k])), 12, CINZA, fx, HORIZONTAL_ALIGNMENT_CENTER, 360)
	if G.op.num:
		for n in j.fx.nums:
			var k: float = n.t / .9
			var p := tela(n.p) + Vector2(n.x * (1 + k), -46 * sqrt(k))
			if vr.has_point(p):
				var g := int((20 if n.g < 1.2 else 30) * n.g * (1.0 + .5 * maxf(0, 1 - n.t * 9)))
				txt(p, n.s, g, Color(n.c, minf(1, (1 - k) * 2.2)), fn, HORIZONTAL_ALIGNMENT_CENTER, 300, 6)
	if j.perto_pi.size() > 0:
		var q: Dictionary = j.perto_pi
		var p := tela(Vector3(q.p.x, j.mundo.altura(q.p) + 2.7, q.p.y))
		var s: String = q.x if toque else q.x + ("  [↑]" if pad else "  [F]")
		var w := fn.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 30
		draw_style_box(caixa(), Rect2(p.x - w * .5, p.y - 22, w, 32))
		txt(p, s, 19, OSSO, fn, HORIZONTAL_ALIGNMENT_CENTER, w, 0)
static var _cx: StyleBoxFlat
static func caixa() -> StyleBoxFlat:
	if _cx == null:
		_cx = StyleBoxFlat.new()
		_cx.bg_color = Color(.035,.03,.045,.86)
		_cx.border_color = Color(OURO, .55)
		_cx.set_border_width_all(1)
		_cx.set_corner_radius_all(3)
	return _cx
func _barra() -> void:
	var g: Jogador = j.jog
	var ce := W * .5
	for o in [orbv, orbe]:
		var c: Vector2 = o.position + o.size * .5
		draw_arc(c, o.size.x * .5 + 1, 0, TAU, 48, Color(.08,.07,.08), 6, true)
		draw_arc(c, o.size.x * .5 + 3.5, 0, TAU, 48, OURO * .85, 1.6, true)
	txt(orbv.position + orbv.size * .5 + Vector2(0, 6), Combate.fmt(g.hp), 17, OSSO, fn)
	txt(orbe.position + orbe.size * .5 + Vector2(0, 6), str(int(g.esp)), 17, OSSO, fn)
	var xw := 118.0 if toque else 196.0
	var yx := H - 26.0 if toque else H - 13.0
	var k: float = clampf(G.S.xp / G.xp_nivel(G.S.nv), 0, 1) if G.S.nv < 10000 else 1.0
	draw_rect(Rect2(ce - xw, yx, xw * 2, 7), Color(.04,.03,.05,.9))
	draw_rect(Rect2(ce - xw, yx, xw * 2 * k, 7), OURO)
	draw_rect(Rect2(ce - xw, yx, xw * 2, 7), Color(OURO, .5), false, 1.0)
	var ns := "Nível %s" % G.S.nv
	txt(Vector2(ce, yx - 7) if toque else Vector2(ce, H - 76), ns, 17, OURO, fn)
	var bi := 0
	for id in g.buffs:
		var x := 28.0 + bi * 44
		var cr: Color = Classes.EL[G.hab_el(id)].c if ":" in id else Color(1,.85,.4)
		if ":" in id:
			Icone.hab(self, id, Vector2(x, 128), 17)
		else:
			draw_circle(Vector2(x, 128), 16, Color(.2,.16,.05))
			Icone.tipo(self, "nova", Vector2(x, 128), 10, cr)
		txt(Vector2(x, 160), str(ceili(g.buffs[id][0])), 14, OSSO, fn, HORIZONTAL_ALIGNMENT_CENTER, 40)
		bi += 1
	for b in bot:
		var c: Vector2 = b[1]
		var r: float = b[2]
		var n: String = b[0]
		var ap := dedos.values().any(func(d): return d[0] == n)
		if n.begins_with("h"):
			var i := int(n.substr(1))
			var id: String = G.S.barra[i]
			if id == "":
				draw_circle(c, r, Color(.03,.03,.04,.45))
				draw_arc(c, r, 0, TAU, 32, Color(OURO, .25), 1.2, true)
			else:
				Icone.hab(self, id, c, r, g.esp >= G.hab(id)[3] or G.tem("pacto"))
				_cd(c, r, g.cds.get(id, 0.0), g.cdm.get(id, 1.0))
				draw_arc(c, r, 0, TAU, 36, OSSO if ap else Color(OURO, .8), 2.0, true)
			if not toque:
				txt(c + Vector2(0, -r - 1), (["LT","LB","RB","X","Y","B"] if pad else ["BD","1","2","3","4","5"])[i], 13, CINZA, fn, HORIZONTAL_ALIGNMENT_CENTER, 40)
			continue
		if n == "mapa":
			continue
		draw_circle(c, r, Color(.04,.035,.05,.72 if not ap else .95))
		draw_arc(c, r, 0, TAU, 40, OSSO if ap else Color(OURO, .7), 2.0, true)
		match n:
			"atq":
				Icone.arma(self, G.st.tw, c, r * .55, OSSO)
			"esq":
				Icone.tipo(self, "investida", c, r * .5, OSSO)
				_cd(c, r, g.cd_esq, 1.0)
			"po":
				Icone._f(self, c, r * .55, [[-.25,-.9],[.25,-.9],[.25,-.4],[.7,.2],[.55,.9],[-.55,.9],[-.7,.2],[-.25,-.4]], Color(.80,.14,.18))
				_cd(c, r, g.cd_po, 6.0)
				txt(c + Vector2(r * .62, r * .85), str(G.S.po), 15, OSSO, fn, HORIZONTAL_ALIGNMENT_CENTER, 40)
				if not toque:
					txt(c + Vector2(0, -r - 1), "↓" if pad else "Q", 13, CINZA, fn, HORIZONTAL_ALIGNMENT_CENTER, 40)
			"int":
				Icone._l(self, c, r * .5, [[-.6,-.2],[0,.5],[.6,-.2]], OSSO, .2)
				draw_circle(c + Vector2(0, -r * .32), r * .1, OSSO)
			"menu":
				for i in 3:
					draw_line(c + Vector2(-9, -6 + i * 6), c + Vector2(9, -6 + i * 6), OSSO, 2)
				if G.S.pa + G.S.ph + G.S.parv > 0:
					draw_circle(c + Vector2(17, -15), 6, Color(1,.45,.15))
			"fus":
				var c1: Color = Classes.EL[Classes.C[G.S.c1].el].c
				var c2: Color = Classes.EL[Classes.C[G.S.c2].el].c
				draw_circle(c - Vector2(r * .2, 0), r * .42, Color(c1, .75))
				draw_circle(c + Vector2(r * .2, 0), r * .42, Color(c2, .75))
				_cd(c, r, g.cd_fus, 45.0 * (1 - G.st.cdr))
				if g.cd_fus <= 0:
					draw_arc(c, r + 3 + sin(t * 4) * 2, 0, TAU, 40, Color(1,.9,.6,.8), 2, true)
				if not toque:
					txt(c + Vector2(0, 5), "L3" if pad else "R", 16, OSSO, fn, HORIZONTAL_ALIGNMENT_CENTER, 40)
	if toque:
		var c := joy_c if joy_id >= 0 else Vector2(140, H - 150)
		var a := .8 if joy_id >= 0 else .35
		draw_circle(c, 66, Color(.03,.03,.04,.35))
		draw_arc(c, 66, 0, TAU, 48, Color(OURO, a * .7), 2, true)
		draw_circle(c + joy * 50, 27, Color(OSSO, a * .45))
		draw_arc(c + joy * 50, 27, 0, TAU, 32, Color(OSSO, a), 1.5, true)
func _cd(c: Vector2, r: float, v: float, m: float) -> void:
	if v <= .03:
		return
	var a := PackedVector2Array([c])
	var k := clampf(v / maxf(m, .01), 0, 1)
	var n := maxi(3, int(28 * k))
	for i in n + 1:
		var x := -PI * .5 - TAU * k * i / n
		a.append(c + Vector2(cos(x), sin(x)) * r)
	if k < .995:
		draw_colored_polygon(a, Color(0,0,0,.66))
	else:
		draw_circle(c, r, Color(0,0,0,.66))
	if v > .9:
		txt(c + Vector2(0, 7), str(ceili(v)), 20, OSSO, fn, HORIZONTAL_ALIGNMENT_CENTER, 60)
func _alvo() -> void:
	var e: Inim = j.chefe
	if e == null or not e.vivo() or e.p.distance_to(j.jog.p) > 45:
		return
	var w := minf(330.0, W * .28)
	var c := Vector2(W * .5, 34)
	txt(c, e.nome, 27, OSSO, ft)
	draw_rect(Rect2(c.x - w - 2, 46, w * 2 + 4, 14), Color(.03,.02,.03,.9))
	draw_rect(Rect2(c.x - w, 48, w * 2 * clampf(e.hp / e.mx, 0, 1), 10), Color(.72,.07,.08))
	for i in [1, 2]:
		draw_line(Vector2(c.x - w + w * 2 * i / 3.0, 46), Vector2(c.x - w + w * 2 * i / 3.0, 60), Color(0,0,0,.9), 2)
	draw_rect(Rect2(c.x - w - 2, 46, w * 2 + 4, 14), Color(OURO, .8), false, 1.3)
func _missao() -> void:
	txt(Vector2(18, 34), G.S.nome, 24, OSSO, ft, HORIZONTAL_ALIGNMENT_LEFT, 330)
	txt(Vector2(18, 53), G.nome_classe(), 15, OURO, fx, HORIZONTAL_ALIGNMENT_LEFT, 330)
	var o: String = j.texto_obj()
	draw_multiline_string_outline(fx, Vector2(18, 80), o, HORIZONTAL_ALIGNMENT_LEFT, 310, 17, 3, 5, Color(0,0,0,.75))
	draw_multiline_string(fx, Vector2(18, 80), o, HORIZONTAL_ALIGNMENT_LEFT, 310, 17, 3, Color(.86,.80,.70))
	var k: Dictionary = G.S.contrato
	if k.size() > 0:
		txt(Vector2(W - 92, 204), "Contrato %s" % ("pronto" if k.get("ok", false) else "%d/%d" % [k.n, k.q]), 15, Color(.72,.86,.66), fx, HORIZONTAL_ALIGNMENT_CENTER, 160)
	if j.seq > 9:
		txt(Vector2(W * .5, H * .70), "%d em sequência" % j.seq, 18, Color(OURO, minf(1, j.seq_t)), fn)
	if j.alvo_m != null and not (j.chefe and j.chefe.vivo()):
		var d: Vector2 = j.alvo_m - j.jog.p
		if d.length() > 9:
			var v := Vector2(d.x - d.y, d.x + d.y).normalized()
			var c := Vector2(W * .5, H * .47) + v * Vector2(minf(W * .30, 330), H * .27)
			var n := Vector2(-v.y, v.x)
			draw_colored_polygon(PackedVector2Array([c + v * 13, c - v * 8 + n * 9, c - v * 3, c - v * 8 - n * 9]), Color(OURO, .9))
			var L := d.length()
			txt(c + Vector2(0, 28), "%d m" % L if L < 1000 else ("%.1f km" % (L / 1000)).replace(".", ","), 14, OSSO, fn, HORIZONTAL_ALIGNMENT_CENTER, 100)
func _mapa() -> void:
	if G.st.is_empty() or j.ocup:
		return
	var c := Vector2(W - 92, 92)
	var es := 1.45 if j.mundo.raio > 1 else 2.0
	var p: Vector2 = j.jog.p
	mapa.draw_circle(c, 76, Color(.03,.028,.04,.92))
	mapa.draw_set_transform(c, PI * .25, Vector2(es, es))
	for k in tex:
		mapa.draw_texture_rect(tex[k], Rect2(k.x * 32 - p.x, k.y * 32 - p.y, 32.2, 32.2), false, Color(1,1,1,.85))
	for e: Inim in j.cb.ini:
		if e.vivo() and (e.acor or e.elite > 0):
			mapa.draw_circle(e.p - p, 1.1 + .6 * e.elite, Color(1,.25,.15) if e.elite < 2 else Color(1,.75,.2))
	for q in j.lista_pi():
		mapa.draw_circle(q.p - p, 2.0, Color(.55,.85,1) if j.pode(q) else Color(.4,.4,.45))
	for x in j.cb.itens:
		if x.t == "item" and x.it.r >= 3:
			mapa.draw_circle(x.d - p, 1.8, Itens.RAR[x.it.r][1])
	if j.alvo_m != null:
		var d: Vector2 = j.alvo_m - p
		mapa.draw_circle(d.limit_length(68 / es), 3.2, OURO)
	mapa.draw_set_transform(c, 0, Vector2.ONE)
	var a: float = j.jog.ang
	var v := Vector2(sin(a) - cos(a), sin(a) + cos(a)).normalized()
	var n := Vector2(-v.y, v.x)
	mapa.draw_colored_polygon(PackedVector2Array([v * 8, -v * 5 + n * 5, -v * 5 - n * 5]), OSSO)
	mapa.draw_set_transform(Vector2.ZERO)
