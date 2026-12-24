"""Île paradisiaque : paillotes, tour de sauveteur, galion échoué, tikis, parasols, pirogue."""
import math

import numpy as np

from forge import fbm, frame, rng, rot, tint, v3
from pieces import (BLUE, CREAM, DARK, GOLD, GREEN, IRON, RED, WARM, barrel, both, crate, lantern, main, model, pitched, prism, rail,
                    ring, stairs, text, thatch, turn, wall, window)

BAMBOO, DRIFT, HULL = tint("d8b878"), tint("c8a478"), tint("9a6a44")
TEAL, CORAL = tint("2fa8a0"), tint("f0745a")


def pole(m, a, b, r=0.09, color=BAMBOO):
    """Bambou ou tronc avec ses nœuds."""
    a, b = v3(*a), v3(*b)
    m.tube("board", [a, b], r, 8, color)
    n = max(1, int(np.linalg.norm(b - a) / 0.55))
    with m.details():
        for i in range(1, n):
            p = a + (b - a) * i / n
            d = (b - a) / np.linalg.norm(b - a) * 0.02
            m.tube("board", [p - d, p + d], r * 1.12, 8, tint(color, 0.8))


def deck(m, w, d, y, color=DRIFT, under=1.4):
    n = round(w / 0.25)
    for i in range(n):
        m.box("board", (-w / 2 + (i + 0.5) * w / n, y - 0.04, rng.uniform(-.03, .03)), (w / n - 0.015, 0.08, d), tint(color, rng.uniform(0.82, 1.05)), bevel=0.008, grain=2)
    for z in (-d / 2 + 0.3, 0, d / 2 - 0.3):
        m.box("board", (0, y - 0.17, z), (w - 0.1, 0.18, 0.16), tint(color, 0.7), bevel=0.015)
    m.solid((0, y - 0.13, 0), (w, 0.26, d))
    for x in (-w / 2 + 0.25, w / 2 - 0.25):
        for z in (-d / 2 + 0.3, d / 2 - 0.3):
            m.tube("bark", [(x, y - under, z), (x, y - 0.1, z)], 0.14, 8, tint("b89878"))


@model
def tiki_bar(m):
    """Bar de plage rond, ouvert de partout : comptoir solide et toit de paille. Diamètre 7 m."""
    F = 0.35
    m.lathe("board", (0, -0.7, 0), [(0, 0), (3.5, 0), (3.5, F + 0.7), (0, F + 0.7)], 18, tint(DRIFT, 0.9))
    for k in range(2):
        m.solid((0, F / 2 - 0.35, 0), (6.4, F + 0.7, 2.9), turn(k * 90))
        m.solid((0, F / 2 - 0.35, 0), (6.4, F + 0.7, 2.9), turn(45 + k * 90))
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        p = v3(math.cos(a) * 3.05, 0, math.sin(a) * 3.05)
        pole(m, p + v3(0, F, 0), p * 0.96 + v3(0, 2.95, 0), 0.11, tint("a87a50"))
        m.solid(p + v3(0, 1.6, 0), (0.24, 2.6, 0.24), turn(-math.degrees(a)))
    for i in range(8):  # comptoir en C, ouvert sur deux côtés
        if i in (1, 5):
            continue
        a = math.tau * i / 8
        with m.at((math.cos(a) * 1.75, F, math.sin(a) * 1.75), turn(90 - math.degrees(a))):
            b, o = m.xf[-1]
            for j in range(6):
                pole_x = -0.62 + j * 0.25
                m.tube("board", [(pole_x, 0, 0), (pole_x, 1.02, 0)], 0.12, 7, tint(BAMBOO, rng.uniform(0.85, 1.05)))
            m.box("board", (0, 1.08, 0.05), (1.62, 0.09, 0.62), tint("8a5232"), bevel=0.03)
            m.solid(b @ v3(0, 0.55, 0) + o, (1.5, 1.1, 0.4), b)
            with m.details():
                for j in range(3):
                    x = -0.5 + j * 0.45 + rng.uniform(-.08, .08)
                    c = rng.choice([CORAL, TEAL, GOLD, tint("8fd05a")])
                    m.lathe("clean", (x, 1.13, 0.05), [(0, 0), (0.05, 0), (0.07, 0.17), (0, 0.17)], 8, c)
                    m.tube("clean", [(x, 1.25, 0.05), (x + 0.05, 1.42, 0.05)], 0.008, 4, CREAM)
                m.lathe("board", (0.2, 0, 0.85), [(0, 0), (0.16, 0), (0.06, 0.05), (0.06, 0.68), (0.19, 0.72), (0.19, 0.78), (0, 0.78)], 9, tint("a87a50"))
    thatch(m, 4.3, 2.85, 2.6, 6, 16)
    m.solid((0, 3.5, 0), (5.6, 0.9, 5.6))
    m.solid((0, 4.3, 0), (3.0, 1.0, 3.0))
    with m.details():
        for i in range(24):  # lampions
            a = math.tau * i / 24
            m.lathe("glow", (math.cos(a) * 3.55, 2.68 - 0.08 * (i % 2), math.sin(a) * 3.55), [(0, 0), (0.06, 0.05), (0.06, 0.12), (0, 0.17)], 6, tint(("ff7a3a", "ffd040", "3ad0c0", "ff5a8a")[i % 4], 0.55))
    m.points = {"light_in": (0, 2.4, 0)}


