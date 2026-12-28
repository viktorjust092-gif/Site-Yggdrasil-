class_name Jogador extends Node3D
## O Enlutado: movimento, esquiva, ataque da arma e recursos.
var j
var cb: Combate
var mundo: Mundo
var fx: FX
var palco: Palco
var p := Vector2.ZERO
var ang := .7
var vivo := true
var hp := 1.0
var esp := 100.0
var cds := {}
var cdm := {}
var buffs := {}
var orbs := {}
var giro := []
var inv := 0.0
var furia := 0.0
var fpil := 0
var escudo := 0.0
var esc_cd := 0.0
var in_mov := Vector2.ZERO
var in_atq := false
var in_mira := Vector2.ZERO
var tem_mira := false
var malha: MeshInstance3D
var mat: ShaderMaterial
var contorno: ShaderMaterial
var som: MeshInstance3D
var fase := 0.0
var mv := 0.0
var gt := 0
var gol := 0.0
var cd_atq := 0.0
var cd_esq := 0.0
var cd_po := 0.0
var cd_fus := 0.0
var clar := 0.0
var morto := 0.0
var dash := []
var pulo := []
var combo := 0
var calma := 9.0
var orb_t := 0.0
var rast_t := 0.0
var aura_t := 0.0
var laminas: MultiMeshInstance3D
var ass := ""
var passo := 0.0
func _ready() -> void:
	mat = ShaderMaterial.new()
	mat.shader = G.sh("criatura")
	mat.set_shader_parameter("unico", true)
	# contorno que atravessa penhascos e copas, para nunca perder o heroi de vista
	contorno = ShaderMaterial.new()
	contorno.shader = G.sh("contorno")
	contorno.set_shader_parameter("unico", true)
	malha = MeshInstance3D.new()
	add_child(malha)
	som = Mundo.sombra_de(malha)
	laminas = MultiMeshInstance3D.new()
	laminas.multimesh = Mundo._mm(cb.pms.lamina.multimesh.mesh)
	laminas.multimesh.instance_count = 16
	laminas.multimesh.visible_instance_count = 0
	laminas.top_level = true
	laminas.custom_aabb = AABB(Vector3(-1e5,-10,-1e5), Vector3(2e5,60,2e5))
	add_child(laminas)
static func visual(S: Dictionary) -> Dictionary:
	var C: Dictionary = Classes.C[S.c1]
	var c2: Color = C.c2
	var g: Color = Classes.EL[C.el].c
	if S.c2 >= 0:
		c2 = c2.lerp(Classes.C[S.c2].c2, .5)
		g = g.lerp(Classes.EL[Classes.C[S.c2].el].c, .5)
	var w: Dictionary = S.eq.get("arma", {})
	var ta: String = w.get("t", C.armas[0])
	var el := "nu"
	var h: Dictionary = S.eq.get("elmo", {})
	if not h.is_empty():
		el = ["elmo","capuz","coroa","mascara"][h.sd % 4]
	else:
		el = {"placa":"nu","manto":"capuz","pele":"nu","couro":"chapeu","osso":"mascara"}.get(C.traje, "nu")
	var r: int = S.eq.peito.r if S.eq.has("peito") else 0
	var cp = S.eq.get("capa")
	var o := {c1 = (C.c1 as Color).lerp(Itens.RAR[r][1], .05 * r), c2 = c2, traje = C.traje, elmo = el, arma = ta, g = g, q = w.get("r", 0), dupla = ta in ["adagas","pistolas","manoplas","machado"], escudo = S.c1 == 0 and ta in ["espada","martelo"]}
	if cp != null or C.traje in ["manto","pele"]:
		o.capa = c2.lerp(Itens.RAR[cp.r][1], .25) if cp != null and cp.r > 1 else c2
	return o
static func faz_malha(S: Dictionary, m: Material) -> Mesh:
	var b := Malha.new()
	Modelos.humano(b, visual(S))
	return b.fim(m)
func veste() -> void:
	var a := str(visual(G.S))
	if a == ass:
		return
	ass = a
	malha.mesh = faz_malha(G.S, mat)
	malha.material_overlay = contorno
	som.mesh = malha.mesh
