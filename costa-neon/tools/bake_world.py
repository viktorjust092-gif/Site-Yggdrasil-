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
TOWNS = [ # nome, px, py, raio em quadras, estilo (MapData.D: 2 orla, 3 centro, 4 porto, 5 jardim)
 ("Porto Serrano",505,775,4,2),("Pedra Negra",625,310,3,4),("Nova Esperança",1075,250,5,3),("Baía Dourada",1140,420,3,2),("São Cristo",1075,770,3,5),
 ("Oeste Velho",300,480,4,3),("Barra Mansa",235,800,3,5),("Ponta Norte",240,225,2,5),("Las Brisas",1440,330,4,2),("Porto Leste",1415,765,4,4),
 ("Fronteira",990,60,4,3),("Vale do Sul",880,1060,5,3),("Maresias",640,1070,3,2),("Vila Boiadeira",640,650,2,5),("Arraial da Lagoa",820,250,2,5)]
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
T = []
flat = np.zeros((H, W))
for n, px, py, r, st in TOWNS:
    x, z = wp(px, py); i, j = round(x / 120), round(z / 120)
    T.append(dict(nome=n, i=i, j=j, r=r, st=st))
    d = np.hypot(X - i * 120, Z - j * 120); rr = (r + .7) * 120 + 90
    land |= d < rr + 60
    flat = np.maximum(flat, 1 - smooth(rr, rr + 750, d))
dA = np.maximum(np.maximum(np.abs(X - AIR[0]) - AIR[2], np.abs(Z - AIR[1]) - AIR[3]), 0)
land |= dA < 120; flat = np.maximum(flat, 1 - smooth(60, 600, dA))
lab, n = nd.label(land); sz = nd.sum(land, lab, range(1, n + 1))
for k, s in enumerate(sz):
    if s < 60: land[lab == k + 1] = False
di = nd.distance_transform_edt(land) * C
do = nd.distance_transform_edt(~(land | city)) * C
sd = np.where(land | city, -nd.distance_transform_edt(land | city) * C, do)
# relevo
ridge = 1 - np.abs(fbm(96, 6) * 2 - 1) * 2.2
hills = fbm(48, 6)
mtn = np.zeros((H, W))
for px, py, h, s in [(965,385,640,2600),(575,370,360,1900),(700,490,430,2300),(250,370,400,2700),(1455,620,430,2400),(900,20,300,2500),(960,1090,330,2300),(1050,620,300,1900),(610,745,170,1500),(260,680,260,1700),(1190,860,150,700),(450,215,130,700),(1210,190,140,600)]:
    x, z = wp(px, py); mtn = np.maximum(mtn, h * np.exp(-((X - x) ** 2 + (Z - z) ** 2) / (2 * s * s) * 1.6))
hh = mtn * np.clip(.35 + ridge * .5 + hills * .45, .1, 1.25) + hills ** 2 * 60
vx, vz = wp(965, 385); dv = np.hypot(X - vx, Z - vz)   # vulcao com cratera
hh = np.maximum(hh, 600 * np.exp(-dv / 1500)) - 230 * np.exp(-(dv / 330) ** 2)
hh *= smooth(40, 1400, di) * .9 + .1 * smooth(30, 300, di)
hh = np.where(land, SEA + 1.5 * smooth(0, 70, di) + hh, SEA - np.minimum(do * .06, 28))
hh = np.where(land, hh * (1 - flat), hh)
hh = np.where(land & (flat > .999), 0, hh)
wet = fbm(72, 4)
gy, gx = np.gradient(hh, C); slope = np.hypot(gx, gy)
# ---------------- rodovias
G = 4; gw, gh = W // G, H // G; gc = C * G
def gcell(x, z): return int((x - OX) / gc), int((z - OZ) / gc)
th = hh[::G, ::G]; tw = (~land)[::G, ::G]
block = (rad[::G, ::G] < 1230) | (dA[::G, ::G] < 90)
for t in T: block |= np.hypot(X[::G, ::G] - t['i'] * 120, Z[::G, ::G] - t['j'] * 120) < (t['r'] + .75) * 120
town_nodes = set()
def nodes(t):
    return [(t['i'] + a, t['j'] + b) for a in range(-t['r'], t['r'] + 1) for b in range(-t['r'], t['r'] + 1) if a * a + b * b <= t['r'] ** 2 + 1]
for t in T: town_nodes |= set(nodes(t))
exits = {}
def ex(name, tx, tz):
    if name == 'CAP':
        # pontes da capital: (no do anel, direcao)
        best = max([((-980., 120.), (-1, 0)), ((120., -980.), (0, -1)), ((600., 928.), (0, 1)), ((928., -600.), (1, 0))], key=lambda q: (q[1][0] * tx + q[1][1] * tz) / math.hypot(tx, tz))
        p, d = best
        if abs(d[0]): p = (d[0] * (980 ** 4 - p[1] ** 4) ** .25, p[1])
        else: p = (p[0], d[1] * (980 ** 4 - p[0] ** 4) ** .25)
        return dict(p=p, d=d, q=(p[0] + d[0] * 330, p[1] + d[1] * 330), node=None)
    if name == 'AIR':
        return dict(p=(AIR[0] + AIR[2] + 20, AIR[1] - 180), d=(1, 0), q=(AIR[0] + AIR[2] + 200, AIR[1] - 180), node=None, air=1)
    t = next(t for t in T if t['nome'] == name)
    dx, dz = tx - t['i'] * 120, tz - t['j'] * 120
    d = (int(np.sign(dx)), 0) if abs(dx) > abs(dz) else (0, int(np.sign(dz)))
    n = (t['i'] + d[0] * t['r'], t['j'] + d[1] * t['r'])
    return dict(p=(n[0] * 120. + d[0] * 60, n[1] * 120. + d[1] * 60), d=d, q=(n[0] * 120. + d[0] * 200, n[1] * 120. + d[1] * 200), node=[n[0], n[1], d[0], d[1]])
