class_name HumanBody
extends MeshInstance3D
## Humanoide procedural em 1 draw call. A pose é um punhado de ângulos enviados como instance uniforms;
## a GPU dobra os membros no vertex shader (human.gdshader), dispensando Skeleton3D.

static var meshes: Array[ArrayMesh] = []
static var all: Array[HumanBody] = []

var fem := false
var hd := false

const SKINS: Array[Color] = [Color("f0c8a4"), Color("d9a37c"), Color("b67a52"), Color("96613f"), Color("805642"), Color("e3b48e")]
const HAIRS: Array[Color] = [Color("17100c"), Color("3a2416"), Color("6e4522"), Color("c79a4e"), Color("8c2f1c"), Color("d8d4cc"), Color("e0489a")]

var upper := Vector4.ZERO
var lower := Vector4.ZERO
var body := Vector4.ZERO
var look := Vector4.ZERO
var phase := 0.0
var flash := 0.0
var gun: MeshInstance3D

static func build_meshes() -> void:
	if meshes.is_empty():
		meshes = [_build(false), _build(true)]
		HumanHD.build()

static func _part(b: MB, from: int, part: int, joint: float) -> void:
	for i in range(from, b.v.size()):
		b.uv2[i] = Vector2(part, smoothstep(joint + 0.05, joint - 0.05, b.v[i].y) if joint > 0.0 else 0.0)

static func _stack(b: MB, rows: Array, x := 0.0, k := 9) -> void:
	var rs := []
	for r: Array in rows: rs.append(MB.ring(Vector3(x + (r[4] if r.size() > 4 else 0.0), r[0], r[3] if r.size() > 3 else 0.0), r[1], r[2], k))
	b.loft(rs)

