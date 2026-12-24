"""Fête foraine : grande roue, manège, chapiteau, stands, montagnes russes, tasses, entrée."""
import math

import numpy as np

from forge import fbm, frame, rng, rot, tint, v3
from pieces import (BLUE, CREAM, DARK, GOLD, IRON, RED, barrel, both, crate, main, model, prism, rail, ring, stairs, text, turn, wall)

PINK, TEAL, VIOLET, SUN, NAVY = tint("f0609a"), tint("2fb0a8"), tint("7a4fc0"), tint("ffc93a"), tint("26345e")
BULBS = ["ffd070", "ff5a5a", "5ad0ff", "ffe08a", "ff8ad0"]
A90 = rot((1, 0, 0), 90)


def bulbs(m, pts, k=0.05, cols=BULBS, power=0.6):
    with m.details():
        for i, p in enumerate(pts):
            m.box("glow", p, (k * 1.6, k * 1.6, k * 1.6), tint(cols[i % len(cols)], power), bevel=0.001)


def along(a, b, n):
    a, b = v3(*a), v3(*b)
    return [a + (b - a) * i / (n - 1) for i in range(n)]


def arc(r, n, a0=0.0, a1=math.tau, z=0.0):
    return [v3(math.cos(a0 + (a1 - a0) * i / n) * r, math.sin(a0 + (a1 - a0) * i / n) * r, z) for i in range(n + (0 if abs(a1 - a0 - math.tau) < 1e-6 else 1))]


@model
def ferris_wheel(m):
    """Grande roue : pieds, quai et moyeu à 11 m. La roue tourne (ferris_rotor), les nacelles aussi (ferris_cabin)."""
    H = 11.0
    both(m, "board", (0, 0.1, 0), (10.0, 1.2, 6.4), tint("c89a6a"), bevel=0.04)
    for i in range(40):
        m.box("board", (-5 + (i + 0.5) * 0.25, 0.72, 0), (0.24, 0.05, 6.5), tint("c89a6a", rng.uniform(0.85, 1.05)), bevel=0.005, grain=2)
    for s in (-1, 1):
        for x in (-4.4, 4.4):
            m.beam("metal", (x, 0.6, s * 2.5), (0, H, s * 1.35), 0.34, 0.42, CREAM, up=(0, 0, 1), bevel=0.03)
            m.solid((x * 0.92, 1.8, s * 2.4), (0.8, 2.6, 0.5))
            bulbs(m, along((x * 0.98, 1.0, s * 2.73), (x * 0.04, H - 0.4, s * 1.6), 20), 0.06)
        m.beam("metal", (-2.6, 5.0, s * 2.0), (2.6, 5.0, s * 2.0), 0.2, 0.26, RED, up=(0, 0, 1))
        m.lathe("metal", (0, H, s * 1.3), [(0, -0.2), (0.6, -0.2), (0.6, 0.2), (0, 0.24)], 16, RED, rot((1, 0, 0), 90 * s))
        stairs(m, (s * 6.9, -0.3, 0), (s * 5.0, 0.74, 0), 2.6, color=tint("c89a6a"))
    m.tube("metal", [(0, H, -1.5), (0, H, 1.5)], 0.22, 12, IRON)
    for z in (-3.1, 3.1):
        for a, b in ((-4.9, -1.2), (1.2, 4.9)):
            rail(m, [(a, 0.74, z), (b, 0.74, z)], 1.0, RED, 0.9, mat="metal")
    with m.at((-3.6, 0.74, -2.0)):  # cabine de commande
        wall(m, (-0.8, 0.8), (0.8, 0.8), 0, 2.2, [(0, 1.1, 0.9, 1.8)], "board", TEAL, 0.08)
        for a, b in (((0.8, 0.8), (0.8, -0.8)), ((-0.8, -0.8), (-0.8, 0.8)), ((0.8, -0.8), (-0.8, -0.8))):
            wall(m, a, b, 0, 2.2, (), "board", TEAL, 0.08)
        both(m, "plaster", (0, 2.28, 0), (2.0, 0.14, 2.0), CREAM, bevel=0.04)
    m.points = {"spin": (0, H, 0), "light_deck": (0, 3.2, 3.2), "light_back": (0, 3.2, -3.2)}


