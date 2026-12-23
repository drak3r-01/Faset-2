"""Chalet en rondins, traversable de +Z à -Z. 6 x 6 m au sol, murs de 3 m, sol à 0,2 m."""
import math

import numpy as np

from forge import PLANKS, Model, frame, rng, rot, tint, v3
from roofing import CREAM, DARK, END, INNER, LOG, RED, gable_roof

FLOOR, TOP = 0.2, 3.2
HALF = 2.86  # axe des murs
R = 0.142  # rayon des rondins
PITCH = 0.25
DOOR_W, DOOR_H = 1.8, 2.3
EAVE, GABLE = 3.68, 3.8  # débords du toit
RISE = 2.52
SLOPE = RISE / 3.0
GREEN = tint("2f6b46")

m = Model("cabin")


def under(x):
    """Altitude du dessous du toit."""
    return TOP + 0.12 + (HALF - abs(x)) * SLOPE


def log_run(axis, side, y, a, b, holes, ends):
    """Une assise de rondins, coupée par les ouvertures (centre, largeur, bas, haut)."""
    cuts = [(a, ends)]
    spans = []
    x = a
    for c, w, lo, hi in sorted(holes):
        if lo - 0.02 < y < hi + 0.02:
            spans.append((x, c - w / 2))
            x = c + w / 2
    spans.append((x, b))
    for s, e in spans:
        n = max(1, round((e - s) / 1.7))
        r = R * rng.uniform(0.97, 1.04)
        pts = []
        for i in range(n + 1):
            t = s + (e - s) * i / n
            j = 0.012 if 0 < i < n else 0
            p = (t, y + rng.uniform(-j, j), side)
            pts.append(p if axis == 0 else (side, p[1], t))
        k = rng.uniform(0.86, 1.05)
        m.tube("wood", pts, r, 8, tint(LOG, k), cap=tint(END, k))


# ---------------------------------------------------------------- soubassement
m.box("stone", (0, -0.92, 0), (6.24, 2.16, 6.24), bevel=0.04)
for sx in (-1, 1):  # grosses pierres d'angle et de rive
    for sz in (-1, 1):
        m.box("stone", (sx * 2.98, -0.35, sz * 2.98), (0.62, 1.16, 0.62), tint((0.95, 0.95, 0.97)), rot((0, 1, 0), rng.uniform(-4, 4)), 0.06)
m.solid((0, -0.9, 0), (6.3, 2.2, 6.3))
n = 14  # plancher intérieur, une lame à la fois
for i in range(n):
    w = 5.6 / n
    m.box("wood", (-2.8 + (i + 0.5) * w, FLOOR - 0.02, 0), (w - 0.012, 0.05, 5.95), tint(INNER, rng.uniform(0.72, 0.95)), bevel=0.008, grain=2)

# ---------------------------------------------------------------- murs
for s in (-1, 1):  # sablière basse sous les pignons
    for x in (-1, 1):
        m.beam("wood", (x * (DOOR_W / 2 + 0.05), FLOOR + 0.05, s * HALF), (x * 3.2, FLOOR + 0.05, s * HALF), 0.25, 0.17, tint(LOG, 0.8), bevel=0.03)
side_holes = [(-1.55, 1.0, 1.15, 2.25), (1.55, 1.0, 1.15, 2.25)]
front_holes = [(0, DOOR_W + 0.1, 0, FLOOR + DOOR_H + 0.03), (-2.0, 0.8, 1.15, 2.25), (2.0, 0.8, 1.15, 2.25)]
rows = 12
for i in range(rows):
    y = FLOOR + 0.125 + i * PITCH
    ext = 3.0 + (0.3 if i % 2 else 0.24) + rng.uniform(-0.03, 0.03)
    for s in (-1, 1):
        log_run(2, s * HALF, y, -ext, ext, side_holes, True)
        ex = min(ext, HALF + (0.1 - (y + PITCH / 2 + R - TOP)) / SLOPE)  # sans crever le toit
        log_run(0, s * HALF, y + PITCH / 2, -ex, ex, front_holes, True)  # assises croisées à mi-bois
