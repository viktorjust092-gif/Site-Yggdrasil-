class_name Main
extends Node3D
## Cena principal: cria os sistemas, liga as referências, controla menu, jogo, morte/prisão e atalhos globais.

const START := Vector3(966.0, 0.25, 262.0)
const PANO := [[Vector3(1010, 13, 330), Vector3(940, 9, 60)], [Vector3(300, 46, 420), Vector3(60, 34, 120)], [Vector3(1130, 16, -40), Vector3(1040, 14, 90)], [Vector3(-160, 40, 1120), Vector3(60, 10, 980)], [Vector3(-330, 104, -330), Vector3(0, 40, 0)]]

var world: World
var sky: DayNight
var player: Player
var pano: Camera3D
var pano_i := 0
var pano_t := 0.0
var play_root: Node3D
var _boot := true

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	G.main = self
	for a in OS.get_cmdline_user_args(): if a.begins_with("--shots"): get_viewport().disable_3d = true # capturas automáticas sem GPU
	UI.init()
	var menu := GameMenu.new()
	G.menu = menu
	add_child(menu)
	await get_tree().process_frame
	MapData.init()
	Mats.init()
	Props.init()
	Kit.init()
	menu.build_preview()
	play_root = Node3D.new()
	play_root.name = "Mundo"
	play_root.process_mode = PROCESS_MODE_PAUSABLE
	add_child(play_root)
	sky = DayNight.new()
	G.sky = sky
	play_root.add_child(sky)
	sky.hour = 17.7
	world = World.new()
	G.world = world
	play_root.add_child(world)
	for q: Array in [["fx", Fx], ["traffic", Traffic], ["pop", Population], ["police", Police], ["life", Life], ["lens", Lens], ["light_pool", LightPool], ["near", Near], ["field", Field], ["relva", Relva]]:
		var n: Node = q[1].new()
		n.name = q[0].capitalize()
		G.set(q[0], n)
	player = Player.new()
	player.name = "Jogador"
	G.player = player
	G.missions = Missions.new()
	G.secret_sys = Secrets.new()
	G.places = Places.new()
	G.hud = Hud.new()
	G.touch_ui = TouchUi.new()
	for n: Node in [G.fx, player, G.traffic, G.pop, G.life, G.police, G.missions, G.places, G.secret_sys, Landmarks.new(), G.lens, G.light_pool, G.near, G.field, G.relva]: play_root.add_child(n)
	add_child(G.hud)
	add_child(G.touch_ui)
	G.touch_ui.process_mode = PROCESS_MODE_PAUSABLE
	pano = Camera3D.new()
	pano.far = 52000.0
	pano.fov = 62.0
	add_child(pano)
	G.quality_changed.connect(_quality)
	_quality()
	player.place(_spawn_pos(), 0.0)
	to_menu()
	while not world.all_loaded(): await get_tree().process_frame
	_boot = false
	G.menu.do_fade(0.0, 0.8)
	print("GANGSTER CITY pronto em %d ms" % Time.get_ticks_msec())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot") or a.begins_with("--shots"):
			var scr: GDScript = load("res://tools/bot.gd")
			if scr == null or not scr.can_instantiate(): # robô com erro de script: sai na hora em vez de ficar aberto
				get_tree().quit(2)
				return
			var b: Node = scr.new()
			b.process_mode = PROCESS_MODE_ALWAYS
			add_child(b)
			break

func _quality() -> void:
	if G.opt.touch and G.state == G.S.PLAY: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not OS.has_feature("mobile"): Input.emulate_touch_from_mouse = G.opt.touch
	sky.apply_quality()

func capture() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if G.opt.touch or G.testing else Input.MOUSE_MODE_CAPTURED

func _spawn_pos() -> Vector3:
	var h: Vector3 = G.places.home_spawn()
	return h if h != Vector3.INF else START

# ---------------------------------------------------------------- estados
func to_menu() -> void:
	get_tree().paused = false
	if G.missions.is_active(): G.missions.fail("Missão abandonada")
	G.police.clear()
	if player.vehicle: player.exit_vehicle(true)
	G.set_state(G.S.MENU)
	player.visible = false
	player.locked = true
	pano_i = 0
	pano_t = 0.0
	G.cam = pano
	pano.make_current()
	G.menu.open_main()

func play() -> void:
	if _boot: return
	G.menu._clear()
	await G.menu.do_fade(1.0, 0.35).finished
	player.visible = true
	player.locked = false
	player.revive(_spawn_pos())
	if player.global_position.distance_to(START) < 2.0: player.yaw = 0.35
	player.velocity = Vector3.ZERO
	G.cam = player.cam
	player.cam.make_current()
	world.focus = player.global_position
	world.force_load(player.global_position)
	G.set_state(G.S.PLAY)
	capture()
	G.menu.do_fade(0.0, 0.6)
	G.say("GANGSTER CITY", "Praia do Flamingo  •  %s" % sky.clock())
	if G.missions_done.is_empty(): G.hint.emit("Siga os feixes dourados para iniciar missões. Lojas aparecem no mapa." if G.opt.touch else "Siga os feixes dourados para iniciar missões. Aperte M para ver lojas e casas no mapa.")

