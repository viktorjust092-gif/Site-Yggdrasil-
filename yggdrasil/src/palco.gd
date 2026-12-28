class_name Palco extends Node3D
## Camera isometrica e imagem. A cena e desenhada em texturas proprias:
##   vs = sombra vista pelo sol, rv = reflexo do chao, va = feixes de luz (baixa resolucao), vj = cena.
## O filme.gdshader junta tudo e amplia para a tela. Nenhuma luz do motor e usada: ver comum.gdshaderinc.
const DIR := Vector3(.5, .92, .5)
const PER := [
	{alt = 560, som = 512, refl = 0, ar = 4, passos = 6, grama = .35, neve = 120, luz = 3, msaa = 0},
	{alt = 800, som = 1024, refl = 400, ar = 3, passos = 9, grama = .7, neve = 260, luz = 5, msaa = 0},
	{alt = 1440, som = 1536, refl = 640, ar = 2, passos = 14, grama = 1.0, neve = 420, luz = 5, msaa = 1},
	{alt = 2160, som = 2048, refl = 960, ar = 2, passos = 18, grama = 1.4, neve = 420, luz = 5, msaa = 2}]
var cam := Camera3D.new()
var env := Environment.new()
var vj := SubViewport.new()
var rv := SubViewport.new()
var rc := Camera3D.new()
var va := SubViewport.new()
var ca := Camera3D.new()
var vs := SubViewport.new()
var cs := Camera3D.new()
var ar := MeshInstance3D.new()
var mar := ShaderMaterial.new()
var filme := ColorRect.new()
var mf := ShaderMaterial.new()
var clima := MultiMeshInstance3D.new()
var mcl := ShaderMaterial.new()
var ceu: MeshInstance3D
var mundo: Mundo
var foco := Vector3.ZERO
var lampada := Vector4.ZERO # luz do heroi: posicao e energia
var dist := 18.5
var dist_a := 18.5
var tremor := 0.0
var qual := 2
var dyn := 1.0 # resolucao dinamica
var dyn_t := 0.0
var bio := -1
var cor := {}
var alvo := {}
var hora := .1
var cine := 0.0
var cine_a := 0.0
var preto := 1.0
var preto_a := 0.0
var dor := 0.0
var clar := 0.0
var chuva := 0.0
var t := 0.0
var titulo := false:
	set(v):
		titulo = v
		if v and ceu == null and not G.sem.has("ceu"):
			ceu = MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(900, 420)
			var m := ShaderMaterial.new()
			m.shader = G.sh("ceu")
			m.set_shader_parameter("ruido", load("res://assets/tex/ruido.png"))
			ceu.mesh = q
			ceu.material_override = m
			ceu.position = Vector3(0, 0, -240)
			ceu.layers = 2
			ceu.extra_cull_margin = 16000
			cam.add_child(ceu)
		if ceu:
			ceu.visible = v
func _init(m: Mundo) -> void:
	mundo = m
func _vp(v: SubViewport, c: Camera3D, mask: int) -> void:
	v.own_world_3d = false
	v.positional_shadow_atlas_size = 0
	v.gui_disable_input = true
	v.handle_input_locally = false
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	c.cull_mask = mask
	v.add_child(c)
	add_child(v)
	c.current = true
