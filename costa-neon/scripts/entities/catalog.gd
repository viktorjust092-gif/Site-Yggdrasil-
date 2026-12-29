class_name Catalog
## Catálogo de veículos: cada linha é um modelo com dimensões, desempenho e preço próprios.
## fam | id | nome | comprimento | largura | altura | massa | aceleração | vel. máx (m/s) | aderência | preço | extras

const FAM_NAMES := {"sport": "Superesportivos", "coupe": "Muscle e cupês", "sedan": "Sedãs", "hatch": "Compactos", "wagon": "Peruas", "suv": "SUVs e jipes", "pickup": "Picapes", "van": "Furgões", "truck": "Caminhões", "bus": "Ônibus", "moto": "Motos", "boat": "Barcos", "air": "Aeronaves", "police": "Polícia"}
const ORDER: Array[String] = ["sport", "coupe", "sedan", "hatch", "wagon", "suv", "pickup", "van", "truck", "bus", "moto", "boat", "air"]

const T := """
sport|esportivo|Vésper Spyder|4.35|1.92|1.18|1250|11.5|62|1.45|48000|open
sport|falena|Falena GT|4.40|1.94|1.16|1280|12.4|66|1.50|72000|
sport|kraken|Kraken RS|4.55|2.00|1.14|1350|13.6|72|1.55|118000|spoiler
sport|zenite|Zênite V12|4.70|2.02|1.15|1480|14.2|76|1.55|185000|
sport|marejo|Marejo Roadster|4.05|1.78|1.20|1020|9.6|54|1.42|29000|open
sport|corisco|Corisco 911R|4.30|1.86|1.24|1300|12.0|67|1.48|84000|spoiler
sport|lamina|Lâmina S|4.50|1.98|1.12|1220|13.0|70|1.52|99000|
sport|aurora|Aurora Elétrica|4.60|1.96|1.20|1650|15.5|64|1.46|125000|
sport|tucunare|Tucunaré Targa|4.38|1.90|1.17|1290|11.8|63|1.44|66000|open stripes
sport|vendaval|Vendaval LM|4.75|2.06|1.08|1080|16.0|80|1.65|320000|spoiler stripes
sport|brisa|Brisa Cabrio|3.95|1.72|1.24|980|8.2|49|1.36|21000|open
sport|obsidiana|Obsidiana|4.62|2.04|1.13|1400|14.6|75|1.55|240000|spoiler
sport|solar|Solar Speedster|4.20|1.88|1.10|1050|12.6|65|1.50|78000|open stripes
coupe|muscle|Trovão V8|4.85|1.98|1.36|1650|10.0|55|1.22|34000|stripes scoop
coupe|bufalo|Búfalo 69|4.95|2.00|1.34|1700|10.8|56|1.18|42000|stripes scoop
coupe|cobalto|Cobalto SS|4.75|1.92|1.36|1580|9.4|53|1.24|28000|scoop
coupe|jaguatirica|Jaguatirica|4.60|1.90|1.32|1450|9.8|56|1.32|37000|
coupe|carcara|Carcará R/T|5.05|2.02|1.33|1780|11.6|58|1.16|52000|stripes scoop spoiler
coupe|ventura|Ventura 2+2|4.55|1.84|1.34|1380|8.6|52|1.34|24000|
coupe|noturno|Noturno Coupé|4.70|1.90|1.35|1520|9.6|57|1.36|45000|
coupe|deriva|Deriva 86|4.25|1.76|1.29|1180|8.8|50|1.20|19500|spoiler
coupe|imperial|Imperial Dois Portas|5.30|2.02|1.36|1850|8.4|50|1.14|31000|
coupe|ciclone|Ciclone Turbo|4.45|1.82|1.32|1340|10.6|58|1.38|47000|spoiler stripes
sedan|sedan|Comodoro|4.65|1.86|1.44|1450|7.2|44|1.22|14000|
sedan|capital|Capital LX|4.90|1.90|1.46|1600|7.8|48|1.24|23000|
sedan|taxi|Táxi Amarelinho|4.65|1.86|1.46|1480|7.4|45|1.24|15000|taxi
sedan|diplomata|Diplomata|5.20|1.96|1.48|1850|8.8|52|1.28|58000|
sedan|garoa|Garoa 1.6|4.35|1.74|1.44|1180|6.2|41|1.18|8200|
sedan|tigre|Tigre M-Sport|4.75|1.90|1.42|1580|10.4|60|1.40|61000|spoiler
sedan|sabia|Sabiá Clássico|4.50|1.76|1.45|1220|5.8|38|1.12|7200|
sedan|lumen|Lúmen Elétrico|4.80|1.92|1.42|1800|11.6|54|1.36|54000|
sedan|presidente|Presidente Limo|7.20|1.98|1.50|2600|6.4|42|1.12|95000|
sedan|rally|Relâmpago Rally|4.40|1.82|1.44|1320|10.2|54|1.50|46000|spoiler stripes
sedan|aposentado|Vovô Marquês|5.10|1.94|1.50|1750|5.6|37|1.08|6400|
hatch|pipoca|Pipoca 1.0|3.60|1.62|1.48|860|5.6|37|1.18|4500|
hatch|moleque|Moleque GTI|3.95|1.74|1.42|1120|8.8|50|1.38|18500|spoiler
hatch|joaninha|Joaninha|3.85|1.60|1.46|820|5.0|35|1.14|5200|
hatch|bolha|Bolha Elétrica|3.45|1.60|1.54|1050|7.6|38|1.24|12500|
hatch|periquito|Periquito|3.75|1.66|1.46|920|6.0|40|1.20|6100|
hatch|fagulha|Fagulha R|4.05|1.80|1.41|1200|10.0|54|1.44|32000|spoiler stripes
hatch|maracuja|Maracujá Cross|4.00|1.76|1.56|1150|6.6|42|1.26|11200|rack
wagon|familia|Família SW|4.85|1.84|1.48|1550|7.0|44|1.20|13500|rack
wagon|surfista|Surfista Woodie|4.90|1.88|1.52|1600|6.4|41|1.14|16800|rack
wagon|expresso|Expresso Avant|4.90|1.90|1.44|1650|10.8|58|1.40|64000|
suv|suv|Jacaré 4x4|4.75|2.02|1.82|2050|7.6|45|1.25|27000|rack spare
suv|sucuri|Sucuri XL|5.30|2.08|1.90|2500|7.8|46|1.18|52000|rack
suv|mandacaru|Mandacaru Trail|4.10|1.84|1.86|1600|7.0|40|1.30|22000|spare open4
suv|onca|Onça Sport|4.70|2.00|1.70|1950|10.2|55|1.34|71000|
suv|capivara|Capivara|4.40|1.86|1.68|1500|6.8|43|1.22|17500|rack
suv|blindado|Rinoceronte Blindado|5.10|2.14|1.96|3400|6.4|38|1.20|110000|
suv|duna|Duna Buggy|3.70|1.86|1.62|900|9.4|44|1.36|19000|open4
suv|serra|Serra Luxo|4.95|2.04|1.80|2200|9.0|52|1.28|88000|rack
suv|gaviao|Gavião Coupé SUV|4.80|2.02|1.64|2000|11.4|58|1.36|97000|spoiler
pickup|jumento|Jumento 1.8|4.60|1.76|1.56|1250|6.4|41|1.18|11800|
pickup|touro|Touro Bravo|5.60|2.04|1.86|2300|8.2|46|1.20|39000|
pickup|sertao|Sertão Diesel|5.30|1.98|1.84|2100|7.4|44|1.22|31000|rack
pickup|marreta|Marreta 4500|6.10|2.20|2.02|3000|7.6|42|1.16|58000|
pickup|caicara|Caiçara Retrô|4.90|1.88|1.68|1600|6.8|41|1.14|16500|stripes
pickup|raptor|Carrasco Off-Road|5.50|2.16|1.96|2350|10.2|50|1.34|76000|stripes
pickup|frete|Freteiro|4.75|1.80|1.70|1450|5.8|37|1.14|9800|
van|van|Mula Furgão|5.20|2.06|2.20|2300|6.2|38|1.15|21000|
van|kombina|Kombina Praiana|4.50|1.86|1.96|1400|5.0|34|1.08|15500|stripes
van|escolar|Van Escolar|5.40|2.04|2.24|2400|5.8|36|1.12|18500|stripes
van|sorvete|Furgão do Sorvete|5.10|2.04|2.30|2350|5.2|33|1.10|24000|stripes
van|entrega|Zapt Entregas|5.00|2.00|2.24|2100|6.6|39|1.16|19800|
truck|bau|Baú Médio|7.20|2.30|3.00|5200|5.2|33|1.05|46000|box
truck|carreta|Titã Cavalo Mecânico|6.60|2.50|3.10|7500|6.0|34|1.05|98000|tractor
truck|cegonha|Gigante Truck|9.40|2.50|3.40|9000|4.6|31|1.00|125000|box axle
truck|cacamba|Caçamba Basculante|7.60|2.50|2.90|8200|4.8|30|1.05|84000|dump axle
truck|lixo|Coletor Municipal|7.40|2.44|3.00|7800|4.4|28|1.02|62000|dump
truck|tanque|Tanque Petro|9.00|2.50|3.00|9200|4.6|30|0.98|115000|tank axle
truck|bombeiro|Bombeiro Autobomba|7.90|2.46|3.00|7600|6.2|37|1.12|140000|box siren
truck|plataforma|Plataforma Reboque|7.80|2.36|2.60|5600|5.4|34|1.05|57000|flat
truck|blindex|Carro-Forte|6.20|2.34|2.80|6400|5.6|34|1.08|130000|box
bus|onibus|Ônibus Circular|10.40|2.54|3.10|9800|4.6|30|1.00|90000|
bus|leito|Leito Interestadual|11.60|2.56|3.60|11500|4.8|35|1.00|160000|
bus|micro|Micro-ônibus|7.20|2.24|2.70|5200|5.2|33|1.04|52000|
moto|vespinha|Zumbido 125|1.85|0.66|1.10|120|6.6|27|1.20|3200|scooter
moto|street|Rua 300|2.05|0.74|1.12|165|10.0|44|1.35|8900|
moto|ninja|Kage 1000R|2.08|0.72|1.14|205|17.0|78|1.52|39000|fairing
moto|chopper|Estradeira 1600|2.45|0.86|1.10|320|9.6|48|1.16|31000|chopper
moto|trilha|Calango 450|2.20|0.80|1.24|135|12.0|40|1.34|11500|dirt
moto|cafe|Café Racer|2.10|0.72|1.06|185|11.4|52|1.38|16500|
moto|turismo|Horizonte GT|2.50|0.92|1.36|360|10.6|56|1.30|44000|fairing
moto|eletrica|Faísca E|2.00|0.70|1.10|175|15.0|50|1.42|24000|
moto|hyper|Vespeiro H2|2.10|0.74|1.14|215|20.0|88|1.55|92000|fairing
moto|entregador|Motoboy 160|2.00|0.74|1.12|130|7.6|32|1.28|5400|box
moto|policial|Moto Tática|2.25|0.88|1.30|290|12.6|60|1.40|36000|fairing siren
boat|lancha|Marlim 32|7.2|2.4|1.6|1500|9.5|32|1|68000|
boat|jet|Jet Pirata|3.2|1.2|1.1|380|13.0|34|1|14500|jet
boat|iate|Iate Miragem|13.5|3.8|3.4|6500|5.6|24|1|420000|cabin
boat|pesca|Traineira Santa Rita|9.0|3.0|2.8|4200|4.6|15|1|36000|cabin
boat|catarina|Ofensiva Offshore|10.2|2.6|1.5|2400|13.5|44|1|155000|
air|ultraleve|Mosquito Ultraleve|3.6|1.4|3.4|260|6.5|27|1|24000|plane delta
air|bis|14-Bis de Santos Dumont|8.4|1.0|3.5|290|5.5|21|1|95000|plane bis
air|cessna|Andorinha 172|8.0|1.2|2.75|1050|8.0|62|1|120000|plane
air|biplano|Canarinho 1932|6.8|1.0|2.7|820|9.5|56|1|140000|plane acro tail
air|hidro|Garça Anfíbia|8.2|1.2|4.0|1250|8.4|60|1|175000|plane boia
air|helico|Beija-Flor 300|9.0|1.9|2.9|1400|9.0|58|1|210000|heli
air|acrobata|Libélula Acrobática|6.4|0.9|2.3|750|14.0|92|1|240000|plane acro tail stripes
air|helivip|Gavião VIP|11.2|2.2|3.3|2600|8.6|72|1|480000|heli
air|jatinho|Fragata Bimotor|11.4|1.65|4.2|3600|10.0|98|1|520000|plane
air|helico_pm|Falcão da Polícia|9.6|2.0|3.0|1700|10.0|66|1|650000|heli armed
air|jato|Cometa Executivo|15.0|2.0|4.8|6500|13.0|140|1|1400000|plane jet
air|cargueiro|Baleia Cargueira|21.0|3.4|7.6|24000|7.5|92|1|2100000|plane big
air|caca|Caça Carcará|14.0|1.9|4.6|7800|26.0|190|1|3500000|plane jet armed acro
air|boeing|Gigante 900|34.0|3.8|11.4|52000|8.5|150|1|5200000|plane jet big
air|asa|Asa Negra Furtiva|13.0|2.9|2.8|15000|17.0|170|1|8800000|plane jet armed
police|viatura|Interceptor|4.80|1.94|1.48|1650|10.4|54|1.42|0|
police|viatura_suv|Interceptor SUV|5.00|2.04|1.82|2150|9.8|50|1.36|0|
police|blindado_pm|Blindado Tático|5.60|2.20|2.30|4200|7.8|42|1.25|0|
"""

