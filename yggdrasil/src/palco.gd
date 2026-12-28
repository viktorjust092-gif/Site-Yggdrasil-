class_name Palco extends Node3D
## Camera isometrica, luz, reflexo planar, ar volumetrico, clima e cor de cinema.
var cam := Camera3D.new(); var sol := DirectionalLight3D.new(); var env := Environment.new(); var vp := SubViewport.new(); var rc := Camera3D.new()
var ar := MeshInstance3D.new(); var mar := ShaderMaterial.new(); var filme := ColorRect.new(); var mf := ShaderMaterial.new(); var clima := MultiMeshInstance3D.new(); var mcl := ShaderMaterial.new(); var enc := DirectionalLight3D.new(); var pool: Array[OmniLight3D] = []
var mundo: Mundo; var foco := Vector3.ZERO; var dist := 18.5; var dist_a := 18.5; var tremor := 0.0; var qual := 2; var bio := -1; var cor := {}; var alvo := {}; var hora := .1; var cine := 0.0; var cine_a := 0.0; var preto := 1.0; var preto_a := 0.0; var dor := 0.0; var clar := 0.0; var chuva := 0.0; var t := 0.0; var ceu: Sky
var titulo := false:
	set(v):
		titulo = v
		if v and not ceu and not G.sem.has("ceu"):
			ceu = Sky.new()
			var mm := ShaderMaterial.new()
			mm.shader = G.sh("ceu")
			mm.set_shader_parameter("ruido", load("res://assets/tex/ruido.png"))
			ceu.sky_material = mm
			ceu.radiance_size = Sky.RADIANCE_SIZE_32
			ceu.process_mode = Sky.PROCESS_MODE_QUALITY
			env.sky = ceu
		if G.sem.has("ceu"): env.sky = null
		env.background_mode = Environment.BG_SKY if v and not G.sem.has("ceu") else Environment.BG_COLOR
		env.fog_enabled = v
		env.fog_light_color = Color(.55, .20, .07)
		env.fog_density = .030
		env.fog_sky_affect = 0.0
		env.fog_sun_scatter = 0.0
const DIR := Vector3(.5, .92, .5)
func _init(m: Mundo) -> void: mundo = m
func _ready() -> void:
	cam.fov = 34; cam.near = .3; cam.far = 260; cam.cull_mask = 1 | 2 | 4; add_child(cam); cam.current = true
	env.background_mode = Environment.BG_COLOR; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.15; env.tonemap_white = 5.0
	env.glow_enabled = true; env.glow_intensity = .75; env.glow_strength = 1.1; env.glow_bloom = .04; env.glow_hdr_threshold = .85; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE; for i in 7: env.set_glow_level(i, [.0,.5,.9,1.0,.8,.6,.3][i])
	cam.environment = env; sol.shadow_enabled = not G.sem.has("sombra"); sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sol.directional_shadow_max_distance = 62; sol.shadow_bias = .06; sol.shadow_normal_bias = 1.6; sol.shadow_blur = 1.2; sol.light_specular = .8; add_child(sol); enc.light_energy = .55; enc.light_color = Color(.62,.72,1); enc.light_specular = .3; enc.rotation = Vector3(-.65, .1, 0); add_child(enc)
	vp.own_world_3d = false; vp.size = Vector2i(640, 360); vp.positional_shadow_atlas_size = 0; add_child(vp); rc.cull_mask = 1; rc.near = .3; rc.far = 90; var e2: Environment = env.duplicate(); e2.glow_enabled = false; e2.tonemap_mode = Environment.TONE_MAPPER_LINEAR; e2.tonemap_exposure = 1.0; rc.environment = e2; vp.add_child(rc); rc.current = true
	var q := QuadMesh.new(); q.size = Vector2(2, 2); mar.shader = G.sh("ar"); mar.render_priority = -20; ar.mesh = q; ar.material_override = mar; ar.layers = 4; ar.visible = not G.sem.has("ar"); ar.extra_cull_margin = 16000; ar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ar)
	var cl := CanvasLayer.new(); cl.layer = 0; add_child(cl); mf.shader = G.sh("filme"); filme.material = null if G.sem.has("filme") else mf; filme.color = Color.BLACK; filme.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); filme.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(filme)
	mcl.shader = G.sh("clima"); clima.multimesh = MultiMesh.new(); clima.multimesh.transform_format = MultiMesh.TRANSFORM_3D; clima.multimesh.mesh = QuadMesh.new(); clima.material_override = mcl; clima.custom_aabb = AABB(Vector3(-1e5,-10,-1e5), Vector3(2e5,60,2e5)); clima.layers = 2; clima.visible = not G.sem.has("particulas"); clima.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(clima)
	clima.multimesh.instance_count = 420; var r := Modelos.R(3); for i in 420: clima.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(r.randf() * 44, r.randf() * 12, r.randf() * 44)))
	for i in 6: var l := OmniLight3D.new(); l.omni_range = 9; l.light_energy = 0; l.omni_attenuation = 1.2; l.light_specular = 1.2; add_child(l); pool.append(l)
	mundo.mt_chao.set_shader_parameter("reflexo", vp.get_texture()); mundo.mt_agua.set_shader_parameter("reflexo", vp.get_texture()); qualidade(qual)
