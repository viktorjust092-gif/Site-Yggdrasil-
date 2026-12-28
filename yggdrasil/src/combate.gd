class_name Combate extends Node3D
## Regras de luta: inimigos, projeteis, areas, servos e habilidades.
var j
var jog: Jogador
var mundo: Mundo
var fx: FX
var palco: Palco
var ini: Array[Inim] = []
var srv: Array[Inim] = []
var proj := []
var zonas := []
var atr := []
var mms := {}
var pms := {}
var orb := []
var itens := []
var im: MultiMeshInstance3D
var ati: Array[Inim] = []
var acertos := 0
var total := 0.0
var pilha := 0
var t := 0.0
var jogando := true
var fila_eco := []
func _ready() -> void:
	for k in ["flecha","lamina","bomba","osso","cristal","nota","bala","orbe"]:
		var b := Malha.new()
		b.m(Color.WHITE, 17, 0, .5, .5)
		match k:
			"flecha":
				b.tubo(Vector3(0,0,-.55), Vector3(0,0,.45), .02, .02, 4)
				b.cristal(Vector3(0,0,.4), Vector3(0,0,.28), .06, 4)
				b.quad(Vector3(-.08,0,-.6), Vector3(.08,0,-.6), Vector3(.02,0,-.3), Vector3(-.02,0,-.3))
			"lamina":
				b.t = Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3.ZERO)
				b.lamina([[-.55,-.1],[-.3,.25],[0,.36],[.3,.25],[.55,-.1],[.25,.08],[0,.12],[-.25,.08]], .05)
			"bomba":
				b.m(Color(.25,.22,.22), 17, .8, .4, 0).esf(Vector3.ZERO, Vector3.ONE * .24, 9, 6)
				b.m(Color.WHITE, 17, 0, .5, 1).esf(Vector3(0,.26,0), Vector3.ONE * .07, 6, 4)
			"osso":
				b.cristal(Vector3(0,0,-.5), Vector3(0,0,1.1), .10, 5)
			"cristal":
				b.cristal(Vector3(0,0,-.3), Vector3(0,0,.75), .10, 5)
				b.cristal(Vector3(0,0,.1), Vector3(0,0,-.5), .10, 5)
			"nota":
				b.esf(Vector3.ZERO, Vector3(.17,.13,.17), 8, 5)
				b.caixa(Vector3(.15,.28,0), Vector3(.04,.6,.04))
				b.caixa(Vector3(.26,.52,0), Vector3(.24,.10,.04))
			"bala":
				b.tubo(Vector3(0,0,-.35), Vector3(0,0,.15), .01, .05, 5)
			"orbe":
				b.esf(Vector3.ZERO, Vector3.ONE * .17, 9, 6)
		var i := MultiMeshInstance3D.new()
		i.multimesh = Mundo._mm(b.fim(_mat(0)))
		i.multimesh.instance_count = 80
		i.multimesh.visible_instance_count = 0
		i.custom_aabb = AABB(Vector3(-1e5,-10,-1e5), Vector3(2e5,60,2e5))
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(i)
		pms[k] = i
	var f := Malha.new()
	f.m(Color.WHITE, 17, 0, .5, .12).quad(Vector3(-.05,0,0), Vector3(.05,0,0), Vector3(.02,3.4,0), Vector3(-.02,3.4,0))
	f.quad(Vector3(0,0,-.05), Vector3(0,0,.05), Vector3(0,3.4,.02), Vector3(0,3.4,-.02))
	f.m(Color.WHITE, 17, .4, .4, .10).caixa(Vector3(0,.14,0), Vector3(.34,.26,.24))
	im = MultiMeshInstance3D.new()
	im.multimesh = Mundo._mm(f.fim(_mat(0)))
	im.multimesh.instance_count = 60
	im.multimesh.visible_instance_count = 0
	im.custom_aabb = AABB(Vector3(-1e5,-10,-1e5), Vector3(2e5,60,2e5))
	im.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(im)
