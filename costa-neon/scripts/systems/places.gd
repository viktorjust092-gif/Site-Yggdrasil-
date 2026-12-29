class_name Places
extends Node3D
## Economia do mapa: lojas de roupas, armas, concessionárias, oficinas e casas próprias com garagem.

## tipo, id, nome, nó da malha, braço (dx,dz), preço
static var LIST := [
	["roupa", "r1", "Maré Moda", Vector2i(1, 0), Vector2i(1, 0), 0],
	["roupa", "r2", "Flamingo Fashion", Vector2i(7, 1), Vector2i(0, 1), 0],
	["roupa", "r3", "Brechó Tucano", Vector2i(-4, 2), Vector2i(1, 0), 0],
	["arma", "a1", "Chumbo Grosso", Vector2i(3, -2), Vector2i(0, 1), 0],
	["arma", "a2", "Arsenal do Porto", Vector2i(0, 5), Vector2i(1, 0), 0],
	["arma", "a3", "Pólvora & Cia", Vector2i(-6, 1), Vector2i(0, 1), 0],
	["carro", "c1", "Prisma Motors", Vector2i(2, 1), Vector2i(-1, 0), 0],
	["carro", "c2", "Orla Exóticos", Vector2i(7, -2), Vector2i(0, -1), 0],
	["carro", "c3", "Feirão do Porto", Vector2i(-2, 5), Vector2i(1, 0), 0],
	["oficina", "o1", "Oficina do Tião", Vector2i(-2, 3), Vector2i(0, 1), 0],
	["oficina", "o2", "Neon Garage", Vector2i(4, -4), Vector2i(1, 0), 0],
	["oficina", "o3", "Lanternagem da Orla", Vector2i(6, 3), Vector2i(0, -1), 0],
	["casa", "casa_kit", "Kitnet do Centro", Vector2i(-1, -1), Vector2i(0, 1), 6000],
	["casa", "casa_jardim", "Casa do Jardim Tucano", Vector2i(-5, 3), Vector2i(1, 0), 22000],
	["casa", "casa_loft", "Loft do Porto", Vector2i(3, 5), Vector2i(0, 1), 38000],
	["casa", "casa_praia", "Casa de Praia", Vector2i(7, -4), Vector2i(0, 1), 90000],
	["casa", "casa_prisma", "Cobertura Prisma", Vector2i(1, 1), Vector2i(0, -1), 180000],
	["casa", "casa_mansao", "Mansão Flamingo", Vector2i(7, 4), Vector2i(0, -1), 450000],
]
const SLOTS := {"casa_kit": 2, "casa_jardim": 3, "casa_loft": 4, "casa_praia": 5, "casa_prisma": 6, "casa_mansao": 10}
const COLORS := {"roupa": Color(1.0, 0.3, 0.75), "arma": Color(1.0, 0.35, 0.12), "carro": Color(0.15, 0.75, 1.0), "oficina": Color(1.0, 0.8, 0.15), "casa": Color(0.25, 1.0, 0.5)}
const ICON := {"roupa": "ROUPAS", "arma": "ARMAS", "carro": "CARROS", "oficina": "OFICINA", "casa": "CASA"}

var pos := {}          ## id -> Vector3 (marcador)
var road := {}         ## id -> [pos, yaw] vaga em frente
var signs := {}
var marks := {}

## cada cidade do arquipélago ganha armas, roupas, veículos, oficina e uma casa perto do centro
static func _town_shops() -> void:
	if LIST.size() > 18: return
	var names := {"arma": "Armas %s", "roupa": "Moda %s", "carro": "Autos %s", "oficina": "Oficina %s", "casa": "Casa em %s"}
	for q in Terra.towns.size():
		var t: Dictionary = Terra.towns[q]
		var used := {}
		var todo: Array = names.keys()
		for ring in range(0, t.r + 1):
			for a in range(-ring, ring + 1):
				for b in range(-ring, ring + 1):
					if todo.is_empty() or maxi(absi(a), absi(b)) != ring: continue
					var n := Vector2i(t.i + a, t.j + b)
					if used.has(n) or Terra.tcell.get(n, -1) != q or not MapData.node_ok(n.x, n.y): continue
					for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
						var e := n + d
						if Terra.tcell.get(e, -1) != q or not MapData.node_ok(e.x, e.y) or used.has(e): continue
						var k: String = todo.pop_front()
						used[n] = true
						LIST.append([k, "%s_t%d" % [k, q], names[k] % t.nome, n, d, (14000 + int(t.r) * 9000) if k == "casa" else 0])
						break