func qualidade(q: int) -> void:
	qual = q; var rf := q > 0 and not G.sem.has("reflexo"); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if rf else SubViewport.UPDATE_DISABLED; mundo.mt_chao.set_shader_parameter("refl", 1.0 if rf else 0.0); mundo.mt_agua.set_shader_parameter("refl", 1.0 if rf else 0.0)
	mar.set_shader_parameter("passos", [6, 10, 18][q]); env.glow_enabled = q > 0 and not G.sem.has("brilho"); mf.set_shader_parameter("rico", q > 1); clima.multimesh.visible_instance_count = [120, 260, 420][q]; get_viewport().scaling_3d_scale = 1.0 if G.sem.has("brilho") else [.7, .85, 1.0][q]; get_viewport().msaa_3d = Viewport.MSAA_2X if q > 1 else Viewport.MSAA_DISABLED; mundo.q_grama = [.35, .7, 1.0][q]; sol.shadow_blur = [.6, 1.0, 1.4][q]
func bioma(b: int, ja := false) -> void:
	if b == bio and not ja: return
	bio = b; var B: Dictionary = MD.B[b]; alvo = {nev = B.nev, sol = B.sol, amb = B.amb, som = B.som, luz = B.luz, agua = B.agua, sat = B.sat, umi = B.umi, lava = 1.0 if B.has("lava") else 0.0}
	if ja or cor.is_empty(): cor = alvo.duplicate()
	mcl.set_shader_parameter("tipo", B.part); mcl.set_shader_parameter("cor", B.pc)
