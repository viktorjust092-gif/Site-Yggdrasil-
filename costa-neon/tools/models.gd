extends Node3D
## vitrine de modelos: carros e pessoas em várias poses
func _ready() -> void:
	G.testing = true
	MapData.init(); Mats.init(); Props.init()
	var dn := DayNight.new(); add_child(dn); dn.speed = 0.0; G.sky = dn
	dn.hour = 17.5
	for a in OS.get_cmdline_user_args(): if a.begins_with("--hora="): dn.hour = a.substr(7).to_float()
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 160); fl.mesh = pm; add_child(fl)
	var cam := Camera3D.new(); add_child(cam); G.cam = cam; cam.fov = 40
	var i := 0
	var cx := 0.0
	var row := 0
	var tot := 0
	for f: String in Catalog.ORDER + ["police"] as Array[String]:
		for k: String in Catalog.ids(f):
			var sp: Dictionary = CarMesh.SPECS[k]
			var v := Vehicle.new(); add_child(v); v.setup(k, Vehicle.PAINTS[i % 11])
			if cx > 52.0: cx = 0.0; row += 1
			v.position = Vector3(cx - 26.0, 0.35 if v.is_boat else 0.0, row * 8.5 - 26.0); v.rotation.y = -2.45
			cx += 4.2 + sp.l * 0.35 if f != "moto" else 2.4
			v.lights = true; v._push_state(); v.beams.visible = false; v.pool.visible = false
			if f in ["moto", "sport"]: v.show_driver(true, RandomNumberGenerator.new())
			tot += CarMesh.get_mesh(k).surface_get_array_index_len(0) / 3
			i += 1
	print("veiculos ", i, " tris medios ", tot / i)
	for q: Array in [[Vector3(-8, 8, 36), Vector3(-6, 0.5, 20), "all"], [Vector3(12, 8, 46), Vector3(10, 0.5, 30), "near"], [Vector3(-10, 5, 57), Vector3(-12, 0.6, 44), "near2"]]:
		cam.fov = 55
		cam.look_at_from_position(q[0], q[1])
		for k in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/646852828033/scratchpad/s/%s.png" % q[2])
	get_tree().quit()
