class_name District extends Node3D
## Constroi o setor: geometria com luz assada, decoracao, colisao, cabos, pocas.
const C := 3.0
var g := Gen.new()
var th: Dictionary
var li := PackedColorArray()
var lamps: Array = []
var kits := {}
var props_body: StaticBody3D
var spin: Array = []
var puddles: Array = []
var cables: Array = []
var doors: Array = []
var rng := RandomNumberGenerator.new()
var CL: Color
var CL2: Color
var env: Environment
var BL: Color
var BL2: Color

func build(theme: String, seed_: int, counts: Array, style: String, small := false, step := Callable()) -> void:
	th = Story.THEMES[theme]; CL = Color(th.l); CL2 = Color(th.l2); BL = CL.lerp(Color.WHITE, .3); BL2 = CL2.lerp(Color.WHITE, .22)
	g.build(seed_, counts, style, small); rng.seed = seed_ * 3 + 1
	if step.is_valid(): await step.call(.2, "Traçando ruas")
	g.balconies()
	_lamps(); _bake()
	if step.is_valid(): await step.call(.4, "Acendendo lâmpadas")
	props_body = StaticBody3D.new(); props_body.collision_layer = 1; props_body.collision_mask = 0; add_child(props_body)
	_landmarks(); _spots(); _decor()
	if step.is_valid(): await step.call(.6, "Montando a cidade")
	for cy in range(0, g.H, 19):
		for cx in range(0, g.W, 19): _chunk(cx, cy, 19)
		if step.is_valid(): await step.call(.6 + .25 * cy / g.H, "Rebitando chapas")
	for k in kits.values(): add_child(k.node(Kit.mat_static()))
	kits.clear()
	g.make_nav(); _locks(); _cables(); _puddles(); _sky()

func light_at(p: Vector3) -> Color:
	var c := g.cell(p)
	if g.at(c) == 0: return Color(.2, .2, .2)
	return li[(g.ix(c) * 9 + 4) * 2]

func kit_at(p: Vector3) -> Kit:
	var key := Vector2i(int(p.x / 57), int(p.z / 57))
	if not kits.has(key): kits[key] = Kit.new()
	var k: Kit = kits[key]; var l := light_at(p); k.light = l * .8 + Color(.05, .05, .05); return k

func _lamps() -> void:
	for i in g.rooms.size():
		var r: Dictionary = g.rooms[i]; var q: Rect2i = r.r
		var nx := maxi(1, int(q.size.x / 3.5)); var nz := maxi(1, int(q.size.y / 3.5))
		for a in nx:
			for b in nz:
				if rng.randf() < .16 and nx * nz > 2: continue
				var p := Vector3((q.position.x + (a + .5) * q.size.x / nx) * C, r.y + minf(r.ceil - .7, 5.6), (q.position.y + (b + .5) * q.size.y / nz) * C)
				if g.at(g.cell(p)) != i + 1: continue
				lamps.append({p = p, c = CL if rng.randf() < .72 else CL2, r = 11.5, i = 1.25 if not r.sky else 1.15, room = i, k = "sky" if r.sky else "teto", top = r.y + r.ceil})
	for c in g.cors:
		var m: Vector2i = c.cells[c.cells.size() / 2]; var p := g.center(m)
		lamps.append({p = p + Vector3.UP * 2.7, c = CL2 if rng.randf() < .4 else CL, r = 7.5, i = .85, room = -1, k = "cor", top = p.y + 3.3})

func _los(a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y)) * 2
	for i in range(1, n):
		var q := Vector2i(roundi(lerpf(a.x, b.x, float(i) / n)), roundi(lerpf(a.y, b.y, float(i) / n)))
		if g.at(q) == 0: return false
	return true

func _bake() -> void:
	li.resize(g.W * g.H * 18)
	var amb := Color(.12, .125, .14) + BL * .07 + BL2 * .05; li.fill(amb)
	for L in lamps:
		var p: Vector3 = L.p; var c0 := g.cell(p); var R: float = L.r; var rc := int(ceil(R / C)); var k: Color = BL if L.c == CL else BL2
		for dy in range(-rc, rc + 1):
			for dx in range(-rc, rc + 1):
				var c := c0 + Vector2i(dx, dy)
				if not g.inb(c) or g.rid[g.ix(c)] == 0 or not _los(c0, c): continue
				var i := g.ix(c); var y0 := g.hts[i * 4]; var y1 := g.ceils[i]
				for s in 9:
					var hx := (c.x + (s % 3) * .5) * C - p.x; var hz := (c.y + (s / 3) * .5) * C - p.z; var hh := hx * hx + hz * hz
					for t in 2:
						var vy := (y1 if t else y0) - p.y; var d2 := hh + vy * vy * .5
						var f := maxf(0.0, 1.0 - d2 / (R * R)); f = f * f * L.i
						if f > 0: li[(i * 9 + s) * 2 + t] += k * f
	# oclusao de contato junto as paredes
	for y in range(1, g.H - 1):
		for x in range(1, g.W - 1):
			var c := Vector2i(x, y)
			if g.rid[g.ix(c)] == 0: continue
			for d in 4:
				if g.at(c + Gen.DIR[d]) != 0: continue
				for s in 9:
					if (d == 0 and s % 3 == 2) or (d == 2 and s % 3 == 0) or (d == 1 and s / 3 == 2) or (d == 3 and s / 3 == 0):
						li[(g.ix(c) * 9 + s) * 2] *= .72

