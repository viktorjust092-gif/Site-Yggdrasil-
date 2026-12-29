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
const AIR := { ## helicóptero
	hand = ["handbrake", "SOBE", Vector2(-85, -205), 56.0, false, false], down = ["crouch", "DESCE", Vector2(-85, -80), 48.0, false, false],
	fire = ["fire", "TIRO", Vector2(-205, -135), 44.0, false, true], use = ["interact", "SAIR", Vector2(-80, -320), 40.0, false, false],
	side = ["sprint", "DE LADO", Vector2(-205, -240), 38.0, true, false], radio = ["radio", "RÁDIO", Vector2(-310, -80), 32.0, false, false],
	cam = ["camera", "CÂMERA", Vector2(-310, -165), 32.0, false, false]}
const PLANE := {
	gas = ["", "ACELERA", Vector2(-85, -150), 62.0, false, false], brake = ["", "FREIA", Vector2(-220, -85), 50.0, false, false],
	man = ["sprint", "MANOBRA", Vector2(-215, -208), 46.0, false, false], use = ["interact", "SAIR", Vector2(-75, -290), 38.0, false, false],
	fire = ["fire", "TIRO", Vector2(-325, -150), 44.0, false, true], horn = ["horn", "FUMAÇA", Vector2(-180, -315), 34.0, false, false],
	radio = ["radio", "RÁDIO", Vector2(-330, -58), 32.0, false, false], cam = ["camera", "CÂMERA", Vector2(-300, -245), 32.0, false, false]}
const CAR := {
	gas = ["", "ACELERA", Vector2(-85, -150), 62.0, false, false], brake = ["", "FREIO", Vector2(-220, -90), 50.0, false, false],
	hand = ["handbrake", "DERRAPA", Vector2(-215, -210), 42.0, false, false], use = ["interact", "SAIR", Vector2(-80, -290), 40.0, false, false],
	fire = ["fire", "TIRO", Vector2(-190, -310), 38.0, false, true], horn = ["horn", "BUZINA", Vector2(-330, -70), 34.0, false, false],
	radio = ["radio", "RÁDIO", Vector2(-330, -160), 32.0, false, false], lights = ["headlights", "FAROL", Vector2(-320, -245), 32.0, false, false],
	cam = ["camera", "CÂMERA", Vector2(-290, -325), 32.0, false, false]}
const WHEEL_R := 122.0
var _steer := 0.0             ## setas, volante ou inclinação (-1..1, + = direita)
var _arrow := {}              ## toque -> -1 / 1
var _wheel_id := -1
var _wheel_a := 0.0
var _wheel_p := 0.0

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

func _mode() -> int: return int(G.opt.steer_mode) if _car and not _air else 0

## direção no carro conforme a opção escolhida: joystick, setas, volante ou inclinar o aparelho
func steer_axis(x: float) -> float: return x if _mode() == 0 else _steer

func _wheel_c() -> Vector2: return Vector2(210, paint.size.y - 176)

func _arrow_at(p: Vector2) -> int:
	for k in 2: if p.distance_to(Vector2(118 + k * 176, paint.size.y - 128)) < 96.0: return k * 2 - 1
	return 0

var _b: Dictionary = FOOT      ## botões do momento
var _soltar := {}             ## toque -> ação a soltar

func _btns() -> Dictionary: return _b

## a pé, carro, avião ou helicóptero; tiro e fumaça só em quem tem
func _troca(v: Vehicle) -> void:
	_car = v != null
	_air = _car and v.is_air
	_b = FOOT
	if not _car: return
	_b = CAR
	if _air:
		_b = (AIR if v.spec.has("heli") else PLANE).duplicate()
		if not v.spec.has("armed"): _b.erase("fire")
		if not v.spec.has("acro"): _b.erase("horn")

func release_all() -> void:
	for id: int in held.keys(): _up(id)
	for k: String in latched: if latched[k] and _b.has(k): Input.action_release(_b[k][0])
	latched.clear()
	_arrow.clear()
	_wheel_id = -1
	_wheel_a = 0.0
	_steer = 0.0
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
	else:
		Input.action_press(b[0])
		_soltar[id] = b[0]