## frações do comprimento: base do para-brisa, topo, fim do teto, base do vidro traseiro; e alturas relativas
const GEO := {
	"sport": [-0.17, -0.02, 0.13, 0.36, 0.80, 0.86, 0.90, 0.54, 0.34],
	"coupe": [-0.124, 0.01, 0.196, 0.381, 0.96, 0.98, 0.98, 0.74, 0.37],
	"sedan": [-0.183, -0.043, 0.204, 0.333, 0.95, 0.98, 1.02, 0.70, 0.34],
	"hatch": [-0.22, -0.07, 0.34, 0.455, 0.94, 0.97, 0.98, 0.70, 0.31],
	"wagon": [-0.183, -0.05, 0.385, 0.47, 0.95, 0.98, 1.00, 0.70, 0.34],
	"suv": [-0.179, -0.074, 0.425, 0.476, 1.12, 1.14, 1.16, 0.88, 0.42],
	"pickup": [-0.20, -0.10, 0.09, 0.12, 1.06, 1.10, 1.10, 0.84, 0.41],
	"van": [-0.337, -0.21, 0.471, 0.485, 1.20, 1.24, 1.24, 0.92, 0.38],
}

## voo: [estol m/s, rolagem rad/s, arfagem rad/s, inclinação máxima assistida, envergadura/2, altura do solo ao eixo das asas, recuo do centro da caixa da asa, corda média]
const VOO := {
	"ultraleve": [8.0, 1.5, 1.0, 0.80, 5.0, 3.25, 0.2, 1.6], "bis": [7.0, 0.8, 0.6, 0.45, 5.6, 2.4, 0.2, 2.4], "cessna": [17.0, 1.9, 1.1, 0.95, 5.5, 2.05, -0.7, 1.4], "biplano": [14.0, 3.0, 1.7, 1.10, 4.6, 1.8, -0.6, 1.6],
	"hidro": [17.0, 1.7, 1.0, 0.90, 5.5, 3.30, -0.7, 1.4], "acrobata": [18.0, 5.4, 2.6, 1.15, 3.9, 1.05, -0.3, 1.2], "jatinho": [27.0, 1.7, 0.95, 0.90, 7.3, 1.35, -0.4, 1.8], "jato": [34.0, 1.9, 1.0, 0.95, 7.5, 1.3, 0.8, 2.2],
	"cargueiro": [30.0, 0.95, 0.62, 0.70, 13.3, 4.25, -0.8, 2.8], "caca": [44.0, 4.4, 2.1, 1.20, 4.4, 1.6, 1.8, 3.4], "boeing": [46.0, 0.85, 0.52, 0.62, 17.0, 3.0, 0.6, 4.6], "asa": [40.0, 1.8, 1.1, 1.00, 12.6, 1.6, 1.6, 4.2],
}

