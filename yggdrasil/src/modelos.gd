class_name Modelos
## Armas, herois e criaturas. Partes: 0 quadril 1 tronco 2 cabeca 3/4 braco direito 5/6 braco esquerdo 7-10 pernas 11 capa.
static func ACO(k := 1.0) -> Color: return Color(.56, .57, .60) * k
static func R(sd: int) -> RandomNumberGenerator: var r := RandomNumberGenerator.new(); r.seed = sd; return r
## arma no punho: +Y e a ponta. g = cor do brilho elemental, q = qualidade 0..5
static func arma(b: Malha, tp: String, g: Color, q := 0) -> void:
	var f := .0 if q < 2 else .25 + q * .12; var ac := ACO(1.0 + q * .06); var ou := Color(.72,.52,.22) if q >= 3 else Color(.34,.30,.28); var mad := Color(.22,.13,.08); var gl := g.lerp(Color.WHITE, .1)
	match tp:
		"espada", "montante":
			var L := .95 if tp == "espada" else 1.5; var W := .055 if tp == "espada" else .085; var cb := .2 if tp == "espada" else .42
			b.m(mad, 18, 0, .9).tubo(Vector3(0,-cb * .6,0), Vector3(0,cb * .4,0), .024, .024, 6); b.m(ou, 17, .9, .4).esf(Vector3(0,-cb * .65,0), Vector3.ONE * .045, 7, 5); b.tubo(Vector3(-W * 3,cb * .4,0), Vector3(W * 3,cb * .4,0), .028, .028, 6)
			b.m(ac, 17, .95, .35).lamina([[-W,cb*.4],[W,cb*.4],[W*.95,L*.7],[W*1.3,L*.78],[0,L*1.08],[-W*1.3,L*.78],[-W*.95,L*.7]], .02)
			if f > 0: b.m(gl, 17, 0, .5, f).caixa(Vector3(0,L*.5,0), Vector3(.02,L*.72,.034), .4)
		"machado", "machados":
			var L := .75 if tp == "machado" else 1.25; b.m(mad, 21, 0, .8).tubo(Vector3(0,-.25,0), Vector3(0,L,0), .026, .022, 6); b.m(ac, 17, .95, .38)
			for s in ([1.0] if tp == "machado" else [1.0, -1.0]): b.lamina([[.02*s,L*.70],[.12*s,L*.74],[.30*s,L*.60],[.36*s,L*.82],[.30*s,L*1.04],[.12*s,L*.90],[.02*s,L*.94]], .028)
			b.m(ou, 17, .9, .4).cristal(Vector3(0,L*.95,0), Vector3(0,.2,0), .035, 4)
			if f > 0: b.m(gl, 17, 0, .5, f).caixa(Vector3(0,L*.82,0), Vector3(.16,.05,.06))
		"foice":
			b.m(mad * .8, 21, 0, .7).tubo(Vector3(0,-.75,0), Vector3(.05,.4,0), .024, .026, 7); b.tubo(Vector3(.05,.4,0), Vector3(-.02,1.12,0), .026, .024, 7); b.m(ou, 17, .9, .4).tubo(Vector3(-.03,1.02,0), Vector3(-.01,1.16,0), .045, .045, 7); b.cristal(Vector3(0,-.75,0), Vector3(0,-.16,0), .03, 4)
			var pt := []; var pi := []
			for i in 10: var a := lerpf(-.12, 1.75, i / 9.0); var e := i / 9.0; pt.append([cos(a + 1.35) * -.95 + .20, sin(a + 1.35) * .62 + .52]); pi.push_front([cos(a + 1.35) * -(.95 - .20 * (1 - e)) + .20, sin(a + 1.35) * (.62 - .17 * (1 - e)) + .52 - .02])
			b.m(ac * .85, 17, .95, .32).lamina(pt + pi.slice(1), .018)
			if f > 0:
				b.m(gl, 17, 0, .5, f)
				for i in 8: var x: Array = pt[i]; var y: Array = pt[i + 1]; b.tubo(Vector3(x[0], x[1], 0), Vector3(y[0], y[1], 0), .012, .012, 4, false)
		"martelo":
			b.m(mad, 21, 0, .8).tubo(Vector3(0,-.35,0), Vector3(0,.85,0), .028, .028, 7); b.m(ac * .8, 17, .9, .45).caixa(Vector3(0,.92,0), Vector3(.48,.25,.25)); b.m(ou, 17, .9, .4)
			for s in [-1, 1]: b.caixa(Vector3(.25 * s,.92,0), Vector3(.07,.31,.31))
			if f > 0: b.m(gl, 17, 0, .5, f).caixa(Vector3(0,.92,0), Vector3(.20,.262,.262))
		"lanca":
			b.m(mad, 21, 0, .8).tubo(Vector3(0,-.9,0), Vector3(0,1.15,0), .022, .020, 6); b.m(ac, 17, .95, .35).lamina([[-.02,1.1],[-.10,1.25],[0,1.75],[.10,1.25],[.02,1.1]], .022); b.m(ou, 17, .9, .4).tubo(Vector3(0,1.05,0), Vector3(0,1.16,0), .035, .03, 6)
			if f > 0: b.m(gl, 17, 0, .5, f).cristal(Vector3(0,1.2,0), Vector3(0,.4,0), .028, 4)
		"adagas":
			b.m(mad, 18, 0, .9).tubo(Vector3(0,-.10,0), Vector3(0,.06,0), .020, .020, 6); b.m(ou, 17, .9, .4).tubo(Vector3(-.08,.06,0), Vector3(.08,.06,0), .016, .016, 5); b.m(ac, 17, .95, .3).lamina([[-.035,.07],[.035,.07],[.05,.3],[0,.52],[-.03,.3]], .014)
			if f > 0: b.m(gl, 17, 0, .5, f).caixa(Vector3(0,.24,0), Vector3(.012,.28,.024))
		"manoplas":
			b.m(ac, 17, .9, .4).caixa(Vector3(0,.02,0), Vector3(.15,.17,.17), .9, .9)
			for i in 3: b.cristal(Vector3(-.05 + i * .05,.10,.05), Vector3(0,.16,.02), .022, 4)
			b.m(gl, 17, 0, .5, .3 + f).esf(Vector3(0,.03,.09), Vector3.ONE * .035, 6, 4)
		"chicote":
			b.m(mad, 18, 0, .9).tubo(Vector3(0,-.14,0), Vector3(0,.14,0), .028, .024, 6); var a := Vector3(0,.14,0); b.m(g * .5, 18, 0, .6, f * .6)
			for i in 12: var d := a + Vector3(sin(i * .8) * .09, .13 - i * .012, cos(i * .6) * .07); b.tubo(a, d, .022 - i * .0014, .021 - i * .0014, 5, false); a = d
			b.m(ac, 17, .9, .4).cristal(a, Vector3(.02,.16,0), .03, 4)
		"arco":
			b.m(mad * 1.2, 21, 0, .6); b.aro(Vector3(0,0,-.38), .62, .024, Basis(Vector3.UP, PI * .5) , 12, -1.15, 1.15); b.m(ou, 17, .9, .4).tubo(Vector3(0,-.1,.24), Vector3(0,.1,.24), .034, .034, 6); b.m(gl if f > 0 else Color(.7,.65,.55), 18, 0, .8, f).tubo(Vector3(0,-.56,-.13), Vector3(0,.56,-.13), .006, .006, 4)
		"besta":
			b.m(mad, 21, 0, .7).caixa(Vector3(0,.2,0), Vector3(.07,.75,.09), .7, .7); b.m(ac, 17, .9, .4).tubo(Vector3(-.36,.42,0), Vector3(0,.56,0), .018, .028, 5); b.tubo(Vector3(.36,.42,0), Vector3(0,.56,0), .018, .028, 5); b.m(gl, 17, 0, .5, f).tubo(Vector3(0,.1,.06), Vector3(0,.75,.06), .012, .008, 4)
		"pistolas":
			b.m(mad, 21, 0, .6).caixa(Vector3(0,-.02,-.03), Vector3(.05,.10,.17)); b.m(ac * .7, 17, .95, .35).tubo(Vector3(0,.02,.03), Vector3(0,.42,.03), .030, .026, 7); b.m(ou, 17, .9, .4).tubo(Vector3(0,.38,.03), Vector3(0,.43,.03), .036, .036, 7); b.m(gl, 17, 0, .5, .25 + f).esf(Vector3(0,.06,-.01), Vector3.ONE * .024, 5, 4)
		"bacamarte":
			b.m(mad, 21, 0, .6).caixa(Vector3(0,-.02,0), Vector3(.07,.5,.11), .8, .8); b.m(Color(.62,.46,.24), 17, .95, .4).torno([[.03,.2],[.035,.55],[.05,.72],[.10,.86],[.085,.86],[.03,.6]], 9); b.m(gl, 17, 0, .5, f).tubo(Vector3(0,.3,0), Vector3(0,.34,0), .046, .046, 8)
		"canhao":
			b.m(ac * .55, 17, .95, .45).torno([[.0,-.28],[.09,-.26],[.12,-.1],[.10,.1],[.09,.6],[.13,.7],[.12,.78],[.08,.78],[.075,.5]], 10); b.m(ou, 17, .9, .4)
			for y in [-.05, .22, .5]: b.tubo(Vector3(0,y,0), Vector3(0,y + .05,0), .118, .118, 10)
			b.m(gl, 17, 0, .5, .4 + f).tubo(Vector3(0,.74,0), Vector3(0,.76,0), .07, .07, 8)
		"bomba":
			b.m(Color(.12,.12,.14), 17, .85, .45).esf(Vector3(0,.10,.02), Vector3.ONE * .14, 10, 7); b.m(ou, 17, .9, .4).tubo(Vector3(0,.22,.02), Vector3(0,.27,.02), .05, .045, 7); b.m(Color(1,.5,.12), 18, 0, .9, 1.0).tubo(Vector3(0,.27,.02), Vector3(.04,.36,.02), .012, .02, 4)
		"cajado":
			b.m(mad * 1.1, 16, 0, .8); var a := Vector3(0,-.8,0)
			for i in 6: var d := Vector3(sin(i * 1.7) * .03, -.8 + (i + 1) * .32, cos(i * 1.3) * .03); b.tubo(a, d, .024 + i * .002, .026 + i * .002, 6, false); a = d
			for i in 4: var g2 := TAU * i / 4.0; b.tubo(a, a + Vector3(cos(g2) * .13,.16,sin(g2) * .13), .02, .014, 5); b.tubo(a + Vector3(cos(g2) * .13,.16,sin(g2) * .13), a + Vector3(cos(g2) * .05,.34,sin(g2) * .05), .014, .003, 5)
			b.m(gl, 9, 0, .3, .8 + f).cristal(a + Vector3(0,.04,0), Vector3(0,.26,0), .062, 5)
		"varinha":
			b.m(mad, 16, 0, .7).tubo(Vector3(0,-.1,0), Vector3(0,.36,0), .020, .012, 6); b.m(ou, 17, .9, .4).tubo(Vector3(0,.0,0), Vector3(0,.04,0), .03, .03, 6); b.m(gl, 9, 0, .3, .8 + f).cristal(Vector3(0,.34,0), Vector3(0,.18,0), .034, 5)
		"grimorio":
			b.m(g * .35, 18, 0, .7).caixa(Vector3(-.10,.12,.04), Vector3(.20,.30,.03)); b.caixa(Vector3(.10,.12,.04), Vector3(.20,.30,.03)); b.m(Color(.80,.74,.60), 18, 0, .9).caixa(Vector3(0,.12,.062), Vector3(.36,.26,.02)); b.m(gl, 17, 0, .5, .7 + f).caixa(Vector3(-.09,.12,.075), Vector3(.10,.012,.004)); b.caixa(Vector3(-.09,.17,.075), Vector3(.12,.012,.004)); b.caixa(Vector3(.09,.14,.075), Vector3(.08,.08,.004))
		"alaude":
			b.m(Color(.42,.22,.10), 21, 0, .45).esf(Vector3(0,.02,0), Vector3(.17,.22,.10), 12, 7); b.m(mad, 21, 0, .6).caixa(Vector3(0,.45,.03), Vector3(.05,.55,.04)); b.m(Color(.05,.03,.03), 18).tubo(Vector3(0,.04,.09), Vector3(0,.04,.105), .06, .06, 9)
			b.m(gl, 17, 0, .4, .5 + f); for i in 4: b.tubo(Vector3(-.024 + i * .016,-.12,.11), Vector3(-.015 + i * .010,.70,.055), .004, .004, 3)
		"sino":
			b.m(mad, 21, 0, .8).tubo(Vector3(0,-.4,0), Vector3(0,.7,0), .026, .026, 6); b.m(Color(.50,.36,.18), 17, .95, .4).torno([[.0,.98],[.07,.96],[.10,.86],[.13,.72],[.21,.62],[.19,.60],[.10,.74],[.03,.9]], 11); b.m(gl, 17, 0, .4, .5 + f).esf(Vector3(0,.62,0), Vector3.ONE * .05, 7, 5)