func _up(id: int) -> void:
	if not held.has(id): return
	var k: String = held[id]
	held.erase(id)
	if k in ["gas", "brake"]:
		_gas = 0.0
		if held.values().has("gas"): _gas = 1.0
		elif held.values().has("brake"): _gas = -1.0
		return
	if _soltar.has(id):
		Input.action_release(_soltar[id])
		_soltar.erase(id)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var p: Vector2 = e.position
		if e.pressed:
			if p.y < 76.0 and p.x < 240.0: return # botões de pausa e modo
			var k := _at(p)
			if k != "": _down(e.index, k)
			elif _mode() == 1 and _arrow_at(p) != 0:
				_arrow[e.index] = _arrow_at(p)
				G.vibrate(8)
			elif _mode() == 2 and p.distance_to(_wheel_c()) < WHEEL_R * 1.35 and _wheel_id < 0:
				_wheel_id = e.index
				_wheel_p = (p - _wheel_c()).angle()
			elif _mode() == 0 and p.x < paint.size.x * 0.42 and stick_id < 0:
				stick_id = e.index
				stick_o = p
				_move(Vector2.ZERO)
			elif look_id < 0: look_id = e.index
		else:
			if e.index == stick_id:
				stick_id = -1
				_move(Vector2.ZERO)
			if e.index == look_id: look_id = -1
			if e.index == _wheel_id: _wheel_id = -1
			_arrow.erase(e.index)
			_up(e.index)
	elif e is InputEventScreenDrag:
		if _arrow.has(e.index):
			var k := _arrow_at(e.position)
			if k != 0: _arrow[e.index] = k
		elif e.index == _wheel_id:
			var a := ((e.position as Vector2) - _wheel_c()).angle()
			_wheel_a = clampf(_wheel_a + wrapf(a - _wheel_p, -PI, PI), -2.2, 2.2)
			_wheel_p = a
		elif e.index == stick_id:
			var d: Vector2 = (e.position - stick_o) / RAD
			_move(d.limit_length(1.0))
			if d.length() > 1.6: stick_o += (d - d.limit_length(1.6)) * RAD
		elif e.index == look_id or (held.has(e.index) and _btns().has(held[e.index]) and _btns()[held[e.index]][5]): G.player.look(e.relative * 1.35)

var _dono: Vehicle
func _process(dt: float) -> void:
	match _mode():
		1:
			var t := 0.0
			for k: int in _arrow.values(): t += k
			_steer = clampf(t, -1.0, 1.0)
		2:
			if _wheel_id < 0: _wheel_a = move_toward(_wheel_a, 0.0, dt * 8.0)
			_steer = clampf(_wheel_a / 1.75, -1.0, 1.0)
		3:
			var g := Input.get_gravity()
			if g.length() < 1.0: g = Input.get_accelerometer()
			var x := clampf(g.x / 9.8 * 1.75, -1.0, 1.0)
			x = signf(x) * maxf(absf(x) - 0.05, 0.0) / 0.95
			_steer = lerpf(_steer, x, minf(dt * 14.0, 1.0))
	var v: Vehicle = G.player.vehicle
	if v != _dono:
		release_all()
		_dono = v
		_troca(v)
	# correr automático quando o joystick passa do limite
	paint.queue_redraw()

func _paint() -> void:
	var s := paint.size
	match _mode():
		0:
			var o := stick_o if stick_id >= 0 else Vector2(330, s.y - 150)
			paint.draw_circle(o, RAD, Color(0.1, 0.02, 0.16, 0.28))
			paint.draw_arc(o, RAD, 0, TAU, 40, Color(1, 1, 1, 0.35), 2.0, true)
			paint.draw_circle(o + stick * RAD, 34.0, Color(1.0, 0.45, 0.75, 0.55))
		1:
			for k in 2:
				var c := Vector2(118 + k * 176, s.y - 128)
				var d := k * 2.0 - 1.0
				paint.draw_circle(c, 74.0, Color(1.0, 0.24, 0.56, 0.62) if _arrow.values().has(k * 2 - 1) else Color(0.1, 0.02, 0.16, 0.40))
				paint.draw_arc(c, 74.0, 0, TAU, 40, Color(1, 1, 1, 0.45), 2.0, true)
				paint.draw_colored_polygon(PackedVector2Array([c + Vector2(d * 34, 0), c + Vector2(-d * 20, -32), c + Vector2(-d * 20, 32)]), Color(1, 1, 1, 0.85))
		2: _paint_wheel(_wheel_c(), _wheel_a, WHEEL_R)
		3: _paint_wheel(Vector2(150, s.y - 120), _steer * 1.4, 62.0)
	var on := held.values()
	for k: String in _btns():
		var b: Array = _btns()[k]
		var p: Vector2 = s + b[2]
		var act: bool = on.has(k) or latched.get(k, false)
		paint.draw_circle(p, b[3], Color(1.0, 0.24, 0.56, 0.62) if act else Color(0.1, 0.02, 0.16, 0.40))
		paint.draw_arc(p, b[3], 0, TAU, 32, Color(1, 1, 1, 0.45), 2.0, true)
		var fs := 15 if b[3] > 40.0 else 12
		paint.draw_string(UI.fb, p + Vector2(-60, fs * 0.36), b[1], HORIZONTAL_ALIGNMENT_CENTER, 120, fs, UI.WHITE)

func _paint_wheel(c: Vector2, a: float, r: float) -> void:
	paint.draw_circle(c, r * 1.1, Color(0.1, 0.02, 0.16, 0.26))
	paint.draw_arc(c, r, 0, TAU, 56, Color(0.08, 0.08, 0.10, 0.85), r * 0.17, true)
	paint.draw_arc(c, r * 1.07, 0, TAU, 56, Color(1, 1, 1, 0.35), 2.0, true)
	for q: float in [0.12, PI - 0.12, PI * 0.5]:
		paint.draw_line(c, c + Vector2.from_angle(a + q) * r * 0.94, Color(0.16, 0.16, 0.19, 0.9), r * 0.16, true)
	paint.draw_circle(c, r * 0.27, Color(0.12, 0.12, 0.15, 0.95))
	var t := a - PI * 0.5
	paint.draw_arc(c, r, t - 0.10, t + 0.10, 8, Color(1.0, 0.24, 0.56, 0.95), r * 0.17, true)
