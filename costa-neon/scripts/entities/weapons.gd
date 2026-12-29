class_name Weapons
extends Node
## Arsenal do jogador, todo por tabela: 42 armas em 8 categorias (corpo a corpo, balas, projéteis, chamas e energia).

const SLOTS: Array[String] = ["Corpo a corpo", "Pistolas", "Submetralhadoras", "Escopetas", "Fuzis", "Energia", "Precisão", "Pesadas"]

## id|nome|slot|modo|som|tom|dano|intervalo|pente|auto|duas mãos|dispersão|alcance|coice|balas|recarga|reserva máx|preço|extras
## Os 6 primeiros têm posição fixa: o progresso e o segredo do raio dependem deles.
const T := """
punhos|Punhos|0|melee|punch|1|20|0.42|0|0|0|0|1.9|0|1|0|0|0|
m9|Pistola M9|1|bala|pistol|1|30|0.20|14|0|0|0.9|130|1.3|1|1.1|168|0|
vespa|SMG Vespa|2|bala|smg|1|17|0.078|32|1|0|2.1|90|0.75|1|1.5|320|0|
calibre12|Escopeta 12|3|bala|shotgun|1|15|0.82|6|0|1|4.6|45|4.2|8|2.0|48|0|
fuzil|Fuzil Tormenta|4|bala|pistol|1|34|0.115|30|1|1|1.1|170|1.15|1|1.9|270|9500|
raio|Raio Estelar|5|laser|ray|1|90|0.55|8|1|1|0.2|220|1.8|1|1.6|9999|0|boom cor=33ff80
faca|Faca Tática|0|melee|punch|1.5|48|0.34|0|0|0|0|2.0|0|1|0|0|350|corte
soco|Soco-inglês Dourado|0|melee|punch|0.8|42|0.40|0|0|0|0|1.9|0|1|0|0|500|
taco|Taco de Beisebol|0|melee|punch|0.65|55|0.58|0|0|0|0|2.5|0|1|0|0|650|empurra
facao|Facão da Roça|0|melee|punch|1.3|70|0.50|0|0|0|0|2.4|0|1|0|0|1200|corte
machado|Machado de Bombeiro|0|melee|punch|0.55|105|0.80|0|0|0|0|2.5|0|1|0|0|2400|corte empurra
katana|Katana Kage|0|melee|punch|1.7|120|0.44|0|0|0|0|2.8|0|1|0|0|14000|corte
sabre|Sabre de Luz|0|melee|sabre|1|260|0.36|0|0|0|0|3.1|0|1|0|0|85000|corte luz
glock|Glock 18 Automática|1|bala|smg|1.25|19|0.062|20|1|0|2.6|90|0.9|1|1.2|300|2200|
revolver|Revólver .357|1|bala|pistol|0.72|78|0.46|6|0|0|0.6|150|3.4|1|1.9|72|3400|
deserto|Águia .50|1|bala|pistol|0.62|92|0.34|7|0|0|0.8|150|3.8|1|1.4|84|7800|
uzi|Uzi|2|bala|smg|1.12|16|0.062|32|1|0|2.8|80|0.8|1|1.4|384|3800|
mp5|MP5|2|bala|smg|1.05|21|0.074|30|1|1|1.4|115|0.62|1|1.5|330|7200|
mp40|MP40|2|bala|smg|0.80|26|0.115|32|1|1|1.6|110|0.75|1|1.7|320|8800|
p90|P90|2|bala|smg|1.22|20|0.066|50|1|1|1.5|125|0.5|1|1.9|450|14500|
vector|Vector .45|2|bala|smg|1.32|24|0.050|33|1|1|1.3|105|0.36|1|1.35|396|19500|
cano|Cano Serrado|3|bala|shotgun|0.88|19|0.34|2|0|0|8.0|26|6.0|10|1.5|48|3200|
spas|SPAS-12|3|bala|shotgun|1.12|15|0.40|8|1|1|4.4|50|3.4|8|2.2|80|12500|
aa12|AA-12 Demolidora|3|bala|shotgun|1.2|13|0.20|20|1|1|5.0|45|2.4|8|2.6|160|39000|
ak47|AK-47|4|bala|pistol|0.80|40|0.105|30|1|1|1.6|180|1.6|1|2.0|300|12500|
m4|M4A1|4|bala|pistol|1.12|33|0.080|30|1|1|1.0|190|0.95|1|1.8|330|15500|
aug|AUG A3|4|bala|pistol|1.18|35|0.090|30|1|1|0.7|210|0.85|1|1.9|300|18500|zoom=34
parafal|Parafal 7,62|4|bala|pistol|0.66|62|0.125|20|1|1|0.9|260|2.1|1|2.0|240|24000|
g36|G36 Compacto|4|bala|pistol|1.05|34|0.082|30|1|1|1.0|190|0.8|1|1.8|330|17200|
pistlaser|Pistola Laser|5|laser|laser|1.25|46|0.16|24|0|0|0.15|240|0.4|1|1.1|9999|16000|cor=ff2a3c
rifflaser|Rifle Laser|5|laser|laser|1|38|0.085|45|1|1|0.25|300|0.35|1|1.4|9999|38000|cor=28c8ff
gatlaser|Laser Rotativo|5|laser|laser|1.5|30|0.040|160|1|1|1.0|260|0.25|1|2.8|9999|98000|cor=c44bff
plasma|Canhão de Plasma|5|foguete|ray|0.7|120|0.42|12|1|1|0.4|260|1.8|1|1.8|9999|72000|cor=33e0ff vel=75 raio=5
trovao|Railgun Trovão|5|laser|boom|2.0|520|1.10|4|0|1|0.0|700|5.0|1|2.2|9999|130000|cor=7fb0ff zoom=22 fura
dragunov|Dragunov SVD|6|bala|pistol|0.60|125|0.34|10|0|1|0.12|600|3.0|1|2.0|80|28000|zoom=15
awp|Sniper Dragão|6|bala|shotgun|1.35|260|1.15|5|0|1|0.04|800|5.0|1|2.4|50|42000|zoom=11
barrett|Barrett .50|6|bala|boom|1.9|420|0.75|10|0|1|0.08|900|6.5|1|2.8|50|88000|zoom=10 fura
minigun|Minigun M134|7|bala|smg|0.92|27|0.034|240|1|1|1.8|170|0.35|1|3.6|1440|120000|
mg42|Metralhadora MG|7|bala|smg|0.68|36|0.055|100|1|1|1.7|200|0.85|1|3.2|600|54000|
rpg|Lança-Foguetes RPG|7|foguete|boom|1.7|160|1.20|1|0|1|0.3|400|5.5|1|1.9|24|46000|vel=62 raio=8
m79|Lança-Granadas|7|foguete|shotgun|0.6|130|0.70|6|0|1|0.4|300|3.4|1|2.6|48|36000|vel=34 raio=7 cai
chamas|Lança-Chamas|7|fogo|skid|0.6|9|0.045|180|1|1|3.0|11|0.1|1|2.6|900|29000|
granada|Granada de Mão|7|foguete|step|0.8|150|0.90|1|0|0|0.0|200|0.6|1|0.7|30|900|vel=17 raio=7.5 cai pavio
"""

