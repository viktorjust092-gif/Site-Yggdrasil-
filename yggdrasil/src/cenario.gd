class_name Cenario
## Objetos de cenario. RAIO = colisao; LUZ = luz propria [cor, altura, tamanho]
const RAIO := {"seca":.45,"folha":.5,"pinheiro":.45,"salgueiro":.55,"cogumelo":.4,"cristal":.7,"coral":.6,"costela":.5,"cacto":.5,"basalto":1.0,"rocha":1.4,"pedra":0.0,"lapide":.4,"cruz":.35,"pilar":.6,"pilarq":.6,"muro":0.0,"arco":0.0,"lanterna":.25,"braseiro":.45,"cerca":0.0,"caixa":.55,"barril":.4,"tenda":1.6,"casa":3.2,"obelisco":.8,"raiz":0.0,"espada":0.0,"estandarte":.2,"arbusto":0.0,"flor":0.0,"cranios":0.0,"velas":0.0,"bau":.6,"altar":.9,"fogueira":.6,"bigorna":.7,"portal":0.0,"carroca":1.1,"estatua":.8,"totem":.5,"banca":1.3,"poco":1.1,"fragmento":0.0,"tronco":7.5,"tita":0.0,"lamina":1.0,"grama":0.0,"sino":.8}
const LUZ := {"lanterna":[Color(1,.62,.25),2.55,1.5],"braseiro":[Color(1,.45,.12),1.45,2.0],"fogueira":[Color(1,.48,.14),.7,2.6],"velas":[Color(1,.70,.35),.35,.9],"cristal":[Color(.75,.45,1),1.3,1.2],"cogumelo":[Color(.2,1,.9),1.9,1.1],"obelisco":[Color(.4,.8,1),2.6,1.5],"portal":[Color(.65,.35,1),1.8,3.2],"altar":[Color(1,.82,.42),1.35,1.5],"fragmento":[Color(1,.85,.5),1.1,1.4],"totem":[Color(1,.6,.2),1.8,1.2],"raiz":[Color(1,.66,.25),1.2,1.6],"flor":[Color(.9,.5,1),.3,.35]}
static func faz(b: Malha, tp: String, sd: int) -> void:
	var r := Modelos.R(sd * 131 + tp.hash() % 7919); var W := Color(.5,.5,.5); var PED := Color(.42,.41,.41); var MAD := Color(.26,.17,.11)
	match tp:
		"seca", "folha", "salgueiro":
			var pts := []; var pil := [[Vector3.ZERO, Vector3(r.randf_range(-.25,.25), 1, r.randf_range(-.25,.25)).normalized(), .30 if tp != "salgueiro" else .38, 0]]; b.m(Color(.23,.17,.14) if tp != "seca" else Color(.20,.17,.17), 16, 0, .95)
			for i in 5: var a := TAU * i / 5.0 + r.randf(); b.tubo(Vector3(0,.35,0), Vector3(cos(a) * .75,-.1,sin(a) * .75), .17, .03, 5, false)
			while pil.size() > 0:
				var e: Array = pil.pop_back(); var o: Vector3 = e[0]; var d: Vector3 = e[1]; var ra: float = e[2]; var nv: int = e[3]; var sg := 3 if nv == 0 else 2
				for k in sg:
					var L := (1.05 if nv == 0 else .72 if nv == 1 else .5); d = (d + Vector3(r.randfn() * .22, .10 if tp != "salgueiro" else .03, r.randfn() * .22)).normalized(); var q := o + d * L; b.tubo(o, q, ra, ra * .82, 8 if nv == 0 else 5, false); o = q; ra *= .82
				if nv < (3 if tp == "seca" else 2):
					var nf := 3 if nv < 1 else 2
					for k in nf: var a := TAU * k / nf + r.randf() * 1.5; var ab := .75 + r.randf() * .35; pil.append([o, (d * cos(ab) + Vector3(cos(a), .15, sin(a)) * sin(ab)).normalized(), ra * .72, nv + 1])
				else: pts.append(o)
			if tp == "folha": for o in pts: b.folhas(o, Vector3(1.0,.72,1.0), 46, .17, r)
			if tp == "salgueiro": for o in pts: b.folhas(o, Vector3(.8,.4,.8), 20, .15, r); for i in 5: var a := r.randf() * TAU; var q: Vector3 = o + Vector3(cos(a) * .6,0,sin(a) * .6); for k in 6: b.folhas(q - Vector3(0,k * .30,0), Vector3(.07,.13,.07), 3, .12, r, 1.6)
		"pinheiro":
			b.m(Color(.20,.14,.11), 16, 0, .95).tubo(Vector3.ZERO, Vector3(0,5.6,0), .24, .03, 7, false); var g := b.pt
			for k in 7: var y := 1.0 + k * .72; var R := 1.75 * (1.0 - k / 7.6); for i in 11: var a := TAU * i / 11.0 + k * .4; var p := Vector3(cos(a),0,sin(a)); var t := p.cross(Vector3.UP); var kk := r.randf_range(.35,.8); b.pt = .5; b.cor = Color(kk,kk,kk); b.tri(Vector3(0,y + .55,0) + p * .05, p * R * r.randf_range(.85,1.1) + t * .36 + Vector3(0,y - .42,0), p * R - t * .36 + Vector3(0,y - .42,0))
			b.pt = g
			for k in 6: var y := 1.45 + k * .72; b.folhas(Vector3(0,y,0), Vector3(1.3 * (1.0 - k / 7.0),.12,1.3 * (1.0 - k / 7.0)), 16, .15, r, .5)
		"cogumelo":
			for k in 3: var h: float = [2.0,1.15,.7][k] * r.randf_range(.85,1.15); var o := [Vector3.ZERO,Vector3(.8,0,.3),Vector3(-.5,0,.65)][k] as Vector3; var R: float = h * .52; b.m(Color(.52,.50,.52), 20, 0, .6).tubo(o, o + Vector3(.1 * h,h,0), .13 * h, .08 * h, 8, false); var c := o + Vector3(.1 * h,h,0); b.m(Color(.12,.30,.42), 9, 0, .35, .05).torno([[R * .3,-.02],[R,-.10 * h],[R * .92,.08 * h],[R * .6,.24 * h],[.0,.32 * h]], 13, c); b.m(Color(.2,.95,.85), 9, 0, .4, .55).torno([[R * .95,-.09 * h],[R * .3,-.01]], 13, c); for i in 6: var a := r.randf() * TAU; b.esf(c + Vector3(cos(a) * R * .6,.20 * h,sin(a) * R * .6), Vector3(.07,.04,.07) * h, 6, 4)
		"cristal":
			b.m(Color(.30,.26,.36), 13, 0, .6).pedra(Vector3(0,.05,0), Vector3(.8,.3,.7), sd)
			for i in 7: var a := r.randf() * TAU; var h := r.randf_range(.7,2.3); b.m(Color(.62,.36,.92).lerp(Color(.35,.65,1), r.randf()), 13, .1, .15, .22).cristal(Vector3(cos(a) * .3,0,sin(a) * .3), Vector3(cos(a) * .35 * h,h,sin(a) * .35 * h), .16 + h * .06, 6)
		"coral":
			for i in 8: var a := r.randf() * TAU; var o := Vector3(cos(a) * .3,0,sin(a) * .3); var d := Vector3(cos(a) * .3,1,sin(a) * .3); b.m(Color(.72,.24,.24).lerp(Color(.85,.55,.25), r.randf()), 14, 0, .7, .03); var q := o + d * r.randf_range(.5,1.1); b.tubo(o, q, .11, .09, 6); for k in 3: var e := q + Vector3(r.randfn() * .3,.5,r.randfn() * .3); b.tubo(q, e, .08, .05, 5); b.esf(e, Vector3.ONE * .075, 6, 4)
		"costela":
			b.m(Color(.72,.66,.55), 20, 0, .65).tubo(Vector3(0,.1,-2.2), Vector3(0,.25,2.2), .16, .20, 7)
			for i in 6: for s in [-1.0,1.0]: var z := -1.8 + i * .72; var h := 1.0 + sin(i / 5.0 * PI) * 1.3; var a := Vector3(0,.2,z); for k in 6: var g := (k + 1) / 6.0 * 2.5; var e := Vector3(s * sin(g) * h * .85,.2 + (1.0 - cos(g)) * h * .62,z + k * .03); b.tubo(a, e, .11 - k * .014, .10 - k * .014, 5, false); a = e
		"cacto":
			b.m(Color(.24,.36,.20), 9, 0, .8).tubo(Vector3.ZERO, Vector3(0,2.0,0), .28, .24, 9); b.esf(Vector3(0,2.0,0), Vector3(.24,.24,.24), 9, 6)
			for s in [-1.0,1.0]: var y := .8 + r.randf() * .5; b.tubo(Vector3(.2 * s,y,0), Vector3(.62 * s,y + .1,0), .15, .15, 7); b.tubo(Vector3(.62 * s,y + .1,0), Vector3(.66 * s,y + .85,0), .16, .14, 7); b.esf(Vector3(.66 * s,y + .85,0), Vector3.ONE * .14, 7, 5)
			b.m(Color(.95,.3,.4), 18, 0, .8, .1); b.cristal(Vector3(0,2.2,0), Vector3(0,.18,0), .09, 5)
		"basalto":
			for i in 9: var a := r.randf() * TAU; var d := sqrt(r.randf()) * 1.0; var h := (1.4 - d) * r.randf_range(1.1,2.4) + .2; b.m(Color(.20,.19,.21) * r.randf_range(.8,1.2), 4, .1, .7).tubo(Vector3(cos(a) * d,-.2,sin(a) * d), Vector3(cos(a) * d,h,sin(a) * d), .34, .33, 6)
		"rocha": b.m(PED * .85, 4, 0, .9).pedra(Vector3(0,.55,0), Vector3(1.5,1.25,1.3), sd, 11, 8, .42); b.pedra(Vector3(1.0,.2,.6), Vector3(.75,.6,.7), sd + 9)
		"pedra": for i in 4: var a := r.randf() * TAU; b.m(PED * r.randf_range(.75,1.1), 4, 0, .9).pedra(Vector3(cos(a) * .4 * i,.06,sin(a) * .4 * i), Vector3(.34,.22,.30) * r.randf_range(.5,1.0), sd * 7 + i, 7, 5)
		"lapide":
			b.t = Transform3D(Basis(Vector3(1,0,.4).normalized(), r.randf_range(-.16,.16)), Vector3.ZERO); b.m(PED, 4, 0, .9)
			if sd % 2 == 0: b.caixa(Vector3(0,.5,0), Vector3(.62,1.0,.16)); b.t = b.t * Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(0,1.0,0)); b.tubo(Vector3(0,-.08,0), Vector3(0,.08,0), .31, .31, 14)
			else: b.lamina([[-.32,0],[.32,0],[.32,1.0],[.16,1.22],[0,1.32],[-.16,1.22],[-.32,1.0]], .20)
			b.t = Transform3D.IDENTITY; b.m(Color(.13,.10,.09), 10, 0, 1).pedra(Vector3(0,.0,.75), Vector3(.42,.16,.75), sd, 8, 5, .15)
		"cruz": b.t = Transform3D(Basis(Vector3(.5,0,1).normalized(), r.randf_range(-.14,.14)), Vector3.ZERO); b.m(PED * .9, 4, 0, .9).caixa(Vector3(0,.95,0), Vector3(.18,1.9,.16)); b.caixa(Vector3(0,1.35,0), Vector3(.85,.17,.15)); b.aro(Vector3(0,1.35,0), .28, .04); b.t = Transform3D.IDENTITY
		"pilar", "pilarq":
			var h := 3.6 if tp == "pilar" else 1.0 + r.randf() * 1.0; b.m(PED * 1.15, 4, 0, .85).caixa(Vector3(0,.15,0), Vector3(1.1,.34,1.1)); b.torno([[.48,.30],[.40,.42],[.36,h * .5],[.35,h]], 12); if tp == "pilar": b.torno([[.35,h - .1],[.50,h + .1],[.52,h + .2]], 12); b.caixa(Vector3(0,h + .3,0), Vector3(1.1,.22,1.1))
			else: b.pedra(Vector3(0,h,0), Vector3(.36,.26,.34), sd, 9, 5); b.t = Transform3D(Basis(Vector3(0,.3,1).normalized(), PI * .5), Vector3(1.6,.34,.5)); b.torno([[.34,0],[.35,1.3]], 12); b.t = Transform3D.IDENTITY
		"muro":
			b.m(PED, 19, 0, .9); var a := [2.4,1.9,2.6,1.2,.7]
			for i in 5: var h: float = a[(i + sd) % 5] * r.randf_range(.8,1.1); b.caixa(Vector3(-2.0 + i * 1.0,h * .5,0), Vector3(1.02,h,.55)); b.m(PED * 1.1, 4).pedra(Vector3(-2.0 + i,h,0), Vector3(.5,.16,.32), sd + i, 7, 4); b.m(PED, 19)
			for i in 4: b.m(PED * .9, 4).pedra(Vector3(r.randf_range(-2.4,2.4),.1,r.randf_range(.5,1.2)), Vector3(.3,.2,.26), sd * 3 + i, 7, 5)
		"arco": b.m(PED * 1.1, 19, 0, .9); for s in [-1.0,1.0]: b.caixa(Vector3(1.7 * s,1.6,0), Vector3(.85,3.2,.9)); b.caixa(Vector3(1.7 * s,3.25,0), Vector3(1.05,.2,1.1))
		"lanterna":
			b.m(Color(.14,.13,.14), 17, .8, .5).tubo(Vector3.ZERO, Vector3(0,2.7,0), .06, .04, 6)
			b.caixa(Vector3(0,.12,0), Vector3(.3,.24,.3), .6, .6)
			b.tubo(Vector3(0,2.65,0), Vector3(.5,2.85,0), .03, .03, 5)
			b.tubo(Vector3(.5,2.85,0), Vector3(.5,2.72,0), .012, .012, 4)
			b.caixa(Vector3(.5,2.74,0), Vector3(.28,.07,.28), .3, .3)
			b.caixa(Vector3(.5,2.30,0), Vector3(.24,.05,.24))
			for i in 4: var a := PI * .25 + i * PI * .5; b.tubo(Vector3(.5 + cos(a) * .15,2.3,sin(a) * .15), Vector3(.5 + cos(a) * .15,2.72,sin(a) * .15), .012, .012, 4)
			b.m(Color(1,.62,.25), 17, 0, .5, 1.6).cristal(Vector3(.5,2.34,0), Vector3(0,.30,0), .075, 5)
		"braseiro":
			b.m(Color(.16,.14,.14), 17, .85, .5).torno([[.10,.0],[.08,.6],[.22,.8],[.46,1.1],[.50,1.16],[.42,1.12]], 10)
			for i in 3: var a := TAU * i / 3.0; b.tubo(Vector3(cos(a) * .42,0,sin(a) * .42), Vector3(cos(a) * .12,.7,sin(a) * .12), .035, .035, 5)
			b.m(Color(1,.40,.08), 8, 0, .9, 1.1).pedra(Vector3(0,1.1,0), Vector3(.40,.14,.40), sd, 9, 5)
			for i in 5: b.m(Color(1,.5,.12), 17, 0, 1, 1.4).cristal(Vector3(r.randf_range(-.2,.2),1.12,r.randf_range(-.2,.2)), Vector3(0,r.randf_range(.25,.6),0), .10, 4)
		"cerca":
			b.m(MAD, 21, 0, .9)
			for i in 4: b.caixa(Vector3(-1.5 + i,.55,0), Vector3(.12,1.1 + r.randf() * .3,.10), .6, 1, Vector2(r.randf_range(-.08,.08),0))
			b.tubo(Vector3(-1.6,.4,.06), Vector3(1.6,.45,.06), .04, .04, 5)
			b.tubo(Vector3(-1.6,.85,.06), Vector3(1.6,.75,.06), .04, .04, 5)
		"caixa": b.m(MAD * 1.3, 21, 0, .85).caixa(Vector3(0,.4,0), Vector3(.8,.8,.8)); b.m(MAD * .8, 21).caixa(Vector3(0,.4,0), Vector3(.86,.12,.86)); b.m(MAD * 1.2, 21).caixa(Vector3(.7,.25,.35), Vector3(.5,.5,.5))
		"barril": b.m(MAD * 1.3, 21, 0, .8).torno([[.0,1.0],[.30,1.0],[.38,.5],[.30,.0]], 11); b.m(Color(.2,.2,.21), 17, .8, .5).torno([[.345,.20],[.36,.28]], 11); b.torno([[.36,.72],[.345,.80]], 11)
		"tenda":
			b.m(Color(.40,.28,.22), 18, 0, .95)
			var H := 2.3
			for s in [-1.0,1.0]: b.quad(Vector3(1.6 * s,0,-1.7), Vector3(0,H,-1.4), Vector3(0,H,1.4), Vector3(1.6 * s,0,1.7))
			b.tri(Vector3(-1.6,0,-1.7), Vector3(0,H,-1.4), Vector3(1.6,0,-1.7), .8)
			b.m(MAD, 21).tubo(Vector3(0,H - .05,-1.7), Vector3(0,H - .05,1.7), .05, .05, 5)
			for s in [-1.0,1.0]: b.tubo(Vector3(1.65 * s,-.05,1.65), Vector3(-.15 * s,H + .25,1.45), .05, .04, 5)
		"casa":
			b.m(PED * 1.1, 19, 0, .9).caixa(Vector3(0,.6,0), Vector3(5.2,1.2,4.2)); b.m(Color(.62,.55,.46), 18, 0, .95).caixa(Vector3(0,2.0,0), Vector3(5.0,1.7,4.0)); b.m(MAD, 21, 0, .85)
			for x in [-2.5,-.9,.9,2.5]: for z in [-2.02,2.02]: b.caixa(Vector3(x,2.0,z), Vector3(.18,1.8,.12))
			for z in [-2.03,2.03]: b.caixa(Vector3(0,2.85,z), Vector3(5.3,.2,.16)); b.caixa(Vector3(0,1.2,z), Vector3(5.3,.18,.16))
			b.m(Color(.62,.55,.46), 18).tri(Vector3(-2.5,2.85,2.0), Vector3(-2.5,2.85,-2.0), Vector3(-2.5,4.9,0)); b.tri(Vector3(2.5,2.85,-2.0), Vector3(2.5,2.85,2.0), Vector3(2.5,4.9,0)); b.m(Color(.24,.15,.15), 21, 0, .9)
			for s in [-1.0,1.0]: b.quad(Vector3(-3.0,2.55,2.6 * s), Vector3(3.0,2.55,2.6 * s), Vector3(3.0,5.05,0), Vector3(-3.0,5.05,0)); b.quad(Vector3(-3.0,2.43,2.6 * s), Vector3(3.0,2.43,2.6 * s), Vector3(3.0,4.92,0), Vector3(-3.0,4.92,0), .4)
			b.tubo(Vector3(-3.05,5.03,0), Vector3(3.05,5.03,0), .10, .10, 6)
			b.m(PED * .9, 19).caixa(Vector3(1.5,4.8,-.7), Vector3(.7,1.7,.7))
			b.m(MAD * .7, 21).caixa(Vector3(0,1.15,2.12), Vector3(1.0,2.1,.12))
			b.m(Color(1,.60,.22), 17, 0, .5, .75)
			for x in [-1.7,1.7]: b.caixa(Vector3(x,2.05,2.03), Vector3(.7,.75,.05))
			b.caixa(Vector3(2.52,2.05,0), Vector3(.05,.75,.8))
		"obelisco":
			b.m(Color(.24,.24,.28), 13, .1, .5).caixa(Vector3(0,.2,0), Vector3(1.6,.4,1.6))
			b.caixa(Vector3(0,2.2,0), Vector3(.95,3.8,.95), .6, .6)
			b.caixa(Vector3(0,4.35,0), Vector3(.57,.5,.57), .02, .02)
			b.m(Color(.35,.75,1), 17, 0, .5, 1.0)
			for i in 4: for s in [-1.0,1.0]: b.caixa(Vector3(0,1.0 + i * .75,s * (.455 - i * .037)), Vector3(.26 - .10 * (i % 2),.09 + .12 * (i % 2),.03))
		"raiz":
			var a := Vector3(-6,-.8,0); b.m(Color(.27,.20,.16), 16, 0, .95)
			for i in 14:
				var k := (i + 1) / 14.0; var e := Vector3(-6 + 12 * k,-.8 + sin(k * PI) * 4.6 + sin(k * 9.0) * .3,sin(k * 5.0) * 1.3); b.tubo(a, e, .95 - .5 * k + .1, .95 - .5 * (k + .07) + .1, 10, false)
				if i % 3 == 1: b.tubo(e, e + Vector3(r.randfn() * .7,1.0,r.randfn() * .9), .20, .02, 5)
				if i % 2 == 0: b.m(Color(1,.62,.22), 16, 0, .6, .8).tubo(a + Vector3(0,.0,.75 - .3 * k), e + Vector3(0,.05,.72 - .3 * k), .05, .05, 4, false); b.m(Color(.27,.20,.16), 16, 0, .95)
				a = e
			for i in 5: b.folhas(Vector3(-3 + i * 1.5,3.2 + r.randf(),r.randfn()), Vector3(.5,.4,.5), 14, .13, r)
		"espada": b.t = Transform3D(Basis(Vector3(1,0,.5).normalized(), PI + r.randf_range(-.3,.3)), Vector3(0,.95,0)); Modelos.arma(b, "montante" if sd % 2 else "espada", Color.WHITE, 0); b.t = Transform3D.IDENTITY
		"estandarte":
			b.m(MAD, 21).tubo(Vector3.ZERO, Vector3(0,3.4,0), .05, .04, 6)
			b.tubo(Vector3(-.55,3.1,0), Vector3(.55,3.1,0), .035, .035, 5)
			var g := b.pt
			b.pt = .0
			b.m(Color(.48,.10,.09), 18, 0, .95)
			for i in 5: b.quad(Vector3(-.5,3.08 - i * .38,.03 * sin(i)), Vector3(.5,3.08 - i * .38,.03 * sin(i)), Vector3(.5 - .1 * (i / 4),2.70 - i * .38,.03 * sin(i + 1)), Vector3(-.5 + .1 * (i / 4),2.70 - i * .38,.03 * sin(i + 1)))
			b.m(Color(.85,.65,.25), 17, .8, .4).aro(Vector3(0,2.2,.05), .22, .025)
			b.pt = g
		"arbusto": b.folhas(Vector3(0,.32,0), Vector3(.62,.42,.62), 64, .13, r)
		"flor": for i in 7: var a := r.randf() * TAU; var d := r.randf() * .55; var o := Vector3(cos(a) * d,0,sin(a) * d); var h := r.randf_range(.22,.5); b.m(Color(.16,.28,.12), 0, 0, .9).tubo(o, o + Vector3(.03,h,0), .012, .010, 3, false); b.m([Color(.95,.45,.85),Color(.98,.90,.70),Color(.55,.65,1)][sd % 3], 18, 0, .7, .16); for k in 5: var g := TAU * k / 5.0; b.tri(o + Vector3(.03,h,0), o + Vector3(.03 + cos(g) * .09,h + .05,sin(g) * .09), o + Vector3(.03 + cos(g + .8) * .09,h + .05,sin(g + .8) * .09))
		"cranios": for i in 7: var a := r.randf() * TAU; var o := Vector3(cos(a) * .4,.12 + (.16 if i > 4 else 0.0),sin(a) * .4) * (Vector3.ONE if i <= 4 else Vector3(.3,1,.3)); b.m(Color(.72,.66,.55) * r.randf_range(.8,1.1), 20, 0, .6).esf(o, Vector3(.13,.14,.15), 8, 6); b.m(Color(.04,.03,.03), 18); for s in [-1,1]: b.esf(o + Vector3(.05 * s,.0,.12), Vector3.ONE * .035, 5, 4)
		"velas": for i in 7: var a := r.randf() * TAU; var h := r.randf_range(.12,.42); var o := Vector3(cos(a),0,sin(a)) * r.randf() * .5; b.m(Color(.82,.76,.62), 20, 0, .5, .03).tubo(o, o + Vector3(0,h,0), .055, .045, 7); b.m(Color(1,.65,.25), 17, 0, 1, 1.8).cristal(o + Vector3(0,h + .02,0), Vector3(0,.12,0), .024, 4)
		"bau":
			b.m(MAD * 1.5, 21, 0, .8).caixa(Vector3(0,.3,0), Vector3(1.1,.6,.7))
			pass
			b.t = Transform3D(Basis(Vector3.BACK, PI * .5), Vector3(0,.6,0))
			b.tubo(Vector3(0,-.55,0), Vector3(0,.55,0), .34, .34, 12)
			b.t = Transform3D.IDENTITY
			b.m(Color(.72,.52,.22), 17, .95, .35)
			for x in [-.42,0.0,.42]: b.caixa(Vector3(x,.32,.36), Vector3(.10,.62,.04)); b.t = Transform3D(Basis(Vector3.BACK, PI * .5), Vector3(x,.6,0)); b.tubo(Vector3(0,-.05,0), Vector3(0,.05,0), .36, .36, 12, false); b.t = Transform3D.IDENTITY
			b.m(Color(1,.8,.35), 17, .5, .3, .5).caixa(Vector3(0,.55,.39), Vector3(.16,.20,.05))
		"altar": b.m(PED * 1.1, 15, 0, .8).caixa(Vector3(0,.12,0), Vector3(2.0,.24,2.0)); b.caixa(Vector3(0,.62,0), Vector3(1.0,.8,1.0), .8, .8); b.caixa(Vector3(0,1.08,0), Vector3(1.25,.16,1.25)); b.m(Color(1,.82,.42), 9, 0, .3, .9).cristal(Vector3(0,1.2,0), Vector3(0,.6,0), .15, 6)
		"fogueira":
			for i in 9: var a := TAU * i / 9.0; b.m(PED * .8, 4).pedra(Vector3(cos(a) * .62,.08,sin(a) * .62), Vector3(.20,.16,.18), sd + i, 7, 5)
			for i in 5: var a := TAU * i / 5.0; b.m(MAD * .6, 16).tubo(Vector3(cos(a) * .5,.05,sin(a) * .5), Vector3(cos(a + 3) * .08,.5,sin(a + 3) * .08), .07, .05, 6)
			for i in 6: b.m(Color(1,.48,.12), 17, 0, 1, 1.5).cristal(Vector3(r.randf_range(-.2,.2),.12,r.randf_range(-.2,.2)), Vector3(r.randf_range(-.08,.08),r.randf_range(.45,.95),0), .13, 4)
		"bigorna": b.m(MAD, 16).tubo(Vector3.ZERO, Vector3(0,.55,0), .36, .33, 10); b.m(Color(.28,.28,.31), 17, .95, .35).caixa(Vector3(0,.62,0), Vector3(.34,.16,.26)); b.caixa(Vector3(0,.80,0), Vector3(.74,.20,.32)); b.cristal(Vector3(.34,.82,0), Vector3(.42,.03,0), .12, 6); b.m(Color(1,.45,.1), 17, .5, .5, .9).caixa(Vector3(-.05,.915,0), Vector3(.40,.03,.05))
		"portal":
			b.m(Color(.26,.25,.32), 13, .1, .6)
			for i in 15: var a := -.5 + (PI + 1.0) * i / 14.0; b.pedra(Vector3(cos(a) * 1.55,1.55 + sin(a) * 1.55,0), Vector3(.30,.34,.32), sd + i, 7, 5, .2)
			b.caixa(Vector3(0,.10,0), Vector3(3.6,.22,1.5))
			b.m(Color(.6,.3,1), 13, 0, .3, .55)
			pass
			b.t = Transform3D(Basis(Vector3.RIGHT, PI * .5), Vector3(0,1.6,0))
			b.tubo(Vector3(0,-.03,0), Vector3(0,.03,0), 1.3, 1.3, 20)
			b.t = Transform3D.IDENTITY
		"carroca":
			b.m(MAD * 1.2, 21, 0, .9).caixa(Vector3(0,.8,0), Vector3(1.3,.12,2.2))
			for s in [-1.0,1.0]: b.caixa(Vector3(.62 * s,1.05,0), Vector3(.08,.45,2.2)); b.aro(Vector3(.78 * s,.5,-.4), .46, .05, Basis(Vector3.UP, PI * .5), 14); for i in 4: var a := i * PI * .25; b.tubo(Vector3(.78 * s,.5 + sin(a) * .44,-.4 + cos(a) * .44), Vector3(.78 * s,.5 - sin(a) * .44,-.4 - cos(a) * .44), .03, .03, 4)
			for s in [-1.0,1.0]: b.tubo(Vector3(.4 * s,.75,1.0), Vector3(.35 * s,.35,2.5), .05, .04, 5)
			b.m(Color(.45,.36,.24), 18, 0, .95).esf(Vector3(.1,1.05,-.3), Vector3(.42,.34,.5), 9, 6)
			b.esf(Vector3(-.2,1.0,.5), Vector3(.34,.3,.38), 9, 6)
		"estatua":
			b.m(PED, 15).caixa(Vector3(0,.4,0), Vector3(1.3,.8,1.3))
			b.t = Transform3D(Basis.from_scale(Vector3.ONE * 1.35), Vector3(0,.8,0))
			var i0 := b.v.size()
			Modelos.humano(b, {c1=PED, c2=PED * .95, pele=PED, traje="manto", elmo="capuz" if sd % 2 else "elmo", capa=PED * .9, g=PED, arma="montante" if sd % 2 == 0 else ""})
			b.t = Transform3D.IDENTITY
			for i in range(i0, b.v.size()): b.w[i] = Vector2(0, 4); b.u[i] = Vector2(0, .9); b.c[i] = Color(PED.r, PED.g, PED.b, 0)
		"totem":
			b.m(MAD, 16).tubo(Vector3.ZERO, Vector3(0,1.7,0), .20, .16, 7)
			for i in 3: b.m([Color(.55,.2,.15),Color(.7,.55,.3),Color(.25,.35,.4)][i], 21).caixa(Vector3(0,.4 + i * .5,0), Vector3(.48 - i * .04,.36,.44 - i * .04), .85, .85)
			b.m(Color(1,.6,.2), 17, 0, .5, 1.2).cristal(Vector3(0,1.7,0), Vector3(0,.4,0), .13, 5)
		"banca":
			b.m(MAD * 1.2, 21, 0, .85).caixa(Vector3(0,.55,.5), Vector3(2.6,1.1,.7))
			for x in [-1.3,1.3]: b.tubo(Vector3(x,0,.8), Vector3(x,2.3,.8), .05, .05, 5); b.tubo(Vector3(x,0,-.8), Vector3(x,2.7,-.8), .05, .05, 5)
			for i in 6: b.m(Color(.50,.13,.11) if i % 2 else Color(.72,.62,.46), 18, 0, .95); var x := -1.45 + i * .483; b.quad(Vector3(x,2.72,-.95), Vector3(x + .483,2.72,-.95), Vector3(x + .483,2.2,1.1), Vector3(x,2.2,1.1))
			b.m(Color(.3,.6,.9), 9, 0, .2, .4)
			for i in 4: b.esf(Vector3(-.9 + i * .6,1.2,.5), Vector3(.09,.13,.09), 7, 5)
		"poco":
			b.m(PED, 19).torno([[.75,.9],[1.05,.9],[1.05,.0]], 14)
			b.torno([[.75,.0],[.75,.9]], 14)
			b.m(Color(.05,.15,.2), 6, 0, .1, .2).torno([[.0,.5],[.76,.5]], 14)
			b.m(MAD, 21)
			for s in [-1.0,1.0]: b.caixa(Vector3(.9 * s,1.5,0), Vector3(.14,1.6,.14))
			b.tubo(Vector3(-.95,2.1,0), Vector3(.95,2.1,0), .07, .07, 6)
			for s in [-1.0,1.0]: b.quad(Vector3(-1.2,2.1,.95 * s), Vector3(1.2,2.1,.95 * s), Vector3(1.2,2.8,0), Vector3(-1.2,2.8,0))
		"fragmento": b.m(Color(1,.84,.45), 9, 0, .25, 1.0).cristal(Vector3(0,.8,0), Vector3(0,.5,0), .15, 6); b.cristal(Vector3(0,.8,0), Vector3(0,-.35,0), .15, 6); b.aro(Vector3(0,.95,0), .38, .018, Basis(Vector3.RIGHT, 1.3), 18)
		"sino":
			b.m(MAD, 21, 0, .85)
			for s in [-1.0,1.0]: b.caixa(Vector3(1.2 * s,1.5,0), Vector3(.2,3.0,.2))
			b.caixa(Vector3(0,3.0,0), Vector3(2.9,.22,.24))
			b.m(Color(.42,.32,.16), 17, .95, .4).torno([[.0,2.8],[.22,2.75],[.36,2.4],[.46,1.8],[.68,1.35],[.62,1.3],[.3,1.9]], 14)
		"tronco":
			b.m(Color(.19,.145,.13), 16, 0, .95); var N := 22; var H := 15; var pr := []
			
			for j in H + 1:
				var l := []; var y := pow(j / float(H), 1.5) * 34.0; var R := 7.0 * pow(1.0 - y / 60.0, 1.5) + 7.5 * exp(-y * .55); for i in N: var a := TAU * i / N; var g := 1.0 + .17 * sin(a * 5.0 + y * .10) + .09 * sin(a * 11.0 - y * .2) + .30 * exp(-y * .45) * sin(a * 7.0); l.append(Vector3(cos(a) * R * g,y - .5,sin(a) * R * g))
				pr.append(l)
			for j in H: for i in N: b.quad(pr[j][(i + 1) % N], pr[j][i], pr[j + 1][i], pr[j + 1][(i + 1) % N], .8 + .25 * r.randf())
			b.m(Color(1,.46,.14), 8, 0, .8, .9)
			for i in 7:
				var a := TAU * i / 7.0 + .3; var q := Vector3.ZERO
				for k in 11:
					var y := .3 + k * 1.6; var R := (7.0 * pow(1.0 - y / 60.0, 1.5) + 7.5 * exp(-y * .55)) * (1.0 + .17 * sin(a * 5.0 + y * .10) + .09 * sin(a * 11.0 - y * .2) + .30 * exp(-y * .45) * sin(a * 7.0)); var e := Vector3(cos(a) * R,y - .5,sin(a) * R); if k > 0: b.tubo(q, e, .20 * (1.0 - k / 13.0), .18 * (1.0 - k / 13.0), 5, false)
					q = e; a += r.randfn() * .07
			b.m(Color(.19,.145,.13), 16, 0, .95)
			for i in 11:
				var a := TAU * i / 11.0; var q := Vector3(cos(a) * 6.5,30 + (i % 3) * 1.5,sin(a) * 6.5) * Vector3(.4,1,.4); var d := Vector3(cos(a),.55,sin(a))
				for k in 6:
					var e := q + d * 3.0; b.tubo(q, e, 1.3 - k * .2, 1.1 - k * .2, 7, false); q = e; d = (d + Vector3(r.randfn() * .4,.12,r.randfn() * .4)).normalized();
					if k > 1: b.tubo(q, q + Vector3(r.randfn(),.8,r.randfn()).normalized() * 4.0, .4, .04, 5, false)
				if i % 2 == 0: b.folhas(q, Vector3(2,1.2,2), 16, .42, r, .3)
		"tita":
			b.m(Color(.66,.60,.50), 20, 0, .7).esf(Vector3(0,1.3,-3.5), Vector3(1.7,1.8,2.0), 14, 10)
			b.m(Color(.03,.02,.03), 18)
			for s in [-1.0,1.0]: b.esf(Vector3(.65 * s,1.5,-1.75), Vector3(.42,.48,.35), 8, 6)
			b.esf(Vector3(0,.95,-1.6), Vector3(.2,.35,.2), 6, 5)
			b.m(Color(.66,.60,.50), 20)
			for i in 8: b.caixa(Vector3(-.7 + i * .2,.2,-1.7), Vector3(.16,.35,.2))
			for i in 5: for s in [-1.0,1.0]: var q := Vector3(.3 * s,.1,.5 + i * 1.3); for k in 6: var g := (k + 1) / 6.0 * 2.3; var e := Vector3(s * (.3 + sin(g) * 3.0),(1.0 - cos(g)) * 1.9,.5 + i * 1.3); b.tubo(q, e, .30 - k * .035, .27 - k * .035, 6, false); q = e
			b.t = Transform3D(Basis(Vector3(.3,0,1).normalized(), 1.45), Vector3(4.5,.4,3)); b.tubo(Vector3(0,-3,0), Vector3(0,2.4,0), .35, .30, 8); b.esf(Vector3(0,2.6,0), Vector3(.5,.4,.45), 8, 6); b.t = Transform3D.IDENTITY
		"lamina":
			b.t = Transform3D(Basis(Vector3(.6,0,1).normalized(), PI + .22) * Basis.from_scale(Vector3.ONE * 5.2), Vector3(0,5.6,0))
			Modelos.arma(b, "montante", Color(1,.6,.25), 4)
			b.t = Transform3D.IDENTITY
			b.m(PED, 4)
			for i in 8: var a := TAU * i / 8.0; b.pedra(Vector3(cos(a) * 1.3,.1,sin(a) * 1.3), Vector3(.5,.45,.4), sd + i)
		"grama":
			for i in 9:
				var a := r.randf() * TAU; var d := r.randf() * .30; var o := Vector3(cos(a) * d,-.03,sin(a) * d); var h := r.randf_range(.22,.52); var f := r.randf() * TAU; var s := Vector3(cos(f),0,sin(f)) * .022; var cv := Vector3(cos(a),0,sin(a)) * h * .42; var g := b.pt; b.pt = 1.0; b.cam = 0.0; var i0 := b.v.size()
				for z in [[o - s,.22],[o + s,.22],[o + cv * .4 + s * .7 + Vector3(0,h * .6,0),.65],[o + cv * .4 - s * .7 + Vector3(0,h * .6,0),.65],[o + cv + Vector3(0,h,0),1.0]]: b.cor = Color(z[1],z[1],z[1]); b.vt(z[0], Vector3(0,1,0))
				b.ix.append_array([i0,i0 + 1,i0 + 2,i0,i0 + 2,i0 + 3,i0 + 3,i0 + 2,i0 + 4]); b.pt = g
