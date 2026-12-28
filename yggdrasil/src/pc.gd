extends Node
## Janela, tela cheia e controle (gamepad). Nos menus o analogico move o cursor do mouse.
const HAB := [JOY_AXIS_TRIGGER_LEFT, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_B]
var j
var cur := Vector2.ZERO
var rola := 0.0
var tela_at := -1
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.has_feature("mobile"):
		get_window().min_size = Vector2i(960, 540)
func aplica() -> void:
	if OS.has_feature("mobile") or OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if G.op.vs else DisplayServer.VSYNC_DISABLED)
	if int(G.op.tela) != tela_at:
		tela_at = int(G.op.tela)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if tela_at == 1 else DisplayServer.WINDOW_MODE_WINDOWED)
func _eixo(a: int, b: int) -> Vector2:
	for d in Input.get_connected_joypads():
		var v := Vector2(Input.get_joy_axis(d, a), Input.get_joy_axis(d, b))
		if v.length() > .22:
			return v.normalized() * smoothstep(.22, .95, v.length())
	return Vector2.ZERO
func _apertado(b: int) -> bool:
	for d in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(d, b):
			return true
	return false
func _gatilho(a: int) -> bool:
	for d in Input.get_connected_joypads():
		if Input.get_joy_axis(d, a) > .4:
			return true
	return false
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_F11 or e.keycode == KEY_ENTER and e.alt_pressed):
		G.op.tela = 0 if int(G.op.tela) == 1 else 1
		G.grava_op()
		aplica()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey or e is InputEventMouseButton and e.device != -3 or e is InputEventScreenTouch:
		j.hud.pad = false
	elif e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > .5:
		if not j.hud.pad:
			cur = Vector2(get_window().size) * .5
		j.hud.pad = true
		j.hud.toque = false
	if e is InputEventJoypadButton:
		_botao(e.button_index, e.pressed)
func _botao(b: int, ap: bool) -> void:
	var m = j.menus
	if m.aberto:
		if b == JOY_BUTTON_A:
			_clica(MOUSE_BUTTON_LEFT, ap)
		elif not ap:
			return
		elif b in [JOY_BUTTON_B, JOY_BUTTON_START, JOY_BUTTON_BACK]:
			if m.modal or j.estado == "jogo" or m.tela != "titulo":
				m.volta()
		elif b in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER] and j.estado == "jogo" and not m.modal:
			for i in m.ABAS.size():
				if m.ABAS[i][0] == m.tela:
					m.abre(m.ABAS[posmod(i + (1 if b == JOY_BUTTON_RIGHT_SHOULDER else -1), m.ABAS.size())][0])
					break
		return
	if not ap or not j.jogando():
		return
	match b:
		JOY_BUTTON_A: j.jog.esquiva()
		JOY_BUTTON_DPAD_UP: j.interage()
		JOY_BUTTON_DPAD_DOWN: j.jog.pocao()
		JOY_BUTTON_DPAD_LEFT: m.abre("bolsa")
		JOY_BUTTON_DPAD_RIGHT: m.abre("mapa")
		JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK: j.jog.usa_fusao()
		JOY_BUTTON_START: m.abre("personagem")
		JOY_BUTTON_BACK: m.abre("opcoes")
## chamado pelo hud em jogo
func joga(g: Jogador) -> void:
	if not j.hud.pad:
		return
	var v := _eixo(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	if v != Vector2.ZERO:
		g.in_mov = v
	var r := _eixo(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	if r != Vector2.ZERO:
		g.in_mira = g.p + Vector2(r.x + r.y, r.y - r.x).normalized() * (4.0 + 7.0 * r.length())
		g.tem_mira = true
	g.in_atq = _gatilho(JOY_AXIS_TRIGGER_RIGHT)
	for i in 6:
		if _gatilho(HAB[i]) if i == 0 else _apertado(HAB[i]):
			g.usa(i)
func _process(dt: float) -> void:
	if not j.hud.pad or not j.menus.aberto:
		return
	var v := _eixo(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	var z := Vector2(get_window().size)
	if v != Vector2.ZERO:
		cur = (cur + v * v.length() * z.y * 1.1 * dt).clamp(Vector2(2, 2), z - Vector2(2, 2))
		Input.warp_mouse(cur)
		var e := InputEventMouseMotion.new()
		e.device = -3
		e.position = cur
		e.global_position = cur
		Input.parse_input_event(e)
	rola += _eixo(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y).y * dt * 14.0
	if absf(rola) >= 1.0:
		var b := MOUSE_BUTTON_WHEEL_DOWN if rola > 0 else MOUSE_BUTTON_WHEEL_UP
		rola = 0
		_clica(b, true)
		_clica(b, false)
func _clica(b: int, ap: bool) -> void:
	var e := InputEventMouseButton.new()
	e.device = -3
	e.button_index = b
	e.pressed = ap
	e.position = cur
	e.global_position = cur
	Input.parse_input_event(e)
