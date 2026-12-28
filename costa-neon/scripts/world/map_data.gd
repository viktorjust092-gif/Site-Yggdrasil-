class_name MapData
## Layout determinístico da ilha: relevo, malha viária, bairros e grafo de tráfego.
## Só funções estáticas e dados imutáveis depois de init(), portanto seguro em threads.

const CH := 120.0            ## tamanho do chunk (m)
const HALF := 12             ## chunks de -12..12 = 25 x 25 = 3000 m
const RING := 980.0          ## "raio" da avenida costeira (superelipse)
const ROAD_HW := 7.0         ## meia largura das vias
const WATER_Y := -1.4
const SLAB := 0.12
const HILL := Vector2(-480, -480)
const HILL_R := 290.0
const HILL_H := 66.0
const LIGHT_HOUSE := Vector2(905, -905)
const N := 7

enum D { MAR, PRAIA, ORLA, CENTRO, PORTO, JARDIM, MORRO, PARQUE }
const D_NAMES: Array[String] = ["Mar Aberto", "Praia do Flamingo", "Orla Flamingo", "Centro Prisma", "Porto Ferrugem", "Jardim Tucano", "Morro do Sussurro", "Parque das Garças"]

static var ring_pts := PackedVector2Array()   ## avenida costeira, passo ~12 m, fechada
static var ring_n := PackedVector2Array()     ## normal para fora
static var nodes := PackedVector2Array()      ## grafo viário
static var adj: Array[PackedInt32Array] = []  ## vizinhos
static var node_ix := {}                      ## Vector2i -> índice (só cruzamentos da malha)
static var ring_edge := {}                    ## Vector2i(a,b) -> polilinha
static var ring_nodes := PackedInt32Array()
static var astar := AStar2D.new()
static var _ready := false

static func init() -> void:
	if _ready: return
	_ready = true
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
	for v: Vector2i in node_ix:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			if node_ix.has(v + d): _link(node_ix[v], node_ix[v + d])
	var on_ring := []
	for v: Vector2i in node_ix:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if arm(v.x, v.y, d) == 2:
				var p := ring_hit(v, d)
				var id := nodes.size()
				nodes.append(p)
				adj.append(PackedInt32Array())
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
	for k in nodes.size(): astar.add_point(k, nodes[k])
	for k in nodes.size():
		for m in adj[k]:
			if m > k: astar.connect_points(k, m)

static func _link(a: int, b: int) -> void:
	adj[a].append(b)
	adj[b].append(a)

static func node_ok(i: int, j: int) -> bool:
	if absi(i) > N or absi(j) > N: return false
	var p := Vector2(i, j) * CH
	return ring_s(p) < -8.0 and p.distance_to(HILL) > HILL_R

## 0 = sem rua, 1 = até o vizinho, 2 = até a avenida costeira
static func arm(i: int, j: int, d: Vector2i) -> int:
	if node_ok(i + d.x, j + d.y): return 1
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

static func ring_s(p: Vector2) -> float:
	var a := p.x / RING; var b := p.y / RING
	a *= a; b *= b
	return (pow(a * a + b * b, 0.25) - 1.0) * RING

static func beach_w(p: Vector2) -> float:
	return lerpf(42.0, 98.0, smoothstep(0.45, 0.9, p.x / maxf(p.length(), 1.0)))

static func shore_d(p: Vector2) -> float:
	return ring_s(p) - 16.0 - beach_w(p)

static func height(x: float, z: float) -> float:
	var p := Vector2(x, z)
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
	return y

static func normal(x: float, z: float) -> Vector3:
	var e := 2.0
	return Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()

## altura da onda; espelha water_body.gdshaderinc
static func wave(x: float, z: float, t: float) -> float:
	var amp := 0.12 + 0.30 * smoothstep(10.0, 260.0, shore_d(Vector2(x, z)))
	return WATER_Y + (sin(x * 0.085 + t * 1.1) * 0.5 + sin(z * 0.11 - t * 0.9) * 0.35 + sin((x + z) * 0.043 + t * 0.7) * 0.6) * amp

static func district(p: Vector2) -> D:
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
	return astar.get_closest_point(p)

static func is_ring_node(n: int) -> bool:
	return n >= node_ix.size()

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

## imagem do mapa para radar e menu (1 px = 3000/size m)
static func map_image(size := 500) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var m := 3000.0 / size
	var cols := {
		D.MAR: Color("16334f"), D.PRAIA: Color("b99a63"), D.ORLA: Color("4a2d52"), D.CENTRO: Color("38344f"),
		D.PORTO: Color("4d3a35"), D.JARDIM: Color("2f4a3a"), D.MORRO: Color("274d2b"), D.PARQUE: Color("2f6b3a")}
	# células 4x4 para custo baixo
	var st := 4
	for y in range(0, size, st):
		for x in range(0, size, st):
			var p := Vector2(x + 2, y + 2) * m - Vector2(1500, 1500)
			img.fill_rect(Rect2i(x, y, st, st), cols[district(p)])
	var road := Color("d9cfe8")
	for a in nodes.size():
		for b in adj[a]:
			if b < a: continue
			var e := edge_pts(a, b)
			for k in e.size() - 1:
				var p0 := (e[k] + Vector2(1500, 1500)) / m
				var p1 := (e[k + 1] + Vector2(1500, 1500)) / m
				var steps := int(maxf(p0.distance_to(p1), 1.0))
				for q in steps + 1:
					var c := p0.lerp(p1, float(q) / steps)
					img.fill_rect(Rect2i(int(c.x) - 1, int(c.y) - 1, 3, 3), road)
	return img
