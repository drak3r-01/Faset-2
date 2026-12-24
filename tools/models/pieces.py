"""Pièces d'architecture communes aux décors : murs percés, fenêtres, toits, escaliers, garde-corps."""
import math
import sys

import numpy as np

from forge import TILING, Model, fbm, frame, rng, rot, tint, v3

TILING.update({"thatch": 0.4, "tile": 0.42, "brick": 0.4, "cobble": 0.3, "board": 0.55, "sand": 0.25, "moon": 0.14, "dirt": 0.2})
DARK, WARM, CREAM = tint("6b4a36"), tint((1.0, 0.62, 0.28), 0.62), tint("f3e6d0")
RED, GREEN, BLUE, GOLD, WHITE = tint("c23a30"), tint("2f6b46"), tint("2f6fb0"), tint("e6b03c"), (1, 1, 1)
IRON = (0.22, 0.24, 0.28)
Y = (0, 1, 0)
LIBRARY = {}


def model(fn):
    """Inscrit une fonction qui reçoit un Model vide et le remplit."""
    LIBRARY[fn.__name__] = fn
    return fn


def main():
    for name in sys.argv[1:] or LIBRARY:
        m = Model(name)
        rng.seed(name)
        LIBRARY[name](m)
        m.export()


def turn(deg):
    return rot(Y, deg)


def both(m, box, *a, **k):
    """Boîte visible et solide."""
    m.box(box, *a, **k)
    r = k.get("r", a[3] if len(a) > 3 else None)
    m.solid(a[0], a[1], r)


def prism(m, mat, poly, z0, z1, color=WHITE):
    """Polygone convexe (x, y), sens direct, extrudé de z0 à z1."""
    t = TILING.get(mat, 0.4)
    n = len(poly)
    for z, d in ((z1, 1), (z0, -1)):
        f = tuple(range(n))
        m.add(mat, [(x, y, z) for x, y in poly], [f if d > 0 else f[::-1]], [(0, 0, d)] * n, [(x * t, -y * t) for x, y in poly], color)
    run = 0.0
    for i in range(n):
        (ax, ay), (bx, by) = poly[i], poly[(i + 1) % n]
        l = math.hypot(bx - ax, by - ay)
        nn = (by - ay, ax - bx, 0)
        m.add(mat, [(ax, ay, z1), (ax, ay, z0), (bx, by, z0), (bx, by, z1)], [(0, 1, 2, 3)], [nn] * 4,
              [(run * t, z1 * t), (run * t, z0 * t), ((run + l) * t, z0 * t), ((run + l) * t, z1 * t)], color)
        run += l


def ring(r, n, y=0.0, axis=1, phase=0.0):
    out = []
    for i in range(n):
        a = math.tau * i / n + phase
        c, s = math.cos(a) * r, math.sin(a) * r
        out.append(v3(c, y, s) if axis == 1 else v3(c, s, y))
    return out


def spans(a, b, holes, lo, hi):
    """Morceaux de [a, b] laissés pleins entre les hauteurs lo et hi."""
    x, out = a, []
    for c, w, h0, h1 in sorted(holes):
        if h0 < hi - 1e-3 and h1 > lo + 1e-3:
            if c - w / 2 > x + 1e-3:
                out.append((x, c - w / 2))
            x = max(x, c + w / 2)
    if b > x + 1e-3:
        out.append((x, b))
    return out


def wall(m, a, b, y0, y1, holes=(), mat="plaster", color=WHITE, thick=0.2, boards=0.0, inner=None):
    """Mur droit de a à b (x, z), percé de trous (centre depuis le milieu, largeur, bas, haut depuis y0).
    boards > 0 : bardage de planches de cette hauteur, posé dehors (à droite de a -> b)."""
    a, b = v3(a[0], 0, a[1]), v3(b[0], 0, b[1])
    l = np.linalg.norm(b - a)
    r = frame(b - a)
    holes = [(c, w, lo + y0, hi + y0) for c, w, lo, hi in holes]
    cuts = sorted({y0, y1} | {h for q in holes for h in q[2:] if y0 < h < y1})
    with m.at((a + b) / 2, r):
        for lo, hi in zip(cuts, cuts[1:]):
            for s, e in spans(-l / 2, l / 2, holes, lo, hi):
                c, size = ((s + e) / 2, (lo + hi) / 2, 0), (e - s, hi - lo, thick)
                m.box(mat if not boards else "board", c, size, color if not boards else (inner or tint(color, 0.8)), bevel=0.01)
                b_, o = m.xf[-1]
                m.solid(b_ @ np.array(c) + o, size, b_)
        if boards:
            n = round((y1 - y0) / boards)
            h = (y1 - y0) / n
            for i in range(n):
                lo = y0 + i * h
                for s, e in spans(-l / 2, l / 2, holes, lo + 0.02, lo + h - 0.02):
                    m.box("board", ((s + e) / 2, lo + h / 2, thick / 2 + 0.018), (e - s, h * 1.03, 0.03), tint(color, rng.uniform(0.86, 1.06)), rot((1, 0, 0), -4), 0.006)


