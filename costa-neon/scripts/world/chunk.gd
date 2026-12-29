class_name Chunk
extends Node3D
## Instância de um chunk na cena. Recebe ChunkData pronto e materializa em etapas (uma por quadro).
## A colisão vai direto ao servidor de física, sem um nó por forma: uma quadra de casas tem centenas delas.

var data: ChunkData
var stage := 0
var key: Vector2i
var tris := 0
var parked: Array = []
var has_ground := false
var lamps := PackedVector3Array()    ## lâmpadas de poste, usadas pelo LightPool
var neons: Array = []                ## [posição, cor] dos letreiros
var verde := {}                      ## chão plantável, lido por Relva
var kits: Array[Dictionary] = []     ## peças de perto por quadrante, desenhadas por Field
var body: RID
var shapes: Array[RID] = []
var _jobs: Array[Callable] = []

func setup(d: ChunkData) -> void:
	data = d
	key = Vector2i(d.cx, d.cz)

## peças que só fazem sentido até certa distância; as demais duram enquanto o chunk existir
const RANGE := {"grass": 64.0, "seco": 100.0, "hay": 90.0, "fence": 100.0, "lamp": 230.0, "poste": 190.0, "signal": 220.0, "rock": 150.0, "corn": 120.0, "cane": 120.0, "crane": 0.0, "roof": 0.0, "roof4": 0.0, "roof1": 150.0}
const SHADOW := ["roof", "roof4", "poste"]

## retorna true quando terminou
func step() -> bool:
	if stage == 0:
		_collision()
		_plan()
		stage = 1
		return false
	if not _jobs.is_empty():
		(_jobs.pop_front() as Callable).call()
		return false
	_lights(data.glows)
	parked = data.parking
	kits = data.kits
	verde = data.verde
	data = null
	stage = 2
	return true

## uma etapa por malha: do que mais aparece para os enfeites
func _plan() -> void:
	has_ground = data.ground != null and not data.ground.ix.is_empty()
	if has_ground: _jobs.append(_surface.bind(data.ground, Mats.m.ground))
	if data.road != null and not data.road.ix.is_empty(): _jobs.append(_surface.bind(data.road, Mats.m.road))
	_q("box", data.boxes, 20, 0.0, 0.0, true)
	_q("cyl", data.cyls, 20, 0.0, 0.0, true)
	var longe := {}
	for k: String in data.props:
		var b: PackedFloat32Array = data.props[k]
		match k:
			"palm", "tree", "pine", "arau", "bush":
				_jobs.append(_planta.bind(k, b, Flora.PERTO[k + "_hd"], -1.0))
				longe[k] = b
			"grass", "corn", "cane", "seco": _jobs.append(_planta.bind(k, b, 0.0, RANGE[k]))
			_: _q(k, b, 16, 0.0, RANGE.get(k, 110.0), k in SHADOW)
	if not longe.is_empty(): _jobs.append(_cartoes.bind(longe))
	_q("box", data.bits, 20, 0.0, 110.0, true)
	for k: String in data.glows:
		var b: PackedFloat32Array = data.glows[k]
		match k:
			"beam": _q("cone_beam", b, 16, 0.0, 190.0, false, Mats.m.beam_mm, true)
			"pool": _q("quad", b, 16, 0.0, 240.0, false, Mats.m.pool, true)
			"halo": _q("bquad", b, 16, 0.0, 420.0, false, Mats.m.halo, true)

func _q(mesh: String, buf: PackedFloat32Array, stride: int, vbeg: float, vend: float, shadow: bool, mat: Material = null, colors := false) -> void:
	if not buf.is_empty(): _jobs.append(_mm.bind(mesh, buf, stride, vbeg, vend, shadow, mat, colors))

func _surface(b: MB, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = b.commit(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tris += b.ix.size() / 3
	add_child(mi)

func _mm(mesh: String, buf: PackedFloat32Array, stride: int, vbeg: float, vend: float, shadow: bool, mat: Material, colors: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors or stride == 20
	mm.use_custom_data = not colors
	mm.mesh = Props.mesh[mesh]
	mm.instance_count = buf.size() / stride
	mm.buffer = buf
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if mat: mi.material_override = mat
	if vbeg > 0.0: mi.visibility_range_begin = vbeg + 60.0
	if vend > 0.0: mi.visibility_range_end = vend + 60.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mi)
	return mi

## vegetação: a distância é decidida planta a planta no shader
func _planta(k: String, b: PackedFloat32Array, de: float, ate: float) -> void:
	var mi := _mm(k, b, 16, 0.0, (Flora.MEDIO if ate < 0.0 else ate) + 25.0, ate < 0.0, null, false)
	mi.set_instance_shader_parameter("faixa", Vector2(de, ate))

## todas as árvores do chunk como cartões, em um desenho só, para além da malha média
func _cartoes(por: Dictionary) -> void:
	var out := PackedFloat32Array()
	for k: String in por: out.append_array(Horizonte.cartoes(por[k], Flora.LONGE.find(k)))
	_mm("ponto", out, 16, 0.0, 0.0, false, Mats.m.arvore_perto, false).extra_cull_margin = 14.0

func _lights(g: Dictionary) -> void:
	var b: PackedFloat32Array = g.get("beam", PackedFloat32Array())
	for i in range(0, b.size(), 16): lamps.append(Vector3(b[i + 3], b[i + 7], b[i + 11]))
	b = g.get("halo", PackedFloat32Array())
	for i in range(0, b.size(), 16):
		if b[i] > 3.0 and b[i] < 24.0: neons.append([Vector3(b[i + 3], b[i + 7], b[i + 11]), Color(b[i + 12], b[i + 13], b[i + 14])])

func _collision() -> void:
	if data.cols.is_empty() and data.faces.is_empty(): return
	var ps := PhysicsServer3D
	body = ps.body_create()
	ps.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	ps.body_set_collision_layer(body, 1)
	ps.body_set_collision_mask(body, 0)
	ps.body_attach_object_instance_id(body, get_instance_id())
	if not data.faces.is_empty():
		var sh := ps.concave_polygon_shape_create()
		ps.shape_set_data(sh, {faces = data.faces, backface_collision = true})
		shapes.append(sh)
		ps.body_add_shape(body, sh)
	for c: Array in data.cols:
		var s: Vector3 = c[1]
		var sh: RID
		if c[3] == 1:
			sh = ps.cylinder_shape_create()
			ps.shape_set_data(sh, {radius = s.x * 0.5, height = s.y})
		else:
			sh = ps.box_shape_create()
			ps.shape_set_data(sh, s * 0.5)
		shapes.append(sh)
		ps.body_add_shape(body, sh, Transform3D(c[2] if c[2] is Basis else Basis(Vector3.UP, c[2]), c[0]))
	# só entra no espaço completo: a forma composta é montada uma única vez
	ps.body_set_space(body, get_world_3d().space)

func _exit_tree() -> void:
	if body.is_valid(): PhysicsServer3D.free_rid(body)
	for s in shapes: PhysicsServer3D.free_rid(s)
	body = RID()
	shapes.clear()
