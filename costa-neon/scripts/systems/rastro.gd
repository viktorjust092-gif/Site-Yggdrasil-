class_name Rastro
extends Node3D
## Fitas no ar atrás da aeronave do jogador: vapor nas pontas das asas (curvas fortes e jatos em altitude)
## e fumaça colorida de show. Cada fita é 1 malha fixa; a CPU só empurra 1 ponto a cada passo.

const N := 64
var fumaca := false
var v: Vehicle
var _f: Array = []            ## {n, m, pts, viva}
var _t := 0.0
static var _malha: ArrayMesh

func _ready() -> void:
	top_level = true
	if _malha == null:
		var b := MB.new()
		for i in N:
			for s: float in [-1.0, 1.0]: b.vert(Vector3.ZERO, Vector3.UP, Vector2(i, s))
			if i > 0:
				var a := i * 2
				b.ix.append_array([a - 2, a - 1, a + 1, a - 2, a + 1, a])
		_malha = b.commit()
	for k in 3:
		var n := MeshInstance3D.new()
		n.mesh = _malha
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3.ONE * -60000.0, Vector3.ONE * 120000.0)
		n.visible = false
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/rastro.gdshader")
		m.render_priority = 3
		n.material_override = m
		add_child(n)
		var p := PackedVector4Array()
		p.resize(N)
		_f.append({n = n, m = m, pts = p, viva = 0})

func liga(q: Vehicle) -> void:
	v = q
	fumaca = false
	var ton: Color = v.spec.get("cor", Color.WHITE)
	for k in 3:
		_f[k].m.set_shader_parameter("cor", Color(1, 1, 1) if k < 2 else Color.WHITE.lerp(ton.lightened(0.15), 0.72))
		_f[k].m.set_shader_parameter("larg", Vector2(0.10, 0.9 + v.spec.l * 0.03) if k < 2 else Vector2(0.45, 4.2))

func desliga() -> void: v = null

func _process(dt: float) -> void:
	if v and (not is_instance_valid(v) or v.dead): v = null
	var o: Voo = v.voo if v else null
	var s := v.linear_velocity.length() if v else 0.0
	_t += dt
	var anda := _t >= 0.055
	if anda: _t = 0.0
	for k in 3:
		var q: Dictionary = _f[k]
		var a := 0.0
		var p := Vector3.ZERO
		if v and not v.spec.has("heli"):
			if k < 2:
				var pt: Array = AirMesh.info[v.kind].pontas
				p = v.vis.global_transform * (pt[k] as Vector3)
				if s > 30.0 and not o.solo: a = clampf((o.carga - 2.2) * 0.30, 0.0, 0.75) * smoothstep(30.0, 75.0, s) + (clampf((p.y - 500.0) / 400.0, 0.0, 0.8) if v.spec.has("jet") else 0.0)
			elif fumaca and not o.solo:
				p = v.vis.global_transform * Vector3(0, 0.75, v.spec.l * 0.30)
				a = 0.85
		if a <= 0.01 and q.viva <= 0:
			if q.n.visible: q.n.visible = false
			continue
		var l: PackedVector4Array = q.pts
		if a <= 0.01: p = Vector3(l[0].x, l[0].y, l[0].z)
		if q.viva <= 0: l.fill(Vector4(p.x, p.y, p.z, 0.0)) # fita nova começa aqui
		if a > 0.01: q.viva = N
		if anda:
			q.viva -= 1
			for i in range(N - 1, 0, -1): l[i] = l[i - 1]
		l[0] = Vector4(p.x, p.y, p.z, minf(a, 1.0))
		q.pts = l
		q.m.set_shader_parameter("pts", l)
		q.m.set_shader_parameter("frac", _t / 0.055)
		q.n.visible = true
