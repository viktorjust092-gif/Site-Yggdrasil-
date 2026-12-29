class_name Voo
extends RefCounted
## Voo de aviões e helicópteros. Avião: manete que fica onde foi deixada, empuxo contra arrasto e gravidade, estol,
## curvas coordenadas e pouso amaciado. Segurar MANOBRA solta os limites: looping, tonneau e voo de dorso.
## Quem pilota só escreve manete, nariz, rola e manobra; o resto sai daqui.

const G9 := 9.8
const FIXO: Array[String] = ["ultraleve", "bis", "cessna", "biplano", "acrobata", "helico", "helico_pm"] ## trem que não recolhe
const SENTA := {"acrobata": [0.124, -1.52], "biplano": [0.158, -1.72]}                               ## cauda baixa no solo: ângulo e eixo das rodas
const TETO := 2600.0
const CALADO := 0.45              ## quanto os flutuadores afundam

var v: Vehicle
# comandos (-1..1)
var manete := 0.0                 ## + empurra a alavanca, - puxa (no solo, freia)
var nariz := 0.0                  ## + sobe
var rola := 0.0                   ## + esquerda
var manobra := false
var lado := false                 ## helicóptero: os lados deslizam em vez de girar
# estado
var gas := 0.0
var trem := 0.0
var flape := 0.0
var fogo := 0.0
var estol := 0.0
var carga := 1.0                  ## fator de carga (g)
var solo := true
var agua := false
var no_ar := 0.0                  ## segundos desde que saiu do chão
var alt := 0.0                    ## altura sobre o que estiver embaixo
var aviso := ""
var livre := 0.0                  ## 0 assistido .. 1 manobra (suavizado, a câmera usa)
var toque := 0.0                  ## velocidade de descida do último toque
var voado := 0.0                  ## metros no ar desde a decolagem
var _nz := 0.0
var _rl := 0.0
var _n := Vector3.UP
var _t_aviso := 0.0
var _mola := 0.0
var _mola_v := 0.0
var _fora := 0.0
var disco: MeshInstance3D
var chama: MeshInstance3D

func _init(veh: Vehicle) -> void: v = veh

func zera() -> void:
	manete = 0.0; nariz = 0.0; rola = 0.0; manobra = false; lado = false
	gas = 0.0; trem = 0.0; flape = 0.0; fogo = 0.0; estol = 0.0; carga = 1.0
	solo = true; agua = false; no_ar = 0.0; aviso = ""; livre = 0.0; voado = 0.0
	_nz = 0.0; _rl = 0.0; _n = Vector3.UP; _mola = 0.0; _mola_v = 0.0; _fora = 0.0
	_mostra()

func passo(dt: float) -> void:
	var on := v.driver != null and not v.dead and v.hp > 0.0
	v.spool = move_toward(v.spool, 1.0 if on else 0.0, dt * (0.55 if on else 0.30))
	v.gun_cd -= dt
	if not on:
		manete = -1.0 if solo else 0.0
		nariz = 0.0; rola = 0.0; manobra = false
		gas = move_toward(gas, 0.0, dt)
	_nz = move_toward(_nz, nariz, dt * (5.0 if absf(nariz) < absf(_nz) else 3.6))
	_rl = move_toward(_rl, rola, dt * (6.0 if absf(rola) < absf(_rl) else 4.4))
	livre = move_toward(livre, 1.0 if manobra else 0.0, dt * 2.4)
	_piso(dt)
	v.gravity_scale = 1.0 if v.dead else 0.0
	if v.dead:
		v._drown()
		return
	if v.spec.has("heli"): _heli(dt, on)
	else: _aviao(dt, on)
	if solo: no_ar = 0.0
	else:
		no_ar += dt
		voado += v.linear_velocity.length() * dt
	_limite(dt)
	if not v.spec.has("boia"): v._drown()