func _ready() -> void:
	_town_shops()
	for p: Array in LIST:
		var c := Vector2(p[3]) * MapData.CH
		var d := Vector2(p[4])
		var r := Vector2(-d.y, d.x)
		var m := c + d * 36.0 + r * 9.4
		var y := Terra.town_y(c)
		pos[p[1]] = Vector3(m.x, y + MapData.SLAB, m.y)
		var v := c + d * 36.0 + r * 5.6
		road[p[1]] = [Vector3(v.x, y + 0.05, v.y), atan2(-d.x, -d.y)]
		var col: Color = COLORS[p[0]]
		var root := Node3D.new()
		root.position = pos[p[1]]
		add_child(root)
		root.add_child(_ring(col))
		var l := Label3D.new()
		l.text = "%s\n%s" % [ICON[p[0]], p[2]]
		l.font = load("res://assets/barlow6.woff2")
		l.font_size = 72
		l.outline_size = 18
		l.pixel_size = 0.0072
		l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		l.modulate = col.lerp(Color.WHITE, 0.35)
		l.outline_modulate = Color(0.06, 0.02, 0.10)
		l.position.y = 3.1
		l.visibility_range_end = 75.0
		l.visibility_range_begin = 7.0
		root.add_child(l)
		signs[p[1]] = l
		marks[p[1]] = root
	refresh()

static func _ring(col: Color) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	b.mesh = Props.mesh.cone_beam
	b.material_override = Mats.m.marker
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# cone invertido: base no chão, some para cima
	b.transform = Transform3D(Basis.from_scale(Vector3(0.95, 2.6, 0.95)) * Basis(Vector3.RIGHT, PI), Vector3.ZERO)
	b.set_instance_shader_parameter("beam_color", col)
	b.set_instance_shader_parameter("strength", 0.8)
	b.visibility_range_end = 140.0
	return b

func refresh() -> void:
	for p: Array in LIST:
		if p[0] == "casa":
			signs[p[1]].text = "%s\n%s" % [p[2], "SUA CASA" if G.owned.has(p[1]) else "À VENDA  $%s" % Hud.fmt(p[5])]

func prompt_at(p: Vector3, in_car: bool) -> Dictionary:
	for e: Array in LIST:
		if p.distance_squared_to(pos[e[1]]) > (64.0 if in_car else 6.0): continue
		match e[0]:
			"roupa": if not in_car: return {text = "Entrar: " + e[2], call = _clothes.bind(e, false)}
			"arma": if not in_car: return {text = "Entrar: " + e[2], call = _guns.bind(e)}
			"carro": if not in_car: return {text = "Ver veículos: " + e[2], call = _dealer.bind(e)}
			"oficina": if in_car: return {text = "Entrar na " + e[2], call = _workshop.bind(e)}
			"casa":
				if in_car: return {text = "Guardar na garagem", call = _store_car.bind(e)} if G.owned.has(e[1]) else {}
				return {text = ("Entrar em casa" if G.owned.has(e[1]) else "Comprar por $%s" % Hud.fmt(e[5])), call = _house.bind(e)}
	return {}

func home_spawn() -> Vector3:
	return pos[G.spawn_home] + Vector3.UP * 0.2 if pos.has(G.spawn_home) else Vector3.INF

# ---------------------------------------------------------------- lojas
func _it(nome: String, preco: int, desc: String, act: Callable, preview: Variant = null, tag := "") -> Dictionary:
	return {nome = nome, preco = preco, desc = desc, act = act, preview = preview, tag = tag}

