extends Node
var world: World
var hud
var menus
var ui: CanvasLayer
var loading := false
var grade: ColorRect
func _process(_d: float) -> void: grade.visible = G.opt.grade and is_instance_valid(world) and not menus.cover
func _ready() -> void:
	randomize(); var gl := CanvasLayer.new(); gl.layer = 0; add_child(gl); grade = ColorRect.new(); grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); grade.mouse_filter = Control.MOUSE_FILTER_IGNORE; var gm := ShaderMaterial.new(); gm.shader = load("res://assets/shader/grade.gdshader"); grade.material = gm; gl.add_child(grade); grade.visible = false
	ui = CanvasLayer.new(); add_child(ui); hud = preload("res://src/hud.gd").new(); menus = preload("res://src/menus.gd").new(); ui.add_child(hud); ui.add_child(menus); hud.menus = menus; menus.hud = hud; menus.main = self; get_tree().quit_on_go_back = false
	var a := OS.get_cmdline_user_args()
	if G.bot or a.has("--shots") or a.has("--sim"): add_child(load("res://tools/bot.gd").new()); return
	menus.title()
func _drop() -> void:
	if is_instance_valid(world): world.ended = true; remove_child(world); world.queue_free()
	world = null; hud.world = null; menus.world = null; G.world = null
func enter(id: String, fl := 1) -> void:
	if loading: return
	loading = true; var nm: String = "Estação Zero" if id == "hub" else (G.ddef(id).n if G.mode == "campanha" else "Shockwave"); var L: Array = menus.loading(nm); menus.on_close = Callable()
	await get_tree().process_frame; await get_tree().process_frame; _drop(); await get_tree().process_frame
	world = World.new(); world.main = self; world.hud = hud; world.menus = menus; world.floor_n = fl; menus.world = world; add_child(world)
	await world.load_district(id, func(v: float, t: String): L[0].value = v; L[1].text = t; await get_tree().process_frame)
	G.s.shield = G.max_shield(); if G.mode == "campanha": G.s.where = id
	loading = false; menus.close()
func go(id: String) -> void: G.save_game(); enter(id)
func cont() -> void:
	G.mode = "campanha"; G.boon = {}
	if G.load_game(): enter(G.s.where)
	else: G.toast.emit("Salvamento ilegível"); menus.new_game()
func new_campaign(diff: int) -> void: G.mode = "campanha"; G.boon = {}; G.s = G.fresh(diff); menus.pages(Story.INTRO, func(): enter("cais"))
func start_mode(m: String) -> void:
	G.mode = m; G.boon = {}; G.s = G.fresh(1, true); G.s.money = 400; G.s.ether = 150; G.s.charge = 100; G.s.item = {kit = 3, pilha = 3, gazua = 1}; G.give_weapon("costureira")
	if m == "chefes": G.s.money = 1600; G.s.ether = 600; for w in ["trovao", "agulha", "tesla"]: G.give_weapon(w)
	for p in ["brasa", "geada", "fenda"]: G.s.p[p] = 1
	G.s.cw = "faisca"; enter("modo")
func next_floor(n: int) -> void: enter("modo", n)
func quit_title() -> void: G.save_game(); _drop(); menus.on_close = Callable(); menus.title()
func show_ending(k: String) -> void:
	_drop(); var e: Array = Story.ENDINGS[k]; Snd.music("menu")
	var L: Array = e[1].duplicate(); L.append("%s\n\nTempo %s    Volta %d    Ecos libertos %d    Ecos absorvidos %d" % [e[0], G.fmt_time(G.s.time), G.s.volta, G.s.free, G.s.drain]); if k != "romper": L.append("O telefone toca no Cais do Trovão.\n\n%s" % ("Ainda falta algo na frase. A terceira volta talvez saiba o quê." if G.s.volta < 3 else "Desta vez havia uma terceira opção."))
	menus.pages(L, func(): _volta(k), e[0])
## Nova Volta: mapas embaralhados, inimigos mais fortes, equipamento mantido
func _volta(_k: String) -> void:
	G.s.volta += 1; G.s.dist = {}; G.s.open = ["cais"]; G.s.where = "cais"; G.s.hub = true; G.s.contracts = []; G.s.hp = G.max_hp(); G.save_game(); menus.title()
