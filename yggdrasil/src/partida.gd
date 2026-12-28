extends Node3D
## Abertura: prepara um efeito grafico por vez, com o nome na tela, e grava em qual etapa esta.
## Se o aparelho derrubar o jogo em uma delas, a proxima abertura pula so aquele efeito.
const ET := [
	["texturas", "texturas"], ["chao", "o chão"], ["solido", "árvores e ruínas"], ["criatura", "criaturas"], ["agua", "a água"],
	["sombra", "as sombras"], ["luzes", "as luzes"], ["reflexo", "os reflexos"], ["ar", "os feixes de luz"], ["particulas", "as partículas"],
	["filme", "as cores"], ["brilho", "o brilho"], ["ceu", "o céu"]]
const NOMES := {"mundo": "o mundo", "reino (terreno)": "o reino (montando o terreno)", "reino (imagem)": "o reino (primeira imagem)"}
var cena: Node3D
var env := Environment.new()
var malhas := []
var lb: Label
var barra: ColorRect
var cl: CanvasLayer
var mats := {}
func _ready() -> void:
	if not (OS.has_feature("mobile") or OS.has_feature("web") or OS.has_environment("PARTIDA")):
		_jogo()
		return
	_tela()
	await _espera(2)
	_monta()
	for i in ET.size():
		var e: Array = ET[i]
		barra.size.x = 420.0 * (i + 1) / (ET.size() + 1)
		lb.text = "Preparando %s…" % e[1]
		if G.ult_queda != "":
			lb.text += "\n\nDa última vez o jogo parou em: %s.\nEsse efeito foi desligado para este aparelho." % _nome(G.ult_queda)
		# a gravacao vem antes do quadro que testa a etapa
		G.etapa(e[0])
		await _espera(1)
		if not G.sem.has(e[0]):
			call("_e_" + e[0])
		await _espera(3)
	G.etapa("mundo")
	lb.text = "Preparando o mundo…"
	barra.size.x = 420
	await _espera(2)
	cena.queue_free()
	await _espera(1)
	_jogo()
	await _espera(2)
	cl.queue_free()
func _nome(k: String) -> String:
	for e in ET:
		if e[0] == k:
			return e[1]
	return NOMES.get(k, k)