def window(m, w, h, frame_c=CREAM, light=WARM, bars=(1, 1), depth=0.26, back=True):
    """Fenêtre au centre du repère, dehors vers +Z."""
    m.box("glow", (0, 0, 0.02), (w, h, 0.03), light, bevel=0.004)
    if back:
        m.box("glow", (0, 0, -0.03), (w, h, 0.03), (0.17, 0.24, 0.33), bevel=0.004)
    for s in (-1, 1):
        m.box("plaster", (s * (w / 2 + 0.045), 0, 0), (0.1, h + 0.18, depth), frame_c, bevel=0.012)
        m.box("plaster", (0, s * (h / 2 + 0.045), 0.02 if s < 0 else 0), (w + 0.2 + (0.1 if s < 0 else 0), 0.1, depth + (0.1 if s < 0 else 0)), frame_c, bevel=0.012)
    with m.details():
        for i in range(bars[0]):
            m.box("plaster", ((i + 1) / (bars[0] + 1) * w - w / 2, 0, 0.045), (0.035, h, 0.025), frame_c, bevel=0.005)
        for i in range(bars[1]):
            m.box("plaster", (0, (i + 1) / (bars[1] + 1) * h - h / 2, 0.045), (w, 0.035, 0.025), frame_c, bevel=0.005)


def windows(m, a, b, y, holes, **k):
    """Une fenêtre dans chaque trou de mur (même repère que wall)."""
    a, b = v3(a[0], 0, a[1]), v3(b[0], 0, b[1])
    for c, w, lo, hi in holes:
        with m.at((a + b) / 2, frame(b - a)):
            with m.at((c, y + (lo + hi) / 2, 0)):
                window(m, w - 0.02, hi - lo - 0.02, **k)


def stairs(m, bottom, top, width, mat="board", color=WHITE, side=None, step=0.24):
    """Escalier droit et sa rampe solide ; bottom et top : milieu de la première et de la dernière arête."""
    a, b = v3(*bottom), v3(*top)
    flat = v3(b[0] - a[0], 0, b[2] - a[2])
    n = max(2, round((b[1] - a[1]) / step))
    r = frame(flat)
    run, rise = np.linalg.norm(flat) / n, (b[1] - a[1]) / n
    for i in range(n):
        c = a + unit3(flat) * run * (i + 0.5) + v3(0, rise * (i + 1) - 0.04, 0)
        m.box(mat, c, (run + 0.05, 0.08, width), tint(color, rng.uniform(0.9, 1.05)), r, 0.012, 2)
        if mat != "board":
            m.box(mat, c - v3(0, rise / 2 + 0.03, 0), (run, rise, width - 0.04), tint(color, 0.85), r, 0.01)
    f = frame(b - a)
    m.solid((a + b) / 2 - f[:, 1] * 0.1, (np.linalg.norm(b - a) + 0.1, 0.2, width), f)
    for s in (-1, 1):  # limons
        o = r[:, 2] * s * (width / 2 + 0.03)
        m.beam("board", a + o + v3(0, -0.02, 0), b + o + v3(0, -0.02, 0), 0.06, 0.3, side or tint(color, 0.7), bevel=0.012)


def unit3(a):
    return a / np.linalg.norm(a)


def rail(m, pts, h=1.0, color=WHITE, gap=1.3, r=0.04, mat="board", mid=1, solid=True):
    """Garde-corps le long de points posés au sol."""
    for a, b in zip(pts, pts[1:]):
        a, b = v3(*a), v3(*b)
        l = np.linalg.norm(b - a)
        n = max(1, round(l / gap))
        for i in range(n + 1):
            p = a + (b - a) * i / n
            m.box(mat, p + v3(0, h / 2, 0), (r * 2.1, h, r * 2.1), color, bevel=0.01, grain=1)
        for k in range(mid + 1):
            y = h * (1 - 0.5 * k)
            m.beam(mat, a + v3(0, y, 0), b + v3(0, y, 0), r * 1.6, r * (2.4 if k == 0 else 1.6), color, bevel=0.01)
        if solid:
            f = frame(b - a)
            m.solid((a + b) / 2 + v3(0, h / 2, 0), (l, h, 0.1), f)


def gable(m, mat, half, y0, rise, z, thick=0.2, color=WHITE):
    prism(m, mat, [(-half, y0), (half, y0), (0, y0 + rise)], z - thick / 2, z + thick / 2, color)