func _mat(rig: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = G.sh("criatura")
	m.set_shader_parameter("rig", rig if rig != 0 else 9)
	return m
func modelo(tp: String) -> MultiMeshInstance3D:
	if not mms.has(tp):
		var b := Malha.new()
		var rig := Modelos.criatura(b, tp)
		var m := _mat(rig)
		m.set_shader_parameter("rig", rig)
		var i := MultiMeshInstance3D.new()
		i.multimesh = Mundo._mm(b.fim(m))
		i.multimesh.instance_count = 48
		i.multimesh.visible_instance_count = 0
		i.custom_aabb = AABB(Vector3(-1e5,-10,-1e5), Vector3(2e5,60,2e5))
		add_child(i)
		if not G.sem.has("sombra"):
			var ms := ShaderMaterial.new()
			ms.shader = G.sh("sombra_bicho")
			ms.set_shader_parameter("rig", rig)
			add_child(Mundo.copia_sombra(i, ms))
		mms[tp] = i
	return mms[tp]
func limpa() -> void:
	for a in [ini, srv, proj, zonas, atr, itens, fila_eco]:
		a.clear()
# ---------------------------------------------------------------- criacao
func cria(d: Array, p: Vector2, nv: int, elite := 0, grupo := "") -> Inim:
	var e := Inim.new()
	e.nome = d[0]
	e.mod = d[1]
	e.ia = d[2]
	e.esc = d[3] * randf_range(.93, 1.07)
	e.cor = d[4]
	e.el = d[5]
	e.nv = nv
	e.mx = G.vida_monstro(nv) * d[6]
	e.dano = G.dano_monstro(nv) * d[7]
	e.vel = d[8]
	e.p = p
	e.casa = p
	e.grupo = grupo
	e.ang = randf() * TAU
	e.xpk = d[6] * .5 + .5
	e.elite = elite
	if elite > 0:
		var ks: Array = MD.ELITE.keys()
		ks.shuffle()
		e.afx = ks.slice(0, mini(1 + elite + int(nv > 200) + int(nv > 2000), 5))
		e.esc *= 1.18 + .16 * elite
		e.mx *= [1, 4.5, 11.0, 26.0][elite]
		e.dano *= [1, 1.35, 1.6, 1.9][elite]
		e.xpk *= [1, 6, 16, 45][elite]
		e.cor = e.cor.lerp([Color.WHITE, Color(.45,.65,1.2), Color(1.3,.95,.35), Color(1.4,.35,.35)][elite], .45)
		if "colosso" in e.afx:
			e.esc *= 1.3
			e.mx *= 1.7
		if "veloz" in e.afx:
			e.vel *= 1.45
		e.nome = "%s %s" % [e.nome, MD.ELITE[e.afx[0]]] if elite == 1 else "%s, %s" % [MD.NOMES_A.pick_random(), MD.NOMES_B.pick_random()]
	if j.fen.size() > 0:
		e.mx *= 1.0 + j.fen.n * .10
		e.dano *= 1.0 + j.fen.n * .04
	e.hp = e.mx
	e.r = .5 * e.esc * (1.4 if e.mod in ["golem","serpente","aranha"] else 1.0)
	ini.append(e)
	return e
func chefe(d: Array, p: Vector2, nv: int, pat: Array, falas := []) -> Inim:
	var e := cria([d[0], d[2], "chefe", 2.1 if d[2] != "golem" else 1.9, d[4], d[3], 1.0, 1.0, 4.4], p, nv, 0, "chefe")
	e.chefe = true
	e.mx = G.vida_monstro(nv) * 220.0
	e.hp = e.mx
	e.dano = G.dano_monstro(nv) * 1.25
	e.pat = pat
	e.falas = falas
	e.xpk = 140
	e.elite = 3
	e.acor = true
	e.esc = 2.1
	e.r = 1.3
	return e
func bando(b: int, p: Vector2, n: int, nv: int, elite := 0, grupo := "") -> Array:
	var o := []
	var L: Array = MD.B[b].ini
	var k := randi() % L.size()
	var k2 := randi() % L.size()
	for i in n:
		var q := p
		for z in 8:
			q = p + Vector2(randfn(0, 1), randfn(0, 1)) * (1.6 + n * .28)
			if not mundo.duro(q):
				break
		if mundo.duro(q):
			continue
		var d: Array = L[k] if i % 3 != 2 else L[k2]
		if i == 0 and elite > 0 :
			o.append(cria(d, q, nv, elite, grupo))
		else:
			o.append(cria(d, q, nv, 0, grupo))
	return o
func perto(p: Vector2, r: float, cone := -1.0, dirc := 0.0) -> Array[Inim]:
	var o: Array[Inim] = []
	for e in ini:
		if e.morto > 0.0:
			continue
		var d := e.p - p
		var s := r + e.r
		if d.x * d.x + d.y * d.y < s * s and (cone < 0 or cone >= PI or d.length() < e.r + .5 or absf(angle_difference(dirc, atan2(d.x, d.y))) < cone + e.r / maxf(1.0, d.length())):
			o.append(e)
	return o
func proximo(p: Vector2, r: float, fora := []) -> Inim:
	var m := r * r
	var o: Inim = null
	for e in ini:
		if e.morto <= 0.0:
			var d := e.p.distance_squared_to(p) - e.r * e.r
			if d < m and not e in fora:
				m = d
				o = e
	return o
# ---------------------------------------------------------------- dano do jogador
## o: exec, crit, vamp, explode, silencioso, servo
func fere(e: Inim, mult: float, el: String, o := {}) -> void:
	if e.morto > 0.0:
		return
	var st := G.st
	var d: float = st.base * mult * G.mult_el(el) * randf_range(.9, 1.1)
	if o.get("srv", false):
		d *= 1.0 + st.servo
	else:
		d *= jog.mult()
	var cr: bool = randf() < st.crit + o.get("cruel", 0.0)
	if cr:
		d *= 1.0 + st.critd
	if o.get("exec", false) and e.hp < e.mx * .35:
		d *= 2.0
	if e.vuln > 0:
		d *= 1.25
	if e.quebra > 0 and el == "fisico":
		d *= 1.25
	if "escudo" in e.afx:
		d *= .6
	aplica(e, d, el, cr, o)
	acertos += 1
	if o.get("dot", false):
		return
	if st.leech > 0:
		jog.cura(minf(d, e.mx) * st.leech * .35 + 0.0, true)
	if o.get("vamp", false):
		jog.cura(st.hpmax * .015, true)
	if el == "sangue":
		jog.cura(st.hpmax * .003, true)
	if "espinho" in e.afx:
		jog.sofre(e.dano * .12, e.el, null, true)
	if cr and G.tem("tempo"):
		jog.reduz(.3)
	if G.tem("veneno"):
		dot(e, "veneno", d * .25)
	if G.tem("cadeia") and randf() < .2 and not o.get("sub", false):
		cadeia(e.p, 3, 7.0, .7, "raio", {sub = true}, e)
	if G.tem("meteoro") and acertos % 8 == 0 and not o.get("sub", false):
		alvo(e.p, 3.0, .5, 2.6, "fogo", {sub = true})
	if G.tem("juizo") and e.hp < e.mx * (.04 if e.chefe or e.elite > 1 else .15):
		aplica(e, e.hp + 1, "sagrado", true, {})
	status(e, el, d)
func aplica(e: Inim, d: float, el: String, cr: bool, o: Dictionary) -> void:
	total += d
	e.hp -= d
	e.clar = maxf(e.clar, .14 if e.chefe else .42)
	e.acor = true
	e.acum += d
	if e.hx <= (.16 if cr else 0.0) or e.hp <= 0:
		fx.num(e.pos3(mundo, 2.0), fmt(e.acum), Classes.EL[el].c.lerp(Color.WHITE, .35), 1.5 if cr else 1.0)
		e.acum = 0.0
		e.hx = .28
	if not o.get("dot", false):
		fx.estouro(e.pos3(mundo, 1.1), Classes.EL[el].c, 9 if cr else 4, 5, .11, .4)
		Som.toca("crit" if cr else "hit", -4 if cr else -9)
		if cr:
			palco.tremor = maxf(palco.tremor, .22)
	for x in ini:
		if not x.acor and x.p.distance_squared_to(e.p) < 90.0:
			x.acor = true
	if e.hp <= 0:
		morre(e, o)
func status(e: Inim, el: String, d: float) -> void:
	var k := .35 if e.chefe else 1.0
	var ct: float = 1.0 + G.st.ctrl
	match el:
		"fogo":
			dot(e, el, d * .30)
		"veneno":
			dot(e, el, d * .22)
		"sangue":
			dot(e, el, d * .28)
		"gelo":
			e.lento = 2.0
			if randf() < .13 * ct * k:
				e.gelado = 1.3
				fx.estouro(e.pos3(mundo, .8), Color(.7,.9,1), 8, 3, .14)
		"raio":
			if randf() < .25:
				cadeia(e.p, 1, 6.0, .35, "raio", {sub = true, dot = true}, e)
		"arcano":
			e.vuln = 4.0
		"sagrado":
			if randf() < .15 * k * ct:
				e.tonto = .9
		"vazio":
			if not e.chefe:
				e.emp += (jog.p - e.p).normalized() * 1.2
		"alma":
			e.fraco = 3.0
		"fisico":
			e.quebra = 3.0
func dot(e: Inim, el: String, v: float) -> void:
	e.dots[el] = [minf(e.dots.get(el, [0, 0])[0] * .8 + v, v * 6.0), 3.0]
func empurra(e: Inim, de: Vector2, f: float) -> void:
	if not e.chefe:
		e.emp += (e.p - de).normalized() * f / maxf(.7, e.esc)
func morre(e: Inim, o: Dictionary) -> void:
	e.morto = .001
	e.hp = 0
	fx.some(e.marca)
	if e.lado == 1:
		return
	var ps := e.pos3(mundo, 1.0)
	var c: Color = Classes.EL[e.el].c
	fx.estouro(ps, c, 14 if e.elite == 0 else 40, 6, .15, .7)
	fx.fumaca(ps, Color(.05,.04,.05), 3, .8)
	part_alma(e)
	G.S.abates += 1
	if G.S.nv < e.nv + 60:
		G.ganha_xp(G.xp_monstro(e.nv) * e.xpk * j.xp_mult())
	jog.esp = minf(G.st.espmax, jog.esp + 2 + G.st.espmorte)
	if G.tem("explode") or o.get("explode", false):
		fx.explode(e.p, 3.2, c, .7)
		for x in perto(e.p, 3.2):
			if randf() < .9:
				fere(x, 1.1, e.el, {sub = true, dot = true})
	if G.tem("almas"):
		dispara(e.p, randf() * TAU, 11, 1.4, "alma", "orbe", {hom = 1, sub = true, vida = 2.5})
	if G.tem("furia"):
		jog.furia = 8.0
		jog.fpil = mini(50, jog.fpil + 1)
	if "explode" in e.afx:
		atr.append({p = e.p, r = 4.0, t = 1.0, dano = e.dano * 1.6, el = "fogo", m = fx.marca(2, e.p, 4.0, 1.0, Color(1,.35,.1))})
	if "divide" in e.afx:
		for i in 3:
			var n := cria([e.nome.get_slice(" ", 0), e.mod, "corpo", e.esc * .55, e.cor, e.el, .8, .7, e.vel * 1.2], e.p + Vector2(randfn(0,1), randfn(0,1)), e.nv, 0, e.grupo)
			n.acor = true
	if e.elite > 0 or e.chefe:
		palco.tremor = .5
		Som.toca("boom", -4)
	if e.chefe:
		palco.clar = .5
		Engine.time_scale = .25
		get_tree().create_timer(.9, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
		Som.toca("morte")
	j.abateu(e)
	larga(e)
func part_alma(e: Inim) -> void:
	for i in 3:
		fx.part(e.pos3(mundo, .8) + Vector3(randfn(0,.3), 0, randfn(0,.3)), Vector3(randfn(0,.3), 1.6, randfn(0,.3)), 1.6, .16, .02, Color(.6,.85,1,1), 0, .6, .4, 1.2)
func larga(e: Inim) -> void:
	var so: float = 1.0 + G.st.sorte
	var n := 0
	if randf() < .22 * (1 + e.elite):
		itens.append({t = "ouro", p = e.p, q = int((3 + pow(e.nv, 1.15) * randf_range(.6, 1.6)) * (1 + e.elite * 2) * (1.0 + G.st.ouro)) + 1, v = 0.0, d = _solta(e.p)})
	if randf() < .035 * (1 + e.elite * 3):
		itens.append({t = "pocao", p = e.p, v = 0.0, d = _solta(e.p)})
	n = 1 if randf() < .085 else 0
	n += [0, 1, 2, 4][e.elite]
	if e.chefe:
		n = 7
	for i in n:
		var x := randf() / so
		var bo := [1.0, 2.2, 4.0, 7.0][e.elite] as float
		var ra := 5 if x < .00035 * bo else 4 if x < .0045 * bo else 3 if x < .028 * bo else 2 if x < .14 * bo else 1 if x < .5 * bo else 0
		if e.chefe and i == 0:
			ra = maxi(ra, 4)
		solta_item(Itens.gera(maxi(1, e.nv + randi_range(-1, 2)), ra), e.p)
func _solta(p: Vector2) -> Vector2:
	for z in 6:
		var q := p + Vector2(randfn(0, 1), randfn(0, 1)) * 1.3
		if not mundo.duro(q):
			return q
	return p
func solta_item(it: Dictionary, p: Vector2) -> void:
	itens.append({t = "item", it = it, p = p, v = 0.0, d = _solta(p)})
	if it.r >= 4:
		Som.toca("lendario", 2)
		fx.marca(0, p, 5, 1.0, Itens.RAR[it.r][1], 2.5)
		fx.luz(Vector3(p.x, 2, p.y), Itens.RAR[it.r][1], 8, 1.0)
# ---------------------------------------------------------------- formas de ataque
func explosao(p: Vector2, r: float, mult: float, el: String, o := {}) -> void:
	fx.explode(p, r, Classes.EL[el].c)
	Som.toca("boom" if el in ["fogo","fisico"] else Classes.EL[el].s, -5)
	palco.tremor = maxf(palco.tremor, .25 + r * .03)
	for e in perto(p, r):
		fere(e, mult, el, o)
		empurra(e, p, o.get("k", 3.0))
		if o.has("at"):
			e.tonto = o.at * (.3 if e.chefe else 1.0)
func dispara(p: Vector2, ang: float, sp: float, mult: float, el: String, m: String, o := {}) -> void:
	if proj.size() < 150:
		proj.append({p = p, v = Vector2(sin(ang), cos(ang)) * sp, m = m, mult = mult, el = el, o = o, t = o.get("vida", 1.1 if sp > 20 else 1.6), pi = o.get("pi", 0) + o.get("ch", 0), ja = [], ini = false, h = 1.1, sp = sp, ida = true, t0 = 0.0})
func tiro_ini(e: Inim, ang: float, sp: float, mult: float, m := "orbe") -> void:
	if proj.size() < 190:
		proj.append({p = e.p + Vector2(sin(ang), cos(ang)) * e.r, v = Vector2(sin(ang), cos(ang)) * sp, m = m, mult = e.dano * mult, el = e.el, o = {}, t = 3.2, pi = 0, ja = [], ini = true, h = 1.0, sp = sp, t0 = 0.0, nv = e.nv, src = e})
func cadeia(p: Vector2, n: int, r: float, mult: float, el: String, o := {}, de: Inim = null) -> void:
	var ja := [de] if de else []
	var a := Vector3(p.x, mundo.altura(p) + 1.2, p.y)
	for i in n:
		var e := proximo(p, r, ja)
		if e == null:
			break
		ja.append(e)
		var b := e.pos3(mundo, 1.1)
		fx.relampago(a, b, Classes.EL[el].c, .12)
		fere(e, mult, el, o)
		if o.get("cura", 0):
			jog.cura(G.st.hpmax * .02)
		p = e.p
		a = b
	if n > 1:
		Som.toca("raio", -6)
func alvo(p: Vector2, r: float, at: float, mult: float, el: String, o := {}) -> void:
	atr.append({p = p, r = r, t = at, mult = mult, el = el, o = o, jog = true, m = fx.marca(1, p, r, at + .05, Classes.EL[el].c, .9), t0 = at})
func zona(p: Vector2, r: float, dur: float, mult: float, el: String, o := {}) -> void:
	zonas.append({p = p, r = r, t = dur, k = 0.0, mult = mult, el = el, o = o})
	fx.marca(6, p, r, dur, Classes.EL[el].c, 1.0)
func invoca(d: Dictionary, mult: float, el: String, n: int) -> void:
	var lim := 14
	for i in n:
		if srv.filter(func(x): return x.vivo()).size() >= lim:
			for x in srv:
				if x.vivo():
					x.morto = .001
					break
		var e := Inim.new()
		e.lado = 1
		e.mod = d.m
		e.ia = "corpo"
		e.esc = {"golem":1.15,"ent":1.3,"esqueleto":.95}.get(d.m, 1.0)
		e.cor = Color(.8,.8,.8).lerp(Classes.EL[el].c, .45)
		e.el = el
		e.mx = G.st.hpmax * .5 * (1 + G.st.servo * .4)
		e.hp = e.mx
		e.dano = mult
		e.vel = 7.0
		e.dur = d.t
		e.p = _solta(jog.p + Vector2(randfn(0,1), randfn(0,1)))
		e.r = .4
		srv.append(e)
		fx.marca(1, e.p, 1.3, .7, Classes.EL[el].c)
		fx.estouro(e.pos3(mundo, .2), Classes.EL[el].c, 14, 4)
	Som.toca("invoca")
# ---------------------------------------------------------------- habilidades
func usa(id: String, mira: Vector2, ang: float, gratis := false, forca := 1.0, el_f := "") -> bool:
	var h := G.hab(id)
	var d: Dictionary = h[5]
	var rk: int = maxi(1, G.rk(id))
	var ru: Array = G.S.ru.get(id, [])
	var el: String = el_f if el_f != "" else G.hab_el(id)
	if "trans" in ru and G.S.c2 >= 0:
		var o2 := int(id.split(":")[0])
		el = Classes.C[G.S.c2 if o2 == G.S.c1 else G.S.c1].el
	var cus: float = h[3] * (1.0 + rk * .002)
	if "gratis" in ru:
		cus = 0.0
	if "brutal" in ru:
		cus *= 1.5
	if "veloz" in ru:
		cus *= .65
	if not gratis:
		if jog.cds.get(id, 0.0) > 0:
			return false
		if G.tem("pacto"):
			jog.hp = maxf(1.0, jog.hp - cus * .0035 * G.st.hpmax)
		elif jog.esp < cus:
			return false
		else:
			jog.esp -= cus
		jog.cds[id] = maxf(.32 / (1.0 + G.st.vatq), h[4] * (1.0 - G.st.cdr) * (.65 if "veloz" in ru else 1.0))
		jog.cdm[id] = jog.cds[id]
	var mu: float = h[2] * (1.0 + (rk - 1) * .04) * forca * (1.7 if "brutal" in ru else 1.0) * (.85 if "gratis" in ru else 1.0) * (1.45 if G.tem("pacto") else 1.0)
	var ar: float = (1.0 + G.st.area) * (1.4 if "amplo" in ru else 1.0)
	var ex := (2 if "multi" in ru else 0)
	var pj := ex + (2 if G.tem("gemeo") else 0)
	var o := {exec = "exec" in ru or d.has("ex") and h[1] == "alvo", cruel = .25 if "cruel" in ru else 0.0, vamp = "vamp" in ru, explode = "explode" in ru}
	var c: Color = Classes.EL[el].c
	var p := jog.p
	var dv := Vector2(sin(ang), cos(ang))
	var r: float = d.get("r", 3.0) * ar
	for k in ["k", "at", "cura"]:
		if d.has(k):
			o[k] = d[k]
	if "puxa" in ru:
		for e in perto(p + dv * 3.0, 8.0):
			empurra(e, e.p * 2 - (p + dv * 2.5), 7)
	match h[1]:
		"arco":
			for q in (2 if d.has("x2") else 1) + ex / 2:
				atr.append({t = .10 + q * .13, corte = [r, d.a * .5, mu / (1.5 if d.has("x2") else 1.0), el, o, q % 2 == 1], ang = ang})
			jog.golpe(1 if d.a < 3 else 6)
			Som.toca("corte2", -4)
		"giro":
			jog.giro = [d.t, 0.0, r, mu, el, o]
			if d.has("inv"):
				jog.inv = d.t
		"proj":
			var n: int = d.n + pj
			var esp: float = d.get("esp", .18 if n > 1 else 0.0) * (1.0 + pj * .12)
			if n > 1 and esp < .16:
				esp = .16
			for i in n:
				var a := ang + (0.0 if n == 1 else lerpf(-esp, esp, i / float(n - 1)) * .5)
				var q := o.duplicate()
				for k in ["pi", "hom", "ch", "volta"]:
					if d.has(k):
						q[k] = d[k]
				if d.has("ex"):
					q.ex = d.ex * ar
				dispara(p + dv * .7, a, d.sp, mu, el, d.get("m", "orbe"), q)
			jog.golpe(4 if G.st.tw in ["arco","besta","pistolas","bacamarte","canhao"] else 5)
			Som.toca("tiro" if d.get("m", "") == "bala" else "arco" if d.get("m", "") == "flecha" else Classes.EL[el].s, -5)
		"bomba":
			for i in 1 + pj:
				atr.append({t = .42, bomba = p, p = mira + Vector2(randfn(0,1), randfn(0,1)) * (0.0 if i == 0 else 1.8), r = r, mult = mu, el = el, o = o, jog = true, t0 = .42})
			jog.golpe(5)
			Som.toca("corte2", -6)
		"nova":
			if d.has("pux"):
				for e in perto(p, r * 1.4):
					empurra(e, e.p * 2 - p, 12)
			for q in 1 + ex / 2:
				atr.append({t = .12 + q * .28, p = p, r = r, mult = mu, el = el, o = o, jog = true, seg = true, t0 = 1.0})
			jog.golpe(2)
		"alvo":
			var n: int = d.get("n", 1) + (ex if not d.has("n") else ex * 2)
			for i in n:
				var q = mira if n == 1 or (i == 0 and not d.has("n")) else mira + Vector2(randfn(0,1), randfn(0,1)) * d.get("esp", 3.0) * .5
				alvo(q, r, d.at + i * (.12 if n > 1 else 0.0), mu, el, o)
			jog.golpe(5)
		"zona":
			for i in 1 + ex / 2:
				var oz := o.duplicate()
				for k in ["pux", "pren"]:
					if d.has(k):
						oz[k] = 1
				zona(mira if d.has("pux") or i > 0 else (mira if mira.distance_to(p) < 11 else p + dv * 9), r, d.t, mu, el, oz)
			jog.golpe(5)
			Som.toca(Classes.EL[el].s, -3)
		"investida":
			var L: float = d.r * (1.0 + G.st.area * .3)
			jog.investe(dv, L, d.has("tp"), mu, el, o, d.has("rastro"))
			if d.has("inv"):
				jog.inv = .5
			for i in d.get("tiro", 0):
				var a = ang + PI + TAU * i / float(d.tiro) * .5 - PI * .25
				dispara(p, ang + (i - d.tiro * .5) * .16, 26, mu * .5, el, "bala" if G.S.c1 == 9 else "flecha", o)
		"salto":
			jog.salta(p + (mira - p).limit_length(d.d), r, mu, el, o)
		"cadeia":
			jog.golpe(5)
			cadeia(p, d.j + ex * 2, d.r * ar, mu, el, o)
		"feixe":
			var L: float = d.l * ar
			var w: float = d.w * ar
			for q in 1 + ex / 2:
				var a := ang + (q * .35 * (1 if q % 2 else -1))
				var v := Vector2(sin(a), cos(a))
				fx.marca(4, p, L * .5, .32, c, 2.0, a, w * .5)
				var a3 := Vector3(p.x, mundo.altura(p) + 1.1, p.y)
				var b3 := a3 + Vector3(v.x, 0, v.y) * L
				fx.seg(a3, b3, c, w * .5, .35, 2.4)
				fx.seg(a3, b3, Color.WHITE, w * .16, .25, 2.0)
				for z in 5:
					fx.estouro(a3.lerp(b3, z / 4.0), c, 5, 4)
					fx.luz(a3.lerp(b3, .5), c, 7, .35, 10)
				for e in perto(p + v * L * .5, L * .6):
					var rel := e.p - p
					var fr := rel.dot(v)
					if fr > -.5 and fr < L + e.r and absf(rel.dot(Vector2(v.y, -v.x))) < w * .5 + e.r:
						fere(e, mu, el, o)
			jog.golpe(3)
			Som.toca(Classes.EL[el].s)
			palco.tremor = maxf(palco.tremor, .3)
		"invoca":
			invoca(d, mu * .75, el, d.n + ex + (2 if G.tem("legiao") else 0))
			jog.golpe(5)
		"orbita":
			jog.orbs = {n = d.n + ex, t = d.t, r = r, mult = mu, el = el, o = o}
			Som.toca(Classes.EL[el].s)
		"mina":
			for i in d.n + ex:
				var a = TAU * i / d.n
				var q := mira + Vector2(sin(a), cos(a)) * 2.4 * (1 if i > 0 else 0)
				zonas.append({p = q, r = d.r * ar, t = 14.0, k = 0.0, mult = mu, el = el, o = o, mina = true, m = fx.marca(1, q, .8, 14, c)})
		"totem":
			srv.append(_totem(mira if mira.distance_to(p) < 10 else p + dv * 5, d, mu, el, o))
			if ex:
				srv.append(_totem(p - dv * 2, d, mu, el, o))
		"furia":
			if d.has("vidac"):
				jog.hp = maxf(1, jog.hp * (1.0 - d.vidac))
			jog.buffs[id] = [d.t * (1.4 if "amplo" in ru else 1.0), d.b, 1.0 + (rk - 1) * .012]
			fx.anel(p, 3.5, c, 2.0)
			fx.estouro(Vector3(p.x, mundo.altura(p) + .5, p.y), c, 26, 5, .16, .9, 0, 3)
			fx.luz(jog.global_position + Vector3.UP, c, 8, .6)
			Som.toca("sagrado")
			jog.golpe(2)
	if not gratis and (("eco" in ru and randf() < .35) or (G.tem("eco") and randf() < .2)):
		fila_eco.append([.28, id, mira, ang])
	return true
func _totem(p: Vector2, d: Dictionary, mu: float, el: String, o: Dictionary) -> Inim:
	var e := Inim.new()
	e.lado = 1
	e.mod = "totem"
	e.ia = "torre"
	e.p = p
	e.dur = d.t
	e.mx = 1e30
	e.hp = 1e30
	e.el = el
	e.dano = mu
	e.at2 = d.cad
	e.cor = Classes.EL[el].c
	e.pat = [d, o]
	e.r = .5
	fx.marca(1, p, 1.6, d.t, e.cor, .7)
	Som.toca("invoca")
	return e
## fusao suprema: a forma de uma classe com o elemento da outra, duas vezes
func fusao(mira: Vector2, ang: float) -> void:
	var a: int = G.S.c1
	var b: int = G.S.c2
	var ea: String = Classes.C[a].el
	var eb: String = Classes.C[b].el
	var f: float = 1.7 + G.S.nv * .0002
	palco.tremor = .8
	palco.clar = .22
	Som.toca("sino", 2)
	Som.toca("boom", -2)
	jog.inv = 1.0
	jog.golpe(2)
	fx.marca(1, jog.p, 9, 1.4, Classes.EL[ea].c, 1.6)
	fx.marca(1, jog.p, 6.5, 1.4, Classes.EL[eb].c, 1.6)
	j.hud.titulo(G.nome_classe(), "Fusão Suprema")
	var sup := {"arco":0,"nova":1,"alvo":2,"zona":2,"feixe":2,"orbita":1,"giro":1,"proj":1,"cadeia":1,"invoca":0,"salto":1,"mina":1,"totem":0,"bomba":0,"investida":0,"furia":0}
	for par in [[a, eb], [b, ea]]:
		var k := 5
		var m := -1
		for i in 6:
			var h: Array = Classes.C[par[0]].h[i]
			var v: int = sup[h[1]] * 100 + int(h[2] * 10)
			if h[2] > 0 and v > m:
				m = v
				k = i
		usa("%d:%d" % [par[0], k], mira, ang, true, f, par[1])
	for i in 10:
		alvo(jog.p + Vector2(randfn(0,1), randfn(0,1)) * 5.5, 2.6, .5 + i * .13, f * 1.6, ea if i % 2 else eb, {})
	explosao(jog.p, 8.0, f * 2.0, eb, {k = 12.0})
# ---------------------------------------------------------------- laco
func _physics_process(dt: float) -> void:
	if not jogando or jog == null:
		return
	ati = ini.filter(func(x): return x.p.distance_squared_to(jog.p) < 1500.0)
	t += dt
	_projeteis(dt)
	_areas(dt)
	_zonas(dt)
	_itens(dt)
	for i in range(ini.size() - 1, -1, -1):
		var e := ini[i]
		if e.morto > 0:
			e.morto += dt * .95
			if e.morto >= 1.0:
				ini.remove_at(i)
		elif e.p.distance_squared_to(jog.p) > 110.0 * 110.0 and e.grupo != "chefe":
			ini.remove_at(i)
		else:
			_vive(e, dt)
	for i in range(srv.size() - 1, -1, -1):
		var e := srv[i]
		e.dur -= dt
		if e.morto > 0:
			e.morto += dt * 1.3
			if e.morto >= 1.0:
				srv.remove_at(i)
		elif e.dur <= 0:
			e.morto = .001
		else:
			_servo(e, dt)
	for i in range(fila_eco.size() - 1, -1, -1):
		var q: Array = fila_eco[i]
		q[0] -= dt
		if q[0] <= 0:
			fila_eco.remove_at(i)
			usa(q[1], q[2], q[3], true, .8)
func _projeteis(dt: float) -> void:
	var cnt := {}
	for k in pms:
		cnt[k] = 0
	for i in range(proj.size() - 1, -1, -1):
		var q: Dictionary = proj[i]
		q.t -= dt
		q.t0 += dt
		var o: Dictionary = q.o
		if o.has("hom") and q.t0 > .12:
			var e := proximo(q.p, 9.0, q.ja)
			if e:
				q.v = q.v.lerp((e.p - q.p).normalized() * q.sp, 1.0 - exp(-dt * 7.0))
		if o.has("volta") and q.ida and q.t < .75:
			q.ida = false
			q.ja.clear()
		if o.has("volta") and not q.ida:
			q.v = (jog.p - q.p).normalized() * q.sp * 1.2
			q.t = .5
			if q.p.distance_to(jog.p) < 1.0:
				q.t = -1
		q.p += q.v * dt
		var fim: bool = q.t <= 0
		var c: Color = Classes.EL[q.el].c
		if not fim and mundo.duro(q.p) and not o.has("volta"):
			fim = true
		if q.ini:
			if q.p.distance_squared_to(jog.p) < .55:
				fim = true
				jog.sofre(q.mult, q.el, q.src)
			else:
				for s in srv:
					if s.vivo() and s.ia != "torre" and q.p.distance_squared_to(s.p) < .6:
						fim = true
						s.hp -= q.mult
						break
		elif not fim:
			for e in ini:
				if e.morto > 0 or e in q.ja:
					continue
				var s := e.r + .38
				if e.p.distance_squared_to(q.p) < s * s:
					q.ja.append(e)
					if o.has("ex"):
						fim = true
						break
					fere(e, q.mult, q.el, o)
					q.pi -= 1
					if q.pi < 0:
						fim = true
						break
					if o.has("ch"):
						var x := proximo(e.p, 9.0, q.ja)
						if x:
							q.v = (x.p - q.p).normalized() * q.sp
							q.t = 1.0
						else:
							fim = true
					break
		if fim:
			if o.has("ex") and not q.ini:
				explosao(q.p, o.ex, q.mult, q.el, o)
			else:
				fx.estouro(Vector3(q.p.x, mundo.altura(q.p) + 1, q.p.y), c, 5, 3, .1, .3)
			proj.remove_at(i)
			continue
		var n: int = cnt[q.m]
		if n < 80:
			var y = mundo.altura(q.p) + q.h
			var ps := Vector3(q.p.x, y, q.p.y)
			var B := Basis(Vector3.UP, atan2(q.v.x, q.v.y))
			if q.m == "lamina":
				B = B * Basis(Vector3.UP, t * 22)
			if q.m == "bomba":
				B = B * Basis(Vector3.RIGHT, t * 9)
			var mm: MultiMesh = pms[q.m].multimesh
			mm.set_instance_transform(n, Transform3D(B.scaled(Vector3.ONE * (1.25 if q.ini else 1.0)), ps))
			mm.set_instance_color(n, Color(c.r, c.g, c.b, 1))
			mm.set_instance_custom_data(n, Color(0,0,0,0))
			cnt[q.m] = n + 1
			if randf() < dt * (45 if q.m == "orbe" else 26) * fx.dens:
				fx.part(ps, Vector3(randfn(0,.4), randfn(0,.4), randfn(0,.4)), .35, .20 if q.m == "orbe" else .11, .02, Color(c, 1), 0, 0, 1, 1.8)
	for k in pms:
		pms[k].multimesh.visible_instance_count = cnt[k]
func _areas(dt: float) -> void:
	var nb: int = pms.bomba.multimesh.visible_instance_count
	for i in range(atr.size() - 1, -1, -1):
		var a: Dictionary = atr[i]
		a.t -= dt
		if a.has("bomba"):
			var k := 1.0 - clampf(a.t / a.t0, 0, 1)
			var q: Vector2 = a.bomba.lerp(a.p, k)
			if nb < 80:
				pms.bomba.multimesh.set_instance_transform(nb, Transform3D(Basis(Vector3(1,.3,0).normalized(), t * 12), Vector3(q.x, mundo.altura(q) + 1.2 + sin(k * PI) * 2.6 - k, q.y)))
				pms.bomba.multimesh.set_instance_color(nb, Color(Classes.EL[a.el].c, 1))
				nb += 1
				pms.bomba.multimesh.visible_instance_count = nb
		if a.t > 0:
			continue
		atr.remove_at(i)
		if a.has("corte"):
			var c: Array = a.corte
			fx.corte(jog, jog.position, a.ang, c[0] * 1.08, clampf(c[1], .5, 3.1), Classes.EL[c[3]].c, c[5])
			for e in perto(jog.p, c[0], c[1], a.ang):
				fere(e, c[2], c[3], c[4])
				empurra(e, jog.p, c[4].get("k", 1.6))
				if c[4].has("at"):
					e.tonto = c[4].at
		elif a.get("jog", false):
			if not a.has("bomba") and not a.has("seg"):
				var o3 := Vector3(a.p.x, mundo.altura(a.p), a.p.y)
				var c: Color = Classes.EL[a.el].c
				fx.seg(o3 + Vector3(-1.5, 13, -.6), o3, c, .35 + a.r * .10, .28, 2.6)
				fx.seg(o3 + Vector3(-1.5, 13, -.6), o3, Color.WHITE, .12 + a.r * .03, .22, 2.0)
			explosao(a.p, a.r, a.mult, a.el, a.o)
		else:
			fx.explode(a.p, a.r, Classes.EL[a.el].c, .8)
			palco.tremor = maxf(palco.tremor, .3)
			Som.toca("boom", -7)
			if jog.p.distance_to(a.p) < a.r + .3:
				jog.sofre(a.dano, a.el, null)
			for s in srv:
				if s.ia != "torre" and s.p.distance_to(a.p) < a.r:
					s.hp -= a.dano
func _zonas(dt: float) -> void:
	for i in range(zonas.size() - 1, -1, -1):
		var z: Dictionary = zonas[i]
		z.t -= dt
		z.k -= dt
		var c: Color = Classes.EL[z.el].c
		if z.get("mina", false):
			if perto(z.p, 1.0).size() > 0 or z.t <= 0:
				fx.some(z.m)
				explosao(z.p, z.r, z.mult, z.el, z.o)
				zonas.remove_at(i)
			continue
		if z.t <= 0:
			zonas.remove_at(i)
			continue
		if randf() < dt * 14 * fx.dens:
			var a := randf() * TAU
			var q: Vector2 = z.p + Vector2(sin(a), cos(a)) * z.r * sqrt(randf())
			fx.part(Vector3(q.x, mundo.altura(q) + .1, q.y), Vector3(0, randf_range(.8, 2.4), 0), .9, .20, .03, Color(c, 1), 0, .5, .6, 1.8)
		if z.get("ini", false):
			if z.k <= 0:
				z.k = .4
				if jog.p.distance_to(z.p) < z.r:
					jog.sofre(z.mult, z.el, null, true)
			continue
		if z.o.has("pux"):
			for e in perto(z.p, z.r * 1.3):
				if not e.chefe:
					e.p = mundo.move(e.p, (z.p - e.p).limit_length(1.0) * dt * 4.5, .3, false)
		if z.k <= 0:
			z.k = .4
			var o: Dictionary = z.o.duplicate()
			o.dot = true
			for e in perto(z.p, z.r):
				fere(e, z.mult * .5, z.el, o)
				if z.o.has("pren"):
					e.preso = .5
			if z.o.has("cura") and jog.p.distance_to(z.p) < z.r:
				jog.cura(G.st.hpmax * .02)
func _itens(dt: float) -> void:
	var n := 0
	for i in range(itens.size() - 1, -1, -1):
		var x: Dictionary = itens[i]
		x.v += dt
		var q: Vector2 = x.p.lerp(x.d, minf(1, x.v * 2.2))
		var d := q.distance_to(jog.p)
		if x.v > .5 and d < (3.2 if x.t != "item" else 1.9):
			if x.t == "ouro":
				G.S.ouro += x.q
				fx.num(Vector3(q.x, 1.5, q.y), "+" + fmt(x.q), Color(1,.85,.35), .9)
				Som.toca("ouro", -8)
				itens.remove_at(i)
				continue
			if x.t == "pocao":
				G.S.po = mini(30, G.S.po + 1)
				fx.num(Vector3(q.x, 1.5, q.y), "+1 poção", Color(1,.4,.45), .9)
				Som.toca("item", -8)
				itens.remove_at(i)
				continue
			if j.pega(x.it):
				itens.remove_at(i)
				continue
		if x.v > 150:
			itens.remove_at(i)
			continue
		if n < 60:
			var c: Color = Itens.RAR[x.it.r][1] if x.t == "item" else Color(1,.78,.25) if x.t == "ouro" else Color(1,.2,.25)
			var alt: float = [.15, .35, .7, .9, 1.4, 1.8][x.it.r] if x.t == "item" else .06
			var ps := Vector3(q.x, mundo.altura(q) + sin(minf(1, x.v * 2.2) * PI) * 1.2 + .02, q.y)
			im.multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, t * .8) * Basis.from_scale(Vector3(1, alt if x.t == "item" and x.it.r > 1 else .5, 1)), ps))
			im.multimesh.set_instance_color(n, Color(c.r, c.g, c.b, 1.4 if x.t == "item" else .8))
			im.multimesh.set_instance_custom_data(n, Color(0,0,0,0))
			n += 1
	im.multimesh.visible_instance_count = n
