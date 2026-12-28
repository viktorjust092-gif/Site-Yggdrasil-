class_name Look extends Node3D
## Atmosfera: reflexo planar, brilho das lampadas, feixes de luz, poeira e qualidade automatica.
var w
var vp: SubViewport
var mc: Camera3D
var shafts: MultiMeshInstance3D
var dust: CPUParticles3D
var t := 0.0
var fy := 0.0
var slow := 0.0
var step := 0
static var tuned := {}   # reducoes automaticas desta sessao

static func on(k: String) -> bool: return G.opt.get(k, true) and not tuned.has(k)
func setup(world) -> void:
	w = world; fy = w.player.global_position.y; _shafts(); _dust()
	vp = SubViewport.new(); vp.own_world_3d = false; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.positional_shadow_atlas_size = 0; vp.use_occlusion_culling = false; add_child(vp)
	mc = Camera3D.new(); mc.cull_mask = 1; mc.far = 36; mc.near = .08; var e: Environment = w.dist.env.duplicate(); e.glow_enabled = false; mc.environment = e; vp.add_child(mc); mc.current = true
	for n in [w.player.gunm, w.player.handm]: n.layers = 2
	w.dist._mats.f.set_shader_parameter("mirror", vp.get_texture()); _apply()
func _apply() -> void:
	var m := on("mirror"); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if m else SubViewport.UPDATE_DISABLED
	w.dist._mats.f.set_shader_parameter("mirror_on", 1.0 if m else 0.0); shafts.visible = on("shaft"); dust.visible = on("shaft"); dust.emitting = on("shaft"); w.dist.env.glow_enabled = on("glow")
	var s := get_window().size if get_window() else Vector2i(1280, 720); vp.size = Vector2i(maxi(64, int(s.x * .42)), maxi(64, int(s.y * .42)))
func _process(dt: float) -> void:
	var pl: Player = w.player
	if pl == null: return
	t -= dt; dust.global_position = pl.cam.global_position + pl.fwd() * 4
	if on("mirror"):
		var r: int = w.dist.g.room_at(pl.global_position)
		if r >= 0 and pl.is_on_floor() and absf(w.dist.g.rooms[r].y - fy) > .01: fy = w.dist.g.rooms[r].y; w.dist._mats.f.set_shader_parameter("mirror_y", fy)
		var c := pl.cam.global_transform; var f := -c.basis.z; var u := c.basis.y; f.y *= -1; u.y *= -1
		mc.global_transform = Transform3D(Basis.looking_at(f, -u), Vector3(c.origin.x, 2 * fy - c.origin.y, c.origin.z)); mc.fov = pl.cam.fov
	if t <= 0:
		t = .15; var L: Array = w.dist.lamps.duplicate(); var o := pl.cam.global_position + pl.fwd() * 4; L.sort_custom(func(a, b): return a.p.distance_squared_to(o) < b.p.distance_squared_to(o))
		var P := PackedVector4Array(); var K := PackedVector3Array()
		for i in 6:
			if i < L.size(): var q: Vector3 = L[i].p; P.append(Vector4(q.x, q.y, q.z, 1.0)); var k: Color = w.dist.BL if L[i].c == w.dist.CL else w.dist.BL2; K.append(Vector3(k.r, k.g, k.b))
			else: P.append(Vector4.ZERO); K.append(Vector3.ZERO)
		for m in w.dist._mats.values(): m.set_shader_parameter("lp", P); m.set_shader_parameter("lc", K)
	# celular sem folego: corta primeiro o que mais custa
	if G.opt.get("auto", true) and OS.has_feature("mobile") and not get_tree().paused:
		slow = slow + dt if Engine.get_frames_per_second() < 34 else maxf(0, slow - dt)
		if slow > 4 and step < 4:
			slow = -3; step += 1
			match step:
				1: tuned.mirror = 1
				2: tuned.glow = 1
				3: get_viewport().scaling_3d_scale = minf(G.opt.scale, .6)
				4: tuned.shaft = 1
			_apply()
func _shafts() -> void:
	var L := []; var g: Gen = w.dist.g
	for q in w.dist.lamps:
		if q.k == "cor": continue
		var h: float = q.p.y - g.h_at(q.p); L.append([Transform3D(Basis.from_scale(Vector3(h * .42, h, h * .42)), q.p - Vector3.UP * h * .5), (w.dist.BL if q.c == w.dist.CL else w.dist.BL2) * .20])
	for r in g.rooms: # clarao da tempestade entrando em diagonal nas pracas abertas
		if not r.sky: continue
		for i in 3:
			var c := Vector3((r.r.position.x + r.r.size.x * (.25 + i * .25)) * 3, r.y + 6.5, (r.r.position.y + r.r.size.y * (.3 + .2 * (i % 2))) * 3)
			L.append([Transform3D(Basis.from_euler(Vector3(.35, .5, .42)) * Basis.from_scale(Vector3(2.6, 17, 2.6)), c), Color(w.dist.th.l2).lerp(Color(.75, .85, .95), .55) * .10])
	var m := CylinderMesh.new(); m.top_radius = .1; m.bottom_radius = 1; m.height = 1; m.cap_top = false; m.cap_bottom = false; m.radial_segments = 24; m.rings = 0; var mt := ShaderMaterial.new(); mt.shader = load("res://assets/shader/shaft.gdshader"); m.material = mt
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = m; mm.instance_count = L.size()
	for i in L.size(): mm.set_instance_transform(i, L[i][0]); mm.set_instance_color(i, L[i][1])
	shafts = MultiMeshInstance3D.new(); shafts.multimesh = mm; shafts.layers = 2; add_child(shafts)
func _dust() -> void:
	dust = CPUParticles3D.new(); var q := QuadMesh.new(); q.size = Vector2(.018, .018); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; mt.albedo_color = Color(w.dist.BL.r, w.dist.BL.g, w.dist.BL.b, .38); q.material = mt
	dust.mesh = q; dust.amount = 60; dust.lifetime = 7; dust.preprocess = 6; dust.local_coords = false; dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; dust.emission_box_extents = Vector3(7, 2.5, 7); dust.gravity = Vector3(0, .015, 0); dust.initial_velocity_min = .04; dust.initial_velocity_max = .2; dust.spread = 180; dust.scale_amount_min = .4; dust.scale_amount_max = 1.5; dust.layers = 2; add_child(dust)
