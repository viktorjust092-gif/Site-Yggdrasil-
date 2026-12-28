class_name Icone
## Desenhos vetoriais das habilidades, itens e menus.
static func _l(c: CanvasItem, o: Vector2, r: float, pts: Array, cor: Color, w := .11, fecha := false) -> void:
	var a := PackedVector2Array()
	for p in pts:
		a.append(o + Vector2(p[0], p[1]) * r)
	if fecha:
		a.append(a[0])
	c.draw_polyline(a, cor, maxf(1.5, w * r), true)
static func _f(c: CanvasItem, o: Vector2, r: float, pts: Array, cor: Color) -> void:
	var a := PackedVector2Array()
	for p in pts:
		a.append(o + Vector2(p[0], p[1]) * r)
	c.draw_colored_polygon(a, cor)
static func _a(c: CanvasItem, o: Vector2, r: float, a0: float, a1: float, cor: Color, w := .11) -> void:
	c.draw_arc(o, r, a0, a1, 24, cor, maxf(1.5, w * r), true)
static func hab(c: CanvasItem, id: String, o: Vector2, r: float, viva := true) -> void:
	var h := G.hab(id)
	var cor: Color = Classes.EL[G.hab_el(id)].c
	var fd := Color(.06,.05,.07).lerp(cor, .20)
	if not viva:
		cor = cor.lerp(Color(.35,.34,.36), .8)
		fd = Color(.08,.08,.09)
	c.draw_circle(o, r, Color(0,0,0,.6))
	c.draw_circle(o, r * .94, fd)
	c.draw_circle(o + Vector2(0, r * .25), r * .6, Color(cor, .10))
	tipo(c, h[1], o, r * .56, cor.lerp(Color.WHITE, .35), int(id.split(":")[1]))
static func tipo(c: CanvasItem, t: String, o: Vector2, r: float, k: Color, v := 0) -> void:
	match t:
		"arco":
			for i in 2:
				_a(c, o + Vector2(-.3 + i * .3, .3) * r, r * (1.0 - i * .25), -PI * .75 - v * .1, PI * .08, k, .16)
		"giro":
			for i in 3:
				_a(c, o, r * .85, TAU * i / 3.0, TAU * i / 3.0 + 1.5, k, .18)
			c.draw_circle(o, r * .2, k)
		"proj":
			for i in 3:
				var y := (i - 1) * .55
				_l(c, o, r, [[-.8, y], [.55, y]], k, .10)
				_f(c, o, r, [[.95, y], [.45, y - .2], [.45, y + .2]], k)
		"bomba":
			c.draw_circle(o + Vector2(-.1, .2) * r, r * .62, k)
			_l(c, o, r, [[.25, -.3], [.5, -.65], [.85, -.6]], k, .12)
			c.draw_circle(o + Vector2(.88, -.62) * r, r * .16, Color(1,.9,.5))
		"nova":
			_a(c, o, r * .4, 0, TAU, k, .2)
			for i in 8:
				var a := TAU * i / 8
				_l(c, o, r, [[cos(a) * .62, sin(a) * .62], [cos(a), sin(a)]], k, .14)
		"alvo":
			_l(c, o, r, [[-.35,-1], [.1,.25]], k, .2)
			_l(c, o, r, [[.35,-1], [.15,-.1]], k, .1)
			c.draw_set_transform(o + Vector2(.12, .55) * r, 0, Vector2(1, .4))
			c.draw_arc(Vector2.ZERO, r * .75, 0, TAU, 24, k, r * .16, true)
			c.draw_set_transform(Vector2.ZERO)
		"zona":
			for i in 3:
				c.draw_set_transform(o + Vector2(0, .5) * r, 0, Vector2(1, .42))
				c.draw_arc(Vector2.ZERO, r * (.35 + i * .32), 0, TAU, 24, Color(k, 1 - i * .25), r * .12, true)
				c.draw_set_transform(Vector2.ZERO)
				_l(c, o, r, [[-.5 + i * .5, .1], [-.5 + i * .5, -.55 - (i % 2) * .3]], k, .1)
		"investida":
			for i in 3:
				_l(c, o, r, [[-.75 + i * .55, -.6], [-.2 + i * .55, 0], [-.75 + i * .55, .6]], Color(k, .4 + i * .3), .18)
		"salto":
			_a(c, o + Vector2(0, .35) * r, r * .8, PI, TAU, k, .15)
			_f(c, o, r, [[.8, .85], [.45, .3], [1.12, .3]], k)
		"cadeia":
			_l(c, o, r, [[-.9, -.5], [-.25, .1], [-.05, -.5], [.4, .5], [.55, -.05], [.95, .3]], k, .14)
			for p in [[-.9,-.5],[.95,.3]]:
				c.draw_circle(o + Vector2(p[0], p[1]) * r, r * .17, k)
		"feixe":
			_l(c, o, r, [[-.95, .75], [.95, -.75]], Color(k, .35), .5)
			_l(c, o, r, [[-.95, .75], [.95, -.75]], k, .18)
		"invoca":
			c.draw_circle(o + Vector2(0, -.2) * r, r * .6, k)
			_f(c, o, r, [[-.35, .2], [.35, .2], [.28, .75], [-.28, .75]], k)
			for s in [-1, 1]:
				c.draw_circle(o + Vector2(.24 * s, -.15) * r, r * .16, Color(.05,.04,.06))
		"furia":
			_f(c, o, r, [[0,-1], [.45,-.25], [.7,.25], [.45,.8], [0,.95], [-.45,.8], [-.7,.25], [-.3,-.1]], k)
			_f(c, o, r, [[.05,-.1], [.3,.35], [.18,.75], [-.18,.75], [-.3,.4]], Color(.08,.05,.07))
		"orbita":
			_a(c, o, r * .75, 0, TAU, Color(k, .4), .07)
			c.draw_circle(o, r * .22, k)
			for i in 4:
				var a := TAU * i / 4 + .5
				c.draw_circle(o + Vector2(cos(a), sin(a)) * r * .75, r * .17, k)
		"mina":
			for p in [[-.5,.35],[.5,.35],[0,-.45]]:
				c.draw_circle(o + Vector2(p[0], p[1]) * r, r * .28, k)
				c.draw_circle(o + Vector2(p[0], p[1]) * r, r * .1, Color(.1,.05,.05))
		"totem":
			_f(c, o, r, [[-.3,.9], [-.22,-.4], [0,-.95], [.22,-.4], [.3,.9]], k)
			_l(c, o, r, [[-.7,-.1], [0,.12], [.7,-.1]], k, .14)