func _spots() -> void:
	for i in g.rooms.size():
		var r: Dictionary = g.rooms[i]; r.spots = []; var cand := g.free_cells(i)
		for j in range(cand.size() - 1, 0, -1):
			var o := rng.randi_range(0, j); var t = cand[j]; cand[j] = cand[o]; cand[o] = t
		var want := 3 if r.kind == "cofre" else (7 if r.big else 5)
		for c in cand:
			if r.spots.size() >= want: break
			var t = _wall_spot(c)
			if t != null: r.spots.append(t); g.blocked[g.ix(c)] = 1; g.reserved[g.cell(t.origin - t.basis.z * 2.6)] = 1

func _wall_spot(c: Vector2i):
	if not g.can_block(c): return null
	var ds := []
	for d in 4:
		if g.at(c + Gen.DIR[d]) == 0: ds.append(d)
	if ds.is_empty(): return null
	var D: Vector2i = Gen.DIR[ds[rng.randi_range(0, ds.size() - 1)]]
	if g.at(c - D) == 0 or g.blocked[g.ix(c - D)]: return null
	return Transform3D(Basis(Vector3.UP, atan2(D.x, D.y)), g.center(c) + Vector3(D.x, 0, D.y) * .85) # -Z local aponta para a sala

func solid(p: Vector3, s: Vector3, yaw := 0.0) -> void:
	var b := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; b.shape = x; b.position = p + Vector3.UP * s.y / 2; b.rotation.y = yaw; props_body.add_child(b)

func _landmarks() -> void:
	for i in g.rooms.size():
		var r: Dictionary = g.rooms[i]
		if not r.big or r.kind == "chefe": continue
		var mid: Vector2i = r.r.position + r.r.size / 2; var n := 0
		for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			if g.can_block(mid + o): g.blocked[g.ix(mid + o)] = 1; n += 1
		if n < 4: continue
		var p := Vector3((mid.x + 1) * C, r.y, (mid.y + 1) * C); var k := kit_at(p); k.xf = Transform3D(Basis(), p); k.light = Color(.45, .45, .45)
		var hh: float = r.ceil - 1.5; solid(p, Vector3(4.4, 5, 4.4))
		var kc := Color(CL.r, CL.g, CL.b, 0); var kc2 := Color(CL2.r, CL2.g, CL2.b, 0)
		k.cyl(Vector3(0, .3, 0), 2.7, .6, Color(.3, .28, .26), .92, Vector3.ZERO, 14); k.ring(Vector3(0, .62, 0), 2.45, .12, Models.BRASS)
		match rng.randi_range(0, 3):
			0: # torre-relogio
				k.box(Vector3(0, hh * .5, 0), Vector3(1.7, hh, 1.7), Color(.34, .26, .2)); k.cyl(Vector3(0, hh + .5, 0), 1.4, 1.3, Models.COPPER, .1, Vector3.ZERO, 4)
				for q in 4:
					var b := Basis(Vector3.UP, q * PI / 2); var f := b * Vector3(0, 0, .9)
					k.cyl(f + Vector3(0, hh * .78, 0), .72, .1, Color(.95, .85, .6, .2), 1, Vector3(PI / 2, q * PI / 2, 0), 14); k.ring(f + Vector3(0, hh * .78, 0), .8, .09, Models.BRASS, Vector3(PI / 2, q * PI / 2, 0))
					k.box(b * Vector3(.0, 0, 1.0) + Vector3(0, hh * .78 + .2, 0), Vector3(.06, .5, .03) if q % 2 == 0 else Vector3(.03, .5, .06), Models.DARK)
				_spin(p + Vector3(0, hh * .42, 1.0), 1.0, Vector3(PI / 2, 0, 0)); _spin(p + Vector3(1.0, hh * .3, 0), .8, Vector3(0, 0, PI / 2))
			1: # bobina
				k.cyl(Vector3(0, hh * .4, 0), .5, hh * .8, Models.DARK, .7)
				for q in 7: k.ring(Vector3(0, 1.0 + q * hh * .1, 0), 1.2 - q * .1, .13, Models.COPPER)
				k.ball(Vector3(0, hh * .85, 0), Vector3.ONE * .75, kc2)
				for q in 4: k.cyl(Vector3(cos(q * PI / 2) * 1.8, 1.4, sin(q * PI / 2) * 1.8), .12, 2.2, Models.BRASS); k.ball(Vector3(cos(q * PI / 2) * 1.8, 2.6, sin(q * PI / 2) * 1.8), Vector3.ONE * .2, kc)
			2: # figura segurando um raio
				k.box(Vector3(0, 1.2, 0), Vector3(1.8, 1.4, 1.8), Color(.36, .33, .3)); k.cyl(Vector3(0, 3.0, 0), .85, 2.4, Models.COPPER, .45, Vector3.ZERO, 10); k.cyl(Vector3(0, 4.5, 0), .4, .9, Models.COPPER, 1.2); k.ball(Vector3(0, 5.3, 0), Vector3(.3, .38, .32), Models.COPPER)
				k.cyl(Vector3(.65, 5.3, 0), .13, 1.7, Models.COPPER, .8, Vector3(0, 0, -.45)); k.cyl(Vector3(-.5, 4.3, .1), .13, 1.3, Models.COPPER, .8, Vector3(0, 0, -.35))
				for q in 4: k.box(Vector3(1.05 + (q % 2) * .3, 6.0 + q * .45, 0), Vector3(.13, .62, .13), kc2, Vector3(0, 0, .6 if q % 2 else -.6))
			3: # orrery
				k.cyl(Vector3(0, 2.2, 0), .22, 3.4, Models.BRASS); k.ball(Vector3(0, 4.2, 0), Vector3.ONE * .8, kc)
				for q in 3: k.ring(Vector3(0, 4.2, 0), 1.4 + q * .5, .06, Models.BRASS, Vector3(.4 * q, 0, .5 - q * .4)); k.ball(Vector3(cos(q * 2.1) * (1.4 + q * .5), 4.2, sin(q * 2.1) * (1.4 + q * .5)), Vector3.ONE * (.2 + q * .06), [Models.COPPER, Models.STEEL, Color(.3, .5, .6)][q])
				_spin(p + Vector3(0, 1.0, 0), 1.6, Vector3.ZERO)
		k.xf = Transform3D()