func _dots(e: Inim, dt: float) -> bool:
	for k in e.dots.keys():
		var d: Array = e.dots[k]
		d[1] -= dt
		aplica_dot(e, d[0] * dt / 1.5, k)
		if e.morto > 0:
			return true
		if d[1] <= 0:
			e.dots.erase(k)
	return false
func aplica_dot(e: Inim, v: float, el: String) -> void:
	total += v
	e.hp -= v
	e.acum += v
	if e.hx <= -.35:
		fx.num(e.pos3(mundo, 1.8), fmt(e.acum), Classes.EL[el].c, .75)
		e.acum = 0
		e.hx = .2
	if randf() < .06:
		fx.part(e.pos3(mundo, randf_range(.3, 1.6)), Vector3(randfn(0,.3), 1.4, randfn(0,.3)), .5, .15, .02, Color(Classes.EL[el].c, 1), 0, 0, 1, 1.8)
	if e.hp <= 0:
		morre(e, {})
func _vive(e: Inim, dt: float) -> void:
	var dj := e.p.distance_to(jog.p)
	if dj > 46 and not e.chefe:
		return
	e.clar = maxf(0, e.clar - dt * 7)
	e.hx -= dt
	for k in ["lento","gelado","tonto","preso","fraco","vuln","quebra"]:
		if e.get(k) > 0:
			e.set(k, e.get(k) - dt)
	if e.dots.size() > 0 and _dots(e, dt):
		return
	if e.emp.length_squared() > .01:
		e.p = mundo.move(e.p, e.emp * dt * 3.0, .3, false)
		e.emp *= exp(-dt * 6.0)
	if e.gt > 0:
		e.gol += dt * 1.7
		if e.gol >= 1.0:
			e.gt = 0
			e.gol = 0.0
	if "regenera" in e.afx:
		e.hp = minf(e.mx, e.hp + e.mx * .02 * dt)
	if e.gelado > 0 or e.tonto > 0:
		e.mv = 0
		return
	if not e.acor:
		if dj < 13.5 and jog.vivo:
			e.acor = true
		else:
			e.t -= dt
			if e.t <= 0:
				e.t = randf_range(2, 5)
				e.dir = Vector2(randfn(0,1), randfn(0,1)).normalized() if randf() < .5 else Vector2.ZERO
			if e.casa.distance_to(e.p) > 6:
				e.dir = (e.casa - e.p).normalized()
			_anda(e, e.dir, .25, dt)
			return
	if dj > 38 and not e.chefe and e.grupo == "":
		e.acor = false
		return
	var al := jog.p
	var od := dj
	if e.alvo == null or randf() < dt:
		e.alvo = _alvo_de(e)
	if e.alvo is Inim and e.alvo.vivo():
		al = e.alvo.p
		od = e.p.distance_to(al)
	else:
		e.alvo = null
	if not jog.vivo:
		_anda(e, (e.casa - e.p).limit_length(1), .4, dt)
		return
	if e.elite > 0 and not e.chefe:
		_afixos(e, dt, dj)
	if e.chefe:
		_chefe(e, dt)
		return
	e.cd -= dt
	var v := (al - e.p).normalized()
	var lim: float = {"corpo":1.3,"bote":4.6,"voa":1.4,"tiro":10.5,"mago":9.5,"cospe":7.5,"estoura":1.4}.get(e.ia, 1.3) + e.r
	match e.est:
		0:
			if od < lim and e.cd <= 0:
				e.est = 1
				e.t = {"corpo":.42,"bote":.55,"voa":.35,"tiro":.55,"mago":.8,"cospe":.6,"estoura":.6}.get(e.ia, .4)
				e.dir = v
				e.gt = {"tiro":4,"mago":5,"cospe":5}.get(e.ia, 1 + randi() % 2)
				e.gol = 0
				e.ang = atan2(v.x, v.y)
				_aviso(e, al)
			elif e.ia in ["tiro","mago"] and od < 5.0:
				_anda(e, -v.rotated(sin(e.fase) * .5), .75, dt)
			elif od > lim * .8:
				_anda(e, v.rotated(sin(t * 1.3 + e.r * 99.0 + e.nv) * (.35 if od > 4 else .1)), 1.0, dt)
			else:
				e.mv = 0
				e.ang = lerp_angle(e.ang, atan2(v.x, v.y), dt * 8)
		1:
			e.mv = 0
			e.t -= dt
			if e.t <= 0:
				_bate(e, al)
				e.est = 2
				e.t = .45 if e.ia != "bote" else .35
		2:
			e.t -= dt
			if e.ia == "bote" and e.t > .05:
				e.p = mundo.move(e.p, e.dir * dt * 13.0, .4)
				if e.at2 <= 0 and e.p.distance_to(jog.p) < e.r + .9:
					e.at2 = 1
					jog.sofre(e.dano, e.el, e)
			if e.t <= 0:
				e.est = 0
				e.cd = randf_range(.8, 1.7) * (1.3 if e.ia in ["mago","tiro"] else 1.0)
				e.at2 = 0
