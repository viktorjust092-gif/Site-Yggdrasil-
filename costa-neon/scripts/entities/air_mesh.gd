class_name AirMesh
extends MB
## Aviões e helicópteros peça por peça: fuselagem em seções, asas com perfil aerodinâmico, superfícies de comando, trem de pouso, motores e cabine.
## Cada vértice leva o eixo da peça móvel (CUSTOM0/CUSTOM1), então tudo sai em 1 draw call animado por air.gdshader.
## hd = malha de perto; sem ele, a mesma forma com poucos anéis. Roda em thread.

enum P {FIXA, AILERON, PROFUNDOR, LEME, FLAPE, TREM, HELICE, BEQUILHA, CAUDA}

## origem do piloto sentado
const ASSENTO := {
	"cessna": Vector3(-0.27, 0.86, -0.92), "hidro": Vector3(-0.27, 2.11, -0.92), "acrobata": Vector3(0, 0.74, -0.05), "biplano": Vector3(0, 0.98, 0.50), "ultraleve": Vector3(0, 0.52, -0.24),
	"bis": Vector3(0, 1.00, 0.08), "jatinho": Vector3(-0.34, 1.26, -2.95), "jato": Vector3(-0.40, 1.40, -4.00), "boeing": Vector3(-0.62, 3.52, -14.00), "cargueiro": Vector3(-0.72, 2.34, -7.95),
	"caca": Vector3(0, 1.52, -3.10), "asa": Vector3(-0.42, 1.76, -2.50), "helico": Vector3(-0.36, 0.72, -1.62), "helivip": Vector3(-0.44, 0.90, -2.32), "helico_pm": Vector3(-0.38, 0.78, -1.72)}
const OLHO := 0.86               ## altura dos olhos acima do assento

static var info := {}            ## tipo -> {helices: [[pos, raio, eixo]], jatos: [[pos, raio]], pontas: [esq, dir]}

var s: Dictionary
var hd := true
var vd := MB.new()               ## vidro transparente (só na malha de perto)
var h0 := PackedFloat32Array()
var h1 := PackedFloat32Array()
var forma: Array = []            ## seções da fuselagem atual: [z, centro y, meia largura, acima, abaixo, expoente]
var fx_ := 0.0                   ## deslocamento lateral da forma atual
var helices: Array = []
var jatos: Array = []
var pontas: Array = []
var corpo: Array = []            ## fuselagem para a colisão: [z0, z1, barriga, topo, meia largura]
var vidros: Array = []           ## janelas em (z, ângulo): viram buracos no forro da cabine
var _o := Vector3.ZERO
var _d := Vector3.UP
var _p := 0.0
var _g := 0.0

func vert(p: Vector3, nn: Vector3, uv_: Variant = null) -> int:
	h0.append_array([_o.x, _o.y, _o.z, _p])
	h1.append_array([_d.x, _d.y, _d.z, _g])
	return super(p, nn, uv_)

func movel(peca: int, o: Vector3, d: Vector3, g: float) -> void:
	_p = peca
	_o = xf * o
	_d = (xf.basis * d).normalized()
	_g = g

func fixa() -> void:
	_p = 0.0
	_g = 0.0

func build(sp: Dictionary, perto: bool) -> AirMesh:
	s = sp
	hd = perto
	col = Color.WHITE
	call("_" + String(s.id))
	return self

func malha() -> ArrayMesh:
	var m := ArrayMesh.new()
	var a := arrays()
	a[Mesh.ARRAY_CUSTOM0] = h0
	a[Mesh.ARRAY_CUSTOM1] = h1
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	m.surface_set_material(0, Mats.m.air)
	if not vd.ix.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, vd.arrays())
		m.surface_set_material(1, Mats.m.car_glass)
	if not info.has(s.id): info[s.id] = {helices = helices, jatos = jatos, pontas = pontas, corpo = corpo}
	return m

# ---------------------------------------------------------------- regiões do shader
func reg(k: int, c := Color.WHITE) -> void:
	u2 = Vector2(k, 0)
	col = c
	u = Vector2.ZERO

## pintura: desenho (ver aero_tinta no shader), parâmetro e brilho
func tinta(m: int, par := 0.0, brilho := 1.0, segunda := false) -> void: reg(11 if segunda else 0, Color(m / 15.0, brilho, par))

func escuro() -> void: reg(2)
func metal(k := 1.0) -> void: reg(35, Color(k, k, k))
func cor(c: Color) -> void: reg(8, c)

## vidro com cabine simulada atrás: teto, linha da janela, meia largura e as duas fileiras de bancos
func vidro(teto: float, linha: float, hw: float, z1: float, z2: float) -> void:
	reg(1, Color(teto / 3.0, linha / 3.0, hw / 2.0, 0.5) if teto < 3.0 else Color.WHITE)
	u = Vector2(z1, z2)

# ---------------------------------------------------------------- formas
static func _inc(a: float, b: float) -> float: return 0.0 if a * b <= 0.0 else 2.0 * a * b / (a + b)

## seção da fuselagem em z, com transição suave entre as estações dadas
static func corte(st: Array, z: float) -> PackedFloat32Array:
	var n := st.size()
	var i := 0
	while i < n - 2 and z > st[i + 1][0]: i += 1
	var a: Array = st[i]
	var b: Array = st[i + 1]
	var dz: float = b[0] - a[0]
	var t := clampf((z - a[0]) / dz, 0.0, 1.0)
	var o := PackedFloat32Array([z])
	for k in range(1, 6):
		var d: float = (b[k] - a[k]) / dz
		var da := d if i == 0 else _inc((a[k] - st[i - 1][k]) / (a[0] - st[i - 1][0]), d)
		var db := d if i == n - 2 else _inc(d, (st[i + 2][k] - b[k]) / (st[i + 2][0] - b[0]))
		var t2 := t * t
		var t3 := t2 * t
		o.append((2.0 * t3 - 3.0 * t2 + 1.0) * a[k] + (t3 - 2.0 * t2 + t) * da * dz + (-2.0 * t3 + 3.0 * t2) * b[k] + (t3 - t2) * db * dz)
	return o

## ponto da superfície: z e ângulo (0 = direita, PI/2 = topo)
func pt(z: float, a: float) -> Vector3:
	var c := corte(forma, z)
	var e := 2.0 / c[5]
	var x := cos(a)
	var y := sin(a)
	return Vector3(fx_ + signf(x) * pow(absf(x), e) * c[2], c[1] + signf(y) * pow(absf(y), e) * (c[3] if y > 0.0 else c[4]), z)

## furos: aberturas de cabine [z0, z1, ângulo da borda], só na malha de perto
func casco(st: Array, k := 0, passo := 0.0, furos := []) -> void:
	forma = st
	if corpo.is_empty():
		var hw := 0.0
		for q: Array in st: hw = maxf(hw, q[2])
		corpo = [st[-1][0], st[0][0], 99.0, 0.0, hw]
		for q: Array in st:
			if q[2] < hw * 0.55: continue
			corpo = [minf(corpo[0], q[0]), maxf(corpo[1], q[0]), minf(corpo[2], q[1] - q[4]), maxf(corpo[3], q[1] + q[3]), hw]
	if k == 0: k = 28 if hd else 12
	var zs := PackedFloat32Array()
	for i in st.size() - 1:
		var z0: float = st[i][0]
		var z1: float = st[i + 1][0]
		var n := mini(maxi(ceili((z1 - z0) / (passo if passo > 0.0 else s.l / 30.0)), 1), 8) if hd else 1
		for q in n + (1 if i == st.size() - 2 else 0): zs.append(lerpf(z0, z1, float(q) / n))
	var an := PackedFloat32Array()
	for q in k: an.append(TAU * q / k)
	if not hd: furos = []
	for f: Array in furos:
		for z: float in [f[0], f[1]]:
			for i in range(zs.size() - 2, 0, -1): if absf(zs[i] - z) < 0.07: zs.remove_at(i)
			zs.append(z)
		zs.sort()
		for a: float in [f[2], PI - f[2]]:
			var m := 0
			for q in k: if absf(TAU * q / k - a) < absf(TAU * m / k - a): m = q
			an[m] = a
	var rs := []
	for z in zs:
		var r := PackedVector3Array()
		for a in an: r.append(pt(z, a))
		rs.append(r)
	var i0 := ix.size()
	loft(rs)
	if furos.is_empty(): return
	var nx := ix.slice(0, i0)
	for r in zs.size() - 1:
		for q in k:
			var fora := true
			for f: Array in furos:
				if zs[r] > f[0] - 0.01 and zs[r + 1] < f[1] + 0.01 and an[q] > f[2] - 0.01 and q + 1 < k and an[q + 1] < PI - f[2] + 0.01: fora = false
			var o := i0 + (r * k + q) * 6
			if fora: nx.append_array(ix.slice(o, o + 6))
	nx.append_array(ix.slice(i0 + (zs.size() - 1) * k * 6))
	ix = nx
	for f: Array in furos: _cocho(f[0], f[1], f[2])

## interior de uma cabine aberta: paredes, antepara da frente e de trás
func _cocho(z0: float, z1: float, a0: float) -> void:
	cor(Color(0.105, 0.10, 0.095))
	var g := []
	for i in 7:
		var l := PackedVector3Array()
		for q in 19: l.append(_dentro(lerpf(z0, z1, i / 6.0), lerpf(PI - a0, TAU + a0, q / 18.0), 0.02))
		g.append(l)
	grade(g, null, Vector3.ZERO, true)
	for e: Array in [[z0, Vector3.BACK], [z1, Vector3.FORWARD]]: _antepara(e[0], e[1])

func _dentro(z: float, a: float, d: float) -> Vector3:
	var p := pt(z, a)
	var c := Vector3(fx_, corte(forma, z)[1], z)
	return p + (c - p).normalized() * d

func _antepara(z: float, n: Vector3) -> void:
	var c := corte(forma, z)
	var i := vert(Vector3(fx_, c[1], z), n)
	for q in 24: vert(_dentro(z, TAU * q / 24.0, 0.02), n)
	for q in 24: tri_i(i, i + 1 + q, i + 1 + (q + 1) % 24)

## forro das cabines fechadas, com as janelas recortadas e moldura em volta
func _forro(z0: float, z1: float) -> void:
	if not hd: return
	var nz := 26
	var na := 48
	var js := []
	for q: Array in vidros:
		var o := PackedVector2Array()
		for p: Array in q: o.append(Vector2(p[0], p[1]))
		js.append(o)
	var teto := Color(0.30, 0.29, 0.275)
	var baixo := Color(0.085, 0.085, 0.09)
	for i in nz:
		for q in na:
			var za := lerpf(z0, z1, float(i) / nz)
			var zb := lerpf(z0, z1, float(i + 1) / nz)
			var a0 := TAU * q / na - PI * 0.5
			var a1 := TAU * (q + 1) / na - PI * 0.5
			var m := Vector2((za + zb) * 0.5, (a0 + a1) * 0.5)
			var livre := false
			for o: PackedVector2Array in js: if Geometry2D.is_point_in_polygon(m, o): livre = true
			if livre: continue
			cor(teto if sin(m.y) > 0.12 else baixo)
			var p := [_dentro(za, a0, 0.03), _dentro(za, a1, 0.03), _dentro(zb, a1, 0.03), _dentro(zb, a0, 0.03)]
			quad(p[0], p[1], p[2], p[3], (Vector3(fx_, corte(forma, m.x)[1], m.x) - (p[0] + p[2]) * 0.5).normalized())
	cor(Color(0.055, 0.055, 0.06))
	for o: PackedVector2Array in js:
		for e in 4:
			var ant := []
			for k in 9:
				var w := o[e].lerp(o[(e + 1) % 4], k / 8.0)
				if w.x < z0 or w.x > z1:
					ant = []
					continue
				var p := _dentro(w.x, w.y, 0.045)
				var w2 := o[e].lerp(o[(e + 1) % 4], k / 8.0 + 0.02)
				var t := (_dentro(w2.x, w2.y, 0.045) - p).normalized()
				var n := (Vector3(fx_, corte(forma, w.x)[1], w.x) - p).normalized()
				var lado := n.cross(t).normalized() * maxf((z1 - z0) / nz, 0.05) * 0.62
				var at := [p - lado, p + lado, n]
				if not ant.is_empty(): quad(ant[0], ant[1], at[1], at[0], n)
				ant = at
	for e: Array in [[z0, Vector3.BACK], [z1, Vector3.FORWARD]]:
		cor(baixo)
		_antepara(e[0], e[1])

## malha de pontos com normais por diferença, virada para `fora` a partir do eixo da fuselagem
func grade(g: Array, alvo: MB = null, plano := Vector3.ZERO, dentro := false) -> void:
	var b: MB = self if alvo == null else alvo
	var nr := g.size()
	var nc: int = g[0].size()
	var i0 := b.v.size()
	for r in nr:
		for c in nc:
			var p: Vector3 = g[r][c]
			var n: Vector3 = (g[mini(r + 1, nr - 1)][c] - g[maxi(r - 1, 0)][c]).cross(g[r][mini(c + 1, nc - 1)] - g[r][maxi(c - 1, 0)]).normalized()
			var ref := plano
			if ref == Vector3.ZERO: ref = (p - Vector3(fx_, corte(forma, p.z)[1], p.z)) * (-1.0 if dentro else 1.0)
			b.vert(p, n if n.dot(ref) > 0.0 else -n, Vector2(float(c) / (nc - 1), float(r) / (nr - 1)) if u == Vector2.ZERO else null)
	for r in nr - 1:
		for c in nc - 1:
			var a := i0 + r * nc + c
			b.tri_i(a, a + 1, a + nc + 1)
			b.tri_i(a, a + nc + 1, a + nc)

