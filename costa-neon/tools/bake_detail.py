#!/usr/bin/env python3
"""Gera a biblioteca procedural de superfícies: 20 materiais 512x512 sem emendas.
Saída: assets/detail_n.png (normais XY em RG) e assets/detail_h.png (tom/cavidade em cinza, 128 = neutro),
empilhados na vertical e importados como Texture2DArray. A ordem das camadas é a de shaders/detail.gdshaderinc."""
import os
import numpy as np
from PIL import Image, ImageDraw

N = 512
R = np.random.RandomState(2024)
Y, X = np.mgrid[0:N, 0:N] / N          # 0..1, periódico


def fft_noise(beta=1.8, lo=1, hi=256, sx=1.0, sy=1.0):
    """ruído espectral periódico; sx/sy esticam o desenho"""
    f = np.fft.fft2(R.randn(N, N))
    fy, fx = np.meshgrid(np.fft.fftfreq(N) * N * sy, np.fft.fftfreq(N) * N * sx, indexing="ij")
    k = np.sqrt(fx * fx + fy * fy)
    a = np.where((k >= lo) & (k <= hi), 1.0 / np.maximum(k, 1e-6) ** beta, 0.0)
    r = np.real(np.fft.ifft2(f * a))
    r -= r.min()
    return r / r.max()


def norm(a):
    a = a - a.min()
    return a / max(a.max(), 1e-9)


def blur(a, s):
    f = np.fft.fftfreq(N)
    g = np.exp(-2 * (np.pi * s) ** 2 * (f[:, None] ** 2 + f[None, :] ** 2))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * g))


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def worley(nx, ny, jit=0.85, warp=None):
    """devolve F1, F2, id da célula (0..1) com repetição"""
    px = (np.arange(nx)[None, :] + 0.5 + (R.rand(ny, nx) - 0.5) * jit)
    py = (np.arange(ny)[:, None] + 0.5 + (R.rand(ny, nx) - 0.5) * jit)
    ident = R.rand(ny, nx)
    gx, gy = X * nx, Y * ny
    if warp is not None:
        gx = gx + warp[0]
        gy = gy + warp[1]
    ix, iy = np.floor(gx).astype(int), np.floor(gy).astype(int)
    f1 = np.full((N, N), 9.0)
    f2 = np.full((N, N), 9.0)
    idd = np.zeros((N, N))
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            cx, cy = ix + ox, iy + oy
            mx, my = cx % nx, cy % ny
            dx = px[my, mx] + (cx - mx) - gx
            dy = py[my, mx] + (cy - my) - gy
            d = np.sqrt(dx * dx + dy * dy)
            nearer = d < f1
            f2 = np.where(nearer, f1, np.minimum(f2, d))
            idd = np.where(nearer, ident[my, mx], idd)
            f1 = np.where(nearer, d, f1)
    return f1, f2, idd


layers = []


def add(name, h, tone, depth):
    """h em unidades de altura (0..1), depth converte para inclinação"""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * depth
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * depth
    nz = 1.0 / np.sqrt(dx * dx + dy * dy + 1)
    layers.append((name, -dx * nz, dy * nz, np.clip(tone, 0, 1)))   # +Y da textura = para cima na parede


fine = fft_noise(0.6, 20, 256)
mid = fft_noise(1.6, 3, 90)
low = fft_noise(2.2, 1, 12)

# 0 reboco
sw = fft_noise(1.2, 8, 70, 1.0, 2.2)
h = 0.5 * sw + 0.35 * fine + 0.3 * mid
add("reboco", h, 0.5 + (mid - 0.5) * 0.22 + (fine - 0.5) * 0.16, 14)

# 1 tijolo: 8 x 24 fiadas
nx, ny = 8, 24
row = np.floor(Y * ny)
bx = X * nx + 0.5 * (row % 2)
cx = np.floor(bx) % nx
fx, fy = bx - np.floor(bx), Y * ny - row
wob = (fft_noise(1.4, 6, 60) - 0.5) * 0.10
ex = np.minimum(fx, 1 - fx) * 3.0 + wob
ey = np.minimum(fy, 1 - fy) + wob
brick = ss(0.06, 0.17, np.minimum(ex, ey))
rid = R.rand(ny, nx)[row.astype(int), cx.astype(int)]
rid2 = R.rand(ny, nx)[row.astype(int), cx.astype(int)]
h = brick * (0.8 + 0.25 * rid) + fine * 0.16 + mid * 0.10
add("tijolo", h, np.where(brick > 0.5, 0.40 + (rid - 0.5) * 0.30 + (fine - 0.5) * 0.2, 0.74 + (fine - .5) * .15) * (0.55 + 0.45 * brick) + 0.16 * (1 - brick) + 0.05, 9)