static func item(c: CanvasItem, it: Dictionary, o: Vector2, r: float) -> void:
	var k: Color = Itens.RAR[it.r][1]
	var m := k.lerp(Color(.85,.85,.82), .45)
	match it.s:
		"arma":
			arma(c, it.t, o, r, m)
		"elmo":
			_a(c, o, r * .65, PI, TAU, m, .25)
			_f(c, o, r, [[-.75,0], [.75,0], [.6,.7], [.2,.7], [.2,.25], [-.2,.25], [-.2,.7], [-.6,.7]], m)
		"peito":
			_f(c, o, r, [[-.8,-.75], [-.3,-.6], [0,-.4], [.3,-.6], [.8,-.75], [.65,0], [.45,.85], [-.45,.85], [-.65,0]], m)
			_l(c, o, r, [[0,-.4], [0,.8]], Color(0,0,0,.4), .07)
		"luvas":
			_f(c, o, r, [[-.4,.8], [-.45,0], [-.85,-.3], [-.65,-.5], [-.35,-.3], [-.3,-.85], [.4,-.85], [.45,.8]], m)
			_l(c, o, r, [[-.4,.35], [.45,.35]], Color(0,0,0,.4), .1)
		"botas":
			_f(c, o, r, [[-.35,-.85], [.25,-.85], [.25,.2], [.85,.5], [.85,.8], [-.4,.8]], m)
		"capa":
			_f(c, o, r, [[-.35,-.8], [.35,-.8], [.75,.85], [.35,.6], [0,.9], [-.35,.6], [-.75,.85]], m)
		"amuleto":
			_a(c, o + Vector2(0,-.35) * r, r * .55, PI * .9, TAU + .3, m, .1)
			_f(c, o, r, [[0,-.05], [.4,.4], [0,.9], [-.4,.4]], k)
		"anel":
			_a(c, o + Vector2(0,.2) * r, r * .5, 0, TAU, m, .2)
			_f(c, o, r, [[0,-.85], [.3,-.55], [0,-.2], [-.3,-.55]], k)
		"reliquia":
			_f(c, o, r, [[0,-.9], [.6,-.3], [.45,.5], [0,.9], [-.45,.5], [-.6,-.3]], m)
			_l(c, o, r, [[0,-.9], [0,.9]], Color(0,0,0,.35), .07)
			_l(c, o, r, [[-.6,-.3], [0,0], [.6,-.3]], Color(0,0,0,.35), .07)