@model
def tiki_hut(m):
    """Paillote carrée sur pilotis, 6 x 6, traversable, terrasse à 1,2 m et deux escaliers."""
    F, H = 1.2, 2.6
    deck(m, 7.6, 7.6, F, under=2.4)
    s0 = 2.7
    holes = [(0, 1.8, 0, 2.2)]
    win = [(0, 1.7, 0.95, 2.1)]
    for a, b, h in (((-s0, s0), (s0, s0), holes), ((s0, -s0), (-s0, -s0), holes), ((s0, s0), (s0, -s0), win), ((-s0, -s0), (-s0, s0), win)):
        wall(m, a, b, F, F + H, h, "thatch", tint("e8c890"), 0.14)
        fr = frame(v3(b[0] - a[0], 0, b[1] - a[1]))
        with m.at(((a[0] + b[0]) / 2, F, (a[1] + b[1]) / 2), fr):
            for x in (-2.0, -1.2, 1.2, 2.0):
                pole(m, (x, 0, 0.1), (x, H, 0.1), 0.05)
            c, w, lo, hi = h[0]
            for y in ((hi,) if lo == 0 else (lo, hi)):
                pole(m, (-w / 2 - 0.2, y, 0.08), (w / 2 + 0.2, y, 0.08), 0.08, tint("a87a50"))
            for sx in (-1, 1):
                pole(m, (sx * w / 2, lo, 0.08), (sx * w / 2, hi, 0.08), 0.08, tint("a87a50"))
            if lo:  # volet relevé
                m.box("thatch", (0, hi + 0.1, 0.55), (w, 0.07, 1.1), tint("d0a868"), rot((1, 0, 0), -18), 0.01)
    for x in (-1, 1):
        for z in (-1, 1):
            pole(m, (x * s0, F, z * s0), (x * s0, F + H + 0.1, z * s0), 0.15, tint("a87a50"))
            pole(m, (x * 3.6, F, z * 3.6), (x * 3.6, F + 2.1, z * 3.6), 0.1, tint("a87a50"))
            m.solid((x * 3.6, F + 1.05, z * 3.6), (0.2, 2.1, 0.2))
    with m.at((0, 0, 0), turn(45)):
        thatch(m, 5.6, F + H - 0.35, 3.3, 7, 4)
    m.solid((0, F + H + 0.4, 0), (6.0, 0.8, 6.0))
    m.solid((0, F + H + 1.4, 0), (4.0, 1.2, 4.0))
    m.solid((0, F + H + 2.5, 0), (1.8, 1.0, 1.8))
    for s in (-1, 1):
        stairs(m, (0, -0.35, s * 5.5), (0, F, s * 3.75), 1.9, color=DRIFT)
        for a, b in (((-3.7, 3.7), (-1.1, 3.7)), ((1.1, 3.7), (3.7, 3.7)), ((3.7, 3.7), (3.7, -3.7))):
            rail(m, [(a[0], F, a[1] * s) if a[0] != 3.7 or b[0] != 3.7 else (s * 3.7, F, 3.7), (b[0], F, b[1] * s) if a[0] != 3.7 or b[0] != 3.7 else (s * 3.7, F, -3.7)], 0.85, BAMBOO, 1.3)
    both(m, "board", (-1.9, F + 0.4, 0), (0.9, 0.8, 1.6), tint("a87a50"), bevel=0.03)
    m.points = {"light_in": (0, F + 2.2, 0)}


