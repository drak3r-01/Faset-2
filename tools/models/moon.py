"""Base lunaire : dômes, sas, fusée, astromobile, panneaux solaires, serre, soucoupe écrasée."""
import math

import numpy as np

from forge import fbm, frame, rng, rot, tint, v3
from pieces import GOLD, IRON, both, main, model, prism, rail, ring, stairs, text, turn

HULL, GREY, DARK, ORANGE, CYAN = tint("eef0f4"), tint("a8b0bc"), tint("4a515e"), tint("ff8a2a"), (0.35, 0.85, 1.0)
BLUE = tint("2c4f9c")


def stripes(m, w, y, z, h=0.18):
    """Bande de danger."""
    n = round(w / 0.3)
    for i in range(n):
        m.box("clean", (-w / 2 + (i + 0.5) * w / n, y, z), (w / n, h, 0.03), (tint("ffc020"), DARK)[i % 2], bevel=0.002)


def port(m, p, r, a=0, c=CYAN, k=0.7):
    """Hublot rond éclairé."""
    with m.at(p, turn(a)):
        f = rot((1, 0, 0), 90)
        m.lathe("glow", (0, 0, 0.0), [(0, 0), (r, 0), (r, 0.05), (0, 0.05)], 14, tint(c, k), f)
        m.tube("metal", [v3(math.cos(math.tau * i / 14) * r, math.sin(math.tau * i / 14) * r, 0.04) for i in range(14)], 0.06, 6, GREY, closed=True, up=(0, 0, 1))


def dome_wall(m, R, H, doors, n=24, y0=0.0, glass=None):
    """Anneau de paroi avec portes (indices de panneaux ouverts), collisions comprises."""
    for i in range(n):
        a = math.tau * (i + 0.5) / n
        w = 2 * R * math.tan(math.pi / n)
        with m.at((math.cos(a) * R, y0, math.sin(a) * R), turn(90 - math.degrees(a))):
            b, o = m.xf[-1]
            if i in doors:
                m.box("clean", (0, H - 0.22, 0), (w * 1.02, 0.44, 0.3), GREY, bevel=0.03)
                m.solid(b @ v3(0, H - 0.22, 0) + o, (w, 0.44, 0.3), b)
                continue
            m.box("clean", (0, H / 2 - 0.4, 0), (w * 1.01, H + 0.8, 0.26), tint(HULL, 1 - 0.05 * (i % 2)), bevel=0.02)
            m.solid(b @ v3(0, H / 2 - 0.4, 0) + o, (w, H + 0.8, 0.3), b)
            if i % 3 == 1:
                m.box("glow", (0, H * 0.55, 0.14), (w * 0.6, H * 0.3, 0.04), tint(CYAN, 0.55), bevel=0.004)
                m.box("glow", (0, H * 0.55, -0.14), (w * 0.6, H * 0.3, 0.04), tint(CYAN, 0.35), bevel=0.004)
            else:
                m.box("clean", (0, H * 0.3, 0.15), (w * 0.7, 0.06, 0.03), GREY, bevel=0.002)
                m.box("clean", (0, H * 0.78, 0.15), (w * 0.7, 0.06, 0.03), GREY, bevel=0.002)