static var DB: Array[Dictionary] = _parse()
static var IX := {}

static func _parse() -> Array[Dictionary]:
	var o: Array[Dictionary] = []
	for line in T.strip_edges().split("\n"):
		var q := line.split("|")
		var d := {id = q[0], nome = q[1], slot = int(q[2]), modo = q[3], snd = q[4], tom = float(q[5]), dmg = float(q[6]), rate = float(q[7]), mag = int(q[8]), auto = q[9] == "1", two = q[10] == "1", spread = float(q[11]),
			range = float(q[12]), kick = float(q[13]), pellets = int(q[14]), reload = float(q[15]), max = int(q[16]), preco = int(q[17]), fl = {}}
		for f in q[18].split(" ", false): d.fl[f.get_slice("=", 0)] = f.get_slice("=", 1) if "=" in f else true
		if d.fl.has("cor"): d.cor = Color(d.fl.cor)
		if d.fl.has("zoom"): d.zoom = float(d.fl.zoom)
		o.append(d)
	return o

const SABRE_CORES: Array[Color] = [Color("2a78ff"), Color("ff2030"), Color("35ff5a"), Color("b63cff"), Color("ffd030"), Color("ff4fc0")]
const SABRE_NOMES: Array[String] = ["azul", "vermelho", "verde", "roxo", "dourado", "rosa"]

