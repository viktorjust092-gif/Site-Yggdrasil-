class_name Fx
extends Node3D
## Efeitos em pool: 2 MultiMesh de partículas (aditivo e alfa), marcas de pneu, traçantes e 4 luzes sem sombra.

const NA := 150
const NB := 140
const NS := 220

class Pool:
	var mm: MultiMesh
	var n := 0
	var i := 0
	var live := 0
	var p := PackedVector3Array()
	var v := PackedVector3Array()
	var life := PackedFloat32Array()
	var mx := PackedFloat32Array()
	var s0 := PackedFloat32Array()
	var s1 := PackedFloat32Array()
	var g := PackedFloat32Array()
	var c := PackedColorArray()

	func setup(count: int, m: MultiMesh) -> void:
		n = count
		mm = m
		for a: Variant in [p, v, life, mx, s0, s1, g, c]: a.resize(n)
		for k in n:
			life[k] = 0.0
			mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
			mm.set_instance_custom_data(k, Color(randf(), 0, 0, 0))

	func emit(pos: Vector3, vel: Vector3, t: float, a: float, b: float, col: Color, grav := 0.0) -> void:
		p[i] = pos; v[i] = vel; life[i] = t; mx[i] = t; s0[i] = a; s1[i] = b; c[i] = col; g[i] = grav
		i = (i + 1) % n
		live = n

	func step(dt: float) -> void:
		if live <= 0: return
		live = 0
		for k in n:
			if life[k] <= 0.0: continue
			life[k] -= dt
			if life[k] <= 0.0:
				mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
				continue
			live += 1
			v[k].y -= g[k] * dt
			v[k] *= 1.0 - minf(dt * 1.2, 0.9)
			p[k] += v[k] * dt
			var t := 1.0 - life[k] / mx[k]
			mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * lerpf(s0[k], s1[k], t)), p[k]))
			var q := c[k]
			q.a *= 1.0 - t * t
			mm.set_instance_color(k, q)

var add := Pool.new()
var puff := Pool.new()
var skid_mm: MultiMesh
var skid_i := 0
var tracers: Array[MeshInstance3D] = []
var tr_life := PackedFloat32Array()
var tr_i := 0
var lamps: Array[OmniLight3D] = []
var lamp_i := 0
var head: SpotLight3D        ## farol real do veículo do jogador (sem sombra)
var flash: MeshInstance3D
var _flash_t := 0.0
var _smoke_t := 0.0
var _wake_t := 0.0

func _ready() -> void:
	add.setup(NA, _mm(NA, Props.mesh.bquad, _halo_mat()))
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/puff.gdshader")
	pm.render_priority = 4
	puff.setup(NB, _mm(NB, Props.mesh.bquad, pm))
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.vertex_color_use_as_albedo = true
	sm.albedo_color = Color(0.02, 0.02, 0.02)
	skid_mm = _mm(NS, Props.mesh.quad, sm)
	for k in NS: skid_mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tm.albedo_color = Color(1.0, 0.75, 0.35)
	var ray := tm.duplicate() as StandardMaterial3D
	ray.albedo_color = Color(0.2, 1.0, 0.5)
	var bm := BoxMesh.new()
	bm.size = Vector3(1, 1, 1)
	for k in 14:
		var m := MeshInstance3D.new()
		m.mesh = bm
		m.material_override = tm
		m.set_meta("a", tm); m.set_meta("b", ray)
		_tm = tm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		tracers.append(m)
		tr_life.append(0.0)
	for k in 4:
		var l := OmniLight3D.new()
		l.shadow_enabled = false
		l.omni_range = 9.0
		l.distance_fade_enabled = true
		l.distance_fade_begin = 50.0
		l.distance_fade_length = 20.0
		l.visible = false
		add_child(l)
		lamps.append(l)
	head = SpotLight3D.new()
	head.shadow_enabled = false
	head.spot_range = 34.0
	head.spot_angle = 34.0
	head.light_color = Color(1.0, 0.92, 0.75)
	head.light_energy = 5.0
	head.visible = false
	add_child(head)
	flash = MeshInstance3D.new()
	flash.mesh = Props.mesh.cone_beam
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.set_instance_shader_parameter("beam_color", Color(1.0, 0.7, 0.25))
	flash.set_instance_shader_parameter("strength", 2.2)
	flash.visible = false
	add_child(flash)

