class_name Radar
extends Control
## Radar 2D leve: textura única do mapa girada no shader + ícones desenhados por cima. Nenhuma câmera 3D extra.

const R := 96.0
const SPAN := 3000.0
static var map_tex: ImageTexture
static var cap_tex: ImageTexture    ## capital em detalhe, para o mapa grande
static var map_c := Vector2.ZERO    ## centro do recorte atual
var _task := -1
var _img: Image
var _nc := Vector2.ZERO
var mat := ShaderMaterial.new()
var disc: ColorRect
var over: Control
var range_m := 170.0
var _t := 0.0

func _ready() -> void:
	if map_tex == null:
		var im := MapData.map_image()
		map_tex = ImageTexture.create_from_image(im)
		im.convert(Image.FORMAT_RGBA8)
		var px := im.get_data()
		var sea := px.decode_u32(0) & 0xFFFFFF # canto da imagem = mar aberto; vira transparente
		for i in range(0, px.size(), 4): if px.decode_u32(i) & 0xFFFFFF == sea: px[i + 3] = 0
		cap_tex = ImageTexture.create_from_image(Image.create_from_data(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8, px))
	custom_minimum_size = Vector2(R, R) * 2.0
	size = custom_minimum_size
	mouse_filter = MOUSE_FILTER_IGNORE
	mat.shader = load("res://shaders/radar.gdshader")
	mat.set_shader_parameter("map_tex", map_tex)
	disc = ColorRect.new()
	disc.size = size
	disc.material = mat
	disc.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(disc)
	over = Control.new()
	over.size = size
	over.mouse_filter = MOUSE_FILTER_IGNORE
	over.draw.connect(_paint)
	add_child(over)

func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or not G.player: return
	_t = 0.033
	_tile()
	var p: Vector3 = G.player.global_position
	var voa: bool = G.player.vehicle != null and G.player.vehicle.is_air
	range_m = lerpf(range_m, 170.0 + minf(G.player.vel().length(), 45.0) * 4.0 if not voa else 300.0 + minf(G.player.vel().length(), 100.0) * 4.4, 0.06)
	mat.set_shader_parameter("center", (Vector2(p.x, p.z) - map_c) / SPAN + Vector2(0.5, 0.5))
	mat.set_shader_parameter("rot", -G.player.yaw)
	mat.set_shader_parameter("zoom", range_m * 2.0 / SPAN)
	over.queue_redraw()

## redesenha o recorte em thread quando o jogador se afasta do centro
func _tile() -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task): return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		map_tex.update(_img)
		map_c = _nc
	var p := Vector2(G.player.global_position.x, G.player.global_position.z)
	if p.distance_to(map_c) > 700.0:
		_nc = (p / 240.0).round() * 240.0 if not Rect2(-900, -900, 1800, 1800).has_point(p) else Vector2.ZERO
		if _nc == map_c: return
		_task = WorkerThreadPool.add_task(func() -> void: _img = MapData.map_image(_nc, SPAN))

func _exit_tree() -> void:
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)

func _to(w: Vector2) -> Vector2:
	var p: Vector3 = G.player.global_position
	return (w - Vector2(p.x, p.z)).rotated(G.player.yaw) * R / range_m

func _blip(w: Vector3, c: Color, r: float, clamp_it := false, shape := 0) -> void:
	var o := _to(Vector2(w.x, w.z))
	if o.length() > R - 8.0:
		if not clamp_it: return
		o = o.normalized() * (R - 8.0)
	o += Vector2(R, R)
	if shape == 0:
		over.draw_circle(o, r + 1.5, Color(0, 0, 0, 0.6))
		over.draw_circle(o, r, c)
	else:
		over.draw_rect(Rect2(o - Vector2(r + 1.5, r + 1.5), Vector2(r + 1.5, r + 1.5) * 2.0), Color(0, 0, 0, 0.6))
		over.draw_rect(Rect2(o - Vector2(r, r), Vector2(r, r) * 2.0), c)

func _paint() -> void:
	if not G.player: return
	var ms: Missions = G.missions
	if ms.route.size() > 1:
		var pts := PackedVector2Array()
		for q in ms.route:
			var o := _to(q)
			if o.length() > R - 5.0:
				if pts.size() > 0:
					pts.append(o.normalized() * (R - 5.0) + Vector2(R, R))
					break
				continue
			pts.append(o + Vector2(R, R))
		if pts.size() > 1: over.draw_polyline(pts, UI.CYAN if ms.is_active() else UI.GOLD, 4.0)
	for e: Array in Places.LIST: _blip(G.places.pos[e[1]], Places.COLORS[e[0]] if e[0] != "casa" or not G.owned.has(e[1]) else Color.WHITE, 3.5, false, 1)
	var pp: Vector3 = G.player.global_position
	var perto := Voo.aeroporto(pp)
	for i in Terra.airs.size():
		var ce: Vector2 = Terra.airs[i].r.get_center()
		var o := _to(ce)
		if o.length() > R - 8.0:
			if i != perto or not G.player.vehicle or not G.player.vehicle.is_air: continue
			o = o.normalized() * (R - 8.0)
		UI.plane_icon(over, o + Vector2(R, R), 7.0)
	if not ms.is_active():
		for m: Dictionary in Missions.INFO: _blip(m.pos, UI.GOLD, 5.0, true)
	elif ms.target != Vector3.INF: _blip(ms.target, UI.CYAN, 6.0, true)
	if G.hud.waypoint != Vector3.INF: _blip(G.hud.waypoint, UI.PINK, 5.0, true)
	for u: Vehicle in G.police.units: _blip(u.global_position, Color(0.3, 0.5, 1.0) if fmod(G.time, 0.5) < 0.25 else Color(1.0, 0.25, 0.25), 4.0)
	for n: Npc in G.pop.active:
		if n.role == Npc.R.GANG and not n.is_down(): _blip(n.global_position, Color(1, 0.2, 0.2), 3.5)
		elif n.role == Npc.R.COP and not n.is_down(): _blip(n.global_position, Color(0.35, 0.6, 1.0), 3.0)
	for v: Vehicle in G.traffic.loose:
		if v.get_meta("owned", false) and v != G.player.vehicle: _blip(v.global_position, Color(0.3, 1.0, 0.5), 3.5, false, 1)
	var c := Vector2(R, R)
	var h: float = (G.player.vehicle.global_rotation.y if G.player.vehicle else G.player.vis.global_rotation.y) - G.player.yaw
	var d := Vector2(0, -1).rotated(-h)
	var s := d.orthogonal()
	over.draw_colored_polygon(PackedVector2Array([c + d * 10.0, c - d * 7.0 + s * 6.5, c - d * 3.5, c - d * 7.0 - s * 6.5]), Color.WHITE)
	var n := Vector2(0, -1).rotated(G.player.yaw) * (R - 2.0) + c
	over.draw_circle(n, 9.0, Color(0.08, 0.02, 0.12))
	over.draw_string(UI.fb, n + Vector2(-5, 5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.WHITE)