var cur := 1
var clip: Array[int] = []
var res: Array[int] = []
var cd := 0.0
var reloading := 0.0
var punch_t := 0.0
var bloom := 0.0
var spool := 0.0
var meshes: Array[ArrayMesh] = []
var tips := PackedFloat32Array()
var gun: MeshInstance3D
var pl: Node3D
var shots: Array = []          ## projéteis em voo {n, v, d, t, on}
var _press := false
var _swing := 0

signal changed

func _init(player: Node3D) -> void: pl = player

func _ready() -> void:
	for i in DB.size():
		IX[DB[i].id] = i
		var m := WeaponMesh.build(DB[i].id, SABRE_CORES[G.owned.get("sabre_cor", 0)])
		meshes.append(m)
		tips.append(m.get_aabb().position.z if m else 0.0)
	gun = MeshInstance3D.new()
	pl.vis.add_child(gun)
	pl.vis.gun = gun
	default_ammo()
	var c: Dictionary = G.ammo_save.get("arma", {})
	for id: String in c:
		if IX.has(id):
			clip[IX[id]] = int(c[id][0])
			res[IX[id]] = int(c[id][1])
	for k in 10:
		var n := MeshInstance3D.new()
		n.top_level = true
		n.visible = false
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		shots.append({n = n, v = Vector3.ZERO, d = {}, t = 0.0, on = false})
	select(1)

func default_ammo() -> void:
	clip.clear()
	res.clear()
	for d in DB:
		clip.append(d.mag)
		res.append(9999 if d.max == 9999 else mini(d.mag * 3, d.max))
	res[1] = 70

func dump() -> Dictionary:
	var o := {}
	for i in DB.size(): if DB[i].mag > 0: o[DB[i].id] = [clip[i], res[i]]
	return {arma = o}

func w() -> Dictionary: return DB[cur]

func has(i: int) -> bool: return i < 4 or (i == 4 and G.owned.get("fuzil", false)) or (i == 5 and G.has_raygun) or (i > 5 and G.owned.get("w_" + DB[i].id, false))

func own(i: int) -> void:
	if i == 4: G.owned.fuzil = true
	elif i == 5: G.has_raygun = true
	else: G.owned["w_" + DB[i].id] = true

## armas curtas podem ser usadas dentro do carro
func drive_by() -> bool: return (w().slot in [1, 2] or DB[cur].id == "pistlaser") and not (pl.vehicle and pl.vehicle.is_air)

func select(i: int) -> void:
	if i < 0 or i >= DB.size() or not has(i): return
	cur = i
	reloading = 0.0
	spool = 0.0
	gun.mesh = meshes[i]
	gun.visible = i > 0
	gun.transform.basis = Basis(Vector3.RIGHT, 0.95) if w().modo == "melee" else Basis.IDENTITY
	changed.emit()

## tecla da categoria: primeira arma do grupo; repetir alterna entre as que o jogador tem
func select_slot(s: int) -> void:
	var l: Array[int] = []
	for i in DB.size(): if DB[i].slot == s and has(i): l.append(i)
	if l.is_empty():
		G.hint.emit("Sem armas de %s. Visite uma loja de armas." % SLOTS[s])
		return
	var k := l.find(cur)
	select(l[(k + 1) % l.size()])

func ordered() -> Array[int]:
	var l: Array[int] = []
	for s in SLOTS.size():
		for i in DB.size(): if DB[i].slot == s and has(i): l.append(i)
	return l

func next(d: int) -> void:
	var l := ordered()
	select(l[posmod(l.find(cur) + d, l.size())])
	Sfx.ui("click", -8.0)

