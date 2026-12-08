#!/usr/bin/env python3
"""Cursor «ZeroFuann Pixel» (8 dic 2026): pixeles negros con borde blanco y un pixel morado;
la espera es el logo Z. suave que gira con frenado y el punto morado que late.

Genera ~/.icons/ZeroFuann-Pixel con:
  cursors_scalable/  SVG + metadata.json (Plasma 6, nítido a cualquier tamaño)
  cursors/           Xcursor 24/32/48/64 (XWayland, Steam, juegos)
Lo que no está diseñado aquí lo hereda de breeze_cursors.
Uso: python3 generar.py
"""
import json, math, os, shutil, struct
from pathlib import Path
from PIL import Image, ImageDraw

DESTINO = Path.home() / ".icons/ZeroFuann-Pixel"   # Plasma busca los cursores aquí
NEGRO, BLANCO, MORADO, CAJA = "#141415", "#f2f2f2", "#a78bfa", "#141415"
PX = 1.75                      # tamaño de cada pixel en el lienzo de 32
TAMANOS = [24, 32, 48, 64]
SS = 4                         # supermuestreo al rasterizar

# ---------------- mapas de pixeles (x = cuerpo, m = morado) ----------------
MAPAS = {
 "flecha": ("""
x..........
xx.........
xxx........
xxxx.......
xxxxx......
xxxxxx.....
xxxxxxx....
xxxxxxxx...
xxxxxxxxx..
xxxxxxxxxx.
xxxxxxx....
xxx.xxxx...
xx..xxxx...
x....xxxm..
.....xxxmm.""", 4, 3),
 "mano": ("""
....xx.....
...xxxx....
...xxxx....
...xxxx....
...xxxxxxx.
...xxxxxxxx
.xxxxxxxxxx
xxxxxxxxxxx
xxxxxxxxxxx
.xxxxxxxxxx
..xxxxxxxx.
...xxxxxxm.""", 6, 4),
 "texto": ("""
xxx.xxx
...x...
...x...
...x...
...x...
...x...
...x...
...x...
...x...
...x...
xxx.xxx""", 10, 6.5),
 "no": ("""
..xxxxx..
.xx...xx.
xx...xxxx
x...xxx.x
x..xxx..x
x.xxx...x
xxxx...xx
.xx...xx.
..xxxxx..""", 8, 8),
 "mover": ("""
.....x.....
....xxx....
.....x.....
.x...x...x.
xxxxxxxxxxx
.x...x...x.
.....x.....
....xxx....
.....x.....""", 6.5, 8),
 "diag": ("""
xxxx.....
xxx......
xx.x.....
x...x....
.....x...
......x.x
.......xx
......xxx
.....xxxx""", 8, 8),
 "hor": ("""
..x.........x..
.xx.........xx.
xxxxxxxxxxxxxxx
.xx.........xx.
..x.........x..""", 2.9, 11.6),
 "cruz": ("""
....x....
....x....
....x....
.........
xxx.m.xxx
.........
....x....
....x....
....x....""", 8.1, 8.1),
}

def filas_de(mapa):
    return [r.strip() for r in mapa.strip().split("\n")]

def transponer(mapa):
    f = filas_de(mapa); h, w = len(f), max(len(r) for r in f)
    f = [r.ljust(w, ".") for r in f]
    return "\n".join("".join(f[y][x] for y in range(h)) for x in range(w))

def espejo(mapa):
    return "\n".join(r[::-1] for r in filas_de(mapa))

MAPAS["ver"] = (transponer(MAPAS["hor"][0]), 11.6, 2.9)
MAPAS["diag2"] = (espejo(MAPAS["diag"][0]), 8, 8)

def rects_pixel(mapa, ox, oy):
    """Devuelve [(x, y, w, h, color)] en coordenadas de 32: borde blanco y luego cuerpo."""
    f = filas_de(mapa)
    lleno = lambda x, y: 0 <= y < len(f) and 0 <= x < len(f[y]) and f[y][x] != "."
    borde, cuerpo, vistos = [], [], set()
    for y, r in enumerate(f):
        for x, ch in enumerate(r):
            if ch == ".":
                continue
            cuerpo.append((ox + x * PX, oy + y * PX, PX, PX, MORADO if ch == "m" else NEGRO))
            for dx, dy in [(-1,0),(1,0),(0,-1),(0,1),(-1,-1),(1,1),(1,-1),(-1,1)]:
                if not lleno(x + dx, y + dy) and (x + dx, y + dy) not in vistos:
                    vistos.add((x + dx, y + dy))
                    borde.append((ox + (x + dx) * PX, oy + (y + dy) * PX, PX, PX, BLANCO))
    return borde + cuerpo

