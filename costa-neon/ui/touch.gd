class_name TouchUi
extends CanvasLayer
## Controles de toque: joystick virtual, área de olhar e botões contextuais (a pé / dirigindo). Tudo via Input.action_press.

const RAD := 88.0
var paint: Control
var stick_id := -1
var stick_o := Vector2.ZERO
var stick := Vector2.ZERO
var look_id := -1
var held := {}                 ## índice do toque -> id do botão
var latched := {}              ## botões que alternam (mirar, correr, agachar)
var _car := false
var _air := false
var _gas := 0.0

# id: [ação, rótulo, offset do canto inferior direito, raio, alterna?, também olha?]
const FOOT := {
	fire = ["fire", "TIRO", Vector2(-120, -150), 58.0, false, true], aim = ["aim", "MIRA", Vector2(-245, -95), 42.0, true, false],
	jump = ["jump", "PULO", Vector2(-70, -270), 42.0, false, false], sprint = ["sprint", "CORRER", Vector2(-355, -62), 40.0, true, false],
	crouch = ["crouch", "AGACHAR", Vector2(-240, -200), 36.0, true, false], reload = ["reload", "RECARGA", Vector2(-170, -285), 36.0, false, false],
	use = ["interact", "AÇÃO", Vector2(-330, -165), 44.0, false, false], next = ["weapon_next", "ARMA", Vector2(-270, -300), 34.0, false, false],
	bag = ["arsenal", "ARSENAL", Vector2(-355, -262), 34.0, false, false]}
const AIR := {
	hand = ["handbrake", "SOBE", Vector2(-85, -205), 56.0, false, false], down = ["crouch", "DESCE", Vector2(-85, -80), 48.0, false, false],
	fire = ["fire", "TIRO", Vector2(-205, -135), 44.0, false, true], use = ["interact", "SAIR", Vector2(-80, -330), 40.0, false, false],
	radio = ["radio", "RÁDIO", Vector2(-205, -240), 32.0, false, false]}
const CAR := {
	gas = ["", "ACELERA", Vector2(-85, -150), 62.0, false, false], brake = ["", "FREIO", Vector2(-220, -90), 50.0, false, false],
	hand = ["handbrake", "DERRAPA", Vector2(-215, -210), 42.0, false, false], use = ["interact", "SAIR", Vector2(-80, -290), 40.0, false, false],
	fire = ["fire", "TIRO", Vector2(-190, -310), 38.0, false, true], horn = ["horn", "BUZINA", Vector2(-330, -70), 34.0, false, false],
	radio = ["radio", "RÁDIO", Vector2(-330, -160), 32.0, false, false], lights = ["headlights", "FAROL", Vector2(-320, -245), 32.0, false, false]}

func _ready() -> void:
	layer = 6
	paint = Control.new()
	paint.set_anchors_preset(Control.PRESET_FULL_RECT)
	paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paint.draw.connect(_paint)
	add_child(paint)
	G.state_changed.connect(refresh)
	G.quality_changed.connect(refresh)
	refresh()

func refresh() -> void:
	var on: bool = G.opt.touch and G.state == G.S.PLAY
	if visible and not on: release_all()
	visible = on
	set_process(on)
	set_process_input(on)

func drive_axis() -> float: return _gas

func _btns() -> Dictionary: return (AIR if _air else CAR) if _car else FOOT

func release_all() -> void:
	for id: int in held.keys(): _up(id)
	for k: String in latched: if latched[k] and FOOT.has(k): Input.action_release(FOOT[k][0])
	latched.clear()
	stick_id = -1
	look_id = -1
	_move(Vector2.ZERO)
	_gas = 0.0

func _move(v: Vector2) -> void:
	stick = v
	for q: Array in [["move_left", -v.x], ["move_right", v.x], ["move_forward", -v.y], ["move_back", v.y]]:
		if q[1] > 0.02: Input.action_press(q[0], minf(q[1], 1.0))
		else: Input.action_release(q[0])

func _at(p: Vector2) -> String:
	var best := ""
	var bd := 1.25
	for k: String in _btns():
		var b: Array = _btns()[k]
		var d := p.distance_to(paint.size + b[2]) / float(b[3])
		if d < bd:
			bd = d
			best = k
	return best

func _down(id: int, k: String) -> void:
	held[id] = k
	G.vibrate(12)
	var b: Array = _btns()[k]
	if k == "gas": _gas = 1.0
	elif k == "brake": _gas = -1.0
	elif b[4]:
		latched[k] = not latched.get(k, false)
		if latched[k]: Input.action_press(b[0])
		else: Input.action_release(b[0])
	elif b[0] in ["weapon_next"]: G.player.weapons.next(1)
	else: Input.action_press(b[0])

func _up(id: int) -> void:
	if not held.has(id): return
	var k: String = held[id]
	held.erase(id)
	if k in ["gas", "brake"]:
		_gas = 0.0
		if held.values().has("gas"): _gas = 1.0
		elif held.values().has("brake"): _gas = -1.0
		return
	var b: Array = _btns().get(k, FOOT.get(k, CAR.get(k, AIR.get(k))))
	if not b[4] and b[0] != "weapon_next": Input.action_release(b[0])

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var p: Vector2 = e.position
		if e.pressed:
			if p.y < 76.0 and p.x < 240.0: return # botões de pausa e modo
			var k := _at(p)
			if k != "": _down(e.index, k)
			elif p.x < paint.size.x * 0.42 and stick_id < 0:
				stick_id = e.index
				stick_o = p
				_move(Vector2.ZERO)
			elif look_id < 0: look_id = e.index
		else:
			if e.index == stick_id:
				stick_id = -1
				_move(Vector2.ZERO)
			if e.index == look_id: look_id = -1
			_up(e.index)
	elif e is InputEventScreenDrag:
		if e.index == stick_id:
			var d: Vector2 = (e.position - stick_o) / RAD
			_move(d.limit_length(1.0))
			if d.length() > 1.6: stick_o += (d - d.limit_length(1.6)) * RAD
		elif e.index == look_id or (held.has(e.index) and _btns().has(held[e.index]) and _btns()[held[e.index]][5]): G.player.look(e.relative * 1.35)

func _process(_dt: float) -> void:
	var c: bool = G.player.vehicle != null
	if c != _car:
		release_all()
		_car = c
		_air = c and G.player.vehicle.is_air
	# correr automático quando o joystick passa do limite
	paint.queue_redraw()

func _paint() -> void:
	var s := paint.size
	var o := stick_o if stick_id >= 0 else Vector2(330, s.y - 150)
	paint.draw_circle(o, RAD, Color(0.1, 0.02, 0.16, 0.28))
	paint.draw_arc(o, RAD, 0, TAU, 40, Color(1, 1, 1, 0.35), 2.0, true)
	paint.draw_circle(o + stick * RAD, 34.0, Color(1.0, 0.45, 0.75, 0.55))
	var on := held.values()
	for k: String in _btns():
		var b: Array = _btns()[k]
		var p: Vector2 = s + b[2]
		var act: bool = on.has(k) or latched.get(k, false)
		paint.draw_circle(p, b[3], Color(1.0, 0.24, 0.56, 0.62) if act else Color(0.1, 0.02, 0.16, 0.40))
		paint.draw_arc(p, b[3], 0, TAU, 32, Color(1, 1, 1, 0.45), 2.0, true)
		var fs := 15 if b[3] > 40.0 else 12
		paint.draw_string(UI.fb, p + Vector2(-60, fs * 0.36), b[1], HORIZONTAL_ALIGNMENT_CENTER, 120, fs, UI.WHITE)