## o que há embaixo: chão, telhado, veículo ou água (flutuadores)
func _piso(dt: float) -> void:
	var p := v.global_position
	var o := p + Vector3.UP * 0.6
	var era := solo
	agua = false
	var hit := v.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - Vector3.UP * 60.0, 1 | 4, [v.get_rid()]))
	alt = 60.0 if hit.is_empty() else p.y - float(hit.position.y)
	if alt >= 59.0: alt = maxf(v.altitude(), 59.0)
	if v.spec.has("boia") and MapData.shore_d(Vector2(p.x, p.z)) > -4.0:
		var w := MapData.wave(p.x, p.z, G.time) - CALADO
		if p.y - w < alt:
			alt = p.y - w
			agua = alt < 0.35
	solo = alt < 0.35
	v.grounded = 4 if solo else 0
	if solo:
		var n := Vector3.UP
		if agua: # balanço da marola
			var t: float = G.time
			n = Vector3(sin(t * 0.9 + p.x * 0.05) * 0.022, 1.0, sin(t * 1.15 + p.z * 0.06) * 0.026).normalized()
		elif not hit.is_empty() and hit.normal.y > 0.80: n = hit.normal
		_n = _n.lerp(n, minf(dt * 5.0, 1.0)).normalized()
	else: _n = _n.lerp(Vector3.UP, minf(dt * 2.0, 1.0)).normalized()
	if solo and not era: _toca()

func _toca() -> void:
	toque = -v.linear_velocity.y
	_mola_v = -clampf(toque, 0.0, 5.0) * 0.28
	var s := v.linear_velocity.length()
	if no_ar > 1.0 and v.driver == G.player:
		if s > 12.0 and not v.spec.has("heli"):
			if agua: G.fx.splash(v.global_position, 2.2)
			else:
				Sfx.play("pneu", v.global_position, -6.0, 1.15)
				for g: float in [-1.0, 1.0]: G.fx.dust(v.global_transform * Vector3(g * 1.4, 0.1, 0.6), 1.8, Color(0.86, 0.86, 0.88, 0.5))
		G.player.shake(clampf(toque * 0.05, 0.02, 0.4))
		if no_ar > 15.0 and voado > 900.0 and not v.spec.has("heli"):
			var pista := Terra.air_at(Vector2(v.global_position.x, v.global_position.z), 0.0) >= 0 or agua
			var m := 0
			if toque < 1.6 and pista: m = 250
			elif toque < 3.2 and pista: m = 120
			G.say("POUSO PERFEITO" if m == 250 else ("BOM POUSO" if m == 120 else ("POUSO DE EMERGÊNCIA" if not pista else "POUSO DURO")), "%.1f km voados  •  toque a %.1f m/s%s" % [voado / 1000.0, toque, "  •  +$%d" % m if m > 0 else ""])
			if m > 0: G.add_money(m)
	voado = 0.0

