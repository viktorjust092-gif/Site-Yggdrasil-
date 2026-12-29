extends Node3D
## vitrine de aeronaves: --tipos=a,b --vistas=frente,lado,tras,cima,cabine --leve --voo --hora=15 --saida=pasta
var _a := {}
func _ready() -> void:
	G.testing = true
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		_a[q[0]] = q[1] if q.size() > 1 else "1"
	MapData.init(); Mats.init(); Props.init()
	var dn := DayNight.new(); add_child(dn); dn.speed = 0.0; G.sky = dn
	dn.hour = float(_a.get("hora", "15"))
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(400, 400); fl.mesh = pm; add_child(fl)
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.30, 0.31, 0.32); fl.material_override = sm
	var cam := Camera3D.new(); add_child(cam); G.cam = cam
	var tipos: PackedStringArray = String(_a.get("tipos", ",".join(Catalog.ids("air")))).split(",")
	for i in 4: await get_tree().process_frame
	for k in tipos:
		var sp: Dictionary = CarMesh.SPECS[k]
		var v := Vehicle.new(); add_child(v)
		var t0 := Time.get_ticks_usec()
		v.setup(k, Vehicle.PAINTS[int(_a.cor)] if _a.has("cor") else Color.TRANSPARENT)
		var t1 := Time.get_ticks_usec()
		var m := CarMesh.get_mesh(k)
		var h := CarMesh.hd_now(k)
		var t2 := Time.get_ticks_usec()
		var tris := 0
		for s in h.get_surface_count(): tris += h.surface_get_array_index_len(s) / 3
		var ab := h.get_aabb()
		print("%s leve %d tris %.1f ms | hd %d tris %.1f ms | x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f" % [k, m.surface_get_array_index_len(0) / 3, (t1 - t0) / 1000.0, tris, (t2 - t1) / 1000.0, ab.position.x, ab.end.x, ab.position.y, ab.end.y, ab.position.z, ab.end.z])
		if not _a.has("leve"): v.vis.mesh = h
		var l: float = maxf(sp.l, float(sp.voo[4]) * 1.7 if sp.has("plane") else sp.l * 0.95)
		var alto: float = sp.roof
		if _a.has("voo"):
			v.position.y = 30.0
			v.vis.set_instance_shader_parameter("whl", Vector4(1.0, 0.0, 1.0, 1.0))
			v.vis.set_instance_shader_parameter("tilt", Vector4(0.35, 0.3, 0.3, 0.0))
		else: v.vis.set_instance_shader_parameter("whl", Vector4(0.0, 0.45, 0.0, 0.0))
		if sp.has("plane") and _a.has("piloto"): v.show_driver(true, RandomNumberGenerator.new())
		for w: String in String(_a.get("vistas", "frente,lado,tras")).split(","):
			var o := v.position + Vector3(0, alto * 0.42, 0)
			cam.fov = 38
			match w:
				"frente": cam.look_at_from_position(o + Vector3(-0.62, 0.22, -1.0).normalized() * l * 1.45, o)
				"lado": cam.look_at_from_position(o + Vector3(-1.0, 0.06, 0.02) * l * 1.5, o)
				"tras": cam.look_at_from_position(o + Vector3(0.75, 0.40, 1.0).normalized() * l * 1.45, o)
				"cima": cam.look_at_from_position(o + Vector3(0.01, 1.0, 0.02) * l * 1.7, o, Vector3.FORWARD)
				"baixo": cam.look_at_from_position(o + Vector3(-0.4, -0.55, -0.6).normalized() * l * 1.5, o)
				"nariz": cam.look_at_from_position(v.position + Vector3(-0.30 * sp.l * 0.6 - 0.8, alto * 0.75, -sp.l * 0.72), v.position + Vector3(0, alto * 0.5, -sp.l * 0.22))
				"cabine":
					cam.fov = 72
					var e: Vector3 = AirMesh.ASSENTO[k] + Vector3(0, AirMesh.OLHO + (0.6 if k == "bis" else 0.0), 0.02)
					if v.driver_vis: v.driver_vis.visible = false
					cam.look_at_from_position(v.position + e, v.position + e + Vector3(0, -0.10, -1.0))
					cam.near = 0.2
			for q in 4: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_a.get("saida", OS.get_user_data_dir()), k, w])
		v.queue_free()
	OS.kill(OS.get_process_id())