func _alvo_de(e: Inim):
	var m := e.p.distance_to(jog.p) * .8
	var o = null
	for s in srv:
		if s.vivo() and s.ia != "torre":
			var d := s.p.distance_to(e.p)
			if d < m:
				m = d
				o = s
	return o
func _anda(e: Inim, v: Vector2, k: float, dt: float) -> void:
	if v.length_squared() < .01 or e.preso > 0:
		e.mv = move_toward(e.mv, 0, dt * 5)
		return
	var s := e.vel * k * (.45 if e.lento > 0 else 1.0)
	for o in (ati if e.lado == 0 else srv):
		if o != e and o.morto <= 0:
			var d := e.p - o.p
			var q := d.length_squared()
			var rr := (e.r + o.r) * .85
			if q < rr * rr and q > .001:
				v += d / q * .35
	e.p = mundo.move(e.p, v.limit_length(1) * s * dt, .35 * e.esc, e.ia != "voa")
	e.ang = lerp_angle(e.ang, atan2(v.x, v.y), 1 - exp(-dt * 9))
	e.mv = move_toward(e.mv, clampf(s / 5.0, .3, 1.1), dt * 5)
	e.fase += dt * s * 1.9 / maxf(.6, e.esc)
func _aviso(e: Inim, al: Vector2) -> void:
	var c := Color(1,.22,.12)
	match e.ia:
		"mago":
			atr.append({p = al, r = 2.4, t = 1.0, dano = e.dano * 1.35, el = e.el, m = fx.marca(2, al, 2.4, 1.0, c.lerp(Classes.EL[e.el].c, .5))})
			e.at2 = 9
		"bote":
			e.marca = fx.marca(4, e.p, 2.6, e.t, c, .8, e.ang, e.r)
		"estoura":
			e.marca = fx.marca(2, e.p, 3.0, e.t, c)
		"corpo", "voa":
			if e.esc > 1.05 or e.elite > 0:
				e.marca = fx.marca(3, e.p, e.r + 1.7, e.t, c, .8, e.ang, .9)