# ---------------------------------------------------------------- avião
func _aviao(dt: float, on: bool) -> void:
	var q: Array = v.spec.voo
	var vs: float = q[0]
	var b := v.global_basis.orthonormalized()
	var f := -b.z
	var V := v.linear_velocity
	var top: float = v.spec.top
	# manete: fica onde foi deixada
	if on: gas = clampf(gas + manete * dt * (0.62 if manete > 0.0 else 0.85), 0.0, 1.0)
	var freio := manete < -0.1 and gas <= 0.01
	var sp := V.length() * (1.0 if f.dot(V) > 0.0 else -1.0)
	var pot := v.spool * v.spool * (0.62 if v.hp < 30.0 else 1.0)
	var jato: bool = v.spec.has("jet")
	var T: float = v.spec.acc * pot * gas * (1.0 - (0.30 if not jato else 0.18) * clampf(sp / top, 0.0, 1.4))
	var kd: float = v.spec.acc * (0.70 if not jato else 0.82) / (top * top)
	fogo = move_toward(fogo, clampf((gas - 0.80) * 5.0, 0.0, 1.0) * pot if jato else 0.0, dt * 2.5)
	var vr := vs * 1.06
	var sobe := _nz > 0.12 or (gas > 0.35 and sp > vs * 1.26)
	if solo and not (sp > vr and sobe):
		_rola_no_chao(dt, on, f, sp, T, kd, freio)
		return
	# ---- no ar
	v.air_time = no_ar
	sp = maxf(sp, 0.0)
	var dir := V / sp if sp > 1.0 else f
	var bank := atan2(b.x.y, b.y.y)
	var pit := asin(clampf(f.y, -1.0, 1.0))
	var fh := Vector3(f.x, 0.0, f.z)
	var rh := fh.normalized().cross(Vector3.UP) if fh.length_squared() > 0.0004 else b.x
	var forca := clampf(sp / vs - 0.35, 0.0, 1.0) # os lemes precisam de vento
	var w := Vector3.ZERO
	if livre > 0.5:
		var rr: float = q[1] * 1.15
		var pr: float = q[2] * 1.30
		w = b.z * _rl * rr + b.x * _nz * pr + Vector3.UP * G9 * sin(bank) * cos(pit) / maxf(sp, vs) * 1.2
		w *= forca
	else:
		var perto := clampf((alt + float(q[5]) * 0.8) / float(q[4]), 0.12, 1.0) # não raspa a asa no chão
		var tb: float = clampf(_rl * float(q[3]), -asin(perto), asin(perto))
		var tp := _nz * (0.60 if _nz > 0.0 else 0.66)
		var folga := clampf((sp - 1.10 * vs) / (0.5 * vs), -0.5, 1.0)
		tp = minf(tp, lerpf(-0.20, 0.62, (folga + 0.5) / 1.5)) # nunca puxa além do que a velocidade aguenta
		if alt < v.spec.l * 0.5 + 2.0:
			tp = clampf(tp, -0.16, 0.17)
			if gas > 0.35 and no_ar < 5.0 and _nz > -0.1: tp = maxf(tp, 0.10)
		if v.global_position.y > TETO: tp = minf(tp, 0.0)
		# amacia o pouso
		if alt < 16.0 and V.y < 0.0 and no_ar > 3.0 and absf(bank) < 0.5 and V.y > -(8.0 + 0.12 * vs):
			var lim := -(0.9 + alt * 0.45)
			if V.y < lim: V.y = move_toward(V.y, lim, dt * lerpf(34.0, 9.0, clampf(alt / 10.0, 0.0, 1.0)))
			tp = maxf(tp, asin(clampf(-(0.7 + alt * 0.35) / maxf(sp, 6.0), -0.5, 0.0)))
		var giro := G9 * tan(clampf(bank, -1.25, 1.25)) / maxf(sp, vs) * (1.35 + sp / 105.0)
		w = b.z * clampf(wrapf(tb - bank, -PI, PI) * 3.4, -float(q[1]), float(q[1]))
		w += rh * clampf((tp - pit) * 2.8, -float(q[2]), float(q[2]))
		w += Vector3.UP * (giro if absf(bank) < 1.6 else 0.0)
		w *= maxf(forca, 0.25)
	# estol: a asa larga, o nariz cai e tudo treme
	estol = move_toward(estol, 1.0 if sp < vs * 0.98 and no_ar > 1.0 else 0.0, dt * (2.4 if sp < vs else 1.6))
	if estol > 0.0: w += rh * (-0.95 * estol if pit > -0.7 else 0.0) + b.z * sin(G.time * 5.3) * 0.35 * estol
	var tb_ := clampf(3500.0 / v.mass, 0.05, 1.0) * (0.35 if G.opt.assist else 1.0)
	w += b.x * sin(G.time * 1.7 + 1.3) * sin(G.time * 0.63) * 0.022 * tb_ + b.z * sin(G.time * 1.3) * sin(G.time * 0.41 + 2.0) * 0.05 * tb_
	v.angular_velocity = v.angular_velocity.lerp(w, minf(dt * 8.0, 1.0))
	# a trajetória persegue o nariz; subir custa velocidade, mergulhar devolve
	var fl := clampf(1.0 - pow(sp / (vs * 1.02), 2.0), 0.0, 1.0)
	var kf := lerpf(0.9, 3.4, clampf(sp / vs - 0.9, 0.0, 1.0)) * lerpf(1.0, 0.72, clampf(v.mass / 50000.0, 0.0, 1.0))
	var nd := dir.slerp(f, 1.0 - exp(-kf * dt)) if dir.dot(f) > -0.98 else f
	carga = lerpf(carga, clampf(1.0 + (nd - dir).length() / dt * sp / G9, 0.0, 12.0), minf(dt * 6.0, 1.0))
	var D := kd * sp * sp * (1.0 + 0.5 * flape + (0.0 if v.kind in FIXO else 0.35 * (1.0 - trem))) + maxf(carga - 1.0, 0.0) * 0.42
	if freio: D += 1.2 + 0.030 * sp
	if v.global_position.y > TETO: T *= 0.5
	sp = maxf(sp + (T - D - G9 * 0.86 * nd.y) * dt, 0.0)
	V = Vector3(nd.x * sp, nd.y * sp, nd.z * sp) if V.y >= dir.y * sp - 0.5 or alt > 16.0 else Vector3(nd.x * sp, maxf(nd.y * sp, V.y), nd.z * sp)
	if livre < 0.5: fl *= lerpf(0.15, 1.0, clampf(alt / 10.0, 0.0, 1.0)) # efeito solo: perto da pista assenta em vez de cair
	V.y -= G9 * fl * dt
	v.linear_velocity = V
	# trem e flapes sozinhos
	if not v.kind in FIXO:
		var baixa := alt < 75.0 and sp < vs * 2.3 and (V.y < 0.5 or no_ar < 2.0) and livre < 0.5
		trem = move_toward(trem, 0.0 if baixa else 1.0, dt * 0.42)
	flape = move_toward(flape, clampf((vs * 1.75 - sp) / (vs * 0.6), 0.0, 1.0) * 0.62, dt * 0.35)
	_avisa(dt, sp, vs)

