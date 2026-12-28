class_name Animal
extends StaticBody3D
## Bicho com IA simples: pasta, foge de tiros e gente, e a onça ataca. Movimento direto sobre o relevo.

enum St { GRAZE, WALK, FLEE, HUNT, DOWN }
## nome, vida, passo, corrida, comprimento, altura, largura, distância de susto, cores
const KINDS := {
	"capivara": ["Capivara", 60, 0.7, 7.0, 1.15, 0.62, 0.42, 7.0, [Color("7a5230"), Color("8d6238")]],
	"vaca": ["Vaca", 180, 0.6, 5.0, 2.2, 1.45, 0.72, 3.0, [Color("f1ece2"), Color("8a5a36"), Color("c9a27a")]],
	"cavalo": ["Cavalo", 160, 1.0, 13.0, 2.1, 1.62, 0.55, 9.0, [Color("6a3c20"), Color("2a201c"), Color("c8a878")]],
	"veado": ["Veado", 55, 1.0, 12.5, 1.5, 1.15, 0.38, 26.0, [Color("a5713f"), Color("b98350")]],
	"javali": ["Javali", 95, 1.0, 9.0, 1.35, 0.85, 0.48, 13.0, [Color("3a2e26"), Color("4b3b2e")]],
	"onca": ["Onça-pintada", 170, 1.3, 11.5, 1.75, 0.85, 0.44, 0.0, [Color("e0a040"), Color("d6953a")]],
	"cachorro": ["Vira-lata", 45, 1.2, 9.0, 0.85, 0.58, 0.27, 2.0, [Color("c99a5c"), Color("e9e2d4"), Color("3a3230")]],
	"cabra": ["Cabra", 50, 0.9, 7.5, 1.05, 0.85, 0.34, 6.0, [Color("e8e2d4"), Color("8c7a66")]],
}
static var _mesh := {}

var kind := ""
var hp := 1.0
var state := St.GRAZE
var vis: MeshInstance3D
var cs: CollisionShape3D
var dir := Vector3.FORWARD
var t := 0.0
var gait := 0.0
var head := 0.0
var fall := 0.0
var bite := 0.0

func _init() -> void:
	collision_layer = 8
	collision_mask = 0
	vis = MeshInstance3D.new()
	vis.visibility_range_end = 170.0
	add_child(vis)
	cs = CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	add_child(cs)

func is_down() -> bool: return state == St.DOWN

func spawn(k: String, p: Vector3) -> void:
	kind = k
	var d: Array = KINDS[k]
	hp = d[1]
	state = St.GRAZE
	t = randf_range(1.0, 5.0)
	fall = 0.0
	bite = 0.0
	dir = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	vis.mesh = mesh_of(k)
	vis.set_instance_shader_parameter("tint", d[8][randi() % d[8].size()])
	(cs.shape as BoxShape3D).size = Vector3(d[6] * 1.2, d[5] * 0.75, d[4])
	cs.position.y = d[5] * 0.65
	cs.disabled = false
	global_position = p
	rotation = Vector3(0, atan2(-dir.x, -dir.z), 0)

func scare(from: Vector3, time := 6.0) -> void:
	if state == St.DOWN or (kind == "onca" and state == St.HUNT): return
	state = St.FLEE
	t = time + randf() * 3.0
	dir = global_position - from
	dir.y = 0.0
	dir = dir.normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5))

func hit(d: float, point: Vector3, dv: Vector3, by_player: bool) -> void:
	if state == St.DOWN: return
	hp -= d
	G.fx.hit_person(point, dv)
	if by_player: G.hud.hitmark(hp <= 0.0)
	if hp <= 0.0:
		state = St.DOWN
		t = 25.0
		cs.set_deferred("disabled", true)
		Sfx.play("grunt", global_position, -4.0, _pitch() * 0.8)
		if by_player: G.life.on_kill(self)
	else:
		Sfx.play("grunt", global_position, -8.0, _pitch())
		if kind == "onca": state = St.HUNT; t = 20.0
		else: scare(point - dv * 6.0)

func _pitch() -> float: return clampf(1.6 / float(KINDS[kind][4]), 0.6, 2.2)

