class_name Landmarks
extends Node3D
## Pontos de interesse fixos e visíveis de longe: roda-gigante e píer, farol, cais com guindastes e navio, torre de rádio e rampas.

const PIER := Vector3(1040, 0, 60)
const RAMP_TOP := Vector3(1003, 4.2, 560)

var wheel: Node3D
var cabins: Array[MeshInstance3D] = []
var lh_beam: Node3D

func _ready() -> void:
	_pier()
	_lighthouse()
	_port()
	_tower()
	_ramps()

func _add(mesh: Mesh, p: Vector3, yaw := 0.0, parent: Node = self, vis := 8000.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = p
	m.rotation.y = yaw
	m.visibility_range_end = vis
	parent.add_child(m)
	return m

func _col(shapes: Array) -> void: ## [centro, tamanho, basis?]
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	for s: Array in shapes:
		var c := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = s[1]
		c.shape = bx
		c.position = s[0]
		if s.size() > 2: c.basis = s[2]
		b.add_child(c)
	add_child(b)

func _pier() -> void:
	var b := MB.new()
	b.col = Color(0.46, 0.33, 0.22)
	b.box(Vector3(1066, 0.50, 60), Vector3(110, 0.4, 14))
	for k in 55: # tábuas do deque em tons alternados
		b.col = Color(0.46, 0.33, 0.22) * [1.0, 0.86, 1.12, 0.94, 1.05][(k * 7) % 5]
		b.box(Vector3(1012.0 + k * 2.0, 0.66, 60), Vector3(1.92, 0.18, 14))
	b.col = Color(0.46, 0.33, 0.22)
	b.box(Vector3(1072, 0.55, 78), Vector3(56, 0.4, 24))
	for x in range(1016, 1120, 13):
		for z: float in [54.0, 66.0, 88.0]:
			if z > 80.0 and (x < 1046 or x > 1098): continue
			b.tube(Vector3(x, -9, z), Vector3(x, 0.4, z), 0.32, 0.32, 6)
	b.col = Color(0.95, 0.92, 0.86)
	for x in range(1022, 1122, 4): b.box(Vector3(x, 1.15, 53.2), Vector3(0.12, 0.9, 0.12))
	b.box(Vector3(1071, 1.6, 53.2), Vector3(100, 0.10, 0.12)); b.box(Vector3(1120.8, 1.6, 60), Vector3(0.12, 0.10, 13.5))
	# quiosques coloridos
	for k in 3:
		var x := 1052.0 + k * 14.0
		b.col = [Color("f7b2c4"), Color("9fe0d6"), Color("f9d99a")][k]
		b.box(Vector3(x, 2.1, 57.0), Vector3(5, 2.8, 3.4))
		b.col = Color("fff4e2"); b.box(Vector3(x, 3.6, 57.4), Vector3(5.8, 0.22, 4.8))
		b.u2 = Vector2(1.5, 0); b.col = [Color(1, 0.1, 0.5), Color(0.1, 0.8, 1), Color(1, 0.55, 0.1)][k]
		b.box(Vector3(x, 4.1, 59.2), Vector3(4.0, 0.7, 0.15)); b.u2 = Vector2.ZERO
	# suportes da roda
	b.col = Color(0.93, 0.93, 0.96)
	for z: float in [74.0, 84.0]:
		b.tube(Vector3(1062, 0.7, z), Vector3(1072, 24, z - signf(z - 79) * 1.6), 0.5, 0.35, 8); b.tube(Vector3(1082, 0.7, z), Vector3(1072, 24, z - signf(z - 79) * 1.6), 0.5, 0.35, 8)
	b.tube(Vector3(1072, 24, 75), Vector3(1072, 24, 83), 0.7, 0.7, 10)
	_add(b.commit(Mats.m.prop), Vector3.ZERO)
	# acesso: rampa suave da calçada ao píer
	var r := Basis(Vector3.BACK, 0.065)
	var rb := MB.new()
	rb.col = Color(0.46, 0.33, 0.22)
	rb.xf = Transform3D(r, Vector3(1004, 0.28, 60))
	rb.box(Vector3.ZERO, Vector3(18, 0.35, 12))
	_add(rb.commit(Mats.m.prop), Vector3.ZERO)
	_col([[Vector3(1066, 0.45, 60), Vector3(110, 0.6, 14)], [Vector3(1072, 0.45, 78), Vector3(56, 0.6, 24)], [Vector3(1004, 0.28, 60), Vector3(18, 0.35, 12), r],
		[Vector3(1052, 2.1, 57), Vector3(5, 2.8, 3.4)], [Vector3(1066, 2.1, 57), Vector3(5, 2.8, 3.4)], [Vector3(1080, 2.1, 57), Vector3(5, 2.8, 3.4)]])
	# roda-gigante
	wheel = Node3D.new()
	wheel.position = Vector3(1072, 24, 79)
	add_child(wheel)
	var w := MB.new()
	for z: float in [-1.7, 1.7]:
		for k in 24:
			var a0 := TAU * k / 24; var a1 := TAU * (k + 1) / 24
			var p0 := Vector3(cos(a0) * 19, sin(a0) * 19, z); var p1 := Vector3(cos(a1) * 19, sin(a1) * 19, z)
			w.u2 = Vector2(1.7, 0)
			w.col = Color(1.0, 0.12, 0.55) if k % 4 < 2 else Color(0.1, 0.8, 1.0)
			w.tube(p0, p1, 0.16, 0.16, 5, false)
			if k % 2 == 0:
				w.u2 = Vector2(0.5 if k % 4 == 0 else 0.0, 0)
				w.col = Color(0.95, 0.95, 1.0)
				w.tube(Vector3(0, 0, z), p0, 0.09, 0.09, 4, false)
	_add(w.commit(Mats.m.prop), Vector3.ZERO, 0.0, wheel)
	var c := MB.new()
	c.col = Color(1.0, 0.8, 0.25)
	c.tube(Vector3(0, -1.9, 0), Vector3(0, -1.1, 0), 0.9, 1.1, 8); c.tube(Vector3(0, 0.1, 0), Vector3(0, 0.6, 0), 1.2, 0.2, 8)
	c.col = Color(0.3, 0.3, 0.35)
	for k in 4: c.tube(Vector3(cos(k * PI / 2), -1.2, sin(k * PI / 2)), Vector3(cos(k * PI / 2), 0.2, sin(k * PI / 2)), 0.05, 0.05, 4)
	var cm := c.commit(Mats.m.prop)
	for k in 12: cabins.append(_add(cm, Vector3.ZERO, 0.0, self, 1500.0))
	var hl := MeshInstance3D.new()
	hl.mesh = Props.mesh.bquad
	hl.material_override = Mats.m.halo.duplicate()
	hl.material_override.set_shader_parameter("use_mm_color", false)
	hl.material_override.set_shader_parameter("far_fade", 1600.0)
	hl.scale = Vector3.ONE * 62.0
	hl.set_instance_shader_parameter("glow_color", Color(1.0, 0.25, 0.7, 0.16))
	wheel.add_child(hl)

func _lighthouse() -> void:
	var p := Vector3(MapData.LIGHT_HOUSE.x, 4.2, MapData.LIGHT_HOUSE.y)
	var b := MB.new()
	for k in 6:
		b.col = Color(0.95, 0.94, 0.90) if k % 2 == 0 else Color(0.88, 0.14, 0.16)
		b.tube(Vector3(0, k * 5.0, 0), Vector3(0, k * 5.0 + 5.0, 0), 4.0 - k * 0.32, 3.68 - k * 0.32, 16, k == 0)
	b.col = Color(0.15, 0.15, 0.18)
	b.tube(Vector3(0, 30, 0), Vector3(0, 30.5, 0), 3.2, 3.2, 16); b.tube(Vector3(0, 34, 0), Vector3(0, 36.2, 0), 2.3, 0.2, 12)
	b.col = Color(1.0, 0.9, 0.6); b.u2 = Vector2(2.2, 0)
	b.tube(Vector3(0, 30.5, 0), Vector3(0, 34, 0), 1.4, 1.4, 12)
	b.u2 = Vector2.ZERO; b.col = Color(0.85, 0.82, 0.76); b.box(Vector3(0, 1.8, 7.5), Vector3(8, 4, 6)); b.col = Color(0.55, 0.18, 0.12); b.box(Vector3(0, 4.0, 7.5), Vector3(8.8, 0.5, 6.8))
	_add(b.commit(Mats.m.prop), p)
	_col([[p + Vector3(0, 15, 0), Vector3(6.4, 30, 6.4)], [p + Vector3(0, 1.8, 7.5), Vector3(8, 4, 6)]])
	lh_beam = Node3D.new()
	lh_beam.position = p + Vector3(0, 32.2, 0)
	add_child(lh_beam)
	for sg: float in [0.0, PI]:
		var m := MeshInstance3D.new()
		m.mesh = Props.mesh.cone_beam
		m.material_override = Mats.m.beam_far
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.basis = Basis(Vector3.UP, sg) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(13, 230, 13))
		m.set_instance_shader_parameter("beam_color", Color(1.0, 0.92, 0.7))
		m.set_instance_shader_parameter("strength", 0.7)
		m.set_instance_shader_parameter("night_only", 1.0)
		lh_beam.add_child(m)