## pintura de fábrica das aeronaves: principal e secundária
const COR_AR := {"ultraleve": ["e8154f", "f4f4f0"], "bis": ["8a5a2a", "d9cba4"], "cessna": ["c81e2e", "f4f4f0"], "biplano": ["f2b411", "f1ead6"], "hidro": ["0f7fb8", "f4f4f0"], "helico": ["12a08c", "f4f4f0"], "acrobata": ["2348d8", "f7f3e8"],
	"helivip": ["23252b", "e9e6df"], "jatinho": ["17356e", "f4f4f0"], "helico_pm": ["0c1230", "f2f2f2"], "jato": ["1d1f26", "f6f4ee"], "cargueiro": ["e8701a", "d8dbdc"], "caca": ["76868f", "c9ced2"], "boeing": ["c2185b", "f7f7f5"], "asa": ["15161a", "2a2d33"]}

static func build() -> Dictionary:
	var out := {}
	for line in T.strip_edges().split("\n"):
		var q := line.split("|")
		var fam: String = q[0]
		var fl := q[11].split(" ", false)
		var l := q[3].to_float()
		var w := q[4].to_float()
		var h := q[5].to_float()
		var s := {id = q[1], fam = fam, nome = q[2], l = l, w = w, roof = h, mass = q[6].to_float(), acc = q[7].to_float(), top = q[8].to_float(), grip = q[9].to_float(), price = q[10].to_int(), fl = fl, steer = 0.54}
		var g := fam
		if fam == "police":
			g = {"viatura": "sedan", "viatura_suv": "suv", "blindado_pm": "van"}[q[1]]
			s.police = true
		if fam == "air":
			s.air = true; s.r = 0.3; s.zf = -l * 0.2; s.zr = l * 0.1; s.belt = h * 0.62; s.nose = 0.9
			for k in fl: s[k] = true
			s.voo = VOO.get(q[1], VOO.cessna)
			if COR_AR.has(q[1]): s.cor = Color(COR_AR[q[1]][0]); s.cor2 = Color(COR_AR[q[1]][1])
		elif fam == "boat":
			s.boat = true; s.r = 0.3; s.zf = -l * 0.28; s.zr = l * 0.28; s.belt = 1.0
			if "jet" in fl: s.belt = 0.7
		elif fam == "moto":
			s.r = 0.27 if "scooter" in fl else 0.33; s.zf = -l * 0.35; s.zr = l * 0.35; s.belt = 0.86; s.nose = 0.86; s.steer = 0.62; s.moto = true
		elif fam in ["truck", "bus"]:
			s.r = 0.50; s.zf = -l * 0.5 + (1.35 if fam == "truck" else 2.2); s.zr = l * 0.5 - (1.5 if fam == "truck" else 2.6); s.belt = h * 0.62; s.nose = 0.95; s.steer = 0.50; s.big = true
		else:
			var e: Array = GEO[g]
			var k := clampf(h / {"sport": 1.17, "coupe": 1.36, "sedan": 1.44, "hatch": 1.46, "wagon": 1.48, "suv": 1.82, "pickup": 1.84, "van": 2.20}[g], 0.86, 1.12)
			s.geo = g
			s.c0 = e[0] * l; s.c1 = e[1] * l; s.c2 = e[2] * l; s.c3 = e[3] * l
			s.hood = e[4] * k; s.belt = e[5] * k; s.tail = e[6] * k; s.nose = e[7] * k
			s.r = e[8] * lerpf(1.0, k, 0.5)
			s.zf = -l * 0.305; s.zr = l * 0.298
			if "open" in fl: s.c0 = -0.126 * l; s.c1 = -0.02 * l; s.c2 = 0.17 * l; s.c3 = 0.29 * l
			if q[1] == "presidente": s.c0 = -0.24 * l; s.c1 = -0.16 * l; s.c2 = 0.30 * l; s.c3 = 0.385 * l; s.zf = -l * 0.36; s.zr = l * 0.34
			if q[1] == "kombina": s.c0 = -0.455 * l; s.c1 = -0.36 * l; s.nose = 0.98
			if q[1] == "joaninha": s.c0 = -0.17 * l; s.c1 = -0.05 * l; s.c2 = 0.16 * l; s.c3 = 0.40 * l; s.nose = 0.60
			s.open = "open" in fl or "open4" in fl
		out[q[1]] = s
	return out