def pitched(m, mat, half, y, rise, length, eave=0.4, over=0.4, thick=0.14, color=WHITE, solid=True, trim=None, axis=0):
    """Toit à deux pentes, faîte le long de Z (axis = 1 : le long de X)."""
    slope = rise / half
    tilt = math.degrees(math.atan(slope))
    l = math.hypot(half + eave, (half + eave) * slope)
    with m.at((0, 0, 0), turn(90) if axis else None):
        b_, o = m.xf[-1]
        for s in (-1, 1):
            r = rot((0, 0, 1), -s * tilt)
            c = v3(s * (half + eave) / 2, y + rise - (half + eave) / 2 * slope + thick / 2, 0)
            m.box(mat, c, (l + thick * 0.5, thick, length + 2 * over), color, r, 0.02)
            if solid:
                m.solid(b_ @ c + o, (l, thick, length + 2 * over), b_ @ r)
            for z in (-1, 1):
                zz = z * (length / 2 + over)
                m.beam("board", (0, y + rise + 0.02, zz), (s * (half + eave), y + rise - (half + eave) * slope + 0.02, zz), 0.07, 0.22, trim or tint(DARK, 1.2), bevel=0.012)
        m.tube("board", [(0, y + rise + thick, -length / 2 - over), (0, y + rise + thick, length / 2 + over)], 0.08, 6, trim or tint(DARK, 1.2))


def sheet_roof(m, w, d, y, h, eave, lift, mat="tile", color=WHITE, ridge=0.0, thick=0.12, ribs=0, rib_c=None, drop=0.0):
    """Toit à quatre pans aux angles relevés. w, d : demi-côtés au bord ; ridge : demi-longueur du faîte sur X."""
    def fn(u, v):
        x, z = u * 2 - 1, v * 2 - 1
        k = q = max(abs(x), abs(z))  # 0 au faîte, 1 au bord
        if ridge:  # le premier anneau s'aplatit sur la ligne de faîte
            k = max(0.0, (q - 1 / 7) * 7 / 6)
        px = 0.0 if q < 1e-6 else (x / q) * (ridge * (1 - k) + w * k)
        pz = 0.0 if q < 1e-6 else (z / q) * d * k
        corner = (abs(x) * abs(z)) ** 1.5 * k
        yy = y + h * (1 - k) ** 1.45 + lift * corner * k ** 3 - drop * k * k * (1 - corner)
        t = thick * (0.6 + 0.4 * k)
        return (px, yy - t, pz), (px, yy, pz)
    m.sheet(mat, 14, 14, fn, color)
    for sx in (-1, 1):
        for sz in (-1, 1):  # arêtiers
            pts = [v3(*fn(0.5 + sx * k / 2, 0.5 + sz * k / 2)[1]) + v3(0, 0.02, 0) for k in np.linspace(0.02, 1.0, 9)]
            m.tube(mat, pts, [0.07] * 8 + [0.1], 6, rib_c or tint(color, 0.8))
    if ridge > 0:
        m.tube(mat, [(-ridge - 0.15, y + h + 0.05, 0), (ridge + 0.15, y + h + 0.05, 0)], 0.12, 7, rib_c or tint(color, 0.8))
    n = 6
    for sx, sz, lx, lz in ((0, 1, 1, 0), (0, -1, 1, 0), (1, 0, 0, 1), (-1, 0, 0, 1)):  # rive
        pts = []
        for i in range(n * 2 + 1):
            t = i / n - 1
            u, v = 0.5 + (sx + lx * t) / 2, 0.5 + (sz + lz * t) / 2
            pts.append(v3(*fn(u, v)[0]) + v3(0, 0.03, 0))
        m.tube("board", pts, 0.05, 5, tint(DARK, 0.9))


def thatch(m, r, y, h, layers=5, sides=14, squash=1.0, color=WHITE, tuft=True):
    """Toit de paille conique en jupes superposées. squash : profondeur / largeur."""
    for i in range(layers):
        k0, k1 = i / layers, (i + 1.35) / layers
        r0, r1 = r * (1 - k0) ** 0.92 + 0.05, max(r * (1 - min(k1, 1)) ** 0.92, 0.06)
        y0, y1 = y + h * k0, y + h * min(k1, 1.02)
        rings = []
        for rr, yy, jag in ((r0 * 0.9, y0 + 0.04, 0), (r0, y0 - 0.06, 1), (r0 * 1.01, y0 + 0.08, 0.6), (r1, y1, 0)):
            q = []
            for s in range(sides * (2 if i < 3 else 1)):
                a = math.tau * s / (sides * (2 if i < 3 else 1))
                j = 1 + 0.035 * jag * fbm(math.cos(a) * 3, i, math.sin(a) * 3, 2)
                dy = (-0.1 if s % 2 else 0.05) * jag * (0.6 + 0.4 * fbm(a * 3, i, 1))
                q.append((math.cos(a) * rr * j, yy + dy, math.sin(a) * rr * j * squash))
            rings.append(q)
        m.skin("thatch", rings, tint(color, 0.82 + 0.05 * i))
    if tuft:
        m.lathe("thatch", (0, y + h - 0.12, 0), [(0, 0), (0.16, 0.05), (0.1, 0.22), (0.2, 0.5), (0, 0.4)], 9, tint(color, 1.05))