## remendo colado na fuselagem entre quatro cantos [z, ângulo] (vidros, portas, faixas)
func remendo(q: Array, nu := 6, nv := 3, off := 0.006, alvo: MB = null) -> void:
	if hd and u2.x == 1.0: vidros.append(q)
	if not hd: nu = maxi(nu / 2, 1); nv = maxi(nv / 2, 1)
	var g := []
	for i in nv + 1:
		var l := PackedVector3Array()
		var t := float(i) / nv
		for j in nu + 1:
			var w := float(j) / nu
			var z := lerpf(lerpf(q[0][0], q[1][0], w), lerpf(q[3][0], q[2][0], w), t)
			var a := lerpf(lerpf(q[0][1], q[1][1], w), lerpf(q[3][1], q[2][1], w), t)
			var p := pt(z, a)
			var c := Vector3(fx_, corte(forma, z)[1], z)
			l.append(p + (p - c).normalized() * off)
		g.append(l)
	grade(g, alvo)

## os dois lados de uma vez: ângulo a do lado direito vira PI - a do esquerdo
func dobro(q: Array, nu := 6, nv := 3, off := 0.006) -> void:
	remendo(q, nu, nv, off)
	remendo(q.map(func(p: Array) -> Array: return [p[0], PI - p[1]]), nu, nv, off)

## ângulo da superfície na altura y (lado direito)
func ang(z: float, y: float) -> float:
	var c := corte(forma, z)
	var d := y - c[1]
	var q := clampf(absf(d) / (c[3] if d > 0.0 else c[4]), 0.0, 1.0)
	return asin(pow(q, c[5] * 0.5)) * signf(d)

## janela arredondada dos dois lados
func janela(z: float, y: float, hw: float, hh: float) -> void:
	var k := 12 if hd else 6
	for sg: float in [-1.0, 1.0]:
		var c := _na_pele(z, y, sg)
		var n := Vector3(sg, 0.12, 0).normalized()
		var i := vert(c, n)
		for q in k:
			var a := TAU * q / k
			var x := signf(cos(a)) * pow(absf(cos(a)), 0.7) * hw
			var h := signf(sin(a)) * pow(absf(sin(a)), 0.7) * hh
			vert(_na_pele(z + x, y + h, sg), n)
		for q in k: tri_i(i, i + 1 + q, i + 1 + (q + 1) % k)

func _na_pele(z: float, y: float, sg: float, off := 0.008) -> Vector3:
	var p := pt(z, ang(z, y))
	return Vector3(fx_ + sg * (p.x - fx_ + off), y, z)

# ---------------------------------------------------------------- superfícies com perfil
static func _yt(w: float) -> float: return 5.0 * (0.2969 * sqrt(w) - 0.1260 * w - 0.3516 * w * w + 0.2843 * w * w * w - 0.1015 * w * w * w * w)

## faixa de asa entre as frações de corda u0 e u1; estações [bordo de ataque, corda, espessura relativa]
func faixa(st: Array, n: Vector3, u0: float, u1: float, nu: int, c0 := true, c1 := true) -> void:
	var us := PackedFloat32Array()
	for k in nu + 1:
		var t := float(k) / nu
		us.append(lerpf(u0, u1, pow(t, 1.8) if u0 <= 0.0 else t))
	var i0 := [0, 0]
	for m in 2:
		var sg := 1.0 if m == 0 else -1.0
		i0[m] = v.size()
		for q: Array in st:
			for w in us:
				var e := 0.004
				var y := _yt(w) * (1.12 if m == 0 else 0.82)
				var dy := (_yt(minf(w + e, 1.0)) - _yt(maxf(w - e, 0.0))) / (minf(w + e, 1.0) - maxf(w - e, 0.0))
				var nn := (n * sg - Vector3.BACK * dy * float(q[2])).normalized() if w > 0.001 else (Vector3.FORWARD + n * sg * 0.25).normalized()
				vert((q[0] as Vector3) + Vector3(0, 0, w * float(q[1])) + n * sg * y * float(q[2]) * float(q[1]), nn)
		for r in st.size() - 1:
			for c in nu:
				var a: int = i0[m] + r * (nu + 1) + c
				tri_i(a, a + 1, a + nu + 2)
				tri_i(a, a + nu + 2, a + nu + 1)
	# fecha a frente e as laterais
	if u0 > 0.0:
		for r in st.size() - 1:
			var a := v[i0[0] + r * (nu + 1)]
			var b := v[i0[0] + (r + 1) * (nu + 1)]
			_cru(a, b, v[i0[1] + (r + 1) * (nu + 1)], v[i0[1] + r * (nu + 1)], Vector3.FORWARD)
	if u1 < 1.0:
		for r in st.size() - 1: _cru(v[i0[0] + r * (nu + 1) + nu], v[i0[0] + (r + 1) * (nu + 1) + nu], v[i0[1] + (r + 1) * (nu + 1) + nu], v[i0[1] + r * (nu + 1) + nu], Vector3.BACK)
	var d := ((st[-1][0] as Vector3) - (st[0][0] as Vector3)).normalized()
	for e: Array in [[c0, 0, -d], [c1, st.size() - 1, d]]:
		if not e[0]: continue
		for c in nu: _cru(v[i0[0] + e[1] * (nu + 1) + c], v[i0[0] + e[1] * (nu + 1) + c + 1], v[i0[1] + e[1] * (nu + 1) + c + 1], v[i0[1] + e[1] * (nu + 1) + c], e[2])

## quad com pontos já transformados
func _cru(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	var x := xf
	xf = Transform3D.IDENTITY
	quad(a, b, c, d, x.basis * n)
	xf = x

## um lado da asa: raiz e ponta (bordo de ataque), cordas, espessuras; mov = [[peça, s0, s1, ganho]] no bordo de fuga
func asa(a: Vector3, c: Vector3, ca: float, cc: float, ea: float, ec: float, mov: Array, uh := 0.72, ponta := true, bordo := false, ns := 0) -> void:
	var d := (c - a).normalized()
	var n := Vector3.BACK.cross(d).normalized()
	if n.y < -0.001: n = -n
	if ns == 0: ns = 4 if hd else 1
	var est := func(t: float) -> Array: return [a.lerp(c, t), lerpf(ca, cc, t), lerpf(ea, ec, t)]
	var todas := func(s0: float, s1: float) -> Array:
		var o := []
		var k := maxi(roundi((s1 - s0) * ns), 1)
		for i in k + 1: o.append(est.call(lerpf(s0, s1, float(i) / k)))
		return o
	var nu := 9 if hd else 3
	var tm := col
	var tr := u2
	var ini := 0.0
	if bordo and hd:
		metal(1.1)
		faixa(todas.call(0.0, 1.0), n, 0.0, 0.05, 3, false, false)
		col = tm
		u2 = tr
		ini = 0.05
	if mov.is_empty() or not hd and ca < 1.2: faixa(todas.call(0.0, 1.0), n, ini, 1.0, nu + 2)
	else:
		faixa(todas.call(0.0, 1.0), n, ini, uh, nu, true, not ponta)
		var at := 0.0
		for m: Array in mov:
			if m[1] > at + 0.001: faixa(todas.call(at, m[1]), n, uh, 1.0, 3 if hd else 1)
			var p0: Array = est.call(m[1])
			var p1: Array = est.call(m[2])
			var e0: Vector3 = p0[0] + Vector3(0, 0, p0[1] * uh)
			var e1: Vector3 = p1[0] + Vector3(0, 0, p1[1] * uh)
			var dir := e1 - e0
			if dir.x < 0.0 or absf(dir.x) < 0.01 and dir.y < 0.0: dir = -dir
			movel(m[0], e0, dir, m[3])
			faixa(todas.call(m[1] + 0.004, m[2] - 0.004), n, uh + 0.006, 1.0, 3 if hd else 1)
			fixa()
			at = m[2]
		if at < 0.999: faixa(todas.call(at, 1.0), n, uh, 1.0, 3 if hd else 1, true, not ponta)
	if ponta and hd:
		var tl := cc * ec * 1.6 + cc * 0.10
		var o := []
		for t: float in [0.0, 0.4, 0.7, 0.9, 1.0]:
			var k := sqrt(maxf(1.0 - t * t, 0.0004))
			o.append([c + d * tl * t + Vector3(0, 0, cc * 0.45 * (1.0 - k)), cc * k, ec])
		faixa(o, n, 0.0, 1.0, nu, false, false)

func asas(a: Vector3, c: Vector3, ca: float, cc: float, ea: float, ec: float, mov: Array, uh := 0.72, ponta := true, bordo := false, ns := 0) -> void:
	for sg: float in [-1.0, 1.0]:
		var mv := mov.map(func(m: Array) -> Array: return [m[0], m[1], m[2], m[3] * (sg if m[0] == P.AILERON else 1.0)])
		asa(Vector3(a.x * sg, a.y, a.z), Vector3(c.x * sg, c.y, c.z), ca, cc, ea, ec, mv, uh, ponta, bordo, ns)

func profundor(a: Vector3, c: Vector3, ca: float, cc: float, uh := 0.6) -> void: asas(a, c, ca, cc, 0.09, 0.08, [[P.PROFUNDOR, 0.06, 0.98, -1.0]], uh, true, false, 2 if hd else 1)
func deriva(a: Vector3, c: Vector3, ca: float, cc: float, uh := 0.62) -> void: asa(a, c, ca, cc, 0.10, 0.09, [[P.LEME, 0.05, 0.98, -1.0]], uh, true, false, 2 if hd else 1)

# ---------------------------------------------------------------- sólidos de revolução
## perfil [ao longo do eixo, raio] em torno do eixo Z de t; andar para +Z deixa a normal para fora
func rev(t: Transform3D, pf: PackedVector2Array, k := 0) -> void:
	if k == 0: k = 24 if hd else 10
	var n := pf.size()
	var nn := PackedVector2Array()
	for i in n:
		var d := pf[mini(i + 1, n - 1)] - pf[maxi(i - 1, 0)]
		nn.append(Vector2(-d.y, d.x).normalized())
	var i0 := v.size()
	for i in n:
		for q in k + 1:
			var a := TAU * q / k
			var r := Vector3(cos(a), sin(a), 0)
			vert(t * (r * pf[i].y + Vector3(0, 0, pf[i].x)), t.basis * (r * nn[i].y + Vector3(0, 0, nn[i].x)))
	for i in n - 1:
		for q in k:
			var a := i0 + i * (k + 1) + q
			tri_i(a, a + 1, a + k + 2)
			tri_i(a, a + k + 2, a + k + 1)

static func _em(p: Vector3) -> Transform3D: return Transform3D(Basis.IDENTITY, p)
static func _eixo_x(p: Vector3) -> Transform3D: return Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), p)

func roda(p: Vector3, r: float, w: float) -> void:
	var t := _eixo_x(p)
	reg(2, Color.WHITE)
	var h := w * 0.5
	rev(t, PackedVector2Array([Vector2(-h * 0.7, r * 0.52), Vector2(-h, r * 0.70), Vector2(-h * 0.92, r * 0.90), Vector2(-h * 0.45, r), Vector2(h * 0.45, r), Vector2(h * 0.92, r * 0.90), Vector2(h, r * 0.70), Vector2(h * 0.7, r * 0.52)]), 20 if hd else 9)
	if hd:
		metal(0.9)
		for g: float in [-1.0, 1.0]:
			var i := vert(p + Vector3(g * h * 0.5, 0, 0), Vector3(g, 0, 0))
			for q in 14: vert(p + Vector3(g * h * 0.72, sin(TAU * q / 14.0) * r * 0.54, cos(TAU * q / 14.0) * r * 0.54), Vector3(g, 0, 0))
			for q in 14: tri_i(i, i + 1 + q, i + 1 + (q + 1) % 14)

func tubo(a: Vector3, b: Vector3, r: float, r1 := -1.0, k := 0) -> void: tube(a, b, r, r if r1 < 0.0 else r1, k if k > 0 else (10 if hd else 5))

## perna de trem: articulação o, roda em p; dobra em torno de d com ângulo g (0 = fixa); par = duas rodas
func perna(o: Vector3, p: Vector3, r: float, w: float, d: Vector3, g: float, nariz := false, par := 0.0, tandem := 0.0) -> void:
	movel(P.BEQUILHA if nariz else P.TREM, o, d, g)
	metal(0.95)
	var topo := p + Vector3(0, r * 1.25, 0)
	tubo(o, o.lerp(topo, 0.62), r * 0.24)
	tubo(o.lerp(topo, 0.55), topo, r * 0.16)
	if hd and g != 0.0:
		tubo(o.lerp(topo, 0.62) + Vector3(0, 0, r * 0.2), topo + Vector3(0, 0, r * 0.55), r * 0.07)
		cor(Color(0.85, 0.85, 0.83))
		box(o.lerp(topo, 0.45) + Vector3(w * 1.5 * signf(p.x) if absf(p.x) > 0.1 else w * 1.6, 0, 0), Vector3(0.02, (o.y - topo.y) * 0.75, r * 1.1))
		metal(0.95)
	for tz: float in ([-tandem, tandem] if tandem > 0.0 else [0.0]):
		if par > 0.0:
			metal(0.9)
			tubo(p + Vector3(-par, 0, tz), p + Vector3(par, 0, tz), r * 0.16)
			tubo(topo, p + Vector3(0, 0, tz), r * 0.15)
			for g2: float in [-1.0, 1.0]: roda(p + Vector3(g2 * par, 0, tz), r, w)
		else:
			metal(0.9)
			tubo(topo, p + Vector3(w * 0.9, 0, tz), r * 0.13)
			tubo(p + Vector3(w * 0.9, 0, tz), p + Vector3(0, 0, tz), r * 0.13)
			roda(p + Vector3(0, 0, tz), r, w)
	fixa()

