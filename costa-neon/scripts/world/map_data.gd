class_name MapData
## Layout determinístico da ilha: relevo, malha viária, bairros e grafo de tráfego.
## Só funções estáticas e dados imutáveis depois de init(), portanto seguro em threads.

const CH := 120.0            ## tamanho do chunk (m)
const CAP := 1500.0          ## meia extensão da ilha-capital (resto do mundo em Terra)
const HX := 166              ## chunks de -166..166 e -106..106 = 40 x 25,6 km
const HZ := 106
const RING := 980.0          ## "raio" da avenida costeira (superelipse)
const ROAD_HW := 7.0         ## meia largura das vias
const WATER_Y := -1.4
const SLAB := 0.12
const HILL := Vector2(-480, -480)
const HILL_R := 290.0
const HILL_H := 66.0
const LIGHT_HOUSE := Vector2(905, -905)
const N := 7

enum K { MAIN, MID, CORNER, RING, HIGH }      ## cruzamento principal, boca de rua secundária, esquina secundária, orla, rodovia
enum D { MAR, PRAIA, ORLA, CENTRO, PORTO, JARDIM, MORRO, PARQUE, CAMPO, MATA, SERRA, SERTAO, AEROPORTO }
const D_NAMES: Array[String] = ["Mar Aberto", "Praia do Flamingo", "Orla Flamingo", "Centro Prisma", "Porto Ferrugem", "Jardim Tucano", "Morro do Sussurro", "Parque das Garças"]

static var ring_pts := PackedVector2Array()   ## avenida costeira, passo ~12 m, fechada
static var ring_n := PackedVector2Array()     ## normal para fora
static var nodes := PackedVector2Array()      ## grafo viário
static var adj: Array[PackedInt32Array] = []  ## vizinhos
static var node_ix := {}                      ## Vector2i -> índice (só cruzamentos principais, que têm semáforo)
static var kind := PackedByteArray()          ## K de cada nó
static var flat := {}                         ## Vector2i -> true: quadras planas inteiras, com ruas secundárias nas divisas
static var half_ix := {}                      ## coordenadas em meia quadra -> nó das ruas secundárias
static var grid := {}                         ## célula de 120 m -> nós, para busca rápida
static var ring_edge := {}                    ## Vector2i(a,b) -> polilinha
static var hw_edge := {}
static var ring_nodes := PackedInt32Array()
static var astar := AStar2D.new()
static var _ready := false

static func init() -> void:
	if _ready: return
	_ready = true
	Terra.init()
	# superelipse reamostrada por comprimento de arco
	var raw := PackedVector2Array()
	for k in 1441:
		var a := TAU * k / 1440.0
		var c := cos(a); var s := sin(a)
		raw.append(Vector2(c, s) * RING / pow(c * c * c * c + s * s * s * s, 0.25))
	var total := 0.0
	for k in 1440: total += raw[k].distance_to(raw[k + 1])
	var cnt := int(round(total / 12.0))
	var step := total / cnt
	var acc := 0.0
	ring_pts.append(raw[0])
	for k in 1440:
		var l := raw[k].distance_to(raw[k + 1])
		while acc + l >= step and ring_pts.size() < cnt:
			var t := (step - acc) / l
			raw[k] = raw[k].lerp(raw[k + 1], t)
			ring_pts.append(raw[k])
			l = raw[k].distance_to(raw[k + 1])
			acc = 0.0
		acc += l
	for k in ring_pts.size():
		var t := (ring_pts[(k + 1) % cnt] - ring_pts[(k - 1 + cnt) % cnt]).normalized()
		ring_n.append(Vector2(t.y, -t.x))
	# grafo
	for i in range(-N, N + 1):
		for j in range(-N, N + 1):
			if node_ok(i, j):
				node_ix[Vector2i(i, j)] = nodes.size()
				nodes.append(Vector2(i, j) * CH)
				adj.append(PackedInt32Array())
	for c: Vector2i in Terra.tcell:
		node_ix[c] = nodes.size()
		nodes.append(Vector2(c) * CH)
		adj.append(PackedInt32Array())
	for v: Vector2i in node_ix: if _flat(v): flat[v] = true
	kind.resize(nodes.size())
	_streets()
	var on_ring := []
	for v: Vector2i in node_ix:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if arm(v.x, v.y, d) == 2:
				var p := ring_hit(v, d)
				var id := nodes.size()
				_node(p, K.RING)
				_link(node_ix[v], id)
				on_ring.append([ring_index(p), id])
	on_ring.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for k in on_ring.size():
		var a: Array = on_ring[k]
		var b: Array = on_ring[(k + 1) % on_ring.size()]
		ring_nodes.append(a[1])
		var pl := PackedVector2Array([nodes[a[1]]])
		var q: int = int(a[0]) + 1
		var e: int = int(b[0]) if k < on_ring.size() - 1 else int(b[0]) + cnt
		while q < e:
			pl.append(ring_pts[q % cnt])
			q += 1
		pl.append(nodes[b[1]])
		_link(a[1], b[1])
		ring_edge[Vector2i(a[1], b[1])] = pl
		var rev := pl.duplicate()
		rev.reverse()
		ring_edge[Vector2i(b[1], a[1])] = rev
	_highways()
	for k in nodes.size():
		astar.add_point(k, nodes[k], 1.5 if kind[k] == K.CORNER else 1.0)
		var c := Vector2i(roundi(nodes[k].x / CH), roundi(nodes[k].y / CH))
		if not grid.has(c): grid[c] = PackedInt32Array()
		grid[c].append(k)
	for k in nodes.size():
		for m in adj[k]:
			if m > k: astar.connect_points(k, m)