@model
def ferris_rotor(m):
    """Roue seule, rayon 9 m, axe Z. Les nacelles s'accrochent aux points cabin_0..11."""
    R = 9.0
    for z in (-1.0, 1.0):
        pts = arc(R, 48, z=z)
        m.tube("metal", pts, 0.11, 6, CREAM, closed=True, up=(0, 0, 1))
        m.tube("metal", arc(R * 0.82, 40, z=z), 0.07, 5, RED, closed=True, up=(0, 0, 1))
        for i in range(12):
            a = math.tau * i / 12
            d, e = v3(math.cos(a), math.sin(a), 0), v3(math.cos(a + math.tau / 24), math.sin(a + math.tau / 24), 0)
            m.beam("metal", d * 0.4 + v3(0, 0, z), d * R + v3(0, 0, z), 0.09, 0.13, (RED, SUN, TEAL)[i % 3], up=(0, 0, 1), bevel=0.01)
            m.beam("metal", d * R * 0.82 + v3(0, 0, z), e * R + v3(0, 0, z), 0.05, 0.07, CREAM, up=(0, 0, 1), bevel=0.01)
        m.lathe("metal", (0, 0, z), [(0, -0.12), (0.9, -0.12), (0.9, 0.12), (0, 0.16)], 18, SUN, rot((1, 0, 0), 90 if z > 0 else -90))
        # ampoules visibles de loin : dans le maillage principal
        for i in range(48):
            m.box("glow", pts[i] * 1.0 + v3(0, 0, 0.14 * z), (0.16, 0.16, 0.1), tint(BULBS[i % 5], 0.75), bevel=0.001)
        for i in range(12):
            a = math.tau * i / 12
            for k in range(6):
                p = v3(math.cos(a), math.sin(a), 0) * (1.6 + k * 1.15)
                m.box("glow", p + v3(0, 0, 1.12 * z), (0.12, 0.12, 0.08), tint(BULBS[(i + k) % 5], 0.7), bevel=0.001)
    for i in range(12):
        a = math.tau * i / 12
        p = v3(math.cos(a) * R, math.sin(a) * R, 0)
        m.tube("metal", [p + v3(0, 0, -1), p + v3(0, 0, 1)], 0.07, 6, IRON)
        m.points[f"cabin_{i}"] = tuple(p)


@model
def ferris_cabin(m):
    """Nacelle suspendue sous son axe."""
    for z in (-0.75, 0.75):
        m.tube("metal", [(0, 0, z), (0, -0.7, z)], 0.04, 5, IRON)
    m.lathe("plaster", (0, -1.0, 0), [(0, 0), (1.05, 0), (1.05, 0.08), (0.2, 0.45), (0, 0.5)], 12, CREAM)
    m.lathe("clean", (0, -2.3, 0), [(0, 0), (0.7, 0), (0.95, 0.25), (0.95, 0.8), (0.86, 0.8), (0.86, 0.3), (0, 0.24)], 12, RED)
    for i in range(6):
        a = math.tau * i / 6
        m.tube("metal", [(math.cos(a) * 0.9, -1.5, math.sin(a) * 0.9), (math.cos(a) * 0.9, -0.95, math.sin(a) * 0.9)], 0.03, 5, CREAM)
    for i in range(12):
        a = math.tau * i / 12
        m.box("glow", (math.cos(a) * 1.02, -0.98, math.sin(a) * 1.02), (0.08, 0.08, 0.08), tint(BULBS[i % 5], 0.7), bevel=0.001)


@model
def carousel(m):
    """Manège : socle et mât. Le plateau tournant est carousel_top (décor seul)."""
    m.lathe("board", (0, -0.7, 0), [(0, 0), (5.2, 0), (5.2, 1.15), (0, 1.15)], 28, tint("c89a6a"))
    m.tube("metal", ring(5.22, 28, 0.36), 0.07, 6, GOLD, closed=True)
    for k in range(4):
        m.solid((0, -0.12, 0), (9.6, 1.14, 4.1), turn(45 * k))
    m.lathe("plaster", (0, 0.45, 0), [(0, 0), (1.35, 0), (1.35, 0.3), (1.15, 0.4), (1.15, 3.5), (1.4, 3.7), (0, 3.7)], 12, CREAM)
    for k in range(2):
        m.solid((0, 2.3, 0), (2.4, 3.8, 1.2), turn(90 * k))
        m.solid((0, 2.3, 0), (2.0, 3.8, 1.6), turn(45 + 90 * k))
    for i in range(12):  # miroirs et dorures du mât
        a = math.tau * (i + 0.5) / 12
        with m.at((math.cos(a) * 1.13, 2.3, math.sin(a) * 1.13), turn(90 - math.degrees(a))):
            m.box("clean", (0, 0, 0), (0.42, 2.1, 0.05), (PINK, TEAL, SUN)[i % 3], bevel=0.015)
            m.box("glow", (0, 1.25, 0.02), (0.1, 0.1, 0.08), tint(BULBS[i % 5], 0.7), bevel=0.002)
    m.points = {"spin": (0, 0.45, 0), "light_a": (3.4, 3.4, 0), "light_b": (-3.4, 3.4, 0)}