static func _na_mao(b: Malha, lado: float, tp: String, g: Color, q: int) -> void:
	var o := b.t; b.p(4 if lado < 0 else 6)
	var inc := -1.35 if not tp in ["arco","besta","pistolas","bacamarte","canhao"] else -PI
	if tp == "foice" or tp == "cajado" or tp == "lanca" or tp == "sino": inc = -1.15
	if tp in ["bomba","alaude","grimorio","manoplas"]: inc = -PI if tp == "manoplas" else -1.5
	b.t = o * Transform3D(Basis(Vector3.RIGHT, -inc) if tp in ["arco","besta","pistolas","bacamarte","canhao","manoplas"] else Basis(Vector3.RIGHT, 1.35 if inc == -1.35 else 1.0 if inc == -1.15 else 1.5), Vector3(.32 * lado, .86, .05))
	if tp == "arco": b.t = o * Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(.32 * lado, .84, .05))
	arma(b, tp, g, q); b.t = o
## heroi/humanoide. d: c1,c2,pele,g(brilho),traje,elmo,arma,dupla,escudo,capa,q
static func humano(b: Malha, d: Dictionary) -> void:
	var c1: Color = d.c1; var c2: Color = d.c2; var g: Color = d.get("g", Color(1,.8,.4)); var tj: String = d.traje; var q: int = d.get("q", 0); var pele: Color = d.get("pele", Color(.62,.44,.34)); var osso: bool = tj == "osso"
	var mt := .85 if tj == "placa" else 0.0; var ca := 17.0 if tj == "placa" else 18.0; var rg := .42 if tj == "placa" else .85; var ou := Color(.68,.50,.24) if q >= 2 else c1.lerp(Color(.2,.18,.16), .5)
	# pernas
	for s in [-1.0, 1.0]:
		var x: float = .13 * s; b.p(7 if s < 0 else 9)
		if osso: b.m(c1, 20, 0, .6).tubo(Vector3(x,.95,0), Vector3(x,.5,.02), .045, .04, 6); b.p(b.pt + 1).tubo(Vector3(x,.5,.02), Vector3(x,.07,0), .04, .03, 6); b.caixa(Vector3(x,.04,.06), Vector3(.09,.07,.24), .8, .8)
		else:
			b.m(c2 * .7, 18, 0, .9).tubo(Vector3(x,.98,0), Vector3(x,.5,.02), .115, .085, 8)
			if tj == "placa": b.m(c1, 17, mt, rg).caixa(Vector3(x,.76,.045), Vector3(.19,.34,.17), .92, .9); b.p(b.pt + 1).caixa(Vector3(x,.31,.02), Vector3(.17,.38,.18), 1.05, 1.05); b.esf(Vector3(x,.52,.07), Vector3(.085,.085,.07), 7, 5); b.m(ou, 17, .9, .4).caixa(Vector3(x,.48,.10), Vector3(.10,.03,.03))
			else: b.m(c1 * .75, 18, 0, .8); b.p(b.pt + 1).tubo(Vector3(x,.52,.02), Vector3(x,.12,0), .082, .075, 8); b.m(ou, 17, .6, .5).tubo(Vector3(x,.40,.01), Vector3(x,.44,.01), .092, .092, 8)
			b.m(c1 * .6, 17 if tj == "placa" else 18, mt, .6).caixa(Vector3(x,.06,.06), Vector3(.14,.12,.32), .8, .7)
	# quadril e tronco
	b.p(0)
	if osso: b.m(c1, 20, 0, .6).caixa(Vector3(0,.97,0), Vector3(.28,.12,.16), .8, .8); b.p(1).tubo(Vector3(0,.98,0), Vector3(0,1.5,-.02), .035, .035, 6)
	if osso:
		for i in 4: b.aro(Vector3(0,1.16 + i * .09,.02), .13 + .02 * i, .018, Basis(Vector3.RIGHT, PI * .5 + .15), 9)
		b.tubo(Vector3(-.28,1.47,0), Vector3(.28,1.47,0), .03, .03, 6)
		if d.get("trapo", true): b.m(c2, 18, 0, .95).torno([[.20,1.52],[.23,1.40],[.22,1.28]], 9, Vector3.ZERO, 1.1, .8); b.p(0).torno([[.17,1.02],[.21,.86],[.24,.62]], 9, Vector3.ZERO, 1, .75)
	else:
		b.m(c2, 18, 0, .9)
		if tj == "manto": b.torno([[.17,1.05],[.22,.86],[.29,.5],[.34,.22]], 12, Vector3.ZERO, 1, .85); b.m(ou, 18, .2, .7).torno([[.335,.27],[.348,.21]], 12, Vector3.ZERO, 1, .85)
		else: b.torno([[.18,1.05],[.23,.88],[.25,.70]], 10, Vector3.ZERO, 1, .8)
		b.m(Color(.16,.10,.07), 18, 0, .7).torno([[.205,.98],[.215,1.03],[.205,1.09]], 10, Vector3.ZERO, 1, .8); b.m(ou, 17, .9, .35).caixa(Vector3(0,1.03,.17), Vector3(.10,.09,.04))
		if tj == "placa":
			b.m(c1, 17, mt, rg)
			for i in 3: var a := (i - 1) * .75; b.t = Transform3D(Basis(Vector3.UP, a), Vector3.ZERO); b.caixa(Vector3(0,.88,.20), Vector3(.17,.24,.035), 1.05, 1, Vector2(0,-.03))
			b.t = Transform3D.IDENTITY
		b.p(1).m(c1 if tj != "manto" else c2 * 1.15, ca, mt, rg).torno([[.195,1.04],[.20,1.14],[.245,1.30],[.25,1.42],[.20,1.52],[.09,1.57]], 12, Vector3.ZERO, 1.12, .78)
		if tj == "placa": b.caixa(Vector3(0,1.36,.14), Vector3(.36,.26,.14), .85, .7); b.m(ou, 17, .9, .35).caixa(Vector3(0,1.38,.215), Vector3(.05,.24,.03)); b.caixa(Vector3(0,1.42,.215), Vector3(.20,.04,.03))
		if tj == "couro":
			b.m(Color(.20,.12,.08), 18, 0, .6)
			for s in [-1.0, 1.0]: b.tubo(Vector3(.2 * s,1.5,.10), Vector3(-.17 * s,1.08,.17), .024, .024, 5)
			b.m(ou, 17, .9, .4).esf(Vector3(0,1.29,.20), Vector3(.045,.045,.02), 8, 4)
		if tj == "pele": b.m(Color(.30,.22,.15), 0, 0, .95);_pelos(b)
		if tj == "manto": b.m(c1, 18, 0, .85).torno([[.21,1.58],[.30,1.50],[.33,1.36],[.30,1.28]], 12, Vector3.ZERO, 1.05, .82); b.m(ou, 17, .8, .4).esf(Vector3(0,1.46,.26), Vector3(.045,.055,.03), 7, 5)
		if q >= 2: b.m(g, 9, 0, .3, .35 + q * .15).cristal(Vector3(0,1.33,.22), Vector3(0,.10,.01), .028, 4)
	# bracos
	for s in [-1.0, 1.0]:
		b.p(3 if s < 0 else 5); var x: float = .31 * s
		if osso: b.m(c1, 20, 0, .6).tubo(Vector3(.29 * s,1.46,0), Vector3(x,1.16,0), .035, .03, 6); b.p(b.pt + 1).tubo(Vector3(x,1.16,0), Vector3(.32 * s,.90,.02), .03, .026, 6); b.caixa(Vector3(.32 * s,.86,.03), Vector3(.07,.10,.08))
		else:
			b.m(c2 * .9, 18, 0, .9).tubo(Vector3(.27 * s,1.47,0), Vector3(x,1.16,0), .088, .070, 8)
			if tj == "placa":
				b.m(c1 * 1.06, 17, mt, rg).esf(Vector3(.32 * s,1.52,0), Vector3(.17,.13,.17), 10, 6); b.esf(Vector3(.355 * s,1.44,0), Vector3(.14,.10,.15), 10, 6); b.m(ou, 17, .9, .35).aro(Vector3(.33 * s,1.47,0), .165, .014, Basis(Vector3.RIGHT, PI * .5), 12)
				if q >= 3: for i in 3: b.m(c1, 17, mt, rg).cristal(Vector3(.36 * s,1.58,-.08 + i * .08), Vector3(.10 * s,.20 - absf(i - 1) * .05,0), .032, 4)
			elif tj == "couro" or tj == "pele": b.m(c1, 18, .1, .7).esf(Vector3(.31 * s,1.49,0), Vector3(.13,.10,.13), 9, 5)
			b.p(b.pt + 1)
			if tj == "manto": b.m(c1, 18, 0, .85).tubo(Vector3(x,1.18,0), Vector3(.325 * s,.93,.03), .072, .125, 9, false)
			else: b.m(c1, ca, mt, rg).tubo(Vector3(x,1.17,0), Vector3(.32 * s,.93,.02), .072, .085, 8); b.m(ou, 17, .8, .4).tubo(Vector3(.317 * s,.96,.02), Vector3(.32 * s,.93,.02), .092, .092, 8)
			b.m(c1 * .5 if tj == "placa" else pele, 17 if tj == "placa" else 20, mt, .6).esf(Vector3(.32 * s,.87,.03), Vector3(.052,.070,.062), 7, 5)
	# cabeca
	b.p(2); var el: String = d.get("elmo", "nu")
	if osso:
		b.m(c1 * 1.05, 20, 0, .55).esf(Vector3(0,1.74,.01), Vector3(.115,.13,.135), 10, 7); b.caixa(Vector3(0,1.63,.05), Vector3(.13,.07,.13), .9, .9); b.m(g, 17, 0, .5, .8)
		for s in [-1, 1]: b.esf(Vector3(.045 * s,1.735,.115), Vector3.ONE * .024, 5, 4)
	else:
		b.m(pele, 20, 0, .6).tubo(Vector3(0,1.52,0), Vector3(0,1.66,0), .055, .055, 7); b.esf(Vector3(0,1.735,.01), Vector3(.105,.135,.12), 10, 7); b.m(pele * .85, 20, 0, .6).cristal(Vector3(0,1.72,.11), Vector3(0,.0,.05), .02, 4)
	match el:
		"nu":
			if not osso: b.m(d.get("cabelo", Color(.16,.10,.07)), 16, 0, .7).esf(Vector3(0,1.775,-.025), Vector3(.122,.125,.13), 10, 6); b.caixa(Vector3(0,1.66,-.10), Vector3(.17,.20,.07), .9)
		"capuz":
			b.m(c1 * .9, 18, 0, .9); b.t = Transform3D(Basis(Vector3.RIGHT, .22), Vector3(0,1.70,-.02)); b.torno([[.17,-.16],[.19,-.02],[.165,.12],[.10,.22],[.02,.30]], 11, Vector3(0,0,-.02), 1, 1.12); b.t = Transform3D.IDENTITY
			b.m(Color(.01,.01,.015), 18, 0, 1).esf(Vector3(0,1.70,.09), Vector3(.10,.115,.10), 9, 6); b.m(g, 17, 0, .5, 1.0); for s in [-1, 1]: b.esf(Vector3(.04 * s,1.72,.185), Vector3(.018,.012,.012), 5, 4)
		"elmo", "elmo_chifre", "coroa":
			if el != "coroa":
				b.m(c1, 17, .9, .38).torno([[.135,1.58],[.148,1.70],[.140,1.80],[.09,1.89],[.0,1.92]], 11, Vector3.ZERO, .95, 1.1); b.caixa(Vector3(0,1.70,.125), Vector3(.05,.22,.06), .8, .6); b.m(Color(.01,.01,.02), 17, 0, 1).caixa(Vector3(0,1.735,.135), Vector3(.18,.035,.05)); b.m(g, 17, 0, .5, .7); for s in [-1, 1]: b.caixa(Vector3(.05 * s,1.735,.155), Vector3(.045,.016,.02))
				b.m(ou, 17, .9, .35).caixa(Vector3(0,1.86,0), Vector3(.03,.11,.26), .7, .6)
			if el == "elmo_chifre" or d.get("chifre", false):
				b.m(Color(.62,.55,.44), 20, 0, .5)
				for s in [-1.0, 1.0]: b.tubo(Vector3(.12 * s,1.80,0), Vector3(.27 * s,1.88,.0), .045, .036, 7); b.tubo(Vector3(.27 * s,1.88,0), Vector3(.34 * s,2.08,.05), .036, .004, 7)
			if el == "coroa":
				b.m(d.get("cabelo", Color(.10,.08,.08)), 16, 0, .7).esf(Vector3(0,1.77,-.03), Vector3(.12,.12,.13), 9, 6); b.m(Color(.85,.62,.24), 17, .95, .3).torno([[.135,1.80],[.145,1.86]], 12)
				for i in 7: var a := TAU * i / 7.0; b.cristal(Vector3(cos(a) * .14,1.85,sin(a) * .14), Vector3(cos(a) * .03,.14 if i % 2 else .20,sin(a) * .03), .025, 4)
		"chapeu": b.m(c1 * .8, 18, 0, .8).torno([[.30,1.80],[.29,1.82],[.13,1.83],[.12,1.97],[.0,1.99]], 13, Vector3.ZERO, 1, 1.08); b.m(c2, 18, 0, .7).torno([[.132,1.84],[.13,1.88]], 12); b.m(c2 * 1.1, 18, 0, .9).torno([[.12,1.70],[.13,1.60],[.10,1.54]], 9, Vector3(0,0,.02))
		"mascara": b.m(c1 * .7, 18, 0, .85).esf(Vector3(0,1.77,-.02), Vector3(.13,.135,.14), 10, 6); b.m(Color(.80,.76,.68), 20, .1, .35).esf(Vector3(0,1.72,.05), Vector3(.10,.13,.10), 9, 6); b.m(Color(.02,.01,.02), 17, 0, 1); for s in [-1, 1]: b.esf(Vector3(.04 * s,1.74,.14), Vector3(.022,.03,.02), 5, 4)
	# capa
	if d.has("capa"):
		b.p(11).m(d.capa, 18, 0, .9); var L := 7
		for j in L:
			for i in 6:
				var f := func(a: float, k: float) -> Vector3: var y := 1.52 - k * 1.22; var l := .22 + .20 * k; var x := (a - .5) * 2.0; return Vector3(x * l, y + (absf(sin(a * 19.0)) * .10 if k > .99 else 0.0), -.17 - .05 * k + .05 * cos(x * 1.5) * -1.0 + .025 * sin(a * 21.0) * k)
				b.quad(f.call(i / 6.0, (j + 1) / float(L)), f.call((i + 1) / 6.0, (j + 1) / float(L)), f.call((i + 1) / 6.0, j / float(L)), f.call(i / 6.0, j / float(L)), 1.0 - .3 * j / L)
	# armas
	var ar: String = d.get("arma", ""); 
	if ar != "":
		_na_mao(b, 1.0 if ar == "arco" else -1.0, ar, g, q)
		if d.get("dupla", false): _na_mao(b, 1.0, ar, g, q)
	if d.get("escudo", false):
		b.p(6); b.t = Transform3D(Basis(Vector3.UP, .5), Vector3(.44,.98,.12)); b.m(c1, 17, .85, .45).lamina([[-.24,.34],[0,.40],[.24,.34],[.25,.0],[.14,-.28],[0,-.42],[-.14,-.28],[-.25,0]], .05); b.m(ou, 17, .9, .35).caixa(Vector3(0,.02,.03), Vector3(.05,.60,.05)); b.caixa(Vector3(0,.12,.03), Vector3(.36,.05,.05)); b.m(g, 9, 0, .3, .5).esf(Vector3(0,.12,.06), Vector3(.05,.05,.03), 7, 5); b.t = Transform3D.IDENTITY