func step(dt: float) -> void:
	if state == St.DOWN:
		fall = minf(fall + dt * 3.0, 1.0)
		vis.set_instance_shader_parameter("pose", Vector4(0, 0, 0, fall))
		return
	t -= dt
	bite -= dt
	var d: Array = KINDS[kind]
	var pl: Player = G.player
	var to := pl.global_position - global_position
	var dist := to.length()
	var foot := pl.vehicle == null and not pl.dead
	var quiet := 0.45 if pl.crouching else 1.0
	if kind == "onca":
		if state != St.HUNT and foot and dist < 24.0 * quiet and G.state == G.S.PLAY:
			state = St.HUNT
			t = 14.0
			Sfx.play("grunt", global_position, 4.0, 0.7)
		if state == St.HUNT:
			dir = Vector3(to.x, 0, to.z).normalized()
			if t <= 0.0 or not foot or dist > 55.0: scare(pl.global_position, 5.0)
			elif dist < 1.9 and bite <= 0.0:
				bite = 1.1
				pl.hurt(14.0, global_position)
				Sfx.play("grunt", global_position, 0.0, 0.9)
	elif state != St.FLEE and dist < (float(d[7]) * quiet if foot else 9.0 + pl.vel().length() * 0.6): scare(pl.global_position)
	if t <= 0.0 and state != St.HUNT:
		if state == St.GRAZE or state == St.FLEE:
			state = St.WALK if state == St.GRAZE else St.GRAZE
			t = randf_range(3.0, 8.0)
			dir = dir.rotated(Vector3.UP, randf_range(-1.4, 1.4))
		else:
			state = St.GRAZE
			t = randf_range(4.0, 11.0)
	var sp := 0.0
	match state:
		St.WALK: sp = d[2]
		St.FLEE, St.HUNT: sp = d[3]
	if state == St.HUNT and dist < 1.5: sp = 0.0
	if sp > 0.0:
		var p := global_position + dir * sp * dt
		var ahead := global_position + dir * maxf(sp * 0.35, 1.2)
		var y := MapData.height(p.x, p.z)
		var ya := MapData.height(ahead.x, ahead.z)
		if ya < 0.25 and Terra.shore(ahead.x, ahead.z) > -20.0 or absf(ya - y) > 2.6 or G.life.solid(global_position, dir, sp): dir = dir.rotated(Vector3.UP, 0.9 + randf() * 0.8) # água, barranco ou parede
		else: global_position = Vector3(p.x, y, p.z)
		var want := Basis(Vector3.UP, atan2(-dir.x, -dir.z)).rotated(Vector3.UP.cross(dir).normalized(), -atan2(ya - y, maxf(sp * 0.35, 1.2)) * 0.7)
		global_basis = global_basis.orthonormalized().slerp(want.orthonormalized(), minf(dt * 6.0, 1.0))
	gait += dt * (3.0 + sp * 2.1) * (1.0 if sp > 0.0 else 0.0)
	head = lerpf(head, 1.0 if state == St.GRAZE and kind not in ["onca", "cachorro"] else 0.0, minf(dt * 2.0, 1.0))
	vis.set_instance_shader_parameter("pose", Vector4(fmod(gait, TAU), clampf(sp * 0.22, 0.0, 0.85) if sp > 0.0 else 0.0, head, 0.0))