# 2 concreto com marcas de fôrma e furos de tirante
bl = np.abs(((Y * 6) % 1) - 0.5)
joint = ss(0.485, 0.5, bl)
vj = ss(0.488, 0.5, np.abs(((X * 2) % 1) - 0.5))
bub = np.zeros((N, N))
f1, f2, idd = worley(26, 26, 1.0)
bub = ss(0.20, 0.05, f1) * (idd > 0.72)
hx, hy = ((X * 2) % 1) - 0.5, ((Y * 2) % 1) - 0.5
hole = ss(0.040, 0.030, np.sqrt(hx * hx + hy * hy))
h = 0.8 + 0.10 * mid + 0.10 * fine - 0.35 * joint - 0.45 * vj - 0.35 * bub - 0.8 * hole
stain = fft_noise(2.0, 1, 30, 1.0, 3.0)
add("concreto", h, 0.52 + (stain - 0.5) * 0.36 - 0.15 * np.maximum(joint, vj) - 0.22 * hole - 0.12 * bub + (fine - .5) * .10, 12)

# 3 pastilha 24 x 24 com leve inclinação por peça
n = 24
ix, iy = np.floor(X * n).astype(int), np.floor(Y * n).astype(int)
fx, fy = X * n - ix, Y * n - iy
tile = ss(0.04, 0.13, np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, 1 - fy)))
tx, ty, tt = R.randn(n, n)[iy, ix], R.randn(n, n)[iy, ix], R.rand(n, n)[iy, ix]
h = tile * (0.9 + (fx - 0.5) * tx * 0.16 + (fy - 0.5) * ty * 0.16)
add("pastilha", h, (0.5 + (tt - 0.5) * 0.24) * (0.62 + 0.38 * tile) + (1 - tile) * 0.06, 9)

# 4 pedra em fiadas irregulares
rows = np.array([0, .13, .24, .38, .50, .63, .74, .88, 1.0])
ri = np.clip(np.searchsorted(rows, Y, side="right") - 1, 0, 7)
y0, y1 = rows[ri], rows[ri + 1]
e = np.full((N, N), 1.0)
sid = np.zeros((N, N))
for r in range(8):
    cuts = np.sort((np.arange(4) + R.rand(4) * 0.55) / 4)
    xs = np.concatenate([[cuts[-1] - 1], cuts, [cuts[0] + 1]])
    k = np.searchsorted(xs, X, side="right") - 1
    a, b = xs[np.clip(k, 0, 5)], xs[np.clip(k + 1, 0, 5)]
    m = ri == r
    e = np.where(m, np.minimum(np.minimum(X - a, b - X), np.minimum(Y - y0, y1 - Y)), e)
    sid = np.where(m, (((k % 4) * 0.37 + r * 0.61) % 1), sid)
e = e + (fft_noise(1.5, 4, 60) - 0.5) * 0.018
st = ss(0.004, 0.024, e)
rough = fft_noise(1.3, 3, 120)
h = st * (0.7 + 0.35 * sid) + rough * 0.45
add("pedra", h, (0.40 + sid * 0.22 + (rough - 0.5) * 0.30) * (0.45 + 0.55 * st) + 0.04, 13)

# 5 corrugado: 12 ondas verticais + emendas + ferrugem
wv = np.sin(X * 12 * 2 * np.pi)
h = np.clip(wv * 1.4, -1, 1) * 0.5 + 0.5
seam = ss(0.492, 0.5, np.abs(((Y * 2) % 1) - 0.5))
dent = fft_noise(2.4, 1, 10)
rust = fft_noise(1.7, 2, 80, 1.0, 5.0)
add("corrugado", h + dent * 0.5 - seam * 0.3, 0.52 + (h - 0.5) * 0.18 - seam * 0.2 - ss(0.62, 0.85, rust) * 0.22 + (fine - .5) * .08, 9)

# 6 telha colonial: 8 colunas, 6 fiadas
nx, ny = 8, 6
fx, fy = (X * nx) % 1, (Y * ny) % 1
ix, iy = np.floor(X * nx).astype(int), np.floor(Y * ny).astype(int)
arc = np.sqrt(np.maximum(1 - ((fx - 0.5) * 2.05) ** 2, 0))
lap = 1 - fy                              # cada fiada cobre a de baixo
tid = R.rand(ny, nx)[iy, ix]
h = arc * 0.9 + lap * 0.45 + fine * 0.05
lip = ss(0.10, 0.0, fy)
add("telha", h, (0.44 + (tid - 0.5) * 0.30 + (mid - .5) * .22) * (0.5 + 0.5 * arc) * (1 - 0.45 * lip) + 0.10, 17)

