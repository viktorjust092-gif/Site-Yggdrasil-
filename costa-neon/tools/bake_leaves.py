#!/usr/bin/env python3
"""Desenha assets/leaves.png: atlas de folhagem 1024x2048.
R,G = normal da folha (x para a direita, y para cima), B = tom (0,5 = neutro), A = recorte.
Uso: python3 tools/bake_leaves.py"""
import math, os
import numpy as np
from PIL import Image

W, H, SS = 1024, 2048, 2
rng = np.random.default_rng(7)
ATLAS = np.zeros((H, W, 4), np.float32)
ATLAS[..., 0:2] = 0.5
ATLAS[..., 2] = 0.5


class Cell:
    """tela de pintura; coordenadas 0..1 no lado menor, y para cima"""

    def __init__(s, x, y, w, h):
        s.r = (x, y, w, h)
        s.k = min(w, h) * SS
        s.w, s.h = w * SS, h * SS
        s.a = np.zeros((s.h, s.w), np.float32)
        s.t = np.full((s.h, s.w), 0.8, np.float32)
        s.nx = np.zeros((s.h, s.w), np.float32)
        s.ny = np.zeros((s.h, s.w), np.float32)

    def box(s, x0, y0, x1, y1):
        i0 = max(int((s.h - y1 * s.k)) - 1, 0); i1 = min(int((s.h - y0 * s.k)) + 2, s.h)
        j0 = max(int(x0 * s.k) - 1, 0); j1 = min(int(x1 * s.k) + 2, s.w)
        if i0 >= i1 or j0 >= j1: return None
        yy, xx = np.mgrid[i0:i1, j0:j1].astype(np.float32)
        return slice(i0, i1), slice(j0, j1), (xx + 0.5) / s.k, (s.h - yy - 0.5) / s.k

    def leaf(s, px, py, ang, L, wd, curve=0.0, fold=0.5, tone=1.0, tilt=0.0, p=(0.75, 1.0), vein=7.0, shade=0.72, cut=0.0, nrm=None):
        """folha lanceolada: nasce em (px,py), cresce na direção ang; fold dobra na nervura central"""
        R = L + wd + abs(curve) * L
        g = s.box(px - R, py - R, px + R, py + R)
        if g is None: return
        i, j, X, Y = g
        ca, sa = math.cos(ang), math.sin(ang)

        def lf(dx, dy, grow):
            x, y = X - px - dx, Y - py - dy
            u = x * ca + y * sa
            v = -x * sa + y * ca
            t = u / L
            tt = np.clip(t, 1e-4, 1.0)
            v = v - curve * L * t * t
            q0 = v
            pr = np.power(np.maximum(np.sin(np.pi * np.power(tt, p[0])), 1e-6), p[1]) * wd * grow
            if cut > 0: pr = pr * (1.0 - cut * np.power(np.abs(np.sin(tt * 37.0 + np.sign(q0) * 0.7 + np.sin(tt * 9.0) * 1.5)), 18.0) * (tt > 0.12))
            q = v / np.maximum(pr, 1e-5)
            return t, q, (t > 0) & (t < 1) & (np.abs(q) < 1)

        if shade < 1.0: # sombra de contato na folhagem de trás
            _, _, m2 = lf(0.006, -0.010, 1.5)
            s.t[i, j] = np.where(m2, s.t[i, j] * shade, s.t[i, j])
        t, q, m = lf(0, 0, 1.0)
        if not m.any(): return
        vv = np.sin((t * vein - np.abs(q) * 1.1) * 2 * np.pi) if vein > 0 else 0.0 * t
        nu = tilt + 0.16 * vv
        nv = fold * np.tanh(q * 5.0) * 0.8 + 0.12 * q
        nx = nu * ca - nv * sa
        ny = nu * sa + nv * ca
        if nrm is not None: nx = nx * 0.55 + nrm[0]; ny = ny * 0.55 + nrm[1]
        tn = tone * (0.90 + 0.05 * vv + 0.16 * np.exp(-np.square(q * 7.0)) - 0.10 * np.abs(q)) * (0.86 + 0.20 * t)
        s.a[i, j] = np.where(m, 1.0, s.a[i, j])
        s.t[i, j] = np.where(m, tn, s.t[i, j])
        s.nx[i, j] = np.where(m, nx, s.nx[i, j])
        s.ny[i, j] = np.where(m, ny, s.ny[i, j])

    def stem(s, pts, r0, r1, tone=0.7):
        """haste cilíndrica por uma lista de pontos"""
        n = len(pts) - 1
        for k in range(n):
            (ax, ay), (bx, by) = pts[k], pts[k + 1]
            ra = r0 + (r1 - r0) * k / n
            g = s.box(min(ax, bx) - ra, min(ay, by) - ra, max(ax, bx) + ra, max(ay, by) + ra)
            if g is None: continue
            i, j, X, Y = g
            dx, dy = bx - ax, by - ay
            l2 = dx * dx + dy * dy + 1e-9
            t = np.clip(((X - ax) * dx + (Y - ay) * dy) / l2, 0, 1)
            ex, ey = X - ax - dx * t, Y - ay - dy * t
            d = np.sqrt(ex * ex + ey * ey) / ra
            m = d < 1
            for arr, val in ((s.a, 1.0), (s.t, tone * (1.0 - 0.25 * d)), (s.nx, ex / ra * 0.9), (s.ny, ey / ra * 0.9)):
                arr[i, j] = np.where(m, val, arr[i, j])

    def disc(s, x, y, r, tone, nx=0.0, ny=0.0):
        g = s.box(x - r, y - r, x + r, y + r)
        if g is None: return
        i, j, X, Y = g
        ex, ey = (X - x) / r, (Y - y) / r
        m = ex * ex + ey * ey < 1
        for arr, val in ((s.a, 1.0), (s.t, tone), (s.nx, nx + ex * 0.7), (s.ny, ny + ey * 0.7)):
            arr[i, j] = np.where(m, val, arr[i, j])

    def save(s):
        x, y, w, h = s.r
        a = s.a
        # espalha cor e normal para fora do recorte (os mips não escurecem a borda)
        t, nx, ny, k = s.t * a, s.nx * a, s.ny * a, a.copy()
        for r in (1, 2, 4, 8, 16, 32):
            def bl(q):
                z = q
                for ax in (0, 1): z = (z + np.roll(z, r, ax) + np.roll(z, -r, ax)) / 3.0
                return z
            kb = bl(k)
            hole = k < 1e-3
            for arr in (t, nx, ny): arr[:] = np.where(hole, bl(arr), arr)
            k = np.where(hole, kb, k)
        kk = np.maximum(k, 1e-4)
        o = np.stack([np.clip(nx / kk, -1, 1) * 0.5 + 0.5, np.clip(ny / kk, -1, 1) * 0.5 + 0.5, np.clip(t / kk * 0.5, 0, 1), a], -1)
        o[..., :2] = np.where((k < 1e-3)[..., None], 0.5, o[..., :2])
        o[..., 2] = np.where(k < 1e-3, 0.4, o[..., 2])
        o = o.reshape(h, SS, w, SS, 4).mean((1, 3))
        o[:2, :, 3] = 0; o[-2:, :, 3] = 0; o[:, :2, 3] = 0; o[:, -2:, 3] = 0
        ATLAS[y:y + h, x:x + w] = o