func _gun_desc(d: Dictionary) -> String:
	if d.modo == "melee": return "Dano %d  •  alcance %.1f m%s" % [d.dmg, d.range, "  •  rebate balas e corta tudo no arco. RECARGA troca a cor" if d.fl.has("luz") else ("  •  corta em arco" if d.fl.has("corte") else "")]
	var per: float = d.dmg * d.pellets
	return "Dano %d  •  %d tiros/min  •  pente %d  •  %d m%s%s" % [per, int(60.0 / d.rate), d.mag, d.range, "  •  luneta" if d.has("zoom") else "", "  •  explode" if d.modo == "foguete" else ""]

func _guns(e: Array) -> void:
	var w: Weapons = G.player.weapons
	var pages := {}
	var a := []
	for i in Weapons.DB.size():
		var d: Dictionary = Weapons.DB[i]
		if d.mag == 0 or d.max >= 9999 or not w.has(i): continue
		a.append(_it("Munição: " + d.nome, maxi(40, int(d.preco * 0.012) + 40), "+%d balas  •  reserva %d / %d" % [d.mag * 3, w.res[i], d.max], func() -> bool:
			if w.res[i] >= d.max: G.hint.emit("Reserva cheia"); return false
			w.res[i] = mini(w.res[i] + d.mag * 3, d.max); w.changed.emit(); return true, {gun = i}))
	var b := []
	var lv: int = G.owned.get("dano", 0)
	b.append(_it("Colete balístico", 450, "Absorve 75% do dano recebido", func() -> bool:
		if G.player.armor >= 100.0: G.hint.emit("Colete já está inteiro"); return false
		G.player.armor = 100.0; return true))
	b.append(_it("Kit médico", 120, "Recupera toda a vida", func() -> bool: G.player.hp = 100.0; return true))
	if lv < 3: b.append(_it("Projéteis reforçados %d/3" % (lv + 1), 6000 * (lv + 1), "+20% de dano em todas as armas", func() -> bool: G.owned.dano = lv + 1; return true))
	pages["Munição"] = a
	pages["Armas e proteção"] = b
	for s in Weapons.SLOTS.size():
		var l := []
		for i in Weapons.DB.size():
			var d: Dictionary = Weapons.DB[i]
			if d.slot != s or i in [0, 5]: continue
			if w.has(i): l.append(_it(d.nome, 0, _gun_desc(d), func() -> bool: w.select(i); return true, {gun = i}, "SUA"))
			else: l.append(_it(d.nome, d.preco, _gun_desc(d), func() -> bool:
				w.own(i); w.clip[i] = d.mag; w.res[i] = 9999 if d.max >= 9999 else mini(d.mag * 3, d.max); w.select(i); return true, {gun = i}))
		pages[Weapons.SLOTS[s]] = l
	G.menu.open_shop(e[2], pages, _guns.bind(e))

## inventário do jogador: escolher qualquer arma que já tem
func arsenal() -> void:
	var w: Weapons = G.player.weapons
	var pages := {}
	for s in Weapons.SLOTS.size():
		var l := []
		for i in Weapons.DB.size():
			var d: Dictionary = Weapons.DB[i]
			if d.slot == s and w.has(i): l.append(_it(d.nome, 0, _gun_desc(d), func() -> bool: w.select(i); G.menu.close(); return true, {gun = i}, ("%d / %s" % [w.clip[i], str(w.res[i]) if d.max < 9999 else "∞"]) if d.mag > 0 else "EM MÃOS" if w.cur == i else ""))
		if not l.is_empty(): pages[Weapons.SLOTS[s]] = l
	G.menu.open_shop("Seu arsenal", pages, Callable())

func _dealer(e: Array) -> void:
	var pages := {}
	for f in Catalog.ORDER:
		var a := []
		for k: String in Catalog.ids(f):
			var s: Dictionary = CarMesh.SPECS[k]
			var c: Color = Vehicle.PAINTS[hash(k) % Vehicle.PAINTS.size()]
			a.append(_it(s.nome, s.price, "%d km/h  •  %.1f m/s²  •  aderência %.2f  •  %d kg" % [int(s.top * 3.6), s.acc, s.grip, int(s.mass)], _buy_car.bind(k, c, e), {car = k, cor = c}, "SEU" if _has_car(k) else ""))
		pages[Catalog.FAM_NAMES[f]] = a
	G.menu.open_shop(e[2], pages, Callable())