func new_game() -> void:
	G.reset_progress()
	player.weapons.default_ammo()
	player.weapons.select(1)
	G.places.refresh()
	for i in G.secret_sys.flam.size(): G.secret_sys.flam[i].visible = true
	sky.hour = 17.7
	play()

func game_over(kind: String) -> void:
	if G.state != G.S.PLAY: return
	var cost := mini(int(G.money * 0.1) + (100 if kind == "wasted" else 250), G.money)
	G.set_state(G.S.DEAD)
	G.stats[kind] += 1
	player.locked = true
	Sfx.ui("fail")
	Engine.time_scale = 0.35
	G.menu.open_down(kind, cost)
	G.missions.on_player_down()
	await get_tree().create_timer(2.8, true, false, true).timeout
	await G.menu.do_fade(1.0, 0.4).finished
	Engine.time_scale = 1.0
	G.menu._clear()
	if cost > 0: G.add_money(-cost)
	G.police.clear()
	var home: Vector3 = G.places.home_spawn()
	var p := home
	if home == Vector3.INF or kind == "busted":
		# hospital / delegacia: calçada do cruzamento mais próximo dentro da cidade
		var n: Vector2 = MapData.nodes[MapData.nearest_node(_town_near(player.global_position))]
		if kind == "busted" and MapData.in_cap(n): n = Vector2.ZERO
		p = Vector3(n.x + 10.5, 0.3 + Terra.town_y(n), n.y + 10.5)
	player.revive(p)
	world.focus = p
	world.force_load(p)
	sky.hour = fmod(sky.hour + 3.0, 24.0)
	G.set_state(G.S.PLAY)
	capture()
	G.menu.do_fade(0.0, 0.6)
	G.save_game()

## centro urbano mais próximo (na capital, o próprio quarteirão)
func _town_near(p: Vector3) -> Vector2:
	var q := Vector2(p.x, p.z)
	if MapData.in_cap(q): return q.clamp(Vector2(-700, -700), Vector2(700, 700))
	var t: Vector2 = Terra.nearest_town(q).pos
	return t if t.distance_to(q) < q.length() else Vector2.ZERO

## viagem rápida de táxi até a rua mais próxima do ponto
func fast_travel(to: Vector2, cost: int) -> void:
	G.menu._clear()
	await G.menu.do_fade(1.0, 0.45).finished
	if player.vehicle: player.exit_vehicle(true)
	var n: Vector2 = MapData.nodes[MapData.nearest_node(to)]
	var y := MapData.road_y(n)
	player.place(Vector3(n.x + 10.5, maxf(MapData.height(n.x + 10.5, n.y + 10.5), y) + 0.5, n.y + 10.5))
	G.add_money(-cost)
	world.force_load(player.global_position)
	sky.hour = fmod(sky.hour + player.global_position.distance_to(Vector3.ZERO) / 40000.0, 24.0)
	G.menu.close()
	G.menu.do_fade(0.0, 0.7)
	G.say(MapData.place(n).to_upper(), "Corrida de táxi  •  $%s" % Hud.fmt(cost))
	G.save_game()

func sleep_to(h: float) -> void:
	G.menu._clear()
	await G.menu.do_fade(1.0, 0.5).finished
	sky.hour = h
	player.hp = 100.0
	G.police.clear()
	G.menu.close()
	G.menu.do_fade(0.0, 0.8)
	G.say("NOVO DIA" if h < 12.0 else "DESCANSADO", sky.clock())

# ---------------------------------------------------------------- quadro
func _process(dt: float) -> void:
	if not world or not player: return
	if G.state == G.S.MENU:
		pano_t += dt / 26.0
		if pano_t >= 1.0:
			pano_t = 0.0
			pano_i = (pano_i + 1) % PANO.size()
		var a: Array = PANO[pano_i]
		var side: Vector3 = (a[1] - a[0]).cross(Vector3.UP).normalized()
		pano.look_at_from_position(a[0] + side * (pano_t - 0.5) * 34.0 + Vector3.UP * sin(pano_t * PI) * 3.0, a[1])
		world.focus = pano.global_position
	else: world.focus = player.global_position

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("toggle_mode"): G.set_ultra(not G.ultra)
	elif e.is_action_pressed("toggle_fps"): G.set_opt("show_fps", not G.opt.show_fps)
	elif e.is_action_pressed("toggle_touch"):
		G.set_opt("touch", not G.opt.touch)
		if G.state == G.S.PLAY: capture()

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_GO_BACK_REQUEST and G.menu:
		if G.state == G.S.PLAY: G.menu.open_pause()
		elif G.menu._back.is_valid(): G.menu._back.call()
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and G.state == G.S.PLAY and not G.testing and OS.has_feature("mobile"): G.menu.open_pause()

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	G.save_game()