def U(a, b): return float(rng.uniform(a, b))


# ---------------------------------------------------------------- ramos vistos de perto
def cluster(x, y, w, n, L, ratio, R, p, tone=(0.75, 1.15), fold=0.55, droop=0.25, vein=7.0):
    c = Cell(x, y, w, w)
    pts = []
    for k in range(n):
        r = R * math.sqrt((k + 0.5) / n)
        a = k * 2.39996 + U(-0.3, 0.3)
        pts.append((r * (0.80 + 0.20 * math.sin(a * 3 + 1.3) * math.cos(a * 2)), a))
    for k in range(9): # galhos aparecem por baixo
        a = k * 0.698 + U(-0.2, 0.2)
        c.stem([(0.5, 0.5), (0.5 + math.cos(a) * R * 0.5, 0.5 + math.sin(a) * R * 0.45), (0.5 + math.cos(a + 0.2) * R * 1.05, 0.5 + math.sin(a + 0.2) * R)], 0.008, 0.003, 0.45)
    pts.sort(key=lambda q: -q[0])
    for i, (r, a) in enumerate(pts):
        f = i / len(pts)
        aa = a + U(-0.75, 0.75)
        d = math.atan2(math.sin(aa) - droop, math.cos(aa))
        l = L * U(0.75, 1.25)
        c.leaf(0.5 + math.cos(a) * r, 0.5 + math.sin(a) * r, d, l, l * ratio * U(0.85, 1.15), U(-0.25, 0.25), fold, (tone[0] + (tone[1] - tone[0]) * f) * U(0.82, 1.18), U(-0.35, 0.35), p, vein)
    c.save()