static func _build(fem: bool) -> ArrayMesh:
	var b := MB.new()
	var sw := 0.92 if fem else 1.0
	var s := b.v.size()
	b.u = Vector2(2, 0) # quadril
	_stack(b, [[0.84, 0.10, 0.08], [0.88, 0.165, 0.115, 0.01], [0.95, 0.172 if fem else 0.165, 0.12, 0.012], [1.03, 0.142 if fem else 0.155, 0.105]], 0.0, 12)
	b.u = Vector2(1, 0) # camisa
	_stack(b, [[1.0, 0.150 if fem else 0.165, 0.112], [1.10, 0.137 if fem else 0.160, 0.105], [1.22, 0.160 * sw + 0.01, 0.118, -0.012 if fem else -0.005],
		[1.32, 0.187 * sw, 0.130 if fem else 0.122, -0.022 if fem else -0.008], [1.41, 0.192 * sw, 0.108], [1.47, 0.115, 0.082], [1.485, 0.07, 0.065]], 0.0, 12)
	b.u = Vector2(6, 0) # gola
	_stack(b, [[1.465, 0.083, 0.078], [1.50, 0.070, 0.066]], 0.0, 9)
	_part(b, s, 0, 0.0)
	s = b.v.size()
	b.u = Vector2.ZERO # pescoço e cabeça
	_stack(b, [[1.44, 0.056, 0.056], [1.57, 0.052, 0.056]], 0.0, 8)
	_stack(b, [[1.545, 0.035, 0.045, -0.035], [1.57, 0.062, 0.075, -0.022], [1.62, 0.080, 0.094, -0.008], [1.68, 0.088, 0.103], [1.74, 0.085, 0.100, 0.004], [1.79, 0.064, 0.076, 0.006], [1.815, 0.02, 0.03, 0.006]], 0.0, 12)
	b.ball(Vector3(0, 1.655, -0.106), Vector3(0.014, 0.022, 0.018), 5, 4)
	for x: float in [-0.087, 0.087]: b.ball(Vector3(x, 1.66, 0.005), Vector3(0.012, 0.027, 0.018), 5, 3)
	b.u = Vector2(5, 0) # olhos, sobrancelha, óculos escuros
	for x: float in [-0.034, 0.034]:
		b.ball(Vector3(x, 1.683, -0.094), Vector3(0.026, 0.018, 0.012), 6, 4) if not fem else b.ball(Vector3(x, 1.683, -0.094), Vector3(0.014, 0.013, 0.010), 6, 4)
	b.box(Vector3(0, 1.612, -0.093), Vector3(0.042, 0.007, 0.01))
	b.u = Vector2(3, 0) # cabelo
	_stack(b, [[1.70, 0.093, 0.075, 0.034], [1.75, 0.095, 0.108, 0.012], [1.80, 0.078, 0.094, 0.006], [1.835, 0.04, 0.05, 0.004], [1.84, 0.01, 0.01, 0.004]], 0.0, 12)
	if fem: _stack(b, [[1.36, 0.045, 0.02, 0.105], [1.48, 0.075, 0.036, 0.085], [1.62, 0.092, 0.055, 0.055], [1.74, 0.092, 0.07, 0.042]], 0.0, 10)
	else: _stack(b, [[1.61, 0.075, 0.035, 0.062], [1.70, 0.090, 0.060, 0.046]], 0.0, 10)
	_part(b, s, 5, 0.0)
	for side: int in [0, 1]:
		var sg := -1.0 if side == 0 else 1.0
		s = b.v.size()
		b.u = Vector2(1, 0) # manga
		_stack(b, [[1.46, 0.030, 0.035], [1.44, 0.058, 0.060], [1.38, 0.064, 0.064, 0.0, sg * 0.006], [1.24, 0.060, 0.060, 0.0, sg * 0.014]], sg * 0.187 * sw, 8)
		b.u = Vector2.ZERO
		_stack(b, [[1.25, 0.045, 0.046, 0.0, 0.0], [1.17, 0.041, 0.043], [1.13, 0.038, 0.041], [1.08, 0.041, 0.043], [0.98, 0.033, 0.034], [0.89, 0.026, 0.028]], sg * 0.207, 8)
		_stack(b, [[0.90, 0.026, 0.030], [0.86, 0.022, 0.042, -0.004], [0.80, 0.018, 0.038, -0.008], [0.76, 0.012, 0.022, -0.012]], sg * 0.207, 7)
		b.ball(Vector3(sg * 0.195, 0.84, -0.045), Vector3(0.014, 0.034, 0.014), 5, 3)
		_part(b, s, side + 1, 1.13)
		s = b.v.size()
		b.u = Vector2(2, 0) # calça
		_stack(b, [[0.95, 0.070, 0.085], [0.88, 0.087, 0.098], [0.74, 0.079, 0.086], [0.55, 0.060, 0.065], [0.50, 0.058, 0.064, -0.004], [0.42, 0.058, 0.064, 0.008], [0.26, 0.050, 0.054, 0.008], [0.09, 0.048, 0.056, 0.004]], sg * 0.092, 9)
		b.u = Vector2(4, 0) # tênis
		_stack(b, [[0.0, 0.050, 0.135, -0.05], [0.035, 0.054, 0.138, -0.05], [0.07, 0.048, 0.105, -0.035], [0.12, 0.043, 0.055, 0.0]], sg * 0.092, 9)
		_part(b, s, side + 3, 0.5)
	return b.commit(Mats.m.human)

func _init(f := false) -> void:
	build_meshes()
	set_sex(f)
	custom_aabb = AABB(Vector3(-1.1, -0.3, -1.1), Vector3(2.2, 2.6, 2.2))

func _enter_tree() -> void: all.append(self)
func _exit_tree() -> void: all.erase(self)

func set_sex(f: bool) -> void:
	fem = f
	mesh = (HumanHD.meshes if hd else meshes)[1 if f else 0]

func set_hd(on: bool) -> void:
	if on == hd: return
	hd = on
	set_sex(fem)

func colors(skin: Color, shirt: Color, pants: Color, hair: Color) -> void:
	set_instance_shader_parameter("skin", skin)
	set_instance_shader_parameter("shirt", shirt)
	set_instance_shader_parameter("pants", pants)
	set_instance_shader_parameter("hair", hair)

