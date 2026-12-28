class_name Radar
extends Control
## Radar 2D leve: textura única do mapa girada no shader + ícones desenhados por cima. Nenhuma câmera 3D extra.

const R := 96.0
static var map_tex: ImageTexture
var mat := ShaderMaterial.new()
var disc: ColorRect
var over: Control
var range_m := 170.0
var _t := 0.0

func _ready() -> void:
	if map_tex == null: map_tex = ImageTexture.create_from_image(MapData.map_image(500))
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
	var p: Vector3 = G.player.global_position
	range_m = lerpf(range_m, 170.0 + minf(G.player.vel().length(), 45.0) * 4.0, 0.08)
	mat.set_shader_parameter("center", Vector2(p.x, p.z) / 3000.0 + Vector2(0.5, 0.5))
	mat.set_shader_parameter("rot", -G.player.yaw)
	mat.set_shader_parameter("zoom", range_m * 2.0 / 3000.0)
	over.queue_redraw()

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
