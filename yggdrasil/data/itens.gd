class_name Itens
## 20 tipos de arma, equipamentos, afixos e poderes lendarios.
const ARMAS := {
	"espada": {n="Espada", modo="arco", r=2.7, a=1.9, v=1.6, m=1.0, an=1, snd="corte"}, "montante": {n="Montante", modo="arco", r=3.5, a=2.4, v=1.0, m=1.75, an=2, snd="corte2"},
	"machado": {n="Machado", modo="arco", r=2.6, a=1.8, v=1.4, m=1.15, an=1, snd="corte"}, "machados": {n="Machado de Guerra", modo="arco", r=3.3, a=2.6, v=.95, m=1.85, an=2, snd="corte2"},
	"foice": {n="Foice", modo="arco", r=4.0, a=3.1, v=.95, m=1.6, an=1, snd="corte2"}, "martelo": {n="Martelo", modo="arco", r=2.9, a=2.0, v=1.0, m=1.7, an=2, k=5.0, snd="corte2"},
	"lanca": {n="Lança", modo="arco", r=4.4, a=.7, v=1.4, m=1.25, an=3, snd="corte"}, "adagas": {n="Adagas", modo="arco", r=2.2, a=1.6, v=2.6, m=.62, an=1, crit=.10, snd="corte"},
	"manoplas": {n="Manoplas", modo="arco", r=2.1, a=1.7, v=2.5, m=.66, an=3, k=2.0, snd="corte"}, "chicote": {n="Chicote", modo="arco", r=5.4, a=1.0, v=1.3, m=1.05, an=1, snd="corte2"},
	"arco": {n="Arco", modo="proj", r=17.0, sp=28.0, v=1.5, m=1.05, an=4, pr="flecha", snd="arco"}, "besta": {n="Besta", modo="proj", r=18.0, sp=34.0, v=1.0, m=1.6, an=4, pr="flecha", pi=2, snd="arco"},
	"pistolas": {n="Pistolas", modo="proj", r=15.0, sp=38.0, v=2.6, m=.6, an=4, pr="bala", snd="tiro"}, "bacamarte": {n="Bacamarte", modo="proj", r=10.0, sp=30.0, v=.95, m=.42, an=4, pr="bala", n_=6, esp=.7, snd="tiro"},
	"canhao": {n="Canhão de Mão", modo="proj", r=15.0, sp=18.0, v=.7, m=2.3, an=4, pr="bomba", ex=2.8, snd="boom"}, "bomba": {n="Bombas", modo="bomba", r=12.0, v=1.1, m=1.45, an=5, ex=2.8, snd="corte2"},
	"cajado": {n="Cajado", modo="proj", r=15.0, sp=18.0, v=1.2, m=1.3, an=5, pr="orbe", ex=1.6, snd="arcano"}, "varinha": {n="Varinha", modo="proj", r=15.0, sp=22.0, v=2.0, m=.78, an=5, pr="orbe", snd="arcano"},
	"grimorio": {n="Grimório", modo="proj", r=14.0, sp=13.0, v=1.4, m=.55, an=5, pr="orbe", n_=3, esp=.7, hom=1, snd="arcano"}, "alaude": {n="Alaúde", modo="proj", r=13.0, sp=14.0, v=1.6, m=.95, an=5, pr="nota", hom=1, snd="sagrado"},
	"sino": {n="Sino Fúnebre", modo="arco", r=3.6, a=6.3, v=.9, m=1.3, an=2, snd="sino"},
}
const SLOTS := ["arma","elmo","peito","luvas","botas","capa","amuleto","anel1","anel2","reliquia"]
const SLOT_N := {"arma":"Arma","elmo":"Elmo","peito":"Peitoral","luvas":"Luvas","botas":"Botas","capa":"Capa","amuleto":"Amuleto","anel1":"Anel","anel2":"Anel","anel":"Anel","reliquia":"Relíquia"}
const BASES := {"elmo":["Elmo","Capuz","Coroa","Máscara"],"peito":["Couraça","Manto","Gibão","Cota"],"luvas":["Luvas","Garras","Braçais"],"botas":["Botas","Grevas","Sandálias"],"capa":["Capa","Mortalha","Asas de Pano"],"amuleto":["Amuleto","Medalhão","Rosário"],"anel":["Anel","Aliança","Sinete"],"reliquia":["Relíquia","Semente","Ampulheta","Lanterna"]}
const RAR := [["Comum",Color(.72,.72,.70),1.0,1],["Mágico",Color(.38,.62,1.0),1.15,2],["Raro",Color(1.0,.86,.28),1.35,4],["Épico",Color(.74,.36,1.0),1.65,5],["Lendário",Color(1.0,.50,.12),2.1,6],["Mítico",Color(1.0,.18,.32),2.8,7]]
## afixo: atributo -> [texto, valor base, sufixo]
const AFX := {
	"dano":["Dano",.10,"da Ruína"],"crit":["Chance crítica",.03,"do Presságio"],"critd":["Dano crítico",.18,"da Crueldade"],"vatq":["Velocidade de ataque",.06,"da Pressa"],"vida":["Vida máxima",.10,"do Colosso"],"armad":["Armadura",.12,"da Muralha"],
	"regen":["Regeneração",.35,"da Seiva"],"esp":["Espírito máximo",.12,"do Poço"],"espreg":["Regeneração de espírito",.15,"da Fonte"],"cdr":["Redução de recarga",.04,"do Instante"],"vel":["Velocidade",.04,"do Andarilho"],"leech":["Roubo de vida",.006,"da Sede"],
	"area":["Área de efeito",.06,"da Vastidão"],"res":["Resistências",.05,"do Prisma"],"esq":["Esquiva",.025,"do Vento"],"servo":["Dano de servos",.18,"do Pastor"],"espinho":["Espinhos",.5,"do Espinheiro"],"xp":["Experiência",.06,"da Memória"],"ouro":["Ouro",.15,"da Avareza"],"sorte":["Sorte",.12,"do Destino"],
	"d_fisico":["Dano físico",.16,"do Aço"],"d_fogo":["Dano de fogo",.16,"da Brasa"],"d_gelo":["Dano de gelo",.16,"do Inverno"],"d_raio":["Dano de raio",.16,"do Trovão"],"d_veneno":["Dano de veneno",.16,"da Praga"],"d_arcano":["Dano arcano",.16,"das Estrelas"],"d_sagrado":["Dano sagrado",.16,"da Prece"],"d_vazio":["Dano do vazio",.16,"do Abismo"],"d_sangue":["Dano de sangue",.16,"do Pulso"],"d_alma":["Dano de alma",.16,"dos Ausentes"],
}
const EXTRA := {"ctrl":"Controle","espmorte":"Espírito por morte"}
const PRE := ["Cinzento","Esquecido","Pálido","Maldito","Antigo","Partido","Órfão","Vigilante","Faminto","Silente","Enlutado","Sombrio","Último","Errante","Sagrado","Oco"]
## poderes lendarios: id -> [nomes por tipo de encaixe, descricao, epigrafe]
const PODER := {
	"cadeia":["Voz do Céu Partido","Acertos têm 20% de chance de soltar um raio em cadeia.","O trovão é só o céu lembrando."],
	"explode":["Último Fôlego","Inimigos mortos explodem.","Todos levam algo consigo."],
	"almas":["Canção dos Afogados","Cada morte liberta uma alma que caça outro inimigo.","Elas não sabem que acabou."],
	"eco":["Garganta do Vale","Habilidades têm 20% de chance de se repetir.","Diga outra vez. Diga outra vez."],
	"nova":["Primeira Neve","Esquivar solta uma nova de gelo.","Nevava no dia em que partiram."],
	"rastro":["Passos de Brasa","Esquivar deixa um rastro de fogo.","Não olhe para trás."],
	"furia":["Contagem dos Mortos","Cada morte dá +2% de dano por 8 s (até +100%).","Um a um, até o último."],
	"escudo":["Abraço da Mãe","Abaixo de 35% de vida, um escudo absorve golpes por 4 s (a cada 20 s).","Durma. Eu fico acordada."],
	"gemeo":["Irmãos de Lâmina","+2 projéteis em tudo o que você dispara.","Nasceram juntos. Morreram juntos."],
	"pacto":["Contrato Rubro","Habilidades custam vida em vez de espírito e causam +45% de dano.","Assine embaixo."],
	"vasto":["Horizonte","+45% de área de efeito.","Houve um tempo em que o mundo era grande."],
	"tempo":["Relógio Parado","Críticos reduzem todas as recargas em 0,3 s.","São sempre seis da tarde."],
	"legiao":["Coroa do Cortejo","+2 servos por invocação e +50% de dano de servos.","Ninguém marcha sozinho."],
	"orbita":["Constelação Quebrada","Três lâminas orbitam você para sempre.","Estrelas que se recusaram a cair."],
	"vampiro":["Dente de Leite","+4% de roubo de vida.","Ela só queria brincar."],
	"meteoro":["Lágrima de Fogo","A cada 8 acertos, um meteoro cai no alvo.","O céu também chora."],
	"marcha":["Estrada Sem Fim","Em movimento, causa até +60% de dano.","Parar é lembrar."],
	"veneno":["Flor de Agosto","Todo acerto envenena.","Bonita. Não toque."],
	"juizo":["Sentença Final","Executa inimigos comuns abaixo de 15% de vida (chefes: 4%).","Culpado de estar vivo."],
	"aura":["Lanterna de Aldara","Inimigos próximos queimam em luz.","Para quem ainda procura o caminho."],
}
## dano base por nivel de item, usado tambem no equilibrio dos inimigos
static func curva(l: float) -> float: return pow(1.0 + l * .1, 1.7)
static func gera(l: int, rar: int, slot := "", tipo := "") -> Dictionary:
	if slot == "": slot = ["arma","arma","elmo","peito","luvas","botas","capa","amuleto","anel","reliquia"].pick_random()
	if slot == "arma" and tipo == "": tipo = ARMAS.keys().pick_random()
	var it := {s = slot, t = tipo, l = l, r = rar, af = {}, sd = randi() % 100000, up = 0}
	var ks: Array = AFX.keys(); ks.shuffle()
	for i in RAR[rar][3] - (1 if rar == 0 and randf() < .5 else 0): it.af[ks[i]] = snappedf(randf_range(.7, 1.3), .01)
	var b: String = ARMAS[tipo].n if slot == "arma" else BASES[slot][it.sd % BASES[slot].size()]
	it.n = b
	if rar == 1: it.n = b + " " + AFX[ks[0]][2]
	elif rar >= 2: it.n = "%s %s %s" % [b, PRE[it.sd % PRE.size()], AFX[ks[0]][2]]
	if rar >= 4:
		it.pw = PODER.keys().pick_random(); it.n = PODER[it.pw][0]
	if rar == 5: it.pw2 = PODER.keys().filter(func(k): return k != it.pw).pick_random()
	it.n = it.n.replace("Coroa Cinzento", "Coroa Cinzenta"); return it
