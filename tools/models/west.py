"""Far West : saloon, boutiques, château d'eau, éolienne, chariot, mine, locomotive."""
import math

import numpy as np

from forge import fbm, frame, rng, rot, tint, v3
from pieces import (BLUE, CREAM, DARK, GOLD, GREEN, IRON, RED, WARM, barrel, both, crate, gable, lantern, main, model, pitched, prism,
                    rail, ring, stairs, text, turn, wall, window, windows)

PLANK = tint("c79a6b")


def front(m, w, y, h, z, color, trim, word, top="step"):
    """Fausse façade typique, avec son enseigne."""
    n = round(w / 0.24)
    for i in range(n):
        x = -w / 2 + (i + 0.5) * w / n
        k = abs(x) / (w / 2)
        if top == "step":
            up = h if k < 0.55 else h * 0.68
        elif top == "arc":
            up = h * (0.62 + 0.38 * math.sqrt(max(1 - k * k, 0)))
        else:
            up = h * (1 - 0.42 * k)
        m.box("board", (x, y + up / 2, z), (w / n * 1.02, up, 0.09), tint(color, rng.uniform(0.86, 1.05)), bevel=0.006, grain=1)
        m.box("board", (x, y + up + 0.05, z + 0.03), (w / n * 1.04, 0.12, 0.26), trim, bevel=0.01, grain=0)
    m.solid((0, y + h * 0.4, z), (w, h * 0.8, 0.12))
    if word:
        l = len(word) * 0.456 + 0.3
        m.box("board", (0, y + h * 0.5, z + 0.09), (l, 0.72, 0.07), tint(trim, 0.6), bevel=0.02)
        for s in (-1, 1):
            m.box("plaster", (0, y + h * 0.5 + s * 0.36, z + 0.12), (l + 0.06, 0.06, 0.07), GOLD, bevel=0.01)
            m.box("plaster", (s * l / 2, y + h * 0.5, z + 0.12), (0.06, 0.78, 0.07), GOLD, bevel=0.01)
        text(m, word, (0, y + h * 0.5, z + 0.14), 0.38, CREAM)


def porch(m, w, z0, z1, h, color, trim, posts=4, deck=0.3, open_=1.8):
    """Trottoir de bois couvert, ouvert au milieu."""
    d = z1 - z0
    n = round(w / 0.22)
    for i in range(n):
        m.box("board", (-w / 2 + (i + 0.5) * w / n, deck - 0.04, (z0 + z1) / 2), (w / n - 0.012, 0.08, d), tint(PLANK, rng.uniform(0.75, 0.95)), bevel=0.006, grain=2)
    m.solid((0, deck / 2 - 0.4, (z0 + z1) / 2), (w, deck + 0.8, d))
    m.box("board", (0, deck / 2 - 0.45, z1 - 0.05), (w, deck + 0.8, 0.08), tint(DARK, 0.9), bevel=0.01)
    m.box("board", (0, deck / 2 - 0.55, z1 + 0.18), (open_ + 0.6, 0.94, 0.4), tint(PLANK, 0.8), bevel=0.02)
    m.solid((0, deck / 2 - 0.55, z1 + 0.18), (open_ + 0.6, 0.94, 0.4))
    for i in range(posts):
        x = -w / 2 + 0.12 + (w - 0.24) * i / (posts - 1)
        both(m, "board", (x, (deck + h) / 2, z1 - 0.12), (0.15, h - deck, 0.15), trim, grain=1)
        for s in (-1, 1):
            if abs(x + s * 0.4) < w / 2:
                m.beam("board", (x, h - 0.45, z1 - 0.12), (x + s * 0.4, h - 0.04, z1 - 0.12), 0.07, 0.07, trim, bevel=0.01)
    m.beam("board", (-w / 2, h, z1 - 0.12), (w / 2, h, z1 - 0.12), 0.16, 0.16, trim)