@model
def moon_dome(m):
    """Grand dôme de commandement, 14 m : quatre entrées, mezzanine en anneau, table holographique au centre."""
    R, H, n = 6.8, 3.0, 24
    doors = {0, 23, 5, 6, 11, 12, 17, 18}
    m.lathe("metal", (0, -0.7, 0), [(0, 0), (7.3, 0), (7.3, 0.78), (0, 0.78)], 24, GREY)
    for k in range(6):
        m.solid((0, -0.31, 0), (13.8, 0.78, 3.7), turn(30 * k))
    dome_wall(m, R, H, doors, n)
    m.tube("clean", ring(R, 24, H), 0.22, 8, ORANGE, closed=True)
    for i in range(12):  # coupole en fuseaux, un sur trois vitré
        a0, a1 = math.tau * i / 12, math.tau * (i + 1) / 12

        def gore(u, v, a0=a0, a1=a1):
            a, e = a0 + (a1 - a0) * v, math.pi / 2 * u
            d = v3(math.cos(a) * math.cos(e), math.sin(e) * 0.72, math.sin(a) * math.cos(e))
            return d * (R - 0.14) + v3(0, H, 0), d * R + v3(0, H, 0)
        if i % 3 == 0:
            m.sheet("clean", 6, 3, gore, tint("6fb8e0"))
        else:
            m.sheet("clean", 6, 3, gore, tint(HULL, 1 - 0.05 * (i % 2)))
        rib = [v3(math.cos(a0) * math.cos(e) * R, H + math.sin(e) * R * 0.72, math.sin(a0) * math.cos(e) * R) for e in np.linspace(0, 1.5, 8)]
        m.tube("clean", rib, 0.1, 6, GREY)
        a = (a0 + a1) / 2
        for e0, e1 in ((0.0, 0.5), (0.5, 1.0), (1.0, 1.55)):
            p, q = (v3(math.cos(a) * math.cos(e) * R, H + math.sin(e) * R * 0.72, math.sin(a) * math.cos(e) * R) for e in (e0, e1))
            m.solid((p + q) / 2, (np.linalg.norm(q - p), 0.2, 3.4 if e0 < 0.4 else 2.6), frame(q - p))
    m.lathe("metal", (0, H + R * 0.72 - 0.05, 0), [(0, 0), (0.9, 0), (0.7, 0.3), (0.1, 0.4), (0.05, 2.4), (0, 2.4)], 12, GREY)
    m.lathe("glow", (0, H + R * 0.72 + 2.3, 0), [(0, 0), (0.12, 0.1), (0, 0.24)], 8, (1.0, 0.25, 0.2))
    # sol, mezzanine et escaliers
    m.lathe("metal", (0, 0.05, 0), [(0, 0), (6.5, 0), (6.5, 0.06), (0, 0.06)], 24, tint("8f98a6"))
    M = 2.6
    for i in range(24):
        if i % 6 == 3 and i in (3, 15):
            continue
        a = math.tau * i / 24
        with m.at((math.cos(a) * 5.45, M, math.sin(a) * 5.45), turn(90 - math.degrees(a))):
            b, o = m.xf[-1]
            m.box("metal", (0, 0, 0), (1.5, 0.14, 2.1), tint("8f98a6", rng.uniform(0.92, 1.04)), bevel=0.012)
            m.solid(o, (1.5, 0.14, 2.1), b)
            m.box("clean", (0, 0.0, -1.06), (1.24, 0.2, 0.06), ORANGE, bevel=0.01)
            if i % 2 == 0:
                m.box("metal", (0, -M / 2, -0.95), (0.16, M, 0.16), GREY, bevel=0.015, grain=1)
                m.solid(b @ v3(0, -M / 2, -0.95) + o, (0.16, M, 0.16), b)
    for i in range(24):
        a0, a1 = math.tau * (i - 0.5) / 24, math.tau * (i + 0.5) / 24
        if i in (3, 15, 2, 14) :
            continue
        p, q = ((math.cos(a) * 4.42, M + 0.07, math.sin(a) * 4.42) for a in (a0, a1))
        rail(m, [p, q], 0.95, HULL, 2.0, 0.035, "metal")
    for s in (1, -1):  # escaliers le long de l'anneau
        a = math.radians(45)
        top = v3(math.cos(a - 0.3) * 4.9, M + 0.07, math.sin(a - 0.3) * 4.9) * (s, 1, s)
        low = v3(math.cos(a + 0.62) * 3.2, 0.1, math.sin(a + 0.62) * 3.2) * (s, 1, s)
        stairs(m, low, top, 1.3, "metal", GREY, DARK)
    m.lathe("metal", (0, 0.1, 0), [(0, 0), (1.35, 0), (1.15, 0.8), (1.45, 0.95), (1.45, 1.05), (0, 1.05)], 16, DARK)
    m.lathe("glow", (0, 1.15, 0), [(0, 0), (1.25, 0), (1.25, 0.03), (0, 0.03)], 16, tint(CYAN, 0.5))
    m.solid((0, 0.6, 0), (2.4, 1.1, 2.4))
    with m.details():
        for i in range(5):  # planète holographique
            m.tube("glow", [v3(math.cos(math.tau * j / 16) * 0.6 * math.sin(math.pi * (i + 1) / 6), 2.1 + math.cos(math.pi * (i + 1) / 6) * 0.6, math.sin(math.tau * j / 16) * 0.6 * math.sin(math.pi * (i + 1) / 6)) for j in range(16)], 0.014, 4, tint(CYAN, 0.7), closed=True)
    for deg in (121, 149, 301, 329):  # consoles, entre les portes et loin des escaliers
        a = math.radians(deg)
        with m.at((math.cos(a) * 5.9, 0.1, math.sin(a) * 5.9), turn(-90 - math.degrees(a))):
            b, o = m.xf[-1]
            m.box("clean", (0, 0.5, 0), (1.8, 1.0, 0.6), HULL, bevel=0.05)
            m.box("clean", (0, 1.05, 0.05), (1.8, 0.1, 0.8), DARK, rot((1, 0, 0), 18), 0.02)
            m.box("glow", (0, 1.65, -0.2), (1.6, 0.8, 0.05), tint(CYAN, 0.45), bevel=0.01)
            m.solid(b @ v3(0, 0.7, 0) + o, (1.8, 1.4, 0.6), b)
    for i in range(4):  # encadrements des sas
        a = math.pi / 2 * i
        with m.at((math.cos(a) * (R + 0.05), 0.08, math.sin(a) * (R + 0.05)), turn(90 - math.degrees(a))):
            for s in (-1, 1):
                m.box("clean", (s * 1.75, 1.3, 0.1), (0.3, 2.7, 0.7), ORANGE, bevel=0.05, grain=1)
            stripes(m, 3.2, 2.72, 0.24, 0.22)
            m.box("glow", (0, 2.95, 0.22), (0.9, 0.12, 0.06), tint((0.4, 1.0, 0.5), 0.7), bevel=0.004)
    m.points = {"light_in": (0, 4.2, 0), "light_a": (4.6, 2.1, 0.0), "light_b": (-4.6, 2.1, 0.0)}


