class_name DB extends RefCounted
## Tabelas do jogo: armas, poderes, valvulas, inimigos, chefes, itens.

# dmg, rate(s), mag, reserva max, pellets, spread(graus), alcance, modo, som, cor, recuo
const WEAPONS := {
	"gancho": {n="Gancho de Linha", d="Ferramenta de eletricista. Dano triplo em alvos atordoados.", dmg=22.0, rate=.45, mag=0, mode="melee", snd="swing", range=3.0, spread=0.0, pel=1, rec=.4},
	"faisca": {n="Revólver Faísca", d="Oito tiros honestos. Dano dobrado na cabeça.", dmg=20.0, rate=.3, mag=8, max=72, mode="ray", snd="pistol", range=70.0, spread=.6, pel=1, rec=1.0, price=0, ammo=["Chumbo","Perfurante","Voltaica"], el=["fisico","perfura","choque"]},
	"costureira": {n="Costureira", d="Submetralhadora de tambor. Fura fardas em zigue-zague.", dmg=8.5, rate=.085, mag=40, max=320, mode="ray", snd="smg", range=50.0, spread=2.6, pel=1, rec=.35, auto=true, price=280, ammo=["Agulhas","Perfurante","Incendiária"], el=["fisico","perfura","fogo"]},
	"trovao": {n="Trovão Duplo", d="Escopeta de dois canos. Conversa de perto.", dmg=11.0, rate=.75, mag=4, max=40, mode="ray", snd="shotgun", range=24.0, spread=6.5, pel=9, rec=3.0, price=350, ammo=["Rebites","Voltaica","Gélida"], el=["fisico","choque","gelo"]},
	"agulha": {n="Agulha Longa", d="Rifle de precisão com luneta de relojoeiro.", dmg=95.0, rate=1.15, mag=5, max=30, mode="ray", snd="rifle", range=140.0, spread=.05, pel=1, rec=3.2, zoom=22.0, price=600, ammo=["Aço","Perfurante","Explosiva"], el=["fisico","perfura","explosao"]},
	"pomar": {n="Pomar", d="Lança-granadas de latão. Colheita rápida.", dmg=90.0, rate=.9, mag=4, max=24, mode="lob", snd="launcher", range=5.0, spread=.5, pel=1, rec=2.4, price=700, ammo=["Estilhaço","Incendiária","Criogênica"], el=["explosao","fogo","gelo"]},
	"fole": {n="Fole", d="Lança-chamas de forja. Também cospe frio e faísca.", dmg=6.0, rate=.07, mag=90, max=450, mode="cone", snd="flame", range=9.0, spread=5.0, pel=1, rec=.05, auto=true, price=650, ammo=["Querosene","Nitrogênio","Gel iônico"], el=["fogo","gelo","choque"]},
	"tesla": {n="Bobina Tesla", d="O arco salta entre até quatro alvos.", dmg=26.0, rate=.28, mag=20, max=140, mode="chain", snd="tesla", range=22.0, spread=0.0, pel=1, rec=.6, price=900, ammo=["Bateria","Sobrecarga","Fria"], el=["choque","explosao","gelo"]},
	"arpao": {n="Arpão Magnético", d="Prega o alvo. O virote pode ser recuperado.", dmg=70.0, rate=.8, mag=3, max=24, mode="bolt", snd="harpoon", range=60.0, spread=.1, pel=1, rec=1.6, price=750, ammo=["Virote","Virote-armadilha","Virote térmico"], el=["perfura","choque","fogo"]},
	"meridiano": {n="Meridiano", d="Canhão de trilho. Atravessa tudo na linha.", dmg=240.0, rate=1.7, mag=2, max=12, mode="rail", snd="rail", range=150.0, spread=0.0, pel=1, rec=5.0, zoom=40.0, price=1500, ammo=["Íon","Gravítica","Solar"], el=["perfura","explosao","fogo"]},
}
const WORDER := ["gancho","faisca","costureira","trovao","agulha","pomar","fole","tesla","arpao","meridiano"]
const WUP := {"dano":["Câmara reforçada","+20% de dano por nível"],"cadencia":["Mecanismo oleado","+12% de cadência por nível"],"pente":["Pente estendido","+30% de capacidade por nível"],"foco":["Núcleo ressonante","+10% de chance de crítico por nível"]}