func _ready() -> void:
	# roda depois do jogo, que ainda pode mover a camera neste quadro
	process_priority = 50
	get_viewport().disable_3d = true
	_vp(vs, cs, 8)
	_vp(rv, rc, 1)
	_vp(va, ca, 4)
	_vp(vj, cam, 1 | 2)
	cam.fov = 34
	cam.near = .3
	cam.far = 260
	ca.near = .3
	ca.far = 260
	rc.near = .3
	rc.far = 90
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15
	env.tonemap_white = 5.0
	ca.environment = env.duplicate()
	va.transparent_bg = true
	var er: Environment = env.duplicate()
	er.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	er.tonemap_exposure = 1.0
	rc.environment = er
	var es: Environment = er.duplicate()
	es.background_color = Color.WHITE
	cs.environment = es
	cs.projection = Camera3D.PROJECTION_ORTHOGONAL
	env.glow_intensity = .75
	env.glow_strength = 1.1
	env.glow_bloom = .04
	env.glow_hdr_threshold = .85
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:
		env.set_glow_level(i, [.0,.5,.9,1.0,.8,.6,.3][i])
	cam.environment = env
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	mar.shader = G.sh("ar")
	ar.mesh = q
	ar.material_override = mar
	ar.layers = 4
	ar.extra_cull_margin = 16000
	ar.visible = not G.sem.has("ar")
	add_child(ar)
	var cl := CanvasLayer.new()
	cl.layer = 0
	add_child(cl)
	mf.shader = G.sh("filme")
	mf.set_shader_parameter("tela", vj.get_texture())
	mf.set_shader_parameter("ar", va.get_texture())
	filme.material = mf
	filme.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	filme.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(filme)
	mcl.shader = G.sh("clima")
	clima.multimesh = MultiMesh.new()
	clima.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	clima.multimesh.mesh = QuadMesh.new()
	clima.material_override = mcl
	clima.custom_aabb = AABB(Vector3(-1e5,-10,-1e5), Vector3(2e5,60,2e5))
	clima.layers = 2
	clima.visible = not G.sem.has("particulas")
	add_child(clima)
	clima.multimesh.instance_count = 420
	var r := Modelos.R(3)
	for i in 420:
		clima.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(r.randf() * 44, r.randf() * 12, r.randf() * 44)))
	mundo.mt_chao.set_shader_parameter("reflexo", rv.get_texture())
	mundo.mt_agua.set_shader_parameter("reflexo", rv.get_texture())
	if not G.sem.has("sombra"):
		RenderingServer.global_shader_parameter_set("g_sombra", vs.get_texture())
	qualidade(qual)
func qualidade(q: int) -> void:
	qual = q
	dyn = 1.0
	var P: Dictionary = PER[q]
	var rf: bool = P.refl > 0 and not G.sem.has("reflexo")
	rv.render_target_update_mode = SubViewport.UPDATE_ALWAYS if rf else SubViewport.UPDATE_DISABLED
	for m in [mundo.mt_chao, mundo.mt_agua]:
		m.set_shader_parameter("refl", 1.0 if rf else 0.0)
	var a := not G.sem.has("ar")
	va.render_target_update_mode = SubViewport.UPDATE_ALWAYS if a else SubViewport.UPDATE_DISABLED
	mf.set_shader_parameter("com_ar", 1.0 if a else 0.0)
	mar.set_shader_parameter("passos", P.passos)
	mf.set_shader_parameter("rico", q > 1)
	env.glow_enabled = q > 0 and not G.sem.has("brilho")
	var s := not G.sem.has("sombra")
	vs.render_target_update_mode = SubViewport.UPDATE_ALWAYS if s else SubViewport.UPDATE_DISABLED
	vs.size = Vector2i(P.som, P.som)
	vj.msaa_3d = Viewport.MSAA_DISABLED if OS.has_feature("mobile") else [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][P.msaa]
	clima.multimesh.visible_instance_count = P.neve
	mundo.q_grama = P.grama
	_tamanho()
## tamanho das texturas: altura alvo do perfil, nunca acima da tela
func _tamanho() -> void:
	var n := Vector2(get_window().size)
	if n.x < 8 or n.y < 8:
		return
	var P: Dictionary = PER[qual]
	var h := minf(minf(n.x, n.y), P.alt) * dyn
	var k := h / minf(n.x, n.y)
	var z := Vector2i(int(n.x * k * .5) * 2, int(n.y * k * .5) * 2)
	if vj.size == z:
		return
	vj.size = z
	va.size = Vector2i(maxi(64, z.x / int(P.ar)), maxi(36, z.y / int(P.ar)))
	if P.refl > 0:
		rv.size = Vector2i(P.refl, int(P.refl * n.y / n.x))
	mf.set_shader_parameter("px", Vector2.ONE / Vector2(z))
## chamado pelo jogo: baixa a resolucao aos poucos se o aparelho nao acompanha e devolve quando sobra folga. false = ja esta no minimo
func ritmo(dt: float) -> bool:
	# a meta nunca passa do que a tela mostra, senao a resolucao cairia sem motivo
	var a := float(Engine.max_fps if Engine.max_fps > 0 else 60)
	var hz := DisplayServer.screen_get_refresh_rate()
	a = minf(a, hz if hz > 20 else 60.0)
	var f := Engine.get_frames_per_second()
	if f < a * .82:
		dyn_t = maxf(0, dyn_t) + dt
	elif f > a * .97:
		dyn_t = minf(0, dyn_t) - dt
	else:
		dyn_t = move_toward(dyn_t, 0, dt)
	if dyn_t > 2.5:
		dyn_t = 0
		if dyn <= .66:
			return false
		dyn = maxf(.65, dyn - .12)
	elif dyn_t < -20.0 and dyn < 1.0:
		dyn_t = 0
		dyn = minf(1, dyn + .06)
	return true