@model
def moon_tube(m):
    """Couloir pressurisé, 8 m le long de Z, 3 m de large, vitré d'un côté, brèche de l'autre."""
    L, R, n = 4.0, 1.75, 10
    both(m, "metal", (0, -0.3, 0), (3.0, 0.76, 2 * L), tint("8f98a6"), bevel=0.02)
    for i in range(n):  # panneaux longitudinaux sur l'arc supérieur
        a0, a1 = math.radians(-14 + 208 * i / n), math.radians(-14 + 208 * (i + 1) / n)
        p0, p1 = v3(math.cos(a0) * R, 0.95 + math.sin(a0) * R, 0), v3(math.cos(a1) * R, 0.95 + math.sin(a1) * R, 0)
        w = np.linalg.norm(p1 - p0)
        f = frame(p1 - p0, (0, 0, 1))
        glass = i in (1, 2)
        gap = i in (7, 8, 9)
        for z0, z1 in (((-L, -1.1), (1.1, L)) if gap else ((-L, L),)):
            m.box("clean", (p0 + p1) / 2 + v3(0, 0, (z0 + z1) / 2), (w * 1.04, z1 - z0, 0.12), tint("7fc4e8") if glass else tint(HULL, 1 - 0.04 * (i % 2)), f, 0.012)
            m.solid((p0 + p1) / 2 + v3(0, 0, (z0 + z1) / 2), (w * 1.04, z1 - z0, 0.16), f)
    for z in (-L, -2.0, 0.0, 2.0, L) :
        if z == 0.0:
            continue
        pts = [v3(math.cos(math.radians(-22 + 224 * i / 16)) * (R + 0.08), 0.95 + math.sin(math.radians(-22 + 224 * i / 16)) * (R + 0.08), z) for i in range(17)]
        m.tube("clean", pts, 0.14 if abs(z) == L else 0.09, 7, ORANGE if abs(z) == L else GREY, up=(0, 0, 1))
    m.box("glow", (0, 2.6, 0), (0.24, 0.05, 2 * L - 1), tint((0.85, 0.95, 1.0), 0.8), bevel=0.004)
    m.points = {"light_in": (0, 2.2, 0)}


