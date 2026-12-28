extends Node3D
## Estúdio de malhas: --car=id,id --cam=ang;ang (graus) --alt=0.25 --dist=1.1 --hora=16 --out=arquivo.png --lo
func _ready() -> void:
	G.testing = true
	MapData.init(); Mats.init(); Props.init()
	var a := {car = "sedan", cam = "215", alt = "0.28", dist = "1.0", hora = "15.5", out = "/tmp/b.png", lo = "", fov = "36", sol = ""}
	for q in OS.get_cmdline_user_args():
		if q.begins_with("--"):
			var kv := q.substr(2).split("=")
			a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var dn := DayNight.new(); add_child(dn); dn.speed = 0.0; G.sky = dn
	dn.hour = a.hora.to_float()
	dn.env.tonemap_exposure = dn.expo
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); fl.mesh = pm; add_child(fl)
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.32, 0.32, 0.33); fl.material_override = gm
	var cam := Camera3D.new(); add_child(cam); G.cam = cam; cam.fov = a.fov.to_float(); cam.near = 0.05
	dn.update_sky()
	dn.env.tonemap_exposure = dn.expo
	var ims: Array[Image] = []
	if a.get("gente", "") != "":
		a.car = ""
		for i in a.gente.split(","):
			var rn := RandomNumberGenerator.new(); rn.seed = i.to_int()
			var m := HumanBody.new(); add_child(m); m.randomize_look(rn); m.scale = Vector3.ONE
			if a.lo == "": m.set_hd(true)
			print("%d tris" % (m.mesh.surface_get_array_index_len(0) / 3))
			for q in 30: m.pose(0.1, a.get("pose", "move"), a.get("vel", "0").to_float())
			for c: String in a.cam.split(";"):
				var an := deg_to_rad(c.to_float())
				var d: float = a.dist.to_float()
				var tg := Vector3(0, a.get("y", "0.95").to_float(), 0)
				cam.look_at_from_position(tg + Vector3(sin(an) * d, d * a.alt.to_float(), cos(an) * d), tg)
				for k in 3: await get_tree().process_frame
				await RenderingServer.frame_post_draw
				ims.append(get_viewport().get_texture().get_image())
			m.queue_free()
	for k: String in a.car.split(",", false):
		var sp: Dictionary = CarMesh.SPECS[k]
		var v := Vehicle.new(); add_child(v); v.setup(k, Vehicle.PAINTS[hash(k) % 11])
		var t0 := Time.get_ticks_msec()
		var m: ArrayMesh = CarMesh.get_mesh(k) if a.lo != "" else CarMesh.hd_now(k)
		print("%s: %d tris, %d ms" % [k, m.surface_get_array_index_len(0) / 3, Time.get_ticks_msec() - t0])
		v.vis.mesh = m
		v.lights = a.hora.to_float() > 18.5; v._push_state(); v.beams.visible = false; v.pool.visible = false
		if v.is_moto or sp.get("open", false): v.show_driver(true, RandomNumberGenerator.new())
		for c: String in a.cam.split(";"):
			var an := deg_to_rad(c.to_float())
			var d: float = (sp.l * 0.9 + sp.w) * a.dist.to_float()
			var tg := Vector3(0, sp.get("roof", 1.4) * (0.42 if not sp.has("moto") else 0.62), 0)
			cam.look_at_from_position(tg + Vector3(sin(an) * d, d * a.alt.to_float(), cos(an) * d), tg)
			for i in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			ims.append(get_viewport().get_texture().get_image())
		v.queue_free()
	var w := ims[0].get_width(); var h := ims[0].get_height()
	var cols := 2 if ims.size() > 1 else 1
	var o := Image.create(w * cols, h * ((ims.size() + cols - 1) / cols), false, ims[0].get_format())
	for i in ims.size(): o.blit_rect(ims[i], Rect2i(0, 0, w, h), Vector2i(i % cols * w, i / cols * h))
	o.save_png(a.out)
	get_tree().quit()