@model
def lifeguard(m):
    """Tour de sauveteur : cabane sur pilotis à 2,4 m, grande rampe."""
    F, H = 2.4, 2.1
    for x in (-1, 1):
        for z in (-1, 1):
            m.beam("board", (x * 1.9, -0.8, z * 1.9), (x * 1.5, F, z * 1.5), 0.22, 0.22, CREAM, up=(1, 0, 0.01), bevel=0.03)
            m.solid((x * 1.7, F / 2 - 0.4, z * 1.7), (0.3, F + 0.8, 0.3))
        m.beam("board", (x * 1.75, 0.3, -1.75), (x * 1.55, F - 0.2, 1.55), 0.08, 0.14, CREAM)
        m.beam("board", (x * 1.75, 0.3, 1.75), (x * 1.55, F - 0.2, -1.55), 0.08, 0.14, CREAM)
    deck(m, 5.0, 5.0, F, under=0.4)
    for a, b, h in (((-1.5, 1.0), (1.5, 1.0), [(0, 2.0, 0.8, 1.8)]), ((1.5, -1.9), (-1.5, -1.9), [(0, 1.4, 0.8, 1.7)]), ((1.5, 1.0), (1.5, -1.9), [(0, 1.3, 0, 2.0)]), ((-1.5, -1.9), (-1.5, 1.0), [(0, 1.3, 0, 2.0)])):
        wall(m, a, b, F, F + H, h, color=RED if h[0][2] else CREAM, boards=0.2, inner=CREAM, thick=0.1)
    m.box("board", (0, F + 0.75, 1.15), (2.2, 0.06, 0.4), CREAM, bevel=0.012)
    pitched(m, "plaster", 1.9, F + H, 0.8, 3.2, 0.3, 0.5, 0.1, tint("f4f0e6"), trim=RED)
    prism(m, "plaster", [(-1.5, F + H - 0.02), (1.5, F + H - 0.02), (0, F + H + 0.62)], 0.95, 1.05, RED)
    prism(m, "plaster", [(-1.5, F + H - 0.02), (1.5, F + H - 0.02), (0, F + H + 0.62)], -1.95, -1.85, RED)
    stairs(m, (-5.9, -0.3, 0.3), (-2.4, F, 0.3), 1.7, color=CREAM, side=RED)
    rail(m, [(-2.4, F, 1.3), (-2.4, F, 2.4), (2.4, F, 2.4), (2.4, F, -2.4), (-2.4, F, -2.4), (-2.4, F, -0.7)], 0.9, CREAM, 1.2)
    with m.at((2.44, F + 0.5, 1.2), turn(90)):  # bouée
        pts = [v3(math.cos(math.tau * i / 16) * 0.32, math.sin(math.tau * i / 16) * 0.32, 0.12) for i in range(16)]
        m.tube("clean", pts, 0.09, 8, CORAL, closed=True, up=(0, 0, 1))
    m.tube("metal", [(1.9, F + H, -1.9), (1.9, F + H + 2.6, -1.9)], 0.04, 6, CREAM)

    def flag(u, v):
        x = u * 1.2
        z = 0.1 * math.sin(u * 7) * u
        y = F + H + 2.5 - v * 0.7
        return (1.95 + x, y, -1.9 + z - 0.01), (1.95 + x, y, -1.9 + z + 0.01)
    m.sheet("plaster", 8, 3, lambda u, v: flag(u, 1 - v), tint("ffd040"))
    m.points = {"top": (0, F, 0)}


def hull_section(k):
    """Demi-largeur au pont, tirant et relevé du pont le long du galion (k : 0 poupe, 1 proue)."""
    w = 2.9 * (1 - max(k - 0.62, 0) ** 2 * 6.4) * (0.82 + 0.18 * min(k / 0.2, 1))
    return max(w, 0.1), 0.5 + 2.3 * max(k - 0.7, 0) ** 1.6 * 2