def lantern(m, p, s=1.0, c=IRON, light=(1.0, 0.66, 0.3)):
    with m.at(p):
        m.box("glow", (0, 0, 0), (0.12 * s, 0.18 * s, 0.12 * s), light, bevel=0.008)
        m.box("metal", (0, -0.11 * s, 0), (0.18 * s, 0.04 * s, 0.18 * s), c, bevel=0.008)
        m.lathe("metal", (0, 0.09 * s, 0), [(0, 0), (0.13 * s, 0), (0.04 * s, 0.09 * s), (0, 0.13 * s)], 6, c)


def text(m, s, c, size, color, mat="plaster", depth=0.03, r=None):
    """Mot en lettres de blocs, centré en c, lisible depuis +Z du repère."""
    glyphs = {"A": "0111010001111111000110001", "B": "1111010001111101000111110", "C": "0111110000100001000001111", "D": "1111010001100011000111110",
              "E": "1111110000111101000011111", "F": "1111110000111101000010000", "G": "0111110000100111000101111", "H": "1000110001111111000110001",
              "I": "1111100100001000010011111", "K": "1000110010111001001010001", "L": "1000010000100001000011111", "M": "1000111011101011000110001",
              "N": "1000111001101011001110001", "O": "0111010001100011000101110", "P": "1111010001111101000010000", "Q": "0111010001101011001001101",
              "R": "1111010001111101001010001", "S": "0111110000011100000111110", "T": "1111100100001000010000100", "U": "1000110001100011000101110",
              "V": "1000110001010100101000100", "X": "1000101010001000101010001", "Y": "1000101010001000010000100", "Z": "1111100010001000100011111", " ": "0" * 25}
    u = size / 5
    w = len(s) * u * 6 - u
    with m.at(c, r):
        for i, ch in enumerate(s):
            g = glyphs[ch]
            for row in range(5):
                col = 0
                while col < 5:  # traits horizontaux fusionnés
                    if g[row * 5 + col] == "0":
                        col += 1
                        continue
                    e = col
                    while e < 5 and g[row * 5 + e] == "1":
                        e += 1
                    m.box(mat, (-w / 2 + (i * 6 + (col + e) / 2) * u, (2 - row) * u, 0), ((e - col) * u, u * 1.04, depth), color, bevel=0.002)
                    col = e


def crate(m, c, s=0.9, r=None, color=WHITE):
    with m.at(c, r):
        b_, o = m.xf[-1]
        m.box("board", (0, s / 2, 0), (s * 0.94, s * 0.94, s * 0.94), tint(color, 0.8), bevel=0.01)
        for x in (-1, 1):
            for z in (-1, 1):
                m.box("board", (x * s * 0.45, s / 2, z * s * 0.45), (s * 0.12, s, s * 0.12), color, bevel=0.012, grain=1)
            for y in (0.06, 0.94):
                m.box("board", (x * s * 0.46, s * y, 0), (s * 0.1, s * 0.12, s * 0.8), color, bevel=0.012)
                m.box("board", (0, s * y, x * s * 0.46), (s * 0.8, s * 0.12, s * 0.1), color, bevel=0.012)
        m.solid(b_ @ v3(0, s / 2, 0) + o, (s, s, s), b_)


def barrel(m, c, s=1.0, color=WHITE, hoop=IRON):
    with m.at(c):
        b_, o = m.xf[-1]
        m.lathe("board", (0, 0, 0), [(0, 0), (0.3 * s, 0), (0.37 * s, 0.3 * s), (0.37 * s, 0.6 * s), (0.3 * s, 0.9 * s), (0.27 * s, 0.9 * s), (0.27 * s, 0.86 * s), (0, 0.86 * s)], 12, color)
        for y in (0.14, 0.34, 0.6, 0.78):
            rr = 0.34 if y in (0.14, 0.78) else 0.375
            m.tube("metal", ring(rr * s, 12, y * s), 0.016 * s, 4, hoop, closed=True)
        m.solid(o + b_ @ v3(0, 0.45 * s, 0), (0.62 * s, 0.9 * s, 0.62 * s), b_)
