class_name Missions
extends Node3D
## Missões com objetivos encadeados. Cada etapa é um Dictionary:
## txt, pos (Vector3|Callable), r, go (chamada ao iniciar), upd (Callable(dt)->bool conclui), t (tempo limite), car (exige veículo)

const INFO := [
	{id = "corrida", nome = "Maré Alta", sub = "Corrida de rua na avenida litorânea", rew = 6000, pos = Vector3(966.5, 0.05, 330), hora = -1.0},
	{id = "carga", nome = "Carga Quente", sub = "Entregue o furgão com a polícia na cola", rew = 9000, pos = Vector3(-120, 0.12, 611), hora = -1.0},
	{id = "porto", nome = "Ferrugem e Chumbo", sub = "Emboscada contra os Neon Vipers no cais", rew = 14000, pos = Vector3(156, 0.12, 730.5), hora = -1.0},
	{id = "luzes", nome = "Luzes no Mar", sub = "O que o faroleiro viu naquela noite?", rew = 25000, pos = Vector3(880, -0.42, -868), hora = 21.3},
]

var markers := {}
var active := {}
var steps: Array = []
var si := -1
var time_left := -1.0
var target := Vector3.INF
var route := PackedVector2Array()
var beam: MeshInstance3D
var _rt := 0.0
var mcar: Vehicle
var rivals: Array[Vehicle] = []
var foes: Array[Npc] = []
var cp := 0
var cps := PackedVector2Array()
var race_t := 0.0
var _count := 0.0
var flag := 0
var cleared := false

func _ready() -> void:
	for m: Dictionary in INFO:
		var root := Node3D.new()
		m = m.duplicate()
		root.position = ground(m.pos)
		root.add_child(_beam(Color(1.0, 0.75, 0.15), 46.0, 1.0))
		var l := Label3D.new()
		l.text = "MISSÃO\n" + m.nome
		l.font = load("res://assets/barlow6.woff2")
		l.font_size = 72
		l.outline_size = 18
		l.pixel_size = 0.008
		l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		l.modulate = Color(1.0, 0.85, 0.4)
		l.outline_modulate = Color(0.1, 0.03, 0.05)
		l.position.y = 3.4
		l.visibility_range_end = 90.0
		l.visibility_range_begin = 7.0
		root.add_child(l)
		add_child(root)
		markers[m.id] = root
	beam = _beam(Color(0.1, 0.85, 1.0), 60.0, 1.6)
	beam.visible = false
	add_child(beam)

static func ground(p: Vector3) -> Vector3:
	return Vector3(p.x, maxf(p.y, MapData.height(p.x, p.z)), p.z)

static func _beam(c: Color, h: float, r: float) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	b.mesh = Props.mesh.cone_beam
	b.material_override = Mats.m.marker
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.transform = Transform3D(Basis.from_scale(Vector3(r, h, r)) * Basis(Vector3.RIGHT, PI), Vector3.ZERO)
	b.set_instance_shader_parameter("beam_color", c)
	b.set_instance_shader_parameter("strength", 1.0)
	return b

func set_target(p: Vector3) -> void:
	target = p
	beam.visible = p != Vector3.INF
	if beam.visible: beam.position = ground(p)
	_rt = 0.0

func is_active() -> bool: return not active.is_empty()

func prompt_at(p: Vector3, in_car: bool) -> Dictionary:
	if not is_active():
		for m: Dictionary in INFO:
			if p.distance_to(ground(m.pos)) < (6.0 if in_car else 2.6): return {text = "Iniciar missão: " + m.nome, call = start.bind(m)}
	elif si >= 0 and steps[si].has("use") and target != Vector3.INF and p.distance_to(target) < (6.0 if in_car else 3.0):
		return {text = steps[si].use, call = _use}
	if G.places: return G.places.prompt_at(p, in_car)
	return {}

func _use() -> void:
	flag += 1
	Sfx.ui("check")

func start(m: Dictionary) -> void:
	active = m
	si = -1
	flag = 0
	cp = 0
	cleared = false
	for k: String in markers: markers[k].visible = false
	if m.hora >= 0.0 and G.sky.night < 0.8: G.sky.hour = m.hora
	G.say(m.nome.to_upper(), m.sub)
	Sfx.ui("star", -4.0, 1.5)
	steps = call("_m_" + m.id)
	_next()

