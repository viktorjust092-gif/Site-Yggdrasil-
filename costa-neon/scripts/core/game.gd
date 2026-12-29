extends Node
## Autoload G: configurações, economia, progresso, sinais globais e referências dos sistemas.

signal quality_changed
signal money_changed(v: int, delta: int)
signal notice(title: String, sub: String)
signal hint(text: String)
signal state_changed

enum S { MENU, PLAY, PAUSE, DEAD }

const SAVE := "user://gangster_city.cfg"
const PRESETS := {
	true: {reflections = true, glow = true, beams = true, shadows = 2, scale = 0.85, radius = 3, grade = true, probe = true, blur = true, detail = true},
	false: {reflections = false, glow = false, beams = false, shadows = 0, scale = 0.65, radius = 1, grade = false, probe = false, blur = false, detail = false},
}

var ultra := true
var opt := {reflections = true, glow = true, beams = true, shadows = 2, scale = 0.85, radius = 3, grade = true, probe = true, blur = true, detail = true, blur_k = 1.0,
	vista = 2, dynamic_res = true, touch = false, show_fps = false, sens = 1.0, volume = 0.8, music = 0.6, vibrate = true, invert_y = false, manche_inv = false, day_minutes = 24.0, steer_mode = 0, steer_k = 1.0, assist = true}
var state := S.MENU
var money := 250
var missions_done := {}
var secrets := {}
var has_raygun := false
var ammo_save := {}
var owned := {}               ## itens permanentes: fuzil, dano, casas ("casa_x")
var garage: Array = []        ## [{id, cor}]
var spawn_home := ""
var style := {corpo = 0, pele = Color("b97a50"), camisa = Color("ff3d7f"), camisa2 = Color("ffe9c9"), calca = Color("1d2740"), cabelo = Color("1a100b"), tenis = Color("f2f2ee"),
	estampa = 2, manga = 1, bermuda = 0, porte = 0.3, chapeu = 0, oculos = 1, costas = 0, cor_acc = Color("15161c")}
var best_race := 0.0
var stats := {kills = 0, stolen = 0, busted = 0, wasted = 0, jumps = 0}

# referências (preenchidas por main.gd)
var main: Node
var world: Node
var sky: Node
var player: Node
var traffic: Node
var pop: Node
var police: Node
var missions: Node
var secret_sys: Node
var places: Node
var fx: Node
var life: Node
var lens: Node
var near: Node
var field: Node
var relva: Node
var light_pool: Node
var hud: Node
var menu: Node
var touch_ui: Node
var cam: Camera3D
var testing := false
var time := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("mobile"): opt.touch = true
	load_game()

func _process(dt: float) -> void:
	if not get_tree().paused:
		time += dt
	RenderingServer.global_shader_parameter_set("g_time", fmod(time, 3600.0))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST: save_game()
	if what == NOTIFICATION_APPLICATION_PAUSED and state == S.PLAY and menu: menu.open_pause()

func is_play() -> bool: return state == S.PLAY

func set_state(s: S) -> void:
	state = s
	state_changed.emit()

func add_money(d: int) -> void:
	money = maxi(0, money + d)
	money_changed.emit(money, d)
	if d > 0: Sfx.ui("cash")

## compra com verificação de saldo
func pay(v: int) -> bool:
	if money < v:
		Sfx.ui("empty")
		hint.emit("Dinheiro insuficiente")
		return false
	add_money(-v)
	Sfx.ui("cash")
	return true

func say(title: String, sub := "") -> void: notice.emit(title, sub)

## alcance da câmera em metros conforme a opção "Distância de visão"
func alcance() -> float: return [5000.0, 16000.0, 52000.0][opt.vista]

func set_ultra(v: bool) -> void:
	ultra = v
	opt.merge(PRESETS[v], true)
	quality_changed.emit()
	say("MODO " + ("ULTRA SNAPDRAGON 7s" if v else "LEVE"), "Realista cinematográfico" if v else "FPS máximo, aparelho frio")

func set_opt(k: String, v: Variant) -> void:
	opt[k] = v
	quality_changed.emit()

func vibrate(ms: int) -> void:
	if opt.vibrate and OS.has_feature("mobile"): Input.vibrate_handheld(ms)

func save_game() -> void:
	if testing: return
	var c := ConfigFile.new()
	for k: String in opt: c.set_value("opt", k, opt[k])
	c.set_value("opt", "ultra", ultra)
	c.set_value("game", "money", money)
	c.set_value("game", "missions", missions_done)
	c.set_value("game", "secrets", secrets)
	c.set_value("game", "raygun", has_raygun)
	c.set_value("game", "owned", owned)
	c.set_value("game", "garage", garage)
	c.set_value("game", "home", spawn_home)
	c.set_value("game", "style", style)
	c.set_value("game", "best_race", best_race)
	c.set_value("game", "stats", stats)
	if player and player.weapons: c.set_value("game", "ammo", player.weapons.dump())
	c.save(SAVE)

func load_game() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--bot"): testing = true
	if testing: return
	var c := ConfigFile.new()
	if c.load(SAVE) != OK: return
	for k: String in opt:
		var v: Variant = c.get_value("opt", k, opt[k])
		if typeof(v) == typeof(opt[k]): opt[k] = v
	ultra = c.get_value("opt", "ultra", true)
	money = c.get_value("game", "money", money)
	missions_done = c.get_value("game", "missions", {})
	secrets = c.get_value("game", "secrets", {})
	has_raygun = c.get_value("game", "raygun", false)
	best_race = c.get_value("game", "best_race", 0.0)
	stats.merge(c.get_value("game", "stats", {}), true)
	ammo_save = c.get_value("game", "ammo", {})
	owned = c.get_value("game", "owned", {})
	garage = c.get_value("game", "garage", [])
	spawn_home = c.get_value("game", "home", "")
	style.merge(c.get_value("game", "style", {}), true)

func reset_progress() -> void:
	money = 250
	missions_done = {}
	secrets = {}
	has_raygun = false
	best_race = 0.0
	ammo_save = {}
	owned = {}
	garage = []
	spawn_home = ""
	stats = {kills = 0, stolen = 0, busted = 0, wasted = 0, jumps = 0}
	save_game()
	money_changed.emit(money, 0)