func _bate(e: Inim, al: Vector2) -> void:
	var fr := e.dano * (.7 if e.fraco > 0 else 1.0)
	match e.ia:
		"corpo", "voa":
			Som.toca("corte", -12, .8)
			if e.esc > 1.05:
				fx.corte(null, e.pos3(mundo, 1), e.ang, e.r + 1.8, .9, Classes.EL[e.el].c.lerp(Color(1,.4,.3), .5), randf() < .5, .6)
			var a = e.alvo if e.alvo is Inim else null
			if a:
				a.hp -= fr
				a.clar = 1
			elif jog.p.distance_to(e.p) < e.r + 1.9 and absf(angle_difference(e.ang, atan2(jog.p.x - e.p.x, jog.p.y - e.p.y))) < 1.1:
				jog.sofre(fr, e.el, e)
				if "vampiro" in e.afx:
					e.hp = minf(e.mx, e.hp + e.mx * .06)
		"tiro":
			tiro_ini(e, e.ang, 13, 1.0, "flecha" if e.mod == "arqueiro" else "orbe")
			Som.toca("arco", -10)
			if e.elite > 0:
				for s in [-.25, .25]:
					tiro_ini(e, e.ang + s, 13, 1.0, "flecha" if e.mod == "arqueiro" else "orbe")
		"cospe":
			for s in [-.3, 0.0, .3]:
				tiro_ini(e, e.ang + s, 9, .7)
		"estoura":
			atr.append({p = e.p, r = 3.0, t = .01, dano = fr * 1.3, el = e.el})
			aplica(e, e.hp + 1, e.el, false, {dot = true})