@model
def galleon(m):
    """Galion échoué, 22 m le long de X, brisé au milieu : on traverse par la brèche, on monte par le pont incliné."""
    L, DK = 11.0, 2.6

    def half(k0, k1, n, broken_lo, broken_hi):
        """Coque creuse fermée entre deux abscisses."""
        rings_o = []
        for i in range(n + 1):
            k = k0 + (k1 - k0) * i / n
            x = (k - 0.5) * 2 * L
            w, sheer = hull_section(k)
            jag = 0.0
            if (broken_lo and i == 0) or (broken_hi and i == n):
                jag = 1.0
            q = []
            P = 9
            for side in (1, -1):
                seq = range(P + 1) if side == 1 else range(P, -1, -1)
                for j in seq:
                    t = j / P
                    y = -1.3 + (DK + 0.9 + sheer + 1.3) * t
                    ww = w * (0.35 + 0.65 * min(t * 1.5, 1) ** 0.6) * (1 - 0.1 * max(t - 0.7, 0))
                    q.append((x + jag * 0.7 * fbm(j * 1.3, side, k0) + (0.5 if jag and j % 2 else 0) * (1 if broken_hi else -1), y, side * ww))
            rings_o.append(q)
        return rings_o
    for k0, k1, a, b in ((0.0, 0.42, False, True), (0.6, 1.0, True, False)):
        n = 9
        out = half(k0, k1, n, a, b)
        cnt = len(out[0])
        T = cnt // 2
        # bordés : chaque virure est une planche fermée
        for side in range(2):
            for j in range(T - 1):
                rows = []
                for q in out:
                    p, r_ = (v3(*q[j]), v3(*q[j + 1])) if side == 0 else (v3(*q[cnt - 1 - j]), v3(*q[cnt - 2 - j]))
                    rows.append((p, r_))
                sg = 1 if side == 0 else -1

                def plank(u, v, rows=rows, sg=sg):
                    f = u * (len(rows) - 1)
                    i = min(int(f), len(rows) - 2)
                    p = rows[i][0] * (1 - f + i) + rows[i + 1][0] * (f - i)
                    q = rows[i][1] * (1 - f + i) + rows[i + 1][1] * (f - i)
                    o = p + (q - p) * v
                    return o + v3(0, 0, -0.09 * sg), o + v3(0, 0.0, 0.03 * sg * (1 - v))
                col = tint("e8d8b8", 0.9) if j == T - 3 else (tint("b0402c") if j == T - 2 else tint(HULL, rng.uniform(0.75, 1.0)))
                m.sheet("board", len(rows) - 1, 1, plank, col)
        # membrures, pont et collisions
        for i in range(n):
            k = k0 + (k1 - k0) * (i + 0.5) / n
            x = (k - 0.5) * 2 * L
            w, sheer = hull_section(k)
            dx = (k1 - k0) * 2 * L / n
            yk = DK + sheer
            for s in (-1, 1):
                m.box("board", (x, 0.6 + sheer / 2, s * (w * 0.9 - 0.12)), (0.16, 3.6, 0.2), tint(HULL, 0.55), bevel=0.02, grain=1)
                m.solid((x, 1.1 + sheer / 2, s * (w - 0.05)), (dx + 0.02, 4.9 + sheer, 0.2))
            if not (k0 == 0.0 and i == n - 1) and not (k0 > 0 and i == 0):
                m.box("board", (x, yk - 0.06, 0), (dx - 0.02, 0.12, 2 * w - 0.12), tint(DRIFT, rng.uniform(0.8, 1)), bevel=0.01, grain=2)
                m.solid((x, yk - 0.08, 0), (dx + 0.02, 0.2, 2 * w - 0.1))
        x0, x1 = (k0 - 0.5) * 2 * L, (k1 - 0.5) * 2 * L
        m.solid(((x0 + x1) / 2, -0.7, 0), (x1 - x0, 1.2, 4.4))
        m.box("board", ((x0 + x1) / 2, -0.15, 0), (x1 - x0 - 0.4, 0.12, 4.2 if k0 == 0 else 3.4), tint(HULL, 0.6), bevel=0.02)
    # château arrière, avec fenêtres
    w0 = 2.4
    for s in (-1, 1):
        both(m, "board", (-8.8, DK + 1.7, s * 2.45), (4.2, 2.2, 0.16), tint(HULL, 0.9), bevel=0.02)
        m.box("board", (-8.8, DK + 2.85, s * 2.5), (4.4, 0.16, 0.24), GOLD, bevel=0.03)
    both(m, "board", (-10.95, DK + 1.2, 0), (0.18, 4.4, 5.0), tint("b0402c"), bevel=0.02)
    w, sheer = hull_section(0.0)
    for i in range(9):  # tableau arrière : ferme la coque sous le château
        y = -1.25 + i * 0.31
        t = (y + 1.45) / (DK + 2.2 + sheer)
        ww = w * (0.35 + 0.65 * min(t * 1.5, 1) ** 0.6)
        m.box("board", (-10.92, y + 0.15, 0), (0.16, 0.32, 2 * ww), tint(HULL, rng.uniform(0.75, 1.0)), bevel=0.02)
    m.solid((-10.92, 0.1, 0), (0.18, 2.8, 2 * w * 0.9))
    m.box("board", (-11.25, 0.2, 0), (0.6, 3.4, 0.16), tint(HULL, 0.8), bevel=0.03)  # gouvernail
    for z in (-1.5, 0, 1.5):
        with m.at((-11.06, DK + 1.7, z), turn(-90)):
            window(m, 0.8, 1.1, GOLD, bars=(1, 2), depth=0.2, back=False)
    wall(m, (-6.7, -2.4), (-6.7, 2.4), DK + 0.5, DK + 2.8, [(0, 1.5, 0, 2.1)], "board", tint(HULL, 0.9), 0.14)
    both(m, "board", (-8.8, DK + 2.86, 0), (4.4, 0.14, 4.9), DRIFT, bevel=0.02)
    rail(m, [(-6.7, DK + 2.93, -2.4), (-10.9, DK + 2.93, -2.4), (-10.9, DK + 2.93, 2.4), (-6.7, DK + 2.93, 2.4)], 0.8, GOLD, 1.0)
    stairs(m, (-3.4, DK + 0.5, 1.6), (-6.55, DK + 2.93, 1.6), 1.1, color=DRIFT)
    # rampes d'accès dans la brèche
    stairs(m, (0.7, -0.3, 0.9), (-2.75, DK + 0.5, 0.9), 1.5, color=tint(DRIFT, 0.9))
    stairs(m, (0.2, -0.3, -0.9), (3.1, DK + 0.52, -0.9), 1.5, color=tint(DRIFT, 0.9))
    # mâts, vigie, voile en lambeaux
    m.tube("board", [(-4.6, 0, 0), (-4.9, 12.5, 0)], [0.26, 0.14], 10, HULL)
    m.solid((-4.7, 5, 0), (0.42, 10, 0.42))
    m.tube("board", [(-4.75, 9.6, -3.4), (-4.75, 9.6, 3.4)], [0.1, 0.1], 7, tint(HULL, 0.9))
    m.tube("board", [(-4.68, 5.6, -2.9), (-4.68, 5.6, 2.9)], [0.09, 0.09], 7, tint(HULL, 0.9))
    m.lathe("board", (-4.85, 10.6, 0), [(0, 0), (0.6, 0), (0.75, 0.75), (0.68, 0.75), (0.55, 0.1), (0, 0.1)], 12, HULL)
    m.tube("board", [(6.0, 0.2, 0), (6.9, 4.9, 0.3)], [0.24, 0.2], 10, HULL)
    m.solid((6.4, 3.4, 0.1), (0.45, 3.4, 0.45))
    m.tube("board", [(4.0, 0.0, 3.4), (-2.6, 0.35, 7.6)], [0.2, 0.12], 9, tint(HULL, 0.9))
    m.solid((0.7, 0.2, 5.5), (7.6, 0.45, 0.4), frame(v3(-6.6, 0, 4.2)))
    m.tube("board", [(9.6, 4.6, 0), (13.6, 6.4, 0)], [0.18, 0.08], 8, HULL)

    def sail(u, v):
        z = (u - 0.5) * 5.8
        y = 9.5 - v * 3.7 * (1 - 0.35 * max(fbm(u * 5, 1, 3), 0) * (v > 0.9))
        x = -4.75 + 0.9 * math.sin(v * math.pi * 0.9) * (1 - (2 * u - 1) ** 2 * 0.4)
        return (x - 0.015, y, z), (x + 0.015, y, z)
    m.sheet("plaster", 14, 8, sail, tint("efe6d2"))
    m.tube("clean", [(-3.86, 7.7, 0), (-3.78, 7.7, 0)], 0.75, 16, tint("2c2c34"))  # emblème
    with m.details():
        for s in (-1, 1):  # haubans
            for i in range(4):
                m.tube("board", [(-5.9 + i * 0.7, DK + 1.2, s * 2.7), (-4.82, 9.4, s * 0.1)], 0.02, 4, tint("5a4630"))
    for x, s in ((-3.9, 1), (-5.4, -1), (4.6, 1), (4.6, -1)):  # canons
        with m.at((x, DK + 0.62, s * 1.75), turn(-s * 90)):
            m.lathe("metal", (-0.5, 0.42, 0), [(0, 0), (0.17, 0), (0.15, 0.5), (0.12, 1.3), (0.15, 1.34), (0.15, 1.44), (0.08, 1.44), (0.08, 1.2), (0, 1.2)], 12, tint("3a3e46"), rot((0, 0, 1), -86))
            m.box("board", (-0.1, 0.16, 0), (0.9, 0.24, 0.42), HULL, bevel=0.03)
    barrel(m, (-2.4, -0.1, -1.3), 1.0, HULL)
    crate(m, (3.0, -0.1, 1.2), 0.9, turn(15), HULL)
    with m.at((-9.6, DK + 0.52, -1.2), turn(20)):  # coffre au trésor
        both(m, "board", (0, 0.25, 0), (0.95, 0.5, 0.6), tint("7a4a2c"), bevel=0.03)
        m.mound((0, 0.48, 0), 0.42, 0.18, 0.26, 2, 3, 12, "clean", GOLD, under=0.05)
        m.box("board", (0, 0.72, -0.34), (0.97, 0.5, 0.12), tint("7a4a2c"), rot((1, 0, 0), -15), 0.03)
    lantern(m, (-11.2, DK + 3.6, 0), 2.2, GOLD)
    m.points = {"light_in": (-9, DK + 2.3, 0), "light_stern": (-11.6, DK + 3.6, 0)}


