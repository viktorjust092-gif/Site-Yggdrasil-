class_name Models extends RefCounted
## Personagens e armas montados por primitivas; malhas em cache por tipo.
static var cache := {}
const BRASS := Color(.78, .56, .28, .5)
const DARK := Color(.13, .13, .15, .7)
const STEEL := Color(.5, .54, .58, .5)
const COPPER := Color(.72, .4, .24, .5)
const LEATHER := Color(.3, .18, .11, 1)

static func part(key: String, f: Callable) -> ArrayMesh:
	if not cache.has(key):
		var k := Kit.new(); k.soft = true; k.dm = 1; f.call(k); cache[key] = k.mesh()
	return cache[key]

static func add(parent: Node3D, nm: String, p: Vector3, m: ArrayMesh, mt: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.name = nm; i.mesh = m; i.position = p; i.material_override = mt
	parent.add_child(i); return i

## Devolve {root, mat, parts}
static func creature(id: String, d: Dictionary, glow: Color) -> Dictionary:
	var root := Node3D.new(); var mt := Kit.mat_dyn(); var P := {}
	var k0: Color = d.col.lightened(.14); k0.a = 1.0
	var g := glow; g.a = 0.0
	var ai: String = d.get("ai", "boss")
	if ai == "fly":
		P.body = add(root, "body", Vector3.ZERO, part(id + "b", func(k: Kit):
			k.ball(Vector3.ZERO, Vector3(.24, .2, .34), Color(k0, .5)); k.ball(Vector3(0, 0, -.3), Vector3(.13, .13, .1), g)
			k.cyl(Vector3(0, -.02, .5), .07, .7, BRASS, .3, Vector3(PI / 2, 0, 0)); k.ring(Vector3(0, 0, -.27), .17, .04, BRASS, Vector3(PI / 2, 0, 0))
			k.cyl(Vector3(0, -.2, -.2), .035, .35, STEEL, 1, Vector3(PI / 2, 0, 0))), mt)
		for s in [-1, 1]:
			P["wing%d" % s] = add(root, "w%d" % s, Vector3(.15 * s, .15, 0), part(id + "w%d" % s, func(k: Kit):
				k.box(Vector3(.4 * s, 0, -.08), Vector3(.75, .015, .16), Color(.5, .8, .85, .4)); k.box(Vector3(.36 * s, 0, .14), Vector3(.65, .015, .13), Color(.5, .8, .85, .4))), mt)
	elif ai == "turret":
		add(root, "base", Vector3.ZERO, part(id + "s", func(k: Kit):
			k.cyl(Vector3(0, .1, 0), .5, .2, DARK); k.cyl(Vector3(0, .5, 0), .14, .8, BRASS)
			for i in 3: k.box(Vector3(cos(i * TAU / 3) * .35, .25, sin(i * TAU / 3) * .35), Vector3(.12, .3, .12), COPPER)), mt)
		P.body = add(root, "body", Vector3(0, 1.1, 0), part(id + "b", func(k: Kit):
			k.ball(Vector3.ZERO, Vector3(.34, .3, .38), Color(k0, .5)); k.ball(Vector3(0, .12, -.3), Vector3(.1, .1, .08), g); k.gear(Vector3(.36, 0, 0), .24, .06, BRASS, Vector3(0, 0, PI / 2))
			for s in [-.12, .12]: k.cyl(Vector3(s, -.08, -.55), .05, .6, STEEL, 1, Vector3(PI / 2, 0, 0))), mt)
	elif d.get("quad", false):
		P.body = add(root, "body", Vector3(0, .62, 0), part(id + "b", func(k: Kit):
			k.cyl(Vector3(0, 0, 0), .2, .85, Color(k0, .5), .8, Vector3(-PI / 2, 0, 0)); k.gear(Vector3(0, .22, .2), .2, .07, BRASS, Vector3(0, 0, PI / 2), 8)
			k.box(Vector3(0, .18, -.58), Vector3(.24, .24, .3), Color(k0, .5)); k.box(Vector3(0, .1, -.8), Vector3(.16, .1, .24), STEEL); k.box(Vector3(0, .02, -.78), Vector3(.14, .04, .2), DARK)
			for s in [-1, 1]: k.ball(Vector3(.09 * s, .22, -.73), Vector3.ONE * .045, g); k.box(Vector3(.09 * s, .36, -.52), Vector3(.05, .16, .08), COPPER)
			k.cyl(Vector3(0, .2, .55), .025, .4, BRASS, .5, Vector3(.7, 0, 0))), mt)
		var li := 0
		for q in [Vector3(-.17, .55, -.3), Vector3(.17, .55, -.3), Vector3(.17, .55, .32), Vector3(-.17, .55, .32)]:
			P[["legL", "legR", "armL", "armR"][li]] = add(root, "l%d" % li, q, part(id + "l", func(k: Kit): k.cyl(Vector3(0, -.14, 0), .05, .3, STEEL); k.cyl(Vector3(0, -.4, .03), .035, .28, BRASS)), mt); li += 1
	else:
		_human(id, d, root, mt, P, k0, g)
	root.scale = Vector3.ONE * float(d.get("size", 1.0))
	return {root = root, mat = mt, parts = P}

static func _human(id: String, d: Dictionary, root: Node3D, mt: Material, P: Dictionary, k0: Color, g: Color) -> void:
	var arm: String = d.get("arm", "nada"); var hd: int = d.get("head", 0)
	var heavy: bool = float(d.get("size", 1.0)) > 1.05
	var dk := Color(k0.r * .55, k0.g * .55, k0.b * .55, 1)
	var w := .3 if heavy else .22
	P.body = add(root, "body", Vector3(0, .95, 0), part(id + "b", func(k: Kit):
		k.cyl(Vector3(0, .28, 0), w, .6, k0, 1.25, Vector3.ZERO, 8); k.cyl(Vector3(0, -.12, 0), w * 1.35, .42, dk, .72, Vector3.ZERO, 8)
		k.cyl(Vector3(0, .0, 0), w * 1.06, .08, LEATHER, 1, Vector3.ZERO, 8); k.box(Vector3(0, 0, -w * 1.02), Vector3(.1, .09, .04), BRASS)
		k.box(Vector3(0, .35, -w * 1.02), Vector3(.05, .34, .05), g) # costura luminosa: a gravacao aparecendo
		k.box(Vector3(.07, .24, -w * 1.0), Vector3(.12, .03, .05), g)
		for s in [-1, 1]:
			k.ball(Vector3(s * w * 1.35, .52, 0), Vector3(.13, .1, .13) * (1.4 if heavy else 1.0), BRASS if heavy else Color(k0, .8))
			k.box(Vector3(s * w * .55, .3, -w * .95), Vector3(.05, .5, .04), LEATHER)
		k.dm = 0 if heavy else 1
		for i in 5: k.box(Vector3(w * .28, .06 + i * .11, -w * (1.02 + i * .05)), Vector3(.03, .03, .025), BRASS) # botoes
		k.cyl(Vector3(0, .57, 0), w * .95, .09, dk, .7, Vector3.ZERO, 12); k.cyl(Vector3(0, .04, 0), w * 1.12, .035, BRASS, 1, Vector3.ZERO, 12) # gola e cinta
		for s in [-1, 1]:
			k.box(Vector3(s * w * .95, -.06, -w * .55), Vector3(.12, .14, .08), LEATHER, Vector3(0, s * -.6, 0)); k.box(Vector3(s * w * .95, -.02, -w * .72), Vector3(.05, .03, .02), BRASS, Vector3(0, s * -.6, 0))
			k.cyl(Vector3(s * w * .7, .22, w * .95), .028, .6, DARK, 1, Vector3(.1, 0, s * .15), 7); k.ring(Vector3(s * w * 1.25, .4, 0), .1, .025, COPPER, Vector3(0, 0, PI / 2)) # mangueiras
		for i in 6: var a := -.9 + i * .36; k.box(Vector3(sin(a) * w * 1.33, -.2, -cos(a) * w * 1.33), Vector3(.012, .28, .02), Color(k0.r * .35, k0.g * .35, k0.b * .35)) # vincos do casaco
		if heavy:
			for i in 8: var a := TAU * i / 8; k.ball(Vector3(cos(a) * w * 1.2, .44, sin(a) * w * 1.2), Vector3.ONE * .022, STEEL) # rebites
			k.cyl(Vector3(0, .3, .32), .2, .6, COPPER); k.ring(Vector3(0, .45, .32), .22, .04, BRASS); k.cyl(Vector3(.16, .75, .34), .05, .4, DARK); k.ball(Vector3(0, .2, -.3), Vector3(.14, .14, .06), g)
			k.ring(Vector3(0, .2, -.31), .17, .04, BRASS, Vector3(PI / 2, 0, 0))
		else:
			k.box(Vector3(0, .3, .22), Vector3(.24, .34, .12), LEATHER); k.gear(Vector3(0, .3, .3), .1, .04, BRASS, Vector3(PI / 2, 0, 0), 7)
		if arm == "sino" or id == "colosso":
			k.cyl(Vector3(0, .35, .62), .36, .55, COPPER, .5); k.ring(Vector3(0, .1, .62), .38, .06, BRASS); k.ball(Vector3(0, .16, .62), Vector3(.18, .16, .18), g)), mt)
	P.head = add(root, "head", Vector3(0, 1.62, 0), part(id + "h", func(k: Kit):
		match hd:
			0: # mascara de cobre rachada
				k.ball(Vector3(0, .1, 0), Vector3(.14, .18, .15), Color(.42, .34, .3)); k.box(Vector3(0, .1, -.1), Vector3(.2, .27, .1), COPPER); k.box(Vector3(.03, .1, -.155), Vector3(.018, .24, .01), g, Vector3(0, 0, .3))
				k.box(Vector3(0, .25, -.02), Vector3(.3, .04, .32), dk); k.cyl(Vector3(0, .3, .02), .15, .1, dk, .8)
			1: # mascara de filtro
				k.ball(Vector3(0, .1, 0), Vector3(.16, .19, .17), LEATHER); k.cyl(Vector3(0, .02, -.18), .07, .12, STEEL, 1, Vector3(PI / 2, 0, 0)); k.cyl(Vector3(0, .27, 0), .2, .07, DARK, .7); k.cyl(Vector3(0, .23, -.06), .24, .025, DARK)
			2: # elmo de caldeira
				k.cyl(Vector3(0, .1, 0), .2, .36, STEEL, .85); k.cyl(Vector3(0, .32, 0), .17, .1, BRASS, .3); k.box(Vector3(0, .12, -.18), Vector3(.28, .07, .08), g); k.ring(Vector3(0, -.06, 0), .22, .04, BRASS)
				for i in 4: k.box(Vector3(-.12 + i * .08, .12, -.225), Vector3(.018, .1, .01), DARK)
			3: # capuz
				k.cyl(Vector3(0, .14, .02), .2, .42, dk, .2, Vector3(.15, 0, 0)); k.ball(Vector3(0, .06, -.07), Vector3(.12, .14, .1), Color(.08, .08, .1))
			4: # mascara de teatro com coroa
				k.ball(Vector3(0, .1, 0), Vector3(.14, .19, .14), Color(.85, .8, .72)); k.ring(Vector3(0, .3, 0), .17, .03, BRASS)
				for i in 7: k.box(Vector3(cos(PI * i / 6) * .2, .36 + sin(PI * i / 6) * .1, .02), Vector3(.03, .22, .02), BRASS, Vector3(0, 0, PI * i / 6 - PI / 2))
				k.box(Vector3(0, .02, -.13), Vector3(.07, .02, .02), Color(.5, .1, .15))
			5: # sino/farol
				k.cyl(Vector3(0, .12, 0), .27, .4, COPPER, .55); k.ring(Vector3(0, -.06, 0), .28, .05, BRASS); k.ball(Vector3(0, .1, -.17), Vector3(.12, .12, .08), g); k.ring(Vector3(0, .1, -.2), .14, .03, BRASS, Vector3(PI / 2, 0, 0))
		if hd in [0, 1, 3, 4]:
			for s in [-1, 1]: k.ball(Vector3(.06 * s, .13, -.14), Vector3(.036, .03, .03), g)
			if hd == 1:
				for s in [-1, 1]: k.ring(Vector3(.065 * s, .13, -.15), .05, .015, BRASS, Vector3(PI / 2, 0, 0))), mt)
	for s in [-1, 1]:
		var sd := "L" if s < 0 else "R"
		P["arm" + sd] = add(root, "arm" + sd, Vector3(s * (w * 1.35 + .05), 1.45, 0), part(id + "a" + sd, func(k: Kit):
			var th := .085 if heavy else .06
			k.cyl(Vector3(0, -.17, 0), th, .36, k0, .9); k.ball(Vector3(0, -.36, 0), Vector3.ONE * th * .95, BRASS); k.cyl(Vector3(0, -.52, -.03), th * .85, .32, LEATHER if arm != "garra" else COPPER, 1.1); k.box(Vector3(0, -.72, -.04), Vector3(.09, .1, .1), LEATHER); k.ring(Vector3(0, -.42, -.015), th * 1.05, .02, BRASS); k.ring(Vector3(0, -.64, -.03), th * 1.0, .02, STEEL)
			for i in 4: k.box(Vector3(-.033 + i * .022, -.79, -.07), Vector3(.018, .07, .03), LEATHER, Vector3(.4, 0, 0)) # dedos
			k.cyl(Vector3(s * th * .9, -.3, .03), .014, .4, COPPER, 1, Vector3.ZERO, 6); k.box(Vector3(s * th * .7, -.12, 0), Vector3(.03, .16, .1), Color(k0, .7))
			if s > 0:
				match arm:
					"cano": k.cyl(Vector3(0, -.76, -.4), .035, .95, STEEL, 1, Vector3(PI / 2, 0, 0)); k.box(Vector3(0, -.76, -.85), Vector3(.12, .16, .1), BRASS)
					"arma": k.cyl(Vector3(0, -.74, -.35), .045, .7, STEEL, 1, Vector3(PI / 2, 0, 0)); k.box(Vector3(0, -.78, -.12), Vector3(.09, .16, .34), LEATHER); k.ball(Vector3(0, -.68, -.2), Vector3.ONE * .05, g)
					"granada": k.ball(Vector3(0, -.84, -.06), Vector3.ONE * .13, Color(.5, .15, .1, .7)); k.ball(Vector3(0, -.98, -.06), Vector3.ONE * .035, g)
					"fole": k.cyl(Vector3(0, -.76, -.4), .09, .7, DARK, .7, Vector3(PI / 2, 0, 0)); k.ball(Vector3(0, -.76, -.76), Vector3.ONE * .07, g)
					"sino": k.cyl(Vector3(0, -.8, -.2), .05, 1.1, STEEL, 1, Vector3(PI / 2, 0, 0)); k.cyl(Vector3(0, -.8, -.75), .24, .34, BRASS, .8, Vector3(PI / 2, 0, 0))
			elif arm == "escudo": k.box(Vector3(.05, -.5, -.28), Vector3(.75, 1.15, .07), DARK); k.ring(Vector3(.05, -.4, -.33), .2, .05, BRASS, Vector3(PI / 2, 0, 0)); k.box(Vector3(.05, -.95, -.32), Vector3(.6, .05, .04), COPPER)
			if arm == "garra":
				for i in 3: k.cyl(Vector3(-.05 + i * .05, -.88, -.08), .015, .3, STEEL, .1, Vector3(PI + .25, 0, 0), 5)), mt)
		P["leg" + sd] = add(root, "leg" + sd, Vector3(s * .12, .85, 0), part(id + "l" + sd, func(k: Kit):
			var th := .11 if heavy else .085
			k.cyl(Vector3(0, -.2, 0), th, .42, dk, 1.1); k.cyl(Vector3(0, -.57, 0), th * .8, .38, LEATHER, 1.1); k.box(Vector3(0, -.8, -.05), Vector3(th * 1.9, .1, .3), DARK); k.ring(Vector3(0, -.4, 0), th * 1.05, .03, BRASS); k.box(Vector3(0, -.4, -th * .95), Vector3(th * 1.1, .13, .05), Color(k0, .7)); k.box(Vector3(0, -.75, -.17), Vector3(th * 1.8, .1, .08), STEEL)
			for i in 3: k.box(Vector3(0, -.5 - i * .08, -th * .82), Vector3(th * 1.3, .018, .03), BRASS)), mt)

static func gun(id: String) -> ArrayMesh: return Guns.mesh(id)
static func hand() -> ArrayMesh: return Guns.hand()
