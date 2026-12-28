extends Node
## Estado global: opcoes, salvamento, inventario, atributos.
signal changed
signal toast(text: String)
const SAVE := "user://shockwave_save.dat"
const OPT := "user://shockwave_opt.dat"
var opt := {sens = 1.0, sfx = .8, mus = .6, glow = true, scale = 1.0, assist = true, voz = false, fov = 78.0, mirror = true, shaft = true, grade = true, auto = true, invert = false, left = false}
var rec := {} # recordes dos modos
var s := {}
var mode := "campanha"
var boon := {}
var touch := false
var world: Node
var bot := false

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	touch = OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--touch"); bot = OS.get_cmdline_user_args().has("--bot") or OS.get_cmdline_user_args().has("--sim")
	if OS.has_feature("mobile"): opt.scale = .8
	if FileAccess.file_exists(OPT):
		var d = FileAccess.open(OPT, FileAccess.READ).get_var()
		if d is Dictionary:
			for k in d.get("opt", {}): opt[k] = d.opt[k]
			rec = d.get("rec", {})
	_keys(); apply_opt()
func apply_opt() -> void:
	get_viewport().scaling_3d_scale = opt.scale
	if not bot: Engine.max_fps = 60
func save_opt() -> void:
	var f := FileAccess.open(OPT, FileAccess.WRITE)
	if f: f.store_var({opt = opt, rec = rec})
	apply_opt()
func _keys() -> void:
	var m := {"frente":[KEY_W, KEY_UP], "tras":[KEY_S, KEY_DOWN], "esq":[KEY_A, KEY_LEFT], "dir":[KEY_D, KEY_RIGHT], "pular":[KEY_SPACE], "agachar":[KEY_C, KEY_CTRL], "correr":[KEY_SHIFT], "usar":[KEY_E], "recarregar":[KEY_R], "arma+":[KEY_1], "poder+":[KEY_2], "municao":[KEY_B], "kit":[KEY_Q], "pilha":[KEY_F], "arsenal":[KEY_TAB], "mapa":[KEY_M], "pausa":[KEY_ESCAPE], "golpe":[KEY_V], "atirar":[], "poder":[], "mirar":[KEY_Z]}
	var pad := {"pular":JOY_BUTTON_A, "agachar":JOY_BUTTON_B, "usar":JOY_BUTTON_X, "recarregar":JOY_BUTTON_Y, "arma+":JOY_BUTTON_RIGHT_SHOULDER, "poder+":JOY_BUTTON_LEFT_SHOULDER, "correr":JOY_BUTTON_LEFT_STICK, "golpe":JOY_BUTTON_RIGHT_STICK, "kit":JOY_BUTTON_DPAD_UP, "pilha":JOY_BUTTON_DPAD_LEFT, "municao":JOY_BUTTON_DPAD_RIGHT, "mapa":JOY_BUTTON_DPAD_DOWN, "arsenal":JOY_BUTTON_BACK, "pausa":JOY_BUTTON_START}
	for a in m:
		InputMap.add_action(a, .4)
		for k in m[a]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
		if pad.has(a): var e := InputEventJoypadButton.new(); e.button_index = pad[a]; InputMap.action_add_event(a, e)
	for q in [["atirar", MOUSE_BUTTON_LEFT, JOY_AXIS_TRIGGER_RIGHT], ["poder", MOUSE_BUTTON_RIGHT, JOY_AXIS_TRIGGER_LEFT]]:
		if not touch: var e := InputEventMouseButton.new(); e.button_index = q[1]; InputMap.action_add_event(q[0], e)
		var j := InputEventJoypadMotion.new(); j.axis = q[2]; j.axis_value = 1; InputMap.action_add_event(q[0], j)

func fresh(diff: int, full := false) -> Dictionary:
	var d := {volta = 1, diff = diff, hp = 100.0, charge = 60.0, shield = 0.0, money = 60, ether = 0, w = {"gancho":{mag = 0, sel = 0, up = {}}}, ammo = {}, p = {"arco":1}, valves = [], eq = [], slots = 3, item = {kit = 1, pilha = 1, gazua = 1},
		cw = "gancho", cp = "arco", dist = {}, open = ["cais"], hub = false, free = 0, drain = 0, scan = {}, logs = [], choice = {}, contracts = [], cdone = 0, time = 0.0, eco = {}, kills = 0, deaths = 0, endings = [], day = 0, where = "cais", hpup = 0, chup = 0}
	if full: give_weapon("faisca", d)
	return d