func _has_car(k: String) -> bool:
	for g: Dictionary in G.garage: if g.id == k: return true
	return false

func slots() -> int:
	var n := 2
	for e: Array in LIST: if e[0] == "casa" and G.owned.has(e[1]): n += SLOTS.get(e[1], 4)
	return n

func _buy_car(k: String, c: Color, e: Array) -> bool:
	if G.garage.size() >= slots():
		G.hint.emit("Garagem cheia (%d vagas): compre uma casa ou venda um veículo" % slots())
		return false
	G.garage.append({id = k, cor = c})
	if CarMesh.SPECS[k].has("air"): G.say(CarMesh.SPECS[k].nome, "Entregue no Aeroporto Santos Dumont, no mar em frente à orla")
	elif CarMesh.SPECS[k].has("boat"): G.say(CarMesh.SPECS[k].nome, "Entregue no píer da praia"); spawn_owned(G.garage[-1], Vector3(1118, -1.2, 40), -PI * 0.5)
	else: spawn_owned(G.garage[-1], road[e[1]][0], road[e[1]][1])
	return true

## aeronaves e barcos próprios esperam no aeroporto e no píer
func berths() -> void:
	var na := 0
	var nb := 0
	var zp := Terra.AERO.position.y + 356.0
	var pp: Vector3 = G.player.global_position
	for g: Dictionary in G.garage:
		var s: Dictionary = CarMesh.SPECS[g.id]
		var p := Vector3.INF
		if s.has("air"):
			var meia: float = maxf(s.voo[4], 6.0) + 2.0
			if zp + meia * 2.0 < Terra.AERO.position.y + 490.0:
				p = Vector3(Terra.AERO.position.x + 64.0, Terra.AERO_Y + 0.15, zp + meia)
				zp += meia * 2.0
			else: # pátio cheio: o resto espera no internacional
				p = Vector3(-3390.0 + na * 40.0, 0.3, 212.0)
				na += 1
		elif s.has("boat"):
			p = Vector3(1118, -1.2, 40 + nb * 14.0)
			nb += 1
		if p == Vector3.INF or p.distance_to(pp) > 260.0 or not G.world.is_loaded(p): continue
		var has := false
		for v: Vehicle in G.traffic.all(): if v.get_meta("owned", false) and v.get_meta("gid", {}) == g: has = true
		if not has: spawn_owned(g, p, PI if s.has("air") and p.x < 0.0 else -PI * 0.5)

func spawn_owned(g: Dictionary, p: Vector3, yaw: float) -> Vehicle:
	for v: Vehicle in G.traffic.all():
		if v.get_meta("owned", false) and v.get_meta("gid", {}) == g and v != G.player.vehicle: G.traffic.drop(v)
	G.traffic.clear_near(p, 7.0)
	var v: Vehicle = G.traffic.take(g.id, p, yaw, g.cor)
	if v:
		v.set_meta("owned", true)
		v.set_meta("gid", g)
		G.traffic.adopt(v)
	return v

func _workshop(e: Array) -> void:
	var v: Vehicle = G.player.vehicle
	if v == null: return
	var pages := {}
	var a := [_it("Reparo completo", 150, "Lataria e motor novos em folha", func() -> bool: v.hp = 100.0; v.burn = 0.0; return true)]
	a.append(_it("Placa fria", 400 * maxi(G.police.stars, 1), "Zera o nível de procurado (longe da polícia)", func() -> bool:
		if G.police.stars == 0 or G.police.seen: G.hint.emit("Só funciona procurado e fora da vista da polícia"); return false
		G.police.clear(); return true))
	a.append(_it("Turbo", 3500, "+18% de aceleração neste veículo", func() -> bool:
		if v.has_meta("turbo") and v.get_meta("turbo") == true: G.hint.emit("Turbo já instalado"); return false
		v.set_meta("turbo", true); v.spec = v.spec.duplicate(); v.spec.acc *= 1.18; v.spec.top *= 1.06; return true))
	pages["Serviços"] = a
	var b := []
	var i := 0
	for n: String in ["Rosa Flamingo", "Turquesa", "Amarelo Sol", "Branco Pérola", "Preto Piche", "Roxo Neon", "Laranja", "Azul Royal", "Prata", "Verde Mata", "Rosa Bebê"]:
		var c: Color = Vehicle.PAINTS[i]
		b.append(_it("Pintura " + n, 250, "Também despista a polícia se ninguém viu", func() -> bool:
			v.vis.set_instance_shader_parameter("paint", c)
			if v.has_meta("gid") and v.get_meta("owned", false): v.get_meta("gid").cor = c
			if G.police.stars > 0 and not G.police.seen: G.police.clear()
			return true, {car = v.kind, cor = c}))
		i += 1
	pages["Pintura"] = b
	G.menu.open_shop(e[2], pages, Callable())