func _spin(p: Vector3, rad: float, r: Vector3) -> void:
	var k := Kit.new(); k.light = Color(.5, .5, .5); k.gear(Vector3.ZERO, rad, .16, Models.BRASS, Vector3.ZERO, 12)
	var i := k.node(Kit.mat_static()); i.position = p; i.rotation = r; i.visibility_range_end = 60; add_child(i); spin.append(i)
func _process(dt: float) -> void:
	for i in spin: i.rotate_object_local(Vector3.UP, dt * .5)

func _decor() -> void:
	for L in lamps:
		var p: Vector3 = L.p; var k := kit_at(p); var e := Color(L.c.r, L.c.g, L.c.b, 0)
		var post: bool = L.k == "sky" and g.can_block(g.cell(p))
		if post: # o poste ocupa a celula inteira na malha de navegacao
			var cc := g.cell(p); g.blocked[g.ix(cc)] = 1; var q := g.center(cc); p = Vector3(q.x, p.y, q.z)
		if post:
			k.cyl(p + Vector3(0, -2.4, 0), .07, 6.2, Models.DARK); k.cyl(p + Vector3(0, .75, 0), .34, .2, Models.BRASS, .3); k.ball(p + Vector3(0, .45, 0), Vector3.ONE * .26, e); k.cyl(p + Vector3(0, -5.3, 0), .22, .5, Models.DARK, .5); solid(p + Vector3(0, -5.6, 0), Vector3(.3, 4, .3))
		else:
			var hang: float = L.top - p.y
			k.cyl(p + Vector3(0, hang / 2 + .1, 0), .025, hang, Models.DARK, 1, Vector3.ZERO, 5); k.cyl(p + Vector3(0, .14, 0), .34, .2, Models.BRASS, .35); k.ball(p, Vector3(.2, .16, .2), e)
			if L.k == "teto": k.ring(p + Vector3(0, .05, 0), .42, .04, Models.COPPER)
	for i in g.rooms.size():
		var r: Dictionary = g.rooms[i]
		if r.kind == "chefe":
			for q in 4: # pilares servem de cobertura
				var c: Vector2i = r.r.position + Vector2i(3 if q % 2 == 0 else r.r.size.x - 4, 3 if q < 2 else r.r.size.y - 4)
				if g.can_block(c): _column(g.center(c), r.ceil); g.blocked[g.ix(c)] = 1
			continue
		var cells := g.free_cells(i); var signs := 0
		for c in cells:
			if rng.randf() > (.42 if r.kind != "cofre" else .2): continue
			var t = _wall_spot(c)
			if t != null:
				g.blocked[g.ix(c)] = 1; _prop(th.dec[rng.randi_range(0, th.dec.size() - 1)], t, r.kind)
			elif r.r.size.x * r.r.size.y > 30 and rng.randf() < .13 and g.can_block(c):
				g.blocked[g.ix(c)] = 1
				if rng.randf() < .5: _column(g.center(c), r.ceil)
				else: _prop(["caixa", "mesa", "tanque"][rng.randi_range(0, 2)], Transform3D(Basis(Vector3.UP, rng.randf() * 6), g.center(c)), r.kind)
		# neon e tubulacao nas paredes livres
		for c in g.free_cells(i) + _spot_cells(r):
			for d in 4:
				if g.at(c + Gen.DIR[d]) != 0: continue
				var D := Vector3(Gen.DIR[d].x, 0, Gen.DIR[d].y); var p := g.center(c) + D * 1.42; var yaw := atan2(D.x, D.z)
				if signs < (3 if r.big else 1) and rng.randf() < .1:
					signs += 1; _sign(p + Vector3.UP * (3.4 if r.ceil > 4.4 else 2.9), yaw, th.sign[rng.randi_range(0, th.sign.size() - 1)])
				elif rng.randf() < .3:
					var k := kit_at(g.center(c)); k.xf = Transform3D(Basis(Vector3.UP, yaw), p)
					k.cyl(Vector3(0, 2.75, -.12), .09, 3.0, Models.COPPER, 1, Vector3(0, 0, PI / 2), 7); k.cyl(Vector3(0, 2.52, -.1), .05, 3.0, Models.STEEL, 1, Vector3(0, 0, PI / 2), 6)
					if rng.randf() < .4: k.gear(Vector3(.4, 2.1, -.12), .3, .07, Models.BRASS, Vector3(PI / 2, 0, 0)); k.cyl(Vector3(.4, 1.6, -.1), .04, 1.6, Models.COPPER)
					k.xf = Transform3D()
		if r.has("balcony"):
			var k := kit_at(r.balcony); k.ring(r.balcony + Vector3(0, .03, 0), 1.2, .08, Color(CL2, 0))
	for c in g.cors: # molduras das passagens
		var ax: int = c.ax; var q: Rect2i = c.r
		for e in 2:
			var lat := 1 - ax; var w: float = q.size[lat] * C; var p := Vector3.ZERO
			p[0 if ax == 0 else 2] = (q.position[ax] if e == 0 else q.end[ax]) * C; p[2 if ax == 0 else 0] = q.position[lat] * C + w / 2
			p.y = g.rooms[c.a if e == 0 else c.b].y
			var k := kit_at(p + (Vector3(1.5, 0, 0) if ax == 0 else Vector3(0, 0, 1.5)) * (1 if e == 0 else -1)); k.xf = Transform3D(Basis(Vector3.UP, PI / 2 if ax == 0 else 0.0), p)
			var kk := Color(.42, .33, .22, .6)
			for s in [-1, 1]: k.box(Vector3(s * w / 2, 1.6, 0), Vector3(.34, 3.3, .5), kk); k.box(Vector3(s * w / 2, .3, 0), Vector3(.44, .6, .6), Models.DARK)
			k.box(Vector3(0, 3.25, 0), Vector3(w + .5, .36, .56), kk); k.box(Vector3(0, 3.05, 0), Vector3(w * .5, .05, .58), Color(CL2, 0)); k.xf = Transform3D()