## calota aerodinâmica de roda (polaina)
func polaina(p: Vector3, r: float, w: float, l: float) -> void:
	var f := forma
	var x := fx_
	fx_ = p.x
	casco([[p.z - l * 0.45, p.y + r * 0.15, 0.02, 0.02, 0.02, 2.0], [p.z - l * 0.36, p.y + r * 0.12, w * 0.7, r * 0.62, r * 0.50, 2.2], [p.z - l * 0.08, p.y + r * 0.1, w, r * 1.02, r * 0.62, 2.4], [p.z + l * 0.2, p.y + r * 0.2, w * 0.66, r * 0.66, r * 0.55, 2.2], [p.z + l * 0.55, p.y + r * 0.4, 0.015, 0.03, 0.03, 2.0]], 14 if hd else 8, l * 0.14)
	forma = f
	fx_ = x

## hélice: cubo em p, raio, número de pás, raio do cone
func helice(p: Vector3, r: float, np: int, cone: float, corda := 0.13, eixo := Vector3.BACK, cor_pa := Color(0.03, 0.03, 0.035), passo := 1.0) -> void:
	helices.append([p, r, eixo])
	movel(P.HELICE, p, eixo, 1.0)
	var ex := Vector3.RIGHT if absf(eixo.y) < 0.5 else Vector3.RIGHT
	var ey := eixo.cross(ex).normalized()
	var ts: Array = [0.10, 0.28, 0.52, 0.76, 0.93, 1.0] if hd else [0.10, 0.55, 1.0]
	for q in np:
		var a := TAU * q / np
		var d := ex * cos(a) + ey * sin(a)
		var t := eixo.cross(d).normalized()
		var fs := []
		for k: float in ts:
			var tw := lerpf(1.05, 0.28, pow(k, 0.7)) * passo
			var ch := corda * r * (0.55 + 1.9 * k * (1.0 - k) + 0.25 * (1.0 - k)) * (0.45 if k >= 1.0 else 1.0)
			var dc := t * cos(tw) + eixo * sin(tw)
			fs.append([p + d * r * k, dc * ch * 0.5, eixo.cross(dc).dot(d) * 0.0 + ch * 0.07, dc.cross(d).normalized()])
		for i in fs.size() - 1:
			var amarelo: bool = i == fs.size() - 2 and eixo.y == 0.0
			cor(Color(0.92, 0.70, 0.06) if amarelo else cor_pa)
			u2.y = 1.0
			var a0: Array = fs[i]
			var a1: Array = fs[i + 1]
			for g: float in [-1.0, 1.0]:
				var n: Vector3 = a0[3] * g
				quad(a0[0] - a0[1], a0[0] + n * a0[2], a1[0] + a1[3] * g * a1[2], a1[0] - a1[1], (n - a0[1].normalized() * 0.4).normalized())
				quad(a0[0] + n * a0[2], a0[0] + a0[1], a1[0] + a1[1], a1[0] + a1[3] * g * a1[2], (n + a0[1].normalized() * 0.4).normalized())
	if cone > 0.0:
		tinta(0)
		var pf := PackedVector2Array()
		for k in 7: pf.append(Vector2(-cone * 1.9 * cos(PI * 0.5 * k / 6.0) + cone * 0.35, maxf(cone * sin(PI * 0.5 * k / 6.0), 0.002)))
		pf.append(Vector2(cone * 0.55, cone))
		rev(_em(p), pf, 18 if hd else 8)
	fixa()

## motor a jato: boca em p, raio, comprimento
func turbina(p: Vector3, r: float, l: float, desenho := 0) -> void:
	var t := _em(p)
	if desenho >= 0: tinta(desenho)
	rev(t, PackedVector2Array([Vector2(l * 0.05, r * 0.955), Vector2(l * 0.14, r), Vector2(l * 0.32, r * 1.03), Vector2(l * 0.55, r * 1.0), Vector2(l * 0.78, r * 0.88), Vector2(l * 0.92, r * 0.74)]))
	metal(1.25)
	rev(t, PackedVector2Array([Vector2(l * 0.06, r * 0.80), Vector2(l * 0.02, r * 0.815), Vector2(0, r * 0.86), Vector2(l * 0.012, r * 0.92), Vector2(l * 0.05, r * 0.957)]))
	reg(17)
	rev(t, PackedVector2Array([Vector2(l * 0.17, r * 0.79), Vector2(l * 0.06, r * 0.80)]))
	reg(32, Color(r * 0.79 / 4.0, 0, 0))
	u = Vector2(p.x, p.y)
	var i := vert(p + Vector3(0, 0, l * 0.16), Vector3.FORWARD, u)
	var k := 20 if hd else 8
	for q in k: vert(p + Vector3(cos(TAU * q / k) * r * 0.79, sin(TAU * q / k) * r * 0.79, l * 0.16), Vector3.FORWARD, u)
	for q in k: tri_i(i, i + 1 + q, i + 1 + (q + 1) % k)
	reg(33, Color(0.35, 0, 0))
	rev(t, PackedVector2Array([Vector2(l * 0.92, r * 0.74), Vector2(l * 0.915, r * 0.70), Vector2(l * 0.72, r * 0.66)]))
	rev(t, PackedVector2Array([Vector2(l * 0.70, r * 0.50), Vector2(l * 0.98, r * 0.42), Vector2(l * 1.0, r * 0.38), Vector2(l * 0.98, r * 0.34)]))
	rev(t, PackedVector2Array([Vector2(l * 0.90, r * 0.26), Vector2(l * 1.02, r * 0.20), Vector2(l * 1.16, r * 0.02)]), 12 if hd else 6)
	jatos.append([p + Vector3(0, 0, l * 1.0), r * 0.4])

func luz(p: Vector3, c: Color, tipo: float, r := 0.05) -> void:
	reg(30, Color(c.r, c.g, c.b, tipo))
	ball(p, Vector3(r, r, r * 1.5), 8 if hd else 5, 5 if hd else 3)

func luzes(asa_y: Vector3, cauda: Vector3, topo: Vector3, k := 0.05) -> void:
	luz(Vector3(-asa_y.x, asa_y.y, asa_y.z), Color(1.0, 0.05, 0.03), 1.0, k)
	luz(asa_y, Color(0.05, 1.0, 0.18), 1.0, k)
	luz(Vector3(-asa_y.x, asa_y.y, asa_y.z + k * 3.0), Color(1, 1, 1), 0.5, k * 0.8)
	luz(asa_y + Vector3(0, 0, k * 3.0), Color(1, 1, 1), 0.5, k * 0.8)
	luz(cauda, Color(1, 1, 1), 1.0, k * 0.8)
	luz(topo, Color(1.0, 0.04, 0.02), 0.25, k * 1.2)
	pontas = [Vector3(-asa_y.x, asa_y.y, asa_y.z), asa_y]

## letras pintadas nos dois lados da fuselagem: célula de signs_air.png sobre o mesmo desenho da pintura; tom 0 escuro, 1 claro, 2 cor da aeronave
func matricula(z0: float, z1: float, y: float, h: float, cel: int, desenho := 1, par := 0.0, tom := 0, segue := false) -> void:
	if not hd: return
	for sg: float in [-1.0, 1.0]:
		reg(21, Color(desenho / 15.0, 1.0, par, [0.9, 0.5, 0.2][tom]))
		var o := Vector2(cel % 4, cel / 4) / Vector2(4.0, 8.0)
		var n := maxi(ceili((z1 - z0) / 0.45), 4)
		var i0 := v.size()
		for r in 4:
			for c in n + 1:
				var w := float(c) / n
				var z := lerpf(z0, z1, w)
				var cy := corte(forma, z)[1]
				var yy := lerpf(y + h * 0.5, y - h * 0.5, r / 3.0) + (cy if segue else 0.0)
				vert(_na_pele(z, yy, sg, 0.004), Vector3(sg, clampf((yy - cy) * 0.6, -0.8, 0.8), 0).normalized(), o + Vector2(lerpf(0.03, 0.97, w if sg < 0.0 else 1.0 - w), lerpf(0.05, 0.95, r / 3.0)) / Vector2(4.0, 8.0))
		for r in 3:
			for c in n:
				var a := i0 + r * (n + 1) + c
				tri_i(a, a + 1, a + n + 2)
				tri_i(a, a + n + 2, a + n + 1)

## painel, bancos e manche vistos da câmera de cabine; x do piloto, tampo do painel em (y, z)
func cabine(y: float, z: float, hw: float, lados: Array, manche := true) -> void:
	if not hd: return
	var a: Vector3 = ASSENTO[s.id]
	if not vidros.is_empty(): _forro(forma[0][0] + 0.05 if s.has("heli") else z - 0.55, a.z + 0.95)
	for dz: float in [-0.20, 0.0, 0.20]: # tudo por dentro da chapa
		y = minf(y, pt(z + dz, PI * 0.5).y - 0.09)
		for dy: float in [-0.45, 0.05]: hw = minf(hw, pt(z + dz, ang(z + dz, y + dy)).x - 0.05)
	escuro()
	box(Vector3(0, y - 0.26, z - 0.10), Vector3(hw * 2.0, 0.52, 0.18))
	box(Vector3(0, y + 0.03, z + 0.02), Vector3(hw * 2.0, 0.045, 0.36))
	for px: float in lados:
		reg(31)
		var i := vert(Vector3(px - 0.29, y - 0.40, z), Vector3.BACK, Vector2(0, 0))
		vert(Vector3(px + 0.29, y - 0.40, z), Vector3.BACK, Vector2(1, 0))
		vert(Vector3(px + 0.29, y - 0.02, z), Vector3.BACK, Vector2(1, 1))
		vert(Vector3(px - 0.29, y - 0.02, z), Vector3.BACK, Vector2(0, 1))
		tri_i(i, i + 1, i + 2)
		tri_i(i, i + 2, i + 3)
		if manche:
			escuro()
			tubo(Vector3(px, y - 0.36, z), Vector3(px, y - 0.34, z + 0.24), 0.018)
			HDParts.bend(self, [Vector3(px - 0.15, y - 0.24, z + 0.25), Vector3(px - 0.15, y - 0.34, z + 0.25), Vector3(px + 0.15, y - 0.34, z + 0.25), Vector3(px + 0.15, y - 0.24, z + 0.25)], 0.017, 6)
		cor(Color(0.10, 0.09, 0.085))
		box(Vector3(px, a.y + 0.02, a.z + 0.06), Vector3(0.46, 0.14, 0.50))
		box(Vector3(px, a.y + 0.42, a.z + 0.34), Vector3(0.44, 0.74, 0.12))
	escuro()
	box(Vector3(0, y - 0.42, z + 0.16), Vector3(0.16, 0.30, 0.34))
	for k in 3:
		cor([Color(0.05, 0.05, 0.05), Color(0.05, 0.12, 0.5), Color(0.6, 0.05, 0.03)][k])
		tubo(Vector3(-0.045 + k * 0.045, y - 0.27, z + 0.14), Vector3(-0.045 + k * 0.045, y - 0.16, z + 0.08), 0.008)
		ball(Vector3(-0.045 + k * 0.045, y - 0.15, z + 0.075), Vector3.ONE * 0.017, 6, 4)

## bolha transparente a partir da borda da cabine: [z, borda y, meia largura, altura]
func bolha(st: Array, arco := 0.10) -> void:
	var f := []
	for q: Array in st: f.append([q[0], q[1], q[2], q[3], 0.02, 2.2])
	var guarda := forma
	forma = f
	var g := []
	var nz := 14 if hd else 5
	for i in nz + 1:
		var l := PackedVector3Array()
		for k in (13 if hd else 6): l.append(pt(lerpf(st[0][0], st[-1][0], float(i) / nz), PI * k / (12.0 if hd else 5.0)))
		g.append(l)
	if hd: grade(g, vd)
	else:
		reg(1)
		grade(g)
	if hd: # moldura do para-brisa e trilho
		escuro()
		var z: float = lerpf(st[0][0], st[-1][0], 0.30)
		var ant := pt(z, 0.0)
		for k in range(1, 13):
			var p := pt(z, PI * k / 12.0)
			tubo(ant, p, 0.018, 0.018, 6)
			ant = p
		for sg: float in [0.0, PI]:
			ant = pt(st[0][0], sg)
			for i in range(1, 9):
				var p := pt(lerpf(st[0][0], st[-1][0], i / 8.0), sg)
				tubo(ant, p, 0.018, 0.018, 5)
				ant = p
	forma = guarda

