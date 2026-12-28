class_name LightPool
extends Node3D
## Luzes reais recicladas: à noite, os postes e letreiros mais próximos da câmera ganham SpotLight/OmniLight sem sombra.
## Assim mapas de normais, pessoas e carros reagem à cidade; ao longe continuam as poças e halos baratos.

const SPOTS := 6
const OMNIS := 4
const R := 40.0

class Slot:
	var l: Light3D
	var at := Vector3.INF
	var want := Vector3.INF
	var col := Color.WHITE
	var want_col := Color.WHITE
	var e := 0.0

var spots: Array[Slot] = []
var omnis: Array[Slot] = []
var _t := 0.0

func _ready() -> void:
	for k in SPOTS:
		var s := Slot.new()
		var l := SpotLight3D.new()
		l.spot_range = 13.5
		l.spot_angle = 56.0
		l.spot_angle_attenuation = 0.7
		l.spot_attenuation = 0.9
		l.rotation.x = -PI * 0.5
		l.light_specular = 0.6
		s.l = l
		s.want_col = Color(1.0, 0.70, 0.40)
		spots.append(s)
	for k in OMNIS:
		var s := Slot.new()
		var l := OmniLight3D.new()
		l.omni_attenuation = 1.1
		l.light_specular = 0.4
		s.l = l
		omnis.append(s)
	for s: Slot in spots + omnis:
		s.l.shadow_enabled = false
		s.l.visible = false
		add_child(s.l)

func _process(dt: float) -> void:
	var nk := smoothstep(0.25, 0.8, G.sky.night) if G.opt.beams and G.cam else 0.0
	if nk <= 0.01:
		if spots[0].e > 0.0 or omnis[0].e > 0.0 or spots[0].l.visible:
			for s: Slot in spots + omnis: s.e = 0.0; s.at = Vector3.INF; s.want = Vector3.INF; s.l.visible = false
		return
	_t -= dt
	if _t <= 0.0:
		_t = 0.15
		_pick()
	var cp := G.cam.global_position
	for s: Slot in spots: _step(s, dt, nk * 7.0, cp)
	for s: Slot in omnis: _step(s, dt, nk * 3.2, cp)

func _step(s: Slot, dt: float, full: float, cp: Vector3) -> void:
	var tg := 0.0
	if s.at == s.want and s.at != Vector3.INF: tg = full * (1.0 - smoothstep(20.0, R, cp.distance_to(s.at)))
	s.e = move_toward(s.e, tg, full * dt * 3.0)
	if s.e <= 0.01 and s.at != s.want:
		s.at = s.want
		if s.at != Vector3.INF:
			s.col = s.want_col
			s.l.light_color = s.col
			s.l.global_position = s.at
	s.l.visible = s.e > 0.01
	s.l.light_energy = s.e

func _pick() -> void:
	var cp := G.cam.global_position - G.cam.global_basis.z * 8.0
	var a: Array = []
	var b: Array = []
	var ck: Vector2i = G.world.key_of(cp)
	for x in range(-1, 2):
		for z in range(-1, 2):
			var c: Chunk = G.world.chunks.get(ck + Vector2i(x, z))
			if c == null: continue
			for p in c.lamps:
				var d := cp.distance_squared_to(p)
				if d < R * R: a.append([d, p, Color(1.0, 0.70, 0.40)])
			for n: Array in c.neons:
				var d := cp.distance_squared_to(n[0])
				if d < R * R: b.append([d, n[0], n[1]])
	_assign(spots, a)
	_assign(omnis, b)

func _assign(slots: Array[Slot], list: Array) -> void:
	list.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	if list.size() > slots.size(): list.resize(slots.size())
	var free: Array[Slot] = []
	for s in slots:
		var hit := -1
		for i in list.size():
			if (list[i][1] as Vector3).is_equal_approx(s.want): hit = i
		if hit >= 0: list.remove_at(hit)
		else: free.append(s)
	for s in free:
		if list.is_empty(): s.want = Vector3.INF
		else:
			var it: Array = list.pop_front()
			s.want = it[1]
			s.want_col = it[2]
			if s.l is OmniLight3D: (s.l as OmniLight3D).omni_range = 11.0