func randomize_look(r: RandomNumberGenerator) -> void:
	set_sex(r.randi() % 2 == 1)
	colors(SKINS[r.randi() % SKINS.size()], Color.from_hsv(r.randf(), r.randf_range(0.35, 0.9), r.randf_range(0.5, 1.0)),
		Color.from_hsv(r.randf_range(0.5, 0.7) if r.randf() < 0.6 else r.randf(), r.randf_range(0.1, 0.6), r.randf_range(0.12, 0.75)), HAIRS[r.randi() % HAIRS.size()])
	var h := r.randf_range(0.90, 1.09)
	var w := r.randf_range(0.90, 1.18)
	scale = Vector3(w, h, w)
	dress(r.randi() % 6 if r.randf() < 0.55 else 0, r.randi() % 3, 1 if r.randf() < 0.4 else 0, r.randf_range(-0.2, 0.9), Color.from_hsv(r.randf(), r.randf_range(0.0, 0.7), r.randf_range(0.5, 1.0)), Color.from_hsv(r.randf(), r.randf_range(0.0, 0.5), r.randf_range(0.1, 1.0)))

func dress(pattern: int, sleeve: int, shorts: int, build: float, c2: Color, shoe: Color) -> void:
	set_instance_shader_parameter("outfit", Vector4(pattern, sleeve, shorts, build))
	set_instance_shader_parameter("shirt2", c2)
	set_instance_shader_parameter("shoe", shoe)

const PATTERNS: Array[String] = ["Lisa", "Listrada", "Florida", "Jaqueta aberta", "Bicolor", "Xadrez"]
const SLEEVES: Array[String] = ["Regata", "Manga curta", "Manga longa"]
const HATS: Array[String] = ["Nenhum", "Boné", "Chapéu Panamá", "Gorro", "Capacete", "Moicano", "Cartola", "Coroa"]
const GLASSES: Array[String] = ["Nenhum", "Escuros", "Redondos", "Viseira neon"]
const BACKS: Array[String] = ["Nada", "Mochila", "Asas neon", "Corrente de ouro"]
static var acc_cache := {}
var acc: Array[MeshInstance3D] = []

## acessórios usam a mesma malha-esqueleto do shader (partes 0 e 5), só o jogador os tem
func make_accessories() -> void:
	for i in 3:
		var m := MeshInstance3D.new()
		m.custom_aabb = custom_aabb
		add_child(m)
		acc.append(m)

func apply_style(s: Dictionary) -> void:
	set_sex(s.corpo == 1)
	colors(s.pele, s.camisa, s.calca, s.cabelo)
	dress(s.estampa, s.manga, s.bermuda, s.porte, s.camisa2, s.tenis)
	for i in acc.size():
		var kind: String = ["chapeu", "oculos", "costas"][i]
		var v: int = s[kind]
		acc[i].visible = v > 0
		if v > 0:
			acc[i].mesh = _acc_mesh(kind, v)
			acc[i].set_instance_shader_parameter("shirt", Color("ff3d8f") if kind == "costas" and v == 2 and s.cor_acc.get_luminance() < 0.12 else s.cor_acc)
			acc[i].set_instance_shader_parameter("hair", s.cabelo)
			acc[i].set_instance_shader_parameter("shoe", Color("ffd24a"))