func _afixos(e: Inim, dt: float, dj: float) -> void:
	e.hx -= 0
	e.n += 1
	if "teleporta" in e.afx and dj > 5 and randf() < dt * .25:
		fx.estouro(e.pos3(mundo, 1), Color(.7,.4,1), 16, 5)
		var q := jog.p + Vector2(randfn(0,1), randfn(0,1)).normalized() * 2.5
		if not mundo.duro(q):
			e.p = q
			fx.estouro(e.pos3(mundo, 1), Color(.7,.4,1), 16, 5)
	if "raio" in e.afx and randf() < dt * .5:
		var q := jog.p
		atr.append({p = q, r = 1.8, t = .8, dano = e.dano * .8, el = "raio", m = fx.marca(2, q, 1.8, .8, Color(.6,.7,1))})
	if ("fogo" in e.afx or "gelo" in e.afx) and randf() < dt * .8 and zonas.size() < 24:
		var el := "fogo" if "fogo" in e.afx else "gelo"
		zonas.append({p = e.p, r = 1.6, t = 3.5, k = 0.4, mult = e.dano * .22, el = el, o = {}, ini = true})
		fx.marca(6, e.p, 1.6, 3.5, Classes.EL[el].c, .9)
# ---------------------------------------------------------------- chefes
func _chefe(e: Inim, dt: float) -> void:
	var nf := 0 if e.hp > e.mx * .66 else 1 if e.hp > e.mx * .33 else 2
	if nf > e.fz:
		e.fz = nf
		e.est = 0
		e.cd = 1.8
		fx.explode(e.p, 6, Classes.EL[e.el].c, 2)
		palco.tremor = .9
		Som.toca("rugido")
		if e.falas.size() > nf:
			j.hud.fala_chefe(e.nome, e.falas[nf])
	var al := jog.p
	var v := (al - e.p).normalized()
	var od := e.p.distance_to(al)
	var c: Color = Classes.EL[e.el].c
	var q := e.dano
	var ex := .8 + .2 * e.fz
	if e.est == 0:
		e.cd -= dt
		if od > 3.6:
			_anda(e, v, 1.0 + .15 * e.fz, dt)
		else:
			e.mv = move_toward(e.mv, 0, dt * 4)
			e.ang = lerp_angle(e.ang, atan2(v.x, v.y), dt * 6)
		if e.cd <= 0:
			e.est = 1
			e.t = 0
			e.n = 0
			e.dir = v
			e.ang = atan2(v.x, v.y)
			var L: Array = e.pat
			e.ia = "chefe"
			e.grupo = "chefe"
			e.set_meta("a", L[(randi() % mini(L.size(), 2 + e.fz * 2))] if od > 4.5 or randf() < .6 else "cone")
			e.gt = 2
			e.gol = 0
		return
	e.t += dt
	e.mv = 0
	var a: String = e.get_meta("a")
	var fim := 1.6
	match a:
		"cone":
			if _passo(e, 0, 0):
				fx.marca(3, e.p, 6.5, .75, Color(1,.2,.1), 1, e.ang, 1.0)
			if _passo(e, 1, .75):
				fx.corte(null, e.pos3(mundo, .8), e.ang, 6.5, 1.1, c, false, 1.5, .4)
				palco.tremor = .5
				Som.toca("boom", -5)
				if od < 6.8 and absf(angle_difference(e.ang, atan2(v.x, v.y))) < 1.05:
					jog.sofre(q, e.el, e)
			fim = 1.2
		"onda":
			for k in 2 + e.fz:
				if _passo(e, k, .25 + k * .65):
					var r := 5.0 + k * 3.5
					atr.append({p = e.p, r = r, t = .8, dano = q, el = e.el, m = fx.marca(2, e.p, r, .8, Color(1,.25,.12))})
					e.gt = 2
					e.gol = 0
			fim = 1.6 + e.fz * .6
		"carga":
			var s := fposmod(e.t, 1.25)
			var k := int(e.t / 1.25)
			if _passo(e, k, k * 1.25):
				e.dir = v
				e.ang = atan2(v.x, v.y)
				fx.marca(4, e.p, 7, .6, Color(1,.2,.1), 1, e.ang, e.r + .3)
				e.at2 = 0
			if s > .6 and s < 1.05:
				e.p = mundo.move(e.p, e.dir * dt * 30, .8, false)
				e.mv = 1
				e.fase += dt * 16
				fx.fumaca(e.pos3(mundo, .2), Color(.1,.09,.08), 1, 1.0)
				if od < e.r + 1.2 and e.at2 == 0:
					e.at2 = 1
					jog.sofre(q * 1.3, e.el, e)
					palco.tremor = .6
			fim = 1.25 * (1 + e.fz)
		"leque":
			for k in 3 + e.fz:
				if _passo(e, k, .4 + k * .45):
					var n := 7 + e.fz * 3
					for i in n:
						tiro_ini(e, atan2(v.x, v.y) + (i - (n - 1) * .5) * .19, 11, .7)
					Som.toca(Classes.EL[e.el].s, -4)
					e.gt = 5
					e.gol = .2
			fim = .8 + (3 + e.fz) * .45
		"espiral":
			if e.t > .4 and int(e.t / .10) != e.at2:
				e.at2 = int(e.t / .10)
				for i in 2 + e.fz:
					tiro_ini(e, e.t * 2.1 + TAU * i / (2 + e.fz), 8.5, .6)
			e.gt = 6
			e.gol = fposmod(e.t * .5, 1.0)
			fim = 3.4
		"chuva":
			if int(e.t / (.30 - e.fz * .05)) != e.at2:
				e.at2 = int(e.t / (.30 - e.fz * .05))
				var g := al + Vector2(randfn(0,1), randfn(0,1)) * (0.0 if int(e.at2) % 3 == 0 else 4.5)
				atr.append({p = g, r = 2.6, t = 1.0, dano = q * .9, el = e.el, m = fx.marca(2, g, 2.6, 1.0, Color(1,.25,.12))})
			fim = 3.2
		"cruz":
			for k in 2 + e.fz:
				if _passo(e, k, k * .9):
					var b0 := e.ang + k * PI * .25
					for i in 4:
						fx.marca(4, e.p, 9, .85, Color(1,.2,.1), 1, b0 + i * PI * .5, 1.1)
					e.dir = Vector2(sin(b0), cos(b0))
			for k in 2 + e.fz:
				if absf(e.t - (k * .9 + .86)) < dt * .5 + .001:
					palco.tremor = .5
					Som.toca("boom", -5)
					for i in 4:
						var w := e.dir.rotated(i * PI * .5)
						var p3 := e.pos3(mundo, .5)
						fx.seg(p3, p3 + Vector3(w.x, 0, w.y) * 18, c, .9, .35)
						var rel := al - e.p
						if rel.dot(w) > 0 and rel.dot(w) < 18 and absf(rel.dot(Vector2(w.y, -w.x))) < 1.4:
							jog.sofre(q, e.el, e)
			fim = .9 * (2 + e.fz) + .3
		"invoca":
			if _passo(e, 0, .6):
				Som.toca("rugido", -2)
				for x in bando(j.bioma_atual(), e.p, 4 + e.fz * 2, e.nv, 0, "inv"):
					x.acor = true
					fx.marca(1, x.p, 1.4, .8, c)
			fim = 1.4
		"salto":
			if _passo(e, 0, 0):
				e.casa = al
				atr.append({p = al, r = 5.0, t = 1.0, dano = q * 1.3, el = e.el, m = fx.marca(2, al, 5.0, 1.0, Color(1,.2,.1))})
			if e.t < 1.0:
				e.p = e.p.lerp(e.casa, dt * 4.5)
			fim = 1.5
		"teleporta":
			for k in 1 + e.fz:
				if _passo(e, k, k * .9):
					fx.explode(e.p, 2, c)
					var g := al + Vector2(randfn(0,1), randfn(0,1)).normalized() * 3
					if not mundo.duro(g):
						e.p = g
					e.ang = atan2(al.x - e.p.x, al.y - e.p.y)
					fx.marca(3, e.p, 5, .7, Color(1,.2,.1), 1, e.ang, 1.2)
					atr.append({p = al, r = 2.8, t = .75, dano = q, el = e.el})
			fim = .9 * (1 + e.fz) + .2
	if e.t >= fim:
		e.est = 0
		e.cd = randf_range(.7, 1.5) / ex
		e.at2 = 0
