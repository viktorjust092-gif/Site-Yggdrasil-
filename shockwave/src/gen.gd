class_name Gen extends RefCounted
## Gera a planta de um setor: salas por zona, corredores inclinados, atalhos, cofres.
const C := 3.0
const DIR := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
var W := 76
var H := 76
var rng := RandomNumberGenerator.new()
var rid := PackedInt32Array()
var hts := PackedFloat32Array()
var ceils := PackedFloat32Array()
var blocked := PackedByteArray()
var rooms: Array = []
var reserved := {}   # celulas que precisam ficar livres diante de objetos
var cors: Array = []
var nav := AStarGrid2D.new()

func ix(c: Vector2i) -> int: return c.y * W + c.x
func inb(c: Vector2i) -> bool: return c.x > 0 and c.y > 0 and c.x < W - 1 and c.y < H - 1
func at(c: Vector2i) -> int: return rid[ix(c)] if inb(c) else 0
func cell(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / C), floori(p.z / C))
func h_at(p: Vector3) -> float:
	var c := cell(p)
	if at(c) == 0: return 0.0
	var i := ix(c) * 4; var fx := p.x / C - c.x; var fz := p.z / C - c.y
	return lerpf(lerpf(hts[i], hts[i + 1], fx), lerpf(hts[i + 3], hts[i + 2], fx), fz)
func center(c: Vector2i) -> Vector3:
	var p := Vector3((c.x + .5) * C, 0, (c.y + .5) * C); p.y = h_at(p); return p
func room_at(p: Vector3) -> int:
	var r := at(cell(p)); return r - 1 if r > 0 else -1

func build(seed_: int, counts: Array, style: String, small := false) -> void:
	for attempt in 30:
		rng.seed = seed_ + attempt * 7919
		if _try(counts, style, small): return
	push_error("mapa nao fechou: seed %d" % seed_)

func _try(counts: Array, style: String, small: bool) -> bool:
	rid.resize(W * H); rid.fill(0); hts.resize(W * H * 4); hts.fill(0); ceils.resize(W * H); ceils.fill(0)
	blocked.resize(W * H); blocked.fill(0); rooms.clear(); cors.clear()
	var s := Vector2i(7, 6)
	_carve_room(Rect2i(Vector2i(W / 2 - 3, H / 2 - 3) if style != "spine" else Vector2i(8, H / 2 - 3), s), 0.0, 0, 5.0, "inicio")
	for z in counts.size():
		var first := rooms.size() if z > 0 else 0
		for i in range(1 if z == 0 else 0, counts[z]):
			var last: bool = z == counts.size() - 1 and i == counts[z] - 1
			var hubr := (z == 0 and i == 1) or (z > 0 and i == 0)
			var sz := Vector2i(rng.randi_range(4, 7), rng.randi_range(4, 7))
			if hubr and not small: sz = Vector2i(rng.randi_range(9, 12), rng.randi_range(9, 12))
			elif not small and rng.randf() < .25: sz = Vector2i(rng.randi_range(7, 9), rng.randi_range(7, 9))
			if last: sz = Vector2i(11, 11)
			var ok := false
			for t in 160:
				var par: int
				if i == 0: par = rng.randi_range(maxi(0, first - counts[z - 1]), first - 1)
				elif style == "spine" and rng.randf() < .7: par = rooms.size() - 1 - (t / 40)
				elif style == "radial" and rng.randf() < .6: par = first + (1 if z == 0 and i > 1 else 0)
				else: par = rng.randi_range(first, rooms.size() - 1)
				par = clampi(par, first if i > 0 else 0, rooms.size() - 1)
				if rooms[par].kind == "cofre": continue
				if _attach(par, sz, z, 1 if i == 0 else 0, hubr or last): ok = true; break
				if t > 90 and not hubr and not last: sz = Vector2i(4, 4)
			if not ok: return false
			if last: rooms[-1].kind = "chefe"
	# atalhos dentro da mesma zona: o mapa vira malha, nao arvore
	for a in rooms.size():
		for b in range(a + 1, rooms.size()):
			if rooms[a].zone == rooms[b].zone and not rooms[a].links.has(b) and rng.randf() < .8: _loop(a, b)
	var made := 0
	for t in 60:
		if made >= (0 if small else 2): break
		var par := rng.randi_range(1, rooms.size() - 1)
		if rooms[par].kind in ["cofre", "chefe"]: continue
		if _attach(par, Vector2i(3, 3), rooms[par].zone, 2, false): rooms[-1].kind = "cofre"; made += 1
	_kinds()
	return true