## rodovias entram no grafo em lances de ~240 m
static func _highways() -> void:
	var id := {}
	for e: Dictionary in Terra.exit_list:
		var p := Vector2(e.p[0], e.p[1])
		if e.node: id[int(e.id)] = node_ix[Vector2i(int(e.node[0]), int(e.node[1]))]
		elif not e.air:
			for q in ring_nodes: if nodes[q].distance_to(p) < 3.0: id[int(e.id)] = q
	for h: Dictionary in Terra.hw:
		var pts: PackedVector3Array = h.p
		var last := pts.size() - 1
		for k: Array in [[h.a, pts[0]], [h.b, pts[last]]]:
			if not id.has(k[0]):
				id[k[0]] = _node(Vector2(k[1].x, k[1].z), K.HIGH)
		var n := maxi(roundi(last / 10.0), 1)
		var a: int = id[h.a]
		for q in n:
			var i0 := q * last / n
			var i1 := (q + 1) * last / n
			var b: int = id[h.b]
			if q < n - 1:
				b = _node(Vector2(pts[i1].x, pts[i1].z), K.HIGH)
			var pl := PackedVector2Array([nodes[a]])
			for k in range(i0 + (0 if nodes[a].distance_to(Vector2(pts[i0].x, pts[i0].z)) > 5.0 else 1), i1): pl.append(Vector2(pts[k].x, pts[k].z))
			pl.append(nodes[b])
			_link(a, b)
			ring_edge[Vector2i(a, b)] = pl
			var rev := pl.duplicate()
			rev.reverse()
			ring_edge[Vector2i(b, a)] = rev
			hw_edge[Vector2i(a, b)] = true
			hw_edge[Vector2i(b, a)] = true
			a = b

static func _node(p: Vector2, k: K) -> int:
	nodes.append(p)
	adj.append(PackedInt32Array())
	kind.append(k)
	return nodes.size() - 1

## quadra inteira no plano, longe da orla e do morro
static func _flat(v: Vector2i) -> bool:
	if absi(v.x) > N or absi(v.y) > N: return true
	var o := Vector2(v) * CH
	if o.distance_to(HILL) <= HILL_R + 86.0: return false
	for a: float in [-60.0, 60.0]:
		for b: float in [-60.0, 60.0]: if ring_s(o + Vector2(a, b)) > -12.0: return false
	return true

## rua secundária na divisa entre a quadra v e a vizinha v + d
static func sec(v: Vector2i, d: Vector2i) -> bool: return flat.has(v) and flat.has(v + d)