func _port() -> void:
	var b := MB.new()
	b.col = Color(0.42, 0.41, 0.40)
	b.box(Vector3(0, -3.6, 1024), Vector3(720, 7.5, 62)) # plataforma do cais, topo em 0.15
	b.col = Color(0.85, 0.65, 0.1)
	b.box(Vector3(0, 0.25, 1054.6), Vector3(720, 0.22, 0.7))
	b.col = Color(0.10, 0.10, 0.11)
	for x in range(-340, 341, 40): b.tube(Vector3(x, 0.15, 1052), Vector3(x, 0.75, 1052), 0.3, 0.36, 8)
	_add(b.commit(Mats.m.prop), Vector3.ZERO)
	var cols: Array = [[Vector3(0, -3.6, 1024), Vector3(720, 7.5, 62)]]
	for x: float in [-190.0, 0.0, 190.0]:
		_add(Props.mesh.crane, Vector3(x, 0.15, 1036))
		for sx: float in [-7.0, 7.0]:
			for sz: float in [-8.0, 8.0]: cols.append([Vector3(x + sx, 7, 1036 + sz), Vector3(1.1, 14, 1.1)])
	# contêineres como cobertura (arena da missão 3)
	var c := MB.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for q: Array in [[22, 1018, 0], [40, 1026, 1], [58, 1032, 0], [78, 1022, 0], [94, 1034, 1], [110, 1016, 0], [-40, 1020, 0], [-60, 1030, 0], [-90, 1018, 1], [150, 1024, 0], [240, 1020, 0], [255, 1034, 1], [-250, 1022, 0], [-265, 1034, 0]]:
		var n := 1 + rng.randi() % 2
		var s := Vector3(12.2, 2.6, 2.5) if q[2] == 0 else Vector3(2.5, 2.6, 12.2)
		for k in n:
			c.col = ChunkData.RUST[rng.randi() % 6]
			c.box(Vector3(q[0], 1.45 + k * 2.65, q[1]), s)
			c.col = c.col * 0.8
			c.box(Vector3(q[0], 1.45 + k * 2.65, q[1]), s * Vector3(0.9, 1.02, 0.9) + Vector3(0.0, 0.0, 0.0))
		cols.append([Vector3(q[0], 0.15 + n * 1.32, q[1]), Vector3(s.x, n * 2.65, s.z)])
	_add(c.commit(Mats.m.prop), Vector3.ZERO, 0.0, self, 500.0)
	# navio cargueiro
	var s := MB.new()
	var rs := []
	for q: Array in [[-62.0, 0.5, 3.0], [-54.0, 7.0, 1.5], [-40.0, 10.5, 0.0], [40.0, 10.5, 0.0], [58.0, 9.0, 0.5]]:
		rs.append(PackedVector3Array([Vector3(q[0], 9.0 + q[2], -q[1]), Vector3(q[0] + 3.0 * (1.0 if q[0] < -50 else 0.0), -5, -q[1] * 0.75), Vector3(q[0] + 3.0 * (1.0 if q[0] < -50 else 0.0), -5, q[1] * 0.75), Vector3(q[0], 9.0 + q[2], q[1])]))
	s.col = Color(0.50, 0.09, 0.10)
	s.loft(rs)
	s.col = Color(0.92, 0.91, 0.88)
	s.box(Vector3(44, 16, 0), Vector3(14, 15, 17)); s.box(Vector3(43, 25, 0), Vector3(9, 4, 20)); s.col = Color(0.9, 0.35, 0.08); s.tube(Vector3(49, 23, 0), Vector3(49, 31, 0), 2.0, 1.7, 10)
	for x in 5:
		for z in 6:
			var n := 1 + rng.randi() % 4
			for k in n:
				s.col = ChunkData.RUST[rng.randi() % 6]
				s.box(Vector3(-34 + x * 13.2, 10.4 + k * 2.7, -7.0 + z * 2.8), Vector3(12.4, 2.6, 2.55))
	_add(s.commit(Mats.m.prop), Vector3(90, 0, 1074))
	cols.append([Vector3(90, 6, 1074), Vector3(116, 20, 19)])
	_col(cols)

