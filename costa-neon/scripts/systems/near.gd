class_name Near
extends Node
## Dá a malha detalhada a quem está perto da câmera. O resto da cidade continua nas malhas leves, então o custo é fixo:
## no máximo CARS veículos e PEOPLE pessoas, com histerese para não piscar no limite.

const CARS := 7
const PEOPLE := 7
const R_CAR := 38.0
const R_MAN := 13.0
var _t := 0.0
var cars: Array[Vehicle] = []
var men: Array[HumanBody] = []

func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or G.cam == null: return
	_t = 0.2
	var cp := G.cam.global_position
	var on: bool = G.opt.detail
	var c: Array = []
	if on:
		for v in G.traffic.pool:
			if not v.visible or v.is_boat: continue
			var d: float = v.global_position.distance_to(cp) - (12.0 if v.driver == G.player else 0.0)
			if v.is_air: d = d - v.spec.l * 1.6 if v.driver != G.player else -30.0 # aeronave é grande: conta de mais longe
			if d < R_CAR + (5.0 if v.hd else 0.0): c.append([d + (0.0 if v.hd else 3.0), v])
		c.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var keep: Array[Vehicle] = []
	for i in mini(c.size(), CARS):
		var v: Vehicle = c[i][1]
		if v.set_hd(true): keep.append(v)
	for v in cars:
		if not v in keep: v.set_hd(false)
	cars = keep
	var h: Array = []
	if on:
		for m in HumanBody.all:
			if not m.is_visible_in_tree(): continue
			var d := m.global_position.distance_to(cp)
			if d < R_MAN + (2.0 if m.hd else 0.0): h.append([d + (0.0 if m.hd else 1.0), m])
		h.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var kp: Array[HumanBody] = []
	for i in mini(h.size(), PEOPLE):
		(h[i][1] as HumanBody).set_hd(true)
		kp.append(h[i][1])
	for m in men:
		if is_instance_valid(m) and not m in kp: m.set_hd(false)
	men = kp

func _exit_tree() -> void: CarMesh.hd_finish()