func give_ammo(f := 1.0) -> void:
	for i in DB.size(): if DB[i].mag > 0 and has(i): res[i] = mini(res[i] + ceili(DB[i].mag * 3 * f), DB[i].max)
	changed.emit()

func muzzle_xf() -> Transform3D:
	return gun.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.045, tips[cur]))

func start_reload() -> void:
	var d := w()
	if d.fl.has("luz") and reloading <= 0.0: # o sabre troca de cristal
		var k: int = (G.owned.get("sabre_cor", 0) + 1) % SABRE_CORES.size()
		G.owned.sabre_cor = k
		meshes[cur] = WeaponMesh.build(d.id, SABRE_CORES[k])
		gun.mesh = meshes[cur]
		Sfx.ui("sabre", -6.0)
		G.hint.emit("Cristal " + SABRE_NOMES[k])
		return
	if d.mag == 0 or reloading > 0.0 or clip[cur] >= d.mag or res[cur] <= 0: return
	reloading = d.reload
	Sfx.ui("reload", -6.0)
	changed.emit()

func tick(dt: float, fire: bool, can: bool) -> void:
	cd -= dt
	punch_t = maxf(punch_t - dt * 3.2, 0.0)
	bloom = move_toward(bloom, 0.0, dt * 7.0)
	if reloading > 0.0:
		reloading -= dt
		if reloading <= 0.0:
			var need: int = w().mag - clip[cur]
			var t := mini(need, res[cur])
			clip[cur] += t
			if w().max < 9999: res[cur] -= t
			changed.emit()
	var edge := fire and not _press
	_press = fire
	var d := w()
	if d.fl.has("luz") and gun.visible: G.fx.glow_at(gun.global_transform * Vector3(0, 0.03, -0.6), SABRE_CORES[G.owned.get("sabre_cor", 0)], 0.55 + punch_t)
	if d.id in ["minigun", "gatlaser"]: # canos precisam girar antes
		spool = move_toward(spool, 1.0 if fire and can and reloading <= 0.0 else 0.0, dt * 2.6)
		if spool < 0.95: return
	if not can or not fire or cd > 0.0 or reloading > 0.0: return
	if not d.auto and not edge: return
	if d.modo == "melee": _melee(d)
	elif clip[cur] <= 0:
		if edge: Sfx.ui("empty")
		cd = 0.2
		start_reload()
	elif d.modo == "foguete": _launch(d)
	elif d.modo == "fogo": _flame(d)
	else: _shoot(d)

func _melee(d: Dictionary) -> void:
	cd = d.rate
	punch_t = 1.0
	_swing += 1
	var fw: Vector3 = -pl.vis.global_basis.z.normalized()
	var o: Vector3 = pl.center()
	var hit := false
	var cut: bool = d.fl.has("corte")
	var list: Array = G.pop.active + G.life.active
	list.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(o) < b.global_position.distance_squared_to(o))
	for n: Node3D in list:
		var to: Vector3 = n.global_position + Vector3.UP - o
		if to.length() > d.range or to.normalized().dot(fw) < (0.1 if cut else 0.35) or n.is_down(): continue
		n.hit(d.dmg, n.global_position + Vector3.UP * 1.2, fw * (3.0 if d.fl.has("empurra") else 1.0), true)
		hit = true
		if not cut: break # lâminas atingem todos no arco
	Sfx.play(d.snd, o, 0.0 if hit or d.snd == "sabre" else -9.0, d.tom * randf_range(0.93, 1.08))
	if hit: G.vibrate(30)
	else:
		var q := PhysicsRayQueryParameters3D.create(o, o + fw * d.range, 4)
		var h := pl.get_world_3d().direct_space_state.intersect_ray(q)
		if h and h.collider is Vehicle:
			h.collider.hit(d.dmg * 0.6, h.position, fw, true)
			Sfx.play("crash", h.position, -12.0, 1.6)
	if d.fl.has("luz"): G.fx.light(o + fw, SABRE_CORES[G.owned.get("sabre_cor", 0)], 3.0, 7.0, 0.25)