## malha principal (120 m) mais ruas secundárias nas divisas das quadras (chaves em meia quadra)
static func _streets() -> void:
	var deg := {}
	var axes: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1)]
	for v: Vector2i in flat:
		for d in axes:
			if not flat.has(v + d): continue
			var m := v * 2 + d
			var p := Vector2i(d.y, d.x)
			deg[m + p] = deg.get(m + p, 0) + 1
			deg[m - p] = deg.get(m - p, 0) + 1
	for c: Vector2i in deg: if deg[c] >= 2: half_ix[c] = _node(Vector2(c) * CH * 0.5, K.CORNER)
	for v: Vector2i in node_ix:
		for d in axes:
			if not node_ix.has(v + d): continue
			var m := v * 2 + d
			var p := Vector2i(d.y, d.x)
			if sec(v, d) and (half_ix.has(m + p) or half_ix.has(m - p)):
				var id := _node(Vector2(m) * CH * 0.5, K.MID)
				half_ix[m] = id
				_link(node_ix[v], id)
				_link(id, node_ix[v + d])
				for c: Vector2i in [m + p, m - p]: if half_ix.has(c): _link(id, half_ix[c])
			else: _link(node_ix[v], node_ix[v + d])

static func _link(a: int, b: int) -> void:
	adj[a].append(b)
	adj[b].append(a)

static func node_ok(i: int, j: int) -> bool:
	if absi(i) > N or absi(j) > N: return Terra.tcell.has(Vector2i(i, j))
	var p := Vector2(i, j) * CH
	return ring_s(p) < -8.0 and p.distance_to(HILL) > HILL_R

## 0 = sem rua, 1 = até o vizinho, 2 = até a avenida costeira
static func arm(i: int, j: int, d: Vector2i) -> int:
	if node_ok(i + d.x, j + d.y): return 1
	if absi(i) > N or absi(j) > N: return 1 if Terra.exits.has(Vector4i(i, j, d.x, d.y)) else 0
	var q := Vector2(i + d.x, j + d.y) * CH
	if q.distance_to(HILL) <= HILL_R: return 0
	return 2

static func ring_hit(v: Vector2i, d: Vector2i) -> Vector2:
	var p := Vector2(v) * CH
	if d.x != 0: return Vector2(d.x * pow(pow(RING, 4.0) - pow(p.y, 4.0), 0.25), p.y)
	return Vector2(p.x, d.y * pow(pow(RING, 4.0) - pow(p.x, 4.0), 0.25))

static func ring_index(p: Vector2) -> int:
	var best := 0
	var bd := 1e12
	for k in ring_pts.size():
		var d := ring_pts[k].distance_squared_to(p)
		if d < bd:
			bd = d
			best = k
	return best

static func in_cap(p: Vector2) -> bool: return absf(p.x) < CAP and absf(p.y) < CAP

## distância até a avenida costeira; fora da capital: negativo dentro das cidades
static func ring_s(p: Vector2) -> float:
	if not in_cap(p): return -100.0 if Terra.town_at(p) >= 0 else 500.0
	var a := p.x / RING; var b := p.y / RING
	a *= a; b *= b
	return (pow(a * a + b * b, 0.25) - 1.0) * RING

static func beach_w(p: Vector2) -> float:
	return lerpf(42.0, 98.0, smoothstep(0.45, 0.9, p.x / maxf(p.length(), 1.0)))

## metros até o aterro do aeroporto da capital; negativo em cima dele
static func fora_aero(p: Vector2) -> float:
	var q := (p - Terra.AERO.get_center()).abs() - Terra.AERO.size * 0.5
	return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0)

static func shore_d(p: Vector2) -> float:
	if not in_cap(p): return Terra.shore(p.x, p.y)
	var s := ring_s(p)
	var d := s - 16.0 - beach_w(p)
	if s > 300.0: d = lerpf(d, Terra.shore(p.x, p.y), smoothstep(300.0, 500.0, s))
	return minf(d, fora_aero(p) - 4.0)