@model
def saloon(m):
    """10 x 8 m, deux étages : salle traversable, escalier intérieur, balcon sur rue."""
    W, D, H, F = 5.0, 4.0, 3.3, 0.3
    col, trim = tint("b8593c"), tint("efe0c4")
    m.box("stone", (0, -0.45, 0), (2 * W, 1.5, 2 * D), tint("c9a98a"), bevel=0.04)
    m.solid((0, -0.35, 0), (2 * W, 1.3, 2 * D))
    for i in range(40):
        m.box("board", (-W + (i + 0.5) * 0.25, F - 0.01, 0), (0.24, 0.05, 2 * D - 0.3), tint(PLANK, rng.uniform(0.6, 0.8)), bevel=0.006, grain=2)
    big = [(-3.1, 1.5, 0.9, 2.3), (3.1, 1.5, 0.9, 2.3)]
    small = [(-3.1, 1.0, 0.8, 2.1), (3.1, 1.0, 0.8, 2.1)]
    up = [(-3.2, 1.0, 0.75, 2.1), (0, 1.5, 0, 2.3), (3.2, 1.0, 0.75, 2.1)]
    for y, fr, bk in ((F, big + [(0, 1.9, 0, 2.5)], small + [(0, 1.8, 0, 2.4)]), (F + H, up, small)):
        wall(m, (-W, D), (W, D), y, y + H, fr, color=col, boards=0.24, inner=tint("d8b48a"))
        wall(m, (W, -D), (-W, -D), y, y + H, bk, color=col, boards=0.24, inner=tint("d8b48a"))
        windows(m, (-W, D), (W, D), y, [q for q in fr if q[2] > 0], frame_c=trim)
        windows(m, (W, -D), (-W, -D), y, [q for q in bk if q[2] > 0], frame_c=trim)
        for s in (-1, 1):
            side = [(-1.8, 1.0, 0.9, 2.2), (1.8, 1.0, 0.9, 2.2)]
            a, b = ((W, D), (W, -D)) if s > 0 else ((-W, -D), (-W, D))
            wall(m, a, b, y, y + H, side, color=col, boards=0.24, inner=tint("d8b48a"))
            windows(m, a, b, y, side, frame_c=trim)
    # étage : plancher avec trémie pour l'escalier (fond gauche)
    Y1 = F + H
    for c, s in (((1.15, Y1 - 0.1, 0), (7.5, 0.2, 2 * D - 0.2)), ((-3.75, Y1 - 0.1, 1.95), (2.3, 0.2, 3.9))):
        both(m, "board", c, s, tint(PLANK, 0.75), bevel=0.02)
    stairs(m, (-4.2, F, 0.05), (-4.2, Y1, -3.75 + 0.0), 1.3, color=PLANK) if False else stairs(m, (-3.9, F, -3.6), (-3.9, Y1, 0.1), 1.5, color=PLANK)
    rail(m, [(-2.65, Y1, -3.8), (-2.65, Y1, 0.0)], 1.0, trim)
    # porte battante, bar et bouteilles
    for s in (-1, 1):
        with m.at((s * 0.95, F, D), turn(-s * 35)):
            m.box("board", (-s * 0.42, 1.15, 0), (0.8, 1.0, 0.05), tint("8a4a2c"), bevel=0.012, grain=1)
            with m.details():
                for y in range(6):
                    m.box("board", (-s * 0.42, 0.78 + y * 0.15, 0.03), (0.62, 0.05, 0.03), tint("b06a3c"), rot((1, 0, 0), 30), 0.005)
    both(m, "board", (3.4, F + 0.55, -0.5), (0.8, 1.1, 4.2), tint("7a4328"), bevel=0.03)
    m.box("board", (3.4, F + 1.13, -0.5), (1.0, 0.08, 4.4), tint("a8683e"), bevel=0.03)
    with m.details():
        both(m, "board", (4.7, F + 1.2, -0.5), (0.3, 2.2, 3.4), tint("6a3a24"), bevel=0.02)
        for k in range(3):
            for i in range(13):
                m.lathe("clean", (4.45, F + 0.75 + k * 0.6, -1.95 + i * 0.24), [(0, 0), (0.045, 0), (0.045, 0.18), (0.018, 0.25), (0.018, 0.32), (0, 0.32)], 6, tint(rng.choice(["3f7a3a", "b0602a", "d8c890", "7a2f2a", "5a8fb0"])))
            m.box("board", (4.5, F + 0.72 + k * 0.6, -0.5), (0.24, 0.05, 3.3), PLANK, bevel=0.01)
        for z in (-2, -1, 0, 1):
            m.lathe("board", (2.7, F, z), [(0, 0), (0.17, 0), (0.05, 0.06), (0.05, 0.68), (0.2, 0.72), (0.2, 0.78), (0, 0.78)], 9, tint("8a5030"))
        for i in range(7):
            m.lathe("clean", (3.4 + rng.uniform(-.25, .25), F + 1.17, -2.2 + i * 0.55), [(0, 0), (0.05, 0), (0.055, 0.13), (0, 0.13)], 7, tint("e8c878"))
    for x, z in ((-0.9, 1.9), (0.5, -2.0)):
        m.lathe("board", (x, F, z), [(0, 0), (0.35, 0), (0.08, 0.08), (0.08, 0.72), (0.62, 0.75), (0.62, 0.82), (0, 0.82)], 14, tint("9a6238"))
        m.solid((x, F + 0.4, z), (1.0, 0.82, 1.0))
    # piano à l'étage, lit
    both(m, "board", (4.2, Y1 + 0.65, 1.8), (0.8, 1.3, 1.7), tint("5a3020"), bevel=0.03)
    both(m, "board", (3.0, Y1 + 0.3, -2.6), (2.2, 0.6, 1.3), tint("8a5030"), bevel=0.03)
    m.box("plaster", (3.0, Y1 + 0.66, -2.6), (2.1, 0.16, 1.2), CREAM, bevel=0.05)
    # balcon et auvent
    porch(m, 2 * W + 0.4, D, D + 2.2, F + H - 0.25, col, trim, 5, F)
    both(m, "board", (0, Y1 - 0.1, D + 1.15), (2 * W + 0.4, 0.16, 2.2), tint(PLANK, 0.85), bevel=0.02)
    rail(m, [(-W - 0.1, Y1, D + 0.1), (-W - 0.1, Y1, D + 2.1), (W + 0.1, Y1, D + 2.1), (W + 0.1, Y1, D + 0.1)], 1.0, trim, 1.0)
    front(m, 2 * W + 0.3, F + 2 * H, 1.9, D + 0.05, col, trim, "SALOON", "step")
    r = 1.1
    m.box("roof", (0, F + 2 * H + 0.35, -0.2), (2 * W + 0.4, 0.16, 2 * D + 0.6), tint("b0a090"), rot((1, 0, 0), -4), 0.03)
    m.solid((0, F + 2 * H + 0.35, -0.2), (2 * W + 0.4, 0.16, 2 * D + 0.6), rot((1, 0, 0), -4))
    both(m, "brick", (3.8, F + 2 * H + 1.0, -2.6), (0.8, 2.0, 0.8), bevel=0.03)
    for x in (-2.2, 2.2):
        lantern(m, (x, F + H - 0.7, D + 2.0), 1.3)
    m.points = {"light_in": (0, 2.6, 0), "light_up": (1, Y1 + 2.4, 0), "light_front": (0, 2.6, D + 1.4), "smoke": (3.8, F + 2 * H + 2.1, -2.6)}