@model
def moon_hab(m):
    """Module d'habitation cylindrique, 9 x 5 m, portes aux deux bouts, échelle de toit en rampe : on se bat dedans et dessus."""
    L, W, H = 4.6, 2.5, 3.1
    both(m, "metal", (0, -0.35, 0), (2 * W, 0.9, 2 * L), GREY, bevel=0.04)
    m.box("metal", (0, 0.11, 0), (2 * W - 0.4, 0.06, 2 * L - 0.2), tint("8f98a6"), bevel=0.01)
    for s in (-1, 1):
        both(m, "clean", (s * (W - 0.12), 1.35, 0), (0.24, 2.6, 2 * L), HULL, bevel=0.04)
        m.box("clean", (s * (W - 0.4), H - 0.2, 0), (0.24, 1.1, 2 * L), tint(HULL, 0.96), rot((0, 0, 1), s * 45), 0.03)
        for z in (-2.6, 0, 2.6):
            m.box("glow", (s * (W + 0.02), 1.75, z), (0.05, 0.6, 1.2), tint(CYAN, 0.55), bevel=0.01)
            m.box("glow", (s * (W - 0.26), 1.75, z), (0.05, 0.6, 1.2), tint(CYAN, 0.3), bevel=0.01)
            m.box("clean", (s * (W + 0.02), 1.75, z), (0.03, 0.8, 1.4), DARK, bevel=0.01)
        m.box("clean", (s * (W + 0.03), 0.65, 0), (0.05, 0.22, 2 * L), ORANGE, bevel=0.01)
        for x in (-1, 1):
            both(m, "clean", (x * 1.7, 1.35, s * (L - 0.1)), (1.6, 2.6, 0.24), HULL, bevel=0.03)
            m.box("clean", (x * 0.98, 1.25, s * (L + 0.02)), (0.2, 2.4, 0.3), ORANGE, bevel=0.03, grain=1)
        both(m, "clean", (0, 2.75, s * (L - 0.1)), (4.0, 0.6, 0.24), HULL, bevel=0.03)
        with m.at((0, 0, s * (L + 0.04)), turn(0 if s > 0 else 180)):
            stripes(m, 1.8, 2.55, 0.02)
            both(m, "metal", (0, -0.45, 0.4), (2.4, 0.9, 0.9), GREY, bevel=0.03) if False else m.box("metal", (0, -0.45, 0.4), (2.4, 0.95, 0.9), GREY, bevel=0.03)
        m.solid((0, -0.45, s * (L + 0.44)), (2.4, 0.95, 0.9))
    both(m, "clean", (0, H + 0.02, 0), (4.3, 0.2, 2 * L), tint(HULL, 0.98), bevel=0.04)
    rail(m, [(-2.0, H + 0.12, -L + 0.1), (-2.0, H + 0.12, L - 0.1)], 0.8, ORANGE, 1.4, 0.035, "metal")
    stairs(m, (4.0, -0.3, -4.0), (2.5, H + 0.1, 1.0), 1.2, "metal", GREY, DARK) if False else stairs(m, (3.2, -0.3, -4.4), (3.2, H + 0.1, 1.4), 1.3, "metal", GREY, DARK)
    both(m, "metal", (2.75, H + 0.03, 2.3), (2.2, 0.16, 1.8), GREY, bevel=0.02)
    m.beam("metal", (3.7, -0.4, 3.1), (3.7, H, 3.1), 0.14, 0.14, DARK, up=(1, 0, 0))
    both(m, "clean", (-0.9, H + 0.6, -2.4), (1.4, 1.0, 1.6), GREY, bevel=0.06)
    both(m, "clean", (0.8, H + 0.45, 2.9), (1.0, 0.7, 1.0), ORANGE, bevel=0.05)
    m.tube("metal", [(1.5, H, -4.0), (1.5, H + 2.4, -4.0)], 0.04, 6, GREY)
    m.lathe("glow", (1.5, H + 2.4, -4.0), [(0, 0), (0.08, 0.08), (0, 0.18)], 7, (1.0, 0.25, 0.2))
    # couchettes et table
    for z in (-2.6, 2.4):
        both(m, "clean", (-1.75, 0.5, z), (0.95, 0.45, 2.0), GREY, bevel=0.04)
        m.box("plaster", (-1.75, 0.78, z), (0.9, 0.14, 1.95), BLUE, bevel=0.05)
    both(m, "clean", (1.75, 0.65, 0), (0.95, 1.1, 2.4), DARK, bevel=0.04)
    m.box("glow", (1.6, 1.35, 0), (0.04, 0.5, 1.6), tint(CYAN, 0.5), bevel=0.01)
    m.box("glow", (0, H - 0.16, 0), (0.3, 0.05, 2 * L - 1.5), tint((0.9, 0.96, 1.0), 0.8), bevel=0.004)
    m.points = {"light_in": (0, 2.4, 0)}