func poe(q: Vector2) -> void:
	p = q
	dash = []
	pulo = []
	giro = []
	_pos()
func _pos(h := 0.0) -> void:
	position = Vector3(p.x, mundo.altura(p) + h, p.y)
	malha.rotation.y = ang
func revive() -> void:
	vivo = true
	morto = 0
	hp = G.st.hpmax
	esp = G.st.espmax
	inv = 2.0
	buffs.clear()
	G.extra = {}
	G.calc()
func mult() -> float:
	var m := 1.0
	if furia > 0:
		m += fpil * .02
	if G.tem("marcha") and mv > .3:
		m += .6
	return m
func cura(v: float, leech := false) -> void:
	if vivo:
		hp = minf(G.st.hpmax, hp + (minf(v, G.st.hpmax * .04) if leech else v))
func reduz(s: float) -> void:
	for k in cds:
		cds[k] = maxf(0, cds[k] - s)
func golpe(k: int) -> void:
	gt = k
	gol = 0.0
func sofre(d: float, el: String, src: Inim, leve := false) -> void:
	if not vivo or inv > 0 or escudo > 0:
		return
	if not leve and randf() < G.st.esq:
		fx.num(position + Vector3(0, 2, 0), "Esquiva", Color(.8,.9,1), .8)
		return
	d *= 1.0 - G.mitiga(src.nv if src else G.S.nv)
	if el != "fisico":
		d *= 1.0 - G.st.res
	d *= randf_range(.88, 1.12)
	hp -= d
	calma = 0
	clar = .5 if leve else 1.0
	palco.dor = clampf(palco.dor + d / G.st.hpmax * (1.0 if leve else 2.6), 0, 1)
	if not leve:
		fx.num(position + Vector3(0, 2.2, 0), "-" + Combate.fmt(d), Color(1,.28,.22), 1.0)
		Som.toca("dor", -8)
		palco.tremor = maxf(palco.tremor, .25)
	if src and G.st.espinho > 0 and not leve:
		cb.aplica(src, G.st.base * G.st.espinho, "fisico", false, {})
	if hp < G.st.hpmax * .35 and G.tem("escudo") and esc_cd <= 0:
		escudo = 4.0
		esc_cd = 20.0
		fx.marca(1, p, 2.5, 4, Color(1,.85,.5))
		Som.toca("sagrado")
	if hp <= 0:
		hp = 0
		vivo = false
		morto = .001
		dash = []
		pulo = []
		giro = []
		Som.toca("morte")
		j.morreu()
func pocao() -> void:
	if cd_po > 0 or not vivo or hp >= G.st.hpmax * .99:
		return
	if G.S.po <= 0:
		j.hud.aviso("Sem poções")
		return
	G.S.po -= 1
	cd_po = 6.0
	hp = minf(G.st.hpmax, hp + G.st.hpmax * .45)
	esp = minf(G.st.espmax, esp + G.st.espmax * .3)
	Som.toca("cura")
	fx.estouro(position + Vector3.UP, Color(1,.3,.35), 22, 3, .13, .8, 0, 2)
func esquiva() -> void:
	if cd_esq > 0 or not vivo or pulo.size() > 0:
		return
	var v := dir_mov()
	if v == Vector2.ZERO:
		v = Vector2(sin(ang), cos(ang))
	cd_esq = 1.0
	inv = maxf(inv, .34)
	ang = atan2(v.x, v.y)
	dash = [v * 24.0, .22]
	Som.toca("dash", -5)
	fx.fumaca(position + Vector3(0,.2,0), Color(.14,.12,.12), 5, .7)
	if G.tem("nova"):
		cb.explosao(p, 4.0, 1.4, "gelo", {k = 3.0})
	if G.tem("rastro"):
		rast_t = .25