cluster(0, 0, 512, 330, 0.125, 0.19, 0.395, (0.85, 0.9))                              # FOLHA
cluster(512, 0, 256, 300, 0.085, 0.30, 0.42, (0.9, 0.8), vein=4.0, droop=0.0)          # MIUDA (sebe)


def flowers(x, y, dense):
    c = Cell(x, y, 256, 256)
    n = 90 if dense else 26
    for k in range(n):
        r = 0.40 * math.sqrt((k + 0.5) / n)
        a = k * 2.39996
        px, py = 0.5 + math.cos(a) * r + U(-0.02, 0.02), 0.5 + math.sin(a) * r + U(-0.02, 0.02)
        s = (0.055 if dense else 0.062) * U(0.8, 1.2)
        o = U(0, 6.28)
        pt = 3 if dense else 5
        nx, ny = U(-0.35, 0.35), U(-0.35, 0.35)
        for q in range(pt):
            c.leaf(px, py, o + q * 2 * math.pi / pt, s, s * (0.52 if dense else 0.36), 0, 0.35, U(0.85, 1.15), 0.3, (0.95, 0.6), 3.0, 0.8, nrm=(nx, ny))
        c.disc(px, py, s * 0.18, 1.5 if not dense else 1.3, nx, ny)
    c.save()


flowers(768, 0, True)      # FLOR
flowers(768, 1536, False)  # CANTEIRO


def grass(x, y):
    c = Cell(x, y, 256, 256)
    n = 74
    for k in range(n):
        f = k / n
        px = 0.5 + U(-0.30, 0.30) * (0.5 + 0.5 * f)
        a = math.pi / 2 + (px - 0.5) * -1.5 * -1 + U(-0.32, 0.32)
        a = math.pi / 2 - (px - 0.5) * 1.6 + U(-0.30, 0.30)
        l = U(0.45, 0.93) * (1.0 - 0.35 * f)
        c.leaf(px, 0.0, a, l, U(0.010, 0.017), U(-0.45, 0.45), 0.6, (0.62 + 0.5 * f) * U(0.85, 1.15), 0.2, (0.45, 0.55), 0.0, 0.8)
    c.save()


grass(512, 256)


def pine_branch(x, y):
    c = Cell(x, y, 256, 256)
    # ramo da esquerda (base) para a direita, com raminhos e acículas
    tw = []
    for k in range(15):
        t = 0.06 + k * 0.062
        for s in (-1, 1): tw.append((t, 0.5 + 0.03 * math.sin(t * 3), s * (0.95 - 0.35 * t), 0.44 * (1.0 - t) ** 0.7 + 0.05))
    tw.append((0.05, 0.5, 0.0, 0.92))
    for (px, py, a, l) in tw:
        n = int(l * 95)
        ax = (math.cos(a), math.sin(a) - 0.10)
        c.stem([(px, py), (px + ax[0] * l, py + ax[1] * l)], 0.006, 0.002, 0.42)
        for q in range(n):
            u = q / n
            for s in (-1, 1):
                c.leaf(px + ax[0] * l * u, py + ax[1] * l * u, a + s * U(0.5, 0.95), U(0.045, 0.07), 0.0055, 0, 0.3, U(0.7, 1.2), s * 0.3, (0.6, 0.6), 0.0, 0.9)
    c.save()