static func _pelos(b: Malha) -> void:
	var rr := R(5)
	for i in 46: var a := rr.randf() * TAU; b.cristal(Vector3(cos(a) * .25, rr.randf_range(1.40, 1.56), sin(a) * .18), Vector3(cos(a) * .10, -.12, sin(a) * .10), .034, 3)
static func criatura(b: Malha, tp: String) -> int:
	# cores em cinza claro: a tinta do reino multiplica. devolve o tipo de esqueleto
	var W := Color(.95,.95,.95); var G := Color(1,.75,.4); var r := R(tp.hash() % 9999)
	match tp:
		"esqueleto": humano(b, {c1=Color(.95,.92,.85), c2=Color(.30,.26,.26), traje="osso", g=G, arma="espada"}); return 0
		"arqueiro": humano(b, {c1=Color(.92,.88,.80), c2=Color(.34,.32,.26), traje="osso", g=G, arma="arco", elmo="capuz"}); return 0
		"cavaleiro": humano(b, {c1=Color(.80,.80,.84), c2=Color(.32,.28,.30), traje="placa", g=G, arma="montante", elmo="elmo_chifre", capa=Color(.40,.30,.30), q=2}); return 0
		"cultista": humano(b, {c1=Color(.85,.82,.86), c2=Color(.55,.50,.55), traje="manto", g=G, arma="cajado", elmo="capuz", q=1}); return 0
		"diabrete":
			b.t = Transform3D(Basis.from_scale(Vector3(1.05,.72,1.05)), Vector3.ZERO); humano(b, {c1=W * .8, c2=W * .45, pele=W * .9, traje="pele", g=G, arma="adagas", dupla=true}); b.t = Transform3D.IDENTITY; b.p(2).m(Color(.85,.80,.70), 20, 0, .5)
			for s in [-1.0, 1.0]: b.tubo(Vector3(.06 * s,1.34,.02), Vector3(.16 * s,1.55,-.05), .03, .003, 6)
			b.m(G, 17, 0, .5, 1.0); for s in [-1, 1]: b.esf(Vector3(.045 * s,1.26,.125), Vector3.ONE * .022, 5, 4)
			return 0
		"lobo":
			b.p(0).m(W * .75, 0, 0, .9).torno([[.05,-.75],[.17,-.62],[.20,-.3],[.21,.0],[.27,.35],[.24,.6],[.10,.72]], 10); for i in b.v.size(): var a := b.v[i]; b.v[i] = Vector3(a.x, .85 + a.z * 1.05, a.y); var e := b.n[i]; b.n[i] = Vector3(e.x, e.z, e.y)
			for i in range(0, b.ix.size(), 3): var a := b.ix[i]; b.ix[i] = b.ix[i + 1]; b.ix[i + 1] = a
			b.m(W * .6, 0, 0, .95); for i in 60: var z := r.randf_range(-.6, .65); var a := r.randf_range(-1.1, 1.1); b.cristal(Vector3(sin(a) * .2, .87 + cos(a) * .2, z), Vector3(sin(a) * .08, .10, -.16), .035, 3)
			for f in 4: var x := .17 * (1 if f % 2 == 0 else -1); var z := .45 if f < 2 else -.45; b.p(3 + f).m(W * .7, 0, 0, .9).tubo(Vector3(x,.85,z), Vector3(x * 1.1,.4,z + (.03 if f < 2 else -.08)), .11, .06, 7); b.tubo(Vector3(x * 1.1,.4,z + (.03 if f < 2 else -.08)), Vector3(x * 1.1,.06,z), .055, .04, 6); b.caixa(Vector3(x * 1.1,.04,z + .04), Vector3(.10,.08,.17), .8, .8)
			b.p(1).m(W * .8, 0, 0, .9).tubo(Vector3(0,.95,.5), Vector3(0,1.12,.80), .19, .14, 8); b.esf(Vector3(0,1.15,.88), Vector3(.14,.14,.17), 9, 6); b.caixa(Vector3(0,1.10,1.08), Vector3(.12,.10,.26), .8, .9); b.m(W * .5, 0).caixa(Vector3(0,1.02,1.03), Vector3(.10,.04,.24)); for s in [-1.0, 1.0]: b.cristal(Vector3(.08 * s,1.24,.84), Vector3(.03 * s,.19,-.04), .05, 4)
			b.m(G, 17, 0, .5, 1.0); for s in [-1, 1]: b.esf(Vector3(.07 * s,1.19,1.01), Vector3.ONE * .022, 5, 4)
			b.m(Color(.95,.92,.85), 20); for s in [-1, 1]: b.cristal(Vector3(.05 * s,1.06,1.17), Vector3(0,-.08,.01), .014, 4)
			b.p(7).m(W * .6, 0).tubo(Vector3(0,.92,-.65), Vector3(0,.80,-1.0), .06, .10, 6); b.tubo(Vector3(0,.80,-1.0), Vector3(0,.68,-1.3), .10, .01, 6); return 1
		"aranha":
			b.p(0).m(W * .7, 20, .1, .45).esf(Vector3(0,.55,.05), Vector3(.22,.17,.26), 10, 7); b.m(W * .85, 20, .1, .4).esf(Vector3(0,.72,-.52), Vector3(.36,.32,.42), 12, 8); b.m(G, 17, 0, .5, .55)
			for i in 5: b.esf(Vector3(0,1.02 - absf(i - 1.5) * .06,-.3 - i * .12), Vector3(.05 + .02 * (i % 2),.03,.035), 6, 4)
			b.p(1).m(W * .6, 20, .1, .45).esf(Vector3(0,.55,.34), Vector3(.15,.13,.15), 9, 6); b.m(G, 17, 0, .5, 1.0); for i in 6: b.esf(Vector3(-.09 + (i % 3) * .09,.60 + (i / 3) * .05,.46 - (i / 3) * .03), Vector3.ONE * .023, 5, 4)
			b.m(W * .35, 17, .2, .4); for s in [-1.0, 1.0]: b.cristal(Vector3(.06 * s,.48,.44), Vector3(.0,-.16,.10), .03, 5)
			for i in 8: var s := 1.0 if i < 4 else -1.0; var j := i % 4; var z := .22 - j * .15; var fz := .75 - j * .52; b.p(3 + i).m(W * .55, 20, .1, .5).tubo(Vector3(.16 * s,.55,z), Vector3(.55 * s,1.0,z + fz * .35), .045, .04, 6); b.tubo(Vector3(.55 * s,1.0,z + fz * .35), Vector3(.95 * s,.45,z + fz * .8), .04, .028, 6); b.tubo(Vector3(.95 * s,.45,z + fz * .8), Vector3(1.10 * s,0,z + fz), .028, .005, 6)
			return 2
		"espectro":
			b.p(0).m(W * .75, 18, 0, .9, .10).torno([[.02,1.95],[.13,1.88],[.17,1.72],[.13,1.58],[.28,1.48],[.27,1.2],[.24,.9],[.30,.5],[.26,.15]], 12, Vector3.ZERO, 1, .85); b.m(Color(.01,.01,.02), 18, 0, 1).esf(Vector3(0,1.73,.08), Vector3(.105,.13,.10), 8, 6); b.m(Color(.75,1,1), 17, 0, .5, 1.1); for s in [-1, 1]: b.esf(Vector3(.045 * s,1.75,.17), Vector3(.025,.016,.012), 5, 4)
			for i in 9: var a := TAU * i / 9.0; b.m(W * .6, 18, 0, .9, .16).cristal(Vector3(cos(a) * .24,.30,sin(a) * .2), Vector3(cos(a) * .1,-.45 - .2 * (i % 2),sin(a) * .1), .07, 4)
			for s in [-1.0, 1.0]: b.p(3 if s < 0 else 5).m(W * .75, 18, 0, .9, .10).tubo(Vector3(.25 * s,1.44,0), Vector3(.34 * s,.98,.02), .07, .13, 8, false); b.m(W, 20, 0, .6, .25); for k in 3: b.cristal(Vector3((.30 + k * .035) * s,1.0,.02), Vector3(0,-.22,.02), .014, 4)
			return 3
		"golem":
			b.p(0).m(W * .7, 4, 0, .9).pedra(Vector3(0,.95,0), Vector3(.36,.24,.28), 3); b.p(1).pedra(Vector3(0,1.45,0), Vector3(.62,.50,.42), 4, 10, 7); b.m(G, 9, 0, .4, .9).cristal(Vector3(0,1.40,.34), Vector3(0,.18,.06), .09, 5); b.m(W * .75, 4, 0, .9)
			for s in [-1.0, 1.0]: b.p(3 if s < 0 else 5).pedra(Vector3(.62 * s,1.62,0), Vector3(.30,.28,.30), 5 + int(s)); b.pedra(Vector3(.66 * s,1.30,0), Vector3(.17,.26,.18), 8 + int(s)); b.p(b.pt + 1).pedra(Vector3(.68 * s,.90,.06), Vector3(.24,.34,.25), 11 + int(s)); b.pedra(Vector3(.68 * s,.58,.10), Vector3(.22,.16,.24), 15 + int(s))
			for s in [-1.0, 1.0]: b.p(7 if s < 0 else 9).pedra(Vector3(.22 * s,.72,0), Vector3(.19,.26,.20), 19 + int(s)); b.p(b.pt + 1).pedra(Vector3(.23 * s,.26,.03), Vector3(.21,.28,.25), 22 + int(s))
			b.p(2).pedra(Vector3(0,1.98,.12), Vector3(.21,.20,.22), 30); b.m(G, 17, 0, .5, 1.0); for s in [-1, 1]: b.esf(Vector3(.075 * s,2.0,.31), Vector3(.035,.02,.02), 5, 4)
			return 0
		"ent":
			b.p(0).m(W * .6, 16, 0, .95).tubo(Vector3(0,.85,0), Vector3(0,1.1,0), .24, .28, 9); b.p(1).tubo(Vector3(0,1.05,0), Vector3(0,1.75,-.02), .27, .33, 10); b.m(G, 17, 0, .5, .7).caixa(Vector3(0,1.38,.30), Vector3(.06,.30,.05), .3); b.m(W * .6, 16, 0, .95)
			for i in 9: var a := r.randf() * TAU; b.tubo(Vector3(cos(a) * .2,1.7,sin(a) * .2), Vector3(cos(a) * .55,2.2 + r.randf() * .5,sin(a) * .5), .06, .01, 5)
			for s in [-1.0, 1.0]: b.p(3 if s < 0 else 5).tubo(Vector3(.3 * s,1.55,0), Vector3(.42 * s,1.12,.02), .13, .10, 7); b.p(b.pt + 1).tubo(Vector3(.42 * s,1.14,.02), Vector3(.46 * s,.70,.08), .11, .15, 7); for k in 4: b.cristal(Vector3((.40 + k * .05) * s,.72,.08), Vector3(.02 * s,-.32,.06), .035, 4)
			for s in [-1.0, 1.0]: b.p(7 if s < 0 else 9).tubo(Vector3(.14 * s,.95,0), Vector3(.17 * s,.5,.02), .14, .12, 7); b.p(b.pt + 1).tubo(Vector3(.17 * s,.52,.02), Vector3(.18 * s,.0,.0), .12, .19, 7); for k in 4: var a := k * 1.57; b.cristal(Vector3(.18 * s,.10,0), Vector3(cos(a) * .26,-.08,sin(a) * .26), .06, 4)
			b.p(2).m(W * .65, 16, 0, .9).esf(Vector3(0,1.78,.18), Vector3(.17,.21,.15), 9, 6); b.m(G, 17, 0, .5, 1.0); for s in [-1, 1]: b.esf(Vector3(.06 * s,1.81,.31), Vector3(.028,.04,.02), 5, 4)
			return 0
		"morcego":
			b.p(0).m(W * .7, 0, 0, .9).esf(Vector3(0,1.2,0), Vector3(.15,.16,.22), 9, 6); b.esf(Vector3(0,1.30,.22), Vector3(.12,.12,.12), 8, 6); b.cristal(Vector3(0,1.27,.31), Vector3(0,-.03,.17), .045, 4); for s in [-1.0, 1.0]: b.cristal(Vector3(.06 * s,1.38,.2), Vector3(.05 * s,.18,-.03), .04, 4); b.cristal(Vector3(.05 * s,1.1,-.1), Vector3(.02 * s,-.25,.05), .025, 4)
			b.m(G, 17, 0, .5, 1.0); for s in [-1, 1]: b.esf(Vector3(.05 * s,1.33,.32), Vector3.ONE * .022, 5, 4)
			b.m(W * .55, 0, 0, .9).cristal(Vector3(0,1.18,-.18), Vector3(0,-.05,-.4), .07, 4)
			for s in [-1.0, 1.0]:
				b.p(3 if s < 0 else 5); var a := Vector3(.12 * s,1.24,.05); var e := [Vector3(.55 * s,1.42,.18), Vector3(1.15 * s,1.30,-.05), Vector3(.95 * s,1.15,-.38), Vector3(.62 * s,1.14,-.46), Vector3(.30 * s,1.14,-.40)]
				b.m(W * .5, 20, 0, .7); for i in 4: b.tri(a, e[i], e[i + 1], .8 + .1 * i)
				b.m(W * .8, 20, 0, .6).tubo(a, e[0], .035, .025, 5); b.tubo(e[0], e[1], .025, .006, 5)
			return 4
		"olho":
			b.p(0).m(Color(.92,.86,.80), 20, 0, .35).esf(Vector3(0,1.25,0), Vector3.ONE * .42, 14, 10); b.m(W, 9, 0, .3, .55).esf(Vector3(0,1.25,.27), Vector3(.21,.21,.17), 12, 8); b.m(Color(.01,.0,.02), 17, 0, .1).esf(Vector3(0,1.25,.41), Vector3(.075,.13,.05), 9, 6); b.m(W * .5, 20, 0, .8)
			for i in 12: var a := TAU * i / 12.0; b.cristal(Vector3(cos(a) * .33,1.25 + sin(a) * .33,.05), Vector3(cos(a) * .26,sin(a) * .26,-.12), .07, 5)
			b.p(3); for i in 7: var a := TAU * i / 7.0; var o := Vector3(cos(a) * .22,.95,sin(a) * .2); for k in 4: var e := o + Vector3(cos(a) * .03,-.2,sin(a) * .03); b.tubo(o, e, .06 - k * .013, .047 - k * .013, 6, false); o = e
			return 7
		"gosma":
			b.p(0).m(W * .8, 9, 0, .15, .10).torno([[.0,.95],[.28,.88],[.48,.62],[.60,.28],[.66,.04],[.5,.0]], 14); b.m(W, 9, 0, .2, .7).esf(Vector3(0,.42,.12), Vector3(.17,.17,.17), 8, 6); b.m(Color(.01,.02,.01), 17, 0, .2); for s in [-1, 1]: b.esf(Vector3(.17 * s,.55,.46), Vector3(.05,.08,.05), 6, 5)
			b.m(Color(.8,.78,.7), 20, 0, .6).cristal(Vector3(-.2,.7,-.2), Vector3(-.12,.35,-.1), .04, 5); return 5
		"serpente":
			var a := Vector3(0,.18,-1.7); for i in 14: var k := i / 13.0; var e := Vector3(0, .18 + smoothstep(.72, 1.0, k) * .75, -1.7 + k * 2.1); b.p(0).m(W * (.7 + .14 * (i % 2)), 20, .1, .4).tubo(a, e, .04 + .16 * sin(minf(1.0, k * 1.5) * PI * .5), .05 + .16 * sin(minf(1.0, (k + .07) * 1.5) * PI * .5), 9, false); b.m(W * .5, 20, 0, .6).cristal(e + Vector3(0,.13,0), Vector3(0,.15,-.10), .035, 4); a = e
			b.p(1).m(W * .85, 20, .1, .4).esf(Vector3(0,1.0,.50), Vector3(.22,.16,.28), 10, 7); b.caixa(Vector3(0,.92,.72), Vector3(.22,.08,.26), .8, .8); for s in [-1.0, 1.0]: b.cristal(Vector3(.10 * s,1.08,.42), Vector3(.14 * s,.18,-.22), .05, 4); b.m(Color(.95,.92,.85), 20).cristal(Vector3(.07 * s,.90,.80), Vector3(0,-.14,.02), .02, 4); b.m(W * .85, 20, .1, .4)
			b.m(G, 17, 0, .5, 1.0); for s in [-1, 1]: b.esf(Vector3(.12 * s,1.06,.68), Vector3.ONE * .032, 5, 4)
			return 6
	return 0