func _halo_mat() -> ShaderMaterial:
	var m := Mats.m.halo_any.duplicate() as ShaderMaterial
	m.shader = m.shader.duplicate()
	# partículas aditivas não dependem do toggle de feixes
	m.shader.code = m.shader.code.replace("vc *= g_beams;", "")
	m.set_shader_parameter("use_mm_color", true)
	return m

func _mm(n: int, mesh: Mesh, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	mm.custom_aabb = AABB(Vector3(-21000, -40, -21000), Vector3(42000, 2500, 42000))
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = mat
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return mm

func _process(dt: float) -> void:
	add.step(dt)
	puff.step(dt)
	_smoke_t -= dt
	_wake_t -= dt
	for k in tracers.size():
		if tr_life[k] > 0.0:
			tr_life[k] -= dt
			if tr_life[k] <= 0.0: tracers[k].visible = false
	for l in lamps:
		if l.visible:
			l.light_energy = maxf(0.0, l.light_energy - dt * (l.get_meta("k") as float))
			if l.light_energy <= 0.0: l.visible = false
	if _flash_t > 0.0:
		_flash_t -= dt
		if _flash_t <= 0.0: flash.visible = false

func near(p: Vector3, d := 110.0) -> bool:
	return G.cam != null and G.cam.global_position.distance_squared_to(p) < d * d

func light(p: Vector3, c: Color, e: float, r: float, t: float) -> void:
	var l := lamps[lamp_i]
	lamp_i = (lamp_i + 1) % lamps.size()
	l.global_position = p
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	l.set_meta("k", e / t)
	l.visible = true

func rv(s: float) -> Vector3: return Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 2.0 * s

func spark(p: Vector3, n: Vector3) -> void:
	if not near(p): return
	for k in 5: add.emit(p, n * randf_range(1, 5) + rv(2.2), randf_range(0.12, 0.3), 0.10, 0.03, Color(1.0, 0.65, 0.25, 1.0), 9.0)
	puff.emit(p + n * 0.1, n * 1.2 + rv(0.3), 0.5, 0.15, 0.7, Color(0.65, 0.62, 0.58, 0.45))

func hit_person(p: Vector3, d: Vector3) -> void:
	if not near(p): return
	for k in 4: puff.emit(p, d * randf_range(0.5, 2) + rv(1.0), 0.32, 0.08, 0.22, Color(0.55, 0.03, 0.05, 0.8), 6.0)

func dust(p: Vector3, s := 1.0, c := Color(0.7, 0.62, 0.5, 0.35)) -> void:
	if near(p): puff.emit(p, rv(0.5) + Vector3.UP * 0.6, 0.8, 0.3 * s, 1.5 * s, c)

func smoke(p: Vector3, fire: bool) -> void:
	if _smoke_t > 0.0: return
	_smoke_t = 0.06
	puff.emit(p, Vector3.UP * 2.4 + rv(0.4), 1.4, 0.4, 2.2, Color(0.09, 0.09, 0.10, 0.6) if fire else Color(0.5, 0.5, 0.5, 0.4), -1.0)
	if fire: add.emit(p, Vector3.UP * 1.8 + rv(0.5), 0.45, 1.0, 0.3, Color(1.0, 0.42, 0.08, 0.8), -2.0)

func splash(p: Vector3, s := 1.0) -> void:
	p.y = MapData.wave(p.x, p.z, G.time) + 0.1
	Sfx.play("splash", p, 0.0, 1.3 - 0.15 * s)
	for k in 9: puff.emit(p + rv(0.4 * s) * Vector3(1, 0, 1), Vector3.UP * randf_range(2, 4.5) * sqrt(s) + rv(1.4 * s), 0.8, 0.25 * s, 0.8 * s, Color(0.9, 0.96, 1.0, 0.6), 9.0)

func wake(p: Vector3, sp: float) -> void:
	if _wake_t > 0.0: return
	_wake_t = 0.035
	p.y = MapData.wave(p.x, p.z, G.time) + 0.15
	puff.emit(p + rv(0.5) * Vector3(1, 0, 1), Vector3.UP * sp * 0.10 + rv(0.8), 1.1, 0.5, 2.4, Color(0.9, 0.96, 1.0, 0.42), 3.0)

func crash(p: Vector3, dv: float) -> void:
	if not near(p): return
	Sfx.play("crash", p, clampf(dv - 14.0, -10.0, 4.0), randf_range(0.8, 1.15))
	for k in mini(int(dv), 12): add.emit(p + rv(0.6), rv(6.0) + Vector3.UP * 2.0, randf_range(0.2, 0.5), 0.12, 0.03, Color(1.0, 0.7, 0.3, 1.0), 9.0)

var _tm: StandardMaterial3D
var _tcol := {}

## material de raio por cor, criado uma vez
func _beam_mat(c: Color) -> StandardMaterial3D:
	if not _tcol.has(c):
		var m := _tm.duplicate() as StandardMaterial3D
		m.albedo_color = c * 1.4
		_tcol[c] = m
	return _tcol[c]

func zap(p: Vector3, c: Color) -> void:
	if not near(p): return
	add.emit(p, Vector3.ZERO, 0.14, 0.9, 0.2, Color(c, 1.0))
	for k in 4: add.emit(p, rv(4.0) + Vector3.UP * 1.5, randf_range(0.12, 0.3), 0.12, 0.03, Color(c, 1.0), 9.0)

## brilho contínuo acompanhando uma arma de luz
func glow_at(p: Vector3, c: Color, s: float) -> void: add.emit(p, Vector3.ZERO, 0.05, s * 1.5, s * 1.2, Color(c, 0.35))

func muzzle(xf: Transform3D, ray := false, cor := Color.TRANSPARENT) -> void:
	var c := cor if cor.a > 0.0 else (Color(0.2, 1.0, 0.5) if ray else Color(1.0, 0.7, 0.25))
	var p := xf.origin
	flash.global_transform = Transform3D(Basis(xf.basis.x * 0.16, xf.basis.z * 0.75, xf.basis.y * 0.16), p)
	flash.set_instance_shader_parameter("beam_color", c)
	flash.visible = true
	_flash_t = 0.045
	add.emit(p - xf.basis.z * 0.15, Vector3.ZERO, 0.06, 0.9, 0.5, Color(c, 1.0))
	light(p, c, 3.0, 8.0, 0.07)

func tracer(a: Vector3, b: Vector3, ray := false, cor := Color.TRANSPARENT) -> void:
	var l := a.distance_to(b)
	if l < 1.0: return
	var m := tracers[tr_i]
	tr_life[tr_i] = 0.16 if ray else 0.045
	tr_i = (tr_i + 1) % tracers.size()
	m.material_override = _beam_mat(cor) if ray and cor.a > 0.0 else m.get_meta("b" if ray else "a")
	var d := (b - a) / l
	m.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT).scaled_local(Vector3(0.06 if ray else 0.018, 0.06 if ray else 0.018, l)), (a + b) * 0.5)
	m.visible = true