def horse(m, c, body, saddle):
    with m.at(c):
        rings = []
        for x, y, r in ((-0.62, 1.12, 0.05), (-0.5, 1.1, 0.24), (-0.1, 1.05, 0.25), (0.35, 1.1, 0.26), (0.55, 1.2, 0.18)):
            rings.append([(x, y + math.cos(math.tau * j / 9) * r, math.sin(math.tau * j / 9) * r * 0.8) for j in range(9)])
        m.skin("clean", rings, body)
        m.tube("clean", [(0.42, 1.2, 0), (0.72, 1.62, 0), (0.78, 1.78, 0)], [0.17, 0.12, 0.1], 8, body)
        m.tube("clean", [(0.7, 1.84, 0), (1.05, 1.66, 0)], [0.12, 0.07], 8, body)
        m.tube("clean", [(0.36, 1.42, 0), (0.55, 1.75, 0), (0.7, 1.95, 0)], [0.07, 0.08, 0.05], 6, saddle)
        for s in (-1, 1):
            m.tube("clean", [(0.4, 0.98, s * 0.12), (0.72, 0.75, s * 0.12), (0.6, 0.45, s * 0.12)], [0.08, 0.055, 0.05], 6, body)
            m.tube("clean", [(-0.42, 1.0, s * 0.12), (-0.62, 0.7, s * 0.12), (-0.86, 0.5, s * 0.12)], [0.09, 0.06, 0.05], 6, body)
        m.tube("clean", [(-0.6, 1.2, 0), (-0.86, 1.1, 0), (-0.95, 0.75, 0)], [0.05, 0.08, 0.02], 6, saddle)
        m.box("clean", (-0.05, 1.32, 0), (0.42, 0.1, 0.42), saddle, bevel=0.04)
        m.tube("metal", [(0.05, 0.0, 0), (0.05, 3.4, 0)], 0.035, 6, GOLD)


@model
def carousel_top(m):
    """Plateau tournant : chevaux, mâts dorés et chapeau rayé."""
    cols = [CREAM, tint("8a5a3c"), tint("e8d0a8"), tint("d8d8e4")]
    for i in range(10):
        a = math.tau * i / 10
        r = 3.7 if i % 2 else 2.55
        with m.at((math.cos(a) * r, 0.05 + 0.18 * (i % 3), math.sin(a) * r), turn(-90 - math.degrees(a))):
            horse(m, (0, 0, 0), cols[i % 4], (RED, TEAL, VIOLET, SUN, PINK)[i % 5])
    n = 20
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        c = (RED, CREAM)[i % 2]
        p = [v3(math.cos(a) * 5.3, 3.55, math.sin(a) * 5.3) for a in (a0, a1)]
        top = v3(0, 5.5, 0)
        v = [top, p[0], p[1], top - v3(0, 0.1, 0), p[0] - v3(0, 0.1, 0), p[1] - v3(0, 0.1, 0)]
        vv, ff, nn = [], [], []
        for q in [(0, 2, 1), (3, 4, 5), (1, 2, 5, 4), (0, 1, 4, 3), (2, 0, 3, 5)]:
            ff.append(tuple(range(len(vv), len(vv) + len(q))))
            w = [v[j] for j in q]
            nn += [np.cross(w[1] - w[0], w[2] - w[0])] * len(q)
            vv += w
        m.add("plaster", vv, ff, nn, [(q[0] * .3, q[2] * .3) for q in vv], c)
        mid = (a0 + a1) / 2
        with m.at((math.cos(mid) * 5.25, 3.35, math.sin(mid) * 5.25), turn(90 - math.degrees(mid))):
            m.box("plaster", (0, 0, 0), (1.66, 0.55, 0.08), (NAVY, VIOLET)[i % 2], bevel=0.02)
            m.box("glow", (0, 0.05, 0.05), (0.2, 0.2, 0.06), tint(BULBS[i % 5], 0.75), bevel=0.002)
            m.box("plaster", (0, -0.32, 0.01), (0.7, 0.2, 0.09), GOLD, rot((0, 0, 1), 0), 0.04)
    m.lathe("clean", (0, 5.4, 0), [(0, 0), (0.2, 0.05), (0.32, 0.32), (0.15, 0.6), (0.04, 0.7), (0.03, 1.3), (0, 1.35)], 12, GOLD)
    prism(m, "plaster", [(0.02, 6.3), (0.8, 6.5), (0.02, 6.75)], -0.02, 0.02, PINK)