# ---------------- espera: logo Z. suave ----------------
Z_POLI = [(11.2,11.2),(18.6,11.2),(19.4,11.45),(19.85,12.1),(19.9,12.9),(19.6,13.6),(14.8,19.5),(19.8,19.5),
          (19.8,21.9),(11.2,21.9),(11.2,20.3),(16.6,14.1),(11.2,14.1)]

def bezier(p1x, p1y, p2x, p2y):
    def b(t, a, c): return 3*a*t*(1-t)**2 + 3*c*t*t*(1-t) + t**3
    def f(x):
        lo, hi = 0.0, 1.0
        for _ in range(40):
            m = (lo + hi) / 2
            if b(m, p1x, p2x) < x: lo = m
            else: hi = m
        return b((lo + hi) / 2, p1y, p2y)
    return f

FRENO = bezier(.6, .05, .3, 1)
N_ESPERA, DUR = 26, 1300          # 26 cuadros en 1.3 s (50 ms cada uno)

def estado_espera(i):
    t = i / N_ESPERA                         # 0..1
    giro = 360 * FRENO(min(1, t / .8))       # vuelta en el 80 % del tiempo y pausa
    fase = ((i * DUR / N_ESPERA) % 650) / 650
    opac = .25 + .75 * (1 - abs(fase - .5) * 2)
    return giro, opac

# ---------------- SVG ----------------
def svg_rects(rs):
    return "".join(f'<rect x="{x:.2f}" y="{y:.2f}" width="{w+.02:.2f}" height="{h+.02:.2f}" fill="{c}"/>' for x, y, w, h, c in rs)

def svg_doc(cuerpo):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32" shape-rendering="crispEdges">{cuerpo}</svg>\n'

def svg_espera(i):
    giro, opac = estado_espera(i)
    zeta = "M" + " L".join(f"{x} {y}" for x, y in Z_POLI) + " Z"
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32">'
            f'<g transform="rotate({giro:.2f} 16 16)"><rect x="7" y="7" width="18" height="18" rx="4.2" fill="{CAJA}" stroke="{BLANCO}" stroke-width="1.4"/>'
            f'<path d="{zeta}" fill="{BLANCO}"/></g>'
            f'<circle cx="26.2" cy="24.6" r="2.4" fill="{MORADO}" fill-opacity="{opac:.2f}" stroke="{BLANCO}" stroke-opacity="{opac:.2f}" stroke-width=".8"/></svg>\n')

