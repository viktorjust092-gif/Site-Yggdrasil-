class_name Classes
## Elementos, 18 classes (6 habilidades + 4 passivas cada), runas e os 153 nomes de fusao.
const ELS := ["fisico","fogo","gelo","raio","veneno","arcano","sagrado","vazio","sangue","alma"]
const EL := {
	"fisico": {n="Físico", c=Color(1.0,.86,.66), s="corte2", d="quebra a armadura"}, "fogo": {n="Fogo", c=Color(1.0,.42,.10), s="fogo", d="queima"},
	"gelo": {n="Gelo", c=Color(.42,.82,1.0), s="gelo", d="retarda e congela"}, "raio": {n="Raio", c=Color(.62,.72,1.0), s="raio", d="salta entre alvos"},
	"veneno": {n="Veneno", c=Color(.50,1.0,.22), s="sangue", d="acumula dano"}, "arcano": {n="Arcano", c=Color(.80,.40,1.0), s="arcano", d="deixa vulnerável"},
	"sagrado": {n="Sagrado", c=Color(1.0,.84,.36), s="sagrado", d="atordoa e cura"}, "vazio": {n="Vazio", c=Color(.52,.22,1.0), s="vazio", d="puxa para o centro"},
	"sangue": {n="Sangue", c=Color(1.0,.10,.16), s="sangue", d="sangra e devolve vida"}, "alma": {n="Alma", c=Color(.24,1.0,.80), s="invoca", d="enfraquece o golpe inimigo"},
}
## habilidade: [nome, tipo, dano, custo, recarga, params, texto]
## classe: n, el, c1 (armadura), c2 (tecido), traje, armas, d, h (habilidades), p (passivas: [nome, atributo, por ponto])
const C := [
{n="Vanguarda", el="fisico", c1=Color(.52,.55,.60), c2=Color(.16,.22,.42), traje="placa", armas=["espada","martelo"], d="Muralha de aço que ainda guarda um portão que já caiu.", h=[
	["Golpe do Portão","arco",2.2,8,0.0,{r=3.4,a=2.4,k=6.0},"Varre a frente e empurra."],["Carga do Baluarte","investida",2.6,14,5.0,{r=9.0},"Avança e atropela."],
	["Muralha Erguida","furia",0.0,20,16.0,{t=8.0,b={"armad":.8,"res":.25}},"Endurece armadura e resistências."],["Terremoto","nova",3.4,24,7.0,{r=6.5,k=8.0},"Racha o chão ao redor."],
	["Lança-Escudo","proj",2.4,12,2.0,{n=1,ch=4,sp=20.0,m="lamina"},"Escudo que ricocheteia em 4 alvos."],["Último Bastião","zona",1.1,30,18.0,{r=6.0,t=8.0,el="sagrado"},"Solo consagrado que fere quem entra."]],
	p=[["Couraça","armad",.03],["Corpo de Pedra","vida",.02],["Contragolpe","espinho",.06],["Disciplina","dano",.012]]},
{n="Berserker", el="sangue", c1=Color(.34,.24,.20), c2=Color(.50,.08,.07), traje="pele", armas=["machado","machados"], d="Luta para não ouvir o silêncio de casa.", h=[
	["Rasgo Selvagem","arco",2.5,7,0.0,{r=3.2,a=2.8},"Golpe largo que faz sangrar."],["Redemoinho","giro",.75,22,5.0,{r=3.6,t=3.0},"Gira sem parar de andar."],
	["Salto do Urso","salto",3.6,16,6.0,{d=10.0,r=4.5},"Cai do alto e esmaga."],["Fúria Rubra","furia",0.0,10,15.0,{t=9.0,b={"dano":.5,"vatq":.35,"leech":.03}},"Dano, velocidade e roubo de vida."],
	["Machado Voador","proj",2.8,12,2.5,{n=1,pi=9,sp=17.0,m="lamina",volta=1},"Atravessa tudo e retorna."],["Grito Ancestral","nova",1.4,14,9.0,{r=8.0,at=1.6,k=2.0},"Atordoa quem ouve."]],
	p=[["Sede","leech",.0008],["Cólera","dano",.016],["Mãos Rápidas","vatq",.006],["Cicatrizes","vida",.015]]},
{n="Ceifador", el="alma", c1=Color(.13,.13,.16), c2=Color(.09,.20,.19), traje="manto", armas=["foice"], d="Colhe os nomes que a morte esqueceu de buscar.", h=[
	["Colheita","arco",2.6,8,0.0,{r=4.4,a=3.6},"Foice em meia-lua de longo alcance."],["Ceifa Circular","giro",.8,22,6.0,{r=4.6,t=2.4},"A foice gira em volta de você."],
	["Lâmina Espectral","proj",2.7,14,2.4,{n=3,pi=9,sp=14.0,m="lamina",esp=.5},"Três foices de alma atravessam o campo."],["Passo Fúnebre","investida",2.4,12,4.0,{r=8.0,inv=1},"Atravessa inimigos, intocável."],
	["Procissão","orbita",.7,24,12.0,{n=5,t=9.0,r=3.2},"Almas orbitam e ferem."],["Sentença","alvo",7.5,34,12.0,{r=4.5,at=.8,ex=1},"Executa os que estão por um fio."]],
	p=[["Lâmina Longa","area",.004],["Fim Próximo","critd",.02],["Coletor","espmorte",.10],["Luto","dano",.014]]},
{n="Demolidor", el="fogo", c1=Color(.40,.30,.20), c2=Color(.62,.32,.08), traje="couro", armas=["bomba","canhao"], d="Explodiu a ponte com os amigos do outro lado.", h=[
	["Granada","bomba",2.8,9,0.0,{r=3.2,n=1},"Arremessa uma bomba em arco."],["Campo Minado","mina",3.2,18,5.0,{n=5,r=3.0},"Espalha cinco minas."],
	["Barril Rolante","proj",5.0,22,5.0,{n=1,sp=9.0,m="bomba",ex=5.0},"Rola até encontrar alguém. Explode."],["Salto-Foguete","salto",3.0,14,5.0,{d=12.0,r=4.0},"Explosão que te lança longe."],
	["Bombardeio","alvo",2.6,36,12.0,{r=3.0,n=9,esp=6.0,at=.5},"Nove explosões no mesmo lugar."],["Torre de Morteiro","totem",1.8,28,14.0,{t=12.0,cad=.9,ex=2.6},"Morteiro automático."]],
	p=[["Pólvora Negra","d_fogo",.02],["Raio de Explosão","area",.005],["Pavio Curto","cdr",.003],["Avental de Chumbo","res",.004]]},
{n="Arcanista", el="arcano", c1=Color(.24,.20,.38), c2=Color(.34,.14,.52), traje="manto", armas=["cajado","grimorio"], d="Decorou todas as palavras, menos a que salvaria alguém.", h=[
	["Mísseis Arcanos","proj",.95,8,0.0,{n=5,sp=15.0,hom=1,esp=.9},"Cinco dardos que perseguem."],["Lâmina do Prisma","feixe",3.2,16,2.5,{l=15.0,w=1.4},"Feixe que corta em linha."],
	["Dobra","investida",1.0,10,4.0,{r=10.0,inv=1,tp=1},"Teleporta-se."],["Singularidade","zona",1.0,28,12.0,{r=5.5,t=5.0,pux=1},"Puxa e tritura."],
	["Estrela Cadente","alvo",6.0,26,7.0,{r=4.5,at=.7},"Arranca uma estrela do céu."],["Sobrecarga","furia",0.0,12,16.0,{t=8.0,b={"d_arcano":.6,"cdr":.2}},"Energia além do seguro."]],
	p=[["Erudição","esp",.02],["Foco","crit",.003],["Ressonância","d_arcano",.02],["Fluxo","espreg",.03]]},
{n="Tempestário", el="raio", c1=Color(.28,.34,.46), c2=Color(.18,.36,.60), traje="couro", armas=["lanca","cajado"], d="O céu lhe respondeu uma vez. Ele nunca parou de perguntar.", h=[
	["Corrente","cadeia",1.9,9,0.0,{j=5,r=9.0},"Raio que salta cinco vezes."],["Lança do Trovão","proj",3.4,14,2.5,{n=1,pi=9,sp=26.0,m="flecha"},"Atravessa a fila inteira."],
	["Passo-Relâmpago","investida",2.4,12,4.0,{r=11.0,inv=1},"Vira raio e reaparece."],["Olho da Tormenta","orbita",.8,24,12.0,{n=4,t=10.0,r=3.6},"Esferas de raio em órbita."],
	["Tempestade","alvo",2.4,34,11.0,{r=2.6,n=12,esp=7.0,at=.25},"Doze raios caem do céu."],["Para-Raios","totem",1.5,22,13.0,{t=12.0,cad=.7,cad_el=1},"Totem que dispara correntes."]],
	p=[["Eletricidade","d_raio",.02],["Reflexo","vatq",.006],["Condutor","crit",.003],["Vento Alto","vel",.002]]},
{n="Criomante", el="gelo", c1=Color(.46,.60,.72), c2=Color(.16,.32,.50), traje="manto", armas=["varinha","cajado"], d="Congelou a própria memória para que não apodrecesse.", h=[
	["Lascas de Gelo","proj",1.1,8,0.0,{n=4,sp=18.0,esp=.45,m="cristal"},"Leque de estilhaços."],["Nova Glacial","nova",2.4,16,5.0,{r=6.5,at=1.0},"Congela tudo por perto."],
	["Muro de Inverno","zona",.9,24,10.0,{r=6.5,t=7.0},"Nevasca que persiste."],["Deslize","investida",1.6,10,4.0,{r=9.0},"Escorrega e deixa gelo."],
	["Cometa","alvo",6.4,28,8.0,{r=5.0,at=.9},"Montanha de gelo do céu."],["Armadura de Geada","furia",0.0,16,15.0,{t=10.0,b={"armad":.6,"espinho":1.5}},"Gelo que devolve golpes."]],
	p=[["Frio Profundo","d_gelo",.02],["Permafrost","ctrl",.01],["Casca","armad",.02],["Calma","espreg",.03]]},
{n="Necromante", el="veneno", c1=Color(.22,.24,.18), c2=Color(.18,.30,.12), traje="manto", armas=["cajado","foice"], d="Não deixa ninguém ir embora.", h=[
	["Espinho de Osso","proj",2.1,8,0.0,{n=1,pi=5,sp=20.0,m="osso"},"Atravessa corpos."],["Erguer os Mortos","invoca",.8,26,8.0,{m="esqueleto",n=4,t=40.0},"Quatro esqueletos lutam por você."],
	["Praga","zona",.8,18,7.0,{r=5.0,t=8.0},"Nuvem que apodrece."],["Explosão Cadavérica","alvo",3.4,14,2.5,{r=4.2,at=.15},"O chão devolve seus mortos."],
	["Golem de Carne","invoca",2.4,40,24.0,{m="golem",n=1,t=45.0},"Um gigante costurado."],["Marcha dos Ossos","nova",2.6,22,8.0,{r=7.0},"Costelas irrompem do solo."]],
	p=[["Senhor dos Mortos","servo",.03],["Podridão","d_veneno",.02],["Pacto","vida",.014],["Drenar","leech",.0006]]},
{n="Caçador", el="fisico", c1=Color(.30,.32,.20), c2=Color(.20,.30,.18), traje="couro", armas=["arco","besta"], d="Segue uma trilha que o vento apagou há anos.", h=[
	["Tiro Triplo","proj",1.4,8,0.0,{n=3,sp=26.0,esp=.32,m="flecha"},"Três flechas em leque."],["Chuva de Flechas","alvo",1.3,24,7.0,{r=2.6,n=14,esp=6.0,at=.2},"Escurece o céu."],
	["Rolar e Atirar","investida",1.8,10,3.5,{r=7.0,tiro=6},"Esquiva disparando."],["Companheiro","invoca",1.6,28,18.0,{m="lobo",n=2,t=60.0},"Dois lobos fiéis."],
	["Flecha Perfurante","proj",4.4,16,3.0,{n=1,pi=20,sp=34.0,m="flecha"},"Nada a detém."],["Armadilhas","mina",2.4,16,6.0,{n=4,r=2.6,at=1.5},"Prendem e dilaceram."]],
	p=[["Mira Fria","crit",.004],["Ponta Cruel","critd",.02],["Passo Leve","vel",.002],["Domador","servo",.025]]},
{n="Pistoleiro", el="fogo", c1=Color(.26,.18,.14), c2=Color(.36,.12,.10), traje="couro", armas=["pistolas","bacamarte"], d="Guarda uma última bala com o próprio nome.", h=[
	["Saraivada","proj",.85,7,0.0,{n=4,sp=34.0,esp=.12,m="bala"},"Quatro tiros num suspiro."],["Leque de Chumbo","proj",1.2,14,3.0,{n=11,sp=28.0,esp=1.1,m="bala"},"Onze projéteis à queima-roupa."],
	["Dança das Balas","giro",.7,20,6.0,{r=7.0,t=2.4},"Atira girando em todas as direções."],["Recuo","investida",1.6,8,3.0,{r=7.0,tiro=5},"Desliza atirando."],
	["Marca da Morte","alvo",7.0,26,9.0,{r=2.4,at=.6,ex=1},"Um disparo. Um nome."],["Pólvora Quente","furia",0.0,14,14.0,{t=8.0,b={"vatq":.7,"crit":.15}},"Mãos mais rápidas que o luto."]],
	p=[["Gatilho Leve","vatq",.007],["Olho Clínico","crit",.003],["Munição Pesada","dano",.013],["Sorte de Cão","sorte",.01]]},
{n="Sombra", el="veneno", c1=Color(.12,.12,.17), c2=Color(.22,.12,.28), traje="couro", armas=["adagas","besta"], d="Ninguém lembra seu rosto. Nem o espelho.", h=[
	["Lâminas Gêmeas","arco",2.0,6,0.0,{r=2.8,a=1.8,x2=1},"Dois cortes rápidos."],["Leque de Adagas","proj",1.1,12,2.5,{n=9,sp=22.0,esp=1.6,m="lamina"},"Nove adagas envenenadas."],
	["Passo Sombrio","investida",3.0,12,3.5,{r=9.0,inv=1,tp=1},"Surge atrás do alvo."],["Névoa","zona",.7,18,9.0,{r=5.0,t=6.0},"Fumaça que envenena."],
	["Mil Cortes","giro",1.1,26,9.0,{r=4.0,t=1.8,inv=1},"Intocável enquanto corta."],["Véu","furia",0.0,14,14.0,{t=6.0,b={"esq":.4,"critd":.8,"vel":.25}},"Quase invisível, muito mortal."]],
	p=[["Golpe Vital","critd",.022],["Toxina","d_veneno",.02],["Esquiva","esq",.0025],["Oportunista","crit",.003]]},
{n="Inquisidor", el="sagrado", c1=Color(.62,.56,.42), c2=Color(.44,.36,.16), traje="placa", armas=["martelo","espada"], d="Reza a um deus que morreu com a Árvore.", h=[
	["Martelo da Fé","arco",2.4,8,0.0,{r=3.4,a=2.2,k=4.0},"Golpe que atordoa."],["Lança de Luz","feixe",3.0,14,2.5,{l=14.0,w=1.6},"Raio dourado em linha."],
	["Consagração","zona",1.0,22,9.0,{r=6.0,t=8.0,cura=1},"Fere inimigos e cura você."],["Julgamento","alvo",6.0,28,8.0,{r=4.8,at=.8},"A luz desce como sentença."],
	["Martelos Orbitais","orbita",.8,24,12.0,{n=3,t=10.0,r=3.4},"Três martelos giram ao redor."],["Bênção","furia",0.0,18,16.0,{t=10.0,b={"dano":.3,"regen":2.0,"res":.2}},"A última prece atendida."]],
	p=[["Devoção","d_sagrado",.02],["Fé Inabalável","res",.004],["Misericórdia","regen",.04],["Zelo","dano",.012]]},
{n="Druida", el="veneno", c1=Color(.32,.26,.16), c2=Color(.22,.38,.14), traje="pele", armas=["cajado","manoplas"], d="Ainda escuta as raízes chorarem.", h=[
	["Espinheiro","nova",2.0,8,1.2,{r=4.2},"Espinhos brotam ao redor."],["Matilha","invoca",1.1,26,12.0,{m="lobo",n=3,t=45.0},"Três lobos da floresta."],
	["Raízes Famintas","zona",1.0,20,8.0,{r=5.5,t=6.0,pren=1},"Prende e perfura."],["Enxame","orbita",.65,20,11.0,{n=7,t=10.0,r=2.8},"Vespas em volta de você."],
	["Guardião de Casca","invoca",2.2,40,24.0,{m="ent",n=1,t=45.0},"Um ente antigo desperta."],["Seiva","furia",0.0,16,15.0,{t=8.0,b={"regen":5.0,"vida":.25}},"O último verde do mundo."]],
	p=[["Irmandade","servo",.03],["Casca Grossa","armad",.02],["Renovo","regen",.05],["Espinhos","espinho",.08]]},
{n="Andarilho do Vazio", el="vazio", c1=Color(.14,.10,.22), c2=Color(.26,.10,.44), traje="manto", armas=["espada","varinha"], d="Voltou do outro lado, mas não por inteiro.", h=[
	["Rasgo Dimensional","feixe",2.4,9,0.6,{l=10.0,w=1.8},"Abre um corte na realidade."],["Colapso","zona",1.2,24,9.0,{r=5.5,t=4.0,pux=1},"Um buraco com fome."],
	["Atravessar","investida",2.2,10,3.0,{r=12.0,inv=1,tp=1},"Caminha por fora do mundo."],["Olhos do Abismo","orbita",.9,24,12.0,{n=3,t=9.0,r=4.0},"Algo te observa e te protege."],
	["Ecos de Si","invoca",1.4,34,20.0,{m="espectro",n=3,t=30.0},"Três versões que não sobreviveram."],["Horizonte Negro","nova",4.6,34,12.0,{r=8.5,pux=1},"Tudo cai para dentro."]],
	p=[["Entropia","d_vazio",.02],["Desapego","esq",.0025],["Fome","leech",.0006],["Distorção","cdr",.003]]},
{n="Elegista", el="alma", c1=Color(.30,.24,.30), c2=Color(.46,.22,.30), traje="manto", armas=["alaude","sino"], d="Canta para que os mortos não fiquem a sós.", h=[
	["Nota Partida","proj",1.2,7,0.0,{n=3,sp=13.0,hom=1,esp=.6,m="nota"},"Notas que buscam corações."],["Acorde Menor","nova",2.6,14,4.0,{r=6.0,at=.6},"Onda sonora que atordoa."],
	["Réquiem","zona",1.0,24,10.0,{r=7.0,t=8.0,cura=1},"Quem ouve, descansa."],["Coro dos Ausentes","invoca",1.2,30,18.0,{m="espectro",n=3,t=35.0},"Vozes que ainda te amam."],
	["Marcha","furia",0.0,16,15.0,{t=12.0,b={"vatq":.25,"vel":.25,"dano":.35}},"O ritmo de quem não desiste."],["Dó de Peito","feixe",5.6,28,8.0,{l=16.0,w=3.2},"Um grito em linha reta."]],
	p=[["Harmonia","area",.004],["Inspiração","espreg",.03],["Companhia","servo",.025],["Lamento","d_alma",.02]]},
{n="Hemomante", el="sangue", c1=Color(.34,.10,.12), c2=Color(.46,.05,.08), traje="manto", armas=["chicote","adagas"], d="Paga cada milagre com o próprio pulso.", h=[
	["Açoite Rubro","arco",2.3,7,0.0,{r=5.2,a=1.5},"Chicote de sangue, longo alcance."],["Lança Carmesim","proj",3.4,14,2.2,{n=1,pi=9,sp=24.0,m="osso"},"Perfura e bebe."],
	["Transfusão","cadeia",1.7,14,4.0,{j=7,r=8.0,cura=1},"Rouba vida de sete alvos."],["Poça Viva","zona",1.0,20,8.0,{r=5.0,t=7.0,cura=1},"O chão sangra por você."],
	["Pacto Escarlate","furia",0.0,0,14.0,{t=9.0,vidac=.2,b={"dano":.8,"leech":.04}},"Sacrifica 20% da vida por poder."],["Eclosão","nova",4.4,28,9.0,{r=6.5},"O sangue ouve o chamado."]],
	p=[["Anemia Alheia","leech",.001],["Sangue Quente","d_sangue",.02],["Coração Dobrado","vida",.018],["Hemorragia","critd",.016]]},
{n="Piromante", el="fogo", c1=Color(.30,.14,.10), c2=Color(.60,.18,.05), traje="manto", armas=["varinha","cajado"], d="O fogo foi a única coisa que não o abandonou.", h=[
	["Bola de Fogo","proj",2.4,9,0.0,{n=1,sp=17.0,ex=3.0},"Explode no impacto."],["Pilar de Chamas","alvo",3.6,16,3.0,{r=3.2,at=.45},"Coluna que irrompe do chão."],
	["Rastro Ígneo","investida",2.0,12,4.0,{r=9.0,rastro=1},"Deixa o caminho em brasas."],["Coroa Solar","orbita",.8,22,12.0,{n=6,t=9.0,r=3.0},"Seis sóis pequenos."],
	["Meteoro","alvo",8.5,36,11.0,{r=6.0,at=1.1},"O fim, em miniatura."],["Incêndio","zona",1.3,26,9.0,{r=6.0,t=7.0},"Queima até não restar nada."]],
	p=[["Piromania","d_fogo",.022],["Combustão","critd",.016],["Brasa Interna","esp",.02],["Fornalha","area",.004]]},
{n="Monge", el="sagrado", c1=Color(.52,.34,.16), c2=Color(.60,.42,.16), traje="pele", armas=["manoplas","lanca"], d="Fez voto de silêncio no dia em que tudo gritou.", h=[
	["Punhos do Sino","arco",1.9,6,0.0,{r=2.8,a=1.7,x2=1,k=3.0},"Sequência que ressoa."],["Chute Ascendente","investida",2.8,10,3.0,{r=7.0},"Atravessa a multidão."],
	["Palma do Trovão","nova",3.0,16,5.0,{r=5.5,k=9.0,el="raio"},"Onda de choque."],["Sete Batidas","cadeia",2.0,18,5.0,{j=7,r=8.0},"Sete golpes, sete alvos."],
	["Meditação","furia",0.0,8,15.0,{t=8.0,b={"regen":4.0,"esq":.25,"vatq":.3}},"O centro imóvel."],["Punho da Montanha","alvo",7.0,30,10.0,{r=5.0,at=.6},"Um punho de luz desce."]],
	p=[["Fluidez","esq",.003],["Cadência","vatq",.007],["Vigor","vida",.015],["Clareza","espreg",.03]]},
]
## fusao[i][j-i-1] para i<j
const F := [
["Baluarte Rubro","Guarda-Túmulos","Sapador","Escudo Rúnico","Pára-Trovões","Sentinela Glacial","Cavaleiro da Morte","Patrulheiro","Mosqueteiro","Carrasco Velado","Cruzado","Guardião da Casca","Portão Vazio","Porta-Estandarte","Templário Rubro","Cavaleiro Ígneo","Punho de Aço"],
["Algoz","Mina Viva","Rasga-Runas","Filho do Trovão","Urso-Branco","Devorador","Predador","Desperado","Açougueiro","Fanático","Bersarque Selvagem","Fera do Vazio","Skald","Senhor da Carnificina","Forja-Fúria","Punho Rubro"],
["Coveiro de Pólvora","Ceifador Astral","Foice da Tormenta","Colhedor Pálido","Senhor da Morte","Caça-Almas","Último Disparo","Morte Silenciosa","Anjo da Morte","Podador","Barqueiro","Coveiro Cantor","Ceifa Escarlate","Foice Solar","Monge Fúnebre"],
["Artífice","Bombardeiro da Tormenta","Quebra-Gelo","Mestre-Pestilento","Armadilheiro","Artilheiro","Sabotador","Purificador","Semeador de Pólvora","Implosor","Fogueteiro","Bomba de Sangue","Cataclismo","Punho-Dinamite"],
["Tecelão de Raios","Astrônomo Gélido","Lich","Arqueiro Arcano","Atirador Rúnico","Ilusionista","Teurgo","Oráculo Verde","Arquimago do Nada","Encantador","Feiticeiro Escarlate","Magistrado do Sol","Místico"],
["Senhor da Nevasca","Voz da Tumba","Falcão da Tormenta","Pistola-Trovão","Relâmpago Negro","Arauto","Xamã","Fenda Elétrica","Maestro da Tormenta","Pulso Vivo","Arauto do Céu Ardente","Punho do Trovão"],
["Rei Pálido","Caçador do Norte","Bala de Prata","Frio na Espinha","Vidraceiro Santo","Raiz de Inverno","Zero Absoluto","Voz de Cristal","Sangue Frio","Eclipse","Monge da Neve"],
["Rastreador de Ossos","Coveiro Armado","Praga Silenciosa","Exumador","Senhor do Lodo","Apodrecido","Regente do Cortejo","Vampiro","Cremador","Monge dos Ossos"],
["Franco-Atirador","Espreitador","Caça-Bruxas","Guarda-Florestal","Caçador de Fendas","Menestrel Errante","Farejador","Flecha Ígnea","Olho Sereno"],
["Assassino de Aluguel","Padre Armado","Fora da Lei","Tiro Fantasma","Bardo de Saloon","Duelista Rubro","Cano Quente","Punho e Chumbo"],
["Penitente","Víbora","Sem-Rosto","Sussurro","Lâmina Sedenta","Cinza na Sombra","Mão Invisível"],
["Hierofante","Herege","Cantor de Salmos","Mártir","Chama Sagrada","Paladino do Silêncio"],
["Raiz do Abismo","Trovador da Mata","Flor Carnívora","Queimada","Ancião da Montanha"],
["Eco do Fim","Coração Oco","Estrela Morta","Punho do Nada"],
["Ópera Rubra","Canto da Fênix","Voto de Silêncio"],
["Sangue em Brasa","Pulso de Ferro"],
["Punho da Fênix"]]
const RUNAS := {
	"multi": ["Multiplicação","+2 projéteis, golpes ou servos"], "amplo": ["Vastidão","+40% de área"], "veloz": ["Urgência","-35% de recarga e de custo"],
	"brutal": ["Brutalidade","+70% de dano, +50% de custo"], "eco": ["Eco","35% de chance de repetir de graça"], "vamp": ["Vampirismo","acertos curam 1,5% da vida"],
	"exec": ["Execução","dano dobrado abaixo de 35% de vida"], "cruel": ["Crueldade","+25% de chance crítica"], "explode": ["Detonação","quem morre explode"],
	"puxa": ["Gravidade","puxa os alvos para o centro"], "trans": ["Transmutação","troca o elemento pelo da outra classe"], "gratis": ["Sobriedade","não custa espírito, -15% de dano"],
}
const SLOTS_RUNA := [5, 25, 100]
static func fusao(a: int, b: int) -> String:
	if a < 0 or b < 0: return C[maxi(a, b)].n
	return F[mini(a, b)][absi(a - b) - 1]