# 7 calçada portuguesa: pedrinhas com ondas pretas e brancas
warp = (fft_noise(1.6, 2, 20) * 0.5, fft_noise(1.6, 2, 20) * 0.5)
f1, f2, idd = worley(56, 56, 0.55, warp)
gap = f2 - f1
st = ss(0.05, 0.20, gap)
wave = np.sin((Y + 0.13 * np.sin(X * 2 * np.pi)) * 2 * np.pi)
# decide por pedra: usa versão pixelada da onda
q = 56
gx, gy = (np.floor(X * q) + 0.5) / q, (np.floor(Y * q) + 0.5) / q
wq = np.sin((gy + 0.13 * np.sin(gx * 2 * np.pi)) * 2 * np.pi)
black = blur((wq > 0).astype(float), 1.6) > 0.5
h = st * (0.8 + idd * 0.35) + fine * 0.05
add("portuguesa", h, np.where(black, 0.13 + idd * 0.07, 0.74 + idd * 0.18) * (0.50 + 0.50 * st) + (1 - st) * 0.12, 7)

# 8 placas de calçada 2 x 2
fx, fy = (X * 2) % 1, (Y * 2) % 1
ix, iy = np.floor(X * 2).astype(int), np.floor(Y * 2).astype(int)
e = np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, 1 - fy))
sl = ss(0.004, 0.016, e)
broom = fft_noise(0.5, 30, 256, 0.10, 1.0)
c1, c2, _ = worley(5, 5, 1.0, (fft_noise(1.5, 3, 60) * 0.5, fft_noise(1.5, 3, 60) * 0.5))
crack = ss(0.022, 0.0, c2 - c1) * (fft_noise(2.0, 1, 6) > 0.60)
tid = np.array([[0.5, 0.42], [0.56, 0.48]])[iy, ix]
gum = ss(0.16, 0.10, worley(9, 9, 1.0)[0]) * (worley(9, 9, 1.0)[2] > 0.80)
h = sl * 0.9 + broom * 0.10 + fine * 0.10 + mid * 0.10 - crack * 0.5
add("placas", h, (tid + (low - 0.5) * 0.24 + (fine - 0.5) * 0.18) * (0.55 + 0.45 * sl) - crack * 0.20 - gum * 0.12, 8)


# 9 grama e 15 folhagem: desenho com PIL, repetindo nas bordas
def strokes(count, draw):
    S = N
    him = Image.new("F", (S, S), 0.0)
    tim = Image.new("F", (S, S), 0.0)
    dh, dt = ImageDraw.Draw(him), ImageDraw.Draw(tim)
    for i in range(count):
        draw(dh, dt, i / count)
    return np.array(him), np.array(tim)


def grass(dh, dt, t):
    x, y = R.rand(2) * N
    a = R.rand() * 2 * np.pi
    l = R.uniform(14, 34)
    bend = R.uniform(-0.7, 0.7)
    w = R.randint(2, 4)
    p = [(x, y), (x + np.cos(a) * l * .5, y + np.sin(a) * l * .5), (x + np.cos(a + bend) * l, y + np.sin(a + bend) * l)]
    v = 0.25 + 0.75 * t
    tn = 0.20 + 0.45 * t + R.uniform(-0.10, 0.12)
    for ox in (-N, 0, N):
        for oy in (-N, 0, N):
            pp = [(q[0] + ox, q[1] + oy) for q in p]
            if max(q[0] for q in pp) < -8 or min(q[0] for q in pp) > N + 8 or max(q[1] for q in pp) < -8 or min(q[1] for q in pp) > N + 8:
                continue
            dh.line(pp, fill=v * 0.75, width=w + 1)
            dh.line(pp, fill=v, width=1)
            dt.line(pp, fill=tn, width=w)


h, t = strokes(5200, grass)
add("grama", blur(h, 0.7), blur(t, 0.6) + (low - .5) * .10, 5.5)

# 10 areia: marolas, grãos e pegadas
w1 = fft_noise(2.0, 1, 9)
rip = np.sin((Y * 14 + w1 * 5.0 + 0.5 * np.sin(X * 2 * np.pi)) * 2 * np.pi)
foot = np.zeros((N, N))
f1, f2, idd = worley(7, 7, 0.9, (fft_noise(1.6, 2, 30) * 0.3, fft_noise(1.6, 2, 30) * 0.3))
foot = ss(0.30, 0.12, f1) * (idd > 0.55)
h = (rip * 0.5 + 0.5) * 0.35 * (1 - foot) + fine * 0.22 - foot * 0.55 + mid * 0.25
add("areia", h, 0.5 + (h - h.mean()) * 0.22 + (R.rand(N, N) - 0.5) * 0.18 - foot * 0.06, 8)