func _carve_room(r: Rect2i, y: float, z: int, ce: float, kind: String) -> void:
	var id := rooms.size() + 1
	var big := r.size.x * r.size.y >= 64
	var cut := rng.randi_range(1, 2) if r.size.x >= 7 and r.size.y >= 7 and rng.randf() < .55 else 0
	rooms.append({r = r, y = y, zone = z, ceil = ce, kind = kind, links = [], big = big, sky = false, seen = false, cut = cut})
	for cy in range(r.position.y, r.end.y):
		for cx in range(r.position.x, r.end.x):
			var dx := mini(cx - r.position.x, r.end.x - 1 - cx); var dy := mini(cy - r.position.y, r.end.y - 1 - cy)
			if dx + dy < cut: continue
			_cell(Vector2i(cx, cy), id, [y, y, y, y], y + ce)

func _cell(c: Vector2i, id: int, hh: Array, ce: float) -> void:
	var i := ix(c); rid[i] = id; ceils[i] = ce
	for k in 4: hts[i * 4 + k] = hh[k]

func _free(r: Rect2i, pad: int) -> bool:
	var g := r.grow(pad)
	if g.position.x < 1 or g.position.y < 1 or g.end.x > W - 1 or g.end.y > H - 1: return false
	for y in range(g.position.y, g.end.y):
		for x in range(g.position.x, g.end.x):
			if rid[y * W + x] != 0: return false
	return true

func _attach(par: int, sz: Vector2i, z: int, lock: int, big: bool) -> bool:
	var p: Rect2i = rooms[par].r; var d: int = rng.randi_range(0, 3); var D: Vector2i = DIR[d]
	var L := rng.randi_range(3, 5); var cw := 1 if lock == 2 else (2 if big or rng.randf() < .45 else 1)
	var horiz := D.x != 0
	var lat := 1 if horiz else 0
	var ax := 0 if horiz else 1
	var pc: int = rooms[par].cut
	if p.size[lat] - pc * 2 < cw or sz[lat] - 4 < cw and sz[lat] > 6: return false
	var off := rng.randi_range(p.position[lat] + pc, p.end[lat] - pc - cw)
	var c0 := Vector2i.ZERO; c0[lat] = off
	c0[ax] = p.end[ax] if D[ax] > 0 else p.position[ax] - L
	var cs := Vector2i.ZERO; cs[lat] = cw; cs[ax] = L
	var rr := Rect2i(Vector2i.ZERO, sz)
	var m := 2 if sz[lat] >= 7 else 0
	rr.position[lat] = off - rng.randi_range(m, sz[lat] - cw - m)
	rr.position[ax] = c0[ax] + L if D[ax] > 0 else c0[ax] - sz[ax]
	if not _free(rr, 1): return false
	var cor := Rect2i(c0, cs); var chk := cor; chk.position[lat] -= 1; chk.size[lat] += 2
	if not _free(chk, 0): return false
	var y0: float = rooms[par].y
	var y1 := y0 + (0.0 if lock > 0 else float([-2, -1.5, 0, 0, 0, 1.5, 2][rng.randi_range(0, 6)]))
	if absf(y1) > 5: y1 = y0
	var ce := 4.5
	if lock == 2: ce = 3.2
	elif sz.x * sz.y >= 90: ce = 11.0
	elif sz.x * sz.y >= 49: ce = 6.5
	_carve_room(rr, y1, z, ce, "sala")
	var b := rooms.size() - 1
	_corridor(cor, ax, par if D[ax] > 0 else b, b if D[ax] > 0 else par, lock, z)
	return true

func _corridor(r: Rect2i, ax: int, a: int, b: int, lock: int, z: int) -> void:
	var ya: float = rooms[a].y; var yb: float = rooms[b].y; var L := r.size[ax]; var id := -(cors.size() + 1); var cells := []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var k := (x - r.position.x) if ax == 0 else (y - r.position.y)
			var h0 := lerpf(ya, yb, float(k) / L); var h1 := lerpf(ya, yb, float(k + 1) / L)
			_cell(Vector2i(x, y), id, [h0, h1, h1, h0] if ax == 0 else [h0, h0, h1, h1], maxf(h0, h1) + 3.3)
			cells.append(Vector2i(x, y))
	rooms[a].links.append(b); rooms[b].links.append(a)
	cors.append({r = r, ax = ax, a = a, b = b, lock = lock, zone = z, cells = cells})