@model
def rocket(m):
    """Fusée sur son pas de tir, 21 m ; passage sous les tuyères, plateforme à 2,2 m."""
    Y = 3.0
    m.lathe("clean", (0, Y, 0), [(0, 0), (1.3, 0), (1.75, 1.2), (1.95, 4.0), (1.85, 8.0), (1.5, 11.0), (0.95, 13.2), (0.35, 14.8), (0.06, 15.4), (0, 15.5)], 22, HULL, smooth=False)
    for y0, y1, r, c in ((4.0, 4.7, 1.99, ORANGE), (8.4, 8.8, 1.86, ORANGE), (1.3, 1.6, 1.82, DARK)):
        m.lathe("clean", (0, Y, 0), [(0, y0), (r, y0), (r, y1), (0, y1)], 22, c)
    m.lathe("clean", (0, Y, 0), [(0, 12.6), (1.16, 12.6), (0.98, 13.25), (0.38, 14.85), (0.07, 15.5), (0, 15.6)], 22, ORANGE)
    for a in (0, 90, 180, 270):
        r = rot((0, 1, 0), a + 45)
        with m.at((0, Y, 0), r):
            prism(m, "clean", [(1.6, 0.4), (3.5, -1.9), (3.7, -1.9), (3.5, 1.2), (1.8, 4.2)], -0.14, 0.14, ORANGE)
            m.lathe("clean", (3.55, -2.35, 0), [(0, 0), (0.55, 0), (0.4, 0.25), (0.12, 0.5), (0, 0.5)], 10, DARK)
            b, o = m.xf[-1]
            m.solid(b @ v3(2.9, -0.6, 0) + o, (1.4, 3.4, 0.35), b)
        for y in (6.3, 10.0):
            rr = 1.96 if y < 7 else 1.72
            port(m, (math.sin(math.radians(a)) * rr, Y + y, math.cos(math.radians(a)) * rr), 0.42, a, (1.0, 0.8, 0.45), 0.7)
        m.lathe("metal", (math.cos(math.radians(a)) * 0.7, Y - 0.9, math.sin(math.radians(a)) * 0.7), [(0, 0.2), (0.35, 0.18), (0.42, 0), (0.55, 0), (0.25, 0.9), (0, 0.9)], 12, DARK)
    m.lathe("metal", (0, -0.6, 0), [(0, 0), (5.2, 0), (5.0, 0.72), (0, 0.72)], 20, tint("8f98a6"))
    for k in range(4):
        m.solid((0, -0.24, 0), (9.4, 0.72, 4.0), turn(45 * k))
    m.solid((0, Y + 6.5, 0), (2.8, 13.0, 2.8))
    m.solid((0, Y + 5.0, 0), (2.6, 10.0, 2.6), turn(45))
    # tour de lancement
    for x in (-0.8, 0.8):
        for z in (-0.8, 0.8):
            both(m, "metal", (4.4 + x, 6.0, z), (0.2, 12.6, 0.2), ORANGE, bevel=0.02, grain=1)
    for i in range(6):
        y = 1.2 + i * 2.1
        for a, b in (((3.6, -0.8), (5.2, -0.8)), ((5.2, -0.8), (5.2, 0.8)), ((5.2, 0.8), (3.6, 0.8)), ((3.6, 0.8), (3.6, -0.8))):
            if y < 2.1 or True:
                m.beam("metal", (a[0], y + 1.0, a[1]), (b[0], y + 1.0, b[1]), 0.1, 0.12, ORANGE, bevel=0.01)
                m.beam("metal", (a[0], y + 1.0, a[1]), (b[0], y + 3.1 if i < 5 else y + 1.0, b[1]), 0.07, 0.08, ORANGE, bevel=0.01) if i < 5 else None
    for y in (7.4, 11.4):
        m.box("metal", (2.9, y, 0), (2.6, 0.2, 0.9), DARK, bevel=0.03)
    m.lathe("glow", (4.4, 12.6, 0), [(0, 0), (0.16, 0.12), (0, 0.32)], 8, (1.0, 0.25, 0.2))
    for i in range(8):
        a = math.tau * i / 8 + 0.2
        m.box("glow", (math.cos(a) * 4.7, 0.14, math.sin(a) * 4.7), (0.26, 0.06, 0.26), tint((1.0, 0.75, 0.3), 0.8), bevel=0.005)
    m.points = {"light_a": (0, 1.6, 0), "light_b": (3.6, 2.4, 3.0)}