# 11 rocha
rd = 1 - np.abs(fft_noise(1.7, 2, 100) - 0.5) * 2
rd2 = 1 - np.abs(fft_noise(1.5, 5, 180) - 0.5) * 2
c1, c2, cid = worley(6, 6, 1.0, (fft_noise(1.6, 2, 60) * 1.0, fft_noise(1.6, 2, 60) * 1.0))
crk = ss(0.10, 0.0, c2 - c1)
h = rd * 0.55 + rd2 * 0.35 + cid * 0.5 - crk * 0.55
add("rocha", h, 0.44 + (cid - .5) * .20 + (rd2 - 0.5) * 0.38 - crk * 0.20, 13)

# 12 asfalto: brita e trincas
f1, f2, idd = worley(80, 80, 1.0)
gr = ss(0.62, 0.18, f1)
c1, c2, _ = worley(4, 4, 1.0, (fft_noise(1.5, 3, 80) * 0.7, fft_noise(1.5, 3, 80) * 0.7))
crack = ss(0.016, 0.0, c2 - c1) * ss(0.50, 0.60, fft_noise(2.0, 1, 8))
h = gr * (0.5 + 0.5 * idd) - crack * 1.2 + mid * 0.25
add("asfalto", h, 0.44 + gr * (idd - 0.35) * 0.42 - crack * 0.30 + (low - 0.5) * 0.12, 4.5)

# 13 tecido: dobras + trama
fold = fft_noise(1.9, 2, 14, 1.0, 0.45)
fold = np.sin(fold * 11.0)
weave = np.sin(X * 128 * 2 * np.pi) * np.sin(Y * 128 * 2 * np.pi)
twill = np.sin((X * 90 + Y * 90) * 2 * np.pi)
h = fold * 0.5 + weave * 0.020 + twill * 0.020 + mid * 0.35
add("tecido", h, 0.5 + fold * 0.07 + weave * 0.05 + twill * 0.04, 11)

# 14 casca de árvore
rg = 1 - np.abs(fft_noise(1.5, 3, 150, 1.0, 5.0) - 0.5) * 2
rg2 = 1 - np.abs(fft_noise(1.3, 8, 200, 1.0, 3.0) - 0.5) * 2
ringy = np.sin((Y * 10 + (low - .5) * 0.9) * 2 * np.pi)
h = rg ** 2 * 0.8 + rg2 * 0.35 + ringy * 0.10
add("casca", h, 0.30 + rg ** 2 * 0.36 + (rg2 - 0.5) * 0.22, 11)

# 15 folhagem: folhas sobrepostas, fundo escuro
hh = np.zeros((N, N))
nxm = np.zeros((N, N))
nym = np.zeros((N, N))
tm = np.full((N, N), 0.10)
CNT = 900
for i in range(CNT):
    t = i / CNT
    cx, cy, a = R.rand() * N, R.rand() * N, R.rand() * 2 * np.pi
    L, W = R.uniform(17, 30), R.uniform(7, 12)
    r = int(L + 2)
    xs, ys = np.arange(int(cx) - r, int(cx) + r + 1), np.arange(int(cy) - r, int(cy) + r + 1)
    gx, gy = np.meshgrid(xs - cx, ys - cy)
    u, v = gx * np.cos(a) + gy * np.sin(a), -gx * np.sin(a) + gy * np.cos(a)
    prof = W * np.sqrt(np.clip(1 - (u / L) ** 2, 0, 1)) * (1 - 0.35 * (u / L))
    m = np.abs(v) < prof
    ii, jj = np.meshgrid(ys % N, xs % N, indexing="ij")
    tx, ty = R.randn(2) * 0.30
    curl = np.where(v > 0, 1, -1) * 0.42               # dobra em V na nervura
    lx = tx + curl * -np.sin(a)
    ly = ty + curl * np.cos(a)
    vein = np.exp(-(v / 1.1) ** 2)
    nxm[ii[m], jj[m]] = lx[m] if np.ndim(lx) else lx
    nym[ii[m], jj[m]] = ly[m] if np.ndim(ly) else ly
    tn = 0.14 + 0.52 * t ** 1.4 + R.uniform(-0.07, 0.09)
    tm[ii[m], jj[m]] = (tn + 0.10 * vein - 0.05 * (np.abs(v) / np.maximum(prof, 1e-3)))[m]
