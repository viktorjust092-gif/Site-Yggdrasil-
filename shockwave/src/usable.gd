class_name Usable extends Node3D
## Tudo que se aciona: lojas, bancadas, dispositivos, diarios, caixas, bonde...
var kind := "caixa"
var data := {}
var active := true
var eye_h := 1.2
var glow: MeshInstance3D
var need := ""            # elemento exigido: choque, fogo, gelo
var on_use := Callable()
var t := 0.0
var busy := false
const NAMES := {"loja":"Mascate Automático", "tear":"Tear de Éter", "bancada":"Bancada de Armas", "medico":"Posto de Reparo", "resson":"Ressonador", "bonde":"Bonde da Linha", "quadro":"Quadro de Contratos", "diario":"Diário gravado", "caixa":"Vasculhar", "cofre":"Cofre", "eco":"Sino partido", "npc":"Conversar", "valvulas":"Mostruário de Válvulas", "chave":"Fechadura do cofre"}
func _ready() -> void:
	add_to_group("use"); var k := Kit.new(); k.soft = true; k.light = G.world.dist.light_at(global_position) + Color(.12, .12, .12); var e := Color(.35, .95, 1, 0); var w := Color(1, .75, .35, 0); var wd := Color(.34, .22, .14); var s := Vector3(1.3, 2.2, .8)
	match kind:
		"loja":
			k.box(Vector3(0, 1.15, 0), Vector3(1.5, 2.3, .8), Color(.55, .16, .13)); k.box(Vector3(0, 1.45, -.41), Vector3(1.1, .85, .04), Color(1, .8, .45, .12)); k.gear(Vector3(0, 2.6, 0), .55, .16, Models.BRASS, Vector3(PI / 2, 0, 0), 12); k.box(Vector3(0, .6, -.42), Vector3(.7, .24, .06), Models.DARK); k.box(Vector3(0, 2.15, -.43), Vector3(1.3, .08, .04), e)
			for i in 6: k.cyl(Vector3(-.36 + (i % 3) * .36, 1.25 + (i / 3) * .4, -.46), .07, .2, Color.from_hsv(i * .16, .6, .7), .6)
			for q in [-.78, .78]: k.cyl(Vector3(q, 1.2, -.3), .07, 2.4, Models.BRASS)
		"tear":
			k.box(Vector3(0, .5, 0), Vector3(1.4, 1, .8), Models.DARK); k.ring(Vector3(0, 1.75, 0), .75, .09, Models.BRASS, Vector3(PI / 2, 0, 0)); k.ball(Vector3(0, 1.75, 0), Vector3(.34, .34, .34), Color(.7, .45, 1, 0))
			for i in 8: k.box(Vector3(cos(i * TAU / 8) * .5, 1.75 + sin(i * TAU / 8) * .5, 0), Vector3(.5, .015, .015), Color(.8, .65, 1, 0), Vector3(0, 0, i * TAU / 8))
		"bancada", "valvulas":
			k.box(Vector3(0, .9, 0), Vector3(2.0, .12, .85), wd); k.box(Vector3(0, .42, .1), Vector3(1.8, .84, .5), Models.DARK); k.box(Vector3(0, 1.75, .35), Vector3(2.0, 1.3, .06), wd); k.cyl(Vector3(.7, 1.2, 0), .05, .6, Models.BRASS); k.ball(Vector3(.7, 1.55, -.1), Vector3.ONE * .11, w)
			if kind == "bancada": k.gear(Vector3(-.4, 1.8, .25), .35, .08, Models.BRASS, Vector3(PI / 2, 0, 0)); k.box(Vector3(.1, 1.05, -.1), Vector3(.6, .14, .2), Models.STEEL)
			else: for i in 8: k.gear(Vector3(-.75 + (i % 4) * .4, 1.5 + (i / 4) * .45, .28), .15, .06, [Models.BRASS, Models.COPPER, Models.STEEL][i % 3], Vector3(PI / 2, 0, 0), 6)
		"medico": k.box(Vector3(0, 1.2, .1), Vector3(1, 1.6, .5), Color(.72, .7, .62)); k.box(Vector3(0, 1.5, -.17), Vector3(.5, .13, .04), Color(1, .25, .2, 0)); k.box(Vector3(0, 1.5, -.17), Vector3(.13, .5, .04), Color(1, .25, .2, 0)); k.cyl(Vector3(-.3, .8, -.22), .08, .5, Color(1, .3, .25, .1)); k.cyl(Vector3(.3, .8, -.22), .08, .5, Color(1, .3, .25, .1)); k.ring(Vector3(0, 1.5, -.16), .38, .05, Models.BRASS, Vector3(PI / 2, 0, 0))
		"resson":
			k.cyl(Vector3(0, .12, 0), .9, .24, Models.DARK, .9, Vector3.ZERO, 12); k.cyl(Vector3(0, 2.75, 0), .8, .3, Models.COPPER, .5, Vector3.ZERO, 12)
			for i in 4: k.cyl(Vector3(cos(i * PI / 2 + .78) * .75, 1.4, sin(i * PI / 2 + .78) * .75), .05, 2.6, Models.BRASS)
			for i in 5: k.ring(Vector3(0, .5 + i * .45, 0), .6, .025, e)
			s = Vector3(1.5, .3, 1.5)
		"bonde":
			k.box(Vector3(0, 1.3, .1), Vector3(2.4, 2.3, 1.1), Color(.16, .36, .36)); k.box(Vector3(0, 1.75, -.46), Vector3(2.0, .75, .04), Color(1, .85, .5, .1)); k.box(Vector3(0, .85, -.47), Vector3(2.42, .1, .04), Models.BRASS); k.cyl(Vector3(0, .75, -.5), .2, .1, w, 1, Vector3(PI / 2, 0, 0)); k.box(Vector3(0, 2.55, .1), Vector3(2.6, .14, 1.3), Models.DARK)
			for q in [-.7, .7]: k.cyl(Vector3(q, .2, -.3), .26, .14, Models.STEEL, 1, Vector3(PI / 2, 0, 0))
			s = Vector3(2.4, 2.6, 1.2)
		"quadro":
			k.box(Vector3(0, 1.5, .2), Vector3(2.0, 1.3, .08), wd); k.box(Vector3(0, 2.2, .2), Vector3(2.1, .08, .12), Models.BRASS)
			for i in 6: k.box(Vector3(-.65 + (i % 3) * .62, 1.25 + (i / 3) * .52, .14), Vector3(.42, .4, .02), Color(.82, .77, .62), Vector3(0, 0, sin(i * 5.0) * .1))
			for q in [-.9, .9]: k.cyl(Vector3(q, .75, .25), .04, 1.5, Models.DARK)
			s = Vector3(2, 2, .4)
		"diario": k.cyl(Vector3(0, .4, 0), .24, .8, Models.DARK, .7); k.box(Vector3(0, .92, 0), Vector3(.42, .22, .32), Models.COPPER); k.cyl(Vector3(.1, 1.14, 0), .11, .24, Models.BRASS, 2.0, Vector3(.4, 0, -.3)); k.ball(Vector3(-.12, 1.07, -.1), Vector3.ONE * .04, w); s = Vector3(.5, 1, .5); eye_h = .9
		"caixa": k.box(Vector3(0, .35, 0), Vector3(1.0, .7, .65), wd); k.box(Vector3(0, .74, 0), Vector3(1.04, .1, .7), Models.BRASS); k.box(Vector3(0, .5, -.34), Vector3(.18, .2, .04), Models.COPPER); k.ball(Vector3(0, .5, -.37), Vector3.ONE * .035, w); s = Vector3(1, .8, .7); eye_h = .6
		"cofre": k.box(Vector3(0, .65, 0), Vector3(1.1, 1.3, .9), Color(.3, .32, .34, .6)); k.cyl(Vector3(0, .7, -.46), .28, .08, Models.BRASS, 1, Vector3(PI / 2, 0, 0)); k.gear(Vector3(0, .7, -.52), .2, .05, Models.STEEL, Vector3(PI / 2, 0, 0), 5); k.box(Vector3(0, 1.15, -.46), Vector3(.5, .05, .03), Color(1, .85, .3, 0)); s = Vector3(1.1, 1.3, .9); eye_h = .8
		"chave": k.box(Vector3(0, 1.3, 0), Vector3(.5, .7, .14), Models.DARK); k.gear(Vector3(0, 1.4, -.1), .16, .04, Models.BRASS, Vector3(PI / 2, 0, 0), 7); k.box(Vector3(0, 1.1, -.08), Vector3(.3, .05, .02), Color(1, .85, .3, 0)); s = Vector3.ZERO
		"eco": k.cyl(Vector3(0, .5, 0), .45, .8, Models.COPPER, .5, Vector3(1.2, 0, .3)); k.ball(Vector3(0, .9, 0), Vector3(.3, .5, .3), Color(.6, 1, .95, 0)); s = Vector3.ZERO; eye_h = .8
		"npc":
			var m = Models.creature("npc_" + data.get("who", "I"), {col = data.get("col", Color(.3, .4, .42)), head = data.get("head", 1), arm = "nada"}, Color(.5, 1, .9)); m.root.rotation.y = 0; m.mat.set_shader_parameter("amb", Vector3.ONE * .45); add_child(m.root); m.parts.armL.rotation.x = .3; m.parts.armR.rotation.x = .5; s = Vector3(.8, 1.8, .8)
		_:
			var c: Color = {"choque": Color(.3, .85, 1, 0), "fogo": Color(1, .45, .1, 0), "gelo": Color(.75, .97, 1, 0)}.get(need, w)
			k.box(Vector3(0, .7, 0), Vector3(1.1, 1.4, .7), Color(.34, .3, .26, .7)); k.gear(Vector3(0, 1.75, 0), .5, .14, Models.BRASS, Vector3(PI / 2, 0, 0), 11); k.cyl(Vector3(0, 1.0, -.38), .2, .08, c, 1, Vector3(PI / 2, 0, 0)); k.ring(Vector3(0, 1.0, -.38), .26, .05, Models.COPPER, Vector3(PI / 2, 0, 0))
			for q in [-.5, .5]: k.cyl(Vector3(q, 1.1, 0), .07, 2.2, Models.COPPER); k.ball(Vector3(q, 2.25, 0), Vector3.ONE * .12, c)
	add_child(k.node(Kit.mat_static()))
	if s != Vector3.ZERO:
		var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; var cs := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; cs.shape = x; cs.position.y = s.y / 2; b.add_child(cs); add_child(b)
	if kind in ["loja", "tear", "bonde", "resson", "bancada"]:
		var l := Label3D.new(); l.text = {"loja":"MASCATE", "tear":"ÉTER", "bonde":"LINHA", "resson":"RESSONADOR", "bancada":"OFICINA"}[kind]; l.font = load("res://assets/font/smythe.woff2"); l.font_size = 80; l.pixel_size = .004; l.position = Vector3(0, 3.05 if kind != "bancada" else 2.65, -.2); l.rotation.y = PI; l.modulate = Color(.6, 1, .95); l.outline_modulate = Color(.1, .6, .6, .4); l.visibility_range_end = 40; add_child(l)
func label() -> String:
	if need != "": return "%s — use %s" % [data.get("n", "Dispositivo"), {"choque":"Arco", "fogo":"Brasa", "gelo":"Geada"}[need]]
	return data.get("n", NAMES.get(kind, "Usar"))
func use(p) -> void:
	if not active or busy: return
	if need != "":
		var pw: String = {"choque":"arco", "fogo":"brasa", "gelo":"geada"}[need]
		if not G.s.p.has(pw): G.toast.emit("Você ainda não tem %s" % DB.POWERS[pw].n); return
		G.s.cp = pw; p.look = Vector2.ZERO; p.cast(false); return
	if on_use.is_valid(): on_use.call(self); return
	G.world.use(self)
func element(el: String) -> void:
	if need != "" and el == need and active and on_use.is_valid(): on_use.call(self)