func _shoot(d: Dictionary) -> void:
	cd = d.rate
	clip[cur] -= 1
	bloom = minf(bloom + d.kick * 0.5, 4.0)
	Sfx.play(d.snd, pl.center(), 2.0 if d.rate > 0.06 else -2.0, d.tom * randf_range(0.94, 1.06))
	var laser: bool = d.modo == "laser"
	var col: Color = d.get("cor", Color.TRANSPARENT)
	var cam: Camera3D = G.cam
	var cb := cam.global_basis
	var mz := muzzle_xf()
	var ss := pl.get_world_3d().direct_space_state
	var ex: Array[RID] = [pl.get_rid()]
	if pl.vehicle: ex.append(pl.vehicle.get_rid())
	var dmg: float = d.dmg * (1.0 + 0.2 * G.owned.get("dano", 0))
	for k: int in d.pellets:
		var sp: float = deg_to_rad((d.spread + bloom * (0.3 if d.has("zoom") else 1.0)) * (0.45 if pl.aiming else 1.0) * (0.7 if pl.crouching else 1.0))
		var dir := (-cb.z + cb.x * randfn(0.0, sp * 0.5) + cb.y * randfn(0.0, sp * 0.5)).normalized()
		# do olho da câmera, começando à frente do jogador
		var skip: float = maxf((pl.center() - cam.global_position).dot(-cb.z), 0.0) * 0.9
		var q := PhysicsRayQueryParameters3D.create(cam.global_position + dir * skip, cam.global_position + dir * d.range, 1 | 4 | 8 | 16, ex)
		q.collide_with_areas = true
		var h := ss.intersect_ray(q)
		var end: Vector3 = h.position if h else cam.global_position + dir * d.range
		# confirma linha do cano até o alvo
		var from: Vector3 = pl.center() + Vector3.UP * 0.4
		var left := 4 if d.fl.has("fura") else 1
		var skipx := ex.duplicate()
		while left > 0:
			left -= 1
			var q2 := PhysicsRayQueryParameters3D.create(from, end + dir * (0.15 if left == 0 else 60.0), 1 | 4 | 8 | 16, skipx)
			q2.collide_with_areas = true
			var h2 := ss.intersect_ray(q2)
			if h2.is_empty():
				if h and not skipx.has(h.rid): apply_hit(h, dmg, dir, true)
				break
			end = h2.position
			apply_hit(h2, dmg, dir, true)
			if not h2.collider.has_method("hit"): break
			skipx.append(h2.rid)
		G.fx.tracer(mz.origin, end, laser, col)
		if d.fl.has("boom"): G.fx.explosion(end, 4.0, true, true)
		elif laser: G.fx.zap(end, col)
	G.fx.muzzle(mz, laser, col)
	pl.kick(d.kick)
	G.vibrate(18)
	G.pop.alarm(pl.global_position, 25.0 if laser else 45.0, true)
	changed.emit()

static func apply_hit(h: Dictionary, dmg: float, dir: Vector3, by_player: bool) -> void:
	var c: Object = h.collider
	if c.has_method("hit"): c.hit(dmg, h.position, dir, by_player)
	else:
		G.fx.spark(h.position, h.normal)

# ---------------------------------------------------------------- projéteis e fogo
## ponto que a câmera está mirando
func _aim_point(r: float) -> Vector3:
	var cam: Camera3D = G.cam
	var f := -cam.global_basis.z
	var ex: Array[RID] = [pl.get_rid()]
	if pl.vehicle: ex.append(pl.vehicle.get_rid())
	var o := cam.global_position + f * maxf((pl.center() - cam.global_position).dot(f), 0.0)
	var h := pl.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, cam.global_position + f * r, 1 | 4 | 8 | 16, ex))
	return h.position if h else cam.global_position + f * r