func _loop(a: int, b: int) -> void:
	var A: Rect2i = rooms[a].r; var B: Rect2i = rooms[b].r
	for ax in 2:
		var lat := 1 - ax
		var p := A; var q := B; var ia := a; var ib := b
		if q.position[ax] < p.position[ax]: p = B; q = A; ia = b; ib = a
		var gap := q.position[ax] - p.end[ax]
		if gap < 2 or gap > 8: continue
		if absf(rooms[a].y - rooms[b].y) > gap * .9: continue
		var lo := maxi(p.position[lat] + rooms[ia].cut, q.position[lat] + rooms[ib].cut); var hi := mini(p.end[lat] - rooms[ia].cut, q.end[lat] - rooms[ib].cut)
		if hi - lo < 1: continue
		var c0 := Vector2i.ZERO; c0[lat] = rng.randi_range(lo, hi - 1); c0[ax] = p.end[ax]
		var cs := Vector2i.ONE; cs[ax] = gap
		var chk := Rect2i(c0, cs); chk.position[lat] -= 1; chk.size[lat] += 2
		if _free(chk, 0): _corridor(Rect2i(c0, cs), ax, ia, ib, 0, rooms[a].zone); return

func _kinds() -> void:
	var pool := ["loja", "oficina", "deposito", "salao", "salao", "deposito", "aposento"]
	var k := rng.randi_range(0, 6)
	for r in rooms:
		if r.kind != "sala": continue
		if r.big: r.kind = "praca"; r.sky = r.r.size.x * r.r.size.y >= 90
		else: r.kind = pool[k % pool.size()]; k += 1

## Sacadas so alcancaveis por cabo, Fenda ou salto alto
func balconies() -> void:
	for r in rooms:
		if r.kind != "praca" or r.r.size.x < 9 or r.r.size.y < 9: continue
		for t in 24:
			var c := Vector2i(rng.randi_range(r.r.position.x, r.r.end.x - 2), rng.randi_range(r.r.position.y, r.r.end.y - 2))
			var q := [c, c + Vector2i(1, 0), c + Vector2i(1, 1), c + Vector2i(0, 1)]
			var wall := 0; var ok := true
			for k in q:
				if at(k) != at(c) or not can_block(k): ok = false
				for d in DIR:
					if at(k + d) == 0: wall += 1
					if at(k + d) < 0: ok = false
			if not ok or wall < 3: continue
			for k in q:
				for j in 4: hts[ix(k) * 4 + j] = r.y + 3.4
				blocked[ix(k)] = 1
			r.balcony = Vector3((c.x + 1) * C, r.y + 3.4, (c.y + 1) * C); break

func make_nav() -> void:
	nav.region = Rect2i(0, 0, W, H); nav.cell_size = Vector2(C, C); nav.offset = Vector2(C / 2, C / 2)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; nav.update()
	for y in H:
		for x in W: nav.set_point_solid(Vector2i(x, y), rid[y * W + x] == 0 or blocked[y * W + x] != 0)
	for c in cors:
		if c.lock > 0: set_lock(c, true)
func set_lock(c: Dictionary, on: bool) -> void:
	for k in c.cells: nav.set_point_solid(k, on)

func near_free(c: Vector2i) -> Vector2i:
	if nav.is_in_boundsv(c) and not nav.is_point_solid(c): return c
	for r in range(1, 5): # anel por anel, sempre a livre mais proxima
		var b := c; var bd := 999
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := c + Vector2i(dx, dy); var d := dx * dx + dy * dy
				if d < bd and nav.is_in_boundsv(q) and not nav.is_point_solid(q): b = q; bd = d
		if bd < 999: return b
	return c
func path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var o := PackedVector3Array()
	for c in nav.get_id_path(near_free(cell(a)), near_free(cell(b))): o.append(center(c))
	return o
## Um bloqueio so e permitido se nao separa os vizinhos livres
func can_block(c: Vector2i) -> bool:
	if at(c) <= 0 or blocked[ix(c)] or reserved.has(c): return false
	var ring := [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0)]
	var f := []
	for o in ring:
		var q: Vector2i = c + o; f.append(at(q) != 0 and not blocked[ix(q)])
		if at(q) < 0: return false # nunca tapa boca de corredor
	var runs := 0; var any := false
	for i in [1, 3, 5, 7]:
		if not f[i]: continue
		any = true
		if not (f[(i + 1) % 8] and f[(i + 2) % 8]): runs += 1
	return any and runs <= 1
func free_cells(r: int) -> Array:
	var o := []; var q: Rect2i = rooms[r].r
	for y in range(q.position.y, q.end.y):
		for x in range(q.position.x, q.end.x):
			var c := Vector2i(x, y)
			if at(c) == r + 1 and not blocked[ix(c)]: o.append(c)
	return o