func has_save() -> bool: return FileAccess.file_exists(SAVE)
func save_game() -> void:
	if mode != "campanha" or s.is_empty() or bot: return
	var f := FileAccess.open(SAVE + ".tmp", FileAccess.WRITE)
	if f == null: toast.emit("Não foi possível salvar o jogo"); return
	f.store_var(s); f.close(); DirAccess.rename_absolute(SAVE + ".tmp", SAVE)
func load_game() -> bool:
	if not has_save(): return false
	var d = FileAccess.open(SAVE, FileAccess.READ).get_var()
	if not d is Dictionary or not d.has("volta"): return false
	s = fresh(int(d.diff))
	for k in d: s[k] = d[k]
	return true

func df() -> Dictionary: return DB.DIFF[s.diff]
func attr(k: String) -> float:
	var t := 0.0
	for v in s.eq: t += float(DB.VALVES[v].m.get(k, 0.0))
	t += int(s.eco.get(k, 0)) * float({"gun":.03, "hp":8.0, "power":.04}.get(k, 0.0)) # moradores da Estacao Zero
	return t + float(boon.get(k, 0.0))
func max_hp() -> float: return 100.0 + s.hpup * 20 + attr("hp")
func max_charge() -> float: return 100.0 + s.chup * 20
func max_shield() -> float: return 35.0 + attr("shield")
func price(v: int) -> int: return maxi(1, int(v * (1.0 - minf(.5, attr("shop"))) * (1.0 + .12 * (s.volta - 1))))
func money(n: int) -> void:
	if n > 0: n = int(n * (1.0 + attr("money")))
	s.money += n; changed.emit()
func ether(n: int) -> void: s.ether += n; changed.emit()
func pay(n: int) -> bool:
	if s.money < n: Snd.play("deny"); toast.emit("Engrenagens insuficientes"); return false
	s.money -= n; Snd.play("coin"); changed.emit(); return true
func mag_size(id: String) -> int: return int(DB.WEAPONS[id].mag * (1.0 + .3 * int(s.w[id].up.get("pente", 0))))
func give_weapon(id: String, to = null) -> bool:
	var d: Dictionary = s if to == null else to
	if d.w.has(id): give_ammo(id, 0, int(DB.WEAPONS[id].mag)); return false
	d.w[id] = {mag = int(DB.WEAPONS[id].mag), sel = 0, up = {}}; d.ammo[id] = [int(DB.WEAPONS[id].mag) * 2, 0, 0]; d.cw = id
	changed.emit(); return true
func give_ammo(id: String, k: int, n: int) -> int:
	if id == "gancho" or not s.ammo.has(id): return 0
	var mx: int = DB.WEAPONS[id].max if k == 0 else int(DB.WEAPONS[id].max * .5)
	var add: int = clampi(n, 0, maxi(0, mx - s.ammo[id][k])); s.ammo[id][k] += add; changed.emit(); return add
func give_power(id: String) -> void:
	if not s.p.has(id): s.p[id] = 1; s.cp = id
	changed.emit()
func give_item(id: String, n := 1) -> bool:
	if s.item[id] >= DB.ITEMS[id].max: return false
	s.item[id] = mini(DB.ITEMS[id].max, s.item[id] + n); changed.emit(); return true
func dist(id: String) -> Dictionary:
	if not s.dist.has(id): s.dist[id] = {obj = 0, prog = 0, got = {}, side = {}, done = false, zone = 0, seen = [], bell = 0}
	return s.dist[id]
func ddef(id: String) -> Dictionary:
	for d in Story.D:
		if d.id == id: return d
	return {}
func dindex(id: String) -> int:
	for i in Story.D.size():
		if Story.D[i].id == id: return i
	return 0
func record(k: String, v: float) -> bool:
	if v > float(rec.get(k, 0)): rec[k] = v; save_opt(); return true
	return false
func fmt_time(t: float) -> String: return "%dh%02d" % [int(t / 3600), int(t / 60) % 60]
