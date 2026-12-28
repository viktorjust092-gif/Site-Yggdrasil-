class_name FX extends Node3D
## Particulas, marcas, rastros, projeteis visuais e luzes de curta duracao.
static var i: FX
const NP := 2200; const NM := 90; const NC := 28
var pm: MultiMesh; var mm: MultiMesh; var cm: MultiMesh; var ip := 0; var ic := 0; var marcas := []; var cortes := []; var luzes := []; var nums := []; var livres := []; var palco: Palco; var dens := 1.0
func _no(n: int, sh: String, m: Mesh, cam := 1) -> MultiMesh:
	var x := MultiMeshInstance3D.new(); x.multimesh = Mundo._mm(m); x.multimesh.instance_count = n; var t := ShaderMaterial.new(); t.shader = G.sh(sh); x.material_override = t; x.layers = cam; x.visible = sh != "part" or not G.sem.has("particulas"); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.custom_aabb = AABB(Vector3(-1e5,-10,-1e5), Vector3(2e5,60,2e5)); add_child(x)
	for k in n: x.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * .0001), Vector3(0,-50,0)))
	return x.multimesh
func _ready() -> void:
	i = self; mm = _no(NM, "marca", _plano(), 2); var g := PlaneMesh.new(); g.size = Vector2(1, 1); g.subdivide_width = 24; g.subdivide_depth = 3; cm = _no(NC, "corte", g); pm = _no(NP, "part", QuadMesh.new())
	for k in NM: livres.append(k)
	for k in NC: cortes.append(null)
func _plano() -> PlaneMesh: var p := PlaneMesh.new(); p.size = Vector2(2, 2); return p
func part(p: Vector3, v: Vector3, vida: float, t0: float, t1: float, c: Color, forma := 0, grav := 0.0, arr := 1.0, forca := 2.0, rot := 0.0) -> void:
	pm.set_instance_transform(ip, Transform3D(Basis(v, Vector3(palco.t, vida, t0), Vector3(t1, grav, arr)), p)); pm.set_instance_color(ip, c); pm.set_instance_custom_data(ip, Color(forma, randf() * TAU, rot, forca)); ip = (ip + 1) % NP
func estouro(p: Vector3, c: Color, n := 12, v := 5.0, tam := .14, vida := .55, forma := 1, grav := -9.0, forca := 2.6) -> void:
	for k in int(n * dens) + 1: var d := Vector3(randfn(0,1), absf(randfn(.4,.8)), randfn(0,1)).normalized() * v * randf_range(.3, 1.2); part(p, d, vida * randf_range(.6,1.3), tam * randf_range(.6,1.3), .01, Color(c, 1), forma, grav, 1.6, forca)
func fumaca(p: Vector3, c: Color, n := 5, tam := .7, v := 1.2, vida := 1.2) -> void:
	for k in int(n * dens) + 1: part(p + Vector3(randfn(0,.3),randf() * .3,randfn(0,.3)) * tam, Vector3(randfn(0,1),randf_range(.3,1.3),randfn(0,1)) * v, vida * randf_range(.7,1.3), tam * .5, tam * 1.7, Color(c, 0), 2, .4, 1.4, 1, randfn(0,.6))
func marca(tipo: int, p: Vector2, r: float, vida: float, c: Color, forca := 1.0, ang := 0.0, lar := 0.0, enche := 0.0) -> Dictionary:
	if livres.is_empty(): return {}
	var m := {k = livres.pop_back(), tp = tipo, p = p, r = r, t = 0.0, v = vida, c = c, f = forca, a = ang, l = lar, e = enche}; marcas.append(m); _pm(m); return m
func _pm(m: Dictionary) -> void:
	var y: float = palco.mundo.altura(m.p) + .10 + .004 * (m.k % 9); var q: float = m.t / m.v; var b := Basis(Vector3.UP, m.a) * Basis.from_scale(Vector3(m.l if m.tp == 4 else m.r, 1, m.r)); var o := Vector3(m.p.x, y, m.p.y); if m.tp == 4: o += Vector3(sin(m.a), 0, cos(m.a)) * m.r
	mm.set_instance_transform(m.k, Transform3D(b, o)); mm.set_instance_color(m.k, Color(m.c, 1)); var pr := q; if m.tp in [2, 3, 4]: pr = clampf(q * 1.02, 0, 1)
	var fo: float = m.f; if m.tp in [1, 6]: fo *= smoothstep(0, .1, q) * (1 - smoothstep(.85, 1, q))
	mm.set_instance_custom_data(m.k, Color(m.tp, pr, fo, m.l))