func investe(v: Vector2, L: float, tp: bool, mu: float, el: String, o: Dictionary, rastro: bool) -> void:
	var c: Color = Classes.EL[el].c
	ang = atan2(v.x, v.y)
	if tp:
		fx.explode(p, 2.0, c, .6)
		var q := p
		for i in 20:
			var n := p + v * L * (i + 1) / 20.0
			if not mundo.duro(n):
				q = n
		p = q
		cb.explosao(p, 2.8, mu, el, o)
		return
	dash = [v * (L / .28), .28]
	for e in cb.perto(p + v * L * .5, L * .5 + 1.4):
		var rel := e.p - p
		if absf(rel.dot(Vector2(v.y, -v.x))) < 1.5 + e.r and rel.dot(v) > -1:
			cb.fere(e, mu, el, o)
			cb.empurra(e, p, 4)
	Som.toca("dash")
	golpe(3)
	fx.marca(4, p, L * .5, .5, c, 1.2, ang, 1.0)
	if rastro:
		for i in 4:
			cb.zona(p + v * L * i / 3.0, 1.7, 3.0, mu * .35, el, {})
func salta(q: Vector2, r: float, mu: float, el: String, o: Dictionary) -> void:
	if mundo.duro(q):
		for i in range(10, -1, -1):
			var n := p.lerp(q, i / 10.0)
			if not mundo.duro(n):
				q = n
				break
	pulo = [p, q, 0.0, r, mu, el, o]
	inv = maxf(inv, .6)
	Som.toca("dash")
	fx.marca(1, q, r, .55, Classes.EL[el].c)
func dir_mov() -> Vector2:
	return Vector2(in_mov.x + in_mov.y, in_mov.y - in_mov.x) * .7071 if in_mov.length() > .12 else Vector2.ZERO
func alvo_auto(r: float) -> Inim:
	var o: Inim = null
	var m := 1e9
	for e in cb.perto(p, r):
		var a := absf(angle_difference(ang, atan2(e.p.x - p.x, e.p.y - p.y)))
		var d := e.p.distance_to(p) * (1.0 + a * .22) * (.75 if e.elite > 0 else 1.0)
		if d < m:
			m = d
			o = e
	return o
## devolve [ponto, angulo] da mira atual
func mira(r: float) -> Array:
	if tem_mira:
		var d := in_mira - p
		return [p + d.limit_length(r), atan2(d.x, d.y)]
	var e := alvo_auto(r)
	if e:
		return [e.p, atan2(e.p.x - p.x, e.p.y - p.y)]
	return [p + Vector2(sin(ang), cos(ang)) * minf(r, 6.0), ang]
func usa(i: int) -> void:
	var id: String = G.S.barra[i]
	if id == "" or not vivo or pulo.size() > 0 or cds.get(id, 0.0) > 0:
		return
	var m := mira(15.0)
	if cb.usa(id, m[0], m[1]):
		if not G.hab(id)[1] in ["furia","orbita","giro","nova"]:
			ang = m[1]
		calma = 0
		cd_atq = maxf(cd_atq, .18)
func usa_fusao() -> void:
	if cd_fus > 0 or G.S.c2 < 0 or not vivo:
		return
	var m := mira(13.0)
	ang = m[1]
	cd_fus = 45.0 * (1.0 - G.st.cdr)
	cb.fusao(m[0], m[1])