@model
def tiki_statue(m):
    """Grand tiki de pierre, 4,5 m, yeux de feu."""
    st = tint((1.05, 0.98, 0.86))
    both(m, "stone", (0, -0.1, 0), (2.6, 1.0, 2.4), tint(st, 0.9), bevel=0.12)
    both(m, "stone", (0, 1.15, 0), (1.7, 1.6, 1.5), st, bevel=0.16)
    both(m, "stone", (0, 3.0, 0), (2.2, 2.3, 1.8), st, bevel=0.2)
    m.box("stone", (0, 3.75, 0.85), (2.0, 0.42, 0.42), tint(st, 0.95), bevel=0.1)  # arcade
    m.box("stone", (0, 3.1, 0.98), (0.5, 1.0, 0.5), st, bevel=0.14)
    m.box("stone", (0, 2.62, 1.0), (0.85, 0.34, 0.5), st, bevel=0.12)
    m.box("stone", (0, 2.15, 0.85), (1.5, 0.52, 0.24), tint(st, 0.4), bevel=0.05)
    for i in range(6):
        m.box("stone", (-0.55 + i * 0.22, 2.27, 0.95), (0.17, 0.26, 0.14), CREAM, bevel=0.03)
    for s in (-1, 1):
        m.lathe("glow", (s * 0.58, 3.35, 0.9), [(0, 0), (0.24, 0), (0.2, 0.08), (0, 0.1)], 12, tint((1.0, 0.42, 0.1), 0.8), rot((1, 0, 0), 90))
        m.box("stone", (s * 1.2, 3.0, 0), (0.34, 1.3, 0.7), tint(st, 0.92), bevel=0.1)
        m.box("stone", (s * 0.98, 1.3, 0.3), (0.4, 1.2, 0.9), tint(st, 0.94), bevel=0.12)
        m.box("stone", (s * 0.55, 0.95, 0.8), (0.8, 0.36, 0.36), tint(st, 0.94), bevel=0.12)
    for i in range(5):  # couronne de plumes
        a = -40 + i * 20
        with m.at((0, 4.1, -0.1), rot((0, 0, 1), -a)):
            m.box("stone", (0, 0.55, 0), (0.42, 1.0, 0.3), tint((CORAL, GOLD, TEAL, GOLD, CORAL)[i], 0.95), bevel=0.1)
    m.points = {"light_eyes": (0, 3.2, 1.8)}