func _store_car(e: Array) -> void:
	var v: Vehicle = G.player.vehicle
	if v == null or v.is_boat or v.mission_lock: return
	if v.get_meta("owned", false): G.hint.emit("Este veículo já é seu"); G.player.exit_vehicle(true); G.traffic.drop(v); G.save_game(); return
	if G.garage.size() >= slots():
		G.hint.emit("Garagem cheia (%d vagas)" % slots())
		return
	var c: Color = v.vis.get_instance_shader_parameter("paint")
	G.garage.append({id = v.kind, cor = c, roub = true})
	G.player.exit_vehicle(true)
	G.traffic.drop(v)
	G.say("GUARDADO NA GARAGEM", "%s  •  %d/%d vagas" % [CarMesh.SPECS[G.garage[-1].id].nome, G.garage.size(), slots()])
	G.save_game()
	if e.is_empty(): return

func _house(e: Array) -> void:
	if not G.owned.has(e[1]):
		if not G.pay(e[5]): return
		G.owned[e[1]] = true
		G.spawn_home = e[1]
		refresh()
		Sfx.ui("win")
		G.say("CASA PRÓPRIA!", "%s  •  +%d vagas de garagem" % [e[2], SLOTS.get(e[1], 4)])
		G.save_game()
		return
	G.spawn_home = e[1]
	var pages := {}
	pages["Casa"] = [
		_it("Dormir até de manhã", 0, "Recupera a vida, salva e avança para 08:00", func() -> bool: G.main.sleep_to(8.0); return true),
		_it("Descansar até o pôr do sol", 0, "Avança para 17:40", func() -> bool: G.main.sleep_to(17.66); return true),
		_it("Esperar a noite", 0, "Avança para 21:30", func() -> bool: G.main.sleep_to(21.5); return true),
		_it("Guarda-roupa", 0, "Trocar visual do personagem sem pagar", func() -> bool: _clothes.call_deferred(e, true); return true),
		_it("Colete reserva", 200, "Repõe o colete", func() -> bool: G.player.armor = 100.0; return true)]
	var a := []
	for g: Dictionary in G.garage:
		var s: Dictionary = CarMesh.SPECS[g.id]
		if s.has("boat") or s.has("air"): continue
		a.append(_it(s.nome, 0, "Tirar da garagem", func() -> bool: spawn_owned(g, road[e[1]][0], road[e[1]][1]); return true, {car = g.id, cor = g.cor}))
	pages["Garagem %d/%d" % [G.garage.size(), slots()]] = a
	var b := []
	for g: Dictionary in G.garage:
		var s: Dictionary = CarMesh.SPECS[g.id]
		var val := int(s.price * (0.06 if g.get("roub", false) else 0.5)) # roubado vale só o desmanche
		b.append(_it("Vender " + s.nome, 0, "Recebe $%s" % Hud.fmt(val), func() -> bool:
			for v: Vehicle in G.traffic.all():
				if v.get_meta("owned", false) and v.get_meta("gid", {}) == g and v != G.player.vehicle: G.traffic.drop(v)
			G.garage.erase(g); G.add_money(val); return true, {car = g.id, cor = g.cor}))
	pages["Vender"] = b
	G.menu.open_shop(e[2], pages, _house.bind(e))

func _clothes(e: Array, free: bool) -> void:
	G.menu.open_wardrobe(e[2] if not free else "Guarda-roupa", free)
