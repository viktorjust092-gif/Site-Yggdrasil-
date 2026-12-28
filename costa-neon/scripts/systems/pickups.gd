class_name Pickups
extends Node3D
## Itens no chão em pool: dinheiro, munição, vida, colete, maleta e colecionáveis.

class It:
	var node: Node3D
	var mesh: MeshInstance3D
	var halo: MeshInstance3D
	var kind := ""
	var amount := 0
	var life := 0.0
	var cb: Callable

const N := 28
var items: Array[It] = []
var meshes := {}

func _ready() -> void:
	meshes.cash = _m([[Vector3.ZERO, Vector3(0.34, 0.12, 0.18), Color(0.18, 0.62, 0.28)], [Vector3.ZERO, Vector3(0.08, 0.13, 0.19), Color(0.9, 0.9, 0.8)]])
	meshes.ammo = _m([[Vector3.ZERO, Vector3(0.34, 0.22, 0.22), Color(0.25, 0.3, 0.16)], [Vector3(0, 0.12, 0), Vector3(0.36, 0.04, 0.24), Color(0.95, 0.72, 0.15)]])
	meshes.health = _m([[Vector3.ZERO, Vector3(0.36, 0.28, 0.16), Color(0.95, 0.95, 0.95)], [Vector3.ZERO, Vector3(0.22, 0.07, 0.18), Color(0.9, 0.1, 0.12)], [Vector3.ZERO, Vector3(0.07, 0.22, 0.18), Color(0.9, 0.1, 0.12)]])
	meshes.armor = _m([[Vector3.ZERO, Vector3(0.36, 0.42, 0.16), Color(0.1, 0.35, 0.8)], [Vector3(0, 0.02, 0), Vector3(0.24, 0.2, 0.2), Color(0.06, 0.12, 0.25)]])
	meshes.case = _m([[Vector3.ZERO, Vector3(0.5, 0.34, 0.14), Color(0.1, 0.08, 0.07)], [Vector3(0, 0.2, 0), Vector3(0.16, 0.05, 0.05), Color(0.8, 0.65, 0.2)]])
	for i in N:
		var it := It.new()
		it.node = Node3D.new()
		it.mesh = MeshInstance3D.new()
		it.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		it.halo = MeshInstance3D.new()
		it.halo.mesh = Props.mesh.bquad
		it.halo.material_override = Mats.m.halo_any
		it.halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		it.halo.scale = Vector3.ONE * 1.3
		it.node.add_child(it.mesh)
		it.node.add_child(it.halo)
		it.node.visible = false
		add_child(it.node)
		items.append(it)

func _m(bs: Array) -> ArrayMesh:
	var b := MB.new()
	for q: Array in bs:
		b.col = q[2]
		b.box(q[0], q[1])
	return b.commit(Mats.m.prop)

func spawn(kind: String, p: Vector3, amount := 0, cb := Callable(), life := 40.0) -> It:
	var best := items[0]
	for it in items:
		if not it.node.visible:
			best = it
			break
		if it.life < best.life and not it.cb.is_valid(): best = it
	best.kind = kind
	best.amount = amount
	best.cb = cb
	best.life = life
	best.mesh.mesh = meshes[kind]
	best.node.visible = true
	best.node.global_position = Vector3(p.x, maxf(p.y, MapData.height(p.x, p.z) + 0.5), p.z)
	var c: Color = {"cash": Color(0.2, 1.0, 0.45), "ammo": Color(1.0, 0.75, 0.2), "health": Color(1.0, 0.3, 0.35), "armor": Color(0.25, 0.6, 1.0), "case": Color(1.0, 0.8, 0.3)}[kind]
	best.halo.set_instance_shader_parameter("glow_color", Color(c.r, c.g, c.b, 0.38))
	return best

func _process(dt: float) -> void:
	var pl: Player = G.player
	var pp := pl.global_position + Vector3.UP * 0.8
	for it in items:
		if not it.node.visible: continue
		it.life -= dt
		it.mesh.rotation.y += dt * 2.2
		it.mesh.position.y = sin(G.time * 3.0 + it.node.position.x) * 0.08
		if it.life <= 0.0:
			it.node.visible = false
			continue
		if not pl.dead and it.node.global_position.distance_squared_to(pp) < (7.0 if pl.vehicle else 2.4): _take(it, pl)

func _take(it: It, pl: Player) -> void:
	it.node.visible = false
	match it.kind:
		"cash": G.add_money(it.amount)
		"ammo":
			pl.weapons.give_ammo(0.34)
			Sfx.ui("pickup")
		"health":
			pl.hp = 100.0
			Sfx.ui("pickup")
		"armor":
			pl.armor = 100.0
			Sfx.ui("pickup")
		"case": Sfx.ui("secret")
	if it.cb.is_valid(): it.cb.call()
