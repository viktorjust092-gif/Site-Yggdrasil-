class_name Kit extends RefCounted
## Construtor de malhas a partir de primitivas. alpha: 1 fosco, .5 metal, 0 emissivo.
static var _prim := {}
static var _shader: Shader
static var _stat: ShaderMaterial
static var _fx := {}
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var u := PackedVector2Array()
var u2 := PackedVector2Array()
var ix := PackedInt32Array()
var xf := Transform3D()
var light := Color(.5, .5, .5)
var dm := -1        # camada padrao dos foscos (-1: escolhe pela cor)
var soft := false   # caixas chanfradas
static var _arr: Texture2DArray

static func mats() -> Texture2DArray:
	if _arr == null:
		var L: Array[Image] = []
		for i in 8:
			var im: Image = (load("res://assets/tex/mat%d.png" % i) as Texture2D).get_image()
			if im.is_compressed(): im.decompress()
			im.convert(Image.FORMAT_RGBA8); im.clear_mipmaps(); im.generate_mipmaps(); L.append(im)
		_arr = Texture2DArray.new(); _arr.create_from_images(L)
	return _arr
## 0 pintado 1 tecido 2 madeira 3 couro 4 aco escovado 5 porcelana 6 ferro 7 latao gravado
func layer(k: Color) -> int:
	if k.a < .2: return 0
	if k.a < .62: return 7 if k.r - k.b > .3 else 4
	if k.a < .78: return 6
	if k.is_equal_approx(Models.LEATHER): return 3
	if k.r > .74 and k.b > .55: return 5
	if dm >= 0: return dm
	return 2 if k.r > k.b * 1.55 and k.r < .6 else 0

static func col(s: String, a := 1.0) -> Color:
	var k := Color(s); k.a = a; return k

static func mat_static() -> ShaderMaterial:
	if _stat == null:
		_shader = load("res://assets/shader/kit.gdshader")
		_stat = ShaderMaterial.new(); _stat.shader = _shader; _stat.set_shader_parameter("mats", mats())
	return _stat

static func mat_dyn(ts := 1.5) -> ShaderMaterial:
	mat_static()
	var m := ShaderMaterial.new(); m.shader = _shader; m.set_shader_parameter("dyn", 1.0); m.set_shader_parameter("ts", ts); m.set_shader_parameter("mats", mats()); return m

static func mat_fx(k: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://assets/shader/fx.gdshader"); m.set_shader_parameter("col", k); return m

static func prim(kind: String) -> Array:
	if _prim.has(kind): return _prim[kind]
	var m: PrimitiveMesh
	var p := kind.split("_")
	match p[0]:
		"box": m = BoxMesh.new(); m.size = Vector3.ONE
		"cyl":
			m = CylinderMesh.new(); m.height = 1.0; m.bottom_radius = 1.0; m.top_radius = float(p[2]) / 100.0
			m.radial_segments = int(p[1]); m.rings = 0
		"ball": m = SphereMesh.new(); m.radius = 1.0; m.height = 2.0; m.radial_segments = 14; m.rings = 7
		"ring":
			m = TorusMesh.new(); m.outer_radius = 1.0; m.inner_radius = 1.0 - float(p[1]) / 50.0; m.rings = 14; m.ring_segments = 5
	var a := m.get_mesh_arrays()
	_prim[kind] = [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_INDEX]]
	return _prim[kind]

func put(kind: String, t: Transform3D, k: Color) -> void:
	var p := prim(kind)
	var pv: PackedVector3Array = p[0]
	var pn: PackedVector3Array = p[1]
	var pi: PackedInt32Array = p[2]
	var base := v.size()
	var f := xf * t
	v.append_array(f * pv)
	var nb := Transform3D(f.basis.inverse().transposed(), Vector3.ZERO)
	n.append_array(nb * pn)
	var cc := PackedColorArray(); cc.resize(pv.size()); cc.fill(k); c.append_array(cc)
	var a := PackedVector2Array(); a.resize(pv.size()); a.fill(Vector2(light.r, light.g)); u.append_array(a)
	a.fill(Vector2(light.b, layer(k))); u2.append_array(a)
	var b := ix.size(); ix.resize(b + pi.size())
	for i in pi.size(): ix[b + i] = pi[i] + base

func _vtx(p: Vector3, nn: Vector3, k: Color, lay: int) -> void:
	v.append(xf * p); n.append((xf.basis * nn).normalized()); c.append(k); u.append(Vector2(light.r, light.g)); u2.append(Vector2(light.b, lay))
func _tri(a: int, b: int, d: int) -> void: # orienta pelo lado de fora
	var fn := (v[b] - v[a]).cross(v[d] - v[a])
	if fn.dot(n[a] + n[b] + n[d]) > 0: ix.append_array([a, d, b])
	else: ix.append_array([a, b, d])