@model
def big_top(m):
    """Chapiteau, 17 m de diamètre : quatre entrées, piste centrale en creux de bottes, gradins qui servent de couvert."""
    R, H, TOP, n = 8.4, 3.2, 8.6, 24

    def hill(k, a):
        """Rayon k de 0 (mât) à 1 (bord) : toile tendue, légèrement creusée."""
        r = 0.35 + (R + 0.3) * k
        sag = 0.35 * math.sin(math.pi * k)
        return v3(math.cos(a) * r, TOP - (TOP - H) * k ** 0.86 - sag, math.sin(a) * r)
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        c = (RED, tint("fff4e0"))[i % 2]

        def panel(u, v, a0=a0, a1=a1):
            p = hill(u, a0 + (a1 - a0) * v)
            return p - v3(0, 0.07, 0), p
        m.sheet("plaster", 7, 1, panel, c)
        mid = (a0 + a1) / 2
        door = i % 6 in (2, 3) if False else (i % 6 == 0 or i % 6 == 5)
        with m.at((math.cos(mid) * R, 0, math.sin(mid) * R), turn(90 - math.degrees(mid))):
            b, o = m.xf[-1]
            w = 2 * R * math.tan(math.pi / n)
            if not door:
                m.box("plaster", (0, H / 2 - 0.3, 0), (w * 1.01, H + 0.6, 0.09), c, bevel=0.012)
                m.solid(b @ v3(0, H / 2 - 0.3, 0) + o, (w, H + 0.6, 0.16), b)
            m.box("plaster", (0, H - 0.18, 0.1), (w * 1.03, 0.5, 0.06), (SUN, BLUE)[i % 2], bevel=0.02)
            m.box("plaster", (0, H - 0.48, 0.1), (w * 0.5, 0.3, 0.05), (SUN, BLUE)[i % 2], bevel=0.02)
            m.box("glow", (0, H + 0.12, 0.12), (0.14, 0.14, 0.1), tint(BULBS[i % 5], 0.8), bevel=0.002)
        if i % 6 in (1, 5):
            m.tube("metal", [(math.cos(a0) * R, -0.3, math.sin(a0) * R), (math.cos(a0) * R, H + 0.1, math.sin(a0) * R)], 0.12, 8, GOLD)
            m.solid((math.cos(a0) * R, H / 2, math.sin(a0) * R), (0.24, H, 0.24))
    for i in range(12):  # toit solide par secteurs
        a = math.tau * (i + 0.5) / 12
        p, q = hill(0.0, a), hill(1.0, a)
        f = frame(q - p)
        m.solid((p + q) / 2 - v3(0, 0.45, 0), (np.linalg.norm(q - p), 0.2, 3.0), f)
    for i in range(4):  # mâts, haubans
        a = math.pi / 4 + i * math.pi / 2
        x, z = math.cos(a) * 3.4, math.sin(a) * 3.4
        m.tube("metal", [(x, 0, z), (x, 5.7, z)], 0.14, 8, (RED, TEAL)[i % 2])
        m.solid((x, 2.8, z), (0.26, 5.6, 0.26))
        bulbs(m, [(x * 1.05, 0.8 + k * 0.6, z * 1.05) for k in range(8)], 0.05)
    m.tube("metal", [(0, 5.8, 0), (0, TOP + 1.9, 0)], 0.1, 8, GOLD)
    prism(m, "plaster", [(0.06, TOP + 1.0), (1.5, TOP + 1.4), (0.06, TOP + 1.8)], -0.02, 0.02, SUN)
    m.lathe("sand", (0, -0.5, 0), [(0, 0), (4.0, 0), (4.0, 0.56), (0, 0.56)], 24, tint("f0c890"))
    for i in range(24):  # bordure de piste, ouverte aux quatre entrées
        if i % 6 in (0, 5):
            continue
        a = math.tau * (i + 0.5) / 24
        with m.at((math.cos(a) * 4.1, 0, math.sin(a) * 4.1), turn(90 - math.degrees(a))):
            b, o = m.xf[-1]
            m.box("plaster", (0, 0.3, 0), (1.08, 0.7, 0.36), (RED, SUN)[i % 2], bevel=0.05)
            m.solid(b @ v3(0, 0.3, 0) + o, (1.08, 0.7, 0.36), b)
    for i in range(4):  # gradins
        a = math.pi / 4 + i * math.pi / 2
        with m.at((math.cos(a) * 6.3, 0, math.sin(a) * 6.3), turn(90 - math.degrees(a))):
            b, o = m.xf[-1]
            for k in range(3):
                m.box("board", (0, 0.2 + k * 0.42, 0.6 * k - 0.4), (4.6, 0.1, 0.55), (TEAL, CREAM, TEAL)[k], bevel=0.02)
                m.box("board", (0, -0.1 + k * 0.42 / 2, 0.6 * k - 0.2), (4.4, 0.42 + k * 0.42, 0.08), tint("b08050"), bevel=0.01)
                m.solid(b @ v3(0, 0.05 + k * 0.21, 0.6 * k - 0.4) + o, (4.6, 0.4 + k * 0.42, 0.6), b)
    with m.at((0, 0.06, 0)):  # tabouret d'éléphant et ballon
        m.lathe("clean", (0, 0, 0), [(0, 0), (0.95, 0), (0.75, 0.75), (0.85, 0.85), (0.85, 0.95), (0, 0.95)], 14, BLUE)
        m.solid((0, 0.5, 0), (1.5, 0.95, 1.5))
        m.lathe("clean", (0, 0.95, 0), [(0, 0), (0.3, 0.08), (0.5, 0.3), (0.55, 0.55), (0.5, 0.8), (0.3, 1.02), (0, 1.1)], 14, SUN, smooth=True)
    m.points = {"light_ring": (0, 4.6, 0), "light_a": (6.5, 2.6, 0), "light_b": (-6.5, 2.6, 0)}