# ---------------------------------------------------------------- monomotor de asa alta (com trem fixo ou flutuadores)
func _cessna() -> void: _alta(0.0, false)
func _hidro() -> void: _alta(1.25, true)

func _alta(dy: float, agua: bool) -> void:
	var y := 1.16 + dy
	tinta(1, y / 6.0 + 0.03)
	casco([[-3.62, y, 0.28, 0.25, 0.27, 2.2], [-3.50, y, 0.44, 0.35, 0.38, 2.6], [-3.0, y, 0.52, 0.41, 0.46, 2.9], [-2.35, y + 0.01, 0.56, 0.44, 0.52, 3.0], [-1.55, y + 0.09, 0.60, 0.78, 0.62, 3.2],
		[-0.6, y + 0.09, 0.61, 0.80, 0.63, 3.2], [0.5, y + 0.09, 0.58, 0.76, 0.60, 3.0], [1.2, y + 0.12, 0.46, 0.53, 0.52, 2.6], [2.6, y + 0.22, 0.26, 0.31, 0.34, 2.3], [4.05, y + 0.36, 0.06, 0.13, 0.15, 2.0]])
	var tet := y + 0.80
	vidro(tet, y + 0.32, 0.72, -0.72, 0.10)
	remendo([[-2.27, 0.62], [-2.27, PI - 0.62], [-1.56, PI - 0.86], [-1.56, 0.86]], 12, 5)
	dobro([[-2.20, 0.50], [-1.62, 0.26], [-1.62, 0.92], [-1.66, 0.92]], 4, 4)
	dobro([[-1.52, 0.26], [-0.66, 0.24], [-0.66, 0.92], [-1.52, 0.92]], 5, 3)
	dobro([[-0.52, 0.26], [0.42, 0.30], [0.30, 0.92], [-0.52, 0.92]], 5, 3)
	remendo([[0.62, 0.95], [0.62, PI - 0.95], [1.18, PI - 0.85], [1.18, 0.85]], 6, 3)
	escuro()
	for g: float in [-1.0, 1.0]: # entradas de ar do motor
		reg(17)
		HDDisc(Vector3(g * 0.22, y + 0.06, -3.632), 0.12, 0.085, Vector3.FORWARD)
	metal(0.6)
	tubo(Vector3(0.16, y - 0.42, -2.9), Vector3(0.18, y - 0.60, -2.62), 0.035)
	tinta(0)
	var wy := tet + 0.03
	for g: float in [-1.0, 1.0]: tubo(Vector3(g * 0.58, y - 0.24, -0.78), Vector3(g * 2.55, wy + 0.02, -0.72), 0.045)
	tinta(7)
	asas(Vector3(0.30, wy, -1.40), Vector3(5.40, wy + 0.16, -1.28), 1.62, 1.12, 0.13, 0.12, [[P.FLAPE, 0.06, 0.48, 1.0], [P.AILERON, 0.52, 0.96, 1.0]])
	box(Vector3(0, wy + 0.05, -0.62), Vector3(0.66, 0.17, 1.36))
	tinta(0)
	asas(Vector3(4.55, wy + 0.135, -1.30), Vector3(5.38, wy + 0.162, -1.285), 1.215, 1.126, 0.140, 0.130, [], 0.72, false)
	tinta(7)
	profundor(Vector3(0.10, y + 0.38, 3.05), Vector3(1.70, y + 0.38, 3.32), 0.98, 0.62)
	tinta(0)
	deriva(Vector3(0, y + 0.44, 2.50), Vector3(0, y + 1.55, 3.55), 1.32, 0.62)
	asa(Vector3(0, y + 0.44, 1.55), Vector3(0, y + 0.62, 2.62), 1.1, 0.12, 0.06, 0.06, [], 0.7, false)
	if agua:
		for g: float in [-1.0, 1.0]:
			tinta(7)
			var f := forma
			fx_ = g * 1.32
			casco([[-3.95, 0.75, 0.05, 0.05, 0.05, 2.0], [-3.55, 0.67, 0.26, 0.20, 0.24, 2.4], [-2.4, 0.61, 0.38, 0.28, 0.42, 2.6], [-0.4, 0.59, 0.40, 0.29, 0.46, 2.6], [-0.36, 0.61, 0.40, 0.27, 0.34, 2.6], [1.4, 0.67, 0.30, 0.20, 0.26, 2.4], [2.75, 0.77, 0.05, 0.06, 0.08, 2.0]], 16 if hd else 8)
			forma = f
			fx_ = 0.0
			metal(0.8)
			tubo(Vector3(g * 1.30, 0.89, -2.1), Vector3(g * 0.46, y - 0.46, -2.0), 0.045)
			tubo(Vector3(g * 1.30, 0.87, 0.15), Vector3(g * 0.50, y - 0.50, 0.05), 0.045)
			tubo(Vector3(g * 1.30, 0.89, -2.1), Vector3(g * 0.50, y - 0.50, 0.05), 0.022)
			movel(P.LEME, Vector3(g * 1.32, 0.65, 2.72), Vector3.UP, -1.0)
			box(Vector3(g * 1.32, 0.57, 2.90), Vector3(0.03, 0.50, 0.30))
			fixa()
		metal(0.8)
		for z: float in [-2.1, 0.15]: tubo(Vector3(-1.3, 0.91, z), Vector3(1.3, 0.91, z), 0.035)
		for g: float in [-1.0, 1.0]:
			perna(Vector3(g * 1.32, 0.42, 0.35), Vector3(g * 1.32, 0.17, 0.42), 0.17, 0.12, Vector3.RIGHT, -1.4, false, 0.0)
			perna(Vector3(g * 1.32, 0.42, -2.95), Vector3(g * 1.32, 0.13, -3.0), 0.13, 0.09, Vector3.RIGHT, 1.4, true, 0.0)
	else:
		for g: float in [-1.0, 1.0]:
			tinta(0)
			tubo(Vector3(g * 0.48, 0.70, 0.02), Vector3(g * 1.18, 0.30, 0.14), 0.05, 0.035)
			roda(Vector3(g * 1.25, 0.21, 0.15), 0.21, 0.14)
			if hd:
				tinta(0)
				polaina(Vector3(g * 1.25, 0.21, 0.15), 0.23, 0.12, 0.95)
		perna(Vector3(0, 0.80, -2.72), Vector3(0, 0.19, -2.86), 0.19, 0.13, Vector3.RIGHT, 0.0, true)
	helice(Vector3(0, y, -3.74), 0.96, 3 if agua else 2, 0.16)
	cabine(y + 0.43, -2.02, 0.56, [-0.27, 0.27])
	matricula(1.42, 2.72, y + 0.27, 0.30, 5 if agua else 0, 1, y / 6.0 + 0.03)
	reg(4)
	HDDisc(Vector3(0, y - 0.22, -3.60), 0.09, 0.06, Vector3.FORWARD)
	luzes(Vector3(5.52, wy + 0.17, -0.95), Vector3(0, y + 0.42, 4.08), Vector3(0, y + 1.66, 3.92))

## disco oval plano
func HDDisc(p: Vector3, rx: float, ry: float, n: Vector3) -> void:
	var k := 14 if hd else 7
	var ax := Vector3.RIGHT if absf(n.x) < 0.5 else Vector3.BACK
	var ay := n.cross(ax).normalized()
	var i := vert(p, n)
	for q in k: vert(p + ax * cos(TAU * q / k) * rx + ay * sin(TAU * q / k) * ry, n)
	for q in k: tri_i(i, i + 1 + q, i + 1 + (q + 1) % k)

# ---------------------------------------------------------------- acrobático
func _acrobata() -> void:
	tinta(1, 0.155)
	casco([[-3.02, 1.08, 0.26, 0.25, 0.27, 2.2], [-2.92, 1.08, 0.40, 0.34, 0.37, 2.4], [-2.35, 1.08, 0.48, 0.41, 0.45, 2.5], [-1.45, 1.07, 0.46, 0.38, 0.49, 2.5], [-0.85, 1.05, 0.44, 0.35, 0.49, 2.7],
		[0.45, 1.06, 0.42, 0.37, 0.47, 2.6], [1.15, 1.10, 0.35, 0.37, 0.41, 2.3], [2.2, 1.17, 0.20, 0.27, 0.29, 2.2], [3.18, 1.24, 0.06, 0.15, 0.17, 2.0]], 0, 0.0, [[-0.98, 0.44, 0.72]])
	if not hd:
		escuro()
		remendo([[-0.95, 0.75], [-0.95, PI - 0.75], [0.42, PI - 0.75], [0.42, 0.75]], 6, 5, 0.012)
	bolha([[-1.38, 1.40, 0.12, 0.04], [-1.0, 1.39, 0.33, 0.30], [-0.45, 1.37, 0.39, 0.52], [0.05, 1.37, 0.37, 0.50], [0.75, 1.42, 0.12, 0.10]])
	cabine(1.46, -0.74, 0.30, [0.0], false)
	escuro()
	tubo(Vector3(0, 0.95, -0.50), Vector3(0, 1.32, -0.46), 0.016)
	reg(17)
	for g: float in [-1.0, 1.0]: HDDisc(Vector3(g * 0.21, 1.16, -3.03), 0.12, 0.08, Vector3.FORWARD)
	tinta(3)
	asas(Vector3(0.30, 0.98, -1.08), Vector3(3.92, 1.04, -0.78), 1.52, 0.86, 0.15, 0.14, [[P.AILERON, 0.10, 0.97, 1.0]], 0.74)
	tinta(0)
	profundor(Vector3(0.06, 1.28, 2.30), Vector3(1.42, 1.28, 2.55), 0.92, 0.52, 0.5)
	deriva(Vector3(0, 1.34, 2.05), Vector3(0, 2.20, 2.70), 1.18, 0.62, 0.48)
	for g: float in [-1.0, 1.0]:
		tinta(0)
		tubo(Vector3(g * 0.34, 0.68, -1.38), Vector3(g * 0.92, 0.32, -1.52), 0.05, 0.035)
		roda(Vector3(g * 0.98, 0.19, -1.52), 0.19, 0.13)
		if hd:
			tinta(0)
			polaina(Vector3(g * 0.98, 0.19, -1.52), 0.21, 0.11, 0.85)
	metal()
	tubo(Vector3(0, 1.08, 2.80), Vector3(0, 0.74, 3.02), 0.025)
	movel(P.BEQUILHA, Vector3(0, 0.74, 3.02), Vector3.UP, 0.0)
	roda(Vector3(0, 0.66, 3.05), 0.09, 0.05)
	fixa()
	helice(Vector3(0, 1.08, -3.14), 0.94, 3, 0.19, 0.15)
	matricula(1.02, 2.12, 1.20, 0.26, 6, 1, 0.155)
	luzes(Vector3(3.98, 1.045, -0.42), Vector3(0, 1.30, 3.24), Vector3(0, 2.28, 3.05), 0.045)