# Centelhas (poderes). cost em Carga
const POWERS := {
	"arco": {n="Arco", d="Descarga que atordoa, salta na água e liga máquinas mortas.", cost=14.0, dmg=[18,30,48], col=Color(.45,.85,1), snd="shock", trap="choque", price=0},
	"brasa": {n="Brasa", d="Incendeia alvos, óleo e gelo.", cost=16.0, dmg=[26,42,64], col=Color(1,.5,.15), snd="fire", trap="fogo", price=80},
	"geada": {n="Geada", d="Congela. Alvos congelados estilhaçam com dano triplo.", cost=18.0, dmg=[10,18,28], col=Color(.65,.95,1), snd="ice", trap="gelo", price=80},
	"pulso": {n="Pulso", d="Onda de choque que arremessa tudo à frente.", cost=22.0, dmg=[20,34,52], col=Color(.75,.6,1), snd="pulse", trap="", price=100},
	"mao": {n="Mão de Cobre", d="Puxa barris, granadas e itens; use de novo para arremessar.", cost=8.0, dmg=[70,105,150], col=Color(1,.75,.4), snd="pulse", trap="", price=90},
	"vespas": {n="Vespas de Latão", d="Enxame mecânico que persegue e distrai.", cost=20.0, dmg=[9,14,21], col=Color(1,.85,.3), snd="swarm", trap="vespas", price=110},
	"dominio": {n="Domínio", d="O alvo luta por você por um tempo. Funciona em máquinas.", cost=32.0, dmg=[10,16,24], col=Color(.5,1,.55), snd="charm", trap="", price=140},
	"fenda": {n="Fenda", d="Salta alguns metros através do espaço.", cost=12.0, dmg=[0,20,45], col=Color(.4,.6,1), snd="dash", trap="", price=120},
	"redoma": {n="Redoma", d="Absorve projéteis por instantes e os converte em Carga.", cost=20.0, dmg=[3,4,6], col=Color(.4,1,.9), snd="shield", trap="", price=130},
	"vortice": {n="Vórtice", d="Ergue e prende inimigos no ar.", cost=28.0, dmg=[12,20,32], col=Color(.8,.4,1), snd="dash", trap="vortice", price=160},
}
const PORDER := ["arco","brasa","geada","pulso","mao","vespas","dominio","fenda","redoma","vortice"]

# Valvulas (passivos). m = {atributo: multiplicador somado}
const VALVES := {
	"sola": {n="Sola de Borracha", d="+15% de velocidade", m={speed=.15}, price=180},
	"bomba": {n="Coração-Bomba", d="+30 de vida máxima", m={hp=30}, price=260},
	"dinamo": {n="Dínamo de Bolso", d="Regenera Carga aos poucos", m={regen=1.6}, price=320},
	"capa": {n="Avental de Chumbo", d="-15% de dano recebido", m={armor=.15}, price=300},
	"boldrie": {n="Cinto de Rebites", d="+25% de munição encontrada", m={ammo=.25}, price=200},
	"olho": {n="Monóculo de Vidraceiro", d="+12% de chance de crítico", m={crit=.12}, price=280},
	"punho": {n="Luva de Fundidor", d="+50% de dano corpo a corpo", m={melee=.5}, price=220},
	"sanguessuga": {n="Sanguessuga Galvânica", d="Golpes corpo a corpo curam", m={leech=6}, price=340},
	"bobina": {n="Bobina Sobrecarregada", d="+20% de dano das Centelhas", m={power=.2}, price=380},
	"economia": {n="Resistor Fino", d="-18% de custo das Centelhas", m={cost=.18}, price=360},
	"fiador": {n="Cartão de Fiador", d="-15% nos preços", m={shop=.15}, price=240},
	"ouvido": {n="Ouvido de Sintonia", d="Sintonias 40% mais fáceis", m={hack=.4}, price=200},
	"placa": {n="Blindagem Dupla", d="+35 de blindagem", m={shield=35}, price=340},
	"relogio": {n="Corda Rápida", d="Recarga 30% mais rápida", m={reload=.3}, price=260},
	"vela": {n="Vela de Ignição", d="Abates têm chance de explodir em arco", m={nova=.3}, price=420},
	"pluma": {n="Botas de Pluma", d="Pulo mais alto e sem dano de onda ao cair", m={jump=.35}, price=230},
	"catador": {n="Dedos de Catador", d="+35% de engrenagens", m={money=.35}, price=250},
	"segunda": {n="Segundo Fôlego", d="Sobrevive a um golpe fatal por setor", m={second=1}, price=500},
}