def shop(m, col, word, top, awning, stuff):
    W, D, H, F = 3.2, 3.0, 3.1, 0.3
    trim = tint("e8d8b8")
    m.box("stone", (0, -0.45, 0), (2 * W, 1.5, 2 * D), tint("c9a98a"), bevel=0.04)
    m.solid((0, -0.35, 0), (2 * W, 1.3, 2 * D))
    for i in range(26):
        m.box("board", (-W + (i + 0.5) * 6.4 / 26, F - 0.01, 0), (0.236, 0.05, 2 * D - 0.3), tint(PLANK, rng.uniform(0.6, 0.8)), bevel=0.006, grain=2)
    fr = [(-2.05, 1.3, 0.8, 2.1), (0, 1.5, 0, 2.4), (2.05, 1.3, 0.8, 2.1)]
    bk = [(0, 1.5, 0, 2.4)]
    side = [(0.4, 1.0, 1.0, 2.1)]
    inner = tint("d8b48a")
    wall(m, (-W, D), (W, D), F, F + H, fr, color=col, boards=0.22, inner=inner)
    windows(m, (-W, D), (W, D), F, [fr[0], fr[2]], frame_c=trim, bars=(2, 1))
    wall(m, (W, -D), (-W, -D), F, F + H, bk, color=col, boards=0.22, inner=inner)
    for a, b in (((W, D), (W, -D)), ((-W, -D), (-W, D))):
        wall(m, a, b, F, F + H, side, color=col, boards=0.22, inner=inner)
        windows(m, a, b, F, side, frame_c=trim)
    pitched(m, "roof", W, F + H - 0.1, 1.3, 2 * D, 0.25, 0.1, color=tint("b8a898"))
    for z in (-D + 0.1,):
        gable(m, "board", W, F + H - 0.1, 1.28, z, 0.2, tint(col, 0.9))
    porch(m, 2 * W + 0.2, D, D + 1.7, F + 2.75, col, trim, 4, F)
    # auvent de tôle ou de toile rayée
    n = 16
    for i in range(n):
        c = (tint(awning), CREAM)[i % 2] if awning else tint("b8a898", rng.uniform(0.9, 1.05))
        m.box("plaster" if awning else "roof", (-W - 0.1 + (i + 0.5) * (2 * W + 0.2) / n, F + 2.95, D + 0.95), ((2 * W + 0.2) / n, 0.07, 2.05), c, rot((1, 0, 0), 12), 0.01)
    m.solid((0, F + 2.95, D + 0.95), (2 * W + 0.2, 0.1, 2.05), rot((1, 0, 0), 12))
    front(m, 2 * W + 0.1, F + H, 2.2, D + 0.05, col, trim, word, top)
    both(m, "board", (-2.2, F + 0.5, -1.0), (0.7, 1.0, 2.8), tint("7a4a30"), bevel=0.03)
    m.box("board", (-2.2, F + 1.03, -1.0), (0.85, 0.07, 3.0), PLANK, bevel=0.02)
    with m.details():
        for k in range(3):
            m.box("board", (2.95, F + 0.7 + k * 0.6, -1.0), (0.32, 0.05, 2.6), PLANK, bevel=0.01)
            for i in range(9):
                h = rng.uniform(0.16, 0.36)
                m.box("plaster", (2.92, F + 0.73 + k * 0.6 + h / 2, -2.1 + i * 0.27), (0.2, h, 0.2), tint(rng.choice(["a8442e", "3f6b8a", "d8b060", "e8dcc0", "4f7a44"])), turn(rng.uniform(-14, 14)), 0.015)
        window_c = CREAM
    stuff(m, F, D)
    m.points = {"light_in": (0, 2.5, 0), "light_front": (0, 2.5, D + 1.2)}