## taxiar, correr na pista, frear e dar ré devagar
func _rola_no_chao(dt: float, on: bool, f: Vector3, _s: float, T: float, kd: float, freio: bool) -> void:
	var q: Array = v.spec.voo
	var vs: float = q[0]
	var fc := (f - _n * f.dot(_n)).normalized()
	var V := v.linear_velocity
	var sp := V.dot(fc)
	var lat := fc.cross(_n).normalized()
	var des := V.dot(lat)
	estol = 0.0
	carga = lerpf(carga, 1.0, dt * 4.0)
	var a := T - kd * sp * absf(sp) - G9 * fc.y
	var mu := (0.16 if not agua else 0.10 + 0.012 * absf(sp)) if gas > 0.02 else (0.9 if not agua else 0.5)
	if freio or not on: mu = (6.5 if not agua else 1.4)
	if freio and on and sp < 0.8: # ré
		sp = move_toward(sp, -2.6, dt * 1.5)
		mu = 0.0
		a = 0.0
	sp += a * dt
	sp = move_toward(sp, 0.0, mu * dt)
	des = move_toward(des, 0.0, dt * (14.0 if not agua else 3.0))
	var y := V.y
	if agua: y = lerpf(V.y, (MapData.wave(v.global_position.x, v.global_position.z, G.time) - CALADO + minf(sp / vs, 1.0) * 0.22 - v.global_position.y) * 5.0, minf(dt * 6.0, 1.0))
	else: y = lerpf(V.y, fc.y * sp - clampf(alt, -0.4, 0.4) * 9.0, minf(dt * 14.0, 1.0)) # as rodas seguem o piso pelo raio, sem raspar em emendas
	var h := fc * sp + lat * des
	v.linear_velocity = Vector3(h.x, y, h.z)
	# bequilha: vira muito devagar, pouco correndo
	var k := clampf(sp / vs, 0.0, 1.0)
	v.st = move_toward(v.st, _rl * lerpf(0.75, 0.10, k), dt * 2.2)
	var yaw := _rl * clampf(sp / 4.0, -1.0, 1.0) * lerpf(0.95, 0.20, sqrt(k)) * lerpf(1.0, 0.55, clampf(v.mass / 40000.0, 0.0, 1.0))
	var b := v.global_basis.orthonormalized()
	var alvo := 0.0
	if sp > vs * 0.92 and _nz > 0.12: alvo = 0.13 * _nz
	var up := (_n + fc * -alvo).normalized()
	var err := b.y.cross(up)
	v.angular_velocity = v.angular_velocity.lerp(err * 4.5 + _n * yaw, minf(dt * 9.0, 1.0))
	trem = move_toward(trem, 0.0, dt * 0.6) if not agua else 1.0
	flape = move_toward(flape, 0.32 if gas > 0.3 or sp > vs * 0.5 else 0.0, dt * 0.35)
	aviso = "PUXE PARA SUBIR" if sp > vs * 1.02 and gas > 0.5 and _nz <= 0.12 else ""
	if agua and sp > 4.0 and v.driver == G.player and Engine.get_physics_frames() % 3 == 0:
		for g: float in [-1.32, 1.32]: G.fx.wake(v.global_transform * Vector3(g, CALADO, 1.6), sp * 0.8)
	elif not agua and sp > 6.0 and v.driver == G.player and Engine.get_physics_frames() % 7 == 0:
		var p := Vector2(v.global_position.x, v.global_position.z)
		if Terra.air_at(p, 0.0) < 0 and Terra.road_at(p).x > 8.0: G.fx.dust(v.global_transform * Vector3(randf_range(-1.2, 1.2), 0.1, 1.2), 1.4, Color(0.62, 0.50, 0.36, 0.30))

