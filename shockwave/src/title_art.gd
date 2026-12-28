extends Control
## Fundo do titulo: a cratera de Aurion e o raio parado no tempo.
var t := 0.0
func _process(dt: float) -> void: t += dt; queue_redraw()
func _draw() -> void:
	var S := size
	for i in 40: var k := i / 40.0; draw_rect(Rect2(0, S.y * k, S.x, S.y / 40 + 1), Color(.02, .05, .08).lerp(Color(.10, .27, .31), pow(k, 1.6)))
	var cx := S.x * .72; var rng := RandomNumberGenerator.new(); rng.seed = 7
	for r in 9: draw_circle(Vector2(cx, S.y * .1), 90 + r * 60 + sin(t + r) * 8, Color(.3, .9, .95, .028))
	var p := Vector2(cx, -10); var P := PackedVector2Array([p])
	while p.y < S.y * .8: p += Vector2(rng.randf_range(-46, 46), rng.randf_range(26, 60)); P.append(p)
	var f := .75 + .25 * sin(t * 7) * sin(t * 2.3); for q in [[26, .07], [12, .18], [4, .95]]: draw_polyline(P, Color(.62, 1, .98, q[1] * f), q[0])
	for layer in 3: # tres aneis da cidade
		rng.seed = 40 + layer; var base := S.y * (.62 + layer * .15); var x := -20.0; var c := Color(.07, .16, .18).lerp(Color(.015, .03, .04), layer / 2.0)
		while x < S.x + 40:
			var w := rng.randf_range(34, 92); var h := rng.randf_range(40, 190) * (.6 + absf(x - cx) / S.x); draw_rect(Rect2(x, base - h, w, S.y), c)
			if rng.randf() < .4: draw_colored_polygon(PackedVector2Array([Vector2(x, base - h), Vector2(x + w / 2, base - h - w * .6), Vector2(x + w, base - h)]), c)
			else: draw_rect(Rect2(x + w * .3, base - h - 26, 7, 28), c)
			for wy in int(h / 24): for wx in int(w / 18): if rng.randf() < .3: draw_rect(Rect2(x + 7 + wx * 18, base - h + 10 + wy * 24, 7, 11), (Color(1, .72, .36) if rng.randf() < .75 else Color(.4, .95, .95)) * Color(1, 1, 1, .35 + layer * .2 + .1 * sin(t * 2 + x + wy)))
			x += w + rng.randf_range(-4, 12)
	var g := Vector2(S.x - 70, S.y - 30); draw_set_transform(g, t * .12); for i in 16: var a := TAU * i / 16; draw_colored_polygon(PackedVector2Array([Vector2.from_angle(a - .13) * 170, Vector2.from_angle(a - .08) * 205, Vector2.from_angle(a + .08) * 205, Vector2.from_angle(a + .13) * 170]), Color(.36, .24, .13)); 
	draw_arc(Vector2.ZERO, 150, 0, TAU, 60, Color(.42, .28, .15), 44); draw_arc(Vector2.ZERO, 112, 0, TAU, 60, Color(.2, .13, .08), 6); draw_set_transform(Vector2.ZERO)