pine_branch(768, 256)


def frond(x, y, w, h, n, Lm, wd, droop=0.0):
    """folha pinada: ráquis em v = 0,5; base em u = 0"""
    c = Cell(x, y, w, h)
    A = w / h
    c.stem([(0.0, 0.5), (A * 0.5, 0.5), (A * 0.985, 0.5)], 0.020, 0.005, 0.95)
    for k in range(n):
        t = 0.07 + 0.91 * k / (n - 1)
        l = Lm * (math.sin(math.pi * min(t * 0.86 + 0.13, 1.0)) ** 0.7) * U(0.90, 1.06) + 0.05
        for s in (-1, 1):
            a = s * (1.10 - 0.62 * t + U(-0.07, 0.07))
            c.leaf(t * A, 0.5, a, l / max(math.sin(abs(a)), 0.55) * 0.98, wd * U(0.85, 1.15), s * U(-0.02, 0.12), 0.65, U(0.82, 1.18) * (0.92 + 0.2 * t), 0.18, (0.42, 0.55), 0.0, 0.85)
    c.stem([(0.0, 0.5), (A * 0.5, 0.5), (A * 0.97, 0.5)], 0.016, 0.004, 1.25)
    c.save()


frond(0, 512, 1024, 256, 66, 0.44, 0.021)


# ---------------------------------------------------------------- copas inteiras para longe (projeção de folhas 3D)
def core(c, lobes, ax, sx, cx, cy, k=0.80):
    # miolo escuro: a copa não fica vazada no centro
    for ce, r in lobes: c.disc(cx + float(np.dot(ce, ax[0])) * sx, cy + float(np.dot(ce, ax[1])) * sx, r * k * sx, 0.36)


def leaves3d(c, L, ax, sx, cx, cy):
    """L: lista (pos, dir, comp, larg, normal, tom); ax: eixos da projeção (direita, cima, para a câmera)"""
    L = sorted(L, key=lambda q: float(np.dot(q[0], ax[2])))
    z = [float(np.dot(q[0], ax[2])) for q in L]
    z0, z1 = min(z), max(z) + 1e-5
    for q, zz in zip(L, z):
        px, py = cx + float(np.dot(q[0], ax[0])) * sx, cy + float(np.dot(q[0], ax[1])) * sx
        dx, dy = float(np.dot(q[1], ax[0])), float(np.dot(q[1], ax[1]))
        l = math.hypot(dx, dy) * q[2] * sx
        if l < 0.004: continue
        nr = (float(np.dot(q[4], ax[0])) * 0.8, float(np.dot(q[4], ax[1])) * 0.8)
        f = (zz - z0) / (z1 - z0)
        c.leaf(px, py, math.atan2(dy, dx), l, q[3] * sx, 0, 0.25, q[5] * (0.60 + 0.5 * f), 0.0, (0.6, 0.7), 0.0, 0.86, nrm=nr)


SIDE = (np.array([1.0, 0, 0]), np.array([0, 1.0, 0]), np.array([0, 0, 1.0]))
TOP = (np.array([1.0, 0, 0]), np.array([0, 0, -1.0]), np.array([0, 1.0, 0]))


def crown3d(n, lobes, leaf):
    """folhas espalhadas nos lóbulos da copa; a mesma lista de lóbulos de Props._tree"""
    out = []
    for k in range(n):
        ce, r = lobes[k % len(lobes)]
        d = rng.normal(size=3); d /= np.linalg.norm(d)
        p = np.array(ce) + d * np.array([r, r * 0.8, r]) * U(0.86, 1.04)
        if any(np.linalg.norm((p - np.array(c2)) / np.array([r2, r2 * 0.8, r2])) < 0.86 for c2, r2 in lobes): continue
        t = np.cross(d, rng.normal(size=3)); t /= np.linalg.norm(t)
        ao = 0.62 + 0.45 * max(min((p[1] - 3.0) / 3.4, 1.0), 0.0)
        out.append((p, t * 0.8 + d * 0.6, leaf * U(0.7, 1.3), leaf * 0.24, d, ao * U(0.85, 1.15)))
    return out