# ---------------------------------------------------------------- biplano de cabine aberta
func _biplano() -> void:
	tinta(0)
	casco([[-2.62, 1.32, 0.36, 0.36, 0.36, 2.0], [-2.35, 1.32, 0.47, 0.46, 0.47, 2.1], [-1.5, 1.30, 0.50, 0.46, 0.54, 2.3], [-0.6, 1.29, 0.48, 0.44, 0.55, 2.4], [0.8, 1.29, 0.43, 0.44, 0.52, 2.4], [1.9, 1.34, 0.28, 0.34, 0.38, 2.2], [3.45, 1.44, 0.06, 0.14, 0.17, 2.0]], 0, 0.0, [[-0.96, -0.28, 0.78], [0.14, 0.86, 0.78]])
	# motor radial de sete cilindros
	metal(0.55)
	ball(Vector3(0, 1.32, -2.72), Vector3(0.25, 0.25, 0.30), 14 if hd else 8, 7 if hd else 4)
	for k in (7 if hd else 5):
		var a := TAU * k / (7.0 if hd else 5.0) + PI * 0.5
		var d := Vector3(cos(a), sin(a), 0)
		metal(0.42)
		tubo(Vector3(0, 1.32, -2.72) + d * 0.20, Vector3(0, 1.32, -2.72) + d * 0.52, 0.085)
		if hd:
			for m in 4:
				metal(0.75 if m % 2 == 0 else 0.35)
				tubo(Vector3(0, 1.32, -2.72) + d * (0.27 + m * 0.055), Vector3(0, 1.32, -2.72) + d * (0.295 + m * 0.055), 0.108)
			escuro()
			tubo(Vector3(0, 1.32, -2.72) + d * 0.52, Vector3(0, 1.32, -2.72) + d * 0.57, 0.055)
	metal(0.5)
	tubo(Vector3(0.30, 0.92, -2.5), Vector3(0.42, 0.80, -1.6), 0.045)
	# duas naceles abertas com borda de couro
	for z: float in [-0.62, 0.50]:
		if not hd:
			reg(17)
			remendo([[z - 0.34, 0.78], [z - 0.34, PI - 0.78], [z + 0.34, PI - 0.78], [z + 0.34, 0.78]], 6, 4, 0.010)
		else:
			cor(Color(0.17, 0.075, 0.03))
			var ant := Vector3.ZERO
			for k in 25:
				var a := TAU * k / 24.0
				var p := pt(z + signf(cos(a)) * pow(absf(cos(a)), 0.4) * 0.355, PI * 0.5 + signf(sin(a)) * pow(absf(sin(a)), 0.4) * 0.80) + Vector3(0, 0.012, 0)
				if k > 0: tubo(ant, p, 0.030, 0.030, 6)
				ant = p
			for i in 3: # para-brisa de três folhas
				var a0 := PI * 0.5 + (i - 1.5) * 0.42
				var a1 := PI * 0.5 + (i - 0.5) * 0.42
				var p0 := pt(z - 0.36, a0)
				var p1 := pt(z - 0.36, a1)
				var h := Vector3(0, 0.24, 0.10)
				var e0 := vd.v.size()
				var n := Vector3(0, 0.4, -1).normalized()
				for q: Vector3 in [p0, p1, p1 + h, p0 + h]: vd.vert(q + Vector3(0, 0, absf((q.x)) * 0.35), n)
				vd.tri_i(e0, e0 + 1, e0 + 2)
				vd.tri_i(e0, e0 + 2, e0 + 3)
	# asas de lona com nervuras, montantes e estais
	tinta(5, 1.0, 0.25)
	asas(Vector3(0, 2.46, -1.78), Vector3(4.62, 2.54, -1.50), 1.42, 1.36, 0.10, 0.10, [], 0.72)
	asas(Vector3(0.36, 0.92, -1.20), Vector3(4.25, 1.12, -0.98), 1.36, 1.28, 0.10, 0.10, [[P.AILERON, 0.50, 0.95, 1.0]], 0.74)
	for g: float in [-1.0, 1.0]:
		tinta(0)
		for q: Array in [[Vector3(3.05, 1.12, -0.80), Vector3(3.05, 2.48, -1.40)], [Vector3(3.05, 1.12, -0.10), Vector3(3.05, 2.48, -0.62)], [Vector3(3.05, 1.12, -0.10), Vector3(3.05, 2.48, -1.40)], [Vector3(0.42, 1.68, -1.35), Vector3(0.58, 2.44, -1.45)], [Vector3(0.42, 1.68, -0.95), Vector3(0.58, 2.44, -0.75)], [Vector3(0.42, 1.68, -1.35), Vector3(0.58, 2.44, -0.75)]]:
			tubo(Vector3(q[0].x * g, q[0].y, q[0].z), Vector3(q[1].x * g, q[1].y, q[1].z), 0.030, 0.030, 7 if hd else 4)
		if hd:
			metal(0.9)
			for q: Array in [[Vector3(0.45, 0.98, -0.75), Vector3(3.02, 2.46, -1.20)], [Vector3(0.45, 0.98, -0.55), Vector3(3.02, 2.46, -1.05)], [Vector3(0.58, 2.44, -1.10), Vector3(3.02, 1.10, -0.50)]]: tubo(Vector3(q[0].x * g, q[0].y, q[0].z), Vector3(q[1].x * g, q[1].y, q[1].z), 0.007, 0.007, 4)
	tinta(5, 0.0, 0.25)
	profundor(Vector3(0.06, 1.50, 2.58), Vector3(1.62, 1.50, 2.92), 1.02, 0.62, 0.52)
	tinta(0)
	deriva(Vector3(0, 1.52, 2.52), Vector3(0, 2.38, 3.02), 1.12, 0.74, 0.46)
	for g: float in [-1.0, 1.0]:
		tinta(0)
		tubo(Vector3(g * 0.36, 0.82, -1.95), Vector3(g * 0.92, 0.32, -1.72), 0.045)
		tubo(Vector3(g * 0.36, 0.80, -1.25), Vector3(g * 0.92, 0.32, -1.72), 0.030)
		roda(Vector3(g * 1.0, 0.29, -1.72), 0.29, 0.15)
	metal()
	tubo(Vector3(-0.95, 0.31, -1.72), Vector3(0.95, 0.31, -1.72), 0.025)
	tubo(Vector3(0, 1.28, 2.95), Vector3(0, 0.98, 3.18), 0.028)
	movel(P.BEQUILHA, Vector3(0, 0.98, 3.18), Vector3.UP, 0.0)
	roda(Vector3(0, 0.90, 3.22), 0.11, 0.06)
	fixa()
	helice(Vector3(0, 1.32, -3.06), 1.18, 2, 0.0, 0.14, Vector3.BACK, Color(0.24, 0.10, 0.04))
	metal(0.9)
	ball(Vector3(0, 1.32, -3.10), Vector3(0.09, 0.09, 0.10), 10, 6)
	if hd: # painel e manche da nacele do piloto
		var a: Vector3 = ASSENTO.biplano
		reg(31)
		var i := vert(Vector3(-0.25, 1.34, 0.18), Vector3.BACK, Vector2(0, 0))
		vert(Vector3(0.25, 1.34, 0.18), Vector3.BACK, Vector2(1, 0)); vert(Vector3(0.25, 1.66, 0.18), Vector3.BACK, Vector2(1, 1)); vert(Vector3(-0.25, 1.66, 0.18), Vector3.BACK, Vector2(0, 1))
		tri_i(i, i + 1, i + 2); tri_i(i, i + 2, i + 3)
		cor(Color(0.17, 0.075, 0.03))
		box(a + Vector3(0, 0.45, 0.30), Vector3(0.40, 0.56, 0.09))
		escuro()
		tubo(Vector3(0, 0.95, 0.30), Vector3(0, 1.36, 0.28), 0.016)
	matricula(1.25, 2.55, 1.44, 0.32, 4, 0, 0.0, 1)
	luzes(Vector3(4.76, 2.55, -0.85), Vector3(0, 1.48, 3.52), Vector3(0, 2.52, 3.35), 0.045)

# ---------------------------------------------------------------- ultraleve de asa-delta
func _ultraleve() -> void:
	tinta(0)
	casco([[-1.62, 0.62, 0.04, 0.05, 0.05, 2.0], [-1.35, 0.60, 0.22, 0.22, 0.17, 2.2], [-0.75, 0.56, 0.33, 0.30, 0.22, 2.4], [-0.35, 0.54, 0.35, 0.16, 0.22, 2.6], [0.25, 0.54, 0.33, 0.14, 0.21, 2.6], [0.78, 0.58, 0.14, 0.14, 0.14, 2.2]], 20 if hd else 10, 0.14, [[-0.86, 0.42, 0.55]])
	if not hd:
		reg(17)
		remendo([[-0.62, 0.7], [-0.62, PI - 0.7], [0.40, PI - 0.7], [0.40, 0.7]], 5, 4, 0.01)
	cor(Color(0.09, 0.09, 0.10))
	box(Vector3(0, 0.62, -0.18), Vector3(0.44, 0.12, 0.50))
	box(Vector3(0, 0.94, 0.12), Vector3(0.42, 0.62, 0.10))
	metal(1.1)
	tubo(Vector3(0, 0.55, 0.50), Vector3(0, 3.22, 0.02), 0.035)
	tubo(Vector3(0, 0.62, -1.15), Vector3(0, 3.10, -0.02), 0.020)
	for g: float in [-1.0, 1.0]: # barra de comando
		tubo(Vector3(0, 3.20, -0.08), Vector3(g * 0.72, 1.62, -0.62), 0.020)
		tubo(Vector3(g * 0.86, 0.26, 0.72), Vector3(0, 0.56, 0.40), 0.026)
		tubo(Vector3(g * 0.86, 0.26, 0.72), Vector3(0, 1.10, 0.52), 0.018)
	escuro()
	tubo(Vector3(-0.72, 1.62, -0.62), Vector3(0.72, 1.62, -0.62), 0.020)
	metal(1.0)
	tubo(Vector3(0, 3.30, -1.62), Vector3(0, 3.24, 1.10), 0.028) # quilha
	tubo(Vector3(0, 3.28, -0.1), Vector3(0, 4.02, -0.12), 0.018)
	for g: float in [-1.0, 1.0]:
		tubo(Vector3(0, 3.30, -1.60), Vector3(g * 4.95, 3.20, 1.10), 0.026)
		if hd:
			for q: Array in [[Vector3(0, 4.0, -0.12), Vector3(g * 4.7, 3.24, 1.0)], [Vector3(0, 4.0, -0.12), Vector3(g * 2.4, 3.27, -0.2)], [Vector3(g * 0.72, 1.62, -0.62), Vector3(g * 2.9, 3.22, 0.1)], [Vector3(g * 0.72, 1.62, -0.62), Vector3(0, 3.28, -1.5)]]: tubo(q[0], q[1], 0.005, 0.005, 4)
	tinta(6, 0.0, 0.2)
	asas(Vector3(0, 3.34, -1.62), Vector3(4.98, 3.22, 1.10), 2.75, 0.72, 0.045, 0.05, [], 0.72, true, false, 8 if hd else 2)
	# motor empurrador
	escuro()
	box(Vector3(0, 1.22, 0.82), Vector3(0.34, 0.36, 0.40))
	metal(0.7)
	tubo(Vector3(0.0, 1.40, 0.74), Vector3(0, 1.62, 0.74), 0.09)
	tubo(Vector3(0.24, 1.10, 0.72), Vector3(0.30, 0.98, 1.10), 0.045)
	helice(Vector3(0, 1.28, 1.16), 0.82, 3, 0.07, 0.13)
	for g: float in [-1.0, 1.0]:
		roda(Vector3(g * 0.90, 0.22, 0.72), 0.22, 0.13)
		if hd:
			tinta(0)
			polaina(Vector3(g * 0.90, 0.22, 0.72), 0.24, 0.10, 0.8)
	metal()
	for g: float in [-1.0, 1.0]: tubo(Vector3(0, 0.45, -1.02), Vector3(g * 0.09, 0.19, -1.12), 0.015)
	movel(P.BEQUILHA, Vector3(0, 0.4, -1.12), Vector3.UP, 0.0)
	roda(Vector3(0, 0.19, -1.12), 0.19, 0.10)
	fixa()
	if hd:
		escuro()
		box(Vector3(0, 0.92, -0.92), Vector3(0.36, 0.20, 0.10))
		reg(31)
		var i := vert(Vector3(-0.17, 0.83, -0.86), Vector3(0, 0.4, 1).normalized(), Vector2(0, 0))
		vert(Vector3(0.17, 0.83, -0.86), Vector3(0, 0.4, 1).normalized(), Vector2(1, 0)); vert(Vector3(0.17, 1.02, -0.90), Vector3(0, 0.4, 1).normalized(), Vector2(1, 1)); vert(Vector3(-0.17, 1.02, -0.90), Vector3(0, 0.4, 1).normalized(), Vector2(0, 1))
		tri_i(i, i + 1, i + 2); tri_i(i, i + 2, i + 3)
	luzes(Vector3(5.02, 3.22, 1.40), Vector3(0, 0.62, 0.86), Vector3(0, 4.04, -0.12), 0.04)

