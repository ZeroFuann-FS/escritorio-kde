#!/usr/bin/env python3
"""Fondo «curvas de nivel» de ZeroFuann (fase 1 del escritorio monocromo, 8 dic 2026).

Genera ~/Imágenes/Fondos/zerofuann-curvas.png (1920x1080): degradado casi negro,
curvas de nivel grises (marching squares sobre ruido de valor), grano y la Z en
contorno fino cortada en la esquina superior derecha. Mismo algoritmo que el boceto.
Uso: python3 generar-curvas.py [--ancho 1920 --alto 1080] [--mezcla 0..1] [--salida archivo.png]
  --mezcla mezcla el ruido con un segundo ruido: con varios valores salen los cuadros del
  fondo animado del monitor (las curvas se transforman poco a poco).
"""
import argparse
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ap = argparse.ArgumentParser()
ap.add_argument("--ancho", type=int, default=1920)
ap.add_argument("--alto", type=int, default=1080)
ap.add_argument("--mezcla", type=float, default=0.0)   # 0..4 = vuelta completa (cuadros del fondo animado)
ap.add_argument("--brillo", type=float, default=1.0)   # multiplica la opacidad de las curvas
ap.add_argument("--salida", default=str(Path.home() / "Imágenes/Fondos/zerofuann-curvas-v2.png"))
args = ap.parse_args()
W, H = args.ancho, args.alto
SS = 2                      # supermuestreo para líneas suaves
w, h = W * SS, H * SS
Z_OPACIDAD = .07          # qué tan visible es la Z (antes .16)
SALIDA = Path(args.salida)


def rng(s):
    def f():
        nonlocal s
        s = (s * 1664525 + 1013904223) & 0xFFFFFFFF
        return s / 4294967296
    return f


def ruido(seed):
    r, N = rng(seed), 64
    g = [r() for _ in range(N * N)]
    sm = lambda t: t * t * (3 - 2 * t)

    def v(x, y):
        xi, yi = math.floor(x), math.floor(y)
        xf, yf = sm(x - xi), sm(y - yi)
        m = lambda k: k % N
        a, b = g[m(yi) * N + m(xi)], g[m(yi) * N + m(xi + 1)]
        c, d = g[m(yi + 1) * N + m(xi)], g[m(yi + 1) * N + m(xi + 1)]
        return a + (b - a) * xf + (c - a) * yf + (a - b - c + d) * xf * yf

    return lambda x, y: v(x, y) * .6 + v(x * 2.1 + 5, y * 2.1 + 9) * .28 + v(x * 4.3 + 1, y * 4.3 + 3) * .12


# 1 · degradado radial (#1e1e20 abajo a la derecha → #0c0c0d)
base = Image.new("RGB", (W, H))
px = base.load()
cx0, cy0, rad = W * .85, H * 1.05, W * .9
for y in range(H):
    for x in range(W):
        t = min(1, math.hypot(x - cx0, y - cy0) / rad)
        px[x, y] = tuple(round(a + (b - a) * t) for a, b in zip((0x1e, 0x1e, 0x20), (0x0c, 0x0c, 0x0d)))
base = base.resize((w, h), Image.BILINEAR)

# 2 · curvas de nivel (en coordenadas del boceto: ancho lógico = W)
nz1, nz2 = ruido(28), ruido(91)
_ang = args.mezcla * math.pi / 2          # mezcla que conserva el contraste (no se pierden curvas a la mitad)
nz = (lambda x, y: nz1(x, y)) if args.mezcla <= 0 else (lambda x, y: .5 + (nz1(x, y) - .5) * math.cos(_ang) + (nz2(x, y) - .5) * math.sin(_ang))
cs = max(4, W / 220)
cols, rows = math.ceil(W / cs) + 1, math.ceil(H / cs) + 1
sc = 3.2 / W
val = [[nz(i * cs * sc * 1.6, j * cs * sc * 1.6) for i in range(cols)] for j in range(rows)]

capas = {}
for nombre, alfa in (("fuerte", .13 * args.brillo), ("suave", .055 * args.brillo)):
    capas[nombre] = (Image.new("L", (w, h), 0), alfa)
for L in range(16):
    lv = .18 + L * .04
    capa, _ = capas["fuerte" if L % 4 == 0 else "suave"]
    dr = ImageDraw.Draw(capa)
    for j in range(rows - 1):
        for i in range(cols - 1):
            a, b, c, d = val[j][i], val[j][i + 1], val[j + 1][i + 1], val[j + 1][i]
            x, y, p = i * cs, j * cs, []

            def e(v1, v2, x1, y1, x2, y2):
                if (v1 < lv) != (v2 < lv):
                    t = (lv - v1) / (v2 - v1)
                    p.append((x1 + (x2 - x1) * t, y1 + (y2 - y1) * t))

            e(a, b, x, y, x + cs, y); e(b, c, x + cs, y, x + cs, y + cs)
            e(c, d, x + cs, y + cs, x, y + cs); e(d, a, x, y + cs, x, y)
            for k in range(0, len(p) - 1, 2):
                dr.line([(p[k][0] * SS, p[k][1] * SS), (p[k + 1][0] * SS, p[k + 1][1] * SS)], fill=255, width=SS)

for capa, alfa in capas.values():
    blanco = Image.new("RGB", (w, h), (255, 255, 255))
    base = Image.composite(blanco, base, capa.point(lambda v: round(v * alfa)))

# 3 · Z en contorno fino: right -6 %, top -4 %, ancho 44 % (viewBox 64), opacidad .16
def z_puntos():
    pts = [(15, 15), (39.5, 15)]
    # arco a5.5 de (39.5,15) a (43.9,23.8): centro aprox. (39.5,20.5)
    cxa, cya, r = 39.5, 20.5, 5.5
    a0, a1 = math.atan2(15 - cya, 39.5 - cxa), math.atan2(23.8 - cya, 43.9 - cxa)
    if a1 < a0:
        a1 += 2 * math.pi
    for k in range(1, 16):
        a = a0 + (a1 - a0) * k / 16
        pts.append((cxa + r * math.cos(a), cya + r * math.sin(a)))
    pts += [(43.9, 23.8), (27.5, 41), (44, 41), (44, 49), (15, 49), (15, 43.5), (32.7, 23), (15, 23), (15, 15)]
    return pts

zw = W * .44
esc = zw / 64
ox, oy = W - zw + W * .06, -W * .04
zc = Image.new("L", (w, h), 0)
ImageDraw.Draw(zc).line([((ox + x * esc) * SS, (oy + y * esc) * SS) for x, y in z_puntos()],
                        fill=255, width=max(1, round(.25 * esc * SS)), joint="curve")
base = Image.composite(Image.new("RGB", (w, h), (255, 255, 255)), base, zc.point(lambda v: round(v * Z_OPACIDAD)))

# 4 · bajar a tamaño final y grano
img = base.resize((W, H), Image.LANCZOS)
grano = Image.effect_noise((W, H), 40).convert("RGB")
img = ImageChops.blend(img, ImageChops.overlay(img, grano), .35)
img.save(SALIDA, optimize=True)
print(SALIDA)
