class_name Mundo extends Node3D
## Carrega blocos de 32 m em segundo plano e junta os objetos em um MultiMesh por tipo.
const T := 32
var blocos := {}; var fila := {}; var raio := 2; var q_grama := 1.0; var mt_chao: ShaderMaterial; var mt_agua: ShaderMaterial; var mt_sol: ShaderMaterial; var mt_mi: ShaderMaterial; var mt_som: ShaderMaterial
const MIUDO := ["grama","flor","pedra","velas","arbusto","cranios"]
var mms := {}; var sujos := {}; var agua: MeshInstance3D; var centro := Vector2i(99999, 0); var trava := Mutex.new(); var prontos: Array = []
var indices := PackedInt32Array(); var halos: MultiMeshInstance3D; var luzes := []
signal bloco_novo(b: Dictionary)
signal bloco_fora(b: Dictionary)
## cor media de cada textura do chao, para o modo compativel
const PAL: Array[Color] = [Color(0.29, 0.337, 0.184), Color(0.459, 0.294, 0.161), Color(0.318, 0.306, 0.306), Color(0.267, 0.259, 0.169), Color(0.459, 0.443, 0.435), Color(0.369, 0.349, 0.337), Color(0.796, 0.839, 0.902), Color(0.6, 0.467, 0.318), Color(0.302, 0.286, 0.29), Color(0.176, 0.329, 0.353), Color(0.278, 0.251, 0.294), Color(0.463, 0.2, 0.196), Color(0.667, 0.533, 0.259), Color(0.282, 0.243, 0.353), Color(0.459, 0.471, 0.435), Color(0.431, 0.42, 0.396)]
const VARS := {"seca":3,"folha":3,"pinheiro":2,"salgueiro":2,"cogumelo":2,"cristal":2,"coral":2,"rocha":3,"pedra":3,"lapide":4,"cruz":2,"pilarq":2,"muro":3,"flor":3,"arbusto":2,"cranios":2,"velas":2,"espada":2,"estatua":2,"raiz":2,"grama":2,"basalto":2}
func _init() -> void:
	mt_chao = ShaderMaterial.new(); mt_chao.shader = G.sh("chao"); mt_agua = ShaderMaterial.new(); mt_agua.shader = G.sh("agua"); mt_sol = ShaderMaterial.new(); mt_sol.shader = G.sh("solido"); mt_mi = ShaderMaterial.new(); mt_mi.shader = G.sh("miudo"); mt_som = ShaderMaterial.new(); mt_som.shader = G.sh("sombra")
	for z in T: for x in T: var a := z * (T + 1) + x; indices.append_array([a, a + 1, a + T + 1, a + 1, a + T + 2, a + T + 1])
	agua = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(220, 220); agua.mesh = pm; agua.material_override = mt_agua; agua.layers = 2; agua.position.y = -.55; add_child(agua)
	halos = MultiMeshInstance3D.new(); halos.multimesh = _mm(QuadMesh.new(), false); var hm := ShaderMaterial.new(); hm.shader = G.sh("halo"); halos.material_override = hm; halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; halos.custom_aabb = AABB(Vector3(-1e5,-10,-1e5), Vector3(2e5,60,2e5)); add_child(halos)
static func _mm(m: Mesh, cu := true) -> MultiMesh: var x := MultiMesh.new(); x.transform_format = MultiMesh.TRANSFORM_3D; x.use_colors = true; x.use_custom_data = cu; x.mesh = m; return x
## mesma malha, desenhada so pela camera do sol
static func copia_sombra(i: MultiMeshInstance3D, m: Material) -> MultiMeshInstance3D:
	var s := MultiMeshInstance3D.new(); s.multimesh = i.multimesh; s.material_override = m; s.layers = 8; s.custom_aabb = i.custom_aabb; return s
## personagem avulso (heroi, npc): acompanha o no e divide os dados da animacao
static func sombra_de(i: MeshInstance3D, d := Vector4.ZERO) -> MeshInstance3D:
	var s := MeshInstance3D.new(); s.mesh = i.mesh; s.layers = 8; var m := ShaderMaterial.new(); m.shader = G.sh("sombra_bicho"); m.set_shader_parameter("unico", true); m.set_shader_parameter("dados", d); s.material_override = m; s.visible = not G.sem.has("sombra"); i.add_child(s); return s
