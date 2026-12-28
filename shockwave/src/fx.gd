class_name FX extends Node3D
## Efeitos leves em malha: rastros, clarao, estouros, numeros.
static var me: FX
var lights: Array = []
func _init() -> void: me = self
func _ready() -> void:
	for i in 3: var l := OmniLight3D.new(); l.light_energy = 0; l.shadow_enabled = false; l.visible = false; add_child(l); lights.append(l)
static func ok() -> bool: return is_instance_valid(me) and me.is_inside_tree()
static func flash(p: Vector3, k: Color, e := 3.0, r := 8.0, t := .12) -> void:
	if not ok(): return
	var l: OmniLight3D = me.lights.pop_front(); me.lights.append(l)
	l.position = p; l.light_color = k; l.omni_range = r; l.light_energy = e; l.visible = true
	var tw := me.create_tween(); tw.tween_property(l, "light_energy", 0.0, t); tw.tween_callback(func(): l.visible = l.light_energy > .01)
static func burst(p: Vector3, k: Color, r := 1.0, t := .25) -> void:
	if not ok(): return
	var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 1; s.height = 2; s.radial_segments = 14; s.rings = 7; m.mesh = s; var mt := Kit.mat_fx(k); m.material_override = mt; m.position = p; m.scale = Vector3.ONE * r * .25; me.add_child(m)
	var tw := me.create_tween().set_parallel(); tw.tween_property(m, "scale", Vector3.ONE * r, t).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); tw.tween_method(func(v): mt.set_shader_parameter("fade", v), 1.0, 0.0, t); tw.chain().tween_callback(m.queue_free)
static func ring(p: Vector3, k: Color, r: float, t: float, y := .25) -> void:
	if not ok(): return
	var m := MeshInstance3D.new(); var s := TorusMesh.new(); s.outer_radius = 1; s.inner_radius = .9; s.rings = 32; s.ring_segments = 6; m.mesh = s; var mt := Kit.mat_fx(k); m.material_override = mt; m.position = p + Vector3.UP * y; m.scale = Vector3(.1, 2, .1); me.add_child(m)
	var tw := me.create_tween().set_parallel(); tw.tween_property(m, "scale", Vector3(r, 2.5, r), t); tw.tween_method(func(v): mt.set_shader_parameter("fade", v), 1.0, .2, t); tw.chain().tween_callback(m.queue_free)
static func line(a: Vector3, b: Vector3, k: Color, w := .02, t := .09, jag := false) -> void:
	if not ok() or a.distance_to(b) < .05: return
	var kit := Kit.new(); var n := maxi(2, int(a.distance_to(b) / 1.2)) if jag else 1; var prev := a
	for i in n:
		var q := a.lerp(b, float(i + 1) / n)
		if jag and i < n - 1: q += Vector3(randf_range(-.3, .3), randf_range(-.3, .3), randf_range(-.3, .3))
		var d := q - prev
		if d.length() > .01: kit.put("cyl_5_100", Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(w, d.length(), w)), (prev + q) / 2), Color.WHITE)
		prev = q
	var mt := Kit.mat_fx(k); var m := kit.node(); m.material_override = mt; me.add_child(m)
	var tw := me.create_tween(); tw.tween_method(func(v): mt.set_shader_parameter("fade", v), 1.6, 0.0, t); tw.tween_callback(m.queue_free)
static func bits(p: Vector3, k: Color, n := 8, sp := 4.0) -> void:
	if not ok(): return
	var c := CPUParticles3D.new(); var b := BoxMesh.new(); b.size = Vector3.ONE * .055; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = k; b.material = mt
	c.mesh = b; c.amount = n; c.one_shot = true; c.explosiveness = 1; c.lifetime = .6; c.spread = 180; c.initial_velocity_min = sp * .4; c.initial_velocity_max = sp; c.scale_amount_min = .4; c.position = p; me.add_child(c); c.emitting = true
	me.get_tree().create_timer(.8, false).timeout.connect(c.queue_free)
static func num(p: Vector3, tx: String, k: Color, big := false) -> void:
	if not ok(): return
	var l := Label3D.new(); l.text = tx; l.font = load("res://assets/font/barlow6.woff2"); l.font_size = 72 if big else 48; l.pixel_size = .0016; l.fixed_size = true; l.no_depth_test = true; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.modulate = k; l.outline_size = 14; l.position = p + Vector3(randf_range(-.3, .3), randf_range(0, .3), 0); me.add_child(l)
	var tw := me.create_tween().set_parallel(); tw.tween_property(l, "position:y", l.position.y + .8, .6); tw.tween_property(l, "modulate:a", 0.0, .6).set_delay(.2); tw.chain().tween_callback(l.queue_free)
