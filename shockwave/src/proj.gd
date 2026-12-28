class_name Proj extends Node3D
## Projetil simples: esfera emissiva, raio por quadro.
var vel := Vector3.ZERO
var dmg := 10.0
var el := "fisico"
var foe := true          # true = fere o jogador
var grav := 0.0
var blast := 0.0
var life := 6.0
var src: Node
var bounce := 0
var col := Color(1, .6, .2)
var stick := false
var homing := 0.0
var rad := .12
static func shoot(w: Node3D, p: Vector3, v: Vector3, o: Dictionary) -> Proj:
	var q := Proj.new(); q.vel = v
	for k in o: q.set(k, o[k])
	w.add_child(q); q.global_position = p; return q
func _ready() -> void:
	add_to_group("proj"); var m := MeshInstance3D.new(); var k := Kit.new(); k.ball(Vector3.ZERO, Vector3.ONE * rad, Color(col.r, col.g, col.b, 0))
	if stick: k.cyl(Vector3(0, 0, .3), .02, .7, Models.STEEL, 1, Vector3(PI / 2, 0, 0))
	m.mesh = k.mesh(Kit.mat_static()); add_child(m)
func _physics_process(dt: float) -> void:
	life -= dt
	if life <= 0: _end(global_position, null); return
	vel.y -= grav * dt
	var w = G.world
	if homing > 0 and is_instance_valid(w.player): vel = vel.lerp((w.player.eye() - global_position).normalized() * vel.length(), homing * dt)
	var a := global_position; var b := a + vel * dt
	if foe and w.player.dome > 0 and b.distance_to(w.player.eye()) < 1.9:
		w.player.absorb(self); queue_free(); return
	var q := PhysicsRayQueryParameters3D.create(a, b, 1 | 8 | (2 if foe else 4)); 
	if is_instance_valid(src) and src is CollisionObject3D: q.exclude = [src.get_rid()]
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h:
		if h.collider.has_method("hurt") or h.collider == w.player: _end(h.position, h.collider)
		elif bounce > 0: bounce -= 1; vel = vel.bounce(h.normal) * .5; global_position = h.position + h.normal * .1; life = minf(life, .8)
		else: _end(h.position, null)
		return
	# corpo de inimigo encantado x outros
	global_position = b
	if vel.length() > .1 and absf(vel.normalized().y) < .99: look_at(b + vel)
func _end(p: Vector3, hit) -> void:
	set_physics_process(false); queue_free()
	if blast > 0: G.world.explode(p, blast, dmg, el, foe, src); return
	FX.burst(p, col, .4, .15)
	if hit == G.world.player: G.world.player.damage(dmg, el, src)
	elif hit and hit.has_method("hurt"): hit.hurt(dmg, el, p, false, src)
	if stick and not foe: G.world.drop_ammo(p, "arpao", 0, 1)