func modelo(tp: String, v: int) -> MultiMeshInstance3D:
	var k := tp + str(v)
	if not mms.has(k):
		var b := Malha.new(); Cenario.faz(b, tp, v); var i := MultiMeshInstance3D.new(); i.multimesh = _mm(b.fim(mt_mi if tp in MIUDO else mt_sol)); i.custom_aabb = AABB(Vector3(-1e5,-10,-1e5), Vector3(2e5,60,2e5)); i.layers = 1
		if (not tp in MIUDO or tp == "arbusto") and not G.sem.has("sombra"): add_child(copia_sombra(i, mt_som)); i.set_meta("som", get_child(-1))
		if tp == "grama": i.layers = 2
		add_child(i); mms[k] = i
	return mms[k]
## aquece todos os modelos na tela de carregamento
func lista_modelos() -> Array:
	var o := []
	for t in Cenario.RAIO: for v in VARS.get(t, 1): o.append([t, v])
	return o
func atualiza(p: Vector2, forca := false) -> void:
	agua.position.x = snappedf(p.x, 8.0); agua.position.z = snappedf(p.y, 8.0); var c := Vector2i(int(floor(p.x / T)), int(floor(p.y / T)))
	# folga de 5 m na borda do bloco: evita recarregar quando o jogador vai e volta
	if c != centro and not Rect2(centro.x * T - 5, centro.y * T - 5, T + 10, T + 10).has_point(p) or forca and c != centro:
		centro = c; var ped := []
		for z in range(-raio, raio + 1): for x in range(-raio, raio + 1): var k := c + Vector2i(x, z); if not blocos.has(k) and not fila.has(k): ped.append([maxi(absi(x), absi(z)), k])
		ped.sort_custom(func(a, b): return a[0] < b[0]); for e in ped: fila[e[1]] = WorkerThreadPool.add_task(_gera.bind(e[1], q_grama))
		for k in blocos.keys(): if maxi(absi(k.x - c.x), absi(k.y - c.y)) > raio + int(raio > 1): _remove(k)
	while true:
		trava.lock(); var b = prontos.pop_front() if prontos.size() > 0 else null; trava.unlock()
		if b == null: break
		fila.erase(b.k)
		if maxi(absi(b.k.x - centro.x), absi(b.k.y - centro.y)) <= raio + 1: _poe(b)
		if not forca: break
	if sujos.size() > 0: _junta(999 if forca else 5)
func _exit_tree() -> void:
	for id in fila.values(): WorkerThreadPool.wait_for_task_completion(id)
func ocupado() -> bool: return fila.size() > 0 or sujos.size() > 0
func limpa() -> void:
	for k in blocos.keys(): _remove(k)
	centro = Vector2i(99999, 0)
func _remove(k: Vector2i) -> void:
	var b: Dictionary = blocos[k]; for t in b.props: sujos[t] = true
	bloco_fora.emit(b); b.no.queue_free(); blocos.erase(k); sujos["@luz"] = true
func _poe(b: Dictionary) -> void:
	var m := ArrayMesh.new(); var fm := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arr, [], {}, fm); b.erase("arr"); m.surface_set_material(0, mt_chao); var i := MeshInstance3D.new(); i.mesh = m; i.layers = 2; i.position = Vector3(b.k.x * T, 0, b.k.y * T); add_child(i); b.no = i; blocos[b.k] = b
	for t in b.props: sujos[t] = true
	sujos["@luz"] = true; bloco_novo.emit(b)
func _junta(q: int) -> void:
	for t in sujos.keys().slice(0, q):
		sujos.erase(t)
		if t == "@luz": _halos(); continue
		var buf := PackedFloat32Array(); for b in blocos.values(): if b.props.has(t): buf.append_array(b.props[t])
		var a: PackedStringArray = t.split(":"); var i := modelo(a[0], int(a[1])); i.visible = buf.size() > 0; if i.has_meta("som"): i.get_meta("som").visible = i.visible
		if buf.size() > 0: i.multimesh.instance_count = buf.size() / 20; i.multimesh.buffer = buf
func _halos() -> void:
	luzes.clear(); for b in blocos.values(): luzes.append_array(b.luz)
	halos.visible = luzes.size() > 0 and not G.sem.has("particulas"); halos.multimesh.instance_count = luzes.size()
	for i in luzes.size(): var l: Array = luzes[i]; halos.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * l[2]), l[0])); halos.multimesh.set_instance_color(i, l[1])