@model
def shop_general(m):
    def stuff(m, f, d):
        barrel(m, (-2.6, f, d + 0.7), 1.0, PLANK)
        barrel(m, (2.6, f, d + 0.6), 0.95, PLANK)
        crate(m, (1.75, f, d + 0.55), 0.7, turn(12), PLANK)
    shop(m, tint("4f7f86"), "STORE", "arc", "c0392b", stuff)


@model
def shop_bank(m):
    def stuff(m, f, d):
        for s in (-1, 1):
            both(m, "board", (s * 2.2, f + 0.25, d + 0.6), (1.5, 0.5, 0.45), tint("8a5a38"), bevel=0.02)
        with m.at((1.9, f, -2.2)):  # coffre-fort
            both(m, "metal", (0, 0.6, 0), (1.1, 1.2, 0.9), tint("4a5058"), bevel=0.05)
            m.lathe("metal", (0, 0.65, 0.44), [(0, 0), (0.28, 0), (0.28, 0.06), (0.08, 0.1), (0, 0.1)], 14, GOLD, rot((1, 0, 0), 90))
    shop(m, tint("d9c08a"), "BANK", "step", None, stuff)


@model
def shop_sheriff(m):
    def stuff(m, f, d):
        for i in range(7):  # cellule
            m.tube("metal", [(0.2 + i * 0.42, f, -1.2), (0.2 + i * 0.42, f + 3, -1.2)], 0.03, 6, IRON)
        m.solid((1.45, f + 1.5, -1.2), (2.9, 3, 0.08))
        both(m, "board", (-2.3, f + 0.25, d + 0.6), (1.3, 0.5, 0.45), tint("8a5a38"), bevel=0.02)
        star = []
        for i in range(5):  # étoile
            a = math.pi / 2 + i * math.tau / 5
            c, s = math.cos(a), math.sin(a)
            e = math.pi / 5
            prism(m, "metal", [(0, 5.35), (0.16 * math.cos(a - e), 5.35 + 0.16 * math.sin(a - e)), (0.4 * c, 5.35 + 0.4 * s), (0.16 * math.cos(a + e), 5.35 + 0.16 * math.sin(a + e))], d + 0.1, d + 0.18, GOLD)
    shop(m, tint("8a6a50"), "SHERIFF", "peak", None, stuff)


@model
def water_tower(m):
    """Château d'eau : cuve sur pieds et plateforme accessible par une rampe en colimaçon carrée."""
    H = 4.2
    for x in (-1, 1):
        for z in (-1, 1):
            m.beam("board", (x * 1.9, -0.6, z * 1.9), (x * 1.35, H, z * 1.35), 0.24, 0.24, PLANK, up=(1, 0, 0.01), bevel=0.03)
            m.solid((x * 1.62, H / 2 - 0.3, z * 1.62), (0.34, H + 0.6, 0.34))
            m.box("stone", (x * 1.88, -0.1, z * 1.88), (0.6, 0.6, 0.6), tint("c9a98a"), bevel=0.06)
    for y, k in ((1.4, 0), (2.9, 1)):
        q = 1.9 - 0.55 * (y + 0.6) / (H + 0.6)
        for a, b in (((-q, -q), (q, -q)), ((q, -q), (q, q)), ((q, q), (-q, q)), ((-q, q), (-q, -q))):
            m.beam("board", (a[0], y, a[1]), (b[0], y, b[1]), 0.12, 0.16, tint(PLANK, 0.8))
            if k:
                m.beam("board", (a[0] * 1.06, 1.4, a[1] * 1.06), (b[0], y, b[1]), 0.07, 0.1, tint(PLANK, 0.75))
    both(m, "board", (0, H + 0.08, 0), (4.4, 0.16, 4.4), PLANK, bevel=0.02)
    for i in range(18):
        m.box("board", (-2.2 + (i + 0.5) * 4.4 / 18, H + 0.18, 0), (0.235, 0.05, 4.46), tint(PLANK, rng.uniform(0.8, 1.05)), bevel=0.006, grain=2)
    R, T = 1.45, 2.7
    n = 22
    for i in range(n):  # douves
        a = math.tau * i / n
        m.box("board", (math.cos(a) * R, H + 0.2 + T / 2, math.sin(a) * R), (2 * math.pi * R / n * 1.03, T, 0.09), tint("b07a4c", rng.uniform(0.8, 1.05)), turn(90 - math.degrees(a)), 0.012, 1)
    for y in (0.4, 1.0, 1.7, 2.4):
        m.tube("metal", ring(R + 0.06, 22, H + 0.2 + y), 0.035, 5, tint("5a4a44"), closed=True)
    m.lathe("board", (0, H + 0.2, 0), [(0, 0), (R - 0.05, 0), (R - 0.05, T - 0.1), (0, T - 0.1)], 22, tint("6a4a30"))
    m.solid((0, H + 0.2 + T / 2, 0), (2.4, T, 2.4))
    m.solid((0, H + 0.2 + T / 2, 0), (2.4, T, 2.4), turn(45))
    m.lathe("roof", (0, H + 0.1 + T, 0), [(0, 0), (1.85, 0), (1.85, 0.06), (0.08, 1.15), (0, 1.15)], 16, tint("a08878"))
    m.lathe("metal", (0, H + 1.2 + T, 0), [(0, 0), (0.1, 0), (0.03, 0.35), (0, 0.6)], 8, IRON)
    m.tube("metal", [(0, H + 0.6, R), (0, H + 0.6, R + 0.7), (0, H + 0.2, R + 1.0), (0, H - 0.9, R + 1.05)], 0.12, 8, tint("6a5a52"))
    m.points = {"top": (0, H + 0.2, 2.0)}