func _spot_cells(r: Dictionary) -> Array:
	var o := []
	for t in r.spots: o.append(g.cell(t.origin))
	return o
func _column(p: Vector3, h: float) -> void:
	var k := kit_at(p); k.xf = Transform3D(Basis(), p)
	k.cyl(Vector3(0, h / 2, 0), .42, h, Color(.4, .36, .3), .9, Vector3.ZERO, 8); k.cyl(Vector3(0, .25, 0), .62, .5, Models.DARK, .85, Vector3.ZERO, 8); k.ring(Vector3(0, .9, 0), .5, .09, Models.BRASS); k.ring(Vector3(0, minf(h - .6, 4), 0), .5, .09, Models.BRASS); k.cyl(Vector3(0, h - .3, 0), .5, .6, Models.BRASS, 1.5, Vector3.ZERO, 8); k.box(Vector3(0, 1.8, -.42), Vector3(.06, 1.2, .05), Color(CL2, 0))
	k.xf = Transform3D(); solid(p, Vector3(.95, h, .95))
func _sign(p: Vector3, yaw: float, tx: String) -> void:
	var l := Label3D.new(); l.text = tx; l.font = load("res://assets/font/smythe.woff2"); l.font_size = 96; l.pixel_size = .0055; l.outline_size = 14
	var k := CL2 if rng.randf() < .65 else CL; l.modulate = k.lightened(.35); l.outline_modulate = Color(k, .35); l.position = p - Vector3(sin(yaw), 0, cos(yaw)) * .12; l.rotation.y = yaw + PI; l.visibility_range_end = 45; add_child(l)
	var w := tx.length() * .27 + .4; var kk := kit_at(p - Vector3(sin(yaw), 0, cos(yaw))); kk.xf = Transform3D(Basis(Vector3.UP, yaw), p); kk.box(Vector3.ZERO, Vector3(w, .78, .08), Models.DARK)
	for s in [-1, 1]: kk.box(Vector3(0, .41 * s, -.04), Vector3(w, .04, .06), Color(k, 0)); kk.box(Vector3(w / 2 * s, 0, -.02), Vector3(.06, .86, .1), Models.BRASS)
	kk.xf = Transform3D()