@model
def rover(m):
    """Astromobile à six roues, 5 m le long de X, cabine en bulle."""
    for x in (-1.9, 0, 1.9):
        for z in (-1.15, 1.15):
            with m.at((x, 0.6, z), rot((1, 0, 0), 90)):
                m.lathe("metal", (0, -0.24, 0), [(0, 0), (0.4, 0), (0.6, 0.06), (0.6, 0.42), (0.4, 0.48), (0, 0.48)], 14, DARK)
                m.lathe("clean", (0, -0.27, 0), [(0, 0), (0.22, 0), (0.22, 0.54), (0, 0.54)], 10, ORANGE)
            m.beam("metal", (x, 0.6, z * 0.9), (x * 0.8, 1.05, z * 0.5), 0.12, 0.14, GREY)
    both(m, "clean", (0, 1.1, 0), (4.6, 0.3, 1.7), GREY, bevel=0.06)
    both(m, "clean", (-0.95, 1.6, 0), (2.5, 0.8, 1.8), HULL, bevel=0.1)
    m.box("clean", (-0.95, 1.55, 0), (2.54, 0.16, 1.84), ORANGE, bevel=0.03)
    rings = []
    for y, r in ((1.2, 0.85), (1.6, 0.98), (2.0, 0.9), (2.3, 0.62), (2.45, 0.25)):
        rings.append([(1.35 + math.cos(math.tau * j / 14) * r, y, math.sin(math.tau * j / 14) * r) for j in range(14)])
    m.skin("clean", rings, tint("5fb0e0"))
    m.solid((1.35, 1.8, 0), (1.7, 1.2, 1.6))
    m.solid((0, 0.55, 0), (4.8, 0.9, 2.2))
    m.lathe("metal", (-1.7, 2.0, 0), [(0, 0), (0.06, 0), (0.06, 1.0), (0, 1.0)], 7, GREY)
    m.lathe("clean", (-1.7, 2.9, 0), [(0, 0), (0.2, 0.02), (0.6, 0.25), (0.62, 0.3), (0.2, 0.1), (0, 0.08)], 14, HULL, rot((0, 0, 1), 28))
    for z in (-0.5, 0.5):
        m.lathe("glow", (2.3, 1.15, z), [(0, 0), (0.12, 0), (0.1, 0.05), (0, 0.06)], 9, (1, 0.95, 0.8), rot((0, 0, 1), -90))