static func height(x: float, z: float) -> float:
	var p := Vector2(x, z)
	if not in_cap(p): return Terra.height(x, z)
	var fa := fora_aero(p) if x > 1000.0 else 1e6
	if fa <= 0.0: return Terra.AERO_Y
	var dh := p.distance_to(HILL)
	if dh < HILL_R:
		var t := 1.0 - dh / HILL_R
		var top := smoothstep(0.0, 0.86, t) * HILL_H
		return top + (sin(x * 0.045) * cos(z * 0.052)) * 2.4 * smoothstep(0.05, 0.3, t) * smoothstep(1.0, 0.8, t)
	var s := ring_s(p)
	if s < 16.0: return 0.0
	var bw := beach_w(p)
	var y := 0.0
	if s < 16.0 + bw:
		var u := (s - 16.0) / bw
		y = WATER_Y * u * u * (1.6 - 0.6 * u) + sin(s * 0.16 + x * 0.02) * 0.18 * u * (1.0 - u) * 4.0
	else:
		y = WATER_Y - minf((s - 16.0 - bw) * 0.075, 17.0)
	var dl := p.distance_to(LIGHT_HOUSE)
	if dl < 70.0: y = maxf(y, lerpf(4.5, -6.0, smoothstep(18.0, 70.0, dl)))
	if s > 300.0: y = lerpf(y, Terra.base_h(x, z), smoothstep(300.0, 500.0, s))
	return y if fa > 10.0 else lerpf(Terra.AERO_Y, y, fa / 10.0) # talude de pedras

## altura do asfalto (0 nas cidades), com pontes e rodovias
static func road_y(p: Vector2) -> float:
	var r := Terra.road_at(p)
	return r.y if r.x < 9.0 else Terra.town_y(p)

static func place(p: Vector2) -> String:
	if in_cap(p) and Terra.road_at(p).x > 9.0 and fora_aero(p) > 12.0: return D_NAMES[district(p)]
	return Terra.place(p)

static func normal(x: float, z: float) -> Vector3:
	var e := 2.0
	return Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()

## altura da onda; espelha water_body.gdshaderinc
static func wave(x: float, z: float, t: float) -> float:
	var amp := 0.12 + 0.30 * smoothstep(10.0, 260.0, shore_d(Vector2(x, z)))
	return WATER_Y + (sin(x * 0.085 + t * 1.1) * 0.5 + sin(z * 0.11 - t * 0.9) * 0.35 + sin((x + z) * 0.043 + t * 0.7) * 0.6) * amp

static func district(p: Vector2) -> D:
	if not in_cap(p): return Terra.district(p)
	if fora_aero(p) < 6.0: return D.AEROPORTO
	var s := ring_s(p)
	if p.distance_to(HILL) < HILL_R + 10.0: return D.MORRO
	if s > 16.0:
		if p.y > 900.0 and absf(p.x) < 420.0 and s < 90.0: return D.PORTO
		return D.PRAIA if shore_d(p) < 4.0 else D.MAR
	if p.y > 480.0 and absf(p.x) < 620.0: return D.PORTO
	if absf(p.x - 60.0) < 390.0 and absf(p.y) < 400.0:
		var c := Vector2i(floori(p.x / CH), floori(p.y / CH))
		if c == Vector2i(-2, 1) or c == Vector2i(-2, 2): return D.PARQUE
		return D.CENTRO
	if p.x > 640.0: return D.ORLA
	return D.JARDIM

static func in_city(p: Vector2, margin := 0.0) -> bool:
	return ring_s(p) < -margin and p.distance_to(HILL) > HILL_R + 20.0

## polilinha da aresta a->b
static func edge_pts(a: int, b: int) -> PackedVector2Array:
	var k := Vector2i(a, b)
	if ring_edge.has(k): return ring_edge[k]
	return PackedVector2Array([nodes[a], nodes[b]])

static func nearest_node(p: Vector2) -> int:
	var c := Vector2i(roundi(p.x / CH), roundi(p.y / CH))
	var best := -1
	var bd := 1e12
	for r in 9:
		if best >= 0 and bd < (r - 0.5) * (r - 0.5) * CH * CH: break
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				if maxi(absi(x), absi(z)) != r: continue
				var l: Variant = grid.get(c + Vector2i(x, z))
				if l == null: continue
				for k: int in l:
					var d := nodes[k].distance_squared_to(p)
					if d < bd:
						bd = d
						best = k
	return best if best >= 0 else astar.get_closest_point(p)