func _prop(kind: String, t: Transform3D, _rk: String) -> void:
	var p := t.origin; var k := kit_at(p); k.xf = t; var yaw := t.basis.get_euler().y
	var wd := Color(.36, .22, .13); var e := Color(CL.r, CL.g, CL.b, 0); var e2 := Color(CL2.r, CL2.g, CL2.b, 0); var hue := Color.from_hsv(rng.randf(), .35, .42); var s := Vector3(1.6, 1.2, .8)
	match kind:
		"mala":
			for i in 3: k.box(Vector3(rng.randf_range(-.4, .4), .2 + i * .36, 0), Vector3(1.1 - i * .2, .34, .6), hue.darkened(i * .15), Vector3(0, rng.randf_range(-.3, .3), 0)); k.box(Vector3(0, .2 + i * .36, -.31), Vector3(.2, .06, .04), Models.BRASS)
			s = Vector3(1.3, 1.1, .8)
		"banco":
			k.box(Vector3(0, .5, 0), Vector3(2, .1, .6), wd); k.box(Vector3(0, .85, .28), Vector3(2, .5, .08), wd, Vector3(.15, 0, 0))
			for q in [-.85, .85]: k.box(Vector3(q, .25, 0), Vector3(.09, .5, .55), Models.DARK); k.ring(Vector3(q, .72, -.02), .2, .04, Models.BRASS, Vector3(0, 0, PI / 2))
			s = Vector3(2, .9, .7)
		"relogio":
			k.box(Vector3(0, 1.15, .1), Vector3(.7, 2.3, .45), wd); k.cyl(Vector3(0, 1.95, -.14), .26, .06, Color(.95, .88, .66, .25), 1, Vector3(PI / 2, 0, 0), 12); k.ring(Vector3(0, 1.95, -.15), .29, .05, Models.BRASS, Vector3(PI / 2, 0, 0)); k.box(Vector3(0, 1.05, -.13), Vector3(.36, .9, .03), Models.DARK); k.ball(Vector3(.06, .8, -.16), Vector3(.1, .1, .02), Models.BRASS); s = Vector3(.8, 2.3, .6)
		"tubo":
			for i in 3: k.cyl(Vector3(-.6 + i * .6, 1.5, .1), .16, 3, Models.COPPER if i % 2 else Models.STEEL); k.ring(Vector3(-.6 + i * .6, .8 + i * .3, .1), .2, .05, Models.BRASS)
			k.gear(Vector3(0, 1.4, -.15), .32, .08, Color(.6, .14, .1), Vector3(PI / 2, 0, 0), 6); s = Vector3(1.6, 3, .6)
		"caixa":
			for i in rng.randi_range(2, 4):
				var o := Vector3([-.45, .45, 0, .1][i], .4 + (.8 if i > 1 else 0.0), 0); k.box(o, Vector3.ONE * .78, wd.lightened(rng.randf() * .12), Vector3(0, rng.randf_range(-.2, .2), 0)); k.box(o, Vector3(.82, .1, .82), Models.STEEL)
			s = Vector3(1.7, 1.2, .9)
		"caldeira":
			k.cyl(Vector3(0, 1.1, 0), .7, 1.9, Models.COPPER, 1, Vector3.ZERO, 12); k.ball(Vector3(0, 2.05, 0), Vector3(.7, .35, .7), Models.COPPER); k.cyl(Vector3(.3, 2.9, .2), .14, 1.8, Models.DARK); k.cyl(Vector3(0, .8, -.66), .3, .12, Models.DARK, 1, Vector3(PI / 2, 0, 0)); k.ball(Vector3(0, .8, -.7), Vector3(.2, .2, .06), Color(1, .5, .15, 0))
			for q in [.4, 1.2, 1.9]: k.ring(Vector3(0, q, 0), .73, .06, Models.BRASS)
			k.cyl(Vector3(0, 1.6, -.68), .13, .06, Color(.95, .9, .75, .3), 1, Vector3(PI / 2, 0, 0)); s = Vector3(1.4, 2.2, 1.4)
		"engrenagem": k.gear(Vector3(-.2, .95, .1), .9, .2, Models.BRASS, Vector3(PI / 2, 0, 0), 12); k.gear(Vector3(.85, .6, .05), .5, .2, Models.STEEL, Vector3(PI / 2, 0, 0), 9); s = Vector3(2, 1.8, .5)
		"tanque":
			k.cyl(Vector3(0, 1.0, 0), .5, 1.7, Color(e2.r * .5, e2.g * .5, e2.b * .5, .15), 1, Vector3.ZERO, 12); k.cyl(Vector3(0, .12, 0), .6, .24, Models.DARK); k.cyl(Vector3(0, 1.95, 0), .6, .25, Models.BRASS, .8)
			for q in 4: k.cyl(Vector3(cos(q * PI / 2) * .53, 1, sin(q * PI / 2) * .53), .04, 1.8, Models.BRASS)
			s = Vector3(1.1, 2.1, 1.1)
		"bancada":
			k.box(Vector3(0, .95, 0), Vector3(2.2, .1, .8), wd); k.box(Vector3(0, .45, .1), Vector3(2, .85, .5), Models.DARK); k.box(Vector3(0, 1.8, .35), Vector3(2.1, .9, .06), wd); k.gear(Vector3(-.6, 1.8, .28), .22, .05, Models.BRASS, Vector3(PI / 2, 0, 0), 8); k.cyl(Vector3(.1, 1.8, .28), .03, .6, Models.STEEL); k.box(Vector3(.6, 1.1, -.05), Vector3(.35, .22, .3), Models.COPPER); s = Vector3(2.2, 2, .8)
		"cama":
			k.box(Vector3(0, .42, 0), Vector3(2.1, .22, .95), Color(.62, .6, .54)); k.box(Vector3(.3, .55, 0), Vector3(1.4, .08, .98), hue); k.box(Vector3(-.8, .6, 0), Vector3(.4, .14, .7), Color(.78, .76, .7))
			for q in [-1.05, 1.05]: k.box(Vector3(q, .6, 0), Vector3(.06, 1.1, .95), Models.BRASS)
			s = Vector3(2.2, .8, 1)
		"mesa":
			k.cyl(Vector3(0, .78, 0), .8, .07, wd, 1, Vector3.ZERO, 12); k.cyl(Vector3(0, .4, 0), .09, .75, Models.BRASS); k.cyl(Vector3(0, .05, 0), .4, .08, Models.DARK, .6); k.cyl(Vector3(.2, .95, .1), .07, .28, Color(.2, .4, .3, .5), .4); k.cyl(Vector3(-.25, .86, -.1), .06, .1, Color(.85, .82, .74)); k.ball(Vector3(-.1, .92, .3), Vector3(.06, .1, .06), e); s = Vector3(1.3, .85, 1.3)
		"estante":
			k.box(Vector3(0, 1.25, .2), Vector3(2.1, 2.5, .45), wd.darkened(.25))
			for i in 4:
				k.box(Vector3(0, .35 + i * .6, -.05), Vector3(2.0, .05, .4), wd)
				for j in 9: k.box(Vector3(-.88 + j * .22, .58 + i * .6, -.04), Vector3(.16, rng.randf_range(.3, .46), .24), Color.from_hsv(rng.randf(), .45, rng.randf_range(.2, .45)))
			s = Vector3(2.1, 2.5, .7)
		"fogao": k.box(Vector3(0, .5, 0), Vector3(1.2, 1, .75), Models.DARK); k.box(Vector3(0, .4, -.38), Vector3(.7, .4, .05), Color(.9, .4, .12, .1)); k.cyl(Vector3(-.3, 1.12, 0), .2, .24, Models.COPPER); k.cyl(Vector3(.4, 1.9, .2), .1, 1.8, Models.DARK); k.box(Vector3(0, .72, -.4), Vector3(.8, .05, .06), Models.BRASS); s = Vector3(1.2, 1.1, .8)
		"planta":
			k.cyl(Vector3(0, .3, 0), .34, .6, Models.COPPER, 1.25)
			for i in 9:
				var a := i * 2.4; k.cyl(Vector3(cos(a) * .25, 1.0 + i * .06, sin(a) * .25), .09, 1.0, Color.from_hsv(rng.randf_range(.28, .46), .55, .4), .05, Vector3(sin(a) * .55, 0, -cos(a) * .55), 5)
			k.ball(Vector3(0, 1.75, 0), Vector3.ONE * .12, e2); s = Vector3(.8, 1.2, .8)
		"barraca":
			k.box(Vector3(0, .5, 0), Vector3(2.4, 1, .8), wd)
			for i in 6: k.box(Vector3(-1.05 + i * .42, 2.3, -.25), Vector3(.42, .05, 1.5), hue if i % 2 else Color(.8, .74, .6), Vector3(-.25, 0, 0))
			for q in [-1.15, 1.15]: k.cyl(Vector3(q, 1.2, -.8), .04, 2.2, Models.BRASS)
			for i in 6: k.ball(Vector3(-.9 + i * .36, 1.1, -.1), Vector3.ONE * .14, Color.from_hsv(rng.randf(), .6, .5))
			s = Vector3(2.4, 1.1, .9)
		"letreiro": k.box(Vector3(0, 1.5, .1), Vector3(1.4, 2.6, .2), Models.DARK); k.ring(Vector3(0, 1.8, -.06), .5, .06, e2, Vector3(PI / 2, 0, 0)); k.box(Vector3(0, 1.8, -.06), Vector3(.1, .7, .06), e, Vector3(0, 0, .5)); k.box(Vector3(0, .7, -.02), Vector3(1, .05, .05), e); k.box(Vector3(0, .5, -.02), Vector3(.7, .05, .05), e2); s = Vector3(1.4, 2.8, .4)
		"vitrine": k.box(Vector3(0, .35, 0), Vector3(1.8, .7, .7), wd.darkened(.2)); k.box(Vector3(0, 1.3, .3), Vector3(1.8, 1.2, .06), Color(CL.r * .4, CL.g * .4, CL.b * .4, .1)); k.box(Vector3(0, 1.95, 0), Vector3(1.9, .1, .75), Models.BRASS); k.cyl(Vector3(-.4, 1.0, 0), .16, .6, hue, .5); k.ball(Vector3(.4, .95, 0), Vector3.ONE * .24, Models.COPPER); s = Vector3(1.9, 2, .75)
		"poltrona": k.box(Vector3(0, .4, 0), Vector3(1.0, .4, .8), hue.darkened(.2)); k.box(Vector3(0, .95, .32), Vector3(1.0, .9, .2), hue.darkened(.1), Vector3(.12, 0, 0)); k.box(Vector3(-.52, .6, 0), Vector3(.16, .5, .8), wd); k.box(Vector3(.52, .6, 0), Vector3(.16, .5, .8), wd); s = Vector3(1.2, 1, .9)
		"estatua": k.box(Vector3(0, .5, 0), Vector3(.9, 1, .9), Color(.4, .38, .35)); k.cyl(Vector3(0, 1.7, 0), .34, 1.4, Models.COPPER, .5); k.ball(Vector3(0, 2.6, 0), Vector3(.16, .2, .17), Models.COPPER); k.cyl(Vector3(.3, 2.2, -.1), .06, .9, Models.COPPER, 1, Vector3(.4, 0, -.6)); k.ball(Vector3(.55, 2.6, -.25), Vector3.ONE * .12, e2); s = Vector3(.9, 2.6, .9)
		"fonte": k.cyl(Vector3(0, .3, 0), 1.0, .6, Color(.45, .5, .48), 1, Vector3.ZERO, 14); k.cyl(Vector3(0, .58, 0), .85, .06, Color(CL2.r * .5, CL2.g * .5, CL2.b * .5, .2), 1, Vector3.ZERO, 14); k.cyl(Vector3(0, 1.0, 0), .15, 1.0, Models.BRASS); k.cyl(Vector3(0, 1.5, 0), .5, .12, Models.BRASS, 1.2); s = Vector3(1.8, .7, 1.8)
		"roleta": k.cyl(Vector3(0, .85, 0), .95, .16, wd, 1, Vector3.ZERO, 14); k.cyl(Vector3(0, .95, 0), .7, .06, Color(.5, .08, .1), 1, Vector3.ZERO, 14); k.gear(Vector3(0, 1.0, 0), .5, .05, Models.BRASS, Vector3.ZERO, 14); k.cyl(Vector3(0, .4, 0), .3, .8, Models.DARK); k.ball(Vector3(.6, 1.02, 0), Vector3.ONE * .05, e2); s = Vector3(1.7, 1, 1.7)
		"cilindro":
			for i in 3: k.cyl(Vector3(-.6 + i * .6, 1.15, 0), .24, 2.1, Models.COPPER, 1, Vector3.ZERO, 10); k.box(Vector3(-.6 + i * .6, 1.15, -.23), Vector3(.05, 1.6, .05), e2); k.cyl(Vector3(-.6 + i * .6, .06, 0), .3, .14, Models.DARK); k.cyl(Vector3(-.6 + i * .6, 2.25, 0), .28, .14, Models.BRASS)
			s = Vector3(1.9, 2.3, .7)
		"telescopio": k.cyl(Vector3(0, .5, 0), .5, 1, Models.DARK, .5); k.cyl(Vector3(0, 1.6, 0), .24, 2.0, Models.BRASS, .7, Vector3(-.9, 0, 0)); k.ring(Vector3(0, 2.2, -.78), .27, .05, Models.COPPER, Vector3(-.9, 0, 0)); k.gear(Vector3(.3, 1.3, 0), .3, .06, Models.STEEL, Vector3(0, 0, PI / 2)); s = Vector3(1.1, 2, 1.1)
		"vela":
			for i in 7: var hh := rng.randf_range(.3, 1.1); k.cyl(Vector3(-.7 + i * .23, hh / 2, rng.randf_range(-.2, .2)), .07, hh, Color(.8, .74, .6)); k.ball(Vector3(-.7 + i * .23, hh + .08, 0), Vector3(.035, .08, .035), Color(.5, .9, 1, 0))
			s = Vector3(1.6, .8, .6)
	k.xf = Transform3D(); solid(p, s, yaw)