for s in (-1, 1):
    m.solid((s * HALF, 1.7, 0), (0.28, 3.0, 6.0))
    for x in (-1, 1):
        m.solid((x * 1.95, 1.7, s * HALF), (2.1, 3.0, 0.28))
    m.solid((0, 2.86, s * HALF), (1.8, 0.7, 0.28))

# pignons : planches verticales taillées sous la pente, couvre-joints dehors
for s in (-1, 1):
    n = 24
    for i in range(n):
        a = -HALF + 2 * HALF * i / n
        b = a + 2 * HALF / n - 0.01
        y0 = TOP + 0.1
        ya, yb = max(under(a), y0 + 0.02), max(under(b), y0 + 0.02)
        z0, z1 = s * HALF - 0.04, s * HALF + 0.04
        band = PLANKS[i % 4]
        off = rng.random()
        k = rng.uniform(0.8, 1.0)
        front = [(a, y0), (b, y0), (b, yb), (a, ya)]
        for z, d in ((z0, -1), (z1, 1)):
            v = [(x, y, z) for x, y in front]
            uv = [(off + y * 0.55, band[0] + (band[1] - band[0]) * (x - a) / (b - a)) for x, y in front]
            m.add("wood", v, [(0, 1, 2, 3) if d > 0 else (3, 2, 1, 0)], [(0, 0, d)] * 4, uv, tint(LOG if d == s else INNER, k))
        for j in range(4):  # chants
            p, q = front[j], front[(j + 1) % 4]
            v = [(p[0], p[1], z0), (q[0], q[1], z0), (q[0], q[1], z1), (p[0], p[1], z1)]
            d = (q[1] - p[1], p[0] - q[0], 0)
            m.add("wood", v, [(0, 1, 2, 3)], [d] * 4, [(0.1, band[0]), (0.2, band[0]), (0.2, band[1]), (0.1, band[1])], tint(DARK, k))
        if i and abs(a) < 2.6:
            with m.details():
                m.box("wood", (a - 0.005, (y0 + under(a)) / 2, s * (HALF + 0.055)), (0.05, under(a) - y0 - 0.02, 0.035), tint(DARK, 1.15), bevel=0.008)
    m.beam("wood", (-3.12, TOP + 0.1, s * (HALF + 0.03)), (3.12, TOP + 0.1, s * (HALF + 0.03)), 0.24, 0.17, DARK, bevel=0.025)

# ---------------------------------------------------------------- charpente
for x, h in ((0, 0.26), (-1.45, 0.2), (1.45, 0.2), (-HALF, 0.2), (HALF, 0.2)):  # pannes, bouts apparents
    y = under(x) - 0.14 - (0.06 if x == 0 else 0)
    m.tube("wood", [(x, y, z) for z in (-GABLE + 0.12, -1.3, 1.3, GABLE - 0.12)], h * 0.55, 8, tint(LOG, 0.8), cap=END)
with m.details():
    for z in (-1.45, 1.45):  # fermes intérieures : entrait, poinçon, contrefiches
        m.beam("wood", (-2.8, TOP + 0.02, z), (2.8, TOP + 0.02, z), 0.2, 0.22, tint(INNER, 0.75), bevel=0.025)
        m.beam("wood", (0, TOP + 0.1, z), (0, under(0) - 0.2, z), 0.18, 0.18, tint(INNER, 0.75), up=(0, 0, 1), bevel=0.02)
        for s in (-1, 1):
            m.beam("wood", (0, TOP + 0.35, z), (s * 1.3, under(1.3) - 0.12, z), 0.12, 0.14, tint(INNER, 0.7), bevel=0.02)
gable_roof(m, under(0), SLOPE, EAVE, GABLE)