def booth(m, main_c, alt, word, prizes):
    """Stand forain 4,4 x 3, comptoir devant, ouvert derrière."""
    W, D = 2.2, 1.5
    both(m, "board", (0, -0.15, 0), (2 * W, 0.6, 2 * D), tint("b88a5c"), bevel=0.03)
    F = 0.15
    for x in (-1, 1):
        both(m, "board", (x * (W - 0.06), F + 1.25, 0), (0.12, 2.5, 2 * D), main_c, bevel=0.02)
        for z in (-1, 1):
            m.box("board", (x * (W - 0.03), F + 1.35, z * (D - 0.06)), (0.2, 2.7, 0.2), alt, bevel=0.02, grain=1)
    both(m, "board", (0, F + 0.5, D - 0.12), (2 * W - 0.2, 1.0, 0.24), alt, bevel=0.02)
    for i in range(9):
        m.box("board", (-W + 0.36 + i * 0.46, F + 0.48, D + 0.02), (0.22, 0.92, 0.05), main_c, bevel=0.012, grain=1)
    m.box("board", (0, F + 1.04, D - 0.1), (2 * W, 0.09, 0.6), tint("e8c898"), bevel=0.025)
    both(m, "board", (0.95, F + 1.25, -D + 0.06), (2.4, 2.5, 0.1), main_c, bevel=0.02)
    n = 10
    for i in range(n):
        x = -W - 0.2 + (i + 0.5) * (2 * W + 0.4) / n
        c = (main_c, CREAM)[i % 2]
        m.box("plaster", (x, F + 2.95, 0.15), ((2 * W + 0.4) / n, 0.07, 2 * D + 0.9), c, rot((1, 0, 0), 9), 0.01)
        m.box("plaster", (x, F + 2.48, D + 0.6), ((2 * W + 0.4) / n, 0.42, 0.05), c, bevel=0.015)
    m.solid((0, F + 2.95, 0.15), (2 * W + 0.4, 0.12, 2 * D + 0.9), rot((1, 0, 0), 9))
    m.box("board", (0, F + 3.45, D + 0.35), (3.6, 0.85, 0.12), alt, bevel=0.04)
    text(m, word, (0, F + 3.45, D + 0.43), 0.42, CREAM)
    bulbs(m, along((-1.75, F + 3.93, D + 0.38), (1.75, F + 3.93, D + 0.38), 14) + along((-1.75, F + 2.98, D + 0.42), (1.75, F + 2.98, D + 0.42), 14), 0.055)
    with m.details():
        prizes(m, F, D)
    m.points = {"light_in": (0, F + 2.3, 0.6)}


def bear(m, c, s, col):
    with m.at(c):
        for y, r in ((0.2, 0.2), (0.5, 0.15)):
            m.lathe("clean", (0, (y - r) * s, 0), [(0, 0), (r * 0.7 * s, r * 0.3 * s), (r * s, r * s), (r * 0.7 * s, r * 1.7 * s), (0, r * 2 * s)], 8, col, smooth=True)
        for x in (-1, 1):
            m.lathe("clean", (x * 0.11 * s, 0.58 * s, 0), [(0, 0), (0.06 * s, 0.05 * s), (0, 0.1 * s)], 6, col, smooth=True)
            m.lathe("clean", (x * 0.17 * s, 0.2 * s, 0.08 * s), [(0, 0), (0.07 * s, 0.07 * s), (0, 0.15 * s)], 6, col, smooth=True)