@model
def windmill(m):
    """Éolienne de pompage : pylône et moyeu ; la roue est windmill_wheel."""
    H = 7.6
    for x in (-1, 1):
        for z in (-1, 1):
            m.beam("board", (x * 1.15, -0.5, z * 1.15), (x * 0.25, H, z * 0.25), 0.14, 0.14, PLANK, up=(1, 0, 0.01))
            m.solid((x * 0.98, 1.0, z * 0.98), (0.26, 3.2, 0.26))
    for i in range(5):
        y0, y1 = 0.4 + i * 1.4, 0.4 + (i + 1) * 1.4
        q0, q1 = (1.15 - 0.9 * (y + 0.5) / (H + 0.5) for y in (y0, y1))
        for a, b in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            m.beam("board", (a[0] * q0, y0, a[1] * q0), (b[0] * q0, y0, b[1] * q0), 0.07, 0.09, tint(PLANK, 0.85))
            m.beam("board", (a[0] * q0, y0, a[1] * q0), (b[0] * q1, y1, b[1] * q1), 0.05, 0.07, tint(PLANK, 0.75))
    m.box("board", (0, H, 0), (0.9, 0.1, 0.9), PLANK)
    m.tube("metal", [(0, H + 0.45, -1.7), (0, H + 0.45, 0.55)], 0.09, 8, IRON)
    m.box("metal", (0, H + 0.28, 0), (0.36, 0.5, 0.6), IRON, bevel=0.05)
    m.box("plaster", (0, H + 0.45, -2.1), (0.04, 0.9, 1.2), RED, bevel=0.01)
    m.lathe("stone", (0, -0.4, 1.9), [(0, 0), (1.0, 0), (1.0, 0.9), (0.84, 0.9), (0.84, 0.55), (0, 0.55)], 16, tint("c9a98a"))
    m.lathe("clean", (0, 0.1, 1.9), [(0, 0), (0.85, 0), (0.85, 0.22), (0, 0.22)], 16, tint("4aa0b0"))
    m.solid((0, 0.05, 1.9), (1.8, 0.9, 1.8))
    m.points = {"spin": (0, H + 0.45, 0.62)}


@model
def windmill_wheel(m):
    a90 = rot((1, 0, 0), 90)
    m.lathe("metal", (0, 0, -0.08), [(0, 0), (0.18, 0), (0.18, 0.16), (0, 0.2)], 10, IRON, a90)
    for i in range(14):
        a = math.degrees(math.tau * i / 14)
        with m.at((0, 0, 0), rot((0, 0, 1), a)):
            m.box("metal", (0, 1.05, 0), (0.42, 1.25, 0.025), tint("d8d4cc" if i % 2 else "c0503c"), rot(Y_, 24), 0.008)
    for r in (0.55, 1.35):
        m.tube("metal", [v3(math.cos(math.tau * i / 28) * r, math.sin(math.tau * i / 28) * r, 0) for i in range(28)], 0.025, 5, IRON, closed=True, up=(0, 0, 1))


Y_ = (0, 1, 0)


def wheel(m, c, r, w=0.12, spokes=10, color=PLANK, axis=2):
    base = None if axis == 2 else turn(90)
    with m.at(c, base):
        for s in range(2):
            pass
        pts = [v3(math.cos(math.tau * i / 20) * r, math.sin(math.tau * i / 20) * r, 0) for i in range(20)]
        for i in range(20):
            p, q = pts[i], pts[(i + 1) % 20]
            m.beam("board", p, q, w, 0.12, color, up=unit_(p + q), bevel=0.008)
        m.lathe("board", (0, 0, -w * 0.9), [(0, 0), (0.13, 0), (0.16, w * 0.9), (0.13, w * 1.8), (0, w * 1.8)], 10, tint(color, 0.8), rot((1, 0, 0), 90))
        for i in range(spokes):
            a = math.tau * i / spokes
            d = v3(math.cos(a), math.sin(a), 0)
            m.beam("board", d * 0.1, d * (r - 0.03), 0.05, 0.05, tint(color, 0.9), up=(0, 0, 1), bevel=0.008)


def unit_(a):
    return a / np.linalg.norm(a)


