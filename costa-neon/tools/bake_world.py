#!/usr/bin/env python3
"""Gera o arquipelago (40 x 25,6 km): relevo, distancia da costa, biomas, cidades e rodovias.
Saida: assets/world.bin (gzip), assets/world.json e assets/worldmap.png. Requer numpy, scipy e pillow."""
import gzip, heapq, json, math, os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
W, H, C = 1600, 1024, 25.0
OX, OZ = -W * C / 2, -H * C / 2
SEA = -1.4
R = np.random.RandomState(77)
K = 40000 / 1828.0
def wp(px, py): return ((px - 914) * K, (py - 585) * K)
def cell(x, z): return ((x - OX) / C - .5, (z - OZ) / C - .5)
ISL = [
 [(185,170),(260,140),(310,215),(330,310),(355,400),(425,460),(400,530),(340,590),(330,680),(345,770),(320,850),(245,885),(170,840),(150,700),(145,540),(160,420),(165,250)],
 [(405,190),(450,165),(505,200),(508,262),(480,260),(430,225)],
 [(545,240),(600,238),(668,225),(705,280),(760,340),(810,310),(860,215),(960,195),(1030,170),(1120,200),(1140,260),(1200,270),(1222,390),(1200,500),(1135,545),(1170,640),(1180,700),(1150,770),(1115,800),(1105,860),(1060,850),(990,795),(960,730),(900,690),(850,690),(835,770),(795,805),(730,765),(690,790),(620,835),(500,832),(430,720),(410,690),(425,620),(470,580),(560,545),(590,500),(520,490),(487,455),(483,360),(545,310)],
 [(1215,120),(1250,185),(1215,235),(1180,225),(1175,190)],
 [(1405,165),(1480,235),(1490,340),(1470,420),(1460,470),(1500,600),(1500,700),(1465,770),(1455,850),(1380,915),(1345,900),(1350,820),(1300,750),(1350,735),(1385,690),(1370,600),(1340,520),(1360,470),(1355,370),(1400,310),(1430,240)],
 [(1135,800),(1180,820),(1210,850),(1250,805),(1275,830),(1235,895),(1200,905),(1160,870)],
 [(780,900),(840,900),(815,965)], [(380,910),(395,880),(445,880),(440,915)], [(1310,940),(1365,960),(1355,1000),(1320,985)],
 [(640,-20),(760,15),(860,60),(820,100),(850,130),(920,150),(1010,120),(1060,95),(1190,100),(1250,60),(1325,40),(1270,-20)],
 [(525,1200),(525,1100),(560,1040),(630,1015),(700,1045),(735,1060),(755,1000),(830,985),(860,955),(950,990),(1030,1015),(1090,1030),(1180,1070),(1260,1080),(1320,1200)]]
TOWNS = [ # nome, px, py, quadras (120 m), estilo (MapData.D: 2 orla, 3 centro, 4 porto, 5 jardim)
 ("Porto Serrano",505,775,150,2),("Pedra Negra",625,310,110,4),("Nova Esperança",1075,250,230,3),("Baía Dourada",1140,420,130,2),("São Cristo",1075,770,140,5),
 ("Oeste Velho",300,480,190,3),("Barra Mansa",235,800,100,5),("Ponta Norte",240,225,64,5),("Las Brisas",1440,330,200,2),("Porto Leste",1415,765,170,4),
 ("Fronteira",990,60,150,3),("Vale do Sul",880,1060,220,3),("Maresias",640,1070,120,2),("Vila Boiadeira",640,650,60,5),("Arraial da Lagoa",852,268,56,5)]
# vilas e cidades menores: a posicao e um palpite, o gerador desliza ate o melhor terreno
VILAS = [("Santa Aurora",560,420,46,5),("Rio Manso",520,560,34,5),("Itapemar",455,690,52,2),("Pontal do Sal",590,810,30,2),("Campo Largo",720,660,44,5),
 ("Enseada Azul",760,775,38,2),("Morro Alto",830,450,36,5),("Santa Cecilia",905,300,40,5),("Praia do Forte",880,215,30,2),("Vila Prata",1010,520,42,5),
 ("Recanto",1110,560,32,5),("Boa Vista",1160,650,48,3),("Coqueiral",1110,860,34,2),("Angra Branca",985,770,30,2),("Barreiras",200,330,44,5),
 ("Sao Miguel",330,400,30,5),("Cachoeira",190,620,48,5),("Pedra do Sino",290,700,40,5),("Vila Mar",330,850,30,2),("Farol das Almas",490,210,24,2),
 ("Areia Branca",1410,480,46,2),("Solaria",1470,600,56,3),("Dunas",1395,880,34,5),("Mirante do Sol",1455,215,30,2),("Ilha Bela",1215,850,26,2),
 ("Marco Zero",820,55,34,5),("Vila do Gelo",1150,45,44,5),("Porto Frio",905,140,26,4),("Terra Roxa",1040,1090,48,5),("Alvorada",1240,1150,40,5),
 ("Barra do Sul",740,1110,40,2),("Ribeirao Fundo",560,1140,30,5)]