func _next() -> void:
	si += 1
	flag = 0
	set_target(Vector3.INF)
	time_left = -1.0
	if si >= steps.size():
		_win()
		return
	var s: Dictionary = steps[si]
	if s.has("go"): (s.go as Callable).call()
	if s.has("pos"): set_target(s.pos)
	if s.has("t"): time_left = s.t
	G.hud.objective(s.txt)

func _win() -> void:
	var m := active
	var first: bool = not G.missions_done.has(m.id)
	G.missions_done[m.id] = G.missions_done.get(m.id, 0) + 1
	var r: int = m.rew if first else int(m.rew * 0.35)
	G.add_money(r)
	Sfx.ui("win")
	G.say("MISSÃO CUMPRIDA", "%s  •  +$%s" % [m.nome, Hud.fmt(r)])
	_cleanup()
	G.save_game()

func fail(why: String) -> void:
	if not is_active(): return
	Sfx.ui("fail")
	G.say("MISSÃO FRACASSADA", why)
	_cleanup()

func _cleanup() -> void:
	active = {}
	steps = []
	si = -1
	time_left = -1.0
	set_target(Vector3.INF)
	route = PackedVector2Array()
	G.hud.objective("")
	for k: String in markers: markers[k].visible = true
	if mcar:
		mcar.mission_lock = false
		mcar = null
	for r in rivals:
		r.mission_lock = false
		r.throttle = 0.0
		r.brake = 1.0
	rivals.clear()
	for f in foes:
		f.mission = false
	foes.clear()
	if G.secret_sys: G.secret_sys.force_monster = false

func on_enter(_v: Vehicle) -> void: pass
func on_exit(_v: Vehicle) -> void: pass
func on_cleared() -> void: cleared = true
func on_player_down() -> void: fail("Você caiu")

func _physics_process(dt: float) -> void:
	if not G.is_play(): return
	_rt -= dt
	if _rt <= 0.0:
		_rt = 0.7
		var t := target
		if t == Vector3.INF and G.hud.waypoint != Vector3.INF: t = G.hud.waypoint
		var p: Vector3 = G.player.global_position
		if t != Vector3.INF and p.distance_to(t) > 60.0:
			route = MapData.route(Vector2(p.x, p.z), Vector2(t.x, t.z))
			route.append(Vector2(t.x, t.z))
			var pp := Vector2(p.x, p.z) # descarta cruzamentos que já ficaram para trás
			while route.size() > 1 and (route[1] - route[0]).dot(pp - route[0]) > 0.0 and absf((route[1] - route[0]).normalized().cross(pp - route[0])) < 16.0: route.remove_at(0)
		else: route = PackedVector2Array()
	if not is_active(): return
	var s: Dictionary = steps[si]
	if time_left > 0.0:
		time_left -= dt
		if time_left <= 0.0:
			fail("O tempo acabou")
			return
	if mcar and mcar.dead:
		fail("O veículo foi destruído")
		return
	if s.has("upd"):
		if (s.upd as Callable).call(dt): _next()
		return
	if s.has("use"):
		if flag > 0: _next()
		return
	if target != Vector3.INF:
		var p: Vector3 = G.player.global_position
		var d := Vector2(p.x - target.x, p.z - target.z).length()
		if d < s.get("r", 6.0) and (not s.has("car") or G.player.vehicle == mcar): _next()

func _give_car(kind: String, p: Vector3, yaw: float, c: Color) -> void:
	G.traffic.clear_near(p, 8.0)
	mcar = G.traffic.take(kind, p, yaw, c)
	if mcar == null: # pool cheio: libera o carro civil mais distante
		G.traffic.drop(G.traffic.cars[0])
		mcar = G.traffic.take(kind, p, yaw, c)
	mcar.mission_lock = true
	G.traffic.adopt(mcar)