func _chunk(ox: int, oy: int, n: int) -> void:
	var S := {}
	for key in ["f", "w", "u", "c"]: S[key] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
	for y in range(oy, mini(oy + n, g.H)):
		for x in range(ox, mini(ox + n, g.W)):
			var i := y * g.W + x; var id := g.rid[i]
			if id == 0: continue
			var sky: bool = id > 0 and g.rooms[id - 1].sky
			var cy := g.ceils[i]; var h := [g.hts[i * 4], g.hts[i * 4 + 1], g.hts[i * 4 + 2], g.hts[i * 4 + 3]]
			for q in 4: # piso e teto em 2x2
				var qx := q % 2; var qz := q / 2; var pv := []; var cv := []; var uv := []; var lf := []; var lc := []
				for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var sx: int = qx + o.x; var sz: int = qz + o.y; var fx := sx * .5; var fz := sz * .5
					var fy: float = lerpf(lerpf(h[0], h[1], fx), lerpf(h[3], h[2], fx), fz)
					pv.append(Vector3((x + fx) * C, fy, (y + fz) * C)); cv.append(Vector3((x + fx) * C, cy, (y + fz) * C)); uv.append(Vector2(x + fx, y + fz)); lf.append(li[(i * 9 + sz * 3 + sx) * 2]); lc.append(li[(i * 9 + sz * 3 + sx) * 2 + 1])
				_quad(S.f, pv, Vector3.UP, lf, uv)
				if not sky: _quad(S.c, cv, Vector3.DOWN, lc, uv)
			for d in 4:
				var D: Vector2i = Gen.DIR[d]; var c2 := Vector2i(x, y) + D; var a: int = [1, 2, 3, 0][d]; var b: int = [2, 3, 0, 1][d]
				if g.at(c2) == 0: _wall(S, x, y, i, d, h[a], h[b], cy, cy)
				else:
					var j := g.ix(c2); var na := g.hts[j * 4 + [0, 1, 2, 3][d]]; var nb := g.hts[j * 4 + [3, 0, 1, 2][d]]
					if na > h[a] + .05 or nb > h[b] + .05: _wall(S, x, y, i, d, h[a], h[b], maxf(na, h[a]), maxf(nb, h[b]))
					if g.ceils[j] < cy - .05: _wall(S, x, y, i, d, g.ceils[j], g.ceils[j], cy, cy)
	var faces := PackedVector3Array()
	for key in S:
		var s: Array = S[key]
		if s[0].is_empty(): continue
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = s[0]; a[Mesh.ARRAY_NORMAL] = s[1]; a[Mesh.ARRAY_COLOR] = s[2]; a[Mesh.ARRAY_TEX_UV] = s[3]; a[Mesh.ARRAY_INDEX] = s[4]
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(0, _mat(key))
		var mi := MeshInstance3D.new(); mi.mesh = m; mi.layers = 2 if key == "f" else 1; add_child(mi) # camada 2: fora da camera do espelho (o piso nao pode ler a propria textura)
		for k in s[4]: faces.append(s[0][k])
	if faces.is_empty(): return
	var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(faces); var cs := CollisionShape3D.new(); cs.shape = sh
	var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.collision_mask = 0; sb.add_child(cs); add_child(sb)