func _avisa(dt: float, sp: float, vs: float) -> void:
	_t_aviso -= dt
	if _t_aviso > 0.0: return
	_t_aviso = 0.15
	aviso = ""
	if estol > 0.35: aviso = "ESTOL  •  ACELERE"
	elif sp < vs * 1.18 and gas < 0.5 and alt > 5.0: aviso = "DEVAGAR DEMAIS"
	elif v.driver == G.player and no_ar > 4.0:
		var V := v.linear_velocity
		var p := v.global_position
		var h := v.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + V * 3.2, 1, [v.get_rid()]))
		var bate := not h.is_empty()
		if not bate: # terreno distante ainda sem colisão
			for k in 4:
				var o := p + V * (0.8 + k * 0.8)
				if o.y < MapData.height(o.x, o.z) - 1.0: bate = true
		if bate and not (V.y > -9.0 and alt < 60.0 and Terra.air_at(Vector2(p.x + V.x * 3.0, p.z + V.z * 3.0), 60.0) >= 0): aviso = "SUBA!"

## perto do fim do mapa a proa volta sozinha
func _limite(dt: float) -> void:
	var p := v.global_position
	var fora := maxf(absf(p.x) - 20600.0, absf(p.z) - 13400.0)
	if fora < 0.0:
		_fora = 0.0
		return
	if _fora <= 0.0 and v.driver == G.player: G.hint.emit("Fim do arquipélago: a aeronave está voltando")
	_fora += dt
	var f := -v.global_basis.z
	var c := Vector3(-p.x, 0, -p.z).normalized()
	var a := Vector3(f.x, 0, f.z).normalized().signed_angle_to(c, Vector3.UP)
	v.angular_velocity.y += clampf(a, -1.0, 1.0) * dt * 14.0

# ---------------------------------------------------------------- helicóptero
func _heli(dt: float, on: bool) -> void:
	var b := v.global_basis.orthonormalized()
	var f := -b.z
	var ch := Vector3(f.x, 0, f.z).normalized()
	var rt := ch.cross(Vector3.UP)
	var V := v.linear_velocity
	var top: float = v.spec.top
	var tp := 0.0
	var tr := 0.0
	var ty := 0.0
	estol = 0.0
	if v.spool > 0.72:
		var vf := V.dot(ch)
		var vl := V.dot(rt)
		var des := -_rl * 14.0 if lado else 0.0
		var alvo := ch * manete * top * (1.0 if manete > 0.0 else 0.42) + rt * des + Vector3.UP * _nz * (12.0 if _nz > 0.0 else 10.0)
		if v.global_position.y > TETO - 600.0: alvo.y = minf(alvo.y, 0.0)
		if solo and _nz <= 0.05: alvo = Vector3(0, -1.5, 0)
		if not on: alvo = Vector3(V.x * 0.9, -5.0, V.z * 0.9)
		if alt < 9.0 and _nz < 0.0: alvo.y = maxf(alvo.y, -(1.4 + alt * 0.9)) # desce macio perto do chão
		var ac := (alvo - V) * Vector3(0.62, 1.9 if alt > 12.0 or V.y > alvo.y else 4.5, 0.62)
		var lim: float = v.spec.acc * 1.1
		ac = Vector3(clampf(ac.x, -lim, lim), clampf(ac.y, -14.0, 14.0), clampf(ac.z, -lim, lim))
		v.linear_velocity = V + ac * dt
		if not solo:
			tp = clampf(-ac.dot(ch) * 0.030 - vf / top * 0.16, -0.42, 0.34)
			var rapido := clampf(vf / 26.0, 0.0, 1.0)
			tr = _rl * lerpf(0.10, 0.52, rapido) if not lado else _rl * 0.30
			ty = 0.0 if lado else _rl * lerpf(1.45, 0.85, rapido)
			tr += vl * 0.006
			tp += sin(G.time * 1.3) * 0.006
			tr += sin(G.time * 0.9 + 1.0) * 0.008
	else: v.linear_velocity.y -= G9 * (1.0 - v.spool * 0.6) * dt
	if solo:
		var fr := minf(dt * 5.0, 1.0)
		v.linear_velocity.x = lerpf(v.linear_velocity.x, 0.0, fr)
		v.linear_velocity.z = lerpf(v.linear_velocity.z, 0.0, fr)
	var yaw := atan2(b.z.x, b.z.z)
	var base := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tp) * Basis(Vector3.BACK, tr)
	if solo: base = Basis(Quaternion(Vector3.UP, _n)) * base
	var qd := (base * b.inverse()).get_rotation_quaternion()
	var ang := qd.get_angle()
	var ax := qd.get_axis() if ang > 0.001 else Vector3.UP
	if ang > PI: ang -= TAU
	v.angular_velocity = v.angular_velocity.lerp(ax * ang * 4.2 + Vector3.UP * ty, minf(dt * 5.0, 1.0))
	if v.kind == "helivip": trem = move_toward(trem, 0.0 if alt < 14.0 else 1.0, dt * 0.5)
	carga = 1.0
	aviso = ""
	if v.spool > 0.7 and alt < 7.0 and Engine.get_physics_frames() % 5 == 0:
		var a := randf() * TAU
		var p := v.global_position
		var c := Vector3(p.x + cos(a) * 4.5, p.y - alt + 0.3, p.z + sin(a) * 4.5)
		if MapData.shore_d(Vector2(p.x, p.z)) > 0.0: G.fx.wake(c, 9.0)
		else: G.fx.dust(c, 1.6, Color(0.75, 0.70, 0.6, 0.22))