# ---------------------------------------------------------------- fenêtres
def window(w, h, shutters=True, box=True):
    """Repère local : +Z dehors, centre de la baie en 0."""
    m.box("glow", (0, 0, 0.03), (w - 0.02, h - 0.02, 0.03), tint((1.0, 0.62, 0.28), 0.62), bevel=0.004)
    m.box("glow", (0, 0, -0.02), (w - 0.02, h - 0.02, 0.03), (0.17, 0.24, 0.33), bevel=0.004)
    with m.details():
        for z in (0.055, -0.045):
            m.box("plaster", (0, 0, z), (0.045, h, 0.03), CREAM, bevel=0.006)
            m.box("plaster", (0, h * 0.12, z), (w, 0.045, 0.03), CREAM, bevel=0.006)
    for s in (-1, 1):
        m.box("wood", (s * (w / 2 + 0.035), 0, 0), (0.1, h + 0.16, 0.36), tint(DARK, 1.25), bevel=0.012, grain=1)
    m.box("wood", (0, h / 2 + 0.045, 0.01), (w + 0.26, 0.11, 0.4), tint(DARK, 1.25), bevel=0.012)
    m.box("wood", (0, -h / 2 - 0.045, 0.03), (w + 0.26, 0.09, 0.46), tint(DARK, 1.25), bevel=0.012)
    m.mound((0, -h / 2 + 0.0, 0.17), w * 0.46, 0.085, 0.085, w, 2, 8, under=0.02)
    if shutters:
        sw = 0.4
        for s in (-1, 1):
            with m.at((s * (w / 2 + 0.1 + sw / 2), 0, 0.175), rot((0, 1, 0), -s * rng.uniform(4, 12))):
                for i in range(3):
                    m.box("plaster", ((i - 1) * sw / 3, 0, 0), (sw / 3 - 0.008, h + 0.06, 0.035), tint(GREEN, rng.uniform(0.9, 1.1)), bevel=0.007)
                with m.details():
                    for y in (-0.33, 0.33):
                        m.box("plaster", (0, y * h, 0.028), (sw - 0.03, 0.08, 0.025), CREAM, bevel=0.006)
                    m.beam("plaster", (-s * (sw / 2 - 0.05), -0.29 * h, 0.028), (s * (sw / 2 - 0.05), 0.29 * h, 0.028), 0.022, 0.06, CREAM, bevel=0.005)
    if box:  # jardinière de sapin et de houx
        m.box("wood", (0, -h / 2 - 0.2, 0.27), (w + 0.1, 0.2, 0.2), tint(LOG, 0.8), bevel=0.015)
        with m.details():
            for i in range(7):
                x = (i / 6 - 0.5) * w
                m.lathe("leaf", (x, -h / 2 - 0.13, 0.28 + rng.uniform(-.03, .03)), [(0, 0), (0.085, 0.03), (0, rng.uniform(0.17, 0.26))], 5, tint("3f7a4c", rng.uniform(0.8, 1.15)), rot((0, 0, 1), rng.uniform(-28, 28)))
                if i % 2:
                    m.lathe("plaster", (x, -h / 2 - 0.04, 0.36), [(0, -0.028), (0.028, 0), (0, 0.028)], 4, RED, smooth=True)


for s in (-1, 1):
    for z in (-1.55, 1.55):
        with m.at((s * HALF, 1.7, z), rot((0, 1, 0), s * 90)):
            window(0.94, 1.06, True, s < 0)
    for x in (-2.0, 2.0):
        with m.at((x, 1.7, s * HALF), rot((0, 1, 0), 0 if s > 0 else 180)):
            window(0.74, 1.06, False, True)
    with m.at((0, 4.45, s * (HALF + 0.04)), rot((0, 1, 0), 0 if s > 0 else 180)):  # œil-de-bœuf des combles
        a = rot((1, 0, 0), 90)
        m.lathe("glow", (0, 0, 0.02), [(0, 0), (0.29, 0), (0.29, 0.03), (0, 0.03)], 14, tint((1.0, 0.62, 0.28), 0.62), a)
        m.lathe("glow", (0, 0, -0.14), [(0, 0), (0.29, 0), (0.29, 0.03), (0, 0.03)], 14, (0.17, 0.24, 0.33), a)
        ring = [(math.cos(math.tau * i / 14) * 0.31, math.sin(math.tau * i / 14) * 0.31, 0.03) for i in range(14)]
        m.tube("plaster", ring, 0.05, 6, CREAM, closed=True, up=(0, 0, 1))
        m.box("plaster", (0, 0, 0.06), (0.04, 0.56, 0.03), CREAM, bevel=0.006)
        m.box("plaster", (0, 0, 0.06), (0.56, 0.04, 0.03), CREAM, bevel=0.006)