LOBES = [((0.1, 4.7, 0.0), 1.9), ((1.35, 5.0, 0.5), 1.35), ((-1.2, 4.5, 0.8), 1.35), ((-0.4, 5.7, -0.7), 1.35), ((0.5, 4.3, -1.3), 1.25), ((0.3, 5.9, 0.7), 1.1)]
tl = crown3d(3600, LOBES, 0.42)
for (x, ax, cy) in ((0, SIDE, 0.5 - 4.9 / 6.4), (256, TOP, 0.5)):
    c = Cell(x, 768, 256, 256)
    core(c, LOBES, ax, 1 / 6.4, 0.5, cy)
    leaves3d(c, tl, ax, 1 / 6.4, 0.5, cy)
    c.save()


def palm3d(nf, Lf):
    out = []
    for f in range(nf):
        a = f * 2.39996
        up = 0.95 - 1.55 * ((f + 0.5) / nf)
        d = np.array([math.cos(a), 0, math.sin(a)])
        side = np.array([-d[2], 0, d[0]])
        def P(t): return d * Lf * t * (1.0 - 0.14 * t) + np.array([0, 1.0, 0]) * (up * 3.2 * t - (1.32 + up * 1.08) * t * t)
        n = 34
        for k in range(n):
            t = 0.06 + 0.93 * k / n
            p = P(t); fw = P(t + 0.03) - p; fw /= np.linalg.norm(fw)
            nn = np.cross(fw, side); nn = nn if nn[1] > 0 else -nn
            l = 0.92 * math.sin(math.pi * min(t * 0.86 + 0.13, 1.0)) ** 0.7 + 0.1
            for s in (-1, 1): out.append((p, side * s * 0.8 + fw * 0.55 + np.array([0, -0.42, 0]), l, 0.05, nn + side * s * 0.5, U(0.8, 1.2)))
            out.append((p, P(t + 0.05) - p, 1.0, 0.03, nn, 1.2))
    return out


pl = palm3d(19, 4.2)
for (x, ax, cy) in ((512, SIDE, 0.62), (768, TOP, 0.5)):
    c = Cell(x, 768, 256, 256)
    leaves3d(c, pl, ax, 1 / 8.8, 0.5, cy)
    c.save()


def conifer(x, y, w, h, arau, top=False):
    out = []
    if arau: # araucária: taça de galhos curvos com tufos na ponta
        for lv in range(5):
            yy = 6.6 + lv * 0.62
            for q in range(12):
                a = q * 0.5236 + lv * 0.31
                R = 3.3 - abs(lv - 1.6) * 0.42
                d = np.array([math.cos(a), 0, math.sin(a)])
                for k in range(8):
                    t = 0.35 + 0.65 * k / 7
                    p = d * R * t + np.array([0, yy + 0.9 * t * t, 0])
                    for z in range(5 if t > 0.7 else 2):
                        v = rng.normal(size=3) + d * 0.6 + np.array([0, 0.8, 0]); v /= np.linalg.norm(v)
                        out.append((p, v, 0.55, 0.05, v, U(0.75, 1.2)))
    else:
        for lv in range(21):
            t = lv / 20
            R0 = 2.25 * (1.0 - t) ** 0.85 + 0.16
            for q in range(11):
                yy = 1.5 + t * 6.9 + U(-0.28, 0.28)
                R = R0 * U(0.78, 1.14)
                a = q * 0.5712 + lv * 0.77
                d = np.array([math.cos(a), 0, math.sin(a)])
                sd = np.array([-d[2], 0, d[0]])
                for k in range(7):
                    u = (k + 0.5) / 7
                    p = d * R * u + np.array([0, yy - R * u * 0.42, 0])
                    for s in (-1, 1): out.append((p, d * 0.75 + sd * s * 0.7 + np.array([0, -0.25, 0]), 0.46 * (1.15 - u * 0.5), 0.05, d * 0.7 + np.array([0, 0.7, 0]), U(0.75, 1.2) * (0.7 + 0.4 * u)))
    c = Cell(x, y, w, h)
    if top: leaves3d(c, out, TOP, 1 / (7.6 if arau else 5.2), 0.5, 0.5)
    else: leaves3d(c, out, SIDE, 1 / (7.6 if arau else 4.7), 0.5, 0.5 - 7.7 / 7.6 if arau else 0.02)
    c.save()


