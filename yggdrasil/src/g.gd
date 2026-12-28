extends Node
## Estado do jogador, atributos, progressao ate o nivel 10000, arvore passiva e saves.
const NMAX := 10000; const VAGAS := 6; const BOLSA := 60
const TETO := {"crit":.80,"cdr":.60,"vel":.80,"leech":.14,"esq":.60,"res":.75,"vatq":2.2,"area":1.6,"ctrl":1.0}
const ATR := {"for":["Força","+0,1% de dano, +0,15% de dano físico, +0,1% de armadura"],"des":["Destreza","+0,15% de dano, +0,01% de crítico e esquiva"],"esp":["Espírito","+0,1% de dano, +0,15% de dano elemental, mais espírito"],"vit":["Vitalidade","+0,25% de vida, e regeneração com ela"]}
var S := {}; var st := {}; var vaga := 0; var arvore := []; var op := {"qual":-1,"fps":60,"tela":1,"vs":true,"v":0,"mus":.7,"sfx":.8,"tremor":true,"filtro":0,"auto_at":true,"num":true,"zoom":18.5}
var extra := {}
signal mudou; signal nivel(n: int)
const KS := [["Coração de Vidro",{"dano":.7,"vida":-.35}],["Raiz de Ferro",{"armad":.8,"vida":.5,"vel":-.12}],["Vento sem Dono",{"vel":.3,"esq":.2,"armad":-.4}],["Olho do Corvo",{"crit":.2,"critd":.5,"vatq":-.15}],["Mãos de Mil Anos",{"vatq":.5,"dano":-.15}],["Seiva Eterna",{"regen":6.0,"vida":.3,"leech":-.02}],["Último Suspiro",{"leech":.035,"regen":-.8}],["Mente Aberta",{"cdr":.25,"espreg":1.0,"dano":-.1}],["Pastor de Sombras",{"servo":1.4,"dano":-.25}],["Copa Imensa",{"area":.5,"vatq":-.1}],["Casca Viva",{"espinho":6.0,"armad":.5}],["Fortuna dos Tolos",{"sorte":1.0,"ouro":1.5,"dano":-.1}],["Memória Longa",{"xp":.35}],["Prisma",{"res":.3,"d_arcano":.4,"d_sagrado":.4}],["Tríade Cruel",{"d_fogo":.6,"d_gelo":.6,"d_raio":.6}],["Tríade Fúnebre",{"d_vazio":.6,"d_alma":.6,"d_sangue":.6,"d_veneno":.6}]]
func _ready() -> void:
	randomize(); process_mode = Node.PROCESS_MODE_ALWAYS; _faz_arvore(); var f := FileAccess.open("user://opcoes.json", FileAccess.READ)
	if f: var d = JSON.parse_string(f.get_as_text()); if d is Dictionary: for k in d: if op.has(k): op[k] = d[k]
	# v4: motor grafico novo, a qualidade volta a ser escolhida pelo chip
	if int(op.v) < 4: op.v = 4; op.qual = -1
	if int(op.qual) < 0: op.qual = _perfil()
	_partida()