var _mats := {}
func _mat(key: String) -> ShaderMaterial:
	if _mats.has(key): return _mats[key]
	var m := ShaderMaterial.new(); m.shader = load("res://assets/shader/surf.gdshader"); m.set_shader_parameter("tex", load("res://assets/tex/%s.png" % th[key][0])); m.set_shader_parameter("nrm", load("res://assets/tex/%s_n.png" % th[key][0])); m.set_shader_parameter("tint", Color(th[key][1]).lerp(Color(.62, .60, .57), .28).lightened(.10)); m.set_shader_parameter("wet", clampf(.35 + th.wet * .4, .35, 1.0) if key == "f" else 0.0)
	_mats[key] = m; return m

func _wall(S: Dictionary, x: int, y: int, i: int, d: int, a0: float, b0: float, a1: float, b1: float) -> void:
	var A: Vector2 = [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0, 0)][d]; var B: Vector2 = [Vector2(1, 1), Vector2(0, 1), Vector2(0, 0), Vector2(1, 0)][d]
	var N := -Vector3(Gen.DIR[d].x, 0, Gen.DIR[d].y); var base := minf(g.hts[i * 4], g.hts[i * 4 + 2]); var top := g.ceils[i]
	var rows := maxi(1, int(ceil((maxf(a1, b1) - minf(a0, b0)) / C)))
	for r in rows:
		var ta := float(r) / rows; var tb := float(r + 1) / rows
		var lowrow := r == 0 and a0 < base + 1.5
		for hz in 2:
			var pv := []; var lv := []; var uv := []
			for o in [Vector2(hz * .5, ta), Vector2(hz * .5 + .5, ta), Vector2(hz * .5 + .5, tb), Vector2(hz * .5, tb)]:
				var q := A.lerp(B, o.x); var yy: float = lerpf(lerpf(a0, b0, o.x), lerpf(a1, b1, o.x), o.y)
				pv.append(Vector3((x + q.x) * C, yy, (y + q.y) * C))
				var s := (i * 9 + int(q.y * 2) * 3 + int(q.x * 2)) * 2
				lv.append(li[s].lerp(li[s + 1], clampf((yy - base) / maxf(.1, top - base), 0, 1)))
				uv.append(Vector2(((y + q.y) if d % 2 == 0 else (x + q.x)), -(yy - lerpf(a0, b0, o.x)) / maxf(2.0, (maxf(a1, b1) - minf(a0, b0)) / rows)))
			_quad(S.w if lowrow else S.u, pv, N, lv, uv)

func _quad(s: Array, p: Array, n: Vector3, l: Array, uv: Array) -> void:
	var b: int = s[0].size()
	for k in 4: s[0].append(p[k]); s[1].append(n); s[2].append(Color(minf(l[k].r * .5, 1), minf(l[k].g * .5, 1), minf(l[k].b * .5, 1))); s[3].append(uv[k])
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(n) > 0: s[4].append_array([b, b + 2, b + 1, b, b + 3, b + 2])
	else: s[4].append_array([b, b + 1, b + 2, b, b + 2, b + 3])