@model
def booth_shoot(m):
    def prizes(m, f, d):
        for k in range(3):
            m.box("board", (0.95, f + 1.1 + k * 0.5, -d + 0.3), (2.3, 0.06, 0.35), CREAM, bevel=0.01)
            for i in range(5):
                bear(m, (0.05 + i * 0.45, f + 1.13 + k * 0.5, -d + 0.32), 0.62, (PINK, TEAL, SUN, VIOLET, tint("b07848"))[(i + k) % 5])
        for i in range(4):
            m.lathe("clean", (-1.2 + i * 0.8, f + 1.09, d - 0.1), [(0, 0), (0.07, 0.03), (0.07, 0.1), (0, 0.14)], 8, CREAM, smooth=True)
    booth(m, RED, NAVY, "SHOOT", prizes)


@model
def booth_candy(m):
    def prizes(m, f, d):
        for i in range(6):
            x = -1.6 + i * 0.62
            m.tube("clean", [(x, f + 1.09, d - 0.1), (x, f + 1.5, d - 0.1)], 0.015, 5, CREAM)
            m.lathe("clean", (x, f + 1.42, d - 0.1), [(0, 0), (0.13, 0.08), (0.18, 0.22), (0.13, 0.38), (0, 0.46)], 9, (PINK, tint("a0d8f0"), tint("f8e08a"))[i % 3], smooth=True)
        m.lathe("metal", (1.0, f + 0.0, -0.6), [(0, 0), (0.55, 0), (0.55, 0.9), (0.7, 1.1), (0.62, 1.12), (0.45, 0.95), (0, 0.95)], 14, tint("d0d4dc"))
    booth(m, PINK, TEAL, "CANDY", prizes)


@model
def booth_tickets(m):
    def prizes(m, f, d):
        for i in range(5):
            m.box("plaster", (0.95, f + 0.7 + i * 0.36, -d + 0.13), (1.9, 0.26, 0.03), (SUN, PINK, TEAL, CREAM, SUN)[i], bevel=0.01)
        m.box("metal", (-0.9, f + 1.25, d - 0.1), (0.5, 0.36, 0.36), tint("c8a040"), bevel=0.04)
    booth(m, VIOLET, SUN, "TICKETS", prizes)


@model
def fair_gate(m):
    """Arche d'entrée illuminée, ouverture de 7 m."""
    for s in (-1, 1):
        both(m, "board", (s * 4.4, 2.3, 0), (1.5, 5.4, 1.5), RED, bevel=0.06)
        for y in (0.5, 2.4, 4.4):
            m.box("board", (s * 4.4, y, 0), (1.62, 0.2, 1.62), SUN, bevel=0.04)
        m.lathe("clean", (s * 4.4, 5.0, 0), [(0, 0), (1.05, 0), (1.05, 0.15), (0.55, 0.8), (0.3, 1.5), (0.06, 2.0), (0.04, 2.7), (0, 2.75)], 10, VIOLET)
        prism(m, "plaster", [(s * 4.4 + 0.03, 7.1), (s * 4.4 + 1.0, 7.35), (s * 4.4 + 0.03, 7.6)], -0.02, 0.02, PINK)
        for z in (-0.78, 0.78):
            bulbs(m, along((s * 4.4 - 0.6, 0.8, z), (s * 4.4 - 0.6, 4.9, z), 12) + along((s * 4.4 + 0.6, 0.8, z), (s * 4.4 + 0.6, 4.9, z), 12), 0.06)
    P = 14
    for i in range(P):
        a0, a1 = math.pi * i / P, math.pi * (i + 1) / P
        p0, p1 = (v3(-math.cos(a) * 3.75, 3.7 + math.sin(a) * 2.6, 0) for a in (a0, a1))
        m.beam("board", p0, p1, 0.7, 0.9, (NAVY, tint("33457a"))[i % 2], up=(p0 + p1) / 2 - v3(0, 3.0, 0), bevel=0.02)
        mid = (p0 + p1) / 2
        d = (mid - v3(0, 3.0, 0)) / np.linalg.norm(mid - v3(0, 3.0, 0)) * 0.36
        for z in (-0.4, 0.4):
            m.box("glow", mid + d + v3(0, 0, z), (0.13, 0.13, 0.08), tint(BULBS[i % 5], 0.8), bevel=0.002)
            m.box("glow", mid - d + v3(0, 0, z), (0.13, 0.13, 0.08), tint(BULBS[(i + 2) % 5], 0.8), bevel=0.002)
    m.solid((0, 5.9, 0), (4.6, 1.2, 0.7))
    for z, t in ((0.5, 0), (-0.5, 180)):
        with m.at((0, 5.05, z), turn(t)):
            m.box("board", (0, 0, 0), (5.6, 1.15, 0.14), SUN, bevel=0.06)
            text(m, "LUNA PARK", (0, 0, 0.1), 0.48, RED)
    m.points = {"light_a": (0, 4.0, 1.6), "light_b": (0, 4.0, -1.6)}