func poe_luz(b: Dictionary, p: Vector3, c: Color, s: float) -> void: b.luz.append([p, c, s]); sujos["@luz"] = true
static func objeto(props: Dictionary, obs: Array, luz: Array, tp: String, p: Vector3, g: float, e: float, tin: Color, v := -1, sel := 0.5, tomba := 0.0) -> void:
	var nv: int = VARS.get(tp, 1); if v < 0: v = int(sel * nv) % nv
	var k := "%s:%d" % [tp, v]; if not props.has(k): props[k] = PackedFloat32Array()
	var c := cos(g) * e; var s := sin(g) * e; props[k].append_array([c,0,s,p.x, 0,e,0,p.y, -s,0,c,p.z, 1,1,1,1, tin.r,tin.g,tin.b,1])
	var r: float = Cenario.RAIO.get(tp, 0.0); if r > 0.0 and obs != null: obs.append(Vector3(p.x, p.z, r * e))
	if tp == "muro": for i in 5: var o := (i - 2) * 1.0 * e; obs.append(Vector3(p.x + cos(g) * o, p.z - sin(g) * o, .55 * e))
	if tp == "arco": for q in [-1.7, 1.7]: obs.append(Vector3(p.x + cos(g) * q * e, p.z - sin(g) * q * e, .6 * e))
	if tp == "portal": for q in [-1.5, 1.5]: obs.append(Vector3(p.x + cos(g) * q * e, p.z - sin(g) * q * e, .4 * e))
	if Cenario.LUZ.has(tp) and (tp != "flor" or sel < .12) and (tp != "raiz" or true): var l: Array = Cenario.LUZ[tp]; luz.append([p + Vector3((cos(g) * .5 if tp == "lanterna" else 0.0), l[1], (-sin(g) * .5 if tp == "lanterna" else 0.0)) * e, l[0], l[2] * e])