@model
def wagon(m):
    """Chariot bâché, le long de X : couvert solide, on peut monter dedans."""
    for x in (-1.35, 1.35):
        for z in (-0.95, 0.95):
            wheel(m, (x, 0.62 if x > 0 else 0.72, z), 0.62 if x > 0 else 0.72)
        m.tube("board", [(x, 0.68, -1.0), (x, 0.68, 1.0)], 0.06, 7, tint(PLANK, 0.7))
    both(m, "board", (0, 0.98, 0), (4.0, 0.14, 1.6), PLANK, bevel=0.02)
    for s in (-1, 1):
        for y in (1.18, 1.44):
            m.box("board", (0, y, s * 0.82), (4.1, 0.24, 0.07), tint("5a86a0", rng.uniform(0.85, 1.0)), rot((1, 0, 0), s * 8), 0.012)
        m.solid((0, 1.3, s * 0.82), (4.1, 0.6, 0.1))
        m.box("board", (s * 2.0, 1.25, 0), (0.08, 0.42, 1.6), tint("5a86a0", 0.8), bevel=0.012)
    n, k = 10, 12
    rows_o, rows_i = [], []

    def cover(u, v):
        x = (u - 0.5) * 3.8
        a = math.pi * v
        sag = 0.05 * abs(math.sin(u * math.pi * 4))
        r = 1.0 - sag + (0.06 if u in (0, 1) else 0)
        o = v3(x * (1 + 0.1 * math.sin(a)), 1.5 + math.sin(a) ** 0.75 * 1.35 * r, -math.cos(a) * 0.92 * r)
        d = unit_(v3(0, math.sin(a) + 0.05, -math.cos(a)))
        return o - d * 0.05, o
    m.sheet("plaster", n * 2, k, cover, tint("f0e4cc"))
    m.solid((0, 2.86, 0), (3.8, 0.1, 1.0))
    for s in (-1, 1):
        m.solid((0, 2.2, s * 0.86), (3.8, 1.3, 0.1))
        with m.details():
            for i in range(3):
                x = -1.6 + i * 1.6
                m.tube("board", [(x, 1.5 + math.sin(math.pi * j / 10) ** 0.75 * 1.22, -math.cos(math.pi * j / 10) * 0.85) for j in range(11)], 0.03, 5, PLANK)
    m.beam("board", (2.0, 0.7, 0), (4.4, 0.5, 0), 0.1, 0.12, tint(PLANK, 0.9))
    m.beam("board", (4.1, 0.55, -0.9), (4.1, 0.55, 0.9), 0.08, 0.1, tint(PLANK, 0.9))
    barrel(m, (-1.4, 1.05, 0.35), 0.8, PLANK)
    crate(m, (-0.5, 1.05, -0.35), 0.6, turn(8), PLANK)


@model
def mine_entrance(m):
    """Entrée de mine : portique de bois dans un éperon rocheux, tunnel traversable de 9 m."""
    W, H, L = 1.6, 2.7, 4.5
    red = tint((1.25, 0.72, 0.52))
    for s in (-1, 1):  # massif rocheux de part et d'autre et au-dessus
        rings = []
        for i in range(7):
            k = i / 6
            q = []
            for j in range(16):
                a = math.tau * j / 16
                n = 1 + 0.16 * fbm(math.cos(a) * 1.7, k * 2.2, math.sin(a) * 1.7, s)
                taper = 1 - 0.35 * k * k
                q.append((s * 3.7 + math.cos(a) * 2.1 * n * taper, -0.8 + k * 5.0, math.sin(a) * 4.9 * n * taper))
            rings.append(q)
        for q in rings:  # la face du tunnel reste droite
            for j, p in enumerate(q):
                if s * p[0] < W + 0.12:
                    q[j] = (s * (W + 0.12), p[1], p[2])
        m.skin("rock", rings, red)
        m.solid((s * 3.65, 1.4, 0), (4.0, 4.6, 8.0))
    rings = []
    for i in range(6):
        k = i / 5
        q = []
        for j in range(18):
            a = math.tau * j / 18
            n = 1 + 0.15 * fbm(math.cos(a) * 1.7, k * 2.2 + 5, math.sin(a) * 1.7, 3)
            taper = 1 - 0.55 * k * k
            q.append((math.cos(a) * 3.4 * n * taper, H + 0.12 + k * 2.6, math.sin(a) * 4.5 * n * taper))
        rings.append(q)
    m.skin("rock", rings, red)
    m.solid((0, H + 1.1, 0), (6.0, 1.9, 7.4))
    m.solid((0, -0.45, 0), (2 * W + 0.4, 0.9, 2 * L + 0.2))
    m.box("dirt", (0, -0.45, 0), (2 * W + 0.4, 0.9, 2 * L + 0.2), bevel=0.03)
    for i in range(6):  # étais
        z = -L + i * 2 * L / 5
        for s in (-1, 1):
            both(m, "board", (s * (W - 0.12), H / 2, z), (0.26, H, 0.26), tint(PLANK, 0.85), bevel=0.03, grain=1)
            m.beam("board", (s * (W - 0.15), H - 0.7, z), (s * (W - 0.75), H - 0.1, z), 0.14, 0.14, tint(PLANK, 0.75))
        m.box("board", (0, H + 0.02, z), (2 * W + 0.7, 0.3, 0.32), tint(PLANK, 0.95), bevel=0.03)
    for i in range(9):
        m.box("board", (-W + 0.2 + i * 0.36, H + 0.12, 0), (0.33, 0.06, 2 * L), tint(PLANK, rng.uniform(0.5, 0.65)), bevel=0.008, grain=2)
    for s in (-1, 1):
        m.box("metal", (s * 0.45, 0.1, 0), (0.06, 0.1, 2 * L + 3), IRON, bevel=0.008)
        with m.at((0, H + 0.62, s * (L + 0.12)), turn(0 if s > 0 else 180)):
            m.box("board", (0, 0, 0), (2.3, 0.7, 0.08), tint(PLANK, 0.7), rot((0, 0, 1), -3), 0.015)
            text(m, "GOLD", (0, 0, 0.06), 0.42, GOLD, r=rot((0, 0, 1), -3))
        lantern(m, (0.9, H - 0.45, s * (L - 0.1)), 1.3)
        lantern(m, (-0.8, H - 0.4, s * 1.5), 1.3)
    for i in range(18):
        m.box("board", (0, 0.03, -L - 1.3 + i * 0.68), (1.4, 0.08, 0.2), tint(PLANK, 0.6), bevel=0.015)
    m.points = {"light_a": (0, 2.1, 2.6), "light_b": (0, 2.1, -2.6)}