const ITEMS := {
	"kit": {n="Estojo Médico", d="Recupera 60 de vida", price=45, max=9},
	"pilha": {n="Pilha de Carga", d="Recupera 60 de Carga", price=40, max=9},
	"gazua": {n="Autossintonizador", d="Vence uma sintonia na hora", price=90, max=5},
}

# dano por elemento conforme o corpo
const MULT := {
	"carne": {fisico=1.0, perfura=.8, choque=1.0, fogo=1.6, gelo=1.0, explosao=1.2},
	"blindado": {fisico=.6, perfura=1.6, choque=1.1, fogo=.8, gelo=1.0, explosao=1.2},
	"maquina": {fisico=.65, perfura=1.5, choque=1.9, fogo=.45, gelo=.8, explosao=1.4},
	"eco": {fisico=.8, perfura=.8, choque=.6, fogo=1.1, gelo=1.6, explosao=1.0},
}
# hp, spd, dmg, range, cd, wind, body, ai, pay
const ENEMIES := {
	"rasteiro": {n="Rasteiro", hp=55.0, spd=5.0, dmg=11.0, range=2.2, cd=1.1, wind=.38, body="carne", ai="melee", pay=8, col=Color(.35,.27,.22), head=0, arm="cano", lore="Operários que o Choque pegou no turno da noite. O corpo lembra o trabalho; a cabeça, só o apito."},
	"vigia": {n="Vigia", hp=65.0, spd=3.6, dmg=7.0, range=24.0, cd=1.6, wind=.35, body="carne", ai="shoot", shots=3, pay=12, col=Color(.2,.27,.32), head=1, arm="arma", lore="Antiga guarda dos portões. Ainda pede documentos, com chumbo."},
	"caldeireiro": {n="Caldeireiro", hp=170.0, spd=2.9, dmg=22.0, range=2.8, cd=1.8, wind=.6, body="blindado", ai="melee", shieldf=true, pay=22, col=Color(.42,.3,.18), head=2, arm="escudo", size=1.18, lore="A porta da caldeira virou escudo. Ataque pelas costas ou use Pulso."},
	"granadeiro": {n="Pirotécnico", hp=80.0, spd=3.4, dmg=24.0, range=20.0, cd=2.8, wind=.6, body="carne", ai="lob", pay=16, col=Color(.45,.2,.16), head=1, arm="granada", lore="Fazia os fogos do Dia da Luz. A Mão de Cobre devolve o presente."},
	"saltador": {n="Saltador", hp=60.0, spd=6.4, dmg=15.0, range=9.0, cd=2.2, wind=.45, body="carne", ai="leap", pay=16, col=Color(.28,.2,.34), head=3, arm="garra", size=.95, lore="Limpadores de vitral. Nunca precisaram de chão."},
	"fornalha": {n="Fornalha", hp=130.0, spd=3.3, dmg=5.0, range=8.0, cd=.12, wind=.5, body="blindado", ai="flame", elem="fogo", pay=24, col=Color(.4,.17,.1), head=2, arm="fole", size=1.1, lore="Tem um forno no peito. Gelo apaga. Fogo o alimenta."},
	"geleiro": {n="Geleiro", hp=95.0, spd=4.0, dmg=12.0, range=18.0, cd=1.9, wind=.5, body="eco", ai="shoot", shots=2, elem="gelo", pay=20, col=Color(.5,.66,.72), head=0, arm="arma", lore="Entregava gelo na Coroa. Agora entrega em qualquer lugar."},
	"ausente": {n="Ausente", hp=75.0, spd=4.4, dmg=16.0, range=12.0, cd=2.0, wind=.4, body="eco", ai="blink", elem="choque", pay=24, col=Color(.16,.34,.4), head=3, arm="garra", ghost=true, lore="Um eco gravado pela metade. Existe um segundo sim, um segundo não."},
	"cao": {n="Cão de Corda", hp=38.0, spd=7.4, dmg=9.0, range=2.0, cd=.9, wind=.25, body="maquina", ai="melee", quad=true, pay=8, col=Color(.55,.38,.18), size=.8, lore="Brinquedo de luxo do Natal de 1911. Morde melhor do que late."},
	"corista": {n="Corista", hp=90.0, spd=3.6, dmg=8.0, range=17.0, cd=3.2, wind=.7, body="eco", ai="heal", pay=28, col=Color(.55,.18,.3), head=4, arm="nada", lore="O canto dela recompõe os outros. Cale-a primeiro."},
	"drone": {n="Libélula", hp=34.0, spd=5.0, dmg=5.0, range=16.0, cd=1.3, wind=.2, body="maquina", ai="fly", shots=3, pay=10, col=Color(.6,.42,.2), size=.7, lore="Vigilância municipal. Dá para mudar a sintonia dela."},
	"torre": {n="Torreta", hp=95.0, spd=0.0, dmg=6.0, range=26.0, cd=1.5, wind=.4, body="maquina", ai="turret", shots=5, pay=14, col=Color(.4,.36,.3), lore="Atordoe com Arco e mude a sintonia: ela troca de lado."},
	"automato": {n="Autômato de Desfile", hp=330.0, spd=2.7, dmg=26.0, range=22.0, cd=2.2, wind=.7, body="maquina", ai="shoot", shots=6, pay=55, col=Color(.62,.45,.2), head=2, arm="arma", size=1.4, lore="Marchava nas festas da cidade. O cofre nas costas é o ponto fraco."},
	"colosso": {n="Sineiro", hp=950.0, spd=3.6, dmg=38.0, range=3.6, cd=2.0, wind=.6, body="blindado", ai="brute", pay=130, neutral=true, col=Color(.24,.3,.3), head=5, arm="sino", size=1.75, lore="Carrega um sino de cobre com um eco vivo dentro. Só ataca quem o ataca."},
}
# padroes: carga, onda, rajada, espiral, raio, morteiro, invoca, teleporta, chamas, escudo
const BOSSES := {
	"fulgor": {n="Contramestre Fulgor", t="O Turno que Nunca Acaba", hp=1500.0, spd=3.2, dmg=22.0, body="blindado", size=1.8, col=Color(.45,.2,.1), head=2, arm="fole", glow=Color(1,.45,.1), pat=[["onda","carga"],["chamas","onda","carga"],["morteiro","chamas","carga"]], add="rasteiro", elem="fogo"},
	"caldeireira": {n="Dona Iria, a Caldeireira", t="Quem Ferve por Último", hp=1900.0, spd=2.8, dmg=22.0, body="blindado", size=1.7, col=Color(.35,.35,.3), head=5, arm="escudo", glow=Color(1,.6,.2), pat=[["morteiro","rajada"],["morteiro","invoca","onda"],["escudo","morteiro","rajada"]], add="cao", elem="fogo"},
	"ormo": {n="Ormo Vaz", t="Regente do Cobre", hp=2600.0, spd=3.4, dmg=28.0, body="blindado", size=2.2, col=Color(.5,.32,.14), head=2, arm="sino", glow=Color(1,.7,.2), pat=[["onda","carga","rajada"],["escudo","morteiro","onda"],["carga","onda","espiral","invoca"]], add="caldeireiro", elem="fisico"},
	"ponto": {n="O Ponto", t="A Voz Debaixo do Palco", hp=1900.0, spd=4.2, dmg=20.0, body="eco", size=1.4, col=Color(.4,.08,.2), head=4, arm="garra", glow=Color(1,.2,.5), pat=[["teleporta","rajada"],["teleporta","espiral","invoca"],["teleporta","raio","espiral"]], add="ausente", elem="choque"},
	"salma": {n="Dra. Salma Nér", t="Subtração de Lembranças", hp=2100.0, spd=3.4, dmg=20.0, body="carne", size=1.5, col=Color(.7,.72,.68), head=1, arm="garra", glow=Color(.4,1,.7), pat=[["rajada","invoca"],["morteiro","teleporta","invoca"],["escudo","raio","invoca"]], add="saltador", elem="gelo"},
	"celeste": {n="Celeste Vidra", t="A Estrela de Vésper", hp=3000.0, spd=4.0, dmg=24.0, body="eco", size=1.7, col=Color(.7,.25,.6), head=4, arm="nada", glow=Color(1,.3,.9), pat=[["espiral","raio"],["teleporta","raio","espiral"],["escudo","espiral","invoca","raio"]], add="corista", elem="choque"},
	"arquivista": {n="O Arquivista", t="Tudo Tem seu Lugar", hp=2600.0, spd=3.0, dmg=24.0, body="maquina", size=1.8, col=Color(.38,.3,.2), head=1, arm="arma", glow=Color(.4,.9,1), pat=[["rajada","invoca"],["raio","invoca","morteiro"],["espiral","raio","escudo"]], add="drone", elem="choque"},
	"zenite": {n="Zênite", t="O Telescópio que Aprendeu a Olhar de Volta", hp=2900.0, spd=2.4, dmg=26.0, body="maquina", size=2.0, col=Color(.3,.34,.42), head=5, arm="arma", glow=Color(.6,.7,1), pat=[["raio","morteiro"],["raio","espiral","teleporta"],["escudo","raio","morteiro","espiral"]], add="torre", elem="gelo"},
	"nulo": {n="Expresso Nulo", t="Sem Paradas", hp=3200.0, spd=5.4, dmg=32.0, body="maquina", size=2.1, col=Color(.2,.22,.25), head=2, arm="escudo", glow=Color(1,.25,.15), pat=[["carga","carga","rajada"],["carga","onda","chamas"],["carga","morteiro","carga","espiral"]], add="cao", elem="fisico"},
	"cardeal": {n="Cardeal Dínamo", t="Sermão em Alta Tensão", hp=3300.0, spd=3.0, dmg=28.0, body="eco", size=2.0, col=Color(.5,.4,.2), head=4, arm="sino", glow=Color(.5,.9,1), pat=[["espiral","onda"],["invoca","raio","onda"],["escudo","espiral","raio","morteiro"]], add="geleiro", elem="choque"},
	"augusta": {n="Augusta Lume", t="Ninguém Será Esquecido", hp=3800.0, spd=3.8, dmg=30.0, body="eco", size=1.8, col=Color(.75,.62,.35), head=4, arm="arma", glow=Color(1,.9,.5), pat=[["rajada","teleporta","raio"],["escudo","espiral","invoca","onda"],["teleporta","raio","morteiro","espiral"]], add="automato", elem="choque"},
	"choque": {n="O Choque", t="Todas as Vozes de Áurion", hp=5200.0, spd=4.0, dmg=32.0, body="eco", size=2.6, col=Color(.1,.3,.36), head=5, arm="garra", glow=Color(.3,1,1), pat=[["onda","espiral","rajada"],["raio","teleporta","invoca","morteiro"],["escudo","carga","espiral","onda"],["raio","espiral","onda","morteiro","teleporta"]], add="ausente", elem="choque"},
}
const BORDER := ["fulgor","caldeireira","ormo","ponto","salma","celeste","arquivista","zenite","nulo","cardeal","augusta","choque"]