# ---------------------------------------------------------------- 14-Bis
func _bis() -> void:
	var pano := Color(0.80, 0.74, 0.58)
	var bambu := Color(0.52, 0.36, 0.17)
	# fuselagem de lona em caixa, afinando para o profundor na frente
	tinta(5, 1.0, 0.15)
	casco([[-5.9, 1.92, 0.10, 0.11, 0.11, 5.0], [-3.0, 1.78, 0.24, 0.26, 0.26, 6.0], [0.7, 1.62, 0.42, 0.46, 0.46, 7.0], [1.0, 1.62, 0.42, 0.46, 0.46, 7.0]], 20 if hd else 8, 0.9)
	# células das asas: planos superior e inferior com diedro e painéis verticais
	for g: float in [-1.0, 1.0]:
		for h: float in [0.0, 1.0]:
			tinta(5, 1.0, 0.15)
			asa(Vector3(g * 0.36, 1.14 + h * 1.42, -1.05), Vector3(g * 5.60, 2.02 + h * 1.42, -1.05), 2.45, 2.45, 0.022, 0.022, [], 0.72, false, false, 6 if hd else 1)
		for k in 4:
			var x := 0.36 + k * 1.747
			var y := 1.14 + (x - 0.36) * 0.168
			tinta(5, 1.0, 0.15)
			if k > 0: box(Vector3(g * x, y + 0.71, 0.18), Vector3(0.02, 1.40, 2.40))
			reg(36, bambu)
			for z: float in [-1.02, 0.18, 1.36]: tubo(Vector3(g * x, y, z), Vector3(g * x, y + 1.42, z), 0.022, 0.022, 6 if hd else 4)
		if hd:
			metal(0.7)
			for k in 3:
				var x0 := 0.36 + k * 1.747
				var y0 := 1.14 + (x0 - 0.36) * 0.168
				tubo(Vector3(g * x0, y0, -1.02), Vector3(g * (x0 + 1.747), y0 + 1.71, -1.02), 0.005, 0.005, 4)
				tubo(Vector3(g * x0, y0 + 1.42, -1.02), Vector3(g * (x0 + 1.747), y0 + 0.29, -1.02), 0.005, 0.005, 4)
	# profundor e leme em caixa, na dianteira
	movel(P.PROFUNDOR, Vector3(0, 1.92, -5.35), Vector3.RIGHT, 1.0)
	tinta(5, 1.0, 0.15)
	for h: float in [-0.70, 0.70]: box(Vector3(0, 1.92 + h, -5.35), Vector3(2.9, 0.025, 1.85))
	for x: float in [-1.45, 0.0, 1.45]: box(Vector3(x, 1.92, -5.35), Vector3(0.022, 1.40, 1.85))
	reg(36, bambu)
	for x: float in [-1.45, 1.45]: for z: float in [-6.25, -4.45]: tubo(Vector3(x, 1.20, z), Vector3(x, 2.64, z), 0.022, 0.022, 5)
	fixa()
	# cesto de vime, motor Antoinette e hélice de pás de alumínio
	reg(36, Color(0.44, 0.27, 0.11))
	for q: Array in [[Vector3(0, 1.42, -0.42), Vector3(0.86, 0.95, 0.05)], [Vector3(0, 1.42, 0.55), Vector3(0.86, 0.95, 0.05)], [Vector3(-0.42, 1.42, 0.06), Vector3(0.05, 0.95, 1.0)], [Vector3(0.42, 1.42, 0.06), Vector3(0.05, 0.95, 1.0)], [Vector3(0, 0.97, 0.06), Vector3(0.86, 0.05, 1.0)]]: box(q[0], q[1])
	cor(Color(0.42, 0.24, 0.07))
	for g: float in [-1.0, 1.0]: for k in 4: tubo(Vector3(g * 0.05, 1.78, 1.0 + k * 0.2), Vector3(g * 0.26, 2.12, 1.0 + k * 0.2), 0.06, 0.06, 7)
	metal(0.6)
	box(Vector3(0, 1.72, 1.28), Vector3(0.24, 0.24, 0.90))
	helice(Vector3(0, 1.72, 1.92), 1.18, 2, 0.0, 0.26, Vector3.BACK, Color(0.55, 0.56, 0.57), 0.8)
	for g: float in [-1.0, 1.0]:
		reg(36, bambu)
		tubo(Vector3(g * 0.36, 1.10, 0.20), Vector3(g * 0.62, 0.36, 0.30), 0.030, 0.030, 6)
		tubo(Vector3(g * 0.36, 1.10, -0.60), Vector3(g * 0.62, 0.36, 0.30), 0.022, 0.022, 6)
		roda(Vector3(g * 0.70, 0.34, 0.30), 0.34, 0.06)
	reg(36, bambu)
	tubo(Vector3(-0.68, 0.36, 0.30), Vector3(0.68, 0.36, 0.30), 0.02, 0.02, 6)
	for g: float in [-1.0, 1.0]: tubo(Vector3(g * 0.12, 1.60, -2.6), Vector3(0, 0.05, -2.4), 0.024, 0.024, 6)
	cor(pano)
	tubo(Vector3(0, 0.08, -2.60), Vector3(0, 0.035, -2.10), 0.035, 0.035, 6)
	pontas = [Vector3(-5.6, 2.8, 0.2), Vector3(5.6, 2.8, 0.2)]

# ---------------------------------------------------------------- bimotor turboélice
func _jatinho() -> void:
	tinta(1, 0.285)
	casco([[-5.70, 1.42, 0.05, 0.05, 0.05, 2.0], [-5.52, 1.43, 0.24, 0.18, 0.21, 2.0], [-4.9, 1.48, 0.52, 0.40, 0.46, 2.1], [-4.1, 1.54, 0.70, 0.58, 0.64, 2.2], [-3.25, 1.60, 0.80, 0.86, 0.76, 2.3], [-2.2, 1.62, 0.82, 0.92, 0.80, 2.3], [1.4, 1.62, 0.82, 0.92, 0.80, 2.3], [2.7, 1.72, 0.66, 0.76, 0.66, 2.2], [4.2, 1.95, 0.36, 0.43, 0.42, 2.1], [5.65, 2.16, 0.06, 0.13, 0.15, 2.0]])
	vidro(2.50, 1.98, 0.88, -2.85, -2.0)
	_para_brisa(-4.02, -3.36, 0.72, 0.98, -3.10)
	vidro(2.45, 1.70, 0.86, -1.4, 0.2)
	for k in 6: janela(-2.05 + k * 0.66, 2.02, 0.17, 0.20)
	tinta(7)
	asas(Vector3(0.55, 1.10, -1.55), Vector3(2.55, 1.20, -1.42), 2.35, 2.10, 0.16, 0.15, [[P.FLAPE, 0.10, 0.96, 1.0]], 0.74, false, true)
	asas(Vector3(2.55, 1.20, -1.42), Vector3(7.25, 1.66, -0.98), 2.10, 1.05, 0.15, 0.12, [[P.FLAPE, 0.04, 0.34, 1.0], [P.AILERON, 0.42, 0.97, 1.0]], 0.74, true, true)
	tinta(0)
	profundor(Vector3(0.03, 4.02, 4.45), Vector3(2.45, 4.04, 4.88), 1.22, 0.70)
	deriva(Vector3(0, 2.22, 3.05), Vector3(0, 4.02, 4.62), 2.35, 1.30, 0.66)
	for g: float in [-1.0, 1.0]:
		_nacele(Vector3(g * 2.55, 1.32, -3.10), 0.40, 3.4)
		helice(Vector3(g * 2.55, 1.36, -3.30), 1.12, 4, 0.20, 0.13)
		perna(Vector3(g * 2.55, 1.05, -0.30), Vector3(g * 2.55, 0.27, -0.12), 0.27, 0.16, Vector3.RIGHT, -1.75, false, 0.14)
	perna(Vector3(0, 1.10, -4.35), Vector3(0, 0.24, -4.45), 0.24, 0.16, Vector3.RIGHT, 1.65, true)
	cabine(2.02, -3.72, 0.66, [-0.34, 0.34])
	_porta(1.45, 1.38, 0.34, 0.62)
	matricula(2.55, 4.15, 1.98, 0.38, 1, 1, 0.285)
	luzes(Vector3(7.36, 1.67, -0.62), Vector3(0, 2.18, 5.72), Vector3(0, 4.14, 5.30), 0.06)

func _nacele(p: Vector3, r: float, l: float) -> void:
	tinta(0)
	rev(Transform3D(Basis.from_scale(Vector3(0.92, 1.08, 1.0)), p), PackedVector2Array([Vector2(-0.10, r * 0.45), Vector2(0.0, r * 0.62), Vector2(l * 0.10, r * 0.90), Vector2(l * 0.28, r), Vector2(l * 0.55, r * 0.92), Vector2(l * 0.82, r * 0.55), Vector2(l, r * 0.04)]))
	reg(17)
	HDDisc(p + Vector3(0, -r * 0.62, -0.02), r * 0.38, r * 0.20, Vector3.FORWARD)
	if hd:
		metal(0.5)
		for g: float in [-1.0, 1.0]: tubo(p + Vector3(g * r * 0.72, r * 0.18, l * 0.26), p + Vector3(g * r * 1.18, r * 0.10, l * 0.36), r * 0.17, r * 0.15)

## quatro vidros frontais e dois laterais da cabine de comando
func _para_brisa(z0: float, z1: float, a0: float, a1: float, zl: float) -> void:
	var m := PI * 0.5
	for g: float in [-1.0, 1.0]:
		var f := func(a: float) -> float: return m + g * (m - a)
		remendo([[z0, m - g * 0.02], [z0, f.call(a0 + 0.10)], [z1, f.call(a1)], [z1, m - g * 0.02]] if g > 0.0 else [[z0, m - g * 0.02], [z0, f.call(a0 + 0.10)], [z1, f.call(a1)], [z1, m - g * 0.02]], 6, 4)
		remendo([[z0 + 0.03, f.call(a0 + 0.05)], [lerpf(z0, zl, 0.55), f.call(a0 - 0.36)], [zl, f.call(a1 - 0.12)], [z1 + 0.02, f.call(a1 - 0.05)]], 5, 4)

## contorno de porta nos dois lados
func _porta(z: float, y: float, hw: float, hh: float) -> void:
	if not hd: return
	reg(17)
	for sg: float in [-1.0, 1.0]:
		var ant := Vector3.ZERO
		for k in 25:
			var a := TAU * k / 24.0
			var p := _na_pele(z + signf(cos(a)) * pow(absf(cos(a)), 0.35) * hw, y + signf(sin(a)) * pow(absf(sin(a)), 0.35) * hh, sg, 0.002)
			if k > 0: tubo(ant, p, 0.007, 0.007, 4)
			ant = p

# ---------------------------------------------------------------- jato executivo
func _jato() -> void:
	tinta(1, 0.30)
	casco([[-7.50, 1.44, 0.03, 0.03, 0.03, 2.0], [-7.30, 1.45, 0.22, 0.15, 0.19, 2.0], [-6.5, 1.49, 0.54, 0.38, 0.47, 2.1], [-5.5, 1.56, 0.78, 0.62, 0.70, 2.2], [-4.4, 1.66, 0.94, 0.96, 0.87, 2.2], [-3.2, 1.70, 1.0, 1.06, 0.94, 2.2], [2.2, 1.70, 1.0, 1.06, 0.94, 2.2], [4.2, 1.90, 0.74, 0.86, 0.75, 2.1], [6.0, 2.16, 0.38, 0.50, 0.46, 2.1], [7.45, 2.36, 0.07, 0.13, 0.13, 2.0]])
	vidro(2.70, 2.02, 1.02, -3.8, -2.6)
	_para_brisa(-5.22, -4.42, 0.70, 0.95, -4.05)
	for k in 7: janela(-2.95 + k * 0.80, 2.08, 0.20, 0.25)
	tinta(7)
	asas(Vector3(0.62, 1.00, -1.55), Vector3(7.10, 1.62, 1.35), 3.35, 1.12, 0.13, 0.10, [[P.FLAPE, 0.12, 0.56, 1.0], [P.AILERON, 0.60, 0.95, 1.0]], 0.75, false, true)
	tinta(0)
	asas(Vector3(7.10, 1.62, 1.35), Vector3(7.55, 2.62, 2.15), 1.12, 0.55, 0.10, 0.08, [], 0.7, true, true)
	profundor(Vector3(0.03, 4.62, 6.0), Vector3(2.65, 4.68, 7.0), 1.50, 0.78, 0.66)
	deriva(Vector3(0, 2.52, 4.0), Vector3(0, 4.64, 6.2), 3.10, 1.55, 0.72)
	for g: float in [-1.0, 1.0]:
		turbina(Vector3(g * 1.62, 2.26, 2.35), 0.52, 2.7)
		tinta(7)
		box(Vector3(g * 1.02, 2.26, 3.6), Vector3(0.7, 0.12, 1.5))
		perna(Vector3(g * 1.75, 1.00, 0.85), Vector3(g * 1.75, 0.30, 0.95), 0.30, 0.18, Vector3.BACK, g * -1.45, false, 0.15)
	perna(Vector3(0, 1.05, -5.35), Vector3(0, 0.24, -5.45), 0.24, 0.13, Vector3.RIGHT, 1.65, true, 0.11)
	cabine(2.16, -4.78, 0.78, [-0.40, 0.40])
	_porta(-3.55, 1.72, 0.38, 0.78)
	matricula(-2.9, 0.6, 2.50, 0.30, 17, 1, 0.30)
	matricula(5.35, 6.75, 2.22, 0.34, 8, 1, 0.30)
	luzes(Vector3(7.42, 1.80, 2.1), Vector3(0, 2.40, 7.52), Vector3(0, 4.82, 6.9), 0.07)

# ---------------------------------------------------------------- avião de passageiros
func _boeing() -> void:
	tinta(9, 2.55 / 6.0)
	casco([[-17.0, 3.12, 0.05, 0.05, 0.05, 2.0], [-16.75, 3.13, 0.55, 0.42, 0.46, 2.0], [-15.9, 3.18, 1.10, 0.92, 0.94, 2.0], [-14.7, 3.32, 1.55, 1.50, 1.32, 2.0], [-13.2, 3.52, 1.82, 1.86, 1.66, 2.0], [-11.4, 3.60, 1.88, 1.94, 1.86, 2.0], [7.4, 3.60, 1.88, 1.94, 1.86, 2.0], [11.0, 3.92, 1.55, 1.68, 1.30, 2.0], [14.5, 4.55, 0.85, 1.05, 0.70, 2.0], [16.9, 4.95, 0.16, 0.30, 0.22, 2.0]], 36 if hd else 16, 1.3)
	reg(1)
	_para_brisa(-15.42, -14.72, 0.66, 0.90, -14.05)
	reg(34, Color(1, 1, 1, 0.3))
	for g: float in [0.0, 1.0]:
		var a := ang(0.0, 3.92)
		var b := ang(0.0, 4.32)
		remendo([[-11.6, a], [9.0, a], [9.0, b], [-11.6, b]] if g == 0.0 else [[-11.6, PI - a], [9.0, PI - a], [9.0, PI - b], [-11.6, PI - b]], 24, 2, 0.012)
	for z: float in [-12.9, -4.6, 9.9]: _porta(z, 3.62, 0.42, 0.95)
	tinta(7)
	asas(Vector3(1.2, 2.30, -5.2), Vector3(5.8, 2.75, -2.05), 8.0, 4.35, 0.13, 0.12, [[P.FLAPE, 0.16, 0.97, 1.0]], 0.78, false, true)
	asas(Vector3(5.8, 2.75, -2.05), Vector3(16.6, 3.85, 5.0), 4.35, 1.55, 0.12, 0.10, [[P.FLAPE, 0.03, 0.55, 1.0], [P.AILERON, 0.62, 0.96, 1.0]], 0.76, false, true)
	tinta(0)
	asas(Vector3(16.6, 3.85, 5.0), Vector3(17.3, 6.10, 6.9), 1.55, 0.65, 0.10, 0.08, [], 0.7, true, true)
	tinta(7)
	profundor(Vector3(0.4, 4.85, 12.2), Vector3(6.4, 5.35, 15.7), 3.5, 1.35, 0.68)
	tinta(0)
	deriva(Vector3(0, 5.20, 9.9), Vector3(0, 11.4, 15.2), 6.3, 2.2, 0.68)
	for g: float in [-1.0, 1.0]:
		turbina(Vector3(g * 5.5, 1.42, -6.6), 1.02, 4.3)
		tinta(7)
		asa(Vector3(g * 5.5, 2.42, -5.2), Vector3(g * 5.5, 2.72, -3.2), 3.0, 2.0, 0.10, 0.10, [], 0.7, false)
		perna(Vector3(g * 2.85, 2.05, 1.0), Vector3(g * 2.85, 0.56, 1.25), 0.56, 0.36, Vector3.BACK, g * 1.50, false, 0.34, 0.62)
	perna(Vector3(0, 1.90, -13.0), Vector3(0, 0.42, -13.15), 0.42, 0.26, Vector3.RIGHT, 1.65, true, 0.24)
	cabine(4.22, -14.92, 1.15, [-0.62, 0.62])
	matricula(-10.8, -4.0, 4.86, 0.86, 12, 9, 2.55 / 6.0, 2)
	matricula(11.2, 13.6, 4.62, 0.60, 10, 9, 2.55 / 6.0, 1)
	luzes(Vector3(16.75, 3.90, 6.4), Vector3(0, 5.0, 17.05), Vector3(0, 5.62, -2.0), 0.11)

