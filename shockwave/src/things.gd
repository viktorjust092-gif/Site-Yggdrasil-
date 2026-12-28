class_name Things extends RefCounted
## Objetos soltos: barris arremessaveis, itens no chao, armadilhas, nodos de escudo.

class Barrel extends Node3D:
	var held := false
	var live := false
	var vel := Vector3.ZERO
	var dmg := 70.0
	var el := "explosao"
	var gone := false
	func _ready() -> void:
		add_to_group("barril"); var k := Kit.new(); k.light = G.world.dist.light_at(global_position) + Color(.08, .08, .08)
		var c := {"explosao": Color(.55, .13, .1), "choque": Color(.12, .35, .5), "gelo": Color(.5, .65, .7)}[el] as Color; var g := {"explosao": Color(1, .5, .1, 0), "choque": Color(.3, .9, 1, 0), "gelo": Color(.8, 1, 1, 0)}[el] as Color
		k.cyl(Vector3(0, .45, 0), .3, .9, c); k.ring(Vector3(0, .2, 0), .32, .04, Models.BRASS); k.ring(Vector3(0, .7, 0), .32, .04, Models.BRASS); k.box(Vector3(0, .45, -.3), Vector3(.16, .2, .04), g); k.box(Vector3(0, .45, .3), Vector3(.16, .2, .04), g); add_child(k.node(Kit.mat_static()))
		var b := Hit.new(); b.o = self; b.collision_layer = 8; b.collision_mask = 0; var cs := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = .32; s.height = .9; cs.shape = s; cs.position.y = .45; b.add_child(cs); add_child(b)
	func _physics_process(dt: float) -> void:
		if held or not live: return
		vel.y -= 14 * dt; var a := global_position + Vector3.UP * .45; var h: Dictionary = G.world.ray(a, a + vel * dt * 1.6, 1 | 4, G.world.player); rotation.x += dt * 5
		if h: blow(); return
		global_position += vel * dt
		if global_position.y < -30: queue_free()
	func blow() -> void:
		if gone: return
		gone = true; G.world.explode(global_position + Vector3.UP * .4, 4.6, dmg, el, not live, G.world.player if live else null); queue_free()
class Hit extends StaticBody3D:
	var o: Node
	func hurt(_d: float, _e: String, _p: Vector3, _c: bool, _by, _dot := false) -> void: o.live = true; o.blow.call_deferred()

class Drop extends Node3D:
	var kind := "money"
	var id := ""
	var n := 1
	var sub := 0
	var pull := false
	var key := ""
	var t := 0.0
	var m: Node3D
	func _ready() -> void:
		add_to_group("drop"); var k := Kit.new(); k.light = Color(.55, .55, .55)
		match kind:
			"money": k.gear(Vector3.ZERO, .16, .05, Models.BRASS, Vector3(PI / 2, 0, 0), 8)
			"kit": k.box(Vector3.ZERO, Vector3(.3, .2, .16), Color(.75, .7, .6)); k.box(Vector3(0, 0, -.09), Vector3(.14, .04, .02), Color(1, .25, .2, 0)); k.box(Vector3(0, 0, -.09), Vector3(.04, .14, .02), Color(1, .25, .2, 0))
			"pilha": k.cyl(Vector3.ZERO, .08, .3, Color(.3, .85, 1, 0)); k.cyl(Vector3(0, .17, 0), .09, .06, Models.BRASS); k.cyl(Vector3(0, -.17, 0), .09, .06, Models.BRASS)
			"ammo": k.box(Vector3.ZERO, Vector3(.3, .18, .2), Color(.3, .34, .22)); k.box(Vector3(0, .1, 0), Vector3(.32, .03, .22), Models.BRASS); k.box(Vector3(0, 0, -.11), Vector3(.18, .05, .02), Color(1, .8, .3, 0))
			"ether": k.ball(Vector3.ZERO, Vector3(.12, .2, .12), Color(.75, .5, 1, 0)); k.ring(Vector3.ZERO, .2, .03, Models.BRASS, Vector3(.5, 0, 0))
			"valve": k.gear(Vector3.ZERO, .2, .06, Models.COPPER, Vector3(PI / 2, 0, 0), 6); k.ball(Vector3.ZERO, Vector3.ONE * .09, Color(.5, 1, .6, 0))
			"weapon": k.box(Vector3.ZERO, Vector3(.01, .01, .01), Models.DARK)
			_: k.ball(Vector3.ZERO, Vector3.ONE * .14, Color(1, .8, .3, 0)); k.ring(Vector3.ZERO, .24, .03, Models.BRASS, Vector3(.6, 0, 0))
		m = k.node(Kit.mat_static())
		if kind == "weapon": var g := MeshInstance3D.new(); g.mesh = Models.gun(id); g.material_override = Kit.mat_dyn(5.0); g.scale = Vector3.ONE * 1.6; m.add_child(g)
		add_child(m); t = randf() * 6
	func _process(dt: float) -> void:
		t += dt; m.rotation.y += dt * 2; m.position.y = .45 + sin(t * 2) * .08; var pl = G.world.player
		var ds: float = global_position.distance_to(pl.global_position)
		if pull: global_position = global_position.move_toward(pl.global_position, dt * 16)
		elif ds < 3 and t > .3: global_position = global_position.move_toward(pl.global_position, dt * 5 * (3.5 - ds))
		if ds < 1.3 and pl.alive and take():
			if key != "" and G.mode == "campanha": G.dist(G.world.id).got[key] = true
			queue_free()
	func take() -> bool:
		match kind:
			"money": G.money(n); Snd.play("coin", -6); G.toast.emit("+%d engrenagens" % n)
			"kit", "pilha": 
				if not G.give_item(kind): return false
				Snd.play("ui"); G.toast.emit("+1 %s" % DB.ITEMS[kind].n)
			"ammo":
				if id == "": id = G.s.cw if G.s.cw != "gancho" else "faisca"
				if not G.s.ammo.has(id): G.money(8); return true
				var a := G.give_ammo(id, sub, n)
				if a <= 0: return false
				Snd.play("reload", -4); G.toast.emit("+%d %s" % [a, DB.WEAPONS[id].ammo[sub]])
			"ether": G.ether(n); Snd.play("heal"); G.toast.emit("+%d Éter" % n)
			"weapon": var nw := G.give_weapon(id); Snd.play("done" if nw else "reload"); G.toast.emit(DB.WEAPONS[id].n); if nw: G.world.player.equip(id)
			"valve":
				if G.s.valves.has(id): G.money(80)
				else: G.s.valves.append(id); if G.s.eq.size() < G.s.slots: G.s.eq.append(id)
				Snd.play("done"); G.toast.emit("Válvula: %s" % DB.VALVES[id].n)
			"quest": G.world.mis.got(self); Snd.play("done", -6)
		return true