const DIFF := [
	{n="Passeio", d="Para viver a história", hp=.65, dmg=.5, loot=1.4},
	{n="Eletricista", d="A experiência pensada", hp=1.0, dmg=1.0, loot=1.0},
	{n="Alta Tensão", d="Munição conta", hp=1.35, dmg=1.45, loot=.8},
	{n="Curto-Circuito", d="Um erro basta; ressonadores custam caro", hp=1.7, dmg=2.0, loot=.6},
]
const BOONS := [
	["Fúria de Cobre","+25% de dano de armas",{gun=.25}],["Coração Extra","+40 de vida",{hp=40}],["Maré de Íons","+30% de dano das Centelhas",{power=.3}],
	["Passo Leve","+18% de velocidade",{speed=.18}],["Couraça","-14% de dano recebido",{armor=.14}],["Olhar Frio","+15% de crítico",{crit=.15}],
	["Fonte Interna","Regenera Carga",{regen=2.5}],["Placas Vivas","+45 de blindagem",{shield=45}],["Pechincha","-25% nos preços",{shop=.25}],
	["Eco Faminto","Golpes curam",{leech=8}],["Mãos Rápidas","Recarga 35% mais rápida",{reload=.35}],["Curto em Cadeia","Abates explodem em arco",{nova=.35}],
]