@model
def mine_cart(m):
    with m.at((0, 0.1, 0)):
        for x in (-0.45, 0.45):
            for z in (-0.5, 0.5):
                m.lathe("metal", (x + (0.05 if x > 0 else -0.05), 0.2, z), [(0, -0.04), (0.2, -0.04), (0.2, 0.04), (0, 0.04)], 12, IRON, rot((0, 0, 1), 90))
        m.box("metal", (0, 0.36, 0), (0.8, 0.14, 1.5), IRON)
        prism(m, "metal", [(-0.5, 0.42), (0.5, 0.42), (0.68, 1.15), (-0.68, 1.15)], -0.85, 0.85, tint("7a6a60"))
        for z in (-0.86, 0.86):
            m.box("metal", (0, 1.13, z), (1.46, 0.1, 0.08), tint("9a5038"), bevel=0.015)
        for x in (-0.7, 0.7):
            m.box("metal", (x, 1.13, 0), (0.08, 0.1, 1.76), tint("9a5038"), bevel=0.015)
        m.mound((0, 1.1, 0), 0.58, 0.34, 0.74, 3, 4, 14, "rock", tint((1.6, 1.25, 0.45)), under=0.1)
        for i in range(9):
            a = i * 2.4
            m.lathe("clean", (math.cos(a) * 0.32, 1.32 - 0.02 * i, math.sin(a) * 0.45), [(0, -0.1), (0.1, 0), (0, 0.1)], 5, GOLD)
    m.solid((0, 0.65, 0), (1.35, 1.3, 1.7))