@model
def totem(m):
    """Petit totem de bois peint, 2,6 m."""
    cols = [TEAL, CORAL, GOLD]
    for i, c in enumerate(cols):
        y = i * 0.85 - 0.1
        m.lathe("board", (0, y, 0), [(0, 0), (0.36, 0), (0.42, 0.3), (0.42, 0.6), (0.34, 0.86), (0, 0.86)], 10, tint("a8764a"))
        for s in (-1, 1):
            m.lathe("clean", (s * 0.16, y + 0.55, 0.38), [(0, 0), (0.1, 0), (0.08, 0.05), (0, 0.06)], 9, CREAM, rot((1, 0, 0), 90))
            m.lathe("clean", (s * 0.16, y + 0.55, 0.43), [(0, 0), (0.045, 0), (0, 0.03)], 7, tint("2a2420"), rot((1, 0, 0), 90))
        m.box("plaster", (0, y + 0.24, 0.4), (0.5, 0.16, 0.12), c, bevel=0.03)
        m.box("plaster", (0, y + 0.75, 0.36), (0.66, 0.08, 0.16), c, bevel=0.02)
        if i == 1:
            for s in (-1, 1):
                m.box("board", (s * 0.75, y + 0.45, 0), (0.75, 0.3, 0.1), c, rot((0, 0, 1), s * 16), 0.03)
    m.solid((0, 1.2, 0), (0.75, 2.6, 0.75))