func na_tela(p: Vector3) -> Vector2:
	return cam.unproject_position(p) * get_viewport().get_visible_rect().size / Vector2(vj.size)
## raio do mouse: [origem, direcao]
func raio(p: Vector2) -> Array:
	var q := p * Vector2(vj.size) / get_viewport().get_visible_rect().size
	return [cam.project_ray_origin(q), cam.project_ray_normal(q)]
func bioma(b: int, ja := false) -> void:
	if b == bio and not ja:
		return
	bio = b
	var B: Dictionary = MD.B[b]
	alvo = {nev = B.nev, sol = B.sol, amb = B.amb, som = B.som, luz = B.luz, agua = B.agua, sat = B.sat, umi = B.umi, lava = 1.0 if B.has("lava") else 0.0}
	if ja or cor.is_empty():
		cor = alvo.duplicate()
	mcl.set_shader_parameter("tipo", B.part)
	mcl.set_shader_parameter("cor", B.pc)
static func _v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)
func _process(dt: float) -> void:
	t += dt
	dt = minf(dt, .1)
	if cor.is_empty():
		return
	_tamanho()
	var k := 1.0 - exp(-dt * .8)
	for c in cor:
		cor[c] = lerp(cor[c], alvo[c], k)
	hora = fmod(hora + dt / 900.0, 1.0)
	var noite := smoothstep(.45, .62, hora) * (1.0 - smoothstep(.86, 1.0, hora))
	if titulo:
		noite = 0.0
	var sc: Color = (cor.sol as Color).lerp(Color(.42, .56, 1.0), noite * .78)
	var am: Color = (cor.amb as Color).lerp(Color(.20, .28, .55), noite * .55)
	var az := -.15 + sin(hora * TAU) * .35
	var d := Vector3(-cos(az), lerpf(.95, 1.25, noite), sin(az) + .12).normalized()
	if titulo:
		d = Vector3(-.905, .42, -.425).normalized()
	var RS := RenderingServer
	var lz := _v3(sc) * lerpf(2.2, 1.4, noite)
	RS.global_shader_parameter_set("g_luz", Vector4(lz.x, lz.y, lz.z, 0.0 if G.sem.has("sombra") else float(vs.size.x)))
	RS.global_shader_parameter_set("g_amb", _v3(am) * lerpf(.95, .8, noite))
	RS.global_shader_parameter_set("g_fog", Vector4(.55, .20, .07, .030) if titulo else Vector4.ZERO)
	sc = sc.lerp(Color(1,.97,.92), .30)
	var nv: Color = (cor.nev as Color).lerp(Color(.05, .07, .16), noite * .5)
	env.background_color = nv
	rc.environment.background_color = nv.lerp(sc, .28) * 1.2
	RS.global_shader_parameter_set("g_sol", d)
	RS.global_shader_parameter_set("g_solcor", _v3(sc) * lerpf(1.0, .62, noite))
	RS.global_shader_parameter_set("g_umi", clampf(cor.umi + chuva * .4, 0, 1))
	RS.global_shader_parameter_set("g_t", t)
	RS.global_shader_parameter_set("g_jog", foco)
	mar.set_shader_parameter("nevoa", nv)
	mar.set_shader_parameter("feixe", lerpf(1.0, .7, noite))
	mar.set_shader_parameter("titulo", 1.0 if titulo else 0.0)
	mar.set_shader_parameter("raio", 26.0 * dist / 23.0)
	for m in [mundo.mt_chao, mundo.mt_agua]:
		m.set_shader_parameter("ceu", env.background_color)
	mundo.mt_chao.set_shader_parameter("brasa", cor.lava)
	mundo.mt_agua.set_shader_parameter("lava", cor.lava)
	mundo.mt_agua.set_shader_parameter("cor", _v3(cor.agua))
	tremor = maxf(0.0, tremor - dt * 1.8)
	dor = maxf(0.0, dor - dt * 1.4)
	clar = maxf(0.0, clar - dt * 2.2)
	cine = move_toward(cine, cine_a, dt * 1.5)
	preto = move_toward(preto, preto_a, dt * 1.2)
	for x in [["sombra", _v3(cor.som)], ["luz", _v3(cor.luz)], ["sat", cor.sat], ["dor", dor], ["barra", cine], ["preto", preto], ["clar", clar]]:
		mf.set_shader_parameter(x[0], x[1])
	if not titulo:
		dist = lerpf(dist, dist_a * (.72 if cine_a > 0 else 1.0), 1.0 - exp(-dt * 3.0))
		var tr := Vector3(sin(t * 71), sin(t * 83 + 1), sin(t * 67 + 2)) * tremor * tremor * .55
		var a := foco + Vector3(0, .9, 0) + tr
		cam.look_at_from_position(a + DIR.normalized() * dist, a)
	ca.global_transform = cam.global_transform
	ca.fov = cam.fov
	_reflexo()
	_sombra(d)
	_luzes()
