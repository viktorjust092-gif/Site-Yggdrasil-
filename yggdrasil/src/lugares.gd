class_name Lugares
## Lugares do mundo: monta o cenario (em segundo plano) e lista os pontos de interacao em bk.pi
static func monta(bk: Dictionary, L: Dictionary, B: Dictionary, R: RandomNumberGenerator) -> void:
	var c: Vector2 = L.p; var ri: float = L.r; var F: Color = B.fol[0]; bk.pi = []
	var ob := func(t: String, d: Vector2, g := 0.0, e := 1.0, v := -1) -> void: var p := c + d; Mundo.objeto(bk.props, bk.obs, bk.luz, t, Vector3(p.x, Terra.ponto(p.x, p.y).x - .03, p.y), g, e, F * R.randf_range(.8, 1.2), v, R.randf())
	var anel := func(t: String, n: int, r: float, e := 1.0, tg := true, j := .0) -> void: for i in n: var a: float = TAU * i / n + R.randf_range(-j, j) + L.p.x; ob.call(t, Vector2(cos(a), sin(a)) * r * R.randf_range(1.0 - j, 1.0 + j), -a + (PI * .5 if tg else R.randf() * TAU), e)
	var pt := func(t: String, d: Vector2, txt: String) -> void: bk.pi.append({t = t, p = c + d, x = txt, i = bk.pi.size()})
	match L.t:
		"vila":
			if L.b == 0:
				ob.call("tronco", Vector2(-19, -19)); for d in [[-14,8,.8],[9,-15,-.5],[17,3,-1.6]]: ob.call("casa", Vector2(d[0], d[1]), d[2])
				for a in [0.3, 1.4, 3.6, 5.2]: ob.call("raiz", Vector2(-19, -19) + Vector2(cos(a), sin(a)) * 15.0, -a, 1.3)
			else: for d in [[-13,6],[10,-13],[14,8]]: ob.call("tenda", Vector2(d[0], d[1]), R.randf() * TAU, 1.15); anel.call("raiz", 2, 20.0, .8)
			ob.call("fogueira", Vector2(0, 0)); anel.call("lanterna", 6, 9.5); anel.call("lanterna", 7, 20.0); anel.call("caixa", 3, 16.0, .9, false, .1); anel.call("barril", 4, 15.0, 1.0, false, .12); ob.call("carroca", Vector2(12, -4), .6); anel.call("estandarte", 4, 13.0)
			ob.call("bigorna", Vector2(-7, -3), .4); pt.call("ferreiro", Vector2(-7, -1.8), "Forja"); ob.call("banca", Vector2(6.5, 5.5), -2.4); pt.call("loja", Vector2(5.2, 4.2), "Mercadora"); ob.call("altar", Vector2(6, -6.5)); pt.call("fusao", Vector2(6, -5), "Altar da Fusão"); ob.call("portal", Vector2(-3, 10), 0.0); pt.call("viagem", Vector2(-3, 9), "Portal das Raízes"); ob.call("poco", Vector2(-10, 13) if L.b else Vector2(3, 14)); pt.call("contrato", Vector2(1.8, -7.6), "Quadro de contratos"); ob.call("totem", Vector2(1.8, -8.8)); pt.call("npc", Vector2(2.6, 1.6), "")
		"busca": ob.call("altar", Vector2.ZERO, 0, .8); anel.call("pilarq", 5, 7.0, 1.0, false, .15); anel.call("velas", 4, 3.2); anel.call("lanterna", 2, 5.0); anel.call("flor", 6, 4.5, 1.2, false, .3); pt.call("busca", Vector2(0, 1.6), "Examinar")
		"defesa": ob.call("fogueira", Vector2.ZERO, 0, 1.3); anel.call("muro", 5, 10.5, .9); anel.call("braseiro", 4, 7.0); anel.call("espada", 5, 5.5, 1.0, false, .3); pt.call("defesa", Vector2(0, 2), "Acender e defender")
		"chefe": anel.call("pilar", 9, 21.0, 1.25); anel.call("braseiro", 6, 17.0, 1.2); anel.call("estatua", 3, 24.0, 1.4); anel.call("raiz", 4, 27.0, 1.2); anel.call("cranios", 5, 14.0, 1.2, false, .2); pt.call("chefe", Vector2.ZERO, "Desafiar o Guardião")
		"ruina": anel.call("muro", 6, ri * .75, 1.0, true, .12); anel.call("pilar", 3, ri * .45, 1.0, false, .2); anel.call("pilarq", 4, ri * .55, 1.0, false, .3); anel.call("braseiro", 2, ri * .3); if L.s < .4: ob.call("arco", Vector2(0, ri * .85))
		"campo": anel.call("tenda", 4, ri * .7, 1.0, true, .1); ob.call("fogueira", Vector2.ZERO); anel.call("estandarte", 3, ri * .5); anel.call("caixa", 3, ri * .5, 1.0, false, .3); anel.call("barril", 4, ri * .55, 1.0, false, .3); anel.call("cerca", 7, ri * .95); anel.call("totem", 2, ri * .35)
		"cemiterio": 
			for i in 16: ob.call("lapide", Vector2((i % 4 - 1.5) * 3.4 + R.randfn() * .4, (i / 4 - 1.5) * 3.8 + R.randfn() * .4), R.randf_range(-.15, .15))
			anel.call("cruz", 4, ri * .8, 1.1, false, .1); anel.call("velas", 5, ri * .4, 1.0, false, .4); anel.call("cerca", 9, ri); ob.call("estatua", Vector2(0, -ri * .8)); anel.call("seca", 3, ri * 1.05, 1.0, false)
		"santuario": ob.call("altar", Vector2.ZERO, 0, 1.3); anel.call("pilar", 6, 8.5); anel.call("velas", 6, 3.5); anel.call("braseiro", 3, 6.0); pt.call("santuario", Vector2(0, 2.2), "Santuário da Raiz")
		"mercador": ob.call("carroca", Vector2(-2, -2), .5); ob.call("banca", Vector2(2, 0), .3); ob.call("fogueira", Vector2(-1, 4)); anel.call("lanterna", 3, 5.5); pt.call("loja", Vector2(2, 2.2), "Mercador errante")
		"fenda": ob.call("portal", Vector2.ZERO, L.s * TAU, 1.2); anel.call("cristal", 6, 7.0, .8, false, .2); anel.call("pilarq", 3, 9.0); pt.call("fenda", Vector2(sin(L.s * TAU), cos(L.s * TAU)) * 1.8, "Entrar na Fenda")
		"raizv": ob.call("raiz", Vector2(0, -3), L.s * TAU, 1.5); ob.call("raiz", Vector2(3, 4), L.s * TAU + 1.6, 1.2); anel.call("flor", 14, 6.0, 1.3, false, .5); ob.call("poco", Vector2(-4, 2)); pt.call("seiva", Vector2(-4, 4), "Beber da seiva")
		"obeliscos":
			for i in 4: var a := PI * .5 * i + .4; ob.call("obelisco", Vector2(cos(a), sin(a)) * 8.0, -a); pt.call("obelisco", Vector2(cos(a), sin(a)) * 6.3, "Tocar o obelisco")
			ob.call("altar", Vector2.ZERO)
		"nemesis": anel.call("costela", 3, ri * .7, 1.1, true, .1); anel.call("cranios", 8, ri * .5, 1.2, false, .3); anel.call("espada", 7, ri * .6, 1.1, false, .3); anel.call("braseiro", 3, ri * .4)
		"memoria":
			var q := int(L.s * 4)
			if q == 0: ob.call("estatua", Vector2.ZERO); anel.call("velas", 3, 2.4)
			elif q == 1: ob.call("folha", Vector2.ZERO, 0, 1.5); ob.call("lapide", Vector2(1.6, 1.4)); anel.call("flor", 6, 2.5, 1.0, false, .3)
			elif q == 2: ob.call("casa", Vector2(0, -3)); anel.call("cerca", 4, 7.0); ob.call("lanterna", Vector2(2.6, 1.0))
			else: ob.call("sino", Vector2(0, -1)); anel.call("pilarq", 3, 5.0)
			pt.call("memoria", Vector2(0, 2.4), "Lembrar")
		"caravana": for i in 3: ob.call("carroca", Vector2(i * 3.6 - 3.6, sin(i * 2.0)), 1.5 + i * .2)
		"juramento": ob.call("espada", Vector2.ZERO, 0, 2.2, 1); anel.call("pilarq", 6, 9.0, 1.1, false, .1); anel.call("lanterna", 4, 6.0); pt.call("juramento", Vector2(0, 1.5), "Fazer o Juramento")
		"poco": ob.call("poco", Vector2.ZERO, 0, 1.3); anel.call("lanterna", 3, 4.5); anel.call("flor", 6, 3.5, 1.0, false, .3); pt.call("sorte", Vector2(0, 2), "Atirar ouro no poço")
		"tita": ob.call("tita", Vector2.ZERO, L.s * TAU, 1.5); ob.call("lamina", Vector2(ri * .6, 2)); anel.call("flor", 8, ri * .6, 1.2, false, .3); for i in 5: bk.obs.append(Vector3(c.x + sin(L.s * TAU) * -5.2, c.y + cos(L.s * TAU) * -5.2, 2.6))
		"laminas": ob.call("lamina", Vector2.ZERO, L.s * TAU, .8); anel.call("espada", 18, ri * .55, 1.0, false, .5); anel.call("estandarte", 4, ri * .7)
		"jardim": anel.call("flor", 40, ri * .6, 1.3, false, .7); anel.call("folha", 3, ri * .8, 1.1, false); ob.call("lanterna", Vector2(1.5, 0)); ob.call("lapide", Vector2(0, -1)); pt.call("jardim", Vector2(0, 1.2), "Sentar um pouco")