# ---------------------------------------------------------------- pistas
static var _cab := {}
## as duas cabeceiras de cada aeroporto: {p: início da pista, d: direção de pouso, w: largura, c: comprimento}
static func cabeceiras(id: int) -> Array:
	if _cab.has(id): return _cab[id]
	var r: Rect2 = Wild.pistas(id)[0]
	var y: float = Terra.airs[id].y
	var c := r.get_center()
	var o := []
	if r.size.x > r.size.y:
		o = [{p = Vector3(r.position.x, y, c.y), d = Vector2(1, 0)}, {p = Vector3(r.end.x, y, c.y), d = Vector2(-1, 0)}]
	else: o = [{p = Vector3(c.x, y, r.position.y), d = Vector2(0, 1)}, {p = Vector3(c.x, y, r.end.y), d = Vector2(0, -1)}]
	for q: Dictionary in o:
		q.w = minf(r.size.x, r.size.y)
		q.c = maxf(r.size.x, r.size.y)
		q.id = id
	_cab[id] = o
	return o

## aeroporto mais perto de um ponto
static func aeroporto(p: Vector3) -> int:
	var b := 0
	var bd := INF
	for i in Terra.airs.size():
		var d: float = Terra.airs[i].r.get_center().distance_to(Vector2(p.x, p.z))
		if d < bd:
			bd = d
			b = i
	return b

# ---------------------------------------------------------------- aparência
## chamada em _process: superfícies de comando, trem, disco da hélice, pós-combustão e molas do trem
func mostra(dt: float) -> void:
	_mola_v += (-_mola * 190.0 - _mola_v * 13.0) * minf(dt, 0.033)
	_mola = clampf(_mola + _mola_v * minf(dt, 0.033), -0.16, 0.10)
	_mostra()