ln = np.sqrt(nxm ** 2 + nym ** 2 + 1)
layers.append(("folhagem", blur(-nxm / ln, 0.5), blur(nym / ln, 0.5), np.clip(blur(tm, 0.5), 0, 1)))

# 16 madeira: 6 tábuas
n = 6
iy = np.floor(X * n).astype(int)
fx = X * n - iy
gapw = ss(0.015, 0.05, np.minimum(fx, 1 - fx))
off = R.rand(n)[iy]
g0 = fft_noise(1.4, 4, 200, 1.0, 16.0)
grain = np.sin((fx * 5 + g0 * 5 + off * 7) * 2 * np.pi)
endj = ss(0.004, 0.0, np.abs(((Y + off) % 1) - 0.5))
h = gapw * 0.9 + grain * 0.05 + g0 * 0.15 - endj * 0.7
add("madeira", h, (0.42 + (off - 0.5) * 0.20 + grain * 0.06 + (g0 - 0.5) * 0.26) * (0.40 + 0.60 * gapw) * (1 - 0.5 * endj) + 0.04, 9)

# 17 chapa com rebites
fx, fy = (X * 2) % 1, (Y * 3) % 1
e = np.minimum(np.minimum(fx, 1 - fx) * 3, np.minimum(fy, 1 - fy) * 2)
seam = ss(0.010, 0.030, e)
rv = np.zeros((N, N))
u, v = (X * 32) % 1 - 0.5, (Y * 32) % 1 - 0.5
dots = ss(0.24, 0.12, np.sqrt(u * u + v * v))
band = ((e > 0.035) & (e < 0.13)).astype(float)
h = seam * 0.5 + dots * band * 0.30 + fft_noise(2.4, 1, 6) * 0.35
add("chapa", h, 0.5 - (1 - seam) * 0.26 + dots * band * 0.05 + (mid - .5) * .10 + (fft_noise(1.6, 1, 60, 1.0, 6.0) - .5) * .12, 9)

# 18 cobogó
n = 5
fx, fy = (X * n) % 1 - 0.5, (Y * n) % 1 - 0.5
rr = (np.abs(fx) ** 4 + np.abs(fy) ** 4) ** 0.25
ring_ = ss(0.36, 0.40, rr)
dia = ss(0.07, 0.10, np.abs(np.abs(fx) + np.abs(fy) - 0.24))
solid = np.maximum(ring_, 1 - dia)
join = ss(0.49, 0.5, np.maximum(np.abs(fx), np.abs(fy)))
h = blur(solid, 0.8) - join * 0.25 + fine * 0.05
add("cobogo", h, 0.10 + 0.46 * blur(solid, 0.6) - join * 0.16 + (mid - .5) * .10, 7)

# 19 terra com pedrinhas e sulcos
f1, f2, idd = worley(22, 22, 1.0)
peb = ss(0.34, 0.14, f1) * (idd > 0.55)
rut = np.sin((X * 3 + (low - .5) * 0.6) * 2 * np.pi)
h = mid * 0.7 + fine * 0.35 + peb * 0.6 + rut * 0.10
add("terra", h, 0.46 + (mid - 0.5) * 0.34 + (fine - 0.5) * 0.22 + peb * (idd - 0.6) * 0.6, 12)

out = os.path.join(os.path.dirname(__file__), "..", "assets")
nn = np.zeros((N * len(layers), N, 3), np.uint8)
tt = np.zeros((N * len(layers), N), np.uint8)
for i, (name, nx_, ny_, t) in enumerate(layers):
    # brilho médio neutro: cada material só modula a cor de quem usa
    if name not in ("portuguesa",):
        t = np.clip(t * (0.5 / max(t.mean(), 0.05)), 0, 1)
    nn[i * N:(i + 1) * N, :, 0] = np.clip((nx_ * 0.5 + 0.5) * 255 + 0.5, 0, 255)
    nn[i * N:(i + 1) * N, :, 1] = np.clip((ny_ * 0.5 + 0.5) * 255 + 0.5, 0, 255)
    tt[i * N:(i + 1) * N] = np.clip(t * 255 + 0.5, 0, 255)
    print("%2d %-11s inclinação média %.3f  tom %.2f ± %.2f" % (i, name, np.hypot(nx_, ny_).mean(), t.mean(), t.std()))
Image.fromarray(nn).save(os.path.join(out, "detail_n.png"), optimize=True)
Image.fromarray(tt).save(os.path.join(out, "detail_h.png"), optimize=True)