@model
def teacup(m):
    """Tasse géante sur sa soucoupe : couvert rond où l'on peut se cacher."""
    c = PINK
    m.lathe("clean", (0, -0.25, 0), [(0, 0), (1.2, 0), (1.7, 0.33), (1.7, 0.4), (1.2, 0.3), (0, 0.3)], 20, CREAM)
    n = 20
    skip = 3
    for i in range(n - skip):  # paroi ouverte devant
        a0, a1 = math.pi / 2 + math.tau * (i + skip / 2) / n, math.pi / 2 + math.tau * (i + 1 + skip / 2) / n

        def wall_(u, v, a0=a0, a1=a1):
            a = a0 + (a1 - a0) * u
            y = 0.05 + v * 1.15
            r = 0.95 + 0.36 * v ** 0.6
            d = v3(math.cos(a), 0, math.sin(a))
            return d * (r - 0.09) + v3(0, y, 0), d * r + v3(0, y, 0)
        m.sheet("clean", 1, 5, wall_, c if i % 4 < 2 else CREAM)
    for i in range(6):
        a = math.pi / 2 + math.tau * (i + 0.5 + 1.1) / 8.2
        m.solid((math.cos(a) * 1.2, 0.6, math.sin(a) * 1.2), (0.16, 1.2, 0.95), turn(-math.degrees(a)))
    m.lathe("board", (0, 0.05, 0), [(0, 0), (0.92, 0), (0.92, 0.06), (0, 0.06)], 16, tint("c89a6a"))
    m.lathe("metal", (0, 0.1, 0), [(0, 0), (0.09, 0), (0.09, 0.62), (0.4, 0.66), (0.4, 0.74), (0, 0.76)], 12, GOLD)
    m.tube("clean", [(-1.24, 0.9, 0), (-1.75, 0.95, 0), (-1.85, 0.6, 0), (-1.15, 0.35, 0)], 0.1, 7, CREAM)
    m.solid((0, -0.05, 0), (2.4, 0.3, 2.4))


def track(m, pts, bank, color, solid=True):
    """Voie de montagnes russes le long de pts."""
    L, R = [], []
    for i, p in enumerate(pts):
        d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        d = d / np.linalg.norm(d)
        s = np.cross(d, v3(0, 1, 0))
        s = s / np.linalg.norm(s)
        n = np.cross(s, d)
        s = s * math.cos(bank[i]) + n * math.sin(bank[i])
        L.append(p + s * 0.5)
        R.append(p - s * 0.5)
        if i % 2 == 0:
            m.beam("metal", p + s * 0.56, p - s * 0.56, 0.1, 0.08, CREAM, bevel=0.008)
    for q in (L, R):
        m.tube("metal", q, 0.07, 6, color)
    m.tube("metal", [p - v3(0, 0.32, 0) for p in pts], 0.12, 7, tint(color, 0.8))


@model
def coaster(m):
    """Montagnes russes, 34 m le long de X : grande bosse, creux et petite bosse. Tout passe au-dessus des têtes, sauf les poteaux."""
    pts = []
    n = 60
    for i in range(n + 1):
        t = i / n
        x = -17 + 34 * t
        y = 3.4 + 6.6 * math.exp(-((t - 0.24) / 0.12) ** 2) + 3.4 * math.exp(-((t - 0.62) / 0.09) ** 2) + 1.5 * math.exp(-((t - 0.9) / 0.07) ** 2)
        pts.append(v3(x, y, 1.6 * math.sin(t * math.pi * 2)))
    bank = [0.35 * math.sin(i / n * math.pi * 2) for i in range(n + 1)]
    track(m, pts, bank, RED)
    for i in range(3, n, 6):
        p = pts[i]
        h = p[1] - 0.4
        for s in (-1, 1):
            m.beam("board", (p[0], -0.8, p[2] + s * (0.7 + h * 0.1)), (p[0], h, p[2] + s * 0.4), 0.2, 0.2, CREAM, up=(1, 0, 0.01), bevel=0.02)
            m.solid((p[0], 1.0, p[2] + s * (0.7 + h * 0.09)), (0.3, 3.0, 0.3))
        for k in range(1, int(h / 2.2) + 1):
            y = k * 2.2
            if y < 2.1:
                continue
            q = 0.7 + h * 0.1 * (1 - y / max(h, 1)) + 0.0
            m.beam("board", (p[0], y, p[2] - q), (p[0], y, p[2] + q), 0.1, 0.14, CREAM, bevel=0.012)
        m.box("stone", (p[0], -0.1, p[2]), (0.9, 0.5, 2 * (0.9 + h * 0.1)), bevel=0.05)
    for i in range(3, n - 6, 6):
        a, b = pts[i], pts[i + 6]
        for s in (-1, 1):
            m.beam("board", (a[0], a[1] - 0.7, a[2] + s * 0.5), (b[0], min(b[1], a[1]) * 0.55 + 1.2, b[2] + s * 0.9), 0.08, 0.12, CREAM, bevel=0.012)
    bulb = [p + v3(0, -0.36, 0.62) for p in pts[::2]] + [p + v3(0, -0.36, -0.62) for p in pts[::2]]
    for i, p in enumerate(bulb):
        m.box("glow", p, (0.13, 0.13, 0.13), tint(BULBS[i % 5], 0.7), bevel=0.001)
    for k, i in enumerate((15, 18, 21)):  # wagons au sommet de la bosse
        p, d = pts[i], pts[i + 1] - pts[i - 1]
        with m.at(p + v3(0, 0.12, 0), frame(d)):
            m.box("clean", (0, 0.32, 0), (1.5, 0.5, 1.0), (SUN, TEAL, PINK)[k], bevel=0.12)
            m.box("clean", (-0.5, 0.75, 0), (0.24, 0.6, 0.9), NAVY, bevel=0.06)