func skid(a: Vector3, b: Vector3, w := 0.22) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.05 or l > 3.0: return
	var bas := Basis.looking_at(d / l, Vector3.UP).scaled_local(Vector3(w, 1, l * 1.05))
	skid_mm.set_instance_transform(skid_i, Transform3D(bas, (a + b) * 0.5 + Vector3.UP * 0.035))
	skid_mm.set_instance_color(skid_i, Color(1, 1, 1, 0.42))
	skid_i = (skid_i + 1) % NS

func explosion(p: Vector3, r: float, by_player: bool, ray := false) -> void:
	var c := Color(0.25, 1.0, 0.55) if ray else Color(1.0, 0.5, 0.12)
	Sfx.play("boom", p, 4.0, 1.4 if ray else randf_range(0.85, 1.0))
	light(p, c, 9.0, r * 3.0, 0.6)
	add.emit(p, Vector3.ZERO, 0.32, r * 1.4, r * 2.6, Color(c.r, c.g, c.b, 1.0))
	for k in 14: add.emit(p + rv(r * 0.16), rv(r * 0.8) + Vector3.UP * 3.0, randf_range(0.35, 0.8), r * 0.42, r * 0.1, Color(c.r, c.g * randf_range(0.7, 1.2), c.b, 0.9), 3.0)
	if not ray:
		for k in 12: puff.emit(p + rv(r * 0.2), rv(r * 0.4) + Vector3.UP * randf_range(2, 5), randf_range(1.2, 2.4), r * 0.25, r * 0.8, Color(0.10, 0.09, 0.09, 0.7), -0.8)
	if G.player:
		var d: float = G.player.center().distance_to(p)
		G.player.shake(clampf(1.4 - d / 45.0, 0.0, 1.0))
		if d < r and not (ray and by_player and d > r * 0.5): G.player.hurt((1.0 - d / r) * 85.0, p)
	if G.pop: G.pop.blast(p, r, by_player)
	if G.traffic: G.traffic.blast(p, r, by_player)
	if G.life: G.life.blast(p, r, by_player)
	if by_player and G.police: G.police.crime("explosao", p)