static func tem_semaforo(n: int) -> bool: return kind[n] == K.MAIN and adj[n].size() >= 3

## recuo da faixa de carros antes do cruzamento n, vindo de m
static func trim(n: int, m: int) -> float:
	match kind[n]:
		K.MID: return 9.5 if kind[m] == K.CORNER else 6.0
		K.CORNER: return 4.8
	return 10.5

## calçada do lado side (-1 ou 1) da aresta a->b, de esquina a esquina
static func walk_pts(a: int, b: int, side: float) -> PackedVector2Array:
	var e := edge_pts(a, b)
	var n := e.size()
	var small := kind[a] == K.CORNER or kind[b] == K.CORNER
	var off := 4.6 if small else 9.3
	var o := PackedVector2Array()
	for i in n:
		var d := (e[mini(i + 1, n - 1)] - e[maxi(i - 1, 0)]).normalized()
		var p := e[i]
		if i == 0: p += d * (4.6 if kind[a] == K.CORNER or (kind[a] == K.MID and not small) else 9.3)
		elif i == n - 1: p -= d * (4.6 if kind[b] == K.CORNER or (kind[b] == K.MID and not small) else 9.3)
		o.append(p + Vector2(-d.y, d.x) * side * off)
	return o

## rota pelas ruas como polilinha
static func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var ids := astar.get_id_path(nearest_node(from), nearest_node(to))
	var out := PackedVector2Array()
	for k in ids.size():
		if k == 0: out.append(nodes[ids[0]])
		else:
			var e := edge_pts(ids[k - 1], ids[k])
			for m in range(1, e.size()): out.append(e[m])
	return out

## ponto da rua mais próximo + direção
static func nearest_road(p: Vector2) -> Array:
	var best := p
	var dir := Vector2.RIGHT
	var bd := 1e12
	var n := nearest_node(p)
	var cand := PackedInt32Array([n])
	cand.append_array(adj[n])
	for a in cand:
		for b in adj[a]:
			var e := edge_pts(a, b)
			for k in e.size() - 1:
				var q := Geometry2D.get_closest_point_to_segment(p, e[k], e[k + 1])
				var d := q.distance_squared_to(p)
				if d < bd:
					bd = d
					best = q
					dir = (e[k + 1] - e[k]).normalized()
	return [best, dir]

## recorte detalhado do mapa em torno de c (span metros), usado pelo radar; roda em thread
static func map_image(c := Vector2.ZERO, span := 3000.0, size := 500) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var m := span / size
	var o := c - Vector2(span, span) * 0.5
	var cols := {
		D.MAR: Color("16334f"), D.PRAIA: Color("b99a63"), D.ORLA: Color("4a2d52"), D.CENTRO: Color("38344f"),
		D.PORTO: Color("4d3a35"), D.JARDIM: Color("2f4a3a"), D.MORRO: Color("274d2b"), D.PARQUE: Color("2f6b3a"),
		D.CAMPO: Color("4d6b34"), D.MATA: Color("234a2a"), D.SERRA: Color("5b4c42"), D.SERTAO: Color("9a6238"), D.AEROPORTO: Color("45475a")}
	# células 4x4 para custo baixo
	var st := 4
	for y in range(0, size, st):
		for x in range(0, size, st): img.fill_rect(Rect2i(x, y, st, st), cols[district(o + Vector2(x + 2, y + 2) * m)])
	var road := Color("d9cfe8")
	var lim := Rect2(o, Vector2(span, span)).grow(300.0)
	for a in nodes.size():
		if not lim.has_point(nodes[a]): continue
		for b in adj[a]:
			if b < a and lim.has_point(nodes[b]): continue
			var e := edge_pts(a, b)
			var w := 4 if hw_edge.has(Vector2i(a, b)) else (2 if kind[a] == K.CORNER or kind[b] == K.CORNER else 3)
			for k in e.size() - 1:
				var p0 := (e[k] - o) / m
				var p1 := (e[k + 1] - o) / m
				var steps := int(maxf(p0.distance_to(p1), 1.0))
				for q in steps + 1:
					var t := p0.lerp(p1, float(q) / steps)
					img.fill_rect(Rect2i(int(t.x) - 1, int(t.y) - 1, w, w), road)
	return img