conifer(512, 1024, 256, 512, False)   # PINHEIRO
conifer(0, 1792, 256, 256, True)      # ARAUCARIA
conifer(512, 1792, 256, 256, False, True)


# ---------------------------------------------------------------- folhas largas e lavoura
def banana(x, y):
    c = Cell(x, y, 512, 256)
    c.leaf(0.02, 0.5, 0.0, 1.95, 0.40, 0.0, 0.35, 1.0, 0.1, (0.62, 0.55), 26.0, 1.0, cut=0.55)
    c.stem([(0.0, 0.5), (1.0, 0.5), (1.9, 0.5)], 0.030, 0.006, 1.35)
    c.save()


banana(0, 1024)


def monstera(x, y):
    c = Cell(x, y, 256, 256)
    for (px, py, a, s) in ((0.36, 0.06, 2.0, 0.50), (0.62, 0.06, 1.1, 0.50), (0.48, 0.14, 1.57, 0.62)):
        ca, sa = math.cos(a), math.sin(a)
        for q in range(7): # lobos da costela-de-adão
            t = 0.10 + q * 0.13
            for z in (-1, 1):
                aa = a + z * (1.35 - 0.95 * t)
                c.leaf(px + ca * s * t * 0.9, py + sa * s * t * 0.9, aa, s * (0.46 - 0.16 * abs(t - 0.35)), s * 0.085, z * 0.12, 0.25, U(0.85, 1.1), 0.1, (0.7, 0.45), 2.0, 0.85)
        c.leaf(px, py, a, s, s * 0.14, 0, 0.3, 1.05, 0.1, (0.8, 0.8), 5.0, 1.0)
        c.stem([(px, py), (px + ca * s * 0.9, py + sa * s * 0.9)], 0.010, 0.004, 1.35)
    c.save()


monstera(256, 1792)


def fern(x, y):
    c = Cell(x, y, 256, 256)
    for f in range(13):
        a = math.pi / 2 + (f - 6) * 0.23 * (1 if f % 2 else 0.8) + U(-0.05, 0.05)
        L = U(0.55, 0.80)
        cv = -(a - math.pi / 2) * 0.55 * -1
        P = [(0.5 + math.cos(a + (q / 16) * (a - math.pi / 2) * 1.1) * L * q / 16, 0.02 + math.sin(a + (q / 16) * (a - math.pi / 2) * 1.1) * L * q / 16) for q in range(17)]
        for q in range(1, 17):
            dx, dy = P[q][0] - P[q - 1][0], P[q][1] - P[q - 1][1]
            b = math.atan2(dy, dx)
            t = q / 16
            for s in (-1, 1): c.leaf(P[q][0], P[q][1], b + s * 1.05, 0.125 * math.sin(math.pi * min(t * 0.8 + 0.2, 1)) + 0.01, 0.017, 0, 0.5, U(0.8, 1.15), 0.1, (0.7, 0.6), 0.0, 0.85)
        c.stem(P, 0.005, 0.002, 1.1)
    c.save()


fern(512, 1536)