# ---------------------------------------------------------------- cargueiro de quatro motores
func _cargueiro() -> void:
	tinta(1, 0.42)
	casco([[-10.5, 1.95, 0.22, 0.22, 0.22, 2.0], [-10.25, 1.96, 0.66, 0.50, 0.56, 2.0], [-9.5, 2.02, 1.12, 0.90, 0.92, 2.2], [-8.5, 2.18, 1.48, 1.40, 1.22, 2.4], [-7.2, 2.34, 1.68, 1.70, 1.50, 2.6], [-5.8, 2.36, 1.70, 1.74, 1.54, 2.6], [3.3, 2.36, 1.70, 1.74, 1.54, 2.6], [5.6, 2.78, 1.62, 1.44, 1.30, 2.5], [8.0, 3.42, 1.0, 0.95, 0.78, 2.3], [10.4, 4.0, 0.16, 0.26, 0.22, 2.0]], 32 if hd else 14, 0.8)
	reg(1)
	_para_brisa(-9.42, -8.55, 0.42, 0.88, -7.85)
	dobro([[-9.35, -0.25], [-8.75, -0.32], [-8.45, 0.12], [-9.05, 0.16]], 4, 3)
	for z: float in [-5.6, -1.2, 3.0]: janela(z, 2.90, 0.20, 0.22)
	tinta(7)
	asas(Vector3(0.3, 4.12, -2.60), Vector3(13.2, 4.42, -1.70), 3.55, 1.80, 0.16, 0.12, [[P.FLAPE, 0.10, 0.62, 1.0], [P.AILERON, 0.66, 0.97, 1.0]], 0.74, true, true)
	box(Vector3(0, 4.12, -1.0), Vector3(2.4, 0.52, 3.3))
	tinta(0)
	deriva(Vector3(0, 3.95, 5.9), Vector3(0, 7.60, 8.7), 4.6, 2.05, 0.68)
	profundor(Vector3(0.3, 4.12, 7.2), Vector3(5.1, 4.24, 8.35), 2.75, 1.30)
	for g: float in [-1.0, 1.0]:
		for x: float in [4.2, 8.1]:
			_nacele(Vector3(g * x, 3.98 + x * 0.02, -4.65), 0.46, 4.2)
			helice(Vector3(g * x, 4.04 + x * 0.02, -4.90), 1.55, 4, 0.24, 0.14)
		tinta(1, 0.42)
		var f := forma
		fx_ = g * 1.78
		casco([[-2.4, 1.05, 0.05, 0.08, 0.08, 2.0], [-1.7, 0.98, 0.40, 0.46, 0.42, 2.4], [0.6, 0.98, 0.46, 0.52, 0.48, 2.6], [2.4, 0.98, 0.38, 0.44, 0.40, 2.4], [3.4, 1.10, 0.05, 0.08, 0.08, 2.0]], 14 if hd else 8)
		forma = f
		fx_ = 0.0
		perna(Vector3(g * 1.95, 1.0, 0.35), Vector3(g * 1.95, 0.46, 0.35), 0.46, 0.34, Vector3.BACK, g * 1.6, false, 0.0, 0.62)
	perna(Vector3(0, 1.10, -8.2), Vector3(0, 0.40, -8.3), 0.40, 0.24, Vector3.RIGHT, 1.65, true, 0.20)
	cabine(3.06, -8.78, 1.20, [-0.72, 0.72])
	matricula(-6.7, -2.7, 1.72, 0.85, 21, 1, 0.42)
	matricula(4.2, 6.6, 3.10, 0.55, 9, 1, 0.42)
	luzes(Vector3(13.4, 4.45, -1.0), Vector3(0, 4.05, 10.5), Vector3(0, 7.72, 9.7), 0.09)

# ---------------------------------------------------------------- caça de asa delta com canards
func _caca() -> void:
	tinta(4)
	casco([[-7.0, 1.74, 0.02, 0.02, 0.02, 2.0], [-6.4, 1.74, 0.18, 0.16, 0.18, 2.0], [-5.3, 1.72, 0.40, 0.35, 0.38, 2.1], [-4.4, 1.70, 0.52, 0.42, 0.52, 2.3], [-3.2, 1.68, 0.58, 0.44, 0.66, 2.5], [-2.0, 1.68, 0.66, 0.60, 0.70, 2.6], [-1.0, 1.70, 0.92, 0.70, 0.72, 2.9], [1.2, 1.72, 0.98, 0.74, 0.72, 2.9], [4.0, 1.74, 0.84, 0.68, 0.66, 2.4], [6.2, 1.76, 0.55, 0.54, 0.54, 2.05], [6.55, 1.76, 0.50, 0.50, 0.50, 2.0]], 32 if hd else 14, 0.45, [[-4.28, -2.10, 0.70]])
	metal(0.9)
	tubo(Vector3(0, 1.74, -7.0), Vector3(0, 1.74, -7.7), 0.018, 0.008)
	for g: float in [-1.0, 1.0]: # tomadas de ar laterais
		tinta(4)
		var f := forma
		fx_ = g * 0.80
		casco([[-2.55, 1.66, 0.24, 0.36, 0.40, 4.0], [-2.3, 1.66, 0.26, 0.39, 0.43, 4.0], [-1.0, 1.68, 0.28, 0.42, 0.48, 3.6], [0.4, 1.70, 0.22, 0.30, 0.36, 3.0]], 18 if hd else 10)
		reg(17)
		HDDisc(Vector3(g * 0.80, 1.65, -2.556), 0.20, 0.34, Vector3.FORWARD)
		forma = f
		fx_ = 0.0
	if not hd:
		escuro()
		remendo([[-4.25, 0.72], [-4.25, PI - 0.72], [-2.1, PI - 0.72], [-2.1, 0.72]], 6, 6, 0.012)
	bolha([[-4.85, 2.02, 0.10, 0.03], [-4.3, 2.06, 0.32, 0.32], [-3.5, 2.10, 0.41, 0.58], [-2.7, 2.14, 0.40, 0.56], [-1.5, 2.26, 0.14, 0.12]])
	cabine(2.18, -3.86, 0.36, [0.0], false)
	cor(Color(0.12, 0.12, 0.12))
	if hd: box(Vector3(0, 2.36, -2.72), Vector3(0.40, 0.62, 0.16))
	tinta(4)
	asas(Vector3(0.75, 1.66, -1.75), Vector3(4.35, 1.56, 3.55), 5.95, 1.0, 0.05, 0.045, [[P.AILERON, 0.12, 0.96, 1.0]], 0.84, false, false, 6 if hd else 2)
	for g: float in [-1.0, 1.0]:
		movel(P.PROFUNDOR, Vector3(g * 0.8, 1.98, -2.25), Vector3.RIGHT, 1.0)
		asa(Vector3(g * 0.62, 1.96, -3.20), Vector3(g * 2.35, 2.10, -1.75), 1.70, 0.42, 0.05, 0.05, [], 0.7, true)
		fixa()
	deriva(Vector3(0, 2.25, 1.9), Vector3(0, 4.55, 5.1), 3.75, 1.25, 0.76)
	reg(33, Color(1, 0, 0)) # bocal com pétalas
	rev(_em(Vector3(0, 1.76, 6.5)), PackedVector2Array([Vector2(0, 0.51), Vector2(0.25, 0.50), Vector2(0.62, 0.42), Vector2(0.625, 0.39), Vector2(0.25, 0.44), Vector2(-0.5, 0.40)]), 28 if hd else 12)
	HDDisc(Vector3(0, 1.76, 6.02), 0.42, 0.42, Vector3.BACK)
	jatos.append([Vector3(0, 1.76, 7.1), 0.40])
	for g: float in [-1.0, 1.0]:
		_missil(Vector3(g * 4.42, 1.56, 3.3), 0.085, 2.9)
		_missil(Vector3(g * 2.45, 1.22, 2.1), 0.11, 3.3)
		tinta(4)
		box(Vector3(g * 2.45, 1.44, 2.2), Vector3(0.09, 0.34, 1.5))
		perna(Vector3(g * 1.05, 1.18, 1.7), Vector3(g * 1.42, 0.31, 1.85), 0.31, 0.20, Vector3.RIGHT, -1.70)
	perna(Vector3(0, 1.10, -3.5), Vector3(0, 0.24, -3.62), 0.24, 0.13, Vector3.RIGHT, 1.70, true, 0.10)
	matricula(2.0, 4.2, 1.98, 0.36, 14, 4)
	luzes(Vector3(4.52, 1.56, 4.6), Vector3(0, 4.52, 6.35), Vector3(0, 2.44, 1.0), 0.05)

func _missil(p: Vector3, r: float, l: float) -> void:
	cor(Color(0.82, 0.83, 0.82))
	rev(_em(p), PackedVector2Array([Vector2(-l * 0.5, 0.004), Vector2(-l * 0.46, r * 0.55), Vector2(-l * 0.38, r), Vector2(l * 0.48, r), Vector2(l * 0.5, r * 0.7)]), 12 if hd else 6)
	cor(Color(0.55, 0.42, 0.05))
	rev(_em(p), PackedVector2Array([Vector2(-l * 0.26, r * 1.02), Vector2(-l * 0.22, r * 1.02)]), 12 if hd else 6)
	cor(Color(0.35, 0.36, 0.36))
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		var d := Vector3(cos(a), sin(a), 0)
		for z: float in [-0.22, 0.40]:
			var o := p + d * r + Vector3(0, 0, l * z)
			for g: float in [-1.0, 1.0]: quad(o, o + d * r * 1.7 + Vector3(0, 0, l * 0.05), o + d * r * 1.7 + Vector3(0, 0, l * 0.09), o + Vector3(0, 0, l * 0.09), d.cross(Vector3.BACK) * g)

# ---------------------------------------------------------------- asa voadora furtiva
func _asa() -> void:
	tinta(8, 0.0, 0.15)
	asas(Vector3(0, 1.62, -5.4), Vector3(3.9, 1.58, -1.75), 9.4, 4.6, 0.135, 0.13, [], 0.8, false, false, 5 if hd else 2)
	asas(Vector3(3.9, 1.58, -1.75), Vector3(12.6, 1.62, 6.15), 4.6, 1.15, 0.12, 0.09, [[P.AILERON, 0.30, 0.95, 1.0], [P.FLAPE, 0.02, 0.28, 1.0]], 0.78, true)
	casco([[-5.0, 1.64, 0.06, 0.05, 0.05, 2.0], [-4.0, 1.70, 0.80, 0.42, 0.40, 2.2], [-2.6, 1.76, 1.35, 1.02, 0.62, 2.2], [-0.8, 1.74, 1.45, 1.04, 0.66, 2.2], [1.6, 1.66, 1.10, 0.66, 0.55, 2.2], [3.6, 1.60, 0.10, 0.08, 0.08, 2.0]], 26 if hd else 12)
	reg(1)
	_para_brisa(-3.62, -2.78, 0.62, 0.92, -2.25)
	for g: float in [-1.0, 1.0]:
		tinta(8, 0.0, 0.15)
		var f := forma
		fx_ = g * 2.35
		casco([[-1.9, 2.02, 0.62, 0.16, 0.20, 3.0], [-1.5, 2.05, 0.72, 0.26, 0.25, 3.0], [0.6, 1.98, 0.70, 0.24, 0.25, 2.8], [2.6, 1.80, 0.40, 0.06, 0.10, 2.2]], 16 if hd else 8)
		forma = f
		fx_ = 0.0
		reg(17)
		HDDisc(Vector3(g * 2.35, 2.04, -1.905), 0.55, 0.13, Vector3.FORWARD)
		reg(33, Color(0.25, 0, 0))
		box(Vector3(g * 2.35, 1.80, 3.0), Vector3(1.1, 0.03, 1.4))
		jatos.append([Vector3(g * 2.35, 1.82, 3.7), 0.30])
		perna(Vector3(g * 2.3, 1.20, 0.9), Vector3(g * 2.3, 0.36, 1.0), 0.36, 0.24, Vector3.RIGHT, -1.7, false, 0.20)
	perna(Vector3(0, 1.20, -3.2), Vector3(0, 0.30, -3.3), 0.30, 0.18, Vector3.RIGHT, 1.7, true, 0.15)
	cabine(2.52, -3.26, 0.85, [-0.42, 0.42])
	luzes(Vector3(12.7, 1.62, 6.6), Vector3(0, 1.62, 4.0), Vector3(0, 2.72, -0.8), 0.05)

