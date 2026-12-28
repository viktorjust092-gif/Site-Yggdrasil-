class_name Chunk
extends Node3D
## Instância de um chunk na cena. Recebe ChunkData pronto e materializa em etapas (1 por frame).

var data: ChunkData
var stage := 0
var key: Vector2i
var tris := 0
var parked: Array = []
var has_ground := false
var lamps := PackedVector3Array() ## lâmpadas de poste, usadas pelo LightPool
var neons: Array = []             ## [posição, cor] dos letreiros

func setup(d: ChunkData) -> void:
	data = d
	key = Vector2i(d.cx, d.cz)

## retorna true quando terminou
func step() -> bool:
	match stage:
		0: _collision()
		1:
			has_ground = data.ground != null and not data.ground.ix.is_empty()
			_surface(data.ground, Mats.m.ground, false)
		2: _surface(data.road, Mats.m.road, false)
		3:
			_mm("box", data.boxes, 20, 0.0, 0.0, true)
			_mm("cyl", data.cyls, 20, 0.0, 0.0, true)
		4:
			for k: String in data.props:
				var b: PackedFloat32Array = data.props[k]
				match k:
					"palm", "tree":
						_mm(k, b, 16, 0.0, 95.0, true)
						_mm(k + "_lo", b, 16, 95.0, 430.0, false)
					"ftree", "pine":
						_mm("tree" if k == "ftree" else k, b, 16, 0.0, 30.0, true)
						_mm("tree_lo" if k == "ftree" else "pine_lo", b, 16, 30.0, 520.0, false)
					"grass", "hay", "fence": _mm(k, b, 16, 0.0, 80.0, false)
					"lamp": _mm(k, b, 16, 0.0, 230.0, false)
					"signal", "roof": _mm(k, b, 16, 0.0, 420.0 if k == "roof" else 220.0, k == "roof")
					_: _mm(k, b, 16, 0.0, 110.0, false)
		5:
			for k: String in data.glows:
				var b: PackedFloat32Array = data.glows[k]
				match k:
					"beam": _mm("cone_beam", b, 16, 0.0, 190.0, false, Mats.m.beam_mm, true)
					"pool": _mm("quad", b, 16, 0.0, 240.0, false, Mats.m.pool, true)
					"halo": _mm("bquad", b, 16, 0.0, 420.0, false, Mats.m.halo, true)
			_lights(data.glows)
			parked = data.parking
			data = null
			return true
	stage += 1
	return false

func _surface(b: MB, mat: Material, shadow: bool) -> void:
	if b == null or b.ix.is_empty(): return
	var mi := MeshInstance3D.new()
	mi.mesh = b.commit(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tris += b.ix.size() / 3
	add_child(mi)

func _mm(mesh: String, buf: PackedFloat32Array, stride: int, vbeg: float, vend: float, shadow: bool, mat: Material = null, colors := false) -> void:
	if buf.is_empty(): return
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

func _lights(g: Dictionary) -> void:
	var b: PackedFloat32Array = g.get("beam", PackedFloat32Array())
	for i in range(0, b.size(), 16): lamps.append(Vector3(b[i + 3], b[i + 7], b[i + 11]))
	b = g.get("halo", PackedFloat32Array())
	for i in range(0, b.size(), 16):
		if b[i] > 3.0 and b[i] < 24.0: neons.append([Vector3(b[i + 3], b[i + 7], b[i + 11]), Color(b[i + 12], b[i + 13], b[i + 14])])

func _collision() -> void:
	if data.cols.is_empty() and data.faces.is_empty(): return
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	if not data.faces.is_empty():
		var cs := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(data.faces)
		cs.shape = sh
		body.add_child(cs)
	for c: Array in data.cols:
		var cs := CollisionShape3D.new()
		var s: Vector3 = c[1]
		if c[3] == 1:
			var sh := CylinderShape3D.new()
			sh.radius = s.x * 0.5
			sh.height = s.y
			cs.shape = sh
		else:
			var sh := BoxShape3D.new()
			sh.size = s
			cs.shape = sh
		cs.position = c[0]
		if c[2] is Basis: cs.basis = c[2]
		else: cs.rotation.y = c[2]
		body.add_child(cs)
	add_child(body)