func _tower() -> void:
	# torre de rádio no ombro do morro
	var p := Vector2(-600, -395)
	var y := MapData.height(p.x, p.y)
	var b := MB.new()
	b.col = Color(0.85, 0.16, 0.12)
	var H := 62.0
	for k in 10:
		b.col = Color(0.85, 0.16, 0.12) if k % 2 == 0 else Color(0.95, 0.95, 0.95)
		var r0 := 3.4 * (1.0 - k / 10.5); var r1 := 3.4 * (1.0 - (k + 1) / 10.5)
		var y0 := H * k / 10.0; var y1 := H * (k + 1) / 10.0
		for q in 4:
			var a := TAU * q / 4 + 0.785; var a2 := TAU * (q + 1) / 4 + 0.785
			b.tube(Vector3(cos(a) * r0, y0, sin(a) * r0), Vector3(cos(a) * r1, y1, sin(a) * r1), 0.16, 0.16, 4, false)
			b.tube(Vector3(cos(a) * r0, y0, sin(a) * r0), Vector3(cos(a2) * r1, y1, sin(a2) * r1), 0.08, 0.08, 4, false)
	b.u2 = Vector2(2.2, 0); b.col = Color(1, 0.08, 0.05)
	b.ball(Vector3(0, H + 0.5, 0), Vector3.ONE * 0.6, 8, 5); b.ball(Vector3(0, H * 0.5, 2.0), Vector3.ONE * 0.35, 6, 4)
	_add(b.commit(Mats.m.prop), Vector3(p.x, y, p.y))
	_col([[Vector3(p.x, y + 4, p.y), Vector3(4.4, 8, 4.4)]])