func _passo(e: Inim, k: int, em: float) -> bool:
	if e.n != k or e.t < em:
		return false
	e.n += 1
	return true
# ---------------------------------------------------------------- servos
func _servo(e: Inim, dt: float) -> void:
	e.clar = maxf(0, e.clar - dt * 7)
	if e.hp <= 0:
		e.morto = .001
		return
	if e.gt > 0:
		e.gol += dt * 1.9
		if e.gol >= 1:
			e.gt = 0
	e.cd -= dt
	if e.ia == "torre":
		if e.cd <= 0:
			var x := proximo(e.p, 13)
			if x:
				e.cd = e.at2
				var d: Dictionary = e.pat[0]
				if d.has("cad_el"):
					cadeia(e.p, 4, 10, e.dano, e.el, e.pat[1])
				else:
					atr.append({t = .4, bomba = e.p, p = x.p, r = d.ex, mult = e.dano, el = e.el, o = e.pat[1], jog = true, t0 = .4})
		return
	var o := proximo(e.p, 14)
	var lj := e.p.distance_to(jog.p)
	if lj > 26:
		e.p = _solta(jog.p)
		return
	if o and lj < 18:
		var v := o.p - e.p
		if v.length() > o.r + 1.3:
			_anda(e, v.normalized(), 1, dt)
		else:
			e.mv = 0
			e.ang = lerp_angle(e.ang, atan2(v.x, v.y), dt * 9)
			if e.cd <= 0:
				e.cd = .85 / (1 + G.st.vatq * .5)
				e.gt = 1 + randi() % 2
				e.gol = 0
				fere(o, e.dano, e.el, {srv = true, dot = false, sub = true})
				if e.mod in ["golem","ent"]:
					for x in perto(o.p, 2.6):
						if x != o:
							fere(x, e.dano * .6, e.el, {srv = true, sub = true})
	elif lj > 3.5:
		_anda(e, (jog.p - e.p).normalized(), 1.0, dt)
	else:
		e.mv = move_toward(e.mv, 0, dt * 5)
