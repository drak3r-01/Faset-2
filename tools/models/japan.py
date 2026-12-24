"""Jardin japonais : pagode, maison de thé, torii, pont rouge, lanternes, murets, cloche."""
import math

import numpy as np

from forge import fbm, frame, rng, rot, tint, v3
from pieces import (CREAM, DARK, GOLD, IRON, both, lantern, main, model, prism, rail, ring, sheet_roof, stairs, turn, wall)

VERM, INK, PAPER, TILE = tint("d0402c"), tint("4a3830"), tint((1.0, 0.82, 0.55), 0.62), tint("6f8290")
CEDAR, STONE = tint("b07a50"), tint((1.02, 1.02, 0.98))
BARS = (2, 3)


def shoji(m, w, h, light=PAPER):
    """Panneau de papier et son treillis, centré, visible des deux côtés."""
    m.box("glow", (0, 0, 0), (w - 0.04, h - 0.04, 0.04), light, bevel=0.004)
    for s in (-1, 1):
        m.box("board", (s * (w / 2 - 0.03), 0, 0), (0.07, h, 0.1), INK, bevel=0.01, grain=1)
        m.box("board", (0, s * (h / 2 - 0.03), 0), (w, 0.07, 0.1), INK, bevel=0.01)
    m.box("board", (0, -h / 2 + 0.22, 0), (w - 0.06, 0.4, 0.08), CEDAR, bevel=0.01)
    with m.details():
        for i in range(1, 4):
            m.box("board", (-w / 2 + i * w / 4, 0.1, 0), (0.025, h - 0.3, 0.07), INK, bevel=0.003, grain=1)
        for i in range(1, 6):
            m.box("board", (0, -h / 2 + 0.42 + i * (h - 0.42) / 6, 0), (w, 0.025, 0.07), INK, bevel=0.003)


def base(m, w, d, h=0.45, steps=True, step_w=2.6):
    """Socle de pierre et emmarchements devant et derrière."""
    both(m, "stone", (0, h / 2 - 0.5, 0), (w, h + 1.0, d), STONE, bevel=0.05)
    m.box("stone", (0, h - 0.06, 0), (w + 0.16, 0.14, d + 0.16), tint(STONE, 1.05), bevel=0.03)
    if steps:
        for s in (-1, 1):
            both(m, "stone", (0, h / 4 - 0.5, s * (d / 2 + 0.25)), (step_w, h / 2 + 1.0, 0.6), tint(STONE, 0.95), bevel=0.04)


def bracket(m, x, y, z, s=1.0):
    m.box("board", (x, y, z), (0.5 * s, 0.14 * s, 0.5 * s), VERM, bevel=0.02)
    m.box("board", (x, y + 0.14 * s, z), (0.95 * s, 0.12 * s, 0.2 * s), GOLD, bevel=0.02)
    m.box("board", (x, y + 0.14 * s, z), (0.2 * s, 0.12 * s, 0.95 * s), GOLD, bevel=0.02)