@model
def locomotive(m):
    """Locomotive à vapeur, le long de X, 8 m."""
    blk, red, brs = tint("2c3038"), tint("b02a24"), tint("e0a83c")
    a90 = rot((0, 0, 1), -90)
    m.lathe("metal", (-1.4, 1.75, 0), [(0, 0), (0.78, 0), (0.78, 4.0), (0, 4.0)], 20, blk, a90)
    m.lathe("metal", (2.55, 1.75, 0), [(0, 0), (0.86, 0), (0.86, 0.9), (0.72, 1.0), (0, 1.02)], 20, tint("3a3f49"), a90)
    m.lathe("metal", (3.54, 1.75, 0), [(0, 0), (0.3, 0), (0.26, 0.06), (0, 0.1)], 14, brs, a90)
    for x in (-0.8, 0.4, 1.6, 2.55):
        m.tube("metal", [v3(x, 1.75 + math.cos(math.tau * i / 20) * 0.8, math.sin(math.tau * i / 20) * 0.8) for i in range(20)], 0.035, 5, brs, closed=True, up=(1, 0, 0))
    m.lathe("metal", (2.95, 2.5, 0), [(0, 0), (0.2, 0), (0.18, 0.7), (0.46, 1.25), (0.42, 1.42), (0.2, 1.5), (0, 1.5)], 14, blk)
    m.tube("metal", ring(0.45, 14, 3.78) if False else [p + v3(2.95, 0, 0) for p in ring(0.46, 14, 3.76)], 0.04, 5, brs, closed=True)
    m.lathe("metal", (1.3, 2.45, 0), [(0, 0), (0.34, 0), (0.34, 0.3), (0.2, 0.55), (0, 0.6)], 14, brs)
    m.lathe("metal", (0.1, 2.45, 0), [(0, 0), (0.28, 0), (0.28, 0.28), (0, 0.42)], 14, red)
    # cabine
    for z in (-1, 1):
        both(m, "metal", (-2.35, 1.65, z * 1.08), (1.9, 1.1, 0.08), red, bevel=0.02)
        for x in (-3.25, -1.45):
            m.box("metal", (x, 2.65, z * 1.08), (0.1, 1.0, 0.1), red, bevel=0.015)
        m.box("metal", (-2.35, 2.16, z * 1.1), (2.0, 0.08, 0.14), brs, bevel=0.015)
    both(m, "metal", (-2.35, 3.2, 0), (2.5, 0.12, 2.5), blk, bevel=0.04)
    both(m, "metal", (-1.42, 1.65, 0), (0.1, 1.1, 2.1), red, bevel=0.02)
    # châssis, marchepied, chasse-buffles, roues
    both(m, "metal", (0, 0.92, 0), (7.0, 0.24, 1.9), blk, bevel=0.03)
    m.solid((1.1, 1.8, 0), (4.9, 1.6, 1.5))
    m.solid((2.95, 3.3, 0), (0.6, 1.4, 0.6))
    for i in range(9):
        z = -1.0 + i * 0.25
        m.beam("metal", (3.4, 0.95, z * 0.7), (4.6, 0.12, z), 0.07, 0.1, red, bevel=0.01)
    m.box("metal", (4.6, 0.12, 0), (0.12, 0.12, 2.15), red, bevel=0.02)
    m.solid((4.0, 0.5, 0), (1.3, 0.9, 1.9))
    for z in (-1, 1):
        for x, r in ((-2.1, 0.68), (-0.55, 0.68), (1.0, 0.68), (2.4, 0.42), (3.2, 0.42)):
            w = rot((1, 0, 0), 90 * z)
            with m.at((x, r + 0.02, z * 0.82), w):
                m.lathe("metal", (0, 0, 0), [(0, 0.02), (r * 0.8, 0.02), (r * 0.8, 0), (r, 0), (r, 0.14), (r * 0.8, 0.14), (r * 0.8, 0.09), (0, 0.09)], 18, red)
                m.lathe("metal", (0, 0.06, 0), [(0, 0), (0.12, 0), (0.12, 0.14), (0, 0.14)], 9, brs)
        m.box("metal", (-0.55, 0.52, z * 1.06), (3.3, 0.12, 0.06), tint("c8ccd4"), bevel=0.012)
        m.tube("metal", [(0.6, 0.62, z * 1.02), (2.0, 0.62, z * 1.02)], 0.05, 6, tint("c8ccd4"))
        m.box("metal", (2.35, 0.75, z * 1.0), (0.9, 0.42, 0.4), blk, bevel=0.06)
    m.solid((-0.4, 0.55, 0), (6.6, 0.7, 2.2))
    m.lathe("metal", (3.0, 2.78, 0), [(0, 0), (0.0, 0)], 3, blk) if False else None
    m.box("metal", (3.35, 2.72, 0), (0.3, 0.34, 0.34), blk, bevel=0.04)
    m.lathe("glow", (3.5, 2.72, 0), [(0, 0), (0.13, 0), (0.1, 0.05), (0, 0.06)], 12, tint((1.0, 0.8, 0.5)), a90)
    m.points = {"smoke": (2.95, 4.1, 0), "light_lamp": (4.4, 2.7, 0)}


@model
def rail_car(m):
    """Wagon plat bâché de caisses, le long de X : couvert mi-haut traversable en sautant."""
    both(m, "metal", (0, 0.92, 0), (6.4, 0.24, 2.1), tint("3a3f49"), bevel=0.03)
    m.solid((0, 0.5, 0), (6.0, 0.8, 1.9))
    for i in range(26):
        m.box("board", (-3.15 + i * 0.252, 1.07, 0), (0.24, 0.07, 2.3), tint(PLANK, rng.uniform(0.75, 1.0)), bevel=0.008, grain=2)
    for x in (-2.3, 2.3):
        for z in (-1, 1):
            for dx in (-0.45, 0.45):
                with m.at((x + dx, 0.44, z * 0.82), rot((1, 0, 0), 90 * z)):
                    m.lathe("metal", (0, 0, 0), [(0, 0), (0.42, 0), (0.42, 0.12), (0, 0.1)], 16, tint("8a3a30"))
            m.box("metal", (x, 0.55, z * 0.98), (1.5, 0.2, 0.08), tint("3a3f49"), bevel=0.02)
    crate(m, (-2.3, 1.1, -0.2), 1.25, turn(4), PLANK)
    crate(m, (-0.7, 1.1, 0.35), 1.0, turn(-9), tint(PLANK, 0.9))
    crate(m, (-2.2, 2.35, -0.1), 0.8, turn(20), tint(PLANK, 1.05))
    barrel(m, (1.0, 1.1, -0.5), 1.1, PLANK)
    barrel(m, (1.8, 1.1, 0.4), 1.1, tint("a85a44"))
    barrel(m, (2.6, 1.1, -0.4), 1.1, PLANK)


@model
def rail_track(m):
    """8 m de voie ferrée le long de X, à mettre bout à bout sur un sol plat."""
    for i in range(12):
        m.box("wood", (-3.67 + i * 0.667, 0.04, rng.uniform(-0.05, 0.05)), (0.24, 0.2, 2.4), tint(PLANK, rng.uniform(0.6, 0.85)), bevel=0.02, grain=2)
    for z in (-0.82, 0.82):
        m.box("metal", (0, 0.2, z), (8.0, 0.14, 0.09), tint("6d5a50"), bevel=0.015)


if __name__ == "__main__":
    main()
