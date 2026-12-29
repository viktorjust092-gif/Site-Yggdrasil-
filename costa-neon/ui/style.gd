class_name UI
## Tema visual compartilhado: ameixa translúcido, rosa e ciano, tipografia Barlow.

const PINK := Color("ff3d8f")
const CYAN := Color("27e0ea")
const GOLD := Color("ffc94d")
const INK := Color(0.075, 0.03, 0.12, 0.86)
const WHITE := Color("fff6ee")
const DIM := Color(1.0, 0.95, 0.95, 0.62)

static var f: Font
static var fb: Font
static var theme: Theme

static func box(c: Color, r := 6, border := Color.TRANSPARENT, bw := 0, pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = pad + 4
	s.content_margin_right = pad + 4
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s

static func init() -> void:
	f = load("res://assets/barlow.woff2")
	fb = load("res://assets/barlow6.woff2")
	theme = Theme.new()
	theme.default_font = f
	theme.default_font_size = 20
	theme.set_font("font", "Button", fb)
	theme.set_font_size("font_size", "Button", 22)
	theme.set_stylebox("normal", "Button", box(Color(0.16, 0.07, 0.24, 0.88), 6, Color(1, 1, 1, 0.08), 1))
	theme.set_stylebox("hover", "Button", box(Color(0.42, 0.10, 0.36, 0.95), 6, PINK, 2))
	theme.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), 6, CYAN, 2))
	theme.set_stylebox("pressed", "Button", box(PINK, 6))
	theme.set_stylebox("hover_pressed", "Button", box(PINK, 6))
	theme.set_stylebox("disabled", "Button", box(Color(0.12, 0.08, 0.15, 0.6), 6))
	for k: String in ["font_color", "font_focus_color", "font_hover_color"]: theme.set_color(k, "Button", WHITE)
	theme.set_color("font_pressed_color", "Button", Color("1c0716"))
	theme.set_color("font_hover_pressed_color", "Button", Color("1c0716"))
	theme.set_color("font_color", "Label", WHITE)
	theme.set_stylebox("panel", "PanelContainer", box(INK, 10, Color(1, 0.4, 0.75, 0.25), 1, 16))
	theme.set_stylebox("slider", "HSlider", box(Color(1, 1, 1, 0.16), 4, Color.TRANSPARENT, 0, 3))
	theme.set_stylebox("grabber_area", "HSlider", box(PINK, 4, Color.TRANSPARENT, 0, 3))
	theme.set_stylebox("grabber_area_highlight", "HSlider", box(PINK.lightened(0.2), 4, Color.TRANSPARENT, 0, 3))
	theme.set_constant("separation", "VBoxContainer", 8)
	theme.set_constant("separation", "HBoxContainer", 10)
	var sb := box(Color(1, 1, 1, 0.06), 5, Color.TRANSPARENT, 0, 1)
	theme.set_stylebox("scroll", "VScrollBar", sb)
	theme.set_stylebox("grabber", "VScrollBar", box(Color(1, 0.35, 0.65, 0.7), 5, Color.TRANSPARENT, 0, 1))
	theme.set_stylebox("grabber_highlight", "VScrollBar", box(PINK, 5, Color.TRANSPARENT, 0, 1))
	theme.set_stylebox("grabber_pressed", "VScrollBar", box(PINK, 5, Color.TRANSPARENT, 0, 1))

static func label(t: String, size := 20, c := WHITE, bold := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	if bold: l.add_theme_font_override("font", fb)
	return l

static func button(t: String, cb: Callable, minw := 0.0) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(minw, 48)
	b.pressed.connect(func() -> void:
		Sfx.ui("click")
		cb.call())
	return b

static func star(ci: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	var v := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + TAU * i / 10.0
		v.append(p + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	ci.draw_colored_polygon(v, c)

## ícone de aeroporto: avião visto de cima, apontando para `ang`
static func plane_icon(ci: CanvasItem, p: Vector2, r: float, ang := 0.0, c := CYAN) -> void:
	ci.draw_circle(p, r * 1.25, Color(0.02, 0.05, 0.10, 0.78))
	var pts := PackedVector2Array()
	for q: Vector2 in [Vector2(0, -1), Vector2(0.16, -0.62), Vector2(0.16, -0.22), Vector2(0.95, 0.26), Vector2(0.95, 0.44), Vector2(0.16, 0.20), Vector2(0.12, 0.62), Vector2(0.36, 0.84), Vector2(0.36, 0.98), Vector2(0, 0.86), Vector2(-0.36, 0.98), Vector2(-0.36, 0.84), Vector2(-0.12, 0.62), Vector2(-0.16, 0.20), Vector2(-0.95, 0.44), Vector2(-0.95, 0.26), Vector2(-0.16, -0.22), Vector2(-0.16, -0.62)]:
		pts.append(p + (q * r).rotated(ang))
	ci.draw_colored_polygon(pts, c)

static func text(ci: CanvasItem, p: Vector2, t: String, size: int, c: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, bold := true) -> void:
	var ft := fb if bold else f
	ci.draw_string_outline(ft, p, t, al, w, size, maxi(4, size / 6), Color(0.05, 0.0, 0.08, 0.75 * c.a))
	ci.draw_string(ft, p, t, al, w, size, c)