@model
def strongman(m):
    """Épreuve de force : le mât et sa cloche, 6 m."""
    both(m, "board", (0, 0.05, 0), (2.4, 0.5, 2.4), tint("b88a5c"), bevel=0.05)
    m.box("board", (0, 3.2, -0.7), (0.9, 5.9, 0.3), NAVY, bevel=0.03, grain=1)
    m.solid((0, 3.2, -0.7), (0.9, 5.9, 0.3))
    for i in range(9):
        m.box("plaster", (0, 0.9 + i * 0.55, -0.53), (0.7, 0.3, 0.04), (TEAL, SUN, PINK)[i // 3], bevel=0.01)
    m.lathe("metal", (0, 6.1, -0.6), [(0, 0), (0.55, 0), (0.42, 0.42), (0.14, 0.62), (0, 0.66)], 14, GOLD)
    m.lathe("metal", (0, 0.3, 0.5), [(0, 0), (0.34, 0), (0.34, 0.2), (0.28, 0.26), (0, 0.26)], 12, RED)
    bulbs(m, along((-0.5, 0.6, -0.52), (-0.5, 5.9, -0.52), 14) + along((0.5, 0.6, -0.52), (0.5, 5.9, -0.52), 14), 0.05)


@model
def bumper_car(m):
    """Auto tamponneuse, le long de X."""
    rings = []
    for y, k in ((0.12, 0.92), (0.2, 1.0), (0.38, 1.0), (0.46, 0.92)):
        rings.append([(math.copysign(abs(math.cos(math.tau * j / 20)) ** 0.7, math.cos(math.tau * j / 20)) * 1.15 * k, y, math.copysign(abs(math.sin(math.tau * j / 20)) ** 0.7, math.sin(math.tau * j / 20)) * 0.75 * k) for j in range(20)])
    m.skin("clean", rings, tint("2a2c34"))
    m.box("clean", (0.45, 0.62, 0), (1.0, 0.4, 1.1), TEAL, bevel=0.14)
    m.box("clean", (-0.5, 0.6, 0), (0.8, 0.36, 1.1), TEAL, bevel=0.1)
    m.box("clean", (-0.62, 0.98, 0), (0.2, 0.7, 0.9), RED, bevel=0.08)
    m.box("clean", (-0.25, 0.8, 0), (0.6, 0.14, 0.85), RED, bevel=0.05)
    m.tube("metal", [(0.0, 0.8, 0), (-0.18, 1.12, 0)], 0.025, 5, IRON)
    m.tube("metal", [v3(-0.2, 1.14, 0) + rot((0, 0, 1), 30) @ v3(0, math.cos(math.tau * i / 12) * 0.16, math.sin(math.tau * i / 12) * 0.16) for i in range(12)], 0.02, 5, IRON, closed=True, up=(1, 0, 0))
    m.tube("metal", [(-0.95, 0.4, 0), (-0.95, 2.6, 0)], 0.025, 5, tint("c8ccd4"))
    prism(m, "plaster", [(-0.95, 2.2), (-0.5, 2.35), (-0.95, 2.55)], -0.015, 0.015, SUN)
    for z in (-0.35, 0.35):
        m.lathe("glow", (0.93, 0.62, z), [(0, 0), (0.09, 0), (0.07, 0.05), (0, 0.06)], 9, tint((1, 0.85, 0.5)), rot((0, 0, 1), -90))
    m.solid((0, 0.5, 0), (2.2, 0.95, 1.4))


if __name__ == "__main__":
    main()