func _ramps() -> void:
	var cols := []
	# rampa secreta da orla (sentido sul->norte pela areia firme) + rampas urbanas
	for q: Array in [[RAMP_TOP - Vector3(0, 4.2, 0), 0.0, 4.2, 12.0], [Vector3(-300, 0.0, 966), PI * 0.5, 3.0, 10.0], [Vector3(-60, 0.12, -154), 0.0, 2.2, 8.0], [Vector3(-986, 0.1, 300), 0.0, 3.0, 10.0]]:
		var h: float = q[2]
		var l: float = q[3]
		var b := MB.new()
		b.col = Color(0.95, 0.35, 0.10)
		var w := 2.6
		# topo em z=0, começa em z=+l (carro sobe andando para -Z)
		var g: float = MapData.height(q[0].x, q[0].z) if q[0].y == 0.0 else 0.0
		b.quad(Vector3(-w, 0, l), Vector3(w, 0, l), Vector3(w, h, 0), Vector3(-w, h, 0), Vector3(0, l, h).normalized())
		b.col = Color(0.98, 0.95, 0.9)
		for k in 3:
			var t0 := 0.2 + k * 0.25; var t1 := t0 + 0.1
			b.quad(Vector3(-w, h * t0 + 0.03, l * (1 - t0)), Vector3(w, h * t0 + 0.03, l * (1 - t0)), Vector3(w, h * t1 + 0.03, l * (1 - t1)), Vector3(-w, h * t1 + 0.03, l * (1 - t1)), Vector3(0, l, h).normalized())
		b.col = Color(0.25, 0.25, 0.28)
		b.quad(Vector3(-w, -1, 0), Vector3(w, -1, 0), Vector3(w, h, 0), Vector3(-w, h, 0), Vector3.FORWARD)
		for sg: float in [-1.0, 1.0]: b.tri(Vector3(sg * w, 0, l), Vector3(sg * w, 0, 0), Vector3(sg * w, h, 0), Vector3(sg, 0, 0))
		var o := Vector3(q[0].x, maxf(g, q[0].y) - 0.02, q[0].z)
		_add(b.commit(Mats.m.prop), o, q[1], self, 500.0)
		var body := StaticBody3D.new()
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := ConvexPolygonShape3D.new()
		sh.points = PackedVector3Array([Vector3(-w, -0.5, l), Vector3(w, -0.5, l), Vector3(-w, 0, l), Vector3(w, 0, l), Vector3(-w, h, 0), Vector3(w, h, 0), Vector3(-w, -0.5, 0), Vector3(w, -0.5, 0)])
		cs.shape = sh
		body.add_child(cs)
		body.position = o
		body.rotation.y = q[1]
		add_child(body)
	if not cols.is_empty(): _col(cols)

func _process(dt: float) -> void:
	if G.state == G.S.PAUSE: return
	wheel.rotation.z += dt * 0.10
	for k in cabins.size():
		var a := wheel.rotation.z + TAU * k / 12.0
		cabins[k].position = wheel.position + Vector3(cos(a) * 19, sin(a) * 19, 0)
	lh_beam.rotation.y += dt * 0.55
	lh_beam.visible = G.sky.night > 0.2