## caixa chanfrada: 3 vertices por quina, chanfro com normal interpolada
func bev(p: Vector3, s: Vector3, k: Color, r := Vector3.ZERO, ch := -1.0) -> void:
	var q := ch if ch > 0 else minf(s.x, minf(s.y, s.z)) * .2; var b := Basis.from_euler(r); var b0 := v.size(); var lay := layer(k); var h := s / 2
	for i in 8:
		var g := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		for ax in 3:
			var o := g * h
			for j in 3: if j != ax: o[j] -= g[j] * q
			var nn := Vector3.ZERO; nn[ax] = g[ax]; _vtx(p + b * o, b * nn, k, lay)
	for ax in 3:
		var j := (ax + 1) % 3; var l := (ax + 2) % 3
		for sg in 2:
			var c0 := sg << ax; var a := [c0, c0 | 1 << j, c0 | 1 << j | 1 << l, c0 | 1 << l].map(func(i): return b0 + i * 3 + ax); _tri(a[0], a[1], a[2]); _tri(a[0], a[2], a[3])
		for m in 4: # arestas paralelas a ax
			var c0 := ((m & 1) << j) | ((m >> 1) << l); var c1 := c0 | 1 << ax; _tri(b0 + c0 * 3 + j, b0 + c1 * 3 + j, b0 + c1 * 3 + l); _tri(b0 + c0 * 3 + j, b0 + c1 * 3 + l, b0 + c0 * 3 + l)
	for i in 8: _tri(b0 + i * 3, b0 + i * 3 + 1, b0 + i * 3 + 2)
## peca torneada em torno de -Z local: perfil [raio, z, raio, z, ...]
func lathe(p: Vector3, f: Array, k: Color, r := Vector3.ZERO, seg := 18, sq := Vector2.ONE) -> void:
	var b := Basis.from_euler(r); var lay := layer(k)
	for i in range(0, f.size() - 2, 2):
		var r0: float = f[i]; var z0: float = f[i + 1]; var r1: float = f[i + 2]; var z1: float = f[i + 3]; var b0 := v.size(); var nz := (r0 - r1); var nr := (z1 - z0)
		var sg := signf(nr) if absf(nr) > .0001 else 1.0
		for j in seg + 1:
			var a := TAU * j / seg; var d := Vector3(cos(a) * sq.x, sin(a) * sq.y, 0); var nn := Vector3(cos(a) * absf(nr), sin(a) * absf(nr), -nz * sg if absf(nr) > .0001 else (-1.0 if r1 < r0 else 1.0))
			_vtx(p + b * (d * r0 + Vector3(0, 0, -z0)), b * nn, k, lay); _vtx(p + b * (d * r1 + Vector3(0, 0, -z1)), b * nn, k, lay)
		for j in seg: var q := b0 + j * 2; _tri(q, q + 1, q + 2); _tri(q + 1, q + 3, q + 2)
func screw(p: Vector3, rad: float, r := Vector3.ZERO) -> void:
	lathe(p, [rad, 0, rad, rad * .5, rad * .7, rad * .8, 0, rad * .8], Models.STEEL, r, 8); bev(p + Basis.from_euler(r) * Vector3(0, 0, -rad * .82), Vector3(rad * 1.3, rad * .25, rad * .1), Color(.05, .05, .05, .7), r)
func box(p: Vector3, s: Vector3, k: Color, r := Vector3.ZERO) -> void:
	if soft: bev(p, s, k, r); return
	put("box", Transform3D(Basis.from_euler(r) * Basis.from_scale(s), p), k)
func cyl(p: Vector3, rad: float, h: float, k: Color, top := 1.0, r := Vector3.ZERO, seg := 9) -> void:
	if soft: seg = maxi(seg, 8) if rad < .04 else maxi(seg, 14)
	put("cyl_%d_%d" % [seg, int(top * 100)], Transform3D(Basis.from_euler(r) * Basis.from_scale(Vector3(rad, h, rad)), p), k)
func ball(p: Vector3, s: Vector3, k: Color) -> void:
	put("ball", Transform3D(Basis.from_scale(s), p), k)
func ring(p: Vector3, rad: float, thick: float, k: Color, r := Vector3.ZERO) -> void:
	put("ring_%d" % int(clampf(thick / rad, .04, .6) * 50), Transform3D(Basis.from_euler(r) * Basis.from_scale(Vector3.ONE * rad), p), k)
func gear(p: Vector3, rad: float, w: float, k: Color, r := Vector3.ZERO, teeth := 10) -> void:
	var b := Basis.from_euler(r)
	cyl(p, rad * .82, w, k, 1.0, r, 12)
	cyl(p, rad * .3, w * 1.5, Color(k.r * .6, k.g * .6, k.b * .6, k.a), 1.0, r, 8)
	for i in teeth:
		var a := TAU * i / teeth
		put("box", Transform3D(b * Basis(Vector3.UP, a) * Basis.from_scale(Vector3(rad * .3, w, rad * .24)), p + b * (Vector3(cos(a), 0, -sin(a)) * rad * .9)), k)

func mesh(mt: Material = null) -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.is_empty(): return m
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = u2; a[Mesh.ARRAY_INDEX] = ix
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if mt: m.surface_set_material(0, mt)
	return m
func node(mt: Material = null) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = mesh(mt); return i