## Partida segura: cada etapa grava seu nome antes de rodar. Se o jogo cair, a proxima abertura sabe onde foi e desliga so aquilo.
var sem := {}; var quedas := []; var ult_queda := ""; var etapa_at := ""; var min_chao := false
const ESCADA := [["reflexo","ar","brilho"],["sombra","luzes","particulas","filme","ceu"],["texturas","chao","solido","criatura","agua"]]
func _partida() -> void:
	# so no celular: no PC, encerrar o processo a mao nao pode desligar efeitos
	if not (OS.has_feature("mobile") or OS.has_environment("PARTIDA")): return
	var f := FileAccess.open("user://partida.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary and int(d.get("v", 0)) == 4:
			quedas = d.get("quedas", [])
			if d.get("etapa", "") != "": ult_queda = d.etapa; quedas.append(d.etapa)
	var n := 0
	for q in quedas:
		if q.begins_with("mundo") or q.begins_with("reino"):
			for x in ESCADA[mini(n, 2)]: sem[x] = 1
			n += 1; op.qual = 0
		else: sem[q] = 1
	if sem.has("texturas"): for x in ["chao", "solido", "criatura", "agua"]: sem[x] = 1
	min_chao = sem.has("chao"); etapa("")
func etapa(n: String) -> void:
	etapa_at = n; _grava_etapa(n)
func _grava_etapa(n: String) -> void:
	if not (OS.has_feature("mobile") or OS.has_environment("PARTIDA")): return
	var f := FileAccess.open("user://partida.json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({etapa = n, quedas = quedas, v = 4})); f.close()
# saida normal: uma queda de verdade nunca chega aqui
func _exit_tree() -> void: etapa("")
func esquece_quedas() -> void: quedas = []; ult_queda = ""; etapa("")
func _notification(w: int) -> void:
	# sair do jogo pelo botao do celular nao conta como queda
	if w == NOTIFICATION_APPLICATION_PAUSED: _grava_etapa("")
	elif w == NOTIFICATION_APPLICATION_RESUMED: _grava_etapa(etapa_at)
	elif w == NOTIFICATION_WM_CLOSE_REQUEST: etapa("")
func sh(n: String) -> Shader:
	var k := "criatura" if n == "contorno" else "solido" if n == "miudo" else n; var a := n
	if sem.has(k): a = "bicho_min" if k == "criatura" else "nada" if k == "agua" else k + "_min" if k in ["chao", "solido", "filme"] else n
	return load("res://shader/%s.gdshader" % a)
func chip() -> String: return RenderingServer.get_video_adapter_name()
## 0 leve, 1 media, 2 alta, pelo nome do chip grafico
func _perfil() -> int:
	var n := chip().to_lower()
	if not OS.has_feature("mobile"): return 0 if "llvmpipe" in n or "basic render" in n else 1 if "intel" in n and not "arc" in n else 3 if "rtx" in n else 2
	var x := RegEx.create_from_string("(\\d{3,4})").search(n); var k := int(x.get_string(1)) if x else 0
	var mem := int(OS.get_memory_info().get("physical", 0))
	if mem > 0 and mem < 3500000000: return 0
	if "adreno" in n:
		if k >= 830 or k in [730, 732, 735, 740, 750]: return 2
		return 1 if k >= 640 or k == 619 else 0
	if "immortalis" in n: return 2
	if "mali" in n: return 2 if k in [710, 715, 720, 725, 925] else 1 if k in [57, 68, 76, 77, 78, 610, 615] else 0
	if "xclipse" in n: return 2 if k >= 920 else 1
	return 1
func grava_op() -> void: var f := FileAccess.open("user://opcoes.json", FileAccess.WRITE); if f: f.store_string(JSON.stringify(op))
func _faz_arvore() -> void:
	var tm := [["dano","d_fisico","critd"],["armad","vida","espinho"],["vel","esq","vatq"],["crit","critd","vatq"],["regen","vida","leech"],["esp","espreg","cdr"],["servo","area","d_alma"],["sorte","ouro","xp"]]; var r := Modelos.R(77); arvore.append({x = 0.0, y = 0.0, p = -1, k = "dano", v = .05, n = "Semente", g = 1})
	for b in 8:
		var a := -PI * .5 + TAU * b / 8.0; var pa := 0; var ps := Vector2.ZERO
		for i in 9:
			a += r.randf_range(-.16, .16); ps += Vector2(cos(a), sin(a)) * (1.0 + (.4 if i == 0 else 0.0)); var k: String = tm[b][i % 3]; var g := 2 if i % 3 == 2 else 1; arvore.append({x = ps.x, y = ps.y, p = pa, k = k, v = Itens.AFX[k][1] * (1.6 if g == 2 else .7) * (1 + i * .12), g = g}); pa = arvore.size() - 1
			if i in [2, 4, 6]:
				var sd := 1.0 if i % 4 == 0 else -1.0; var q := ps; var pb := pa; var ab := a + sd * .85
				for j in 3: q += Vector2(cos(ab), sin(ab)) * .85; ab -= sd * .18; var k2: String = tm[(b + 3 + j) % 8][(i + j) % 3]; arvore.append({x = q.x, y = q.y, p = pb, k = k2, v = Itens.AFX[k2][1] * (.8 + .5 * j), g = 1 + int(j == 2)}); pb = arvore.size() - 1
				if i == 4: q += Vector2(cos(ab), sin(ab)) * 1.1; arvore.append({x = q.x, y = q.y, p = pb, ks = b * 2, n = KS[b * 2][0], g = 3})
		ps += Vector2(cos(a), sin(a)) * 1.2; arvore.append({x = ps.x, y = ps.y, p = pa, ks = b * 2 + 1, n = KS[b * 2 + 1][0], g = 3})
func novo(nome: String, c: int) -> void:
	S = {nome = nome, c1 = c, c2 = -1, nv = 1, xp = 0.0, pa = 0, ph = 1, at = {"for":5,"des":5,"esp":5,"vit":5}, hb = {}, ru = {}, ps = {}, barra = [], eq = {}, inv = [], ouro = 50.0, po = 5, ato = 0, passo = 0, prog = 0, feitos = {}, mem = [], arv = [0], parv = 1, pos = [0.0, 0.0], tempo = 0.0, mortes = 0, abates = 0, contrato = {}, fenda = 1, livre = 1, vistos = [0], final = ""}
	S.hb["%d:0" % c] = 1; S.barra = ["%d:0" % c, "", "", "", "", ""]; var a := Itens.gera(1, 1, "arma", Classes.C[c].armas[0]); S.eq["arma"] = a; S.eq["peito"] = Itens.gera(1, 0, "peito"); calc()
func arq(v: int) -> String: return "user://save%d.json" % v
func salva() -> void:
	if S.is_empty(): return
	var f := FileAccess.open(arq(vaga) + ".tmp", FileAccess.WRITE); if f: f.store_string(JSON.stringify(S)); f.close(); DirAccess.rename_absolute(arq(vaga) + ".tmp", arq(vaga))
func le(v: int) -> Dictionary:
	if not FileAccess.file_exists(arq(v)): return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(arq(v))); return d if d is Dictionary and d.has("nv") else {}
func carrega(v: int) -> bool:
	var d := le(v); if d.is_empty(): return false
	vaga = v; S = d; for k in ["c1","c2","nv","pa","ph","po","ato","passo","prog","parv","mortes","abates","fenda","livre"]: S[k] = int(S[k])
	for k in S.at: S.at[k] = int(S.at[k])
	for g in ["hb","ps"]: for k in S[g]: S[g][k] = int(S[g][k])
	S.arv = S.arv.map(func(x): return int(x)); S.vistos = S.vistos.map(func(x): return int(x)); S.mem = S.mem.map(func(x): return int(x)); for i in S.inv: _fixa(i)
	for i in S.eq.values(): _fixa(i)
	calc(); return true
func _fixa(i: Dictionary) -> void: for k in ["l","r","sd","up"]: i[k] = int(i[k])
func apaga(v: int) -> void: if FileAccess.file_exists(arq(v)): DirAccess.remove_absolute(arq(v))
# ---- progressao: cerca de um milhao de abates ate o nivel 10000
static func xp_monstro(l: float) -> float: return 10.0 * pow(1.0 + l * .1, 1.5)
static func xp_nivel(l: float) -> float: return xp_monstro(l) * (6.0 + pow(l - 1.0, .55))
static func vida_monstro(l: float) -> float: return 36.0 * Itens.curva(l) * (1.0 + .0035 * l) * (1.0 + .0017 * l) * (1.0 + .0040 * l) * pow(1.0 + .24 * log(1.0 + l / 40.0), 1.2) * (1.0 + .35 * log(1.0 + l / 60.0))
static func dano_monstro(l: float) -> float: return 26.0 * pow(1.0 + .1 * l, 1.25) * (1.0 + .0042 * l) * (1.0 + .2 * log(1.0 + l / 40.0))
func ganha_xp(x: float) -> void:
	if S.nv >= NMAX: return
	S.xp += x * (1.0 + st.get("xp", 0.0)); var sub := 0
	while S.nv < NMAX and S.xp >= xp_nivel(S.nv) and sub < 200: S.xp -= xp_nivel(S.nv); S.nv += 1; S.pa += 5; S.ph += 1; sub += 1; S.parv += 1 if S.nv % 5 == 0 and S.nv <= 700 else 0
	if S.nv >= NMAX: S.xp = 0.0
	if sub > 0: calc(); nivel.emit(S.nv)
func classes() -> Array: return [S.c1] if S.c2 < 0 else [S.c1, S.c2]
func nome_classe() -> String: return Classes.C[S.c1].n if S.c2 < 0 else Classes.fusao(S.c1, S.c2)
func rk(id: String) -> int: return S.hb.get(id, 0)
static func hab(id: String) -> Array: var a := id.split(":"); return Classes.C[int(a[0])].h[int(a[1])]
static func hab_el(id: String) -> String: var h := hab(id); return h[5].get("el", Classes.C[int(id.split(":")[0])].el)
func tem(pw: String) -> bool: return st.pw.has(pw)
func calc() -> void:
	var b := {}; for k in Itens.AFX: b[k] = 0.0
	b.ctrl = 0.0; b.espmorte = 0.0; var pw := {}; var ar := 0.0; var da := 8.0; var tw := "espada"
	for s in S.eq:
		var i: Dictionary = S.eq[s]; ar += Itens.armadura(i); for k in i.af: b[k] += Itens.valor(i, k)
		if s == "arma": da = Itens.dano(i); tw = i.t
		for q in ["pw", "pw2"]: if i.has(q): pw[i[q]] = true
	for id in S.ps: var a: PackedStringArray = id.split(":"); var p: Array = Classes.C[int(a[0])].p[int(a[1])]; b[p[1]] += p[2] * S.ps[id]
	for n in S.arv:
		var o: Dictionary = arvore[n]
		if o.has("ks"): for k in KS[o.ks][1]: b[k] += KS[o.ks][1][k]
		else: b[o.k] += o.v * (1.0 + S.nv * .0008 if not TETO.has(o.k) else 1.0)
	for k in extra:
		if b.has(k): b[k] += extra[k]
	if pw.has("vasto"): b.area += .45
	if pw.has("vampiro"): b.leech += .04
	if pw.has("legiao"): b.servo += .5
	if tw in Classes.C[S.c1].armas or (S.c2 >= 0 and tw in Classes.C[S.c2].armas): b.dano += .2
	b.crit += .05 + Itens.ARMAS[tw].get("crit", 0.0) + S.at.des * .0001; b.esq += S.at.des * .0001; b.critd += .5
	for k in TETO: b[k] = TETO[k] * (1.0 - exp(-b[k] / TETO[k])) if b[k] > 0 else b[k]
	var L: float = S.nv; b.hpmax = 110.0 * pow(1.0 + .1 * L, 1.25) * maxf(.2, 1.0 + b.vida) * (1.0 + S.at.vit * .0025); b.espmax = (100.0 + 20.0 * b.esp) * (1.0 + S.at.esp * .0004); b.arm = ar * maxf(.1, 1.0 + b.armad) * (1.0 + S.at.for * .001); b.reg = b.hpmax * .008 * maxf(.1, 1.0 + b.regen); b.ereg = 13.0 * (1.0 + b.espreg * .35)
	b.base = da * (1.0 + S.at.for * .001 + S.at.des * .0015 + S.at.esp * .001) * maxf(.2, 1.0 + b.dano); b.elm = 1.0 + S.at.esp * .0015; b.tw = tw; b.pw = pw; st = b; mudou.emit()
func mult_el(el: String) -> float: return (1.0 + st.get("d_" + el, 0.0)) * (st.elm if el != "fisico" else 1.0 + S.at.for * .0015)
func dps() -> float: var w: Dictionary = Itens.ARMAS[st.tw]; return st.base * w.v * (1.0 + st.vatq) * (1.0 + st.crit * st.critd) * w.get("n_", 1)
func mitiga(l: float) -> float: var k := 27.0 * Itens.curva(l); return minf(.82, st.arm / (st.arm + k))
func nivel_reino(b: int) -> int: var f: Array = MD.NIV[b]; return clampi(S.nv, f[0], f[1])
func equipa(it: Dictionary) -> void:
	var s: String = it.s; if s == "anel": s = "anel1" if not S.eq.has("anel1") or (S.eq.has("anel2") and Itens.poder(S.eq.anel1) < Itens.poder(S.eq.anel2)) else "anel2"
	S.inv.erase(it); if S.eq.has(s): S.inv.append(S.eq[s])
	S.eq[s] = it; calc()
func compara(it: Dictionary) -> float:
	var s: String = it.s; var v := INF; for q in (["anel1","anel2"] if s == "anel" else [s]): v = minf(v, Itens.poder(S.eq[q]) if S.eq.has(q) else 0.0)
	return Itens.poder(it) / v - 1.0 if v > 0 else 9.99