# ---------------- PNG (para Xcursor) ----------------
def png_rects(rs, tam):
    e = tam * SS / 32
    im = Image.new("RGBA", (tam * SS, tam * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for x, y, w, h, c in rs:
        d.rectangle([x * e, y * e, (x + w) * e - 1, (y + h) * e - 1], fill=c)
    return im.resize((tam, tam), Image.LANCZOS)

def png_espera(i, tam):
    giro, opac = estado_espera(i)
    e = tam * SS / 32
    capa = Image.new("RGBA", (tam * SS, tam * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(capa)
    d.rounded_rectangle([6.3 * e, 6.3 * e, 25.7 * e, 25.7 * e], radius=4.9 * e, fill=BLANCO)
    d.rounded_rectangle([7.7 * e, 7.7 * e, 24.3 * e, 24.3 * e], radius=3.5 * e, fill=CAJA)
    d.polygon([(x * e, y * e) for x, y in Z_POLI], fill=BLANCO)
    capa = capa.rotate(-giro, resample=Image.BICUBIC, center=(16 * e, 16 * e))
    punto = Image.new("RGBA", capa.size, (0, 0, 0, 0))
    dp = ImageDraw.Draw(punto)
    dp.ellipse([(26.2 - 2.8) * e, (24.6 - 2.8) * e, (26.2 + 2.8) * e, (24.6 + 2.8) * e], fill=BLANCO)
    dp.ellipse([(26.2 - 2.4) * e, (24.6 - 2.4) * e, (26.2 + 2.4) * e, (24.6 + 2.4) * e], fill=MORADO)
    a = punto.getchannel("A").point(lambda v: int(v * opac)); punto.putalpha(a)
    capa.alpha_composite(punto)
    return capa.resize((tam, tam), Image.LANCZOS)

def xcursor(cuadros):
    """cuadros: [(tam, img, hx, hy, delay)] → bytes Xcursor."""
    cab, toc, datos = 16, [], b""
    pos = cab + 12 * len(cuadros)
    trozos = []
    for tam, im, hx, hy, delay in cuadros:
        px = bytearray()
        for r, g, b, a in im.get_flattened_data():
            px += struct.pack("<I", (a << 24) | ((r * a // 255) << 16) | ((g * a // 255) << 8) | (b * a // 255))
        trozo = struct.pack("<IIIIIIIII", 36, 0xFFFD0002, tam, 1, im.width, im.height,
                            min(round(hx * tam / 32), im.width - 1), min(round(hy * tam / 32), im.height - 1), delay) + bytes(px)
        toc.append(struct.pack("<III", 0xFFFD0002, tam, pos)); pos += len(trozo); trozos.append(trozo)
    return struct.pack("<4sIII", b"Xcur", cab, 0x10000, len(cuadros)) + b"".join(toc) + b"".join(trozos)

# ---------------- catálogo ----------------
# nombre principal: (mapa, hotspot x, hotspot y)  · los alias apuntan al principal
CURSORES = {
    "default": ("flecha", 5, 4),     "pointer": ("mano", 14, 4),   "text": ("texto", 16, 16),
    "not-allowed": ("no", 16, 16),   "move": ("mover", 16, 16),    "size_fdiag": ("diag", 16, 16),
    "size_bdiag": ("diag2", 16, 16), "size_hor": ("hor", 16, 16),  "size_ver": ("ver", 16, 16),
    "crosshair": ("cruz", 16, 16),   "openhand": ("mano", 14, 10), "closedhand": ("mano", 14, 10),
}
ALIAS = {
    "default": ["arrow", "left_ptr", "top_left_arrow", "context-menu"],
    "pointer": ["hand1", "hand2", "pointing_hand", "e29285e634086352946a0e7090d73106", "9d800788f1b08800ae810202380a0822"],
    "text": ["xterm", "ibeam", "vertical-text"],
    "not-allowed": ["crossed_circle", "circle", "forbidden", "no-drop", "dnd-no-drop", "03b6e0fcb3499374a867c041f52298f0"],
    "move": ["fleur", "all-scroll", "size_all"],
    "size_fdiag": ["nwse-resize", "nw-resize", "se-resize", "bd_double_arrow", "top_left_corner", "bottom_right_corner"],
    "size_bdiag": ["nesw-resize", "ne-resize", "sw-resize", "fd_double_arrow", "top_right_corner", "bottom_left_corner"],
    "size_hor": ["ew-resize", "e-resize", "w-resize", "h_double_arrow", "col-resize", "sb_h_double_arrow", "left_side", "right_side", "split_h"],
    "size_ver": ["ns-resize", "n-resize", "s-resize", "v_double_arrow", "row-resize", "sb_v_double_arrow", "top_side", "bottom_side", "split_v", "00008160000006810000408080010102"],
    "crosshair": ["cross", "tcross", "cell", "plus"],
    "openhand": ["grab"],
    "closedhand": ["grabbing", "dnd-move", "dnd-none"],
    "wait": ["watch"],
    "progress": ["left_ptr_watch", "half-busy", "00000000000000020006000e7e9ffc3f", "08e8e1c95fe2fc01f976f1e063a24ccd", "3ecb610c1bf2410f44200f48c40d3599"],
}

def main():
    if DESTINO.exists():
        shutil.rmtree(DESTINO)
    esc, xc = DESTINO / "cursors_scalable", DESTINO / "cursors"
    esc.mkdir(parents=True); xc.mkdir(parents=True)
    (DESTINO / "index.theme").write_text(
        "[Icon Theme]\nName=ZeroFuann Pixel\nComment=Pixeles negros con borde blanco y el punto morado; espera con el logo Z.\nInherits=breeze_cursors\n")

    for nombre, (mapa, hx, hy) in CURSORES.items():
        m, ox, oy = MAPAS[mapa]
        rs = rects_pixel(m, ox, oy)
        carpeta = esc / nombre; carpeta.mkdir()
        (carpeta / f"{nombre}.svg").write_text(svg_doc(svg_rects(rs)))
        (carpeta / "metadata.json").write_text(json.dumps([{"filename": f"{nombre}.svg", "hotspot_x": hx, "hotspot_y": hy, "nominal_size": 32}], indent=4))
        (xc / nombre).write_bytes(xcursor([(t, png_rects(rs, t), hx, hy, 0) for t in TAMANOS]))

    for nombre in ("wait", "progress"):
        carpeta = esc / nombre; carpeta.mkdir()
        meta = []
        for i in range(N_ESPERA):
            f = f"{nombre}-{i+1:02d}.svg"
            (carpeta / f).write_text(svg_espera(i))
            meta.append({"filename": f, "delay": DUR // N_ESPERA, "hotspot_x": 16, "hotspot_y": 16, "nominal_size": 32})
        (carpeta / "metadata.json").write_text(json.dumps(meta, indent=4))
        (xc / nombre).write_bytes(xcursor([(t, png_espera(i, t), 16, 16, DUR // N_ESPERA) for t in TAMANOS for i in range(N_ESPERA)]))

    for principal, alias in ALIAS.items():
        for a in alias:
            for base in (esc, xc):
                destino = base / a
                if not destino.exists():
                    destino.symlink_to(principal)
    print(DESTINO)

if __name__ == "__main__":
    main()