static func _acc_mesh(kind: String, v: int) -> ArrayMesh:
	var id := "%s%d" % [kind, v]
	if acc_cache.has(id): return acc_cache[id]
	var b := MB.new()
	var part := 5
	b.u = Vector2(1, 0)
	if kind == "chapeu":
		match v:
			1:
				_stack(b, [[1.745, 0.100, 0.115, 0.008], [1.80, 0.096, 0.110, 0.008], [1.845, 0.06, 0.07, 0.008], [1.855, 0.01, 0.01, 0.008]], 0.0, 12)
				b.box(Vector3(0, 1.752, -0.155), Vector3(0.16, 0.012, 0.13))
			2:
				_stack(b, [[1.752, 0.19, 0.21], [1.762, 0.19, 0.21]], 0.0, 16)
				_stack(b, [[1.76, 0.102, 0.118], [1.86, 0.090, 0.105], [1.885, 0.05, 0.07]], 0.0, 12)
				b.u = Vector2(5, 0); _stack(b, [[1.765, 0.104, 0.120], [1.79, 0.101, 0.117]], 0.0, 12)
			3: _stack(b, [[1.735, 0.103, 0.117, 0.006], [1.77, 0.106, 0.120, 0.006], [1.83, 0.085, 0.095, 0.006], [1.875, 0.03, 0.03, 0.006]], 0.0, 12)
			4:
				b.ball(Vector3(0, 1.70, 0.005), Vector3(0.135, 0.155, 0.150), 14, 9)
				b.u = Vector2(5, 0); b.ball(Vector3(0, 1.695, -0.055), Vector3(0.115, 0.055, 0.105), 12, 6)
			5:
				b.u = Vector2(3, 0)
				for q in 6: b.box(Vector3(0, 1.86, -0.075 + q * 0.032), Vector3(0.022, 0.13 - absf(q - 2.0) * 0.012, 0.036))
			6:
				_stack(b, [[1.755, 0.155, 0.17], [1.765, 0.155, 0.17]], 0.0, 14)
				_stack(b, [[1.76, 0.098, 0.112], [1.96, 0.105, 0.118], [1.965, 0.06, 0.06]], 0.0, 12)
			7:
				b.u = Vector2(4, 0)
				_stack(b, [[1.77, 0.098, 0.112], [1.81, 0.101, 0.115]], 0.0, 12)
				for q in 6:
					var a := TAU * q / 6.0
					b.tube(Vector3(cos(a) * 0.098, 1.80, sin(a) * 0.112), Vector3(cos(a) * 0.104, 1.875, sin(a) * 0.118), 0.022, 0.004, 5)
	elif kind == "oculos":
		b.u = Vector2(5, 0) if v < 3 else Vector2(1, 0)
		if v == 3: b.box(Vector3(0, 1.684, -0.098), Vector3(0.155, 0.040, 0.035))
		else:
			for x: float in [-0.037, 0.037]:
				if v == 1: b.box(Vector3(x, 1.682, -0.106), Vector3(0.062, 0.036, 0.012))
				else: b.tube(Vector3(x, 1.682, -0.100), Vector3(x, 1.682, -0.112), 0.030, 0.030, 10)
			b.box(Vector3(0, 1.692, -0.106), Vector3(0.03, 0.008, 0.01))
		for x: float in [-0.090, 0.090]: b.box(Vector3(x, 1.688, -0.045), Vector3(0.006, 0.010, 0.11))
	else:
		part = 0
		match v:
			1:
				b.ball(Vector3(0, 1.23, 0.195), Vector3(0.150, 0.215, 0.105), 10, 7); b.ball(Vector3(0, 1.14, 0.285), Vector3(0.095, 0.090, 0.04), 8, 5)
				b.u = Vector2(5, 0)
				for x: float in [-0.115, 0.115]: b.box(Vector3(x, 1.29, -0.118), Vector3(0.028, 0.28, 0.014))
			2:
				for sg: float in [-1.0, 1.0]:
					for q in 5:
						var a := 0.95 - q * 0.36
						var t := Vector3(sg * (0.10 + cos(a) * 0.62), 1.36 + sin(a) * 0.55, 0.30 + q * 0.02)
						b.tri(Vector3(sg * 0.05, 1.38, 0.13), t, t + Vector3(-sg * 0.05, -0.17, 0.03), Vector3(0, 0, 1)); b.tri(Vector3(sg * 0.05, 1.38, 0.129), t, t + Vector3(-sg * 0.05, -0.17, 0.03), Vector3(0, 0, -1))
			3:
				b.u = Vector2(4, 0)
				for q in 15:
					var a := PI * q / 14.0
					b.ball(Vector3(cos(a) * 0.095, 1.455 - sin(a) * 0.17, -0.075 - sin(a) * 0.060), Vector3.ONE * 0.012, 5, 3)
				b.ball(Vector3(0, 1.265, -0.145), Vector3(0.030, 0.030, 0.010), 8, 4)
	_part(b, 0, part, 0.0)
	acc_cache[id] = b.commit(Mats.m.human)
	return acc_cache[id]

func hit_flash() -> void: flash = 1.0

var grips := PackedVector3Array() ## alvos das mãos (E, D) no espaço do corpo; vazio = pose padrão