# ---------------------------------------------------------------- portes, ouvertes vers l'intérieur
for s in (-1, 1):
    with m.at((0, FLOOR, s * HALF), rot((0, 1, 0), 0 if s > 0 else 180)):
        for x in (-1, 1):
            m.box("wood", (x * (DOOR_W / 2 + 0.07), DOOR_H / 2, 0), (0.14, DOOR_H, 0.4), tint(DARK, 1.2), bevel=0.02, grain=1)
            with m.at((x * (DOOR_W / 2 - 0.02), 0, -0.2), rot((0, 1, 0), 90)):  # vantail rabattu
                for i in range(4):
                    m.box("plaster", (0.1 + i * 0.21, DOOR_H / 2, 0), (0.202, DOOR_H - 0.06, 0.05), tint(RED, rng.uniform(0.88, 1.06)), bevel=0.01)
                with m.details():
                    for y in (0.35, DOOR_H - 0.4):
                        m.box("wood", (0.42, y, -x * 0.045), (0.8, 0.13, 0.035), tint(DARK, 1.3), bevel=0.01)
                        m.box("metal", (0.24, y, x * 0.032), (0.5, 0.05, 0.015), (0.22, 0.24, 0.28), bevel=0.004)
                    m.beam("wood", (0.08, 0.45, -x * 0.045), (0.76, DOOR_H - 0.5, -x * 0.045), 0.03, 0.12, tint(DARK, 1.3), bevel=0.01)
                    for z in (-1, 1):
                        m.tube("metal", [(0.74, 1.0, z * 0.03), (0.74, 1.0, z * 0.09), (0.74, 1.18, z * 0.09), (0.74, 1.18, z * 0.03)], 0.014, 5, (0.25, 0.27, 0.3))
        m.box("wood", (0, DOOR_H + 0.1, 0), (DOOR_W + 0.62, 0.2, 0.44), tint(DARK, 1.2), bevel=0.03)
        m.mound((0, DOOR_H + 0.19, 0.17), 0.95, 0.07, 0.085, 5, 3, 12, under=0.02)
        m.box("wood", (0, 0.0, 0.02), (DOOR_W, 0.05, 0.42), tint(DARK, 1.35), bevel=0.01)
        # perron : une marche de pierre devant le seuil
        m.box("stone", (0, -0.72, 0.66), (2.5, 1.24, 1.0), bevel=0.05)
        m.solid((0, -0.72, 0.66), (2.5, 1.24, 1.0))
        with m.details():
            # couronne de Noël au-dessus de la porte
            with m.at((0, DOOR_H + 0.47, 0.2)):
                ring = [(math.cos(math.tau * i / 16) * 0.2, math.sin(math.tau * i / 16) * 0.2, 0.02) for i in range(16)]
                m.tube("leaf", ring, 0.05, 6, tint("2f5d3a"), closed=True, up=(0, 0, 1))
                for i in range(22):
                    a = math.tau * i / 22
                    d = v3(math.cos(a), math.sin(a), 0)
                    out = d * (1 if i % 2 else -0.4) + v3(-d[1], d[0], 0) * 0.9 + v3(0, 0, 0.45)
                    m.lathe("leaf", d * 0.2 + v3(0, 0, 0.03), [(0, 0), (0.035, 0.02), (0, 0.15)], 4, tint("3f7a4c", rng.uniform(0.8, 1.2)), frame(out)[:, [1, 0, 2]] * (1, 1, -1))
                for i in range(6):
                    a = math.tau * i / 6 + 0.3
                    m.lathe("plaster", (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.09), [(0, -0.03), (0.03, 0), (0, 0.03)], 4, RED, smooth=True)
                for x in (-1, 1):
                    m.box("plaster", (x * 0.07, -0.2, 0.1), (0.13, 0.08, 0.04), RED, rot((0, 0, 1), x * 24), 0.012)
                    m.box("plaster", (x * 0.04, -0.3, 0.09), (0.05, 0.17, 0.02), RED, rot((0, 0, 1), x * 14), 0.006)
            # lanternes de part et d'autre
            for x in (-1, 1):
                with m.at((x * 1.23, 1.85, 0.16)):
                    m.tube("metal", [(0, 0.2, 0), (0, 0.27, 0.1), (0, 0.24, 0.2), (0, 0.17, 0.2)], 0.013, 5, (0.2, 0.21, 0.24))
                    m.box("glow", (0, 0.03, 0.2), (0.09, 0.15, 0.09), (1.0, 0.7, 0.34), bevel=0.01)
                    m.box("metal", (0, -0.06, 0.2), (0.14, 0.03, 0.14), (0.2, 0.21, 0.24), bevel=0.006)
                    m.lathe("metal", (0, 0.105, 0.2), [(0, 0), (0.1, 0), (0.03, 0.07), (0, 0.08)], 6, (0.2, 0.21, 0.24))
                    for a in (-1, 1):
                        for b in (-1, 1):
                            m.box("metal", (a * 0.05, 0.03, 0.2 + b * 0.05), (0.012, 0.16, 0.012), (0.2, 0.21, 0.24), bevel=0.001)
                    m.mound((0, 0.17, 0.2), 0.06, 0.04, 0.06, 2, 2, 6, under=0.02)