func _gera(k: Vector2i, qg: float) -> void:
	var ox := float(k.x * T); var oz := float(k.y * T); var N := T + 3; var al := PackedFloat32Array(); al.resize(N * N); var dt := []; dt.resize(N * N); var bl := PackedByteArray(); bl.resize((T + 1) * (T + 1))
	for z in N: for x in N: var p := Terra.ponto(ox + x - 1, oz + z - 1); al[z * N + x] = p.x; dt[z * N + x] = p
	var me := Vector2(ox + 16, oz + 16); var fen := ox > Terra.FENDA; var cs := [Terra.cel_em(me)] if fen else Terra.cels(Terra.dobra(me)); var qm := Terra.dobra(me) if not fen else me; cs.sort_custom(func(a, b): return a.p.distance_squared_to(qm) < b.p.distance_squared_to(qm)); var pc: Dictionary = cs[0]; var uni: bool = cs.size() < 2 or cs[1].p.distance_to(qm) - cs[0].p.distance_to(qm) > 120.0; cs = cs.slice(0, 1 if uni else 4)
	var V := PackedVector3Array(); var NO := PackedVector3Array(); var WS := PackedFloat32Array(); var tt := PackedFloat32Array(); tt.resize(16); var CO := PackedColorArray(); var U1 := PackedVector2Array(); var U2 := PackedVector2Array()
	var R := RandomNumberGenerator.new(); R.seed = hash(k) + 7
	for z in T + 1: for x in T + 1:
		var i := (z + 1) * N + x + 1; var h := al[i]; V.append(Vector3(x, h, z)); NO.append(Vector3(al[i - 1] - al[i + 1], 2.0, al[i - N] - al[i + N]).normalized()); var d: Vector4 = dt[i]; var w := PackedFloat32Array(); w.resize(16); var bs := [[pc, 1.0]]
		if not uni:
			var q := Terra.dobra(Vector2(ox + x, oz + z)); var dm := 1e9; for c in cs: dm = minf(dm, c.p.distance_to(q))
			bs = []; for c in cs: var g := maxf(0.0, 1.0 - (c.p.distance_to(q) - dm) / 14.0); if g > 0.0: bs.append([c, g])
		var wx := ox + x; var wz := oz + z; var mi := smoothstep(-.02, .26, Terra.n1.get_noise_2d(wx * 2.1 + 90, wz * 2.1)); var es := maxf(d.w, 0.0)
		var L := Terra.lugar(Vector2i(int(floor(wx / Terra.LOTE)), int(floor(wz / Terra.LOTE)))) if not fen else {r = 0.0}; if L.r > 0.0 and L.t != "jardim": es = maxf(es, (1.0 - smoothstep(L.r * .35, L.r * .9, L.p.distance_to(Vector2(wx, wz)))) * .85)
		var rk := maxf(smoothstep(.15, .6, d.y), smoothstep(.93, .75, NO[-1].y))
		for e in bs:
			var B: Dictionary = MD.B[e[0].b]; var g: Array = B.g; var f: float = e[1]; var m2: float = clampf(mi + (e[0].mat - .5) * .8, 0, 1); w[g[0]] += f * (1 - m2) * (1 - es) * (1 - rk); w[g[1] if g[1] < 16 else 3] += f * m2 * (1 - es) * (1 - rk); w[g[2]] += f * es * (1 - rk); w[8 if e[0].b in [6, 11] else 13 if e[0].b == 8 else 4] += f * rk
			if d.z > .2: w[3 if e[0].b != 6 else 8] += f * d.z * 1.5
		var sm := 0.0; for j in 16: sm += w[j]
		for j in 16: w[j] /= sm; tt[j] += w[j]
		WS.append_array(w)
		bl[z * (T + 1) + x] = 1 if d.y > .30 or d.z > .55 else 0
	# so as 8 camadas mais usadas do bloco vao para a placa
	var od := range(16); od.sort_custom(func(a, b): return tt[a] > tt[b]); var CU := PackedFloat32Array(); var u1 := Vector2(od[0] + od[4] * 32, od[1] + od[5] * 32); var u2 := Vector2(od[2] + od[6] * 32, od[3] + od[7] * 32)
	for i in V.size():
		var o := i * 16; var sm := 0.0; for j in 8: sm += WS[o + od[j]]
		sm = maxf(sm, .0001)
		if G.min_chao:
			var c := Color(0, 0, 0); for j in 8: c += PAL[od[j]] * (WS[o + od[j]] / sm)
			CU.append_array([0, 0, 0, 0]); CO.append(Color(c.r, c.g, c.b))
		else:
			for j in 4: CU.append(WS[o + od[j]] / sm)
			CO.append(Color(WS[o + od[4]] / sm, WS[o + od[5]] / sm, WS[o + od[6]] / sm, WS[o + od[7]] / sm))
		U1.append(u1); U2.append(u2)
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = V; ar[Mesh.ARRAY_NORMAL] = NO; ar[Mesh.ARRAY_INDEX] = indices; ar[Mesh.ARRAY_CUSTOM0] = CU
	ar[Mesh.ARRAY_COLOR] = CO; ar[Mesh.ARRAY_TEX_UV] = U1; ar[Mesh.ARRAY_TEX_UV2] = U2
	var B: Dictionary = MD.B[pc.b]; var pr := {}; var ob := []; var lz := []; var tot := 0.0; for a in B.arv.values(): tot += a
	var hh := func(x: float, z: float) -> float: var i := (int(z) + 1) * N + int(x) + 1; return lerpf(lerpf(al[i], al[i + 1], fposmod(x, 1.0)), lerpf(al[i + N], al[i + N + 1], fposmod(x, 1.0)), fposmod(z, 1.0))
	var tint := func(ps: Vector2) -> Color: var f: Array = B.fol; var t := clampf(.5 + Terra.nw.get_noise_2d(ps.x * 2.0, ps.y * 2.0) * 1.6 + R.randf_range(-.2, .2), 0, .999) * 2.0; return (f[int(t)] as Color).lerp(f[mini(2, int(t) + 1)], fposmod(t, 1.0)) * R.randf_range(.8, 1.2)
	var fl := smoothstep(-.25, .30, Terra.n3.get_noise_2d(me.x * 1.7 + 500, me.y * 1.7)); var nq := int((9 + 30 * fl) * pc.dens)
	for i in nq:
		var x := R.randf() * (T - .01); var z := R.randf() * (T - .01); var d: Vector4 = dt[(int(z) + 1) * N + int(x) + 1]; var s := R.randf() * tot; var tp := "pedra"; for a in B.arv: s -= B.arv[a]; if s <= 0: tp = a; break
		if d.y > .2 or d.z > .30: 
			if d.z > .3 or R.randf() < .5: continue
			tp = "rocha" if R.randf() < .3 else "arbusto"
		if d.w > .25 and Cenario.RAIO.get(tp, 0.0) > 0.0: continue
		if tp in ["raiz", "costela", "rocha", "arco"] and d.w > .02: continue
		var ps := Vector2(ox + x, oz + z); var L := Terra.lugar(Terra.lote(ps)) if not fen else {r = 0.0}; if L.r > 0.0 and L.p.distance_to(ps) < L.r + 2.0 and (Cenario.RAIO.get(tp, 0.0) > 0.0 or tp in ["raiz"]): continue
		objeto(pr, ob, lz, tp, Vector3(ps.x, hh.call(x, z) - .04, ps.y), R.randf() * TAU, R.randf_range(.75, 1.35), tint.call(ps), -1, R.randf())
		if tp in ["folha", "salgueiro", "pinheiro"]: for j in 2: var nx := clampf(x + R.randfn() * 1.8, 0, T - .01); var nz := clampf(z + R.randfn() * 1.8, 0, T - .01); objeto(pr, ob, lz, "arbusto", Vector3(ox + nx, hh.call(nx, nz) - .05, oz + nz), R.randf() * TAU, R.randf_range(.5, 1.0), tint.call(ps), -1, R.randf())
	for i in int(230 * qg * (.35 + .65 * pc.dens)):
		var x := R.randf() * (T - .01); var z := R.randf() * (T - .01); var d: Vector4 = dt[(int(z) + 1) * N + int(x) + 1]; if d.w > .2 or d.y > .25 or d.z > .25: continue
		if Terra.n1.get_noise_2d((ox + x) * 3.0, (oz + z) * 3.0) < -.16: continue
		var c: Color = B.gra * R.randf_range(.65, 1.35); objeto(pr, ob, lz, "grama", Vector3(ox + x, hh.call(x, z), oz + z), R.randf() * TAU, R.randf_range(.7, 1.5), c, -1, R.randf())
	var bk := {k = k, arr = ar, al = al, bl = bl, props = pr, obs = ob, luz = lz, c = pc, ini = R.randf(), sd = R.randi(), livre = 0}
	if not fen: var L := Terra.lugar(Terra.lote(me)); if L.r > 0.0 and int(floor(L.p.x / T)) == k.x and int(floor(L.p.y / T)) == k.y: bk.lugar = L; Lugares.monta(bk, L, B, R)
	for e in range(0, T + 1): for f in range(0, T + 1): if bl[e * (T + 1) + f] == 0: bk.livre += 1
	trava.lock(); prontos.append(bk); trava.unlock()