func _reflexo() -> void:
	if rv.render_target_update_mode == SubViewport.UPDATE_DISABLED:
		return
	var h := -.05
	var o := cam.global_position
	var f := -cam.global_basis.z
	rc.fov = cam.fov
	var o2 := Vector3(o.x, 2 * h - o.y, o.z)
	rc.look_at_from_position(o2, o2 + Vector3(f.x, -f.y, f.z), Vector3.UP)
## camera do sol: acompanha o foco em passos de um texel, para a sombra nao tremer
func _sombra(d: Vector3) -> void:
	var S := 74.0 if titulo else 2.3 * dist
	var R := 160.0 if titulo else 64.0
	var b := Basis.looking_at(-d, Vector3.UP)
	var px := S / vs.size.x
	var c := foco
	if titulo:
		c -= cam.global_basis.z * 22.0
	var cx := snappedf(b.x.dot(c), px)
	var cy := snappedf(b.y.dot(c), px)
	var cz := b.z.dot(c)
	cs.size = S
	cs.near = .1
	cs.far = R + 1.0
	cs.global_transform = Transform3D(b, b.x * cx + b.y * cy + b.z * (cz + R * .5))
	var x := b.x / S
	var y := -b.y / S
	var z := -b.z / R
	RenderingServer.global_shader_parameter_set("g_sx", Vector4(x.x, x.y, x.z, .5 + (b.x.dot(foco) - cx) / S))
	RenderingServer.global_shader_parameter_set("g_sy", Vector4(y.x, y.y, y.z, .5 - (b.y.dot(foco) - cy) / S))
	RenderingServer.global_shader_parameter_set("g_sz", Vector4(z.x, z.y, z.z, .5 - (b.z.dot(foco) - cz) / R))
func _luzes() -> void:
	var l: Array = []
	for x in mundo.luzes:
		var d: float = (x[0] as Vector3).distance_squared_to(foco)
		if d < 520.0:
			l.append([d * .5, x[0], x[1], 2.6 * x[2], 5.0 + 2.6 * x[2]])
	if FX.i:
		for x in FX.i.luzes:
			l.append([(x[0] as Vector3).distance_squared_to(foco) * .1 - 40.0, x[0], x[1], x[2] * x[4] / x[3], x[5]])
	if lampada.w > 0:
		l.append([-999.0, Vector3(lampada.x, lampada.y, lampada.z), Color(1, .86, .68), lampada.w, 7.5])
	l.sort_custom(func(a, b): return a[0] < b[0])
	var n: int = 0 if G.sem.has("luzes") else PER[qual].luz
	for i in 5:
		if i < mini(n, l.size()):
			var q: Array = l[i]
			RenderingServer.global_shader_parameter_set("g_l%d" % i, Vector4(q[1].x, q[1].y, q[1].z, q[4]))
			RenderingServer.global_shader_parameter_set("g_c%d" % i, _v3((q[2] as Color)) * q[3] * (.92 + .08 * sin(t * 13.0 + i * 2.0)))
		else:
			RenderingServer.global_shader_parameter_set("g_l%d" % i, Vector4(0, -999, 0, 1))
			RenderingServer.global_shader_parameter_set("g_c%d" % i, Vector3.ZERO)