def corn(x, y, cane):
    c = Cell(x, y, 256, 512)
    n = 4 if cane else 2
    for s in range(n):
        px = 0.5 + (s - (n - 1) / 2) * (0.14 if cane else 0.24) + U(-0.02, 0.02)
        top = U(1.45, 1.62)
        c.stem([(px, 0.0), (px + 0.01, top * 0.5), (px + 0.02, top)], 0.020 if cane else 0.017, 0.008, 1.0)
        m = 11 if cane else 10
        for k in range(m):
            t = (0.42 if cane else 0.10) + (0.56 if cane else 0.82) * k / m
            z = 1 if k % 2 else -1
            a = math.pi / 2 - z * U(0.45, 0.8)
            c.leaf(px + 0.01, top * t, a, U(0.42, 0.62), U(0.022, 0.03), -z * U(-0.75, -0.45) * -1, 0.6, U(0.8, 1.2), 0.2, (0.42, 0.55), 0.0, 0.8)
        if cane:
            for k in range(7): c.leaf(px + 0.02, top * 0.94, math.pi / 2 + (k - 3) * 0.24, U(0.35, 0.5), 0.018, (k - 3) * -0.12, 0.5, 1.1, 0.2, (0.4, 0.5), 0.0, 0.85)
        else:
            for k in range(9): c.leaf(px + 0.02, top - 0.01, math.pi / 2 + (k - 4) * 0.17, U(0.13, 0.2), 0.007, 0, 0.2, 1.5, 0.1, (0.5, 0.6), 0.0, 1.0)
            for z in (-1, 1): c.leaf(px + 0.01, top * (0.42 + 0.07 * z), math.pi / 2 - z * 0.35, 0.20, 0.026, 0, 0.3, 1.45, 0.1, (0.7, 0.5), 9.0, 0.9)
    c.save()


corn(768, 1024, False)
corn(0, 1280, True)


def dry(x, y):
    c = Cell(x, y, 256, 256)
    def br(px, py, a, l, r, d):
        qx, qy = px + math.cos(a) * l, py + math.sin(a) * l
        c.stem([(px, py), ((px + qx) / 2 + U(-0.01, 0.01), (py + qy) / 2), (qx, qy)], r, r * 0.6, U(0.8, 1.1))
        if d == 0: return
        for z in (-1, 1): br(qx, qy, a + z * U(0.25, 0.6), l * U(0.66, 0.85), r * 0.62, d - 1)
        if d < 3 and U(0, 1) < 0.6: c.leaf(qx, qy, a + U(-1, 1), 0.05, 0.014, 0, 0.3, 1.2, 0)
    for k in range(5): br(0.5 + (k - 2) * 0.03, 0.0, math.pi / 2 + (k - 2) * 0.33, 0.22, 0.012, 5)
    c.save()


dry(256, 1280)


def ivy(x, y):
    c = Cell(x, y, 256, 256)
    for k in range(230):
        px, py = U(0.06, 0.94), 1.0 - U(0.03, 1.0) ** 1.15 * 0.93
        if py < 0.5 + 0.42 * abs(math.sin(px * 9.0)) * U(0.0, 1.0) - 0.42 + 0.30 * abs(math.sin(px * 7.0)): continue
        a = -math.pi / 2 + U(-0.7, 0.7)
        s = U(0.055, 0.085)
        t = U(0.75, 1.2)
        for z in (-1, 0, 1): c.leaf(px, py, a + z * 0.75, s * (1.0 if z == 0 else 0.75), s * 0.33, 0, 0.35, t, 0.1, (0.65, 0.6), 0.0, 0.82)
    c.save()


ivy(256, 1536)
# arbusto inteiro para longe
BL = [((0, 3.7, 0), 1.0), ((0.8, 3.55, 0.2), 0.75), ((-0.8, 3.5, 0.3), 0.75), ((0.1, 3.6, -0.7), 0.8)]
bl = crown3d(1900, BL, 0.24)
c = Cell(768, 1792, 256, 256)
core(c, BL, SIDE, 1 / 3.6, 0.5, 0.5 - 3.6 / 3.6)
leaves3d(c, bl, SIDE, 1 / 3.6, 0.5, 0.5 - 3.6 / 3.6)
c.save()

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "leaves.png")
Image.fromarray((np.clip(ATLAS, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(out, optimize=True)
print("ok", os.path.getsize(out) // 1024, "KB")