@model
def parasol(m):
    """Parasol et deux transats : petit couvert."""
    m.tube("board", [(0, -0.4, 0), (0.12, 2.7, 0)], 0.045, 7, CREAM)
    n = 12
    top = v3(0.12, 2.75, 0)
    for i in range(n):  # secteurs alternés, chacun un prisme mince
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        p0, p1 = (top + v3(math.cos(a) * 1.75, -0.55, math.sin(a) * 1.75) for a in (a0, a1))
        q0, q1 = (p + v3(0, -0.05, 0) for p in (p0, p1))
        t2 = top - v3(0, 0.05, 0)
        v = [top, p0, p1, t2, q0, q1]
        f = [(0, 2, 1), (3, 4, 5), (1, 2, 5, 4), (0, 1, 4, 3), (2, 0, 3, 5)]
        vv, ff = [], []
        for q in f:
            ff.append(tuple(range(len(vv), len(vv) + len(q))))
            vv += [v[j] for j in q]
        nn = []
        for q in ff:
            c = np.cross(vv[q[1]] - vv[q[0]], vv[q[2]] - vv[q[0]])
            nn += [c] * len(q)
        m.add("plaster", vv, ff, nn, [(p[0] * 0.3, p[2] * 0.3) for p in vv], (CORAL, tint("fbf3e2"))[i % 2])
    m.lathe("clean", top - v3(0, 0.02, 0), [(0, 0), (0.06, 0.02), (0.05, 0.12), (0, 0.16)], 7, GOLD)
    for s, c in ((-1, TEAL), (1, GOLD)):
        with m.at((s * 0.95 + 0.1, 0, 0.1), turn(s * 6)):
            b, o = m.xf[-1]
            m.box("plaster", (0, 0.34, 0.35), (0.7, 0.07, 1.3), c, bevel=0.03)
            m.box("plaster", (0, 0.62, -0.55), (0.7, 0.07, 0.85), c, rot((1, 0, 0), 42), 0.03)
            for x in (-0.36, 0.36):
                m.box("board", (x, 0.3, 0.3), (0.06, 0.08, 1.5), DRIFT, bevel=0.012)
                m.beam("board", (x, 0.3, -0.35), (x, 0.95, -0.85), 0.06, 0.07, DRIFT)
                for z in (-0.35, 0.85):
                    m.box("board", (x, 0.12, z), (0.06, 0.4, 0.06), DRIFT, bevel=0.01, grain=1)
            m.solid(b @ v3(0, 0.35, 0.05) + o, (0.75, 0.7, 1.9), b)


@model
def surfboards(m):
    """Râtelier de planches de surf : couvert debout de 3 m."""
    for x in (-1.5, 1.5):
        both(m, "board", (x, 0.8, 0), (0.12, 2.2, 0.12), DRIFT, grain=1)
    for y in (0.7, 1.6):
        m.beam("board", (-1.6, y, 0), (1.6, y, 0), 0.09, 0.1, DRIFT)
    for i, (c, d) in enumerate(((CORAL, CREAM), (TEAL, GOLD), (GOLD, CORAL), (tint("4a90d8"), CREAM))):
        with m.at((-1.12 + i * 0.75, 0, 0.16), rot((1, 0, 0), -7) @ rot((0, 0, 1), rng.uniform(-3, 3))):
            for z, col, k in ((0.0, c, 1.0), (0.012, d, 0.42)):
                poly = []
                for j in range(20):
                    a = math.tau * j / 20
                    poly.append((math.cos(a) * 0.31 * k * (1 - 0.18 * math.sin(a)), 1.15 + math.sin(a) * 1.2 * (1 if k == 1 else 0.96)))
                prism(m, "clean", poly, -0.035 - z, 0.035 + z, col)
            m.box("clean", (0, 0.35, -0.12), (0.03, 0.25, 0.2), tint("2a2a30"), bevel=0.008)
    m.solid((0, 1.15, 0.1), (3.3, 2.3, 0.4))


@model
def canoe(m):
    """Pirogue à balancier, 6 m le long de X."""
    n = 14
    outer, inner = [], []
    for i in range(n + 1):
        k = i / n * 2 - 1
        w = 0.48 * (1 - abs(k) ** 2.6) + 0.03
        rise = 0.45 * abs(k) ** 3
        outer.append([(k * 3, 0.02 + rise * 0.7, 0), (k * 3, 0.3 + rise, w * 0.85), (k * 3, 0.62 + rise, w), (k * 3, 0.62 + rise, w * 0.8), (k * 3, 0.3 + rise * 1.1, 0.0), (k * 3, 0.62 + rise, -w * 0.8), (k * 3, 0.62 + rise, -w), (k * 3, 0.3 + rise, -w * 0.85)])
    m.skin("board", outer, CORAL)
    for x in (-1.1, 0.0, 1.1):
        m.box("board", (x, 0.56, 0), (0.22, 0.05, 0.8), DRIFT, bevel=0.012)
    for x in (-0.9, 0.9):
        m.tube("board", [(x, 0.68, -0.3), (x, 0.7, 1.2), (x, 0.3, 1.9)], 0.045, 7, BAMBOO)
    m.tube("board", [(-1.8, 0.35, 1.9), (-1.3, 0.2, 1.9), (1.3, 0.2, 1.9), (1.8, 0.35, 1.9)], [0.04, 0.11, 0.11, 0.04], 8, BAMBOO)
    m.beam("board", (-1.4, 0.7, 0.2), (0.9, 0.66, -0.25), 0.05, 0.05, DRIFT)
    m.solid((0, 0.35, 0), (5.2, 0.7, 0.9))
    m.solid((0, 0.4, 1.4), (2.6, 0.5, 1.1))