func ataca() -> void:
	var w: Dictionary = Itens.ARMAS[G.st.tw]
	var r: float = w.r * (1.0 + G.st.area * .5)
	var m := mira(maxf(r, 9.0) if w.modo == "arco" else r)
	ang = m[1]
	cd_atq = 1.0 / (w.v * (1.0 + G.st.vatq))
	combo += 1
	var el: String = Classes.C[G.S.c1].el if G.S.c2 < 0 or combo % 2 else Classes.C[G.S.c2].el
	if randf() < .45:
		el = "fisico"
	golpe(w.an if combo % 4 or w.an != 1 else 6)
	Som.toca(w.snd, -8, randf_range(.92, 1.1))
	esp = minf(G.st.espmax, esp + 4.0)
	calma = 0
	var o := {k = w.get("k", 1.0)}
	var c: Color = Classes.EL[el].c
	match w.modo:
		"arco":
			cb.atr.append({t = minf(.12, cd_atq * .4), corte = [r, w.a * .5, 1.0, el, o, combo % 2 == 0], ang = ang})
			if in_mov.length() < .2 and m[0].distance_to(p) > r * .8 and m[0].distance_to(p) < 7:
				dash = [Vector2(sin(ang), cos(ang)) * 14.0, .12]
		"proj":
			var n: int = w.get("n_", 1) + (2 if G.tem("gemeo") else 0)
			var es: float = maxf(w.get("esp", 0.0), .12 * (n - 1))
			for k in ["pi","hom","ex"]:
				if w.has(k):
					o[k] = w[k]
			for i in n:
				var a := ang + (0.0 if n == 1 else lerpf(-es, es, i / float(n - 1)) * .5)
				cb.dispara(p + Vector2(sin(ang), cos(ang)) * .8, a, w.sp, 1.0, el, w.pr, o)
			if w.pr == "bala" or w.pr == "bomba":
				fx.luz(position + Vector3(sin(ang), 1.2, cos(ang)), Color(1,.7,.3), 5, .1)
				fx.estouro(position + Vector3(sin(ang), 1.2, cos(ang)) , Color(1,.7,.3), 6, 4, .1, .2)
		"bomba":
			cb.atr.append({t = .4, bomba = p, p = m[0], r = w.ex * (1 + G.st.area), mult = 1.0, el = el, o = o, jog = true, t0 = .4})
func _physics_process(dt: float) -> void:
	if G.S.is_empty() or G.st.is_empty():
		return
	if not vivo:
		morto = minf(1.0, morto + dt * .8)
		_pos()
		return
	for k in cds:
		cds[k] = maxf(0, cds[k] - dt)
	inv -= dt
	furia -= dt
	if furia <= 0:
		fpil = 0
	escudo -= dt
	esc_cd -= dt
	cd_atq -= dt
	cd_esq -= dt
	cd_po -= dt
	cd_fus -= dt
	calma += dt
	hp = minf(G.st.hpmax, hp + G.st.reg * dt * (4.0 if calma > 4 else 1.0))
	esp = minf(G.st.espmax, esp + G.st.ereg * dt)
	_buffs(dt)
	var v := dir_mov()
	var vel: float = 6.4 * (1.0 + G.st.vel) * (1.35 if calma > 3.5 else 1.0)
	var h := 0.0
	if pulo.size() > 0:
		pulo[2] += dt / .52
		var k := minf(1.0, pulo[2])
		p = (pulo[0] as Vector2).lerp(pulo[1], k)
		h = sin(k * PI) * 4.0
		if k >= 1.0:
			var q := pulo
			pulo = []
			cb.explosao(p, q[3], q[4], q[5], q[6])
			palco.tremor = .55
			golpe(2)
	elif dash.size() > 0:
		dash[1] -= dt
		p = mundo.move(p, dash[0] * dt, .35, false)
		mv = 1.0
		if randf() < .7:
			fx.part(position + Vector3(randfn(0,.2), randf() * 1.6, randfn(0,.2)), Vector3.ZERO, .3, .28, .02, Color(Classes.EL[Classes.C[G.S.c1].el].c, .8), 0, 0, 1, 1.3)
		if rast_t > 0:
			rast_t = 0
			cb.zona(p, 2.2, 3.5, .8, "fogo", {})
		if dash[1] <= 0:
			dash = []
	else:
		var k := .55 if gt > 0 and cd_atq > 0 and giro.is_empty() else 1.0
		if v != Vector2.ZERO:
			p = mundo.move(p, v * vel * k * dt, .35)
			if cd_atq < .05 or gt == 0:
				ang = lerp_angle(ang, atan2(v.x, v.y), 1 - exp(-dt * 14))
			fase += dt * vel * k * 1.65
			mv = move_toward(mv, clampf(v.length() * k * (1.2 if calma > 3.5 else 1.0), 0, 1.2), dt * 7)
			passo += dt * vel
			if passo > 2.4:
				passo = 0
				fx.fumaca(position + Vector3(0,.1,0), Color(.12,.11,.10), 1, .35, .4, .6)
		else:
			mv = move_toward(mv, 0, dt * 6)
			fase += dt * .8
		if in_atq and cd_atq <= 0 and giro.is_empty():
			ataca()
	if giro.size() > 0:
		giro[0] -= dt
		giro[1] -= dt
		ang += dt * 17
		gt = 6
		gol = fposmod(gol + dt * 2.2, .95)
		if giro[1] <= 0:
			giro[1] = .24
			fx.corte(self, position, ang, giro[2], 3.1, Classes.EL[giro[4]].c)
			Som.toca("corte2", -10)
			for e in cb.perto(p, giro[2]):
				cb.fere(e, giro[3], giro[4], giro[5])
		if giro[0] <= 0:
			giro = []
			gt = 0
	elif gt > 0:
		gol += dt * maxf(2.0, 1.15 * Itens.ARMAS[G.st.tw].v * (1.0 + G.st.vatq))
		if gol >= 1.0:
			gt = 0
			gol = 0
	_orbita(dt)
	if G.tem("aura"):
		aura_t -= dt
		if aura_t <= 0:
			aura_t = .5
			for e in cb.perto(p, 5.0):
				cb.fere(e, .25, "sagrado", {dot = true, sub = true})
	clar = maxf(0, clar - dt * 6)
	_pos(h)
	mat.set_shader_parameter("dados", Vector4(fase, mv, gt + clampf(gol, 0, .99) if gt > 0 else 0.0, clar))
	contorno.set_shader_parameter("dados", Vector4(fase, mv, gt + clampf(gol, 0, .99) if gt > 0 else 0.0, clar))
	som.material_override.set_shader_parameter("dados", Vector4(fase, mv, gt + clampf(gol, 0, .99) if gt > 0 else 0.0, clar))