## valor de um afixo: bonus percentuais crescem devagar com o nivel do item
static func valor(it: Dictionary, k: String) -> float:
	var cap := k in ["crit","cdr","vel","leech","esq","res","vatq","area"]
	var g: float = (1.0 + it.l / (it.l + 900.0)) if cap else (1.0 + .24 * log(1.0 + it.l / 40.0))
	return AFX[k][1] * it.af[k] * g * (RAR[it.r][2] ** (.35 if cap else 1.0)) * (1.0 + it.up * (.02 if cap else .08))
static func dano(it: Dictionary) -> float: return 9.0 * curva(it.l) * ARMAS[it.t].m * (.55 + .45 * RAR[it.r][2]) * (1.0 + it.up * .08)
static func armadura(it: Dictionary) -> float: return 0.0 if it.s in ["arma","amuleto","anel","reliquia"] else 5.0 * curva(it.l) * (.55 + .45 * RAR[it.r][2]) * ({"peito":1.6,"elmo":1.1}.get(it.s, .8)) * (1.0 + it.up * .08)
static func preco(it: Dictionary) -> int: return int(6.0 * pow(it.l, 1.25) * [1, 3, 8, 22, 70, 240][it.r]) + 3
static func poder(it: Dictionary) -> float:
	var v: float = curva(it.l) * RAR[it.r][2] * (1.0 + it.up * .08) * (1.0 + .06 * it.af.size())
	return v * (1.15 if it.has("pw") else 1.0)