static func arma(c: CanvasItem, t: String, o: Vector2, r: float, m: Color) -> void:
	var cb := Color(.50,.34,.22)
	match t:
		"espada","montante":
			_f(c, o, r, [[.8,-.9], [.75,-.55], [-.3,.45], [-.5,.25], [.5,-.8]], m)
			_l(c, o, r, [[-.7,.05], [-.1,.65]], cb, .16)
			_l(c, o, r, [[-.42,.38], [-.85,.82]], cb, .16)
		"machado","machados":
			_l(c, o, r, [[-.7,.9], [.45,-.75]], cb, .15)
			_f(c, o, r, [[.1,-.75], [.75,-.95], [.95,-.2], [.55,.15], [.3,-.35]], m)
			if t == "machados":
				_f(c, o, r, [[.2,-.45], [-.15,-1], [-.65,-.55], [-.2,-.1]], m)
		"foice":
			_l(c, o, r, [[-.75,.9], [.35,-.7]], cb, .13)
			_f(c, o, r, [[.3,-.85], [-.2,-.95], [-.75,-.6], [-.95,-.05], [-.6,-.4], [-.1,-.6], [.35,-.5]], m)
		"martelo":
			_l(c, o, r, [[-.75,.9], [.35,-.35]], cb, .16)
			_f(c, o, r, [[-.15,-.6], [.35,-1], [.95,-.3], [.45,.1]], m)
		"lanca":
			_l(c, o, r, [[-.85,.9], [.5,-.55]], cb, .11)
			_f(c, o, r, [[.95,-.98], [.72,-.3], [.5,-.5], [.3,-.72]], m)
		"adagas":
			for s in [-1, 1]:
				_f(c, o, r, [[.75 * s,-.8], [.15 * s,.35], [-.05 * s,.15]], m)
				_l(c, o, r, [[.1 * s,.2], [-.35 * s,.85]], cb, .15)
		"manoplas":
			_f(c, o, r, [[-.6,-.6], [.6,-.6], [.7,.2], [.4,.8], [-.4,.8], [-.7,.2]], m)
			for i in 3:
				_l(c, o, r, [[-.3 + i * .3,-.6], [-.3 + i * .3,0]], Color(0,0,0,.45), .07)
		"chicote":
			_a(c, o + Vector2(.1,-.1) * r, r * .7, -2.2, 2.4, m, .1)
			_a(c, o + Vector2(.1,-.1) * r, r * .38, -.8, 3.4, m, .1)
			_l(c, o, r, [[-.4,.45], [-.85,.9]], cb, .2)
		"arco":
			_a(c, o + Vector2(-.45,0) * r, r * .95, -1.15, 1.15, cb, .13)
			_l(c, o, r, [[-.06,-.87], [-.06,.87]], m, .05)
			_l(c, o, r, [[-.6,0], [.9,0]], m, .08)
		"besta":
			_a(c, o + Vector2(0,.35) * r, r * .85, -2.5, -.64, m, .13)
			_l(c, o, r, [[0,-.8], [0,.9]], cb, .18)
			_l(c, o, r, [[-.68,-.16], [0,.25], [.68,-.16]], m, .05)
		"pistolas","bacamarte":
			_f(c, o, r, [[-.9,-.45], [.95,-.45], [.95,-.15 if t == "pistolas" else .05], [-.2,-.1], [-.45,.75], [-.85,.65], [-.65,-.05]], cb)
			_l(c, o, r, [[-.3,-.35], [.95,-.35]], m, .2)
		"canhao":
			_f(c, o, r, [[-.9,-.35], [.9,-.6], [.9,.35], [-.9,.25]], m)
			c.draw_circle(o + Vector2(.9,-.12) * r, r * .3, Color(.05,.04,.04))
			_l(c, o, r, [[-.4,.25], [-.6,.85]], cb, .2)
		"bomba":
			c.draw_circle(o + Vector2(-.05,.2) * r, r * .6, m.darkened(.4))
			_l(c, o, r, [[.25,-.3], [.5,-.7]], cb, .13)
			c.draw_circle(o + Vector2(.55,-.78) * r, r * .17, Color(1,.7,.25))
		"cajado","varinha":
			_l(c, o, r, [[-.7,.9], [.35,-.45]], cb, .14)
			c.draw_circle(o + Vector2(.5,-.62) * r, r * (.32 if t == "cajado" else .2), m)
			_a(c, o + Vector2(.5,-.62) * r, r * .5, 1.2, 5.4, cb, .1)
		"grimorio":
			_f(c, o, r, [[-.7,-.75], [.65,-.75], [.65,.75], [-.7,.75]], cb)
			_l(c, o, r, [[-.45,-.75], [-.45,.75]], m, .08)
			_f(c, o, r, [[.1,-.35], [.35,0], [.1,.35], [-.15,0]], m)
		"alaude":
			c.draw_circle(o + Vector2(-.25,.35) * r, r * .52, cb)
			_l(c, o, r, [[-.1,.15], [.8,-.85]], m, .16)
			c.draw_circle(o + Vector2(-.2,.3) * r, r * .16, Color(.08,.05,.04))
		"sino":
			_f(c, o, r, [[-.2,-.8], [.2,-.8], [.45,-.1], [.8,.55], [-.8,.55], [-.45,-.1]], m)
			c.draw_circle(o + Vector2(0,.7) * r, r * .17, cb)
