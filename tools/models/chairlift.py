"""Télésiège : gare, pylône et siège. Câbles à x = ±1,6 m, la ligne part vers -Z.

Le câble fait le tour de la grande poulie, passe sous les galets de sortie et quitte la gare
au repère « cable ». Un siège (origine = pince) peut suivre toute la boucle sans rien toucher.
"""
import math

from forge import Model, frame, rng, rot, tint, v3
from roofing import CREAM, DARK, END, INNER, LOG, RED, gable_roof

LANE, CABLE_Y = 1.6, 3.66
STEEL, IRON, YELLOW, BLUE = tint("8fa3b5"), (0.2, 0.22, 0.26), tint("e8a92e"), tint("2f66a8")
flat = rot((0, 0, 1), 90)  # axe Y d'un tour -> axe X : galets


def wheel(m, c, r=0.17, w=0.09):
    """Galet d'axe X à gorge de caoutchouc."""
    m.lathe("metal", v3(*c) + v3(w / 2, 0, 0), [(0, 0), (r, 0), (r - 0.025, w / 2), (r, w), (0, w)], 12, IRON, flat)
    m.lathe("metal", v3(*c) + v3(w / 2 + 0.012, 0, 0), [(0, 0), (r * 0.5, 0), (r * 0.5, w + 0.024), (0, w + 0.024)], 8, YELLOW, flat)