func _process(_d: float) -> void:
	if not vivo:
		mat.set_shader_parameter("dados", Vector4(fase, 0, 0, 1.0 + minf(.55, morto)))
		contorno.set_shader_parameter("dados", Vector4(fase, 0, 0, 1.0 + minf(.55, morto)))
		som.material_override.set_shader_parameter("dados", Vector4(fase, 0, 0, 1.0 + minf(.55, morto)))
func _buffs(dt: float) -> void:
	var m := false
	for k in buffs.keys():
		var b: Array = buffs[k]
		if not b.size() > 3:
			b.append(1)
			m = true
		b[0] -= dt
		if b[0] <= 0:
			buffs.erase(k)
			m = true
	if m:
		G.extra = {}
		for b in buffs.values():
			for k in b[1]:
				G.extra[k] = G.extra.get(k, 0.0) + b[1][k] * b[2]
		G.calc()
		hp = minf(hp, G.st.hpmax)
	if buffs.size() > 0 and randf() < dt * 14:
		fx.part(position + Vector3(randfn(0,.4), .1, randfn(0,.4)), Vector3(0, 2, 0), .8, .16, .02, Color(Classes.EL[Classes.C[G.S.c1].el].c, 1), 0, .5, .5, 1.8)
func _orbita(dt: float) -> void:
	var n := 0
	var mm := laminas.multimesh
	orb_t += dt
	var L := []
	if orbs.size() > 0:
		orbs.t -= dt
		L.append([orbs.n, orbs.r, orbs.mult, orbs.el, orbs.o, 3.4])
		if orbs.t <= 0:
			orbs = {}
	if G.tem("orbita"):
		L.append([3, 2.4, .6, Classes.C[G.S.c1].el, {}, -2.8])
	for q in L:
		for i in q[0]:
			if n < 16:
				var a: float = orb_t * q[5] + TAU * i / q[0]
				var o = p + Vector2(sin(a), cos(a)) * q[1]
				mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, a + PI * .5).scaled(Vector3.ONE * 1.1), Vector3(o.x, mundo.altura(o) + 1.0, o.y)))
				mm.set_instance_color(n, Color(Classes.EL[q[3]].c, 1))
				mm.set_instance_custom_data(n, Color(0,0,0,0))
				n += 1
				if fmod(orb_t * 6.0 + i, 1.0) < dt * 6.0:
					for e in cb.perto(o, .9):
						cb.fere(e, q[2], q[3], q[4])
	mm.visible_instance_count = n