## resolve ombro e cotovelo no plano lateral para a mão alcançar o alvo, já com o tronco inclinado
func _reach(tg: Vector3, lean: float, lift: float) -> Vector2:
	const A := 0.29
	const B := 0.31
	var s := Vector2(0.94 + lift + 0.48 * cos(lean), -0.48 * sin(lean))
	var d := Vector2(tg.y, tg.z) - s
	var n := clampf(d.length(), 0.12, A + B - 0.012)
	var e := PI - acos(clampf((A * A + B * B - n * n) / (2.0 * A * B), -1.0, 1.0))
	return Vector2(atan2(-d.y, -d.x) - asin(clampf(B * sin(e) / n, -1.0, 1.0)) + lean, e)

func _to(u: Vector4, l: Vector4, b: Vector4, k: Vector4, f: float) -> void:
	upper = upper.lerp(u, f)
	lower = lower.lerp(l, f)
	body = body.lerp(b, f)
	look = look.lerp(k, f)

## pose: "move","aim1","aim2","punch","swim","sit","dead","panic","air","crouch","talk","cuff"
func pose(dt: float, kind: String, speed := 0.0, pitch := 0.0, extra := 0.0) -> void:
	var f := minf(dt * 14.0, 1.0)
	var u := Vector4.ZERO
	var l := Vector4.ZERO
	var b := Vector4.ZERO
	var k := Vector4.ZERO
	var run := clampf((speed - 2.0) / 4.0, 0.0, 1.0)
	phase = fmod(phase + dt * lerpf(4.4, 2.1, run) * maxf(speed, 0.0) * 0.55 + (dt * 1.6 if speed < 0.1 else 0.0), TAU * 8.0)
	var mv := clampf(speed / 1.4, 0.0, 1.0)
	var s := sin(phase)
	var c := cos(phase)
	var leg := lerpf(0.42, 0.88, run) * mv
	u = Vector4(-s * leg * 0.85, s * leg * 0.85, s * leg, -s * leg)
	l = Vector4(lerpf(0.18, 1.45, run) * mv + 0.12, lerpf(0.18, 1.45, run) * mv + 0.12, maxf(c, 0.0) * lerpf(0.7, 1.7, run) * mv, maxf(-c, 0.0) * lerpf(0.7, 1.7, run) * mv)
	b = Vector4(run * 0.16, 0.0, -absf(s) * leg * 0.07 + (sin(phase) * 0.006 if mv < 0.1 else 0.0), 0.10)
	k = Vector4(s * 0.14 * mv, -run * 0.10, 0, 0.015)
	match kind:
		"aim1", "aim2":
			var a := PI * 0.5 + pitch
			u = Vector4(a - 0.10, a, u.z, u.w)
			l = Vector4(0.28 if kind == "aim1" else 0.5, 0.0 if kind == "aim1" else 0.25, l.z, l.w)
			if kind == "aim2": u.y = a - 0.25
			b = Vector4(0.03, 0, b.z, -0.42 if kind == "aim1" else -0.30)
			k = Vector4(0.12, pitch * 0.6, 0, 0.05)
			if extra > 0.5: # agachado
				u.z = 1.15; u.w = 0.25; l.z = 1.35; l.w = 1.7; b.z = -0.40
			f = minf(dt * 20.0, 1.0)
		"crouch":
			u = Vector4(0.3 - s * 0.3 * mv, 0.3 + s * 0.3 * mv, 0.95 + s * 0.35 * mv, 0.75 - s * 0.35 * mv)
			l = Vector4(0.9, 0.9, 1.55, 1.75)
			b = Vector4(0.42, 0, -0.36, 0.1)
			k = Vector4(0, 0.25, 0, 0.05)
		"punch":
			var e := sin(clampf(extra, 0.0, 1.0) * PI)
			u.x = 0.9; l.x = 1.9; u.y = lerpf(0.6, 1.62, e); l.y = lerpf(2.0, 0.05, e)
			b = Vector4(0.12, 0, b.z, 0.05); k.x = e * 0.55
			f = minf(dt * 30.0, 1.0)
		"swim":
			var t := G.time * lerpf(2.6, 6.5, clampf(speed / 5.0, 0.0, 1.0))
			var go := clampf(speed / 2.0, 0.0, 1.0)
			u = Vector4(lerpf(0.7 + sin(t) * 0.3, fposmod(-t, TAU), go), lerpf(0.7 - sin(t) * 0.3, fposmod(-t + PI, TAU), go), sin(t * 2.0) * 0.35, -sin(t * 2.0) * 0.35)
			l = Vector4(0.5, 0.5, 0.35, 0.35)
			b = Vector4(1.35 * go, 0, -0.42 * go, 0.5 * (1.0 - go) + 0.12)
			k = Vector4(0, 0.7 * go, 0, 0.12)
			u.z -= 1.35 * go; u.w -= 1.35 * go
			if go > 0.5:
				upper = u # evita interpolar a volta completa do braço
		"sit":
			u = Vector4(1.15 + extra * 0.25, 1.15 - extra * 0.25, 1.45, 1.45)
			l = Vector4(0.35, 0.35, 1.25, 1.25)
			b = Vector4(-0.10, 0, -0.72, 0.06)
		"sitlow": # conversíveis: pernas esticadas sob o painel
			u = Vector4(1.12 + extra * 0.25, 1.12 - extra * 0.25, 1.46, 1.46)
			l = Vector4(0.42, 0.42, 0.42, 0.42)
			b = Vector4(-0.12, 0, -0.72, 0.02)
		"ride":
			u = Vector4(1.12, 1.12, 1.05, 1.05); l = Vector4(0.25, 0.25, 1.55, 1.55)
			b = Vector4(0.42, 0, -0.80, 0.14); k = Vector4(0, 0.35, 0, 0.26)
		"dead":
			u = Vector4(2.4, -0.5, 0.25, -0.1); l = Vector4(0.6, 0.3, 0.5, 0.1)
			b = Vector4(0, 0, 0, 0.5); k = Vector4(0.2, 0.2, 0, 0.18)
		"panic":
			u.x = 2.7 + s * 0.25; u.y = 2.7 - s * 0.25; l.x = 0.6; l.y = 0.6; b.w = 0.28
		"air":
			u = Vector4(0.9, -0.5, 0.75, -0.25); l = Vector4(0.7, 0.6, 1.1, 0.7); b = Vector4(0.12, 0, 0, 0.35)
		"talk":
			var t := G.time * 2.2 + phase
			u.x = 0.6 + sin(t) * 0.35; l.x = 1.2 + cos(t * 1.3) * 0.3
		"cuff":
			u = Vector4(2.6, 2.6, 0, 0); l = Vector4(0.9, 0.9, 0, 0); b.w = 0.2
	if grips.size() == 2 and kind in ["ride", "sit", "sitlow"]:
		for i in 2:
			var a := _reach(grips[i], b.x, b.z)
			u[i] = a.x
			l[i] = a.y
		b.w = asin(clampf((absf(grips[0].x) - 0.207) / 0.58, -0.25, 0.5))
	flash = move_toward(flash, 0.0, dt * 5.0)
	_to(u, l, b, k, f)
	look.z = flash
	set_instance_shader_parameter("upper", upper)
	set_instance_shader_parameter("lower", lower)
	set_instance_shader_parameter("body", body)
	set_instance_shader_parameter("look", look)
	for a in acc:
		a.set_instance_shader_parameter("body", body)
		a.set_instance_shader_parameter("look", look)
	if gun and gun.visible: gun.transform = hand_xf()

## cinemática direta da mão direita, idêntica ao shader
func hand_xf() -> Transform3D:
	var a := Basis(Vector3.RIGHT, upper.y) * Basis(Vector3.BACK, body.w)
	var e := Basis(Vector3.RIGHT, lower.y)
	var sh := Vector3(0.195, 1.42, 0)
	var el := Vector3(0.215, 1.13, 0)
	var hand := Vector3(0.207, 0.84, -0.01)
	var p := a * ((e * (hand - el) + el) - sh) + sh
	var r := a * e
	var hc := Vector3(0, 0.94, 0)
	var t := Basis(Vector3.BACK, body.y) * Basis(Vector3.RIGHT, -body.x) * Basis(Vector3.UP, look.x)
	p = t * (p - hc) + hc + Vector3(0, body.z, 0)
	return Transform3D(t * r * Basis(Vector3.RIGHT, Vector3(0, 0, -1), Vector3.UP), p)