static func mesh_of(k: String) -> ArrayMesh:
	if _mesh.has(k): return _mesh[k]
	var d: Array = KINDS[k]
	var l: float = d[4]
	var h: float = d[5]
	var w: float = d[6] * 0.5
	var b := MB.new()
	var leg := h * (0.36 if k in ["capivara", "javali"] else 0.55)
	var by := leg + (h - leg) * 0.45
	var bh := (h - leg) * 0.55
	var rings := []
	for q: Array in [[-0.5, 0.45, 0.55, 0.10], [-0.38, 0.9, 0.92, 0.05], [0.0, 1.0, 1.0, 0.0], [0.32, 0.95, 0.95, 0.03], [0.5, 0.4, 0.5, 0.08]]:
		var r := PackedVector3Array()
		for i in 10: r.append(Vector3(cos(TAU * i / 10.0) * w * q[1], by + bh * q[3] + sin(TAU * i / 10.0) * bh * q[2], q[0] * l * 0.86))
		rings.append(r)
	b.loft(rings)
	var dark := Color(0.35, 0.3, 0.28)
	for i in 4:
		var x := w * 0.62 * (-1.0 if i % 2 == 0 else 1.0)
		var z := l * (-0.29 if i < 2 else 0.31)
		b.u2 = Vector2(i + 1, 0)
		b.u = Vector2(z, by)
		b.col = Color.WHITE
		b.tube(Vector3(x, by, z), Vector3(x, leg * 0.45, z), w * 0.34, w * 0.20, 7)
		b.col = dark
		b.tube(Vector3(x, leg * 0.45, z), Vector3(x, 0.0, z), w * 0.19, w * 0.18, 7)
	# pescoço e cabeça
	var nl: float = {"cavalo": 0.62, "veado": 0.50, "vaca": 0.22, "cabra": 0.28}.get(k, 0.05)
	var np := Vector3(0, by + bh * 0.35, -l * 0.36)
	var hp3 := np + Vector3(0, nl * h * 0.62, -l * 0.16 - nl * 0.12)
	b.u2 = Vector2(5, 0)
	b.u = Vector2(np.z, np.y)
	b.col = Color.WHITE
	b.tube(np, hp3, w * 0.62, w * 0.42, 8)
	var hs := l * (0.13 if k != "capivara" else 0.17)
	b.ball(hp3, Vector3(hs * 0.62, hs * 0.72, hs), 9, 6)
	b.tube(hp3 + Vector3(0, -hs * 0.1, -hs * 0.4), hp3 + Vector3(0, -hs * 0.35, -hs * 1.75), hs * 0.52, hs * 0.38, 8)
	b.col = Color(0.12, 0.09, 0.08)
	b.ball(hp3 + Vector3(0, -hs * 0.3, -hs * 1.75), Vector3(hs * 0.34, hs * 0.26, hs * 0.14), 6, 4)
	for s: float in [-1.0, 1.0]:
		b.col = Color(0.03, 0.03, 0.03)
		b.ball(hp3 + Vector3(s * hs * 0.5, hs * 0.22, -hs * 0.6), Vector3.ONE * hs * 0.13, 6, 4)
		b.col = Color(0.85, 0.75, 0.7)
		b.ball(hp3 + Vector3(s * hs * 0.55, hs * 0.72, hs * 0.2), Vector3(hs * 0.16, hs * (0.45 if k != "capivara" else 0.2), hs * 0.12), 6, 4)
		if k in ["vaca", "cabra", "veado"]: # chifres e galhada
			b.col = Color(0.9, 0.85, 0.72)
			var a := hp3 + Vector3(s * hs * 0.35, hs * 0.6, 0)
			var e := a + Vector3(s * hs * 0.9, hs * (1.0 if k == "vaca" else 1.7), hs * (0.0 if k == "vaca" else 0.7))
			b.tube(a, e, hs * 0.13, hs * 0.05, 5)
			if k == "veado":
				b.tube(a.lerp(e, 0.4), a.lerp(e, 0.4) + Vector3(s * 0.02, 0.14, -0.12), 0.012, 0.006, 4)
				b.tube(a.lerp(e, 0.75), a.lerp(e, 0.75) + Vector3(s * 0.12, 0.10, -0.05), 0.012, 0.006, 4)
		if k == "javali":
			b.col = Color(0.95, 0.92, 0.85)
			b.tube(hp3 + Vector3(s * hs * 0.4, -hs * 0.4, -hs * 1.4), hp3 + Vector3(s * hs * 0.6, hs * 0.15, -hs * 1.6), 0.014, 0.005, 4)
	b.u2 = Vector2(6, 1)
	b.u = Vector2.ZERO
	b.col = dark if k in ["vaca", "cavalo"] else Color.WHITE
	if k != "capivara": b.tube(Vector3(0, by + bh * 0.5, l * 0.42), Vector3(0, by - bh * (0.8 if k in ["vaca", "cavalo", "onca"] else 0.1), l * (0.62 if k == "onca" else 0.50)), 0.03 * h + 0.008, 0.02 * h, 5)
	b.u2 = Vector2.ZERO
	if k in ["vaca", "onca"]: # manchas
		b.col = Color(0.12, 0.09, 0.08) if k == "onca" else Color(0.18, 0.13, 0.11)
		var r := RandomNumberGenerator.new()
		r.seed = 5
		for i in (26 if k == "onca" else 7):
			var a := r.randf_range(-0.5, PI + 0.5)
			var z := r.randf_range(-0.33, 0.34) * l * 0.86
			var s := r.randf_range(0.035, 0.055) if k == "onca" else r.randf_range(0.16, 0.28)
			b.ball(Vector3(cos(a) * w * 0.965, by + sin(a) * bh * 0.965, z), Vector3(s * (0.35 + 0.65 * absf(sin(a))), s * (0.35 + 0.65 * absf(cos(a))), s), 6, 4)
	if k == "cavalo":
		b.col = Color(0.1, 0.08, 0.07)
		b.u2 = Vector2(5, 0)
		b.u = Vector2(np.z, np.y)
		b.tube(np + Vector3(0, w * 0.5, 0.10), hp3 + Vector3(0, hs * 0.75, 0.08), 0.05, 0.035, 5)
	_mesh[k] = b.commit(Mats.m.animal)
	return _mesh[k]