func some(m: Dictionary) -> void: if m.has("k"): m.t = m.v
func corte(no: Node3D, p: Vector3, ang: float, r: float, semi: float, c: Color, inv := false, forca := 1.0, vida := .30) -> void: cortes[ic] = {no = no, p = p, a = ang, r = r, s = semi, c = c, i = inv, f = forca, t = 0.0, v = vida}; ic = (ic + 1) % NC
func luz(p: Vector3, c: Color, e := 4.0, vida := .3, raio := 7.0) -> void: if luzes.size() < 10: luzes.append([p, c, e, vida, vida, raio])
func seg(a: Vector3, b: Vector3, c: Color, l := .10, vida := .22, forca := 2.5) -> void: part(a, b - a, vida, l, l * .4, Color(c, 1), 5, 0, 1, forca)
func relampago(a: Vector3, b: Vector3, c: Color, l := .09, vida := .20) -> void:
	var n := clampi(int(a.distance_to(b) * 1.1), 3, 12); var q := a
	for k in n:
		var e := a.lerp(b, (k + 1.0) / n)
		if k < n - 1: e += Vector3(randfn(0,1),randfn(0,.7),randfn(0,1)) * .32
		seg(q, e, c, l, vida); q = e
	luz(b, c, 4, .18)
func anel(p: Vector2, r: float, c: Color, forca := 1.4, vida := .5) -> void: marca(0, p, r * 1.08, vida, c, forca)
func explode(p: Vector2, r: float, c: Color, peso := 1.0) -> void:
	var y := palco.mundo.altura(p); var o := Vector3(p.x, y + .3, p.y); anel(p, r, c, 1.8); marca(5, p, r * .85, 2.6, c, 1.0, randf() * 6, randf()); estouro(o, c, int(10 + r * 5), 3.0 + r * 1.6, .16, .7); estouro(o, c.lightened(.5), 6, 2 + r, .35, .35, 0, 0, 1.8); fumaca(o, c.darkened(.82), int(2 + r), r * .42); part(o + Vector3(0,.4,0), Vector3.ZERO, .22, r * .9, r * .3, Color(c.lightened(.35), 1), 4, 0, 1, 2.2); luz(o + Vector3.UP, c, 7 * peso, .45, 5 + r * 1.6)
func num(p: Vector3, s: String, c: Color, g := 1.0) -> void: if nums.size() < 34: nums.append({p = p + Vector3(randfn(0,.25),0,randfn(0,.25)), s = s, c = c, g = g, t = 0.0, x = randfn(0, 22)})
func _process(dt: float) -> void:
	for k in range(marcas.size() - 1, -1, -1):
		var m: Dictionary = marcas[k]; m.t += dt
		if m.t >= m.v: mm.set_instance_transform(m.k, Transform3D(Basis.from_scale(Vector3.ONE * .0001), Vector3(0,-50,0))); livres.append(m.k); marcas.remove_at(k)
		else: _pm(m)
	for k in NC:
		var c = cortes[k]; if c == null: continue
		c.t += dt; if c.t >= c.v: cm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * .0001), Vector3(0,-50,0))); cortes[k] = null; continue
		var o: Vector3 = c.p; if is_instance_valid(c.no): o = c.no.global_position + Vector3(0, 1.1, 0)
		cm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, c.a) * Basis(Vector3.BACK, .22 if c.i else -.22) * Basis.from_scale(Vector3(-c.r if c.i else c.r, 1, c.r)), o)); cm.set_instance_color(k, Color(c.c, 1)); cm.set_instance_custom_data(k, Color(c.t / c.v, c.s, 0, c.f))
	for k in range(luzes.size() - 1, -1, -1): luzes[k][4] -= dt; if luzes[k][4] <= 0: luzes.remove_at(k)
	for k in range(nums.size() - 1, -1, -1): nums[k].t += dt; if nums[k].t > .9: nums.remove_at(k)
