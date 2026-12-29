extends Node3D
## tira fotos do mundo sem gameplay: --view=x,y,z,yaw,pitch,hora;...
func _ready() -> void:
	MapData.init(); Mats.init(); Props.init()
	var dn := DayNight.new(); add_child(dn)
	var w := World.new(); add_child(w)
	var cam := Camera3D.new(); cam.far = 52000; cam.fov = 70; add_child(cam); G.cam = cam; cam.current = true
	G.testing = true
	var out := "/tmp"
	var views := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--view="): views = a.substr(7)
		if a == "--leve": G.set_ultra(false)
	dn.speed = 0.0
	var i := 0
	for v in views.split(";"):
		var q := v.split_floats(",")
		cam.position = Vector3(q[0], q[1], q[2]); cam.rotation_degrees = Vector3(q[4], q[3], 0)
		dn.hour = q[5]; w.focus = cam.position
		w._process(0.6)
		var t0 := Time.get_ticks_msec()
		RenderingServer.render_loop_enabled = false # sem GPU: não desenha enquanto carrega
		while not w.all_loaded(): await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for k in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/v%d.png" % [out, i])
		print("v%d carga %d ms, draw calls %d, prim %d, vram %.0f MB" % [i, Time.get_ticks_msec() - t0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
		i += 1
	get_tree().quit()