def pos(n):
    if n == 'CAP': return (0, 0)
    if n == 'AIR': return (AIR[0], AIR[1])
    t = next(t for t in T if t['nome'] == n); return (t['i'] * 120, t['j'] * 120)
LINKS = [("CAP","AIR"),("AIR","Vila Boiadeira"),("Vila Boiadeira","Porto Serrano"),("Porto Serrano","Barra Mansa"),("Barra Mansa","Oeste Velho"),("Oeste Velho","Ponta Norte"),("Vila Boiadeira","Pedra Negra"),("Pedra Negra","Arraial da Lagoa"),("Arraial da Lagoa","Nova Esperança"),("CAP","Arraial da Lagoa"),("CAP","Baía Dourada"),("Baía Dourada","Nova Esperança"),("CAP","São Cristo"),("Baía Dourada","Las Brisas"),("Las Brisas","Porto Leste"),("São Cristo","Porto Leste"),("Arraial da Lagoa","Fronteira"),("Nova Esperança","Fronteira"),("São Cristo","Vale do Sul"),("Vale do Sul","Maresias"),("Oeste Velho","Pedra Negra"),("Porto Serrano","Maresias")]
used = {}; E = set(); fixed = {}; ends = {}
def dij(a, b):
    dist = {a: 0.}; prev = {}; q = [(0, a)]
    while q:
        c, u = heapq.heappop(q)
        if u == b: break
        if c > dist[u] + 1e-9: continue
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
                if c + k < dist.get(v, 1e18): dist[v] = c + k; prev[v] = u; heapq.heappush(q, (c + k, v))
    p = [b]
    while p[-1] != a: p.append(prev[p[-1]])
    return p[::-1]
for a, b in LINKS:
    A, B = ex(a, *pos(b)), ex(b, *pos(a))
    ca, cb = gcell(*A['q']), gcell(*B['q'])
    for q, cc in ((A, ca), (B, cb)): ends.setdefault(cc, q); block[cc[1], cc[0]] = False
    p = dij(ca, cb)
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
    jh[u] = 9. if u in ends and ends[u]['node'] is None and not ends[u].get('air') else (0.05 if u in ends else max(want(x, z), 2.))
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
    y = flat_ends(.05 + (jh[u] - .05) * t)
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
bio[(di < 75) & land & (flat < .9)] = 1
for t in T:
    d = np.hypot(X - t['i'] * 120, Z - t['j'] * 120); bio[d < (t['r'] + .6) * 120] = 7
bio[~land & ~city] = 0; bio[city] = 7
raw = np.clip(np.round(hh * 40), -32000, 32000).astype('<i2').tobytes() + np.clip(128 + sd / 4, 0, 255).astype(np.uint8).tobytes() + bio.tobytes()
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets')
open(A + '/world.bin', 'wb').write(gzip.compress(raw, 9, mtime=0))
json.dump(dict(w=W, h=H, c=C, towns=T, hw=HW, air=AIR, exits=[dict(id=ids[('p', u)], node=e['node'], p=e['p'], air=e.get('air', 0)) for u, e in ends.items()]), open(A + '/world.json', 'w'), ensure_ascii=False, separators=(',', ':'))
# ---------------- imagem do mapa
pal = np.array([[28,86,112],[236,190,104],[122,186,72],[52,138,62],[150,118,98],[224,158,88],[176,196,84],[196,184,190]], float)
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
mp.resize((2048, 1311), Image.LANCZOS).save(A + '/worldmap.png', optimize=True)
km = sum(24 * (len(h['p']) - 1) for h in HW) / 1000
print('terra %.0f km2 de %.0f km2 | rodovias %.0f km em %d trechos | nos urbanos %d | max %.0f m | bin %d KB json %d KB png %d KB' % ((land | city).sum() * C * C / 1e6, W * H * C * C / 1e6, km, len(HW), len(town_nodes), hh.max(), *[os.path.getsize(A + f) // 1024 for f in ('/world.bin', '/world.json', '/worldmap.png')]))

g = [abs(b[1] - a[1]) / max(math.dist((a[0], a[2]), (b[0], b[2])), 1) for h in HW for a, b in zip(h['p'], h['p'][1:])]
print('rampa max %.3f' % max(g), 'lances fora de 15-40 m:', sum(not 15 < math.dist((a[0], a[2]), (b[0], b[2])) < 40 for h in HW for a, b in zip(h['p'], h['p'][1:])))