static func ids(fam: String) -> Array:
	var o := []
	for k: String in CarMesh.SPECS:
		if CarMesh.SPECS[k].fam == fam: o.append(k)
	o.sort_custom(func(a: String, b: String) -> bool: return CarMesh.SPECS[a].price < CarMesh.SPECS[b].price)
	return o

## sorteio do tráfego conforme bairro
static func traffic_pick(d: MapData.D) -> String:
	var r := randf()
	var f := "sedan"
	match d:
		MapData.D.PORTO: f = "truck" if r < 0.38 else ("van" if r < 0.55 else ("pickup" if r < 0.8 else "sedan"))
		MapData.D.ORLA, MapData.D.PRAIA: f = "sport" if r < 0.30 else ("coupe" if r < 0.45 else ("moto" if r < 0.60 else ("suv" if r < 0.78 else ("wagon" if r < 0.86 else "hatch"))))
		MapData.D.CENTRO: f = "sedan" if r < 0.38 else ("hatch" if r < 0.55 else ("bus" if r < 0.62 else ("moto" if r < 0.76 else ("van" if r < 0.86 else "suv"))))
		_: f = "hatch" if r < 0.25 else ("sedan" if r < 0.45 else ("pickup" if r < 0.62 else ("suv" if r < 0.78 else ("wagon" if r < 0.86 else ("moto" if r < 0.95 else "coupe")))))
	if d == MapData.D.CENTRO and r > 0.94: return "taxi"
	var a := ids(f)
	# os caros aparecem menos
	return a[mini(int(pow(randf(), 1.7) * a.size()), a.size() - 1)]