func _process(dt: float) -> void:
	t += dt; dt = minf(dt, .1); if cor.is_empty(): return
	var k := 1.0 - exp(-dt * .8); for c in cor: cor[c] = lerp(cor[c], alvo[c], k)
	hora = fmod(hora + dt / 900.0, 1.0); var noite := smoothstep(.45, .62, hora) * (1.0 - smoothstep(.86, 1.0, hora)); if titulo: noite = 0.0
	var sc: Color = (cor.sol as Color).lerp(Color(.42, .56, 1.0), noite * .78); var am: Color = (cor.amb as Color).lerp(Color(.20, .28, .55), noite * .55); var az := -.15 + sin(hora * TAU) * .35; var d := Vector3(-cos(az), lerpf(.95, 1.25, noite), sin(az) + .12).normalized(); if titulo: d = Vector3(-.905, .42, -.425).normalized()
	sol.look_at_from_position(foco + d * 40.0, foco); sol.light_color = sc; sol.light_energy = lerpf(2.2, 1.4, noite); env.ambient_light_color = am; env.ambient_light_energy = lerpf(.95, .8, noite); rc.environment.ambient_light_color = am; rc.environment.ambient_light_energy = env.ambient_light_energy
	sc = sc.lerp(Color(1,.97,.92), .30); am = am.lerp(Color(.5,.5,.56), .30)
	var nv: Color = (cor.nev as Color).lerp(Color(.05, .07, .16), noite * .5); env.background_color = nv; rc.environment.background_color = nv.lerp(sc, .28) * 1.2
	RenderingServer.global_shader_parameter_set("g_sol", d); RenderingServer.global_shader_parameter_set("g_solcor", Vector3(sc.r, sc.g, sc.b) * lerpf(1.0, .62, noite)); RenderingServer.global_shader_parameter_set("g_umi", clampf(cor.umi + chuva * .4, 0, 1)); RenderingServer.global_shader_parameter_set("g_t", t); RenderingServer.global_shader_parameter_set("g_jog", foco)
	mar.set_shader_parameter("nevoa", nv); mar.set_shader_parameter("feixe", lerpf(1.0, .7, noite)); mar.set_shader_parameter("titulo", 1.0 if titulo else 0.0); mar.set_shader_parameter("raio", 26.0 * dist / 23.0); mundo.mt_chao.set_shader_parameter("ceu", env.background_color); mundo.mt_agua.set_shader_parameter("ceu", env.background_color); mundo.mt_chao.set_shader_parameter("brasa", cor.lava); mundo.mt_agua.set_shader_parameter("lava", cor.lava); mundo.mt_agua.set_shader_parameter("cor", Vector3(cor.agua.r, cor.agua.g, cor.agua.b))
	tremor = maxf(0.0, tremor - dt * 1.8); dor = maxf(0.0, dor - dt * 1.4); clar = maxf(0.0, clar - dt * 2.2); cine = move_toward(cine, cine_a, dt * 1.5); preto = move_toward(preto, preto_a, dt * 1.2)
	for x in [["sombra", Vector3(cor.som.r, cor.som.g, cor.som.b)], ["luz", Vector3(cor.luz.r, cor.luz.g, cor.luz.b)], ["sat", cor.sat], ["dor", dor], ["barra", cine], ["preto", preto], ["clar", clar]]: mf.set_shader_parameter(x[0], x[1])
	if not titulo:
		dist = lerpf(dist, dist_a * (.72 if cine_a > 0 else 1.0), 1.0 - exp(-dt * 3.0)); var tr := Vector3(sin(t * 71), sin(t * 83 + 1), sin(t * 67 + 2)) * tremor * tremor * .55; var a := foco + Vector3(0, .9, 0) + tr; cam.look_at_from_position(a + DIR.normalized() * dist, a)
	if filme.material == null: filme.color.a = preto
	_reflexo(); _luzes()
func _reflexo() -> void:
	if qual == 0 or G.sem.has("reflexo"): return
	if qual == 1: vp.render_target_update_mode = SubViewport.UPDATE_ONCE if Engine.get_process_frames() % 2 == 0 else SubViewport.UPDATE_DISABLED
	var s := get_viewport().get_visible_rect().size; var w := 640 if qual > 1 else 420; var sz := Vector2i(w, int(w * s.y / maxf(1, s.x))); if vp.size != sz: vp.size = sz
	var h := -.05; var o := cam.global_position; var f := -cam.global_basis.z; rc.fov = cam.fov; var o2 := Vector3(o.x, 2 * h - o.y, o.z); rc.look_at_from_position(o2, o2 + Vector3(f.x, -f.y, f.z), Vector3.UP)
func _luzes() -> void:
	var l: Array = []; for x in mundo.luzes: var d: float = (x[0] as Vector3).distance_squared_to(foco); if d < 520.0: l.append([d * .5, x[0], x[1], 2.6 * x[2], 5.0 + 2.6 * x[2]])
	if FX.i: for x in FX.i.luzes: l.append([(x[0] as Vector3).distance_squared_to(foco) * .1 - 40.0, x[0], x[1], x[2] * x[4] / x[3], x[5]])
	l.sort_custom(func(a, b): return a[0] < b[0]); var n: int = 0 if G.sem.has("luzes") else [2, 4, 6][qual]
	for i in 6:
		var o := pool[i]; if i < mini(n, l.size()): o.visible = true; o.position = l[i][1]; o.light_color = l[i][2]; o.light_energy = l[i][3] * (.92 + .08 * sin(t * 13.0 + i * 2.0)); o.omni_range = l[i][4]
		else: o.visible = false