# ---------------------------------------------------------------- 1. corrida
func _m_corrida() -> Array:
	cps = PackedVector2Array()
	var i0 := MapData.ring_index(Vector2(980, 300))
	var n := MapData.ring_pts.size()
	for k in range(1, 13): cps.append(MapData.ring_pts[posmod(i0 - k * 13, n)])
	var s := MapData.ring_pts[i0]
	return [
		{txt = "Entre no carro de corrida", go = func() -> void: _give_car("solar", Vector3(s.x + 2.4, 0.1, s.y), 0.0, Color("ff2f86")),
			upd = func(_d: float) -> bool: set_target(mcar.global_position); return G.player.vehicle == mcar},
		{txt = "Prepare-se...", go = func() -> void:
			_count = 3.99
			G.police.suspended = true
			for q in 2:
				var p := Vector3(s.x - 2.6 + q * 0.0, 0.1, s.y + 2.0 + q * 8.0)
				G.traffic.clear_near(p, 5.0)
				var r: Vehicle = G.traffic.take(["falena", "ciclone"][q], p, 0.0, [Color("1fd6e0"), Color("f7b11d")][q])
				if r:
					r.mission_lock = true
					r.npc_driver = true
					r.set_mode(Vehicle.M.DYN)
					r.set_meta("cp", 0)
					rivals.append(r), upd = _race_count},
		{txt = "Passe pelos checkpoints!", t = 20.0, go = func() -> void: cp = 0; race_t = 0.0; set_target(Vector3(cps[0].x, 0, cps[0].y)), upd = _race},
	]

func _race_count(dt: float) -> bool:
	var a := int(_count)
	_count -= dt
	G.player.vehicle.linear_velocity *= 0.0 if G.player.vehicle else 1.0
	if int(_count) != a:
		if int(_count) > 0:
			G.hud.big(str(int(_count)))
			Sfx.ui("check", -4.0, 0.7)
		else:
			G.hud.big("JÁ!")
			Sfx.ui("check", 0.0, 1.4)
	if _count <= 1.0:
		G.police.suspended = false
		return true
	return false

func _race(dt: float) -> bool:
	race_t += dt
	for r in rivals:
		var k: int = r.get_meta("cp")
		if r.dead: continue
		if k >= cps.size():
			r.throttle = 0.0
			r.brake = 1.0
			continue
		# segue os pontos do anel até o próximo checkpoint
		var p := Vector2(r.global_position.x, r.global_position.z)
		var i := MapData.ring_index(p)
		var look := MapData.ring_pts[posmod(i - 3, MapData.ring_pts.size())]
		r.ai_drive(Vector3(look.x, 0, look.y), 30.0 + (4.0 if k < cp else 0.0), dt)
		if p.distance_to(cps[k]) < 16.0: r.set_meta("cp", k + 1)
	if G.player.vehicle != mcar:
		if race_t > 4.0: fail("Você abandonou o carro"); return false
	var pp: Vector3 = G.player.global_position
	if Vector2(pp.x, pp.z).distance_to(cps[cp]) < 13.0:
		cp += 1
		if cp >= cps.size():
			var place := 1
			for r in rivals: if r.get_meta("cp") >= cps.size(): place += 1
			if G.best_race == 0.0 or race_t < G.best_race: G.best_race = race_t
			G.hud.big("%dº LUGAR  %.1fs" % [place, race_t])
			if place > 1: fail("Terminou em %dº. Só o primeiro leva o prêmio" % place); return false
			return true
		Sfx.ui("check")
		time_left += 9.0
		set_target(Vector3(cps[cp].x, 0, cps[cp].y))
		G.hud.objective("Checkpoint %d de %d" % [cp + 1, cps.size()])
	return false

# ---------------------------------------------------------------- 2. carga
func _m_carga() -> Array:
	var drop := Vector3(-606, 0.05, 240)
	return [
		{txt = "Pegue o furgão no pátio do porto", go = func() -> void: _give_car("van", Vector3(-96, 0.1, 605.6), PI * 0.5, Color("f2f0ea")),
			upd = func(_d: float) -> bool: set_target(mcar.global_position); return G.player.vehicle == mcar},
		{txt = "A carga foi denunciada! Leve o furgão ao Jardim Tucano", pos = drop, r = 9.0, car = true, t = 170.0,
			go = func() -> void: G.police.set_heat(2.4); G.police.last_pos = G.player.global_position},
		{txt = "Despiste a polícia para finalizar a entrega", go = func() -> void: cleared = G.police.stars == 0; mcar.mission_lock = false; mcar = null, t = 150.0,
			upd = func(_d: float) -> bool: return cleared or G.police.stars == 0},
	]