func _locks() -> void:
	for c in g.cors:
		if c.lock == 0: continue
		var q: Rect2i = c.r; var ax: int = c.ax; var lat := 1 - ax; var w: float = q.size[lat] * C; var p := Vector3.ZERO
		p[0 if ax == 0 else 2] = (q.position[ax] + q.size[ax] / 2.0) * C; p[2 if ax == 0 else 0] = q.position[lat] * C + w / 2; p.y = g.rooms[c.a].y
		var k := Kit.new(); k.light = Color(.55, .55, .55); var e := Color(1, .35, .15, 0) if c.lock == 1 else Color(1, .85, .3, 0)
		k.box(Vector3(0, 1.65, 0), Vector3(w, 3.3, .3), Color(.36, .3, .24, .6))
		for s in [-1, 1]:
			k.gear(Vector3(0, 1.7, .2 * s), .85, .1, Models.BRASS, Vector3(PI / 2, 0, 0), 12); k.ball(Vector3(0, 1.7, .26 * s), Vector3(.2, .2, .08), e)
			for v in 3: k.box(Vector3(0, .4 + v * 1.25, .17 * s), Vector3(w, .12, .06), Models.COPPER)
		var b := StaticBody3D.new(); b.collision_layer = 1; b.add_child(k.node(Kit.mat_static())); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(w, 3.4, .5); cs.shape = bx; cs.position.y = 1.7; b.add_child(cs)
		b.position = p; b.rotation.y = PI / 2 if ax == 0 else 0.0; add_child(b); doors.append({n = b, cor = c, open = false, p = p})
func open_door(d: Dictionary, quick := false) -> void:
	if d.open: return
	d.open = true; g.set_lock(d.cor, false); d.n.collision_layer = 0
	if quick: d.n.queue_free(); return
	Snd.at("door", d.p); var t := create_tween(); t.tween_property(d.n, "position:y", d.p.y + 3.3, 1.4).set_trans(Tween.TRANS_CUBIC); t.tween_callback(d.n.queue_free)
func open_zone(z: int, quick := false) -> void:
	for d in doors:
		if d.cor.lock == 1 and d.cor.zone <= z: open_door(d, quick)

func _cables() -> void:
	for r in g.rooms:
		if not r.sky: continue
		var q: Rect2i = r.r; var pts := []; var y: float = r.y + 6.2; var m := 1.4
		var a := Vector3((q.position.x + m) * C, y, (q.position.y + m) * C); var b := Vector3((q.end.x - m) * C, y, (q.end.y - m) * C)
		for i in 24:
			var t := TAU * i / 24; var ex := signf(cos(t)) * pow(absf(cos(t)), .6); var ez := signf(sin(t)) * pow(absf(sin(t)), .6)
			pts.append(Vector3((a.x + b.x) / 2 + ex * (b.x - a.x) / 2, y + sin(t * 3) * .5, (a.z + b.z) / 2 + ez * (b.z - a.z) / 2))
		var k := Kit.new(); k.light = Color(.5, .5, .5)
		for i in 24:
			var p0: Vector3 = pts[i]; var p1: Vector3 = pts[(i + 1) % 24]; var d := p1 - p0
			k.put("cyl_6_100", Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(.07, d.length(), .07)), (p0 + p1) / 2), Models.STEEL)
			if i % 3 == 0: k.cyl(p0 + Vector3.UP * 2.3, .04, 4.6, Models.DARK, 1, Vector3.ZERO, 5); k.ball(p0, Vector3.ONE * .16, Color(CL2, 0))
		add_child(k.node(Kit.mat_static())); cables.append(pts)

func _puddles() -> void:
	for i in g.rooms.size():
		if g.rooms[i].kind in ["cofre", "inicio"] or rng.randf() < .45: continue
		var fc := g.free_cells(i)
		if fc.is_empty(): continue
		var p := g.center(fc[rng.randi_range(0, fc.size() - 1)]); add_puddle(p, "agua" if rng.randf() < .55 else "oleo", rng.randf_range(1.8, 2.6))
func add_puddle(p: Vector3, kind: String, r: float) -> void:
	var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(r, r) * 2; m.mesh = q; var mt := ShaderMaterial.new(); mt.shader = load("res://assets/shader/puddle.gdshader")
	var l := light_at(p); mt.set_shader_parameter("col", Color(.08 + l.r * .22, .16 + l.g * .28, .22 + l.b * .32, .6) if kind == "agua" else Color(.05, .035, .03, .85)); m.material_override = mt; m.position = p + Vector3.UP * .03; add_child(m)
	puddles.append({p = p, r = r, k = kind, n = m, mt = mt, t = 0.0})

func _sky() -> void:
	env = Environment.new(); env.background_mode = Environment.BG_SKY; var s := Sky.new(); var m := ShaderMaterial.new(); m.shader = load("res://assets/shader/sky.gdshader")
	m.set_shader_parameter("low", Color(th.lo)); m.set_shader_parameter("high", Color(th.hi)); m.set_shader_parameter("accent", CL2); s.sky_material = m; s.radiance_size = Sky.RADIANCE_SIZE_32; s.process_mode = Sky.PROCESS_MODE_QUALITY; env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true; env.fog_light_color = Color(th.fog).lightened(.08); env.fog_density = .012; env.fog_sky_affect = .25; env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	if G.opt.glow: env.glow_enabled = true; env.glow_intensity = .55; env.glow_bloom = .03; env.glow_hdr_threshold = 1.0
	var w := WorldEnvironment.new(); w.environment = env; add_child(w)