@model
def sandcastle(m):
    """Château de sable géant, 7 m : quatre tours, remparts et cour traversable."""
    s = tint((1.0, 0.95, 0.86))

    def tower(c, r, h, flag):
        m.lathe("sand", c, [(0, -0.6), (r * 1.18, -0.6), (r * 1.06, 0.3), (r, h), (r * 1.14, h + 0.06), (r * 1.14, h + 0.36), (0, h + 0.36)], 14, s)
        for i in range(7):
            a = math.tau * i / 7
            m.box("sand", (c[0] + math.cos(a) * r * 0.98, c[1] + h + 0.52, c[2] + math.sin(a) * r * 0.98), (0.26, 0.34, 0.3), s, turn(-math.degrees(a)), 0.05)
        m.solid((c[0], c[1] + h / 2, c[2]), (r * 1.75, h + 0.7, r * 1.75))
        if flag:
            m.tube("board", [(c[0], h, c[2]), (c[0], h + 1.7, c[2])], 0.03, 5, CREAM)
            prism(m, "plaster", [(c[0], h + 1.1), (c[0] + 0.7, h + 1.38), (c[0], h + 1.66)], c[2] - 0.015, c[2] + 0.015, flag)
        m.box("sand", (c[0], h * 0.62, c[2] + r * 0.99), (0.22, 0.5, 0.1), tint(s, 0.5), bevel=0.03)
    for x in (-1, 1):
        for z in (-1, 1):
            tower((x * 2.9, 0, z * 2.9), 0.95, 2.9, CORAL if x * z > 0 else TEAL)
    for sgn in (-1, 1):
        for x in (-1, 1):
            both(m, "sand", (x * 1.5, 0.6, sgn * 2.9), (1.4, 2.4, 0.7), s, bevel=0.06)
            both(m, "sand", (sgn * 2.9, 0.6, x * 1.5), (0.7, 2.4, 1.4), s, bevel=0.06)
            m.box("sand", (x * 1.35, 1.95, sgn * 2.9), (0.4, 0.36, 0.5), s, bevel=0.05)
            m.box("sand", (sgn * 2.9, 1.95, x * 1.35), (0.5, 0.36, 0.4), s, bevel=0.05)
    m.lathe("sand", (0, 0, 0), [(0, -0.5), (1.15, -0.5), (0.95, 1.2), (0, 1.2)], 14, s)
    m.solid((0, 0.35, 0), (1.7, 1.7, 1.7))
    with m.at((3.9, 0, 4.3), turn(-25)):  # seau
        m.lathe("clean", (0, -0.15, 0), [(0, 0), (0.5, 0), (0.68, 1.0), (0.74, 1.0), (0.74, 1.08), (0.6, 1.08), (0.45, 0.12), (0, 0.12)], 16, CORAL)
        m.solid(m.xf[-1][1] + v3(0, 0.4, 0), (1.2, 1.1, 1.2))
    with m.at((-4.2, 0.1, 4.0), rot((0, 0, 1), 62)):  # pelle
        m.tube("clean", [(0, 0, 0), (0, 1.5, 0)], 0.05, 7, TEAL)
        m.box("clean", (0, -0.3, 0), (0.5, 0.7, 0.07), TEAL, bevel=0.03)


@model
def shark(m):
    """Aileron et dos de requin, pour l'eau autour de l'île."""
    c = tint("6a7f8f")
    prism(m, "clean", [(-0.45, -0.3), (0.5, -0.3), (-0.25, 0.75), (-0.42, 0.7)], -0.05, 0.05, c)
    rings = []
    for i in range(9):
        k = i / 8 * 2 - 1
        r = 0.42 * (1 - abs(k) ** 1.8) + 0.02
        rings.append([(k * 1.9, -0.42 + math.sin(math.tau * j / 10) * r * 0.8, math.cos(math.tau * j / 10) * r) for j in range(10)])
    m.skin("clean", rings, c)
    prism(m, "clean", [(-2.3, -0.75), (-1.7, -0.4), (-2.35, 0.25)], -0.04, 0.04, c)


if __name__ == "__main__":
    main()