def sheaves(m, x, y, below, n=4, gap=0.42):
    """Balancier de n galets ; below : le câble passe sous les galets (compression)."""
    d = 1 if below else -1
    cy = y + d * 0.17
    with m.details():
        for i in range(n):
            wheel(m, (x, cy, (i - (n - 1) / 2) * gap))
    side = -math.copysign(0.09, x)
    with m.details():
        for k in range(n // 2):  # petits balanciers, puis le grand
            z = (k * 2 - n / 2 + 1) * gap
            m.box("metal", (x + side, cy + d * 0.05, z), (0.04, 0.12, gap + 0.16), STEEL, bevel=0.0125)
            m.tube("metal", [(x + side * 1.6, cy + d * 0.09, z), (x - side * 0.5, cy + d * 0.09, z)], 0.035, 6, IRON)
    m.box("metal", (x + side * 1.6, cy + d * 0.13, 0), (0.05, 0.16, gap * (n - 1)), tint(STEEL, 0.85), bevel=0.02)


# ================================================================ gare
m = Model("chairlift_station")
WZ = 0.6  # axe de la poulie
APEX, SLOPE, EAVE, GABLE = 6.35, 0.5, 3.75, 4.05


def under(x):
    return APEX - abs(x) * SLOPE


m.box("stone", (0, -1.25, 0), (6.2, 2.6, 7.2), bevel=0.05)
m.solid((0, -1.19, 0), (6.2, 2.6, 7.2))
for i in range(24):  # platelage
    z = -3.5 + (i + 0.5) * 7.0 / 24
    line = i == 6  # ligne d'embarquement
    m.box("plaster" if line else "wood", (0, 0.075, z), (6.0, 0.07, 7.0 / 24 - 0.012), YELLOW if line else tint(INNER, rng.uniform(0.72, 0.95)), bevel=0.01)
for sx in (-1, 1):  # poteaux, sabots de pierre, jambes de force
    for sz in (-1, 1):
        x, z = sx * 2.88, sz * 3.3
        m.box("stone", (x, 0.3, z), (0.46, 0.5, 0.46), bevel=0.04)
        m.box("wood", (x, 2.6, z), (0.28, 4.4, 0.28), LOG, bevel=0.03)
        m.beam("wood", (x, 3.7, z), (x, 4.62, z - sz * 0.95), 0.14, 0.16, tint(DARK, 1.2))
        m.solid((x, 2.3, z), (0.36, 4.5, 0.36))
        m.mound((x - sx * 0.25, 0.08, z - sz * 0.2), 0.5, 0.2, 0.45, x + z, 3, 10, under=0.05)
    m.beam("wood", (sx * 2.88, 4.74, -GABLE + 0.15), (sx * 2.88, 4.74, GABLE - 0.15), 0.26, 0.24, tint(LOG, 0.8), bevel=0.03)
    m.tube("wood", [(sx * 1.45, under(1.45) - 0.18, z) for z in (-GABLE + 0.12, 0, GABLE - 0.12)], 0.1, 8, tint(LOG, 0.8), cap=END)
m.tube("wood", [(0, under(0) - 0.2, z) for z in (-GABLE + 0.12, 0, GABLE - 0.12)], 0.13, 8, tint(LOG, 0.8), cap=END)
for z in (-3.3, WZ, 3.3):  # fermes
    m.beam("wood", (-3.1, 4.74, z), (3.1, 4.74, z), 0.24, 0.26, tint(LOG, 0.75), bevel=0.03)
    m.beam("wood", (0, 4.8, z), (0, under(0) - 0.25, z), 0.18, 0.18, tint(LOG, 0.75), up=(0, 0, 1), bevel=0.02)
    for s in (-1, 1):
        m.beam("wood", (s * 0.1, 4.95, z), (s * 1.4, under(1.4) - 0.1, z), 0.13, 0.13, tint(DARK, 1.2))
gable_roof(m, APEX, SLOPE, EAVE, GABLE, 0.6)

# mât central, grande poulie motrice et câble
m.lathe("metal", (0, 0.1, WZ), [(0, 0), (0.62, 0), (0.62, 0.08), (0.42, 0.1), (0.3, 0.5), (0.26, 3.1), (0.4, 3.34), (0.4, 3.4), (0, 3.4)], 14, STEEL)
with m.details():
    for i in range(8):
        a = math.tau * i / 8
        m.lathe("metal", (math.cos(a) * 0.52, 0.17, WZ + math.sin(a) * 0.52), [(0, 0), (0.035, 0), (0.035, 0.06), (0, 0.06)], 6, IRON)
m.solid((0, 1.9, WZ), (0.56, 3.6, 0.56))
for y0, h, c in ((0.6, 0.35, YELLOW), (0.95, 0.35, IRON), (1.3, 0.35, YELLOW)):  # protection rayée
    m.lathe("plaster", (0, y0, WZ), [(0, 0), (0.36, 0), (0.36, h), (0, h)], 14, c)
R = LANE - 0.02
m.lathe("metal", (0, CABLE_Y, WZ), [(R - 0.2, -0.05), (R + 0.03, -0.1), (R + 0.05, -0.07), (R, 0), (R + 0.05, 0.07), (R + 0.03, 0.1), (R - 0.2, 0.05), (R - 0.2, -0.05)], 32, YELLOW)
m.lathe("metal", (0, CABLE_Y, WZ), [(0, -0.18), (0.32, -0.18), (0.32, 0.18), (0.2, 0.26), (0.12, 0.27), (0, 0.27)], 14, IRON)
for i in range(6):
    a = math.tau * i / 6
    d = v3(math.cos(a), 0, math.sin(a))
    m.beam("metal", v3(0, CABLE_Y, WZ) + d * 0.25, v3(0, CABLE_Y, WZ) + d * (R - 0.15), 0.12, 0.09, YELLOW)
m.tube("metal", [(0, CABLE_Y + 0.2, WZ), (0, 4.45, WZ)], 0.09, 8, STEEL)  # arbre moteur
m.box("metal", (0, 4.4, WZ), (0.7, 0.34, 0.6), RED, bevel=0.05)  # réducteur sous l'entrait
m.tube("metal", [(0.3, 4.4, WZ), (1.15, 4.4, WZ)], 0.2, 12, BLUE)  # moteur
with m.details():
    for i in range(5):
        m.tube("metal", [(0.5 + i * 0.13, 4.4, WZ), (0.54 + i * 0.13, 4.4, WZ)], 0.235, 12, tint(BLUE, 0.8))
EXIT = -4.5
loop = [v3(LANE, CABLE_Y, EXIT), v3(LANE, CABLE_Y, WZ)]
loop += [v3(math.cos(math.pi * i / 16) * LANE, CABLE_Y, WZ + math.sin(math.pi * i / 16) * LANE) for i in range(1, 16)]
loop += [v3(-LANE, CABLE_Y, WZ), v3(-LANE, CABLE_Y, EXIT)]
m.tube("metal", loop, 0.027, 6, IRON)
for s in (-1, 1):  # galets de sortie : ils retiennent le câble avant qu'il ne monte
    with m.at((0, 0, -3.3)):
        sheaves(m, s * LANE, CABLE_Y + 0.02, True, 6, 0.38)
        m.box("metal", (s * (LANE - 0.14), 4.32, 0), (0.12, 0.62, 0.3), tint(STEEL, 0.85), bevel=0.02)

# poste de conduite, hors du passage des sièges
with m.at((2.42, 0.1, 3.0)):
    W, D, H = 1.26, 1.1, 2.45
    m.box("wood", (0, 0.45, 0), (W, 0.9, D), tint(LOG, 0.95), bevel=0.02)
    with m.details():
        for i in range(6):
            m.box("wood", (-W / 2 - 0.015, 0.47, (i + 0.5) / 6 * D - D / 2), (0.03, 0.86, D / 6 - 0.012), tint(RED, 1.0), bevel=0.006, grain=1)
            m.box("wood", ((i + 0.5) / 6 * W - W / 2, 0.47, -D / 2 - 0.015), (W / 6 - 0.012, 0.86, 0.03), tint(LOG, rng.uniform(0.8, 1.0)), bevel=0.006, grain=1)
    m.box("glow", (0, 1.45, 0), (W - 0.1, 1.05, D - 0.1), tint((1.0, 0.66, 0.32), 0.55), bevel=0.01)
    for x in (-1, 1):
        for z in (-1, 1):
            m.box("wood", (x * (W / 2 - 0.05), H / 2 + 0.1, z * (D / 2 - 0.05)), (0.12, H - 0.3, 0.12), tint(DARK, 1.2), bevel=0.0125)
    for z in (-1, 1):
        m.box("wood", (0, 1.45, z * (D / 2 - 0.04)), (0.06, 1.1, 0.06), tint(DARK, 1.2), bevel=0.01)
    for x in (-1, 1):
        m.box("wood", (x * (W / 2 - 0.04), 1.45, 0), (0.06, 1.1, 0.06), tint(DARK, 1.2), bevel=0.01)
    m.box("wood", (0, 0.93, 0), (W + 0.12, 0.07, D + 0.12), tint(DARK, 1.3), bevel=0.0125)
    m.box("wood", (0, 2.03, 0), (W + 0.1, 0.14, D + 0.1), tint(DARK, 1.2), bevel=0.0125)
    m.box("metal", (0, 2.17, 0), (W + 0.3, 0.12, D + 0.3), RED, bevel=0.03)
    m.mound((0, 2.22, 0), 0.66, 0.13, 0.6, 4, 3, 12, under=0.02)
    m.box("metal", (-W / 2 + 0.24, 1.02, -0.1), (0.26, 0.12, 0.6), STEEL, rot((0, 0, 1), 18), 0.0125)  # pupitre
    m.solid((0, 1.1, 0), (W, 2.3, D))
    m.lathe("glow", (-W / 2 - 0.06, 1.95, -D / 2 - 0.06), [(0, 0), (0.05, 0), (0.05, 0.1), (0, 0.13)], 8, (0.35, 1.0, 0.45))  # feu vert

# garde-corps arrière et latéraux, en laissant l'embarquement libre
def rail(a, b):
    a, b = v3(*a), v3(*b)
    n = max(1, round(math.dist(a, b) / 1.3))
    for i in range(n + 1):
        p = a + (b - a) * i / n
        m.box("wood", p + v3(0, 0.6, 0), (0.11, 1.04, 0.11), tint(DARK, 1.25), bevel=0.0125)
        m.mound(p + v3(0, 1.11, 0), 0.075, 0.06, 0.075, i, 2, 6, under=0.02)
    for y in (0.5, 0.92):
        m.beam("wood", a + v3(0, y, 0), b + v3(0, y, 0), 0.05, 0.13, tint(LOG, 0.9), bevel=0.0125)
    d = b - a
    m.solid((a + b) / 2 + v3(0, 0.6, 0), (abs(d[0]) + 0.1, 1.1, abs(d[2]) + 0.1))


rail((-2.6, 0, 3.42), (1.6, 0, 3.42))
for s in (-1, 1):
    rail((s * 2.94, 0, 0.9), (s * 2.94, 0, 2.25 if s > 0 else 3.0))

# panneaux ronds bleus « télésiège » sur les deux pignons
for s in (-1, 1):
    with m.at((0, 5.42, s * (3.46 if s > 0 else 3.46)), rot((0, 1, 0), 0 if s > 0 else 180)):
        a = rot((1, 0, 0), 90)
        m.lathe("plaster", (0, 0, 0), [(0, 0), (0.44, 0), (0.44, 0.05), (0, 0.05)], 24, CREAM, a)
        with m.details():
            m.lathe("plaster", (0, 0, 0.05), [(0, 0), (0.395, 0), (0.395, 0.012), (0, 0.012)], 24, BLUE, a)
            # câble, suspente, dossier, assise, repose-pieds
            for p, q in (((-0.29, 0.16), (0.29, 0.26)), ((0.12, 0.22), (0.12, -0.17)), ((0.14, -0.17), (-0.15, -0.17)), ((-0.13, -0.17), (-0.13, -0.29))):
                m.beam("plaster", (*p, 0.068), (*q, 0.068), 0.016, 0.05, CREAM, up=(1, 0, 0) if p[0] == q[0] else (0, 1, 0), bevel=0.002)
            m.lathe("plaster", (0.0, 0.06, 0.06), [(0, 0), (0.055, 0), (0.055, 0.016), (0, 0.016)], 12, CREAM, a)  # skieur
            m.beam("plaster", (0.02, -0.02, 0.068), (0.04, -0.13, 0.068), 0.016, 0.075, CREAM, up=(1, 0, 0), bevel=0.002)
            m.beam("plaster", (0.05, -0.12, 0.068), (-0.1, -0.11, 0.068), 0.016, 0.055, CREAM, bevel=0.002)
for s in (-1, 1):  # lampes sous les fermes
    for z in (-2.2, 2.2):
        m.tube("metal", [(s * 1.45, under(1.45) - 0.2, z), (s * 1.45, 4.9, z)], 0.012, 4, IRON)
        m.lathe("metal", (s * 1.45, 4.72, z), [(0, 0.03), (0.17, 0), (0.05, 0.13), (0, 0.18)], 10, RED)
        m.lathe("glow", (s * 1.45, 4.66, z), [(0, 0), (0.06, 0.03), (0.05, 0.09), (0, 0.09)], 8, (1.0, 0.74, 0.4))
for i, (x, z, k) in enumerate(((-3.2, -2.2, 1), (-3.25, -0.4, 0.8), (-3.2, 1.6, 1), (3.2, -2.4, 0.9), (3.25, -0.5, 1), (3.2, 1.7, 0.85), (-1.5, 3.7, 1), (0.6, 3.7, 0.9), (2.3, 3.72, 1))):
    side = abs(z) < 3
    m.mound((x, -0.08, z), 0.45 if side else 1.1, 0.3 * k, 1.1 if side else 0.42, i, 3, 10, under=0.8)
m.points = {"cable": (0, CABLE_Y, EXIT), "chair_1": (LANE, CABLE_Y, -1.6), "chair_2": (-LANE, CABLE_Y, -0.9), "light": (0, 4.4, -1.8)}
station = m

# ================================================================ pylône
m = Model("chairlift_pylon")
H = 9.5
m.box("stone", (0, -0.85, 0), (1.5, 2.3, 1.5), bevel=0.06)
m.solid((0, -0.85, 0), (1.5, 2.3, 1.5))
m.lathe("metal", (0, 0.3, 0), [(0, 0), (0.56, 0), (0.56, 0.07), (0.41, 0.08), (0.23, H - 0.42), (0, H - 0.42)], 14, STEEL)
with m.details():
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        m.lathe("metal", (math.cos(a) * 0.485, 0.36, math.sin(a) * 0.485), [(0, 0), (0.04, 0), (0.04, 0.07), (0, 0.07)], 6, IRON)
for i in range(4):  # matelas de protection rouge et blanc
    r0 = 0.5
    m.lathe("plaster", (0, 0.42 + i * 0.44, 0), [(0, 0), (r0 - 0.03, 0), (r0, 0.03), (r0, 0.4), (r0 - 0.03, 0.43), (0, 0.43)], 14, (RED, CREAM)[i % 2])
m.solid((0, 1.25, 0), (0.86, 2.0, 0.86))
m.solid((0, 5.8, 0), (0.6, 7.4, 0.6))
m.box("metal", (0, H - 0.2, 0), (3.0, 0.26, 0.3), tint(STEEL, 0.95), bevel=0.03)  # potence
for s in (-1, 1):
    m.beam("metal", (s * 0.2, H - 1.1, 0), (s * 1.15, H - 0.3, 0), 0.12, 0.12, tint(STEEL, 0.9), bevel=0.02)
    with m.at((0, 0, 0)):
        sheaves(m, s * LANE, H + 0.2, False, 4)
    m.box("metal", (s * (LANE - 0.14), H - 0.1, 0), (0.1, 0.2, 0.26), STEEL, bevel=0.02)
    m.beam("metal", (s * 0.9, H - 0.1, 0), (s * 0.9, H + 1.0, 0), 0.1, 0.1, tint(STEEL, 0.9), up=(0, 0, 1))  # portique de levage
    for z in (-0.62, 0.62):  # passerelle d'entretien
        m.box("metal", (s * 0.72, H - 0.12, z), (1.24, 0.04, 0.34), tint(STEEL, 0.75), bevel=0.01)
        m.box("metal", (s * 1.32, H + 0.34, z + math.copysign(0.15, z)), (0.035, 0.9, 0.035), YELLOW, bevel=0.005)
        m.box("metal", (s * 0.12, H + 0.34, z + math.copysign(0.15, z)), (0.035, 0.9, 0.035), YELLOW, bevel=0.005)
        m.box("metal", (s * 0.72, H + 0.78, z + math.copysign(0.15, z)), (1.24, 0.035, 0.035), YELLOW, bevel=0.005)
        m.box("metal", (s * 0.72, H - 0.17, z * 0.5), (0.06, 0.06, 0.64), STEEL, bevel=0.01)
    m.solid((s * 0.75, H - 0.2, 0), (1.5, 0.26, 1.5))
    m.mound((s * 0.75, H - 0.1, 0), 0.5, 0.12, 0.15, s, 3, 10, under=0.02)
m.box("metal", (0, H + 1.02, 0), (2.1, 0.12, 0.14), tint(STEEL, 0.9), bevel=0.02)
m.mound((0, H + 1.07, 0), 0.95, 0.09, 0.08, 7, 2, 10, under=0.02)
for x in (-1, 1):  # échelle, côté aval
    m.beam("metal", (x * 0.2, 2.35, 0.56), (x * 0.2, H - 0.1, 0.36), 0.035, 0.05, IRON, bevel=0.005)
with m.details():
    for i in range(22):
        k = i / 21
        m.tube("metal", [(-0.2, 2.5 + k * (H - 2.9), 0.555 - k * 0.185), (0.2, 2.5 + k * (H - 2.9), 0.555 - k * 0.185)], 0.014, 4, IRON)
m.box("plaster", (0, 3.05, -0.44), (0.5, 0.5, 0.03), CREAM, bevel=0.01)  # plaque de ligne
m.box("plaster", (0, 3.05, -0.46), (0.42, 0.42, 0.02), BLUE, bevel=0.005)
m.beam("plaster", (-0.1, 2.98, -0.474), (0.0, 3.16, -0.474), 0.012, 0.05, CREAM, bevel=0.002)
m.beam("plaster", (0.1, 2.98, -0.474), (0.0, 3.16, -0.474), 0.012, 0.05, CREAM, bevel=0.002)
for i, (x, z) in enumerate(((0.62, 0.3), (-0.6, 0.35), (-0.35, -0.65), (0.45, -0.6))):
    m.mound((x, 0.0, z), 0.55, 0.42, 0.5, i, 3, 10, under=0.8)
m.points = {"cable": (0, H + 0.2, 0)}
pylon = m

# ================================================================ siège, assis face à -Z
m = Model("chairlift_chair")
m.box("metal", (0, 0.0, 0), (0.1, 0.13, 0.34), YELLOW, bevel=0.025)  # pince
m.tube("metal", [(0, 0, 0), (0.15, -0.02, 0), (0.2, -0.14, 0), (0.2, -0.55, 0.02), (0.12, -1.0, 0.2), (0.02, -1.35, 0.36), (0, -1.62, 0.4)], 0.042, 8, STEEL)
W = 0.77
m.tube("metal", [(-W, -2.88, -0.34), (-W, -2.92, 0.12), (-W, -2.62, 0.36), (-W, -1.74, 0.42), (-W + 0.12, -1.62, 0.42), (W - 0.12, -1.62, 0.42), (W, -1.74, 0.42), (W, -2.62, 0.36), (W, -2.92, 0.12), (W, -2.88, -0.34)], 0.034, 7, STEEL, up=(0.3, 0.2, 1))
m.tube("metal", [(-W, -2.93, -0.18), (W, -2.93, -0.18)], 0.025, 6, STEEL)
m.tube("metal", [(-W, -2.94, 0.1), (W, -2.94, 0.1)], 0.025, 6, STEEL)
for i in (-1, 0, 1):  # trois places
    m.box("plaster", (i * 0.5, -2.87, -0.1), (0.47, 0.1, 0.48), tint(RED, 1.0), rot((1, 0, 0), -4), 0.035)
    m.box("plaster", (i * 0.5, -2.46, 0.31), (0.47, 0.5, 0.08), tint(RED, 0.95), rot((1, 0, 0), 9), 0.03)
    m.box("plaster", (i * 0.5, -2.45, 0.365), (0.4, 0.42, 0.03), CREAM, rot((1, 0, 0), 9), 0.01)
    m.mound((i * 0.5, -2.825, -0.06), 0.2, 0.05 + 0.02 * (i + 1), 0.19, i + 5, 3, 9, under=0.01)
m.mound((0.1, -2.2, 0.345), 0.6, 0.05, 0.045, 3, 2, 9, under=0.02)
for s in (-1, 1):  # garde-corps relevé et ses repose-pieds
    m.tube("metal", [(s * W, -2.05, 0.4), (s * (W - 0.03), -1.72, 0.05), (s * (W - 0.03), -1.5, -0.42)], 0.022, 6, YELLOW)
    m.tube("metal", [(s * 0.38, -1.5, -0.42), (s * 0.38, -1.2, -0.26)], 0.018, 5, YELLOW)
    m.tube("metal", [(s * 0.38 - 0.18, -1.2, -0.26), (s * 0.38 + 0.18, -1.2, -0.26)], 0.022, 6, IRON)
m.tube("metal", [(-W + 0.03, -1.5, -0.42), (W - 0.03, -1.5, -0.42)], 0.03, 7, YELLOW)
m.solid((0, -2.87, -0.08), (1.54, 0.14, 0.56))
m.solid((0, -2.4, 0.34), (1.54, 0.9, 0.12))
chair = m

if __name__ == "__main__":
    for q in (station, pylon, chair):
        q.export()