func _espera(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _jogo() -> void:
	var j := Node3D.new()
	j.set_script(load("res://src/jogo.gd"))
	j.name = "Jogo"
	add_child(j)
func _tela() -> void:
	cl = CanvasLayer.new()
	cl.layer = 100
	add_child(cl)
	var f := ColorRect.new()
	# quase opaco: a cena atras precisa ser desenhada de verdade
	f.color = Color(.02, .018, .025, .97)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cl.add_child(f)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cl.add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	c.add_child(v)
	var t := Label.new()
	t.text = "Cinzas de Yggdrasil"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", load("res://assets/font/titulo.woff2"))
	t.add_theme_font_size_override("font_size", 44)
	t.add_theme_color_override("font_color", Color(.86, .78, .64))
	v.add_child(t)
	var tr := ColorRect.new()
	tr.color = Color(1, 1, 1, .10)
	tr.custom_minimum_size = Vector2(420, 4)
	tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(tr)
	barra = ColorRect.new()
	barra.color = Color(.85, .60, .25)
	barra.size = Vector2(0, 4)
	tr.add_child(barra)
	lb = Label.new()
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.add_theme_font_override("font", load("res://assets/font/texto.woff2"))
	lb.add_theme_font_size_override("font_size", 20)
	lb.add_theme_color_override("font_color", Color(.80, .74, .68))
	v.add_child(lb)
func _monta() -> void:
	cena = Node3D.new()
	add_child(cena)
	var cam := Camera3D.new()
	cam.fov = 40
	cena.add_child(cam)
	cam.look_at_from_position(Vector3(0, 5, 7), Vector3.ZERO)
	cam.current = true
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	cam.environment = env
	var R := RenderingServer
	R.global_shader_parameter_set("g_sol", Vector3(.5, .7, .3).normalized())
	R.global_shader_parameter_set("g_luz", Vector4(1.6, 1.3, 1, 0))
	R.global_shader_parameter_set("g_amb", Vector3(.15, .15, .2))
func _mat(s: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = G.sh(s)
	mats[s] = m
	return m
func _poe(m: Mesh, mt: Material, p := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = mt
	i.position = p
	cena.add_child(i)
	return i
func _mm(m: Mesh, mt: Material, p: Vector3) -> void:
	var i := MultiMeshInstance3D.new()
	i.multimesh = Mundo._mm(m)
	i.multimesh.instance_count = 2
	for k in 2:
		i.multimesh.set_instance_transform(k, Transform3D(Basis.IDENTITY, p + Vector3(k, 0, 0)))
		i.multimesh.set_instance_color(k, Color.WHITE)
		i.multimesh.set_instance_custom_data(k, Color(.5, .5, .5, .5))
	i.material_override = mt
	cena.add_child(i)
	malhas.append(i)
# ---------------------------------------------------------------- etapas
func _e_texturas() -> void:
	RenderingServer.global_shader_parameter_set("g_t", 1.0)
	var q := PlaneMesh.new()
	q.size = Vector2(1, 1)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/tex/ruido.png")
	_poe(q, m, Vector3(-3, .1, 0))
func _e_chao() -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-5, 0, -5), Vector3(5, 0, -5), Vector3(-5, 0, 5), Vector3(5, 0, 5)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	a[Mesh.ARRAY_COLOR] = PackedColorArray([Color(.2, .1, .1, 0), Color(.2, .1, .1, 0), Color(.2, .1, .1, 0), Color(.2, .1, .1, 0)])
	var c := PackedFloat32Array()
	for i in 4:
		c.append_array([.3, .2, .1, .1])
	a[Mesh.ARRAY_CUSTOM0] = c
	var u := Vector2(4 * 32, 1 + 5 * 32)
	var w := Vector2(2 + 6 * 32, 3 + 7 * 32)
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([u, u, u, u])
	a[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([w, w, w, w])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 1, 3, 2])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	# camada 2: a camera do reflexo nao ve quem usa a textura do reflexo
	_poe(m, _mat("chao")).layers = 2
func _e_solido() -> void:
	var b := Malha.new()
	Cenario.faz(b, "pedra", 0)
	var mt := _mat("solido")
	_mm(b.fim(mt), mt, Vector3(-2, 0, 0))
	_mm(b.fim(mt), _mat("miudo"), Vector3(-2, 0, 2))
func _e_criatura() -> void:
	var b := Malha.new()
	b.m(Color(.5, .4, .3)).caixa(Vector3(0, 1, 0), Vector3(.5, 1.6, .4))
	var u := _mat("criatura")
	u.set_shader_parameter("unico", true)
	var m := b.fim(u)
	_poe(m, u, Vector3(1, 0, 0))
	_mm(m, _mat("criatura"), Vector3(2, 0, -1))
	_poe(m, _mat("contorno"), Vector3(0, 0, -1))
func _e_agua() -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(3, 3)
	_poe(q, _mat("agua"), Vector3(2, .1, 2)).layers = 2
func _vista(px: Vector2i, mask: int) -> SubViewport:
	var v := SubViewport.new()
	v.own_world_3d = false
	v.positional_shadow_atlas_size = 0
	v.size = px
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	cena.add_child(v)
	var c := Camera3D.new()
	c.cull_mask = mask
	v.add_child(c)
	c.look_at_from_position(Vector3(0, 5, 7), Vector3.ZERO)
	c.environment = env.duplicate()
	c.current = true
	return v
func _e_sombra() -> void:
	var v := _vista(Vector2i(512, 512), 8)
	for i in malhas.duplicate():
		for s in ["sombra", "sombra_bicho"]:
			var m := ShaderMaterial.new()
			m.shader = G.sh(s)
			cena.add_child(Mundo.copia_sombra(i, m))
	RenderingServer.global_shader_parameter_set("g_sombra", v.get_texture())
	RenderingServer.global_shader_parameter_set("g_luz", Vector4(1.6, 1.3, 1, 512))
func _e_luzes() -> void:
	for i in 5:
		RenderingServer.global_shader_parameter_set("g_l%d" % i, Vector4(i - 2, 1, 1, 5))
		RenderingServer.global_shader_parameter_set("g_c%d" % i, Vector3(1, .7, .4))
func _e_reflexo() -> void:
	var vp := _vista(Vector2i(400, 225), 1)
	for s in ["chao", "agua"]:
		if mats.has(s) and not G.sem.has(s):
			mats[s].set_shader_parameter("reflexo", vp.get_texture())
func _e_ar() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var m := _mat("ar")
	m.set_shader_parameter("passos", 6)
	_poe(q, m).extra_cull_margin = 16000
func _e_particulas() -> void:
	for s in ["halo", "clima", "part", "marca", "corte"]:
		_mm(QuadMesh.new(), _mat(s), Vector3(0, 1, 0))
func _e_filme() -> void:
	var v := _vista(Vector2i(640, 360), 3)
	var c := CanvasLayer.new()
	c.layer = 0
	cena.add_child(c)
	var r := ColorRect.new()
	r.material = _mat("filme")
	r.material.set_shader_parameter("tela", v.get_texture())
	r.material.set_shader_parameter("ar", v.get_texture())
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(r)
func _e_brilho() -> void:
	env.glow_enabled = true
func _e_ceu() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(40, 20)
	var m := _mat("ceu")
	m.set_shader_parameter("ruido", load("res://assets/tex/ruido.png"))
	_poe(q, m, Vector3(0, 0, -12)).layers = 2