func altura(p: Vector2) -> float:
	var k := Vector2i(int(floor(p.x / T)), int(floor(p.y / T))); if not blocos.has(k): return 0.0
	var a: PackedFloat32Array = blocos[k].al; var N := T + 3; var x := p.x - k.x * T; var z := p.y - k.y * T; var i := (int(z) + 1) * N + int(x) + 1; var fx := x - int(x); var fz := z - int(z)
	return lerpf(lerpf(a[i], a[i + 1], fx), lerpf(a[i + N], a[i + N + 1], fx), fz)
func duro(p: Vector2) -> bool:
	var k := Vector2i(int(floor(p.x / T)), int(floor(p.y / T))); if not blocos.has(k): return true
	return blocos[k].bl[int(round(p.y - k.y * T)) * (T + 1) + int(round(p.x - k.x * T))] == 1
## move um circulo deslizando pelos obstaculos
func move(p: Vector2, d: Vector2, r: float, obst := true) -> Vector2:
	var n := p + d
	if duro(n) and duro(p):
		return n
	if duro(n):
		if not duro(p + Vector2(d.x, 0)): n = p + Vector2(d.x, 0)
		elif not duro(p + Vector2(0, d.y)): n = p + Vector2(0, d.y)
		else:
			var l := d.length(); n = p; for a in [.8, -.8, 1.3, -1.3]: var q := p + d.rotated(a).normalized() * l; if not duro(q): n = q; break
	if obst:
		var k := Vector2i(int(floor(n.x / T)), int(floor(n.y / T)))
		for z in range(-1, 2): for x in range(-1, 2):
			var b = blocos.get(k + Vector2i(x, z)); if b == null: continue
			for o: Vector3 in b.obs: var dx := n.x - o.x; var dz := n.y - o.y; var s := o.z + r; var q := dx * dx + dz * dz; if q < s * s and q > .0001: q = sqrt(q); n = Vector2(o.x + dx / q * s, o.y + dz / q * s)
	return n if not duro(n) else p