# ---------------------------------------------------------------- helicópteros
func _helico() -> void: _rotativo(0, 1.0)
func _helivip() -> void: _rotativo(1, 1.0)
func _helico_pm() -> void: _rotativo(2, 1.0)

func _rotativo(t: int, _k: float) -> void:
	var l: float = s.l
	var w: float = s.w * 0.5
	var h: float = s.roof
	var cy := h * 0.40 + 0.08
	var zc := -l * 0.14                 # centro da cabine
	var desenho: int = [2, 1, 1][t]
	var par: float = [0.20, cy / 6.0 + 0.02, cy / 6.0 - 0.06][t]
	tinta(desenho, par, 1.0, t == 2)
	var up := h * 0.40
	var dn := h * 0.27
	if t == 1: # nariz afilado e cauda carenada
		casco([[-l * 0.42, cy - 0.22, 0.05, 0.05, 0.05, 2.0], [-l * 0.40, cy - 0.20, 0.34, 0.22, 0.24, 2.0], [-l * 0.34, cy - 0.14, 0.72, 0.48, 0.52, 2.2], [-l * 0.25, cy, w * 0.96, up * 0.92, dn, 2.5], [-l * 0.10, cy, w, up, dn, 2.7], [l * 0.08, cy + 0.02, w * 0.96, up * 0.98, dn, 2.6], [l * 0.18, cy + 0.20, w * 0.60, up * 0.66, dn * 0.80, 2.3], [l * 0.30, cy + 0.34, 0.27, 0.28, 0.30, 2.1], [l * 0.56, cy + 0.52, 0.12, 0.14, 0.15, 2.0]], 28 if hd else 12)
	else: # bolha
		casco([[-l * 0.40, cy - 0.12, 0.06, 0.06, 0.06, 2.0], [-l * 0.385, cy - 0.11, 0.36, 0.30, 0.28, 2.0], [-l * 0.33, cy - 0.05, w * 0.78, up * 0.62, dn * 0.80, 2.2], [-l * 0.24, cy, w * 0.98, up * 0.94, dn, 2.4], [-l * 0.10, cy, w, up, dn, 2.6], [l * 0.04, cy + 0.02, w * 0.92, up * 0.96, dn, 2.5], [l * 0.13, cy + 0.22, w * 0.46, up * 0.56, dn * 0.72, 2.2], [l * 0.22, cy + 0.36, 0.20, 0.21, 0.24, 2.0], [l * 0.57, cy + 0.50, 0.09, 0.10, 0.11, 2.0]], 28 if hd else 12)
	var a: Vector3 = ASSENTO[s.id]
	var tet := cy + up - 0.05
	vidro(tet, cy + 0.02, w * 1.06, a.z + 0.15, a.z + 1.15)
	if t == 1: _para_brisa(-l * 0.345, -l * 0.235, 0.55, 0.88, -l * 0.205)
	else: # a frente inteira de vidro, com coluna central
		for g: float in [-1.0, 1.0]:
			var f := func(q: float) -> float: return PI * 0.5 + g * (PI * 0.5 - q)
			remendo([[-l * 0.384, PI * 0.5 - g * 0.03], [-l * 0.372, f.call(0.05)], [-l * 0.262, f.call(0.42)], [-l * 0.215, PI * 0.5 - g * 0.02]], 9, 8)
			remendo([[-l * 0.372, f.call(-0.05)], [-l * 0.335, f.call(-0.95)], [-l * 0.275, f.call(-0.62)], [-l * 0.268, f.call(0.34)]], 6, 6)
	for q: Array in [[-l * 0.252, -l * 0.135], [-l * 0.120, -l * 0.010]]: dobro([[q[0], -0.10], [q[1], -0.12], [q[1], 0.86], [q[0] + 0.12, 0.80]], 5, 4)
	if hd:
		for q: Array in [[-l * 0.195, 0.52], [-l * 0.065, 0.50]]: _porta(q[0], cy + 0.02, q[1], h * 0.22)
	# carenagem do motor e mastro
	var yt := cy + up
	if t == 0: matricula(l * 0.075, l * 0.17, cy + 0.42, 0.24, 15, 2, 0.20)
	elif t == 1: matricula(l * 0.10, l * 0.24, cy + 0.50, 0.28, 16, 1, par)
	tinta(desenho, par, 1.0, t == 2)
	var f0 := forma
	casco([[-l * 0.13, yt - 0.10, 0.10, 0.08, 0.08, 2.0], [-l * 0.09, yt - 0.02, w * 0.42, 0.24, 0.16, 2.6], [l * 0.04, yt - 0.02, w * 0.50, 0.30, 0.20, 2.8], [l * 0.14, yt - 0.22, w * 0.34, 0.24, 0.20, 2.4], [l * 0.22, yt - 0.46, 0.06, 0.06, 0.06, 2.0]], 18 if hd else 9)
	forma = f0
	reg(17)
	for g: float in [-1.0, 1.0]: HDDisc(Vector3(g * w * 0.24, yt + 0.04, -l * 0.101), w * 0.15, 0.10, Vector3.FORWARD)
	metal(0.5)
	for g: float in [-1.0, 1.0]: tubo(Vector3(g * w * 0.26, yt - 0.02, l * 0.10), Vector3(g * w * 0.42, yt + 0.08, l * 0.165), 0.085)
	var zr := -l * 0.02
	var hr := h + 0.14
	metal(0.7)
	tubo(Vector3(0, yt, zr), Vector3(0, hr + 0.06, zr), 0.075, 0.055)
	escuro()
	tubo(Vector3(0, yt + 0.10, zr), Vector3(0, yt + 0.20, zr), 0.22, 0.20)
	var np: int = [3, 4, 4][t]
	var rr := l * 0.52
	helice(Vector3(0, hr, zr), rr, np, 0.0, 0.045, Vector3.UP, Color(0.035, 0.035, 0.04), 0.16)
	movel(P.HELICE, Vector3(0, hr, zr), Vector3.UP, 1.0)
	metal(0.55)
	tubo(Vector3(0, hr - 0.09, zr), Vector3(0, hr + 0.09, zr), 0.17, 0.12)
	for q in np:
		var d := Vector3(cos(TAU * q / np), 0, sin(TAU * q / np))
		tubo(Vector3(0, hr, zr) + d * 0.1, Vector3(0, hr, zr) + d * rr * 0.13, 0.055, 0.045)
	fixa()
	# cauda
	var yc := cy + 0.50
	tinta(0)
	var zt := l * 0.555
	if t == 1:
		asa(Vector3(0, yc + 0.05, zt - 0.75), Vector3(0, yc + 1.25, zt - 0.05), 1.05, 0.55, 0.10, 0.09, [], 0.7, true)
		asa(Vector3(0, yc - 0.05, zt - 0.70), Vector3(0, yc - 0.62, zt - 0.25), 0.80, 0.42, 0.10, 0.09, [], 0.7, true)
	else:
		asa(Vector3(0, yc + 0.02, zt - 0.62), Vector3(0, yc + 0.98, zt - 0.02), 0.82, 0.46, 0.09, 0.09, [], 0.7, true)
		asa(Vector3(0, yc - 0.02, zt - 0.58), Vector3(0, yc - 0.60, zt - 0.20), 0.66, 0.36, 0.09, 0.09, [], 0.7, true)
	asas(Vector3(0.06, cy + 0.46, l * 0.40), Vector3(1.05, cy + 0.46, l * 0.42), 0.46, 0.38, 0.10, 0.10, [], 0.7, true)
	for g: float in [-1.0, 1.0]: asa(Vector3(g * 1.05, cy + 0.20, l * 0.415), Vector3(g * 1.05, cy + 0.78, l * 0.435), 0.48, 0.34, 0.09, 0.09, [], 0.7, false)
	var pr := Vector3(0.20, yc + 0.02, zt - 0.02)
	helices.append([pr, h * 0.27, Vector3.RIGHT])
	movel(P.CAUDA, pr, Vector3.RIGHT, 1.9)
	escuro()
	for q in 3 if t == 1 else 2:
		var ag := TAU * q / (3.0 if t == 1 else 2.0)
		var d := Vector3(0, cos(ag), sin(ag))
		var sd := Vector3(0, -sin(ag), cos(ag)) * 0.055
		for g: float in [-1.0, 1.0]: quad(pr + d * 0.08 - sd * 0.7, pr + d * h * 0.27 - sd, pr + d * h * 0.27 + sd, pr + d * 0.08 + sd * 0.7, Vector3(g, 0, 0))
	metal(0.6)
	tubo(pr - Vector3(0.10, 0, 0), pr + Vector3(0.05, 0, 0), 0.05, 0.04)
	fixa()
	# trem: esquis ou rodas recolhíveis
	if t == 1:
		for g: float in [-1.0, 1.0]: perna(Vector3(g * w * 0.72, cy - dn * 0.7, l * 0.045), Vector3(g * w * 1.02, 0.23, l * 0.05), 0.23, 0.15, Vector3.BACK, g * 1.55)
		perna(Vector3(0, cy - 0.42, -l * 0.33), Vector3(0, 0.20, -l * 0.335), 0.20, 0.12, Vector3.RIGHT, 1.65, true, 0.09)
	else:
		for g: float in [-1.0, 1.0]:
			escuro()
			var x := g * w * 1.18
			HDParts.bend(self, [Vector3(x, 0.30, -l * 0.335), Vector3(x, 0.10, -l * 0.30), Vector3(x, 0.05, -l * 0.26), Vector3(x, 0.05, l * 0.12)], 0.045, 9 if hd else 5)
			for z: float in [-l * 0.20, l * 0.035]: HDParts.bend(self, [Vector3(x, 0.06, z), Vector3(x * 0.92, cy - dn * 0.85, z), Vector3(x * 0.4, cy - dn * 0.92, z)], 0.038, 8 if hd else 4)
			metal(0.6)
			box(Vector3(x * 0.98, 0.36, -l * 0.10), Vector3(0.16, 0.03, l * 0.17))
	cabine(cy + 0.10, a.z - 0.72, w * 0.62, [a.x, -a.x], false)
	if hd:
		escuro()
		for px: float in [a.x, -a.x]: HDParts.bend(self, [Vector3(px, a.y - 0.05, a.z - 0.42), Vector3(px, a.y + 0.20, a.z - 0.36), Vector3(px, a.y + 0.36, a.z - 0.40)], 0.017, 6)
	if t == 2:
		matricula(l * 0.23, l * 0.42, 0.0, 0.24, 13, 1, par, 1, true)
		cor(Color(0.03, 0.03, 0.035)) # farol de busca e casulos
		ball(Vector3(w * 0.62, 0.40, -l * 0.30), Vector3(0.18, 0.18, 0.20), 12 if hd else 6, 8 if hd else 4)
		reg(4)
		HDDisc(Vector3(w * 0.62, 0.38, -l * 0.30 - 0.205), 0.14, 0.14, Vector3.FORWARD)
		for g: float in [-1.0, 1.0]:
			escuro()
			tubo(Vector3(g * w * 0.8, cy - 0.30, -l * 0.05), Vector3(g * w * 1.6, cy - 0.34, -l * 0.05), 0.05)
			tubo(Vector3(g * w * 1.6, cy - 0.45, -l * 0.05 - 0.8), Vector3(g * w * 1.6, cy - 0.45, -l * 0.05 + 0.7), 0.17, 0.17, 14 if hd else 7)
			reg(17)
			for q in 7: HDDisc(Vector3(g * w * 1.6 + (cos(TAU * q / 6.0) * 0.10 if q < 6 else 0.0), cy - 0.45 + (sin(TAU * q / 6.0) * 0.10 if q < 6 else 0.0), -l * 0.05 - 0.806), 0.035, 0.035, Vector3.FORWARD)
		reg(9); ball(Vector3(-0.16, cy - dn - 0.02, -l * 0.02), Vector3.ONE * 0.09, 8, 5)
		reg(10); ball(Vector3(0.16, cy - dn - 0.02, -l * 0.02), Vector3.ONE * 0.09, 8, 5)
	reg(4)
	HDDisc(pt(-l * 0.36, -PI * 0.5) + Vector3(0, 0.02, -0.02), 0.11, 0.08, Vector3(0, -0.55, -1).normalized())
	luzes(Vector3(1.10, cy + 0.50, l * 0.425), Vector3(0, yc, zt + 0.12), Vector3(0, yt + 0.32, l * 0.02), 0.045)