class Trap extends Node3D:
	var kind := ""
	var dmg := 20.0
	var c := Color.WHITE
	var life := 60.0
	func _ready() -> void: add_to_group("trap"); var k := Kit.new(); k.ring(Vector3.ZERO, .5, .05, Color(c.r, c.g, c.b, 0)); k.ball(Vector3.ZERO, Vector3.ONE * .12, Color(c.r, c.g, c.b, 0)); add_child(k.node(Kit.mat_static()))
	func _physics_process(dt: float) -> void:
		life -= dt; rotation.y += dt * 2
		if life < 0: queue_free(); return
		for e in G.world.foes_near(global_position, 2.2):
			if e.t_charm > 0 or e.hacked or not e.angry: continue
			FX.burst(global_position, c, 3); Snd.at("shock" if kind == "choque" else "fire", global_position)
			for q in G.world.foes_near(global_position, 4):
				q.hurt(dmg, kind if kind in ["choque", "fogo", "gelo"] else "fisico", q.mid(), false, G.world.player)
				match kind:
					"choque": q.t_stun = 3.0 if not q.boss else 0.0
					"gelo": q.freeze(4)
					"vespas": q.t_swarm = 5
					"vortice": if not q.boss and q.id != "colosso": q.t_lift = 3
			queue_free(); return

class Node_ extends StaticBody3D: # nodo que sustenta o escudo de chefes
	var hp := 60.0
	func _ready() -> void:
		add_to_group("nodo"); collision_layer = 4; var k := Kit.new(); k.light = Color(.5, .5, .5); k.cyl(Vector3(0, .5, 0), .35, 1, Models.DARK, .7); k.ball(Vector3(0, 1.4, 0), Vector3.ONE * .38, Color(.3, .85, 1, 0)); k.ring(Vector3(0, 1.4, 0), .55, .05, Models.BRASS, Vector3(.6, 0, 0)); add_child(k.node(Kit.mat_static()))
		var cs := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = .6; s.height = 2; cs.shape = s; cs.position.y = 1; add_child(cs)
	func hurt(d: float, _e: String, p: Vector3, _c: bool, _by, _dot := false) -> void:
		hp -= d; FX.num(p, str(int(d)), Color(.5, .9, 1)); if hp <= 0: FX.burst(global_position + Vector3.UP, Color(.4, .9, 1), 2.5); Snd.at("shock", global_position); remove_from_group("nodo"); queue_free()
