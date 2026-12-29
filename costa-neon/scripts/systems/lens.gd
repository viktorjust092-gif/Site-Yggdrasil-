class_name Lens
extends Node3D
## Lente da câmera: desfoque de movimento por pixel, raios de sol e adaptação do olho (exposição HDR).
## As duas telas ficam escondidas quando não contribuem, para não pagar a cópia da imagem à toa.

const EXPO := 1.0 / 62.0        ## tempo de obturador em segundos; independe do FPS
const ROT := 0.35               ## giros de câmera borram menos que o deslocamento

var blur: MeshInstance3D
var rays: MeshInstance3D
var mb: ShaderMaterial
var mr: ShaderMaterial
var amount := 0.0
var ray_power := 0.0
var adapt := 1.0                ## 1 = neutro; menor quando a câmera encara o sol
var flash := 0.0                ## clarão (explosão, raio) que ofusca por instantes
var _cam: Camera3D
var _prev := Transform3D.IDENTITY
var _occ := 0.0
var _occ_t := 0.0

func _ready() -> void:
	process_priority = 900 # depois da câmera do jogador e do menu
	mb = ShaderMaterial.new()
	mb.shader = load("res://shaders/motion_blur.gdshader")
	mb.render_priority = -128
	blur = _screen(mb)
	mr = ShaderMaterial.new()
	mr.shader = load("res://shaders/sun_rays.gdshader")
	mr.render_priority = 120
	rays = _screen(mr)

func _screen(m: ShaderMaterial) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var i := MeshInstance3D.new()
	i.mesh = q
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	i.visible = false
	add_child(i)
	return i

func _process(dt: float) -> void:
	var c := G.cam
	if c == null or not is_instance_valid(c): return
	var t := c.get_camera_transform()
	_expose(c, t, dt)
	_sun(c, t)
	var jump := c != _cam or t.origin.distance_to(_prev.origin) > 25.0
	if jump or dt <= 0.0 or not G.opt.blur or G.state != G.S.PLAY:
		blur.visible = false
		amount = 0.0
	else: _motion(c, t, dt)
	_cam = c
	_prev = t

func _motion(c: Camera3D, t: Transform3D, dt: float) -> void:
	var ib := _prev.basis.inverse()
	var o := ib * (t.origin - _prev.origin)
	var q := (ib * t.basis).get_rotation_quaternion()
	var pl: Player = G.player
	var drive := pl.vehicle != null
	var sp := o.length() / dt
	var turn := q.get_angle() / dt
	# a pé só aparece em corrida, queda ou giro brusco; dirigindo cresce com a velocidade
	var want := smoothstep(7.0, 26.0, sp) if drive else smoothstep(9.0, 24.0, sp) * 0.8 + smoothstep(2.5, 7.0, turn) * 0.35
	amount = lerpf(amount, clampf(want, 0.0, 1.0), minf(dt * 8.0, 1.0))
	blur.visible = amount > 0.03
	if not blur.visible: return
	mb.set_shader_parameter("prev_from_cur", Projection(Transform3D(Basis(Quaternion.IDENTITY.slerp(q, ROT)), o)))
	mb.set_shader_parameter("shutter", amount * minf(EXPO / dt, 2.5) * G.opt.blur_k)
	var n: Node3D = pl.vehicle if drive else pl.vis
	var h := n.global_transform.orthonormalized()
	var hi := h.basis.inverse()
	mb.set_shader_parameter("hero_from_view", Projection(Transform3D(hi * t.basis, hi * (t.origin - h.origin))))
	var ctr := Vector3(0, 0.95, 0)
	var half := Vector3(0.75, 1.05, 0.75)
	if drive:
		var s: Dictionary = pl.vehicle.spec
		var top: float = maxf(s.get("roof", 1.4), 1.25 if pl.vehicle.is_moto or s.get("open", false) else 0.0) + (0.75 if pl.vehicle.is_moto else 0.35)
		var side: float = s.w * 0.5 + 0.35
		half = Vector3(side, (top - 0.07) * 0.5, s.l * 0.5 + 0.3)
		ctr = Vector3(0, 0.07 + half.y, 0)
		if pl.vehicle.is_air:
			half.x = float(s.voo[4]) + 0.4 if s.has("plane") else float(AirMesh.info[pl.vehicle.kind].helices[0][1]) + 0.2
			half.y += 0.4
	mb.set_shader_parameter("hero_c", ctr)
	mb.set_shader_parameter("hero_h", half)
	var r := Rect2(0.5, 0.5, 0, 0)
	var vs := Vector2(get_viewport().get_visible_rect().size)
	for i in 8:
		var w := h * (ctr + half * Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1))
		if c.is_position_behind(w): r = Rect2(0, 0, 1, 1)
		else:
			var u := c.unproject_position(w) / vs
			r = Rect2(u, Vector2.ZERO) if i == 0 else r.expand(u)
	mb.set_shader_parameter("hero_uv", Vector4(r.position.x - 0.01, r.position.y - 0.01, r.end.x + 0.01, r.end.y + 0.01))

func _sun(c: Camera3D, t: Transform3D) -> void:
	var sky: DayNight = G.sky
	var d := sky.sun.global_basis.z
	var f := -t.basis.z.dot(d)
	ray_power = 0.0
	if G.opt.beams and f > 0.3 and d.y > 0.005:
		var low := smoothstep(0.95, 0.30, d.y) # sol baixo atravessa mais ar
		ray_power = smoothstep(0.35, 0.8, f) * low * sky.ray_k * (1.0 - sky.night)
	rays.visible = ray_power > 0.02
	if not rays.visible: return
	mr.set_shader_parameter("sun_uv", c.unproject_position(t.origin + d * 900.0) / Vector2(get_viewport().get_visible_rect().size))
	var k := sky.sun.light_color
	mr.set_shader_parameter("sun_col", Vector3(k.r, k.g, k.b))
	mr.set_shader_parameter("power", ray_power)

## encarar o sol fecha a pupila; sombra e costas para a luz abrem
func _expose(c: Camera3D, t: Transform3D, dt: float) -> void:
	var sky: DayNight = G.sky
	var d := sky.sun.global_basis.z
	_occ_t -= dt
	if _occ_t <= 0.0:
		_occ_t = 0.25
		var q := PhysicsRayQueryParameters3D.create(t.origin, t.origin + d * 260.0, 1)
		_occ = 0.0 if d.y < 0.01 or c.get_world_3d().direct_space_state.intersect_ray(q).is_empty() else 1.0
	var f := smoothstep(0.1, 0.95, -t.basis.z.dot(d)) * (1.0 - _occ) * (1.0 - sky.night)
	var want := lerpf(1.10, 0.86, f) + _occ * 0.05
	adapt = lerpf(adapt, want, minf(dt * (1.1 if want > adapt else 2.4), 1.0))
	flash = maxf(flash - dt * 1.8, 0.0)
	sky.env.tonemap_exposure = sky.expo * (adapt if G.opt.grade else 1.0) * (1.0 + flash)