@model
def solar_panel(m):
    """Panneau solaire orientable, 5 x 3 m : couvert haut."""
    m.lathe("metal", (0, -0.4, 0), [(0, 0), (0.7, 0), (0.55, 0.5), (0.16, 0.65), (0.14, 1.9), (0, 1.9)], 10, GREY)
    m.solid((0, 0.7, 0), (0.6, 2.2, 0.6))
    with m.at((0, 1.75, 0), rot((1, 0, 0), 38)):
        b, o = m.xf[-1]
        m.box("metal", (0, 0, 0), (5.2, 0.12, 3.0), GREY, bevel=0.02)
        m.solid(o, (5.2, 0.16, 3.0), b)
        for i in range(6):
            for j in range(3):
                m.box("clean", (-2.15 + i * 0.86, 0.075, -0.96 + j * 0.96), (0.8, 0.04, 0.9), tint(BLUE, 0.85 + 0.25 * ((i + j) % 2)), bevel=0.004)


@model
def greenhouse(m):
    """Serre bulle, 6 m : deux entrées, bacs de plantes en couvert."""
    R, n = 3.6, 16
    m.lathe("metal", (0, -0.6, 0), [(0, 0), (3.9, 0), (3.9, 0.7), (0, 0.7)], 16, GREY)
    for k in range(4):
        m.solid((0, -0.25, 0), (7.4, 0.7, 3.0), turn(45 * k))
    for i in range(n):
        a = math.tau * (i + 0.5) / n
        if i in (3, 4, 11, 12):
            continue
        with m.at((math.cos(a) * R, 0, math.sin(a) * R), turn(90 - math.degrees(a))):
            b, o = m.xf[-1]
            m.box("clean", (0, 0.45, 0), (1.46, 0.9, 0.2), HULL, bevel=0.03)
            m.solid(b @ v3(0, 1.2, 0) + o, (1.46, 2.4, 0.2), b)
    for i in range(16):
        a0 = math.tau * i / 16
        m.tube("clean", [v3(math.cos(a0) * math.cos(e) * R, 0.1 + math.sin(e) * R * 1.05, math.sin(a0) * math.cos(e) * R) for e in np.linspace(0, 1.5, 9)], 0.06, 6, ORANGE if i % 4 == 0 else HULL)
    for e in (0.45, 0.85, 1.2):
        m.tube("clean", [v3(math.cos(math.tau * i / 24) * math.cos(e) * R, 0.1 + math.sin(e) * R * 1.05, math.sin(math.tau * i / 24) * math.cos(e) * R) for i in range(24)], 0.05, 5, HULL, closed=True)
    for z in (-1.1, 1.1):
        for x in (-1.7, 1.7):
            both(m, "clean", (x * 0.9, 0.4, z), (1.5, 0.8, 0.8), HULL, bevel=0.04)
            m.box("dirt", (x * 0.9, 0.78, z), (1.36, 0.08, 0.66), tint((0.6, 0.45, 0.4)), bevel=0.01)
            for i in range(12):
                p = (x * 0.9 + rng.uniform(-.6, .6), 0.8, z + rng.uniform(-.25, .25))
                m.lathe("leaf", p, [(0, 0), (0.1, 0.12), (0.05, 0.35), (0, rng.uniform(0.45, 0.8))], 5, tint("4fae4a", rng.uniform(0.7, 1.15)), rot((0, 0, 1), rng.uniform(-22, 22)) @ rot((1, 0, 0), rng.uniform(-22, 22)))
                if i % 4 == 0:
                    m.lathe("clean", (p[0], 1.1, p[2]), [(0, -0.09), (0.08, 0), (0, 0.09)], 6, tint("e84a38"), smooth=True)
    m.tube("glow", ring(1.6, 20, 2.7), 0.05, 5, tint((0.95, 0.55, 1.0), 0.75), closed=True)
    m.points = {"light_grow": (0, 2.3, 0)}