# ---------------------------------------------------------------- 3. porto
func _wave(pts: Array) -> void:
	for p: Vector3 in pts:
		var n: Npc = G.pop.take(Npc.R.GANG, p)
		if n:
			n.mission = true
			foes.append(n)

func _foes_left() -> int:
	var c := 0
	for f in foes: if not f.is_down() and f.role == Npc.R.GANG: c += 1
	return c

func _wave_upd(_d: float) -> bool:
	var c := _foes_left()
	G.hud.objective("Elimine os Neon Vipers  •  restam %d" % c)
	if c > 0:
		for f in foes:
			if not f.is_down():
				set_target(f.global_position)
				break
	return c == 0

func _m_porto() -> Array:
	foes.clear()
	return [
		{txt = "Vá até o cais sul, entre os guindastes", pos = Vector3(60, 0.3, 1022), r = 24.0, go = func() -> void: G.player.weapons.give_ammo(1.0)},
		{txt = "É uma emboscada!", go = func() -> void:
			G.police.suspended = true
			G.say("EMBOSCADA!", "Use a cobertura dos contêineres")
			_wave([Vector3(30, 0.4, 1034), Vector3(42, 0.4, 1040), Vector3(80, 0.4, 1036), Vector3(96, 0.4, 1026)]), upd = _wave_upd},
		{txt = "Reforços chegando!", go = func() -> void:
			G.player.weapons.give_ammo(0.5)
			G.pop.pick.spawn("health", Vector3(60, 0.7, 1016), 0, Callable(), 120.0)
			_wave([Vector3(10, 0.4, 1026), Vector3(18, 0.4, 1044), Vector3(108, 0.4, 1040), Vector3(116, 0.4, 1024), Vector3(62, 0.4, 1046)]), upd = _wave_upd},
		{txt = "Recolha a maleta dos Vipers", go = func() -> void:
			G.police.suspended = false
			flag = 0
			G.pop.pick.spawn("case", Vector3(62, 0.8, 1040), 0, func() -> void: flag = 1, 600.0)
			set_target(Vector3(62, 0.3, 1040)), upd = func(_d: float) -> bool: return flag > 0},
		{txt = "Volte ao contato no porto", pos = Vector3(156, 0.12, 730.5), r = 7.0},
	]

# ---------------------------------------------------------------- 4. luzes no mar
func _m_luzes() -> Array:
	var c1 := ground(Vector3(905, 0, -893))
	var c2 := ground(Vector3(1052, 0, -420))
	var c3 := Vector3(1112, 0.9, 52)
	var hill := ground(Vector3(-480, 0, -462))
	return [
		{txt = "Examine o diário do faroleiro na base do farol", pos = c1, use = "Ler o diário"},
		{txt = "“Luzes verdes caíram na areia.” Procure marcas na praia", pos = c2, use = "Examinar a areia queimada",
			go = func() -> void: G.hint.emit("Diário: “Elas vêm do morro e apagam no mar. Algo lá embaixo responde.”")},
		{txt = "Siga até o píer e encontre o pescador", pos = c3, use = "Falar com o pescador",
			go = func() -> void: G.hint.emit("A areia virou vidro. Um fragmento metálico vibra na sua mão.")},
		{txt = "Pegue um barco e vá até a boia em mar aberto", pos = Vector3(1370, MapData.WATER_Y, 70), r = 22.0,
			go = func() -> void: G.hint.emit("Pescador: “O Leviatã acorda quando o céu fica verde. Leve o barco... e reze.”")},
		{txt = "Sobreviva ao Leviatã!", t = 200.0, go = func() -> void: G.secret_sys.force_monster = true; _count = 45.0,
			upd = func(d: float) -> bool:
				_count -= d
				time_left = maxf(_count, 0.1) + 0.5
				return _count <= 0.0 or G.secret_sys.monster_hp <= 0.0},
		{txt = "A luz verde aponta para o Morro do Sussurro. Suba ao topo", pos = hill, r = 16.0,
			go = func() -> void: G.secret_sys.force_monster = false; G.hint.emit("O monstro recua. No horizonte, feixes verdes sobem do morro.")},
		{txt = "Toque o obelisco sob o disco voador", pos = ground(Vector3(-480, 0, -480)), use = "Tocar o obelisco"},
	]