@model
def pagoda(m):
    """Pagode à cinq toits, 17 m ; rez-de-chaussée traversable des quatre côtés, étage accessible."""
    base(m, 9.6, 9.6, 0.6)
    for s in (-1, 1):
        both(m, "stone", (s * 5.05, -0.35, 0), (0.6, 1.3, 2.6), tint(STONE, 0.95), bevel=0.04)
    F, H = 0.6, 3.4
    for i in range(26):
        m.box("board", (-3.4 + (i + 0.5) * 6.8 / 26, F + 0.03, 0), (0.25, 0.06, 6.8), tint(CEDAR, rng.uniform(0.75, 0.95)), bevel=0.006, grain=2)
    q = 3.3
    for x in (-q, -1.2, 1.2, q):
        for z in (-q, -1.2, 1.2, q):
            if abs(x) == q or abs(z) == q:
                m.tube("board", [(x, F, z), (x, F + H, z)], 0.19, 10, VERM)
                m.solid((x, F + H / 2, z), (0.34, H, 0.34))
                m.lathe("stone", (x, F - 0.02, z), [(0, 0), (0.3, 0), (0.24, 0.12), (0, 0.12)], 10, STONE)
                bracket(m, x, F + H - 0.18, z, 0.9)
    for k in range(4):
        with m.at((0, 0, 0), turn(90 * k)):
            b, _ = m.xf[-1]
            for x in (-2.25, 2.25):
                with m.at((x, F + 1.35, q)):
                    shoji(m, 1.75, 2.6)
                m.solid(b @ v3(x, F + 1.35, q), (1.75, 2.7, 0.14), b)
                m.box("board", (x, F + 2.78, q), (1.8, 0.16, 0.2), VERM, bevel=0.02)
            m.box("board", (0, F + H - 0.1, q), (2 * q + 0.3, 0.24, 0.26), VERM, bevel=0.03)
    # premier toit et étage
    m.solid((0, F + H + 0.5, 0), (8.6, 0.5, 8.6))
    y = F + H + 0.12
    w = 5.4
    for lvl in range(5):
        r = w * (1 - 0.13 * lvl)
        body = (3.0 - 0.36 * lvl)
        sheet_roof(m, r, r, y, 1.5 if lvl < 4 else 2.4, 0, 0.75, color=TILE, rib_c=tint(TILE, 0.75))
        if lvl:
            m.solid((0, y + 0.45, 0), (2 * r * 0.8, 0.6, 2 * r * 0.8))
        with m.details():
            for sx in (-1, 1):
                for sz in (-1, 1):  # clochettes
                    m.lathe("metal", (sx * r * 0.99, y + 0.36, sz * r * 0.99), [(0, 0), (0.1, 0), (0.07, 0.16), (0, 0.2)], 7, GOLD)
        if lvl < 4:
            h = 2.0
            y += 1.05
            m.box("board", (0, y + 0.1, 0), (2 * body + 0.7, 0.16, 2 * body + 0.7), VERM, bevel=0.03)
            m.box("plaster", (0, y + h / 2, 0), (2 * body - 0.2, h, 2 * body - 0.2), CREAM, bevel=0.02)
            m.solid((0, y + h / 2, 0), (2 * body, h, 2 * body))
            for k in range(4):
                with m.at((0, 0, 0), turn(90 * k)):
                    for x in (-body + 0.1, 0 - body * 0.34, body * 0.34, body - 0.1):
                        m.box("board", (x, y + h / 2, body - 0.08), (0.2, h, 0.2), VERM, bevel=0.02, grain=1)
                    m.box("glow", (0, y + h * 0.5, body - 0.08), (body * 0.55, h * 0.55, 0.06), PAPER, bevel=0.004)
                    with m.details():
                        for i in range(4):
                            m.box("board", (-body * 0.275 + (i + 0.5) * body * 0.55 / 4, y + h * 0.5, body - 0.04), (0.04, h * 0.55, 0.04), INK, bevel=0.004, grain=1)
                        rail(m, [(-body - 0.3, y + 0.16, body + 0.28), (body + 0.3, y + 0.16, body + 0.28)], 0.55, VERM, 0.8, solid=False)
                    m.box("board", (0, y + h - 0.06, body - 0.02), (2 * body + 0.2, 0.18, 0.24), VERM, bevel=0.02)
            y += h - 0.02
    y += 2.3
    m.lathe("metal", (0, y, 0), [(0, 0), (0.34, 0), (0.2, 0.25), (0.06, 0.4), (0.05, 2.2), (0, 2.9)], 12, GOLD)
    for i in range(6):
        m.tube("metal", ring(0.34 - i * 0.03, 14, y + 0.65 + i * 0.24), 0.045, 6, GOLD, closed=True)
    m.lathe("metal", (0, F, 0), [(0, 0), (0.75, 0), (0.6, 0.4), (0.8, 0.9), (0.66, 0.95), (0.5, 0.55), (0, 0.5)], 14, tint("8a7038"))  # brûle-encens
    m.solid((0, F + 0.5, 0), (1.2, 1.0, 1.2))
    m.points = {"light_in": (0, 3.0, 0), "smoke": (0, F + 1.0, 0)}