@model
def ufo(m):
    """Soucoupe volante écrasée, 9 m, plantée de travers : on grimpe dessus."""
    with m.at((0, 0.9, 0), rot((0, 0, 1), 16)):
        b, o = m.xf[-1]
        m.lathe("metal", (0, 0, 0), [(0, -0.9), (1.6, -0.85), (4.3, -0.12), (4.6, 0.05), (4.3, 0.22), (2.1, 0.75), (0, 0.8)], 28, tint("b8c4d4"))
        m.lathe("clean", (0, 0.7, 0), [(0, 0), (1.9, 0), (1.95, 0.25), (1.75, 0.95), (1.2, 1.5), (0.5, 1.8), (0, 1.85)], 20, tint("8fe8a0"), smooth=True)
        m.tube("metal", ring(2.0, 24, 0.76), 0.13, 7, DARK, closed=True)
        for i in range(16):
            a = math.tau * i / 16
            m.lathe("glow", (math.cos(a) * 3.6, 0.36, math.sin(a) * 3.6), [(0, 0), (0.2, 0), (0.14, 0.12), (0, 0.16)], 8, tint(((0.4, 1, 0.5), (1, 0.4, 0.9))[i % 2], 0.7))
        for k in range(4):
            m.solid(b @ v3(0, 0, 0) + o, (8.0, 0.5, 3.4), b @ turn(45 * k))
            m.solid(b @ v3(0, -0.3, 0) + o, (5.0, 1.0, 2.0), b @ turn(45 * k))
        m.solid(b @ v3(0, 1.3, 0) + o, (2.8, 1.7, 2.8), b)
        m.lathe("clean", (0.2, 1.15, 0), [(0, 0), (0.24, 0.05), (0.34, 0.4), (0.2, 0.7), (0, 0.78)], 10, tint("5fae58"), smooth=True)  # le pilote
    m.points = {"smoke": (-3.4, 0.8, 0.5), "light_glow": (0, 2.0, 5.2)}


@model
def moon_crate(m):
    """Caisse technique, 1,6 m : couvert mi-haut."""
    both(m, "clean", (0, 0.55, 0), (1.7, 1.3, 1.3), HULL, bevel=0.08)
    for x in (-0.6, 0.6):
        m.box("clean", (x, 0.55, 0), (0.18, 1.36, 1.36), ORANGE, bevel=0.03)
    for z in (-1, 1):
        m.box("glow", (0, 0.8, z * 0.655), (0.5, 0.1, 0.03), tint(CYAN, 0.7), bevel=0.004)
        m.box("clean", (0, 0.4, z * 0.655), (0.7, 0.36, 0.03), DARK, bevel=0.01)


@model
def lander(m):
    """Module d'atterrissage doré, 5 m de haut : on passe entre ses pieds."""
    m.lathe("metal", (0, 1.7, 0), [(0, 0), (1.9, 0), (2.1, 0.3), (2.1, 1.3), (1.8, 1.6), (0, 1.6)], 8, tint("f0b840"))
    m.solid((0, 2.5, 0), (3.6, 1.6, 3.6))
    m.box("clean", (0, 4.2, 0), (2.4, 1.9, 2.0), HULL, bevel=0.3)
    m.solid((0, 4.2, 0), (2.4, 1.9, 2.0))
    m.box("clean", (0, 4.4, 1.0), (1.5, 0.6, 0.12), tint("26406a"), bevel=0.05)
    m.lathe("metal", (0, 1.0, 0), [(0, 0.2), (0.5, 0.15), (0.62, 0), (0.7, 0), (0.3, 0.8), (0, 0.8)], 12, DARK)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        c, s = math.cos(a), math.sin(a)
        m.tube("metal", [(c * 1.8, 2.6, s * 1.8), (c * 3.1, 0.1, s * 3.1)], 0.1, 7, tint("f0b840"))
        m.tube("metal", [(c * 1.6, 1.8, s * 1.6), (c * 2.7, 0.9, s * 2.7)], 0.07, 6, GREY)
        m.lathe("metal", (c * 3.15, -0.15, s * 3.15), [(0, 0), (0.55, 0), (0.45, 0.25), (0, 0.25)], 10, GREY)
        m.solid((c * 2.95, 0.6, s * 2.95), (0.5, 1.6, 0.5), turn(-math.degrees(a)))
    m.lathe("clean", (0.7, 5.1, 0), [(0, 0), (0.1, 0), (0.6, 0.35), (0.62, 0.4), (0.1, 0.12), (0, 0.1)], 12, HULL, rot((0, 0, 1), -30))
    text(m, "FASET", (0, 2.5, 2.0), 0.3, DARK) if False else None


if __name__ == "__main__":
    main()