func _process(_dt: float) -> void:
	var cnt := {}
	if jog == null:
		return
	for g in [ini, srv]:
		for e: Inim in g:
			if e.mod == "totem":
				continue
			var dx := e.p.x - jog.p.x
			var dz := e.p.y - jog.p.y
			if dx * dx + dz * dz > 1150 and not e.chefe:
				continue
			var i := modelo(e.mod)
			var n: int = cnt.get(e.mod, 0)
			if n >= 48:
				continue
			cnt[e.mod] = n + 1
			var mm := i.multimesh
			mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, e.ang) * Basis.from_scale(Vector3.ONE * e.esc), e.pos3(mundo)))
			var c := e.cor
			if e.gelado > 0:
				c = Color(.6,.9,1.3)
			elif e.lento > 0:
				c = c.lerp(Color(.5,.75,1.1), .4)
			mm.set_instance_color(n, Color(c.r, c.g, c.b, 1))
			mm.set_instance_custom_data(n, Color(e.fase, e.mv, (e.gt + clampf(e.gol, 0, .99)) if e.gt > 0 else 0.0, 1.0 + e.morto if e.morto > 0 else e.clar))
	for k in mms:
		mms[k].multimesh.visible_instance_count = cnt.get(k, 0)
static func fmt(n: float) -> String:
	if not is_finite(n):
		return "0"
	n = floorf(n + .5)
	if n < 10000:
		return str(int(n))
	var s := ["mil","mi","bi","tri","qua","qui","sex","set"]
	var e := clampi(int(log(n) / log(1000.0) + 1e-9), 1, 8)
	var v := n / pow(1000.0, e)
	return ("%.1f" % v if v < 100 else "%d" % int(v)).replace(".", ",") + " " + s[e - 1]