func _launch(d: Dictionary) -> void:
	cd = d.rate
	clip[cur] -= 1
	var mz := muzzle_xf()
	var to := (_aim_point(d.range) - mz.origin).normalized()
	if d.fl.has("cai"): to = (to + Vector3.UP * 0.14).normalized()
	fire_projectile(d, mz.origin, to * float(d.fl.vel))
	Sfx.play(d.snd, pl.center(), 0.0, d.tom)
	if d.snd != "step":
		G.fx.muzzle(mz, d.has("cor"), d.get("cor", Color.TRANSPARENT))
		G.pop.alarm(pl.global_position, 45.0, true)
	pl.kick(d.kick)
	G.vibrate(40)
	changed.emit()

func fire_projectile(d: Dictionary, p: Vector3, v: Vector3) -> void:
	var s: Dictionary = shots[0]
	for q: Dictionary in shots:
		if not q.on: s = q; break
		if q.t > s.t: s = q
	s.on = true
	s.t = 0.0
	s.d = d
	s.v = v
	s.n.mesh = WeaponMesh.projectile(d)
	s.n.global_position = p
	s.n.visible = true

func _physics_process(dt: float) -> void:
	for s: Dictionary in shots:
		if not s.on: continue
		s.t += dt
		if s.d.fl.has("cai"): s.v.y -= 9.8 * dt
		var p: Vector3 = s.n.global_position
		var e: Vector3 = p + s.v * dt
		var ex: Array[RID] = [pl.get_rid()]
		if pl.vehicle: ex.append(pl.vehicle.get_rid())
		var q := PhysicsRayQueryParameters3D.create(p, e, 1 | 4 | 8 | 16, ex)
		q.collide_with_areas = true
		var h := pl.get_world_3d().direct_space_state.intersect_ray(q)
		var boom: bool = s.t > (2.6 if s.d.fl.has("pavio") else 7.0) or e.y < MapData.WATER_Y - 0.8
		if h:
			if s.d.fl.has("pavio") and not h.collider.has_method("hit"): # quica
				e = h.position + h.normal * 0.06
				s.v = s.v.bounce(h.normal) * 0.42
			else:
				e = h.position
				boom = true
				if h.collider.has_method("hit"): h.collider.hit(s.d.dmg, h.position, s.v.normalized(), true)
		s.n.global_position = e
		if s.v.length() > 1.0 and absf(s.v.normalized().y) < 0.98: s.n.look_at(e + s.v)
		if s.d.has("cor"): G.fx.add.emit(e, Vector3.ZERO, 0.12, 0.9, 0.3, s.d.cor)
		elif not s.d.fl.has("pavio"): G.fx.puff.emit(e, G.fx.rv(0.3), 0.7, 0.18, 0.9, Color(0.7, 0.7, 0.7, 0.35))
		if boom:
			s.on = false
			s.n.visible = false
			G.fx.explosion(e, float(s.d.fl.raio), true, s.d.has("cor"))

func _flame(d: Dictionary) -> void:
	cd = d.rate
	clip[cur] -= 1
	var mz := muzzle_xf()
	var f := (_aim_point(d.range + 4.0) - mz.origin).normalized()
	for k in 2: G.fx.add.emit(mz.origin + f * 0.2, f * randf_range(12, 17) + G.fx.rv(1.2), randf_range(0.45, 0.75), 0.25, 2.1, Color(1.0, randf_range(0.28, 0.6), 0.06, 0.85), -2.0)
	if clip[cur] % 6 == 0:
		Sfx.play(d.snd, pl.center(), -8.0, d.tom)
		G.fx.light(mz.origin + f * 3.0, Color(1.0, 0.5, 0.15), 4.0, 11.0, 0.3)
		G.pop.alarm(pl.global_position, 30.0, true)
	if clip[cur] % 3 == 0:
		for n: Node3D in (G.pop.active + G.life.active + G.traffic.all()):
			if n == pl.vehicle: continue
			var to: Vector3 = n.global_position + Vector3.UP - mz.origin
			if to.length() < d.range and to.normalized().dot(f) > 0.86 and not (n is Vehicle and n.dead) and not (not n is Vehicle and n.is_down()): n.hit(d.dmg * 3.0, n.global_position + Vector3.UP, f, true)
	changed.emit()