# guirlande lumineuse le long du pignon avant
with m.details():
    COLORS = ["ff2a1a", "ffb21a", "2ad83a", "1a80ff", "ff3ab0"]
    for s in (-1, 1):
        pts = []
        for i in range(25):
            t = i / 24
            x = 0.05 + t * (EAVE - 0.1)
            pts.append(v3(s * x, under(x) - 0.27 - 0.07 * abs(math.sin(t * math.pi * 4)), GABLE + 0.05))
        m.tube("metal", pts[::2], 0.008, 4, (0.1, 0.16, 0.12))
        for i in range(1, 24, 2):
            p = pts[i]
            m.lathe("glow", p - v3(0, 0.1, 0), [(0, 0), (0.036, 0.035), (0.02, 0.09), (0, 0.095)], 5, tint(COLORS[i // 2 % 5], 0.5))
# ---------------------------------------------------------------- cheminée de pierre, du foyer au toit
FX = -2.26
m.box("stone", (FX, 0.3, 0), (0.94, 0.22, 1.9), bevel=0.03)  # âtre
for s in (-1, 1):
    m.box("stone", (FX - 0.1, 0.92, s * 0.72), (0.74, 1.1, 0.42), bevel=0.04)
m.box("stone", (FX - 0.36, 0.92, 0), (0.22, 1.1, 1.06), tint((1, 1, 1), 0.35), bevel=0.02)
m.box("wood", (FX - 0.02, 1.54, 0), (0.86, 0.18, 2.05), tint(DARK, 1.35), bevel=0.03, grain=2)  # manteau
m.box("stone", (FX - 0.1, 2.05, 0), (0.7, 0.86, 1.5), bevel=0.05)
m.box("stone", (FX - 0.1, 4.3, 0), (0.66, 3.9, 0.86), bevel=0.05)
m.box("stone", (FX - 0.1, 6.22, 0), (0.84, 0.16, 1.04), bevel=0.04)
for x in (-1, 1):
    for z in (-1, 1):
        m.box("stone", (FX - 0.1 + x * 0.26, 6.39, z * 0.36), (0.14, 0.2, 0.14), bevel=0.02)
m.box("stone", (FX - 0.1, 6.52, 0), (0.8, 0.08, 1.0), bevel=0.02)
m.mound((FX - 0.1, 6.55, 0), 0.4, 0.16, 0.5, 3, 3, 12, under=0.02)
with m.at((FX + 0.36, under(FX + 0.36) + 0.14, 0), rot((0, 0, 1), math.degrees(math.atan(SLOPE)))):  # congère contre la souche
    m.mound((0, 0, 0), 0.34, 0.24, 0.55, 6, 3, 12, under=0.03)
m.solid((FX - 0.1, 1.2, 0), (0.94, 2.0, 1.9))
m.solid((FX - 0.1, 4.3, 0), (0.7, 4.5, 0.9))
with m.details():
    for i, (z, a) in enumerate(((-0.22, 12), (0.2, -9), (0, 3))):  # bûches et braises
        y = 0.5 + (0.11 if i == 2 else 0)
        d = rot((0, 1, 0), a) @ v3(0, 0, 0.36)
        c = v3(FX + 0.02 + (0.08 * i if i < 2 else 0.03), y, 0)
        m.tube("wood", [c - d, c + d], 0.07, 7, tint(DARK, 0.7), cap=END)
    m.box("glow", (FX, 0.43, 0), (0.44, 0.05, 0.8), (0.95, 0.28, 0.06), bevel=0.01)
    for i in range(9):
        z = -0.32 + i * 0.08
        h = 0.42 * math.exp(-(z / 0.24) ** 2) + rng.uniform(0.06, 0.16)
        m.lathe("glow", (FX + rng.uniform(-.09, .11), 0.45, z), [(0, 0), (0.055, 0.07), (0.03, h * 0.6), (0, h)], 5, (1.0, rng.uniform(0.4, 0.66), 0.12))
    for i, z in enumerate((-0.66, -0.22, 0.22, 0.66)):  # chaussettes de Noël
        c = (RED, GREEN)[i % 2]
        x = FX + 0.45
        m.box("plaster", (x, 1.33, z), (0.05, 0.25, 0.12), c, bevel=0.018)
        m.box("plaster", (x, 1.21, z + 0.05), (0.05, 0.1, 0.21), c, bevel=0.018)
        m.box("plaster", (x, 1.46, z), (0.065, 0.07, 0.14), CREAM, bevel=0.018)
    for z in (-0.8, 0.8):
        m.lathe("plaster", (FX + 0.1, 1.63, z), [(0, 0), (0.035, 0), (0.035, 0.16), (0, 0.17)], 7, CREAM)
        m.lathe("glow", (FX + 0.1, 1.8, z), [(0, 0), (0.018, 0.03), (0, 0.09)], 5, (1.0, 0.7, 0.3))

    # ---------------------------------------------------------------- intérieur, hors du passage central
    with m.at((2.1, FLOOR, 0)):  # table et bancs
        for i in range(4):
            m.box("wood", ((i - 1.5) * 0.19, 0.76, 0), (0.183, 0.06, 1.7), tint(INNER, rng.uniform(0.85, 1)), bevel=0.012)
        for z in (-0.6, 0.6):
            m.box("wood", (0, 0.69, z), (0.68, 0.08, 0.1), tint(DARK, 1.4))
            for x in (-1, 1):
                m.beam("wood", (x * 0.32, 0.0, z), (-x * 0.22, 0.7, z + x * 0.045), 0.08, 0.1, tint(DARK, 1.4), up=(0, 0, 1))
        m.box("wood", (-0.62, 0.42, 0), (0.3, 0.06, 1.6), tint(INNER, 0.9), bevel=0.014)
        for z in (-0.6, 0.6):
            m.box("wood", (-0.62, 0.2, z), (0.24, 0.4, 0.07), tint(DARK, 1.4), grain=1)
        m.solid((0.05, 0.4, 0), (0.85, 0.8, 1.7))
        m.solid((-0.62, 0.23, 0), (0.3, 0.46, 1.6))
        for z, c in ((-0.4, RED), (0.35, GREEN)):  # chopes
            m.lathe("plaster", (-0.12, 0.79, z), [(0, 0), (0.045, 0), (0.05, 0.11), (0.038, 0.11), (0.036, 0.09), (0, 0.09)], 9, c)
            m.tube("plaster", [(-0.12, 0.87, z + 0.045), (-0.12, 0.87, z + 0.085), (-0.12, 0.82, z + 0.085), (-0.12, 0.815, z + 0.045)], 0.009, 5, c)
        m.lathe("plaster", (0.08, 0.79, 0), [(0, 0), (0.13, 0), (0.2, 0.07), (0.185, 0.075), (0.12, 0.02), (0, 0.02)], 12, CREAM)
        for i in range(5):
            a = i * 1.3
            m.lathe("plaster", (0.08 + math.cos(a) * 0.07, 0.86, math.sin(a) * 0.07), [(0, -0.045), (0.032, -0.03), (0.045, 0), (0.032, 0.03), (0, 0.045)], 5, tint((RED, "e0902f")[i % 2]), smooth=True)
    with m.at((2.62, 2.55, 0)):  # étagère entre les fenêtres
        m.box("wood", (-0.08, 0, 0), (0.28, 0.05, 1.3), tint(INNER, 0.85), bevel=0.01)
        for z in (-0.5, 0.5):
            m.beam("wood", (0.05, -0.2, z), (-0.16, -0.02, z), 0.05, 0.05, tint(DARK, 1.4))
        for i, (c, h) in enumerate(((RED, 0.22), (CREAM, 0.17), (GREEN, 0.2), ("c98a3a", 0.24), (RED, 0.16))):
            m.box("plaster", (-0.08, 0.03 + h / 2, -0.5 + i * 0.24), (0.15, h, 0.14), tint(c), rot((0, 1, 0), rng.uniform(-12, 12)), 0.02)
    for w, h, c in ((1.7, 0.012, RED), (1.4, 0.017, CREAM), (1.24, 0.022, GREEN)):  # tapis
        m.box("plaster", (0, FLOOR + 0.005 + h / 2, 0), (w, h, w * 1.45), c, bevel=0.003)
    with m.at((0, 2.62, 0)):  # lustre en roue, au-dessus des têtes
        ring = [(math.cos(math.tau * i / 14) * 0.52, 0, math.sin(math.tau * i / 14) * 0.52) for i in range(14)]
        m.tube("wood", ring, 0.05, 6, tint(DARK, 1.2), closed=True)
        for i in range(4):
            a = math.tau * i / 4
            m.tube("metal", [(math.cos(a) * 0.52, 0.03, math.sin(a) * 0.52), (0, 0.95, 0)], 0.009, 4, (0.2, 0.21, 0.24))
            m.lathe("plaster", (math.cos(a + 0.78) * 0.52, 0.03, math.sin(a + 0.78) * 0.52), [(0, 0), (0.03, 0), (0.03, 0.12), (0, 0.13)], 6, CREAM)
            m.lathe("glow", (math.cos(a + 0.78) * 0.52, 0.17, math.sin(a + 0.78) * 0.52), [(0, 0), (0.022, 0.03), (0, 0.1)], 5, (1.0, 0.72, 0.34))
        m.tube("metal", [(0, 0.93, 0), (0, under(0) - 2.62 - 0.2, 0)], 0.014, 5, (0.2, 0.21, 0.24))

    # ---------------------------------------------------------------- dehors : bûcher sous l'avant-toit, neige au pied
    for k in range(5):
        for i in range(7 - k % 2):
            z = (i - 3 + (k % 2) * 0.5) * 0.2
            r = rng.uniform(0.085, 0.1)
            x0 = 3.07 + rng.uniform(-.02, .02)
            m.tube("wood", [(x0, -0.06 + k * 0.172 + (0.1 if k == 0 else 0.1), z), (x0 + 0.46, -0.06 + k * 0.172 + 0.1, z)], r, 7, tint(DARK, rng.uniform(0.85, 1.15)), cap=tint(END, rng.uniform(0.85, 1)))
    for z in (-0.79, 0.79):
        m.box("wood", (3.3, 0.2, z), (0.09, 1.7, 0.09), tint(DARK, 1.1), grain=1)
    m.mound((3.32, 0.86, 0), 0.27, 0.13, 0.78, 8, 3, 14, under=0.05)
    m.solid((3.3, 0.35, 0), (0.5, 1.3, 1.64))
    for s in (-1, 1):
        for i, (z, k) in enumerate(((-2.5, 1.1), (-1.5, 0.8), (1.55, 0.9), (2.55, 1.15)) if s > 0 else ((-2.4, 1), (-1.2, 0.8), (0, 0.95), (1.3, 0.75), (2.5, 1.1))):
            m.mound((s * 3.25, -0.06, z), 0.42 * k, 0.3 * k, 0.85, i + s * 9, 3, 10, under=0.6)
        for x, k in ((-2.35, 1), (2.4, 0.85)):
            m.mound((x, -0.06, s * 3.28), 0.8, 0.27 * k, 0.4 * k, x + s, 3, 10, under=0.6)
m.points = {"smoke": (FX - 0.1, 6.7, 0), "light_in": (0, 2.5, 0), "light_fire": (FX + 0.6, 0.8, 0),
            "light_front": (0, 2.3, 4.0), "light_back": (0, 2.3, -4.0)}

if __name__ == "__main__":
    m.export()