@model
def teahouse(m):
    """Maison de thé ouverte, 9 x 6,5, véranda tout autour : couloir de combat couvert."""
    base(m, 10.4, 7.8, 0.5)
    F, H = 0.5, 2.7
    for i in range(38):
        m.box("board", (-5.1 + (i + 0.5) * 10.2 / 38, F + 0.03, 0), (0.262, 0.06, 7.6), tint(CEDAR, rng.uniform(0.8, 1.0)), bevel=0.006, grain=2)
    for x in (-4.8, -1.6, 1.6, 4.8):
        for z in (-3.5, 3.5):
            both(m, "board", (x, F + H / 2, z), (0.2, H, 0.2), INK, bevel=0.02, grain=1)
    for z in (-3.5, 3.5):
        m.beam("board", (-5.1, F + H, z), (5.1, F + H, z), 0.22, 0.26, INK)
    for x in (-4.8, 4.8):
        m.beam("board", (x, F + H, -3.7), (x, F + H, 3.7), 0.22, 0.26, INK)
    for x, z, a in ((-2.7, 2.3, 0), (2.7, 2.3, 0), (-2.7, -2.3, 0), (2.7, -2.3, 0), (-3.7, 0.0, 90), (3.7, 0.0, 90)):
        with m.at((x, F + 1.3, z), turn(a)):
            b, o = m.xf[-1]
            shoji(m, 1.95, 2.55)
            m.solid(o, (1.95, 2.6, 0.12), b)
    for x in (-3.7, 3.7):
        for z in (-2.3, 2.3):
            both(m, "board", (x, F + H / 2, z), (0.18, H, 0.18), INK, bevel=0.02, grain=1)
    for i in range(6):  # tatamis
        m.box("thatch", (-2.7 + (i % 3) * 2.7, F + 0.09, -1.0 + (i // 3) * 2.0), (2.6, 0.05, 1.9), tint("c8d098"), bevel=0.012)
        with m.details():
            for s in (-1, 1):
                m.box("plaster", (-2.7 + (i % 3) * 2.7, F + 0.118, -1.0 + (i // 3) * 2.0 + s * 0.92), (2.6, 0.012, 0.08), tint("2f5040"), bevel=0.002)
    both(m, "board", (0, F + 0.4, 0), (1.9, 0.14, 1.1), tint("8a4a30"), bevel=0.03)
    for x in (-0.7, 0.7):
        m.box("board", (x, F + 0.2, 0), (0.12, 0.3, 0.9), tint("8a4a30"), bevel=0.02)
    m.solid((0, F + 0.25, 0), (1.9, 0.4, 1.1))
    with m.details():
        m.lathe("metal", (0, F + 0.47, 0), [(0, 0), (0.15, 0), (0.19, 0.12), (0.1, 0.22), (0.02, 0.25), (0, 0.28)], 12, tint("3a3e46"))
        for a in range(4):
            m.lathe("clean", (math.cos(a * 1.57 + .7) * 0.55, F + 0.47, math.sin(a * 1.57 + .7) * 0.3), [(0, 0), (0.05, 0), (0.07, 0.09), (0.055, 0.09), (0.04, 0.02), (0, 0.02)], 9, tint("7fb0a8"))
            m.box("plaster", (math.cos(a * 1.57 + .7) * 1.5, F + 0.14, math.sin(a * 1.57 + .7) * 1.1), (0.6, 0.12, 0.6), VERM, bevel=0.05)
    sheet_roof(m, 6.3, 4.9, F + H + 0.1, 2.5, 0, 0.6, color=TILE, ridge=2.6, rib_c=tint(TILE, 0.75))
    m.solid((0, F + H + 0.75, 0), (10.4, 0.8, 7.8))
    m.solid((0, F + H + 1.6, 0), (7.4, 1.0, 4.0))
    for x in (-3.2, 3.2):
        with m.details():
            m.lathe("glow", (x, F + H - 0.75, 3.6), [(0, 0), (0.14, 0.02), (0.2, 0.2), (0.14, 0.4), (0, 0.42)], 10, tint((1, 0.5, 0.3), 0.75))
            m.tube("metal", [(x, F + H - 0.33, 3.6), (x, F + H - 0.1, 3.6)], 0.01, 4, INK)
    m.points = {"light_in": (0, 2.6, 0), "light_front": (0, 2.7, 4.2)}


@model
def torii(m):
    """Grand torii vermillon, 6 m d'ouverture."""
    for s in (-1, 1):
        m.tube("board", [(s * 3.2, -0.6, 0), (s * 2.9, 5.2, 0)], [0.34, 0.28], 14, VERM)
        m.lathe("stone", (s * 3.19, -0.5, 0), [(0, 0), (0.62, 0), (0.55, 0.75), (0.42, 0.85), (0, 0.85)], 14, tint("4a4c52"))
        m.solid((s * 3.05, 2.4, 0), (0.6, 6.0, 0.6))
        m.box("board", (s * 2.9, 5.15, 0), (0.75, 0.16, 0.75), INK, bevel=0.03)
    m.box("board", (0, 4.15, 0), (7.4, 0.42, 0.34), VERM, bevel=0.04)
    m.solid((0, 4.15, 0), (7.4, 0.42, 0.34))

    def top(u, v, lo, hi, l, d):
        x, z = (u - 0.5) * 2 * l, (v - 0.5) * 2 * d
        y = 5.25 + 0.55 * abs(x / 4.6) ** 2.4
        return (x, y + lo, z), (x, y + hi, z * 1.12)
    m.sheet("board", 16, 2, lambda u, v: top(u, v, 0.0, 0.42, 4.3, 0.27), VERM)
    m.sheet("board", 16, 2, lambda u, v: top(u, v, 0.40, 0.66, 4.6, 0.42), INK)
    m.solid((0, 5.6, 0), (8.6, 0.6, 0.6))
    m.box("board", (0, 4.8, 0), (0.8, 0.95, 0.24), INK, bevel=0.03)
    m.box("plaster", (0, 4.8, 0.13), (0.5, 0.66, 0.05), GOLD, bevel=0.01)
    # corde sacrée
    pts = [(-2.95 + i * 5.9 / 14, 3.85 - 0.55 * math.sin(math.pi * i / 14), 0.0) for i in range(15)]
    m.tube("thatch", pts, [0.07 + 0.09 * math.sin(math.pi * i / 14) for i in range(15)], 8, tint("e8d8a0"))
    with m.details():
        for i in (3, 6, 8, 11):
            x, y, _ = pts[i]
            m.box("plaster", (x, y - 0.45, 0.02), (0.2, 0.3, 0.012), CREAM, rot((0, 0, 1), 12), 0.002)
            m.box("plaster", (x + 0.07, y - 0.7, 0.02), (0.2, 0.3, 0.012), CREAM, rot((0, 0, 1), -12), 0.002)


@model
def red_bridge(m):
    """Pont arqué vermillon, 14 m le long de Z, 3 m de large."""
    L, W = 7.0, 1.5
    n = 28

    def y(z):
        return 1.75 * (1 - (z / L) ** 2) - 0.02
    for i in range(n):
        z0, z1 = -L + 2 * L * i / n, -L + 2 * L * (i + 1) / n
        a, b = v3(0, y(z0), z0), v3(0, y(z1), z1)
        f = frame(b - a)
        m.box("board", (a + b) / 2 - v3(0, 0.05, 0), (np.linalg.norm(b - a) - 0.02, 0.1, 2 * W), tint(CEDAR, rng.uniform(0.85, 1.05)), f, 0.012, 2)
    k = 8
    for i in range(k):
        z0, z1 = -L + 2 * L * i / k, -L + 2 * L * (i + 1) / k
        a, b = v3(0, y(z0), z0), v3(0, y(z1), z1)
        f = frame(b - a)
        m.solid((a + b) / 2 - f[:, 1] * 0.12, (np.linalg.norm(b - a) + 0.06, 0.24, 2 * W), f)
        for s in (-1, 1):
            m.solid((a + b) / 2 + v3(s * W, 0.5, 0), (np.linalg.norm(b - a) + 0.02, 1.0, 0.14), f)
            m.beam("board", a + v3(s * (W - 0.1), -0.3, 0), b + v3(s * (W - 0.1), -0.3, 0), 0.24, 0.42, VERM, bevel=0.03)
            for h, t in ((1.0, 0.13), (0.55, 0.09)):
                m.beam("board", a + v3(s * W, h, 0), b + v3(s * W, h, 0), t, t, VERM, bevel=0.02)
    for i in range(k + 1):
        z = -L + 2 * L * i / k
        for s in (-1, 1):
            end = i in (0, k // 2, k)
            m.box("board", (s * W, y(z) + 0.45, z), (0.2 if end else 0.13, 1.4 if end else 1.1, 0.2 if end else 0.13), VERM, bevel=0.02, grain=1)
            if end:
                m.lathe("metal", (s * W, y(z) + 1.14, z), [(0, 0), (0.12, 0), (0.15, 0.1), (0.08, 0.24), (0, 0.36)], 9, tint("d8b048"))
    for z in (-2.4, 2.4):
        for s in (-1, 1):
            both(m, "board", (s * 1.2, -0.6, z), (0.3, 3.4, 0.3), tint(VERM, 0.85), bevel=0.03, grain=1)
        m.beam("board", (-1.3, 0.4, z), (1.3, 0.4, z), 0.2, 0.24, tint(VERM, 0.85))


@model
def stone_lantern(m):
    """Lanterne de pierre, 2 m."""
    m.lathe("stone", (0, -0.3, 0), [(0, 0), (0.55, 0), (0.5, 0.45), (0.3, 0.55), (0.2, 0.7), (0.17, 1.3), (0.26, 1.42), (0.42, 1.55), (0.42, 1.66), (0, 1.66)], 6, STONE)
    m.box("glow", (0, 1.52, 0), (0.34, 0.34, 0.34), tint((1.0, 0.7, 0.36), 0.9), bevel=0.01)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        m.box("stone", (math.cos(a) * 0.29, 1.52, math.sin(a) * 0.29), (0.14, 0.4, 0.14), STONE, turn(45), 0.02)
    m.lathe("stone", (0, 1.7, 0), [(0, 0), (0.62, 0.06), (0.66, 0.14), (0.4, 0.24), (0.18, 0.44), (0.1, 0.5), (0.14, 0.6), (0, 0.78)], 6, tint(STONE, 0.95))
    m.solid((0, 0.8, 0), (0.7, 2.4, 0.7))
    m.points = {"light_core": (0, 1.6, 0.6)}


@model
def garden_wall(m):
    """Muret d'enceinte coiffé de tuiles, 6 m le long de X, 2,3 m de haut."""
    both(m, "stone", (0, -0.1, 0), (6.0, 1.2, 0.6), STONE, bevel=0.05)
    both(m, "plaster", (0, 1.2, 0), (6.0, 1.5, 0.36), CREAM, bevel=0.02)
    for x in (-2.85, -0.95, 0.95, 2.85):
        m.box("board", (x, 1.2, 0), (0.16, 1.5, 0.44), INK, bevel=0.015, grain=1)
    m.box("board", (0, 1.88, 0), (6.05, 0.14, 0.5), INK, bevel=0.015)
    for s in (-1, 1):
        m.box("tile", (0, 2.1, s * 0.3), (6.1, 0.09, 0.78), TILE, rot((1, 0, 0), s * 28), 0.02)
        with m.details():
            for i in range(15):
                x = -2.94 + i * 0.42
                m.tube("tile", [(x, 2.29, s * 0.05), (x, 1.96, s * 0.66)], 0.055, 6, tint(TILE, 0.85))
    m.tube("tile", [(-3.05, 2.32, 0), (3.05, 2.32, 0)], 0.12, 8, tint(TILE, 0.75))
    m.solid((0, 2.12, 0), (6.1, 0.4, 0.9))


@model
def bell_pavilion(m):
    """Pavillon de la grande cloche : quatre piliers, plateforme haute, deux escaliers."""
    both(m, "stone", (0, 0.35, 0), (5.6, 2.2, 5.6), STONE, bevel=0.08)
    m.box("stone", (0, 1.47, 0), (5.8, 0.16, 5.8), tint(STONE, 1.05), bevel=0.03)
    F = 1.55
    m.solid((0, 1.47, 0), (5.8, 0.16, 5.8))
    for s in (-1, 1):
        stairs(m, (0, -0.35, s * 5.4), (0, F, s * 2.95), 2.0, "stone", STONE, tint(STONE, 0.9))
        for x in (-1, 1):
            m.tube("board", [(x * 2.1, F, s * 2.1), (x * 1.9, F + 3.0, s * 1.9)], 0.19, 10, VERM)
            m.solid((x * 2.0, F + 1.5, s * 2.0), (0.36, 3.0, 0.36))
        for x in (-1, 1):
            rail(m, [(x * 2.75, F, s * 2.7), (x * 1.15, F, s * 2.7)], 0.8, VERM, 0.8)
        rail(m, [(s * 2.75, F, -2.7), (s * 2.75, F, 2.7)], 0.8, VERM, 1.0)
        m.beam("board", (-2.4, F + 2.75, s * 1.92), (2.4, F + 2.75, s * 1.92), 0.2, 0.28, VERM)
        m.beam("board", (s * 1.92, F + 2.75, -2.4), (s * 1.92, F + 2.75, 2.4), 0.2, 0.28, VERM)
    m.beam("board", (-2.0, F + 2.95, 0), (2.0, F + 2.95, 0), 0.26, 0.3, INK)
    m.lathe("metal", (0, F + 0.75, 0), [(0, 0.12), (0.5, 0.12), (0.62, 0), (0.7, 0.02), (0.6, 0.3), (0.54, 1.1), (0.4, 1.55), (0.12, 1.75), (0.1, 2.05), (0, 2.05)], 18, tint("6a8a72"))
    m.solid((0, F + 1.6, 0), (1.0, 1.7, 1.0))
    for y in (0.35, 0.75, 1.15):
        m.tube("metal", ring(0.6 - (y - 0.35) * 0.09, 18, F + 0.75 + y), 0.03, 5, tint("8ab092"), closed=True)
    m.tube("board", [(-1.7, F + 1.35, 0.9), (0.3, F + 1.35, 0.9)], 0.11, 9, CEDAR)
    sheet_roof(m, 3.9, 3.9, F + 3.0, 2.0, 0, 0.6, color=TILE, rib_c=tint(TILE, 0.75))
    m.solid((0, F + 3.5, 0), (6.2, 0.7, 6.2))
    m.solid((0, F + 4.3, 0), (3.0, 1.0, 3.0))
    m.points = {"light_in": (0, F + 2.6, 0)}


@model
def koi_stream(m):
    """Fontaine de bambou et vasque : petit décor."""
    m.lathe("stone", (0, -0.2, 0), [(0, 0), (0.7, 0), (0.78, 0.5), (0.7, 0.75), (0.52, 0.75), (0.48, 0.6), (0, 0.6)], 12, STONE)
    m.lathe("clean", (0, 0.41, 0), [(0, 0), (0.5, 0), (0.5, 0.05), (0, 0.05)], 12, tint("58b0b8"))
    m.tube("board", [(-1.1, 0, 0), (-1.1, 1.3, 0)], 0.09, 8, tint("8ab050"))
    m.tube("board", [(-1.3, 1.25, 0), (-0.1, 0.85, 0)], 0.06, 8, tint("a8c060"))
    m.solid((0, 0.25, 0), (1.3, 0.7, 1.3))


if __name__ == "__main__":
    main()