func _mostra() -> void:
	var vis := v.vis
	var vel: float = v.linear_velocity.length() if v.mode == Vehicle.M.DYN else 0.0
	vis.set_instance_shader_parameter("whl", Vector4(trem, flape, v.spool, fogo))
	vis.set_instance_shader_parameter("tilt", Vector4(_rl * 0.42, _nz * 0.46, _rl * 0.34, 0.0))
	vis.set_instance_shader_parameter("state", Vector4(v.spin, v.st if solo else 0.0, 1.0 if v.lights else 0.0, clampf(vel / (float(v.spec.top) * 1.1), 0.0, 1.0)))
	var t := Transform3D(Basis.IDENTITY, Vector3(0, _mola, 0))
	if v.spec.has("plane") and v.mode == Vehicle.M.DYN: # devagar no ar, o nariz fica mais alto que a trajetória
		var ve: float = v.spec.voo[0]
		_aoa = lerpf(_aoa, clampf(pow(ve * 1.2 / maxf(vel, ve), 2.0) * 0.13, 0.0, 0.17) if not solo else 0.0, 0.05)
		if _aoa > 0.002: t = Transform3D(Basis(Vector3.RIGHT, _aoa), Vector3(0, _mola + _aoa * 0.3, 0))
	if SENTA.has(v.kind) and (solo or _senta > 0.004):
		var s: Array = SENTA[v.kind]
		var vs: float = v.spec.voo[0]
		var a: float = s[0] * (1.0 - smoothstep(vs * 0.30, vs * 0.72, vel)) * (1.0 if solo else 0.0)
		_senta = a if v.mode != Vehicle.M.DYN else lerpf(_senta, a, 0.12)
		var pv := Vector3(0, 0, s[1])
		var b := Basis(Vector3.RIGHT, _senta + _aoa)
		t = Transform3D(b, pv - b * pv + Vector3(0, _mola, 0))
	vis.transform = t
	var gira: bool = v.spool > 0.55 and v.vis.visible and not AirMesh.info[v.kind].helices.is_empty()
	if gira and disco == null: _cria_disco()
	if disco:
		disco.visible = gira
		if gira:
			disco.transform = t
			disco.set_instance_shader_parameter("forca", smoothstep(0.55, 0.85, v.spool))
	if v.spec.has("jet"):
		var q := fogo > 0.03
		if q and chama == null: _cria_chama()
		if chama:
			chama.visible = q
			if q:
				chama.transform = t
				chama.set_instance_shader_parameter("forca", fogo * randf_range(0.9, 1.05))
var _senta := 0.0
var _aoa := 0.0               ## ângulo de ataque visual

func _cria_disco() -> void:
	disco = MeshInstance3D.new()
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disco.mesh = Voo.malha_disco(v.kind)
	disco.visibility_range_end = 900.0
	v.add_child(disco)

func _cria_chama() -> void:
	chama = MeshInstance3D.new()
	chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chama.mesh = Voo.malha_chama(v.kind)
	chama.visibility_range_end = 1500.0
	v.add_child(chama)

func troca_tipo() -> void: ## o veículo do pool mudou de modelo
	for n: MeshInstance3D in [disco, chama]: if n: n.queue_free()
	disco = null
	chama = null
	_senta = float(SENTA[v.kind][0]) if SENTA.has(v.kind) else 0.0
	_aoa = 0.0
	zera()

static var _discos := {}
static var _chamas := {}

static func malha_disco(kind: String) -> ArrayMesh:
	if _discos.has(kind): return _discos[kind]
	var b := MB.new()
	for h: Array in AirMesh.info[kind].helices:
		var ax: Vector3 = h[2]
		var x := Vector3.RIGHT if absf(ax.x) < 0.5 else Vector3.BACK
		var y := ax.cross(x).normalized()
		var r: float = h[1]
		b.col = Color(clampf(r / 8.0, 0.0, 1.0), 1.0 if absf(ax.y) > 0.5 else 0.0, 0.0)
		var i := b.vert(h[0] - (x + y) * r, ax, Vector2(-1, -1))
		b.vert(h[0] + (x - y) * r, ax, Vector2(1, -1))
		b.vert(h[0] + (x + y) * r, ax, Vector2(1, 1))
		b.vert(h[0] + (y - x) * r, ax, Vector2(-1, 1))
		b.tri_i(i, i + 1, i + 2)
		b.tri_i(i, i + 2, i + 3)
	_discos[kind] = b.commit(Mats.m.disco)
	return _discos[kind]

static func malha_chama(kind: String) -> ArrayMesh:
	if _chamas.has(kind): return _chamas[kind]
	var b := MB.new()
	for j: Array in AirMesh.info[kind].jatos:
		var o: Vector3 = j[0]
		var r: float = j[1]
		for k in 9:
			for q in 13: # UV.x em volta, UV.y ao longo
				var t := k / 8.0
				var rr := r * (0.92 + 0.25 * sin(t * PI * 0.9)) * (1.0 - t * 0.72)
				var d := Vector3(cos(TAU * q / 12.0), sin(TAU * q / 12.0), 0)
				var i := b.vert(o + d * rr + Vector3(0, 0, t * r * 9.0 - 0.1), d, Vector2(q / 12.0, t))
				if k > 0 and q > 0:
					b.ix.append_array([i, i - 1, i - 14, i, i - 14, i - 13])
	_chamas[kind] = b.commit(Mats.m.chama)
	return _chamas[kind]