PISTAS = [("Oeste Velho",(-1,1)),("Las Brisas",(1,1)),("Porto Leste",(1,1)),("Fronteira",(1,-1)),("Vale do Sul",(1,1)),("Nova Esperança",(-1,1)),("Maresias",(-1,1))]
ACENTO = {"Santa Cecilia":"Santa Cecília","Sao Miguel":"São Miguel","Ribeirao Fundo":"Ribeirão Fundo"}
AIR = (-3300.0, 360.0, 1000.0, 260.0) # aeroporto: centro e meias extensoes
def noise(n, order=3):
    a = R.rand(int(H / n) + 3, int(W / n) + 3)
    z = nd.zoom(a, n, order=order, mode='nearest')
    return np.clip(z[:H, :W], 0, 1)
def fbm(n, o=5):
    s = np.zeros((H, W)); a = 1.; t = 0
    for _ in range(o):
        s += noise(max(n, 1)) * a; t += a; a *= .5; n = max(n // 2, 1)
    return s / t
S = 2
im = Image.new('L', (W * S, H * S), 0); dr = ImageDraw.Draw(im)
for p in ISL: dr.polygon([tuple(v * S for v in cell(*wp(*q))) for q in p], fill=255)
base = np.array(im.resize((W, H), Image.BOX)) / 255.
yy, xx = np.mgrid[0:H, 0:W].astype(float)
ax, ay = (fbm(64) - .5) * 60, (fbm(64) - .5) * 60
land = nd.map_coordinates(base, [yy + ay, xx + ax], order=1, mode='nearest') > .5
X = OX + (xx + .5) * C; Z = OZ + (yy + .5) * C
rad = np.hypot(X, Z)
land &= rad > 2150 + (fbm(32) - .5) * 700            # baia da capital
ring = (np.abs(X / 980) ** 4 + np.abs(Z / 980) ** 4) ** .25
city = ring < 1.09
def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
E = np.random.RandomState(5)                         # o litoral fecha antes da borda do mapa: nada de terra cortada
en = nd.zoom(E.rand(H // 24 + 3, W // 24 + 3), 24, order=3, mode='nearest')[:H, :W] * .65 + nd.zoom(E.rand(H // 8 + 3, W // 8 + 3), 8, order=3, mode='nearest')[:H, :W] * .35
bd = np.minimum(X - OX, np.minimum(-OX - X, np.minimum(Z - OZ, -OZ - Z)))
land &= bd > 250 + 480 * np.clip(en, 0, 1)
ridge = 1 - np.abs(fbm(96, 6) * 2 - 1) * 2.2
hills = fbm(48, 6)
wet = fbm(72, 4)
MTN = [(965,385,640,2600),(575,370,360,1900),(700,490,430,2300),(250,370,400,2700),(1455,620,430,2400),(900,20,300,2500),(960,1090,330,2300),(1050,620,300,1900),(610,745,170,1500),(260,680,260,1700),(1190,860,150,700),(450,215,130,700),(1210,190,140,600)]
mtn = np.zeros((H, W))
for px, py, h, s in MTN:
    x, z = wp(px, py); mtn = np.maximum(mtn, h * np.exp(-((X - x) ** 2 + (Z - z) ** 2) / (2 * s * s) * 1.6))
vx, vz = wp(965, 385); dv = np.hypot(X - vx, Z - vz)   # vulcao com cratera
def clean(land):
    lab, n = nd.label(land); sz = nd.sum(land, lab, range(1, n + 1))
    small = np.r_[False, sz < 60]
    return land & ~small[lab]
def relief(land):
    di = nd.distance_transform_edt(land) * C
    h = mtn * np.clip(.35 + ridge * .5 + hills * .45, .1, 1.25) + hills ** 2 * 60
    h = np.maximum(h, 600 * np.exp(-dv / 1500)) - 230 * np.exp(-(dv / 330) ** 2)
    return h * (smooth(40, 1400, di) * .9 + .1 * smooth(30, 300, di)), di
land = clean(land)
h0, d0 = relief(land)
# grade de quadras (120 m): terra, altura media e inclinacao
QX, QZ = 166, 106
def qgrid(a, order=1):
    j, i = np.mgrid[-QZ:QZ + 1, -QX:QX + 1]
    return nd.map_coordinates(a.astype(float), [(j * 120. - OZ) / C - .5, (i * 120. - OX) / C - .5], order=order, mode='nearest')
ql = qgrid(nd.uniform_filter(land.astype(float), 5)); qh = qgrid(nd.uniform_filter(h0, 5))
gy, gx = np.gradient(h0, C); qs = qgrid(nd.uniform_filter(np.hypot(gx, gy), 7))
qr = np.random.RandomState(9)
def qnoise(n):
    a = qr.rand(2 * QZ // n + 4, 2 * QX // n + 4); return nd.zoom(a, n, order=3, mode='nearest')[:2 * QZ + 1, :2 * QX + 1]
qn = qnoise(5) * .6 + qnoise(3) * .4
own = np.full(ql.shape, -1)                       # quadra -> cidade
ban = np.zeros(ql.shape, bool)
J, I = np.mgrid[-QZ:QZ + 1, -QX:QX + 1]
ban |= (np.abs(I) < 20) & (np.abs(J) < 20)        # capital e baia
ban |= (np.abs(I * 120 - AIR[0]) < AIR[2] + 420) & (np.abs(J * 120 - AIR[1]) < AIR[3] + 420)
ban |= np.hypot(I * 120 - vx, J * 120 - vz) < 1500
ban |= (np.abs(I) > QX - 8) | (np.abs(J) > QZ - 8)
def grow(i0, j0, n, idx):
    """cresce ate o tamanho pedido; onde a costa aperta, aterra um pouco do mar raso"""
    for lim in (.8, .5, .25, .05):
        r = _grow(i0, j0, n, lim)
        if len(r) >= n * .7: break
    for (i, j) in r: own[j + QZ, i + QX] = idx
    return r
def _grow(i0, j0, n, lim):
    """quadra a quadra a partir do centro, preferindo perto, plano e baixo"""
    near = nd.distance_transform_edt(own < 0) if (own >= 0).any() else np.full(ql.shape, 99.)
    q = [(0., i0, j0)]; seen = {(i0, j0)}; out = []
    while q and len(out) < n:
        c, i, j = heapq.heappop(q); out.append((i, j))
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            u, v = i + a, j + b
            if (u, v) in seen or abs(u) >= QX or abs(v) >= QZ: continue
            seen.add((u, v)); y, x = v + QZ, u + QX
            core = max(abs(u - i0), abs(v - j0)) <= 1
            if ban[y, x] or near[y, x] < 6 or (ql[y, x] < lim and not core): continue
            heapq.heappush(q, (math.hypot(u - i0, v - j0) * (.62 + .85 * qn[y, x]) + qh[y, x] * .035 + qs[y, x] * 14 + (0 if ql[y, x] > .97 else .8), u, v))
    S_ = set(out)
    for _ in range(2):                            # fecha buracos e corta pontas de uma quadra
        for (i, j) in list(S_):
            for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                u, v = i + a, j + b
                if (u, v) not in S_ and not ban[v + QZ, u + QX] and sum((u + c, v + d) in S_ for c, d in ((1, 0), (-1, 0), (0, 1), (0, -1))) >= 3: S_.add((u, v))
        for (i, j) in list(S_):
            if sum((i + c, j + d) in S_ for c, d in ((1, 0), (-1, 0), (0, 1), (0, -1))) <= 1 and max(abs(i - i0), abs(j - j0)) > 1: S_.discard((i, j))
    return sorted(S_)
T = []
for n, px, py, k, st in TOWNS:
    x, z = wp(px, py); i, j = round(x / 120), round(z / 120)
    T.append(dict(nome=n, i=i, j=j, st=st, cel=grow(i, j, k, len(T))))
for n, px, py, k, st in VILAS:
    x, z = wp(px, py); i, j = round(x / 120), round(z / 120)
    near = nd.distance_transform_edt(own < 0)
    best = None
    for a in range(-16, 17):
        for b in range(-16, 17):
            u, v = i + a, j + b
            if abs(u) > QX - 9 or abs(v) > QZ - 9: continue
            y, x_ = v + QZ, u + QX
            if ban[y, x_] or near[y, x_] < 11 or ql[y, x_] < .98: continue
            coast = ql[max(y - 4, 0):y + 5, max(x_ - 4, 0):x_ + 5].min()
            c = math.hypot(a, b) * .35 + qh[y, x_] * .06 + qs[y, x_] * 30 + (3.0 * coast if st == 2 else 0)
            if best is None or c < best[0]: best = (c, u, v)
    if best is None: print('sem lugar para', n); continue
    T.append(dict(nome=ACENTO.get(n, n), i=best[1], j=best[2], st=st, cel=grow(best[1], best[2], k, len(T))))
# povoados do interior: preenchem os vazios, sempre no ponto mais longe de tudo
NOMES = ["Lagoinha","Taquaral","Serra Verde","Buritizal","Capão Alto","Olho d'Água","Jatobá","Mangueiral","Pau-Brasil","Ipê Amarelo","Cachoeirinha","Três Marias","Bom Jesus","Aldeia Velha","Sapucaia","Vargem Grande","Canto da Serra","Barro Preto","Pedra Lisa","Santo Antônio","Vila Nova","Corredeira","Cruz Alta","Água Santa"]
for n in NOMES:
    near = nd.distance_transform_edt(own < 0)
    ok = ~ban & (ql > .985) & (qh < 190) & (qs < .15) & (near >= 13)
    if not ok.any(): print('povoados ate', n); break
    sc = np.where(ok, np.minimum(near, 26) - qs * 40 - qh * .012 + qn * 2, -1e9)
    y, x_ = np.unravel_index(sc.argmax(), sc.shape)
    i, j = int(I[y, x_]), int(J[y, x_])
    T.append(dict(nome=n, i=i, j=j, st=5, cel=grow(i, j, int(14 + 18 * qr.rand()), len(T))))
for t in T: t['r'] = max(2, math.ceil(math.sqrt(len(t['cel']) / math.pi)))
tm = np.zeros((H, W), bool)                       # mascara urbana em 25 m
for t in T:
    for i, j in t['cel']:
        x0, z0 = (i * 120 - 60 - OX) / C, (j * 120 - 60 - OZ) / C
        tm[int(math.floor(z0)):int(math.ceil(z0 + 4.8)), int(math.floor(x0)):int(math.ceil(x0 + 4.8))] = True
dT, (ny, nx) = nd.distance_transform_edt(~tm, return_indices=True); dT = dT * C
# cota de cada cidade: 0 no litoral, altitude natural arredondada no interior
qdi = qgrid(d0); lev = np.zeros((H, W))
for t in T:
    m = np.array([qh[j + QZ, i + QX] for i, j in t['cel']]); c = min(qdi[j + QZ, i + QX] for i, j in t['cel'])
    t['y'] = 0. if c < 420 or t['st'] in (2, 4) else round(float(np.clip(np.median(m) * .6, 0, 40)), 1)
    for i, j in t['cel']:
        x0, z0 = (i * 120 - 60 - OX) / C, (j * 120 - 60 - OZ) / C
        lev[int(math.floor(z0)):int(math.ceil(z0 + 4.8)), int(math.floor(x0)):int(math.ceil(x0 + 4.8))] = t['y']
lev = lev[ny, nx]
# pistas de pouso: retangulo plano perto da cidade
AIRS = [dict(nome="Aeroporto Internacional", x=AIR[0] - AIR[2], z=AIR[1] - AIR[3], w=AIR[2] * 2, h=AIR[3] * 2, t=-1)]
rA = np.zeros((H, W), bool)
def rect(m, x, z, w, h): m[int((z - OZ) / C):int((z + h - OZ) / C), int((x - OX) / C):int((x + w - OX) / C)] = True
rect(rA, AIRS[0]['x'], AIRS[0]['z'], AIRS[0]['w'], AIRS[0]['h'])
for n, (sx, sz) in PISTAS:
    k = next(q for q, t in enumerate(T) if t['nome'] == n); t = T[k]; best = None
    for a in range(-34, 35):
        for b in range(-34, 35):
            i, j = t['i'] + a, t['j'] + b                                   # canto: 10 x 3 quadras
            if abs(i) > QX - 14 or abs(j) > QZ - 8: continue
            y, x_ = j + QZ, i + QX
            if ban[y:y + 4, x_:x_ + 11].any() or ql[y:y + 3, x_:x_ + 10].min() < .75: continue
            if (own[y - 2:y + 5, x_ - 2:x_ + 12] >= 0).any(): continue
            d = math.hypot(i + 5 - t['i'], j + 1 - t['j'])
            c = d + qh[y:y + 3, x_:x_ + 10].max() * .12 + qs[y:y + 3, x_:x_ + 10].max() * 30
            if best is None or c < best[0]: best = (c, i, j)
    if best is None: print('sem pista em', n); continue
    r = dict(nome="Aeródromo de " + n, x=best[1] * 120 - 60, z=best[2] * 120 - 60, w=1200, h=360, t=k)
    AIRS.append(r); rect(rA, r['x'], r['z'], r['w'], r['h']); ban[best[2] + QZ - 1:best[2] + QZ + 5, best[1] + QX - 1:best[1] + QX + 12] = True
dA, (ay_, ax_) = nd.distance_transform_edt(~rA, return_indices=True); dA = dA * C
levA = np.zeros((H, W))
for r in AIRS:
    m = np.zeros((H, W), bool); rect(m, r['x'], r['z'], r['w'], r['h'])
    r['y'] = 0. if r['t'] < 0 or (d0[m].min() < 500 and dT[m].min() > 900) else T[r['t']]['y']; levA[m] = r['y']
    print('  pista', r['nome'], 'y', r['y'], 'h0 med %.0f' % np.median(h0[m]), 'costa %.0f' % d0[m].min())
levA = levA[ay_, ax_]
land = clean(land | (dT < 130) | (dA < 120))
fT, fA = 1 - smooth(100, 640, dT), 1 - smooth(60, 560, dA)
flat = np.maximum(fT, fA); goal = np.where(fT + fA > 0, (lev * fT ** 2 + levA * fA ** 2) / np.maximum(fT ** 2 + fA ** 2, 1e-9), 0)
goal = np.where(tm, lev, np.where(rA, levA, goal))
hh, di = relief(land)
do = nd.distance_transform_edt(~(land | city)) * C
sd = np.where(land | city, -nd.distance_transform_edt(land | city) * C, do)
hh = np.where(land, SEA + 1.5 * smooth(0, 70, di) + hh, SEA - np.minimum(do * .06, 28))
# morros colados nas cidades: e onde sobem as comunidades
bump = np.clip((qnoise(6) - .52) * 2.6, 0, 1); bump = nd.map_coordinates(bump, [(Z / 120 + QZ), (X / 120 + QX)], order=1, mode='nearest')
hh += np.where(land, bump * 92 * smooth(150, 480, dT) * (1 - smooth(700, 1500, dT)) * smooth(150, 500, di) * smooth(200, 500, dA), 0)
shoreh = SEA + 1.4 * smooth(0, 70, di)             # praia em frente das cidades do litoral
hh = np.where(land, hh * (1 - flat) + np.where(goal > .5, goal, shoreh) * flat, hh)
# rampas de aproximacao: nada de morro colado na cabeceira das pistas
for r in AIRS:
    big = r['t'] < 0; z0 = 480. if big else r['z'] + 270.; k, L = (.034, 4600.) if big else (.095, 3600.)
    for xe, sg in ((r['x'] + 40, -1), (r['x'] + r['w'] - 40, 1)):
        s_ = (X - xe) * sg; q_ = np.abs(Z - z0)
        cap = r['y'] + 1.5 + k * s_ + np.maximum(q_ - (110 + .11 * s_), 0) * .42 + smooth(L * .55, L, s_) * 700
        cap = np.where(s_ > 0, cap, 1e4)
        hh = np.where(land & (cap < hh + 40), -7. * np.logaddexp(-hh / 7., -cap / 7.), hh)
hh = np.where(tm | (dT < 45) & (di > 60), lev, hh); hh = np.where(rA, levA, hh)
gy, gx = np.gradient(hh, C); slope = np.hypot(gx, gy)
# ---------------- rodovias
G = 4; gw, gh = W // G, H // G; gc = C * G
def gcell(x, z): return int((x - OX) / gc), int((z - OZ) / gc)
th = hh[::G, ::G]; tw = (~land)[::G, ::G]
def low(m): return m[:gh * G, :gw * G].reshape(gh, G, gw, G).max((1, 3))
block = (rad[::G, ::G] < 1230) | low(dA < 50) | low(dT < 40)
town_nodes = set()
for t in T: town_nodes |= set(t['cel'])
exits = {}
def ex(name, tx, tz):
    if name == 'CAP':
        # pontes da capital: (no do anel, direcao)
        best = max([((-980., 120.), (-1, 0)), ((120., -980.), (0, -1)), ((600., 928.), (0, 1)), ((928., -600.), (1, 0))], key=lambda q: (q[1][0] * tx + q[1][1] * tz) / math.hypot(tx, tz))
        p, d = best
        if abs(d[0]): p = (d[0] * (980 ** 4 - p[1] ** 4) ** .25, p[1])
        else: p = (p[0], d[1] * (980 ** 4 - p[0] ** 4) ** .25)
        return dict(p=p, d=d, q=(p[0] + d[0] * 330, p[1] + d[1] * 330), node=None, y=0.)
    if name.startswith('AIR'):
        r = AIRS[int(name[3:] or 0)]; cx, cz = r['x'] + r['w'] / 2, r['z'] + r['h'] / 2
        if name == 'AIR': return dict(p=(AIR[0] + AIR[2] + 20, AIR[1] - 180), d=(1, 0), q=(AIR[0] + AIR[2] + 200, AIR[1] - 180), node=None, air=1, y=0.)
        o = []
        for d in ((1, 0), (-1, 0)):
            p = (cx + d[0] * (r['w'] / 2 + 10), r['z'] + 60.); q = (p[0] + d[0] * 180, p[1])
            if block[gcell(*q)[1], gcell(*q)[0]]: continue
            o.append((math.hypot(tx - q[0], tz - q[1]) + (900 if hs0(*q) < -.5 else 0), p, d, q))
        _, p, d, q = min(o)
        return dict(p=p, d=d, q=q, node=None, air=1, y=r['y'])
    t = next(t for t in T if t['nome'] == name); S_ = set(t['cel']); best = None
    dx, dz = tx - t['i'] * 120, tz - t['j'] * 120; l = math.hypot(dx, dz); dx /= l; dz /= l
    for i, j in t['cel']:
        for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if any((i + d[0] * k + a * d[1], j + d[1] * k + a * d[0]) in S_ for k in (1, 2, 3) for a in (-1, 0, 1)): continue
            q = (i * 120. + d[0] * 200, j * 120. + d[1] * 200); g = gcell(*q)
            if not (4 < g[0] < gw - 5 and 4 < g[1] < gh - 5) or block[g[1], g[0]]: continue
            c = (i - t['i']) * dx + (j - t['j']) * dz - abs((i - t['i']) * dz - (j - t['j']) * dx) * .55 + 2.2 * (d[0] * dx + d[1] * dz) - (7 if hs0(*q) < -.5 else 0)
            near = [e for e in exits.get(name, []) if abs(e[0] - i) + abs(e[1] - j) < 4 and (e[0], e[1], e[2], e[3]) != (i, j, *d)]
            if near: c -= 50
            if best is None or c > best[0]: best = (c, i, j, d, q)
    _, i, j, d, q = best
    exits.setdefault(name, []).append((i, j, *d))
    return dict(p=(i * 120. + d[0] * 60, j * 120. + d[1] * 60), d=d, q=q, node=[i, j, d[0], d[1]], y=t['y'])
def hs0(x, z): return hh[min(max(int((z - OZ) / C), 0), H - 1), min(max(int((x - OX) / C), 0), W - 1)]
def pos(n):
    if n == 'CAP': return (0, 0)
    if n.startswith('AIR'):
        r = AIRS[int(n[3:] or 0)]; return (r['x'] + r['w'] / 2, r['z'] + r['h'] / 2)
    t = next(t for t in T if t['nome'] == n); return (t['i'] * 120, t['j'] * 120)
LINKS = [("CAP","AIR"),("AIR","Vila Boiadeira"),("Vila Boiadeira","Porto Serrano"),("Porto Serrano","Barra Mansa"),("Barra Mansa","Oeste Velho"),("Oeste Velho","Ponta Norte"),("Vila Boiadeira","Pedra Negra"),("Pedra Negra","Arraial da Lagoa"),("Arraial da Lagoa","Nova Esperança"),("CAP","Arraial da Lagoa"),("CAP","Baía Dourada"),("Baía Dourada","Nova Esperança"),("CAP","São Cristo"),("Baía Dourada","Las Brisas"),("Las Brisas","Porto Leste"),("São Cristo","Porto Leste"),("Arraial da Lagoa","Fronteira"),("Nova Esperança","Fronteira"),("São Cristo","Vale do Sul"),("Vale do Sul","Maresias"),("Oeste Velho","Pedra Negra"),("Porto Serrano","Maresias")]
# ligacoes novas: cada par vizinho que ainda daria uma volta grande ganha estrada
import itertools
def water(a, b):
    n = 40; return sum(hs0(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) < -.5 for k in range(1, n)) / n
PT = {t['nome']: pos(t['nome']) for t in T}; PT.update({'CAP': (0, 0), 'AIR': pos('AIR')})
NB = {k: {} for k in PT}
def link(a, b): d = math.dist(PT[a], PT[b]); NB[a][b] = d; NB[b][a] = d
for a, b in LINKS: link(a, b)
def net(a, b, lim):
    q = [(0., a)]; best = {a: 0.}
    while q:
        c, u = heapq.heappop(q)
        if u == b: return c
        if c > lim or c > best[u]: continue
        for v, d in NB[u].items():
            if c + d < best.get(v, 1e18): best[v] = c + d; heapq.heappush(q, (c + d, v))
    return 1e18
for d, a, b in sorted((math.dist(PT[a], PT[b]) * (1 + 1.6 * water(PT[a], PT[b])), a, b) for a, b in itertools.combinations([k for k in PT if k not in ('CAP', 'AIR')], 2)):
    dd = math.dist(PT[a], PT[b])
    if d > 9500 and net(a, b, 1e17) < 1e17: continue
    if net(a, b, d * 1.55) > d * 1.55: link(a, b); LINKS.append((a, b))
for k in range(1, len(AIRS)): LINKS.append(('AIR%d' % k, T[AIRS[k]['t']]['nome']))
print('ligacoes', len(LINKS), 'cidades', len(T))
used = {}; E = set(); fixed = {}; ends = {}
def dij(a, b):
    dist = {a: 0.}; prev = {}; q = [(0, 0., a)]; shut = set()
    while q:
        _, c, u = heapq.heappop(q)
        if u == b: break
        if u in shut: continue
        shut.add(u)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if not dx and not dy: continue
                v = (u[0] + dx, u[1] + dy)
                if not (2 < v[0] < gw - 3 and 2 < v[1] < gh - 3): continue
                if block[v[1], v[0]] and v != b: continue
                l = math.hypot(dx, dy)
                k = l * (1 + 9 * abs(th[v[1], v[0]] - th[u[1], u[0]]) / (100 * l) * 3 + (2.2 if tw[v[1], v[0]] else 0))
                if tuple(sorted((u, v))) in E: k *= .25
                elif any((v[0] + a, v[1] + bb) in used for a in (-1, 0, 1) for bb in (-1, 0, 1)) : k *= 1.8 if v not in used else 1
                if c + k < dist.get(v, 1e18): dist[v] = c + k; prev[v] = u; heapq.heappush(q, (c + k + .62 * math.hypot(v[0] - b[0], v[1] - b[1]), c + k, v))
    if b not in prev: return None
    p = [b]
    while p[-1] != a: p.append(prev[p[-1]])
    return p[::-1]
for a, b in LINKS:
    A, B = ex(a, *pos(b)), ex(b, *pos(a))
    ca, cb = gcell(*A['q']), gcell(*B['q'])
    for q, cc in ((A, ca), (B, cb)): ends.setdefault(cc, q); block[cc[1], cc[0]] = False
    p = dij(ca, cb)
    if p is None: print('sem caminho', a, b); continue
    for u, v in zip(p, p[1:]): E.add(tuple(sorted((u, v))))
    for u in p: used[u] = 1
adj = {}
for u, v in E: adj.setdefault(u, set()).add(v); adj.setdefault(v, set()).add(u)
# remove triangulos degenerados (tres celulas mutuamente vizinhas)
for u in list(adj):
    for v in list(adj[u]):
        for w in list(adj[u] & adj[v]):
            if v in adj[u] and w in adj[u] and v in adj[w]:
                l = sorted([(math.dist(a, b), a, b) for a, b in ((u, v), (v, w), (u, w))]); _, a, b = l[-1]
                adj[a].discard(b); adj[b].discard(a)
key = {u for u in adj if len(adj[u]) != 2} | set(ends)
def cp(u): return (OX + (u[0] + .5) * gc, OZ + (u[1] + .5) * gc)
def hs(x, z):
    return float(nd.map_coordinates(hh, [[(z - OZ) / C - .5], [(x - OX) / C - .5]], order=1, mode='nearest')[0])
def want(x, z):
    h = hs(x, z); return h + .3 if h > -.5 else 10.
jh = {}
for u in key:
    x, z = ends[u]['q'] if u in ends else cp(u)
    jh[u] = 9. if u in ends and ends[u]['node'] is None and not ends[u].get('air') else (ends[u]['y'] + .05 if u in ends else max(want(x, z), 2.))
chains = []; seen = set()
for u in sorted(key):
    for v in sorted(adj[u]):
        if (u, v) in seen: continue
        c = [u, v]
        while c[-1] not in key:
            nx = [w for w in adj[c[-1]] if w != c[-2]]
            if not nx: break
            c.append(nx[0])
        seen.add((c[0], c[1])); seen.add((c[-1], c[-2])); chains.append(c)
fixed_j = {u for u in key if u in ends and (ends[u]['node'] or ends[u].get('air'))}
def clen(c): return sum(math.dist(cp(a), cp(b)) for a, b in zip(c, c[1:])) * .9
for _ in range(400):                                    # alturas dos entroncamentos compativeis com 6% de rampa
    for c in chains:
        a, b = c[0], c[-1]; ex_ = abs(jh[a] - jh[b]) - .06 * max(clen(c) - 60, 1)
        if ex_ <= 0 or a == b: continue
        sg = 1 if jh[a] > jh[b] else -1; fa, fb = a in fixed_j, b in fixed_j
        if not fa: jh[a] -= sg * ex_ * (1 if fb else .5)
        if not fb: jh[b] += sg * ex_ * (1 if fa else .5)
HW = []
def resample(P, step):
    P = np.array(P); d = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]
    n = max(int(round(d[-1] / step)), 2); t = np.linspace(0, d[-1], n + 1)
    return np.c_[np.interp(t, d, P[:, 0]), np.interp(t, d, P[:, 1])]
ids = {}
def kid(k): return ids.setdefault(k, len(ids))
def flat_ends(y):
    y[1] = y[0]; y[-2] = y[-1]; return y
for u, e in ends.items():                               # acessos retos: cidade/ponte -> no de rodovia
    P = resample([e['p'], e['q']], 24); t = np.clip((np.arange(len(P)) - 1) / (len(P) - 3), 0, 1)
    y0 = e['y'] + .05; y = flat_ends(y0 + (jh[u] - y0) * t)
    HW.append(dict(a=kid(('p', u)), b=kid(u), p=[[round(float(v), 2) for v in (q[0], y[i], q[1])] for i, q in enumerate(P)]))
for c in chains:
    P = resample([ends[u]['q'] if u in ends else cp(u) for u in c], 60)
    s = min(9, max(len(P) // 6, 1))
    Q = np.c_[nd.gaussian_filter1d(P[:, 0], s / 2, mode='nearest'), nd.gaussian_filter1d(P[:, 1], s / 2, mode='nearest')]
    t = np.clip(np.minimum(np.arange(len(P)), np.arange(len(P))[::-1]) / max(s, 1), 0, 1)[:, None]
    P = resample(P * (1 - t) + Q * t, 24)
    y = np.array([want(*q) for q in P]); y0, y1 = jh[c[0]], jh[c[-1]]
    n = len(P); a = np.maximum(np.arange(n) - 1, 0) * 24.; lim = .07
    for _ in range(3):
        y = nd.gaussian_filter1d(y, 6, mode='nearest')
        y = np.clip(y, y0 - a * lim, y0 + a * lim); y = np.clip(y, y1 - a[::-1] * lim, y1 + a[::-1] * lim)
        for i in range(1, n): y[i] = min(y[i], y[i - 1] + 24 * lim)
        for i in range(n - 2, -1, -1): y[i] = min(y[i], y[i + 1] + 24 * lim)
    y[0], y[-1] = y0, y1; flat_ends(y)
    HW.append(dict(a=kid(c[0]), b=kid(c[-1]), p=[[round(float(v), 2) for v in (q[0], y[i], q[1])] for i, q in enumerate(P)]))
# ---------------- biomas: 0 mar 1 areia 2 campo 3 floresta 4 rocha 5 deserto 6 lavoura 7 urbano
bio = np.full((H, W), 2, np.uint8)
bio[wet > .5] = 3
dry = smooth(9000, 15000, X) + smooth(8500, 11500, Z) * .5 + (fbm(96, 3) - .5)
bio[(dry > .75) & (hh < 260)] = 5
farm = (slope < .07) & (hh < 60) & (wet < .52) & (dry < .7) & (di > 250)
bio[farm] = 6
bio[(slope > .55) | (hh > 330 + wet * 120)] = 4
bio[(di < 75) & land] = 1
bio[tm] = 7
# comunidades (8): quadras de encosta coladas nas cidades, fora do caminho das rodovias
hwm = np.zeros((H, W), bool)
for h in HW:
    for q in h['p']: hwm[min(max(int((q[2] - OZ) / C), 0), H - 1), min(max(int((q[0] - OX) / C), 0), W - 1)] = True
dH = nd.distance_transform_edt(~hwm) * C
qh2 = qgrid(nd.uniform_filter(hh, 5)); qs2 = qgrid(nd.uniform_filter(slope, 5)); qd = qgrid(dT); qw = qgrid(dH); qa = qgrid(dA); qc = qgrid(di); fn = qnoise(4); FAV = 0
for y in range(4, 2 * QZ - 3):
    for x in range(4, 2 * QX - 3):
        if own[y, x] >= 0 or not 30 < qd[y, x] < 560 or qw[y, x] < 85 or qa[y, x] < 260 or qc[y, x] < 170: continue
        if qh2[y, x] < 5 or not .055 < qs2[y, x] < .42 or fn[y, x] < .66: continue
        x0, z0 = ((x - QX) * 120 - 60 - OX) / C, ((y - QZ) * 120 - 60 - OZ) / C
        bio[int(round(z0)):int(round(z0 + 4.8)), int(round(x0)):int(round(x0 + 4.8))] = 8; FAV += 1
bio[~land & ~city] = 0; bio[city] = 7
# nibble alto do bioma: quanto do ruido fino do relevo vale ali (0 nas cidades e pistas)
nm = np.round(smooth(30, 260, np.minimum(dT, dA)) * 15).astype(np.uint8)
raw = np.clip(np.round(hh * 40), -32000, 32000).astype('<i2').tobytes() + np.clip(128 + sd / 4, 0, 255).astype(np.uint8).tobytes() + (bio | (nm << 4)).tobytes()
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets')
open(A + '/world.bin', 'wb').write(gzip.compress(raw, 9, mtime=0))
TJ = [dict(nome=t['nome'], i=t['i'], j=t['j'], r=t['r'], st=t['st'], y=t['y'], c=[v for q in t['cel'] for v in q]) for t in T]
json.dump(dict(w=W, h=H, c=C, towns=TJ, airs=[[r['nome'], round(r['x']), round(r['z']), round(r['w']), round(r['h']), r['t'], r['y']] for r in AIRS], hw=HW, air=AIR, exits=[dict(id=ids[('p', u)], node=e['node'], p=e['p'], air=e.get('air', 0)) for u, e in ends.items()]), open(A + '/world.json', 'w'), ensure_ascii=False, separators=(',', ':'))
# ---------------- imagem do mapa
pal = np.array([[28,86,112],[236,190,104],[122,186,72],[52,138,62],[150,118,98],[224,158,88],[176,196,84],[196,184,190],[206,140,112]], float)
col = nd.gaussian_filter(pal[bio], (1, 1, 0))
depth = np.clip(do / 1500, 0, 1)[..., None]
col = np.where((land | city)[..., None], col, (1 - depth) * np.array([64, 160, 176]) + depth * np.array([22, 74, 104]))
sh = np.clip(1 + (gx * -.7 + gy * -.7) * 1.3, .55, 1.4)[..., None]
col = np.where(land[..., None], col * sh * (.92 + fbm(4, 2) * .16)[..., None], col)
mp = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).resize((W * 2, H * 2), Image.BICUBIC); d = ImageDraw.Draw(mp)
for h in HW: d.line([tuple(v * 2 for v in cell(p[0], p[2])) for p in h['p']], fill=(255, 244, 214), width=4)
for i in range(-7, 8):
    for (a, b) in (((i * 120, -900), (i * 120, 900)), ((-900, i * 120), (900, i * 120))): d.line([tuple(v * 2 for v in cell(*a)), tuple(v * 2 for v in cell(*b))], fill=(120, 108, 124), width=1)
for i, j in town_nodes:
    for a, b in ((1, 0), (0, 1)):
        if (i + a, j + b) in town_nodes: d.line([tuple(v * 2 for v in cell(i * 120, j * 120)), tuple(v * 2 for v in cell((i + a) * 120, (j + b) * 120))], fill=(110, 100, 116), width=1)
for r in AIRS: d.rectangle([tuple(v * 2 for v in cell(r['x'], r['z'] + r['h'] * .4)), tuple(v * 2 for v in cell(r['x'] + r['w'], r['z'] + r['h'] * .6))], fill=(74, 78, 96), outline=(235, 235, 240))
# Santos Dumont: aterro no mar em frente a capital (Terra.AERO), com a ponte ate a orla
d.rectangle([tuple(v * 2 for v in cell(1150, 300)), tuple(v * 2 for v in cell(1350, 1200))], fill=(122, 160, 96), outline=(236, 206, 150))
d.rectangle([tuple(v * 2 for v in cell(1286, 312)), tuple(v * 2 for v in cell(1334, 1188))], fill=(74, 78, 96))
d.line([tuple(v * 2 for v in cell(975, 360)), tuple(v * 2 for v in cell(1152, 360))], fill=(255, 244, 214), width=3)
mp.resize((2048, 1311), Image.LANCZOS).save(A + '/worldmap.png', optimize=True)
km = sum(24 * (len(h['p']) - 1) for h in HW) / 1000
print('comunidades', FAV, 'quadras | maior cidade', max(len(t['cel']) for t in T))
print('terra %.0f km2 de %.0f km2 | rodovias %.0f km em %d trechos | nos urbanos %d | max %.0f m | bin %d KB json %d KB png %d KB' % ((land | city).sum() * C * C / 1e6, W * H * C * C / 1e6, km, len(HW), len(town_nodes), hh.max(), *[os.path.getsize(A + f) // 1024 for f in ('/world.bin', '/world.json', '/worldmap.png')]))

g = [abs(b[1] - a[1]) / max(math.dist((a[0], a[2]), (b[0], b[2])), 1) for h in HW for a, b in zip(h['p'], h['p'][1:])]
for h in HW:
    q = max(abs(b[1] - a[1]) / max(math.dist((a[0], a[2]), (b[0], b[2])), 1) for a, b in zip(h['p'], h['p'][1:]))
    if q > .09: print('  rampa', round(q, 2), 'em', h['p'][0], h['p'][-1], len(h['p']))
print('rampa max %.3f' % max(g), 'lances fora de 15-40 m:', sum(not 15 < math.dist((a[0], a[2]), (b[0], b[2])) < 40 for h in HW for a, b in zip(h['p'], h['p'][1:])))
