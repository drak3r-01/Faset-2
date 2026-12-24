"""Noël et neige : maisons à colombages, grand chalet, étals, traîneau, pain d'épices, château, brise-glace."""
import math

import numpy as np

from forge import fbm, frame, rng, rot, tint, v3
from pieces import (BLUE, CREAM, DARK, GOLD, GREEN, IRON, RED, WARM, barrel, both, crate, gable, lantern, main, model, pitched, prism,
                    rail, ring, stairs, text, turn, wall, window, windows)
from roofing import gable_roof

OAK, PINE_ = tint("8a5f42"), tint("c89868")


def snow_cap(m, c, w, d, h=0.14, seed=1):
    m.mound(c, w / 2, h, d / 2, seed, 3, 14, under=0.03)


def garland(m, a, b, sag=0.25, n=16):
    """Branche de sapin et ampoules."""
    cols = ("ff4030", "ffd040", "40e060", "40a0ff")
    a, b = v3(*a), v3(*b)
    pts = [a + (b - a) * i / n - v3(0, math.sin(math.pi * i / n) * sag, 0) for i in range(n + 1)]
    with m.details():
        m.tube("leaf", pts, 0.055, 5, tint("2f6b40"))
        for i in range(1, n):
            m.box("glow", pts[i] - v3(0, 0.06, 0), (0.07, 0.09, 0.07), tint(cols[i % 4], 0.6), bevel=0.002)


def timber(m, w, y0, y1, z, holes, color, side=1):
    """Colombages sur un mur vu de face : poteaux, sablières et écharpes."""
    zz = z + side * 0.03
    for y in (y0 + 0.09, y1 - 0.09):
        m.box("board", (0, y, zz), (w, 0.2, 0.12), color, bevel=0.012)
    xs = sorted({-w / 2 + 0.1, w / 2 - 0.1} | {c + s * (hw / 2 + 0.12) for c, hw, *_ in holes for s in (-1, 1)})
    for x in xs:
        m.box("board", (x, (y0 + y1) / 2, zz), (0.18, y1 - y0, 0.12), color, bevel=0.012, grain=1)
    for a, b in zip(xs, xs[1:]):
        mid = (a + b) / 2
        if any(abs(c - mid) < hw / 2 for c, hw, *_ in holes):
            continue
        if b - a > 0.55:
            f = 1 if mid < 0 else -1
            m.beam("board", (mid - f * (b - a) / 2, y0 + 0.2, zz), (mid + f * (b - a) / 2, y1 - 0.2, zz), 0.1, 0.15, color, bevel=0.01)


def townhouse(m, plaster, shutter, sign):
    """Maison à colombages, 7 x 6,4 m : rez-de-chaussée traversable, étage en encorbellement, escalier, balcon."""
    W, D, F, H1, H2 = 3.4, 3.1, 0.25, 2.9, 2.7
    O = 0.35
    m.box("stone", (0, -0.6, 0), (2 * W + 0.3, 1.7, 2 * D + 0.3), bevel=0.05)
    m.solid((0, -0.6, 0), (2 * W + 0.3, 1.7, 2 * D + 0.3))
    for i in range(24):
        m.box("board", (-W + (i + 0.5) * 2 * W / 24, F, 0), (2 * W / 24 - 0.012, 0.06, 2 * D - 0.3), tint(PINE_, rng.uniform(0.7, 0.9)), bevel=0.006, grain=2)
    fr = [(-2.15, 1.1, 0.85, 2.15), (0, 1.8, 0, 2.35), (2.15, 1.1, 0.85, 2.15)]
    side = [(1.2, 1.0, 0.95, 2.15)]
    Y1 = F + H1
    up_f = [(-2.3, 0.9, 0.75, 1.95), (0, 1.3, 0, 2.15), (2.3, 0.9, 0.75, 1.95)]
    up_b = [(-1.6, 1.0, 0.75, 1.95), (1.6, 1.0, 0.75, 1.95)]
    for (w, d, y, h, f, b, s) in ((W, D, F, H1, fr, fr, side), (W + 0.02, D + O, Y1, H2, up_f, up_b, [(-1.4, 0.95, 0.75, 1.95), (1.4, 0.95, 0.75, 1.95)])):
        mat, col = ("stone", (1, 1, 1)) if y == F else ("plaster", plaster)
        for a, e, q in (((-w, d), (w, d), f), ((w, -d), (-w, -d), b), ((w, d), (w, -d), s), ((-w, -d), (-w, d), s)):
            wall(m, a, e, y, y + h, q, mat, col, 0.22)
            glass = [k for k in q if k[2] > 0]
            windows(m, a, e, y, glass, frame_c=CREAM if y > F else tint(OAK, 1.1), depth=0.34)
            l = 2 * w if a[1] == e[1] else 2 * d
            with m.at(((a[0] + e[0]) / 2, 0, (a[1] + e[1]) / 2), frame(v3(e[0] - a[0], 0, e[1] - a[1]))):
                if y > F:
                    timber(m, l + 0.12, y, y + h, 0.11, q, OAK)
                for c, ww, lo, hi in glass:
                    snow_cap(m, (c, y + lo + 0.0, 0.17), ww * 0.95, 0.2, 0.08, c)
                    for sx in (-1, 1):
                        with m.at((c + sx * (ww / 2 + 0.3), y + (lo + hi) / 2, 0.17), turn(-sx * 8)):
                            m.box("board", (0, 0, 0), (0.4, hi - lo + 0.08, 0.045), shutter, bevel=0.012, grain=1)
                            with m.details():
                                for yy in (-0.36, 0.36):
                                    m.box("board", (0, yy, 0.03), (0.36, 0.08, 0.03), CREAM, bevel=0.006)
    # étage : plancher et trémie, solives apparentes
    for c, s in (((0.75, Y1 - 0.09, 0), (2 * W - 1.7, 0.18, 2 * (D + O))), ((-W + 0.75, Y1 - 0.09, 2.2), (1.5, 0.18, 2.5)), ((-W + 0.75, Y1 - 0.09, -3.1), (1.5, 0.18, 0.7))):
        both(m, "board", c, s, tint(PINE_, 0.75), bevel=0.015, grain=2)
    for i in range(7):
        m.box("board", (-3.0 + i * 1.0, Y1 - 0.26, 0), (0.16, 0.18, 2 * (D + O) + 0.24), OAK, bevel=0.015) if i else None
    stairs(m, (-W + 0.75, F, -2.55), (-W + 0.75, Y1, 0.95), 1.15, color=PINE_)
    rail(m, [(-W + 1.55, Y1, -2.7), (-W + 1.55, Y1, 0.85)], 0.9, OAK, 1.2)
    # balcon
    both(m, "board", (0, Y1 - 0.08, D + O + 0.75), (3.4, 0.16, 1.5), PINE_, bevel=0.02)
    rail(m, [(-1.65, Y1, D + O + 0.1), (-1.65, Y1, D + O + 1.42), (1.65, Y1, D + O + 1.42), (1.65, Y1, D + O + 0.1)], 0.9, OAK, 0.8)
    for x in (-1.4, 1.4):
        m.beam("board", (x, Y1 - 0.9, D + 0.1), (x, Y1 - 0.12, D + O + 1.2), 0.14, 0.16, OAK)
    garland(m, (-1.65, Y1 + 0.9, D + O + 1.47), (1.65, Y1 + 0.9, D + O + 1.47), 0.3)
    snow_cap(m, (-1.0, Y1 + 0.02, D + O + 1.2), 1.0, 0.4, 0.1, 3)
    # pignons et toit
    slope = 1.02
    apex = Y1 + H2 + (W + 0.3) * slope + 0.1
    for z in (-1, 1):
        gable(m, "plaster", W + 0.1, Y1 + H2, (W + 0.1) * slope, z * (D + O), 0.2, plaster)
        with m.at((0, 0, z * (D + O + 0.11 * 1)), turn(0 if z > 0 else 180)):
            zz = 0.03
            for x in (-1.7, 0, 1.7):
                h = (W + 0.1 - abs(x)) * slope - 0.1
                if x or True:
                    m.box("board", (x, Y1 + H2 + h / 2, zz), (0.17, h, 0.1), OAK, bevel=0.012, grain=1)
            m.box("board", (0, Y1 + H2 + 1.55, zz), (3.7, 0.17, 0.1), OAK, bevel=0.012)
            with m.at((0.85, Y1 + H2 + 0.8, 0.02)):
                window(m, 0.7, 0.8, OAK, depth=0.2, back=False)
            with m.at((-0.85, Y1 + H2 + 0.8, 0.02)):
                window(m, 0.7, 0.8, OAK, depth=0.2, back=False)
    gable_roof(m, apex, slope, W + 0.75, D + O + 0.55, 0.9)
    both(m, "brick", (1.9, apex - 0.4, -1.4), (0.8, 2.6, 0.8), bevel=0.03)
    m.box("brick", (1.9, apex + 0.9, -1.4), (0.96, 0.2, 0.96), bevel=0.03)
    snow_cap(m, (1.9, apex + 0.98, -1.4), 0.9, 0.9, 0.2, 5)
    # intérieur : comptoir, étagères, tapis
    both(m, "board", (1.9, F + 0.5, 0.0), (0.7, 1.0, 2.6), tint(shutter, 0.9), bevel=0.03)
    m.box("board", (1.9, F + 1.04, 0.0), (0.86, 0.08, 2.8), PINE_, bevel=0.025)
    with m.details():
        for k in range(3):
            m.box("board", (3.1, F + 0.7 + k * 0.6, -0.9), (0.3, 0.05, 2.2), PINE_, bevel=0.01)
            for i in range(7):
                h = rng.uniform(0.16, 0.34)
                m.box("plaster", (3.08, F + 0.73 + k * 0.6 + h / 2, -1.8 + i * 0.3), (0.2, h, 0.2), rng.choice([RED, GREEN, GOLD, CREAM, BLUE]), turn(rng.uniform(-14, 14)), 0.02)
        for w, h, c in ((1.5, 0.05, shutter), (1.2, 0.06, CREAM)):
            m.box("plaster", (0, F + 0.01 + h / 2, 0), (w, h, w * 2.2), c, bevel=0.003)
    both(m, "board", (2.3, Y1 + 0.3, -1.8), (1.6, 0.6, 2.2), OAK, bevel=0.03)
    m.box("plaster", (2.3, Y1 + 0.66, -1.8), (1.5, 0.18, 2.1), shutter, bevel=0.06)
    # enseigne et entrée
    m.tube("metal", [(-1.1, F + 2.6, D + 0.1), (-1.1, F + 2.6, D + 1.0)], 0.03, 6, IRON)
    m.box("board", (-1.1, F + 2.2, D + 0.62), (0.07, 0.6, 0.7), shutter, bevel=0.03)
    sign(m, (-1.1, F + 2.2, D + 0.62))
    for x in (-1.15, 1.15):
        lantern(m, (x, F + 1.9, D + 0.3), 1.1)
    for s in (-1, 1):
        both(m, "stone", (0, -0.55, s * (D + 0.55)), (2.6, 1.35, 0.9), bevel=0.05)
        for x, k in ((-2.6, 1.0), (2.7, 0.8)):
            m.mound((x, -0.05, s * (D + 0.4)), 0.8, 0.32 * k, 0.45 * k, x + s, 3, 10, under=0.6)
    m.points = {"light_in": (0, 2.4, 0), "light_up": (0.8, Y1 + 2.0, 0), "light_front": (0, 2.5, D + 1.3), "smoke": (1.9, apex + 1.2, -1.4)}


@model
def townhouse_red(m):
    def sign(m, c):
        for s in (-1, 1):  # bretzel
            m.tube("clean", [v3(*c) + v3(s * 0.06, math.sin(math.tau * i / 14) * 0.17, math.sin(2 * math.tau * i / 14) * 0.2) for i in range(14)], 0.035, 6, tint("d08a3a"), closed=True, up=(1, 0, 0))
    townhouse(m, tint("f4e2c4"), RED, sign)


@model
def townhouse_green(m):
    def sign(m, c):
        m.lathe("clean", v3(*c) - v3(0, 0.18, 0), [(0, 0), (0.13, 0), (0.15, 0.3), (0, 0.3)], 10, CREAM)
        m.tube("clean", [v3(*c) + v3(0, 0.08, 0.13), v3(*c) + v3(0, 0.06, 0.25), v3(*c) + v3(0, -0.1, 0.13)], 0.02, 5, CREAM)
    townhouse(m, tint("e9b890"), GREEN, sign)


@model
def townhouse_blue(m):
    def sign(m, c):
        for s in (-1, 1):
            m.box("clean", v3(*c) + v3(s * 0.05, 0, 0), (0.04, 0.3, 0.34), RED, bevel=0.01)
            m.box("clean", v3(*c) + v3(s * 0.06, 0, 0), (0.04, 0.31, 0.07), GOLD, bevel=0.01)
    townhouse(m, tint("b8d0dc"), tint("35608c"), sign)


@model
def lodge(m):
    """Grand chalet-hôtel, 13 x 9 m : hall traversable, double escalier, étage à galerie, terrasse sur toute la façade."""
    W, D, F, H = 6.2, 4.3, 0.3, 3.1
    m.box("stone", (0, -0.7, 0), (2 * W + 0.4, 2.0, 2 * D + 0.4), bevel=0.06)
    m.solid((0, -0.7, 0), (2 * W + 0.4, 2.0, 2 * D + 0.4))
    for i in range(44):
        m.box("board", (-W + (i + 0.5) * 2 * W / 44, F, 0), (2 * W / 44 - 0.012, 0.06, 2 * D - 0.3), tint(PINE_, rng.uniform(0.72, 0.92)), bevel=0.006, grain=2)
    fr = [(-4.4, 2.0, 0.6, 2.4), (0, 2.4, 0, 2.6), (4.4, 2.0, 0.6, 2.4)]
    sd = [(0, 1.7, 0, 2.4)]
    Y1 = F + H
    uf = [(-4.6, 1.4, 0.7, 2.2), (-1.6, 1.4, 0, 2.3), (1.6, 1.4, 0, 2.3), (4.6, 1.4, 0.7, 2.2)]
    us = [(-2.4, 1.1, 0.8, 2.0), (2.4, 1.1, 0.8, 2.0)]
    for y, mat, col, f, s, bd in ((F, "stone", (1, 1, 1), fr, sd, 0.0), (Y1, "board", tint("a8703f"), uf, us, 0.26)):
        for a, e, q in (((-W, D), (W, D), f), ((W, -D), (-W, -D), f, ), ((W, D), (W, -D), s), ((-W, -D), (-W, D), s)):
            wall(m, a, e, y, y + H, q, mat, col, 0.26, bd, PINE_)
            windows(m, a, e, y, [k for k in q if k[2] > 0], frame_c=CREAM, bars=(2, 1), depth=0.36)
    # étage : grand vide central bordé d'une galerie
    for c, s in (((-4.45, Y1 - 0.1, 0), (3.3, 0.2, 2 * D - 0.1)), ((4.45, Y1 - 0.1, 0), (3.3, 0.2, 2 * D - 0.1)), ((0, Y1 - 0.1, 3.2), (5.7, 0.2, 2.0)), ((0, Y1 - 0.1, -3.2), (5.7, 0.2, 2.0))):
        both(m, "board", c, s, tint(PINE_, 0.72), bevel=0.02)
    for s in (-1, 1):
        rail(m, [(-2.8, Y1, s * 2.2), (2.8, Y1, s * 2.2)], 0.95, OAK, 1.0)
        rail(m, [(s * 2.8, Y1, s * -2.2), (s * 2.8, Y1, s * 0.6)], 0.95, OAK, 1.0)
        stairs(m, (-s * 1.2, F, s * 1.4), (s * 2.85, Y1, s * 1.4), 1.3, color=PINE_)
        for x in (-2.85, 2.85):
            both(m, "board", (x, (F + Y1) / 2, s * 2.2), (0.28, H, 0.28), OAK, bevel=0.03, grain=1)
    # terrasses
    for s in (-1, 1):
        both(m, "board", (0, Y1 - 0.1, s * (D + 1.1)), (2 * W + 0.6, 0.2, 2.2), PINE_, bevel=0.02)
        rail(m, [(-W - 0.25, Y1, s * (D + 0.1)), (-W - 0.25, Y1, s * (D + 2.1)), (W + 0.25, Y1, s * (D + 2.1)), (W + 0.25, Y1, s * (D + 0.1))], 0.95, OAK, 1.1)
        for x in (-W, -2.2, 2.2, W):
            both(m, "board", (x, Y1 / 2 - 0.5, s * (D + 2.0)), (0.26, Y1 + 0.8, 0.26), OAK, bevel=0.03, grain=1)
            m.beam("board", (x, Y1 - 0.9, s * (D + 2.0)), (x, Y1 - 0.15, s * (D + 1.2)), 0.14, 0.14, OAK)
        garland(m, (-W, Y1 + 0.95, s * (D + 2.15)), (0, Y1 + 0.95, s * (D + 2.15)), 0.35, 22)
        garland(m, (0, Y1 + 0.95, s * (D + 2.15)), (W, Y1 + 0.95, s * (D + 2.15)), 0.35, 22)
        both(m, "stone", (0, -0.55, s * (D + 0.75)), (4.0, 1.4, 1.2), bevel=0.05)
        for x in (-4.4, 4.0):
            snow_cap(m, (x, Y1, s * (D + 1.8)), 1.8, 0.6, 0.16, x)
        with m.at((0, F + 2.86, s * (D + 0.16)), turn(0 if s > 0 else 180)):
            m.box("board", (0, 0, 0), (3.4, 0.5, 0.1), OAK, bevel=0.03)
            text(m, "LODGE", (0, 0, 0.07), 0.32, GOLD)
    slope = 0.62
    with m.at((0, 0, 0), turn(90)):  # faîte le long de X
        apex = Y1 + H + (D + 0.3) * slope + 0.12
        for z in (-1, 1):
            gable(m, "board", D + 0.12, Y1 + H, (D + 0.12) * slope, z * W, 0.24, tint("a8703f"))
            with m.at((0, Y1 + H + 1.05, z * (W + 0.13)), turn(0 if z > 0 else 180)):
                window(m, 1.3, 0.8, CREAM, bars=(2, 0), depth=0.2, back=False)
        gable_roof(m, apex, slope, D + 1.6, W + 0.8, 1.2)
    # cheminée monumentale au centre du hall
    both(m, "stone", (0, F + 0.35, 0), (1.9, 0.7, 1.3), bevel=0.05)
    for x in (-0.75, 0.75):
        both(m, "stone", (x, F + 1.2, 0), (0.4, 1.1, 1.2), bevel=0.05)
    both(m, "stone", (0, F + 4.6, 0), (1.9, 5.8, 1.2), bevel=0.06)
    both(m, "stone", (0, apex + 0.6, 0), (1.5, 2.2, 1.0), bevel=0.06)
    snow_cap(m, (0, apex + 1.68, 0), 1.5, 1.0, 0.24, 4)
    m.box("glow", (0, F + 0.74, 0), (0.9, 0.06, 0.7), (0.95, 0.28, 0.06), bevel=0.01)
    with m.details():
        for i in range(9):
            m.lathe("glow", (rng.uniform(-.3, .3), F + 0.75, rng.uniform(-.2, .2)), [(0, 0), (0.09, 0.1), (0.04, 0.4), (0, rng.uniform(0.4, 0.8))], 5, (1.0, rng.uniform(0.4, 0.66), 0.12))
    for x in (-4.6, 4.6):  # canapés, tapis
        both(m, "plaster", (x, F + 0.35, 0), (1.0, 0.6, 2.4), RED, bevel=0.1)
        both(m, "plaster", (x + math.copysign(0.45, x), F + 0.75, 0), (0.3, 0.9, 2.4), RED, bevel=0.1)
        both(m, "board", (x * 0.98, Y1 + 0.35, -2.9), (2.2, 0.7, 1.3), OAK, bevel=0.03)
    m.points = {"light_fire": (0, 1.6, 1.2), "light_in": (-4, 2.6, 0), "light_in2": (4, 2.6, 0), "light_up": (0, Y1 + 2.2, 2.6), "light_front": (0, 2.7, D + 2.4), "light_back": (0, 2.7, -D - 2.4), "smoke": (0, apex + 2.0, 0)}


def stall(m, col, goods):
    """Étal de marché, 3,4 x 2,4 : comptoir solide, bâche rayée enneigée."""
    for x in (-1.55, 1.55):
        for z in (-0.95, 0.95):
            both(m, "board", (x, 1.2 - 0.3, z), (0.13, 3.0 if z > 0 else 2.6, 0.13), OAK, bevel=0.015, grain=1)
    both(m, "board", (0, 0.35, 0.8), (3.1, 1.1, 0.5), tint(PINE_, 0.95), bevel=0.02)
    for i in range(10):
        m.box("board", (-1.4 + i * 0.311, 0.4, 1.07), (0.28, 0.95, 0.04), tint(PINE_, rng.uniform(0.85, 1.05)), bevel=0.008, grain=1)
    m.box("board", (0, 0.95, 0.8), (3.5, 0.09, 0.8), OAK, bevel=0.025)
    both(m, "board", (0, 1.0, -0.95), (3.1, 2.3, 0.07), tint(PINE_, 0.75), bevel=0.012)
    n = 12
    for i in range(n):
        x = -1.9 + (i + 0.5) * 3.8 / n
        c = (col, CREAM)[i % 2]
        m.box("plaster", (x, 2.52, 0.1), (3.8 / n, 0.06, 2.8), c, rot((1, 0, 0), 10), 0.01)
        m.box("plaster", (x, 2.13, 1.49), (3.8 / n, 0.34, 0.04), c, bevel=0.012)
    m.solid((0, 2.52, 0.1), (3.8, 0.12, 2.8), rot((1, 0, 0), 10))
    m.sheet("snow", 12, 8, lambda u, v: ((-1.85 + 3.7 * u, 2.52 - (v * 2 - 1) * 0.23 + 0.02, 0.1 + (v * 2 - 1) * 1.36),
                                         (-1.85 + 3.7 * u, 2.52 - (v * 2 - 1) * 0.23 + 0.03 + 0.17 * (1 - (2 * u - 1) ** 8) ** 0.5 * (1 - (2 * v - 1) ** 8) ** 0.5 * (1 + 0.5 * fbm(u * 5, 1, v * 3)), 0.1 + (v * 2 - 1) * 1.36)))
    garland(m, (-1.85, 2.0, 1.52), (1.85, 2.0, 1.52), 0.18, 18)
    with m.details():
        goods(m)
        for k in range(2):
            m.box("board", (0, 1.25 + k * 0.5, -0.78), (2.9, 0.05, 0.3), OAK, bevel=0.01)
            for i in range(8):
                h = rng.uniform(0.18, 0.36)
                m.box("plaster", (-1.25 + i * 0.36, 1.28 + k * 0.5 + h / 2, -0.78), (0.24, h, 0.22), rng.choice([RED, GREEN, GOLD, CREAM, BLUE]), turn(rng.uniform(-10, 10)), 0.02)
    lantern(m, (-1.2, 1.85, 0.9), 1.2)
    lantern(m, (1.2, 1.85, 0.9), 1.2)
    m.points = {"light_in": (0, 1.9, 1.0)}


@model
def stall_red(m):
    def goods(m):  # boules de Noël
        for i in range(8):
            p = (-1.3 + i * 0.37, 1.0, 0.75 + 0.12 * (i % 2))
            m.lathe("clean", p, [(0, 0), (0.09, 0.03), (0.13, 0.13), (0.09, 0.23), (0, 0.26)], 10, (RED, GOLD, GREEN, BLUE)[i % 4], smooth=True)
            m.lathe("metal", v3(*p) + v3(0, 0.25, 0), [(0, 0), (0.03, 0), (0.03, 0.05), (0, 0.05)], 6, GOLD)
    stall(m, RED, goods)


@model
def stall_green(m):
    def goods(m):  # marmites, pains et chopes
        m.lathe("metal", (-0.9, 1.0, 0.75), [(0, 0), (0.24, 0), (0.32, 0.14), (0.3, 0.34), (0.26, 0.34), (0.26, 0.26), (0, 0.26)], 12, IRON)
        for i in range(5):
            m.tube("clean", [(-0.2 + i * 0.16, 1.05, 0.6), (-0.16 + i * 0.16, 1.05, 1.0)], [0.06, 0.06], 7, tint("d8a058"))
        for i in range(4):
            m.lathe("clean", (0.85 + i * 0.17, 1.0, 0.7 + 0.14 * (i % 2)), [(0, 0), (0.055, 0), (0.06, 0.15), (0, 0.15)], 8, (RED, CREAM)[i % 2])
    stall(m, GREEN, goods)


def reindeer(m, c, nose):
    f = tint("a87a50")
    with m.at(c):
        m.tube("clean", [(-0.75, 1.1, 0), (-0.5, 1.15, 0), (0.3, 1.15, 0), (0.6, 1.25, 0)], [0.16, 0.29, 0.31, 0.2], 10, f)
        m.tube("clean", [(0.5, 1.25, 0), (0.85, 1.75, 0)], [0.2, 0.13], 8, tint("d8c0a0"))
        m.tube("clean", [(0.78, 1.82, 0), (1.05, 1.76, 0), (1.25, 1.66, 0)], [0.15, 0.13, 0.08], 8, f)
        m.lathe("glow" if nose else "clean", (1.3, 1.6, 0), [(0, 0), (0.06, 0.06), (0, 0.12)], 7, (1.0, 0.1, 0.08) if nose else tint("2a2220"), smooth=True)
        m.lathe("clean", (-0.85, 1.12, 0), [(0, 0), (0.1, 0.1), (0, 0.22)], 7, CREAM, smooth=True)
        for s in (-1, 1):
            for x, k in ((0.42, 0), (-0.55, 1)):
                m.tube("clean", [(x, 1.0, s * 0.16), (x - 0.05 + 0.1 * k, 0.55, s * 0.17), (x, 0.0, s * 0.17)], [0.1, 0.06, 0.055], 6, f)
            m.tube("clean", [(0.78, 1.93, s * 0.07), (0.68, 2.2, s * 0.22), (0.62, 2.55, s * 0.3)], [0.03, 0.03, 0.015], 5, tint("e0cda8"))
            m.tube("clean", [(0.68, 2.2, s * 0.22), (0.95, 2.45, s * 0.3)], [0.026, 0.012], 5, tint("e0cda8"))
            m.tube("clean", [(0.78, 1.9, s * 0.12), (0.7, 1.95, s * 0.3)], [0.05, 0.02], 5, f)
        m.box("plaster", (0.02, 1.2, 0), (0.12, 0.66, 0.66), RED, bevel=0.05)
        m.solid(v3(*c) * 0 + m.xf[-1][1] + v3(0.1, 0.9, 0), (1.9, 1.8, 0.7))


@model
def sleigh(m):
    """Traîneau du Père Noël et ses quatre rennes, 9 m le long de X : gros couvert central."""
    for s in (-1, 1):
        m.tube("metal", [(-2.2, 0.12, s * 0.7), (1.3, 0.12, s * 0.7), (1.9, 0.35, s * 0.7), (2.1, 0.8, s * 0.7), (1.85, 1.05, s * 0.7)], 0.05, 6, GOLD)
        for x in (-1.5, 0, 1.1):
            m.beam("metal", (x, 0.12, s * 0.7), (x, 0.55, s * 0.6), 0.05, 0.06, GOLD)
    prism(m, "clean", [(-2.0, 0.55), (1.3, 0.5), (1.75, 0.95), (1.5, 1.25), (0.9, 1.0), (-0.3, 0.95), (-1.0, 1.3), (-2.3, 1.9)][:3] + [(1.5, 1.2), (-2.3, 1.2)], -0.8, 0.8, RED)
    prism(m, "clean", [(-2.25, 1.1), (-0.9, 1.1), (-1.6, 1.75), (-2.45, 2.0)], -0.8, 0.8, RED)
    for s in (-1, 1):
        pts = [(-2.45, 2.02, s * 0.8), (-1.6, 1.78, s * 0.8), (-0.9, 1.22, s * 0.8), (0.9, 1.22, s * 0.8), (1.5, 1.22, s * 0.8), (1.8, 0.95, s * 0.8)]
        m.tube("metal", pts, 0.05, 6, GOLD)
    m.box("plaster", (0.35, 1.28, 0), (0.7, 0.22, 1.3), tint("7a1f24"), bevel=0.08)
    m.box("plaster", (-0.1, 1.6, 0), (0.22, 0.8, 1.3), tint("7a1f24"), bevel=0.08)
    m.lathe("plaster", (-1.4, 1.1, 0), [(0, 0), (0.7, 0.1), (0.82, 0.55), (0.6, 1.15), (0.24, 1.45), (0.34, 1.65), (0, 1.55)], 12, tint("8a5a3a"), smooth=True)  # hotte
    for i in range(7):
        a = i * 2.4
        s = rng.uniform(0.3, 0.46)
        c = v3(-1.4 + math.cos(a) * 0.45, 2.35 + 0.1 * (i % 3), math.sin(a) * 0.5)
        m.box("clean", c, (s, s, s), (GREEN, GOLD, BLUE, CREAM)[i % 4], turn(i * 31), 0.03)
        m.box("clean", c, (s * 1.02, s * 1.02, s * 0.2), RED if i % 4 else CREAM, turn(i * 31), 0.01)
    m.solid((-0.4, 0.75, 0), (4.0, 1.3, 1.6))
    m.solid((-1.5, 1.9, 0), (1.5, 1.4, 1.6))
    for i, (x, z) in enumerate(((3.6, -0.6), (3.6, 0.6), (6.0, -0.6), (6.0, 0.6))):
        reindeer(m, (x, 0, z), i == 3)
    for z in (-0.6, 0.6):
        m.tube("clean", [(1.7, 1.0, z * 0.9), (3.6, 1.05, z * 1.5), (6.4, 1.2, z * 1.5)], 0.02, 5, tint("6a3a24"))


@model
def gingerbread(m):
    """Maison de pain d'épices géante, 6 x 5 m, traversable."""
    G, ICE = tint("c07a3e"), tint("fff6ee")
    W, D, H = 2.8, 2.4, 2.7
    both(m, "clean", (0, -0.35, 0), (6.6, 0.9, 5.8), ICE, bevel=0.12)
    F = 0.1
    door, win = [(0, 1.7, 0, 2.2)], [(0, 1.0, 0.9, 1.9)]
    for a, e, q in (((-W, D), (W, D), door), ((W, -D), (-W, -D), door), ((W, D), (W, -D), win), ((-W, -D), (-W, D), win)):
        wall(m, a, e, F, F + H, q, "plaster", G, 0.24)
        windows(m, a, e, F, [k for k in q if k[2]], frame_c=ICE, depth=0.36)
    m_s = 1.05
    for z in (-1, 1):
        gable(m, "plaster", W + 0.1, F + H, (W + 0.1) * m_s, z * D, 0.24, G)
        for s in (-1, 1):
            m.lathe("clean", (s * 1.15, F, z * (D + 0.25)), [(0, 0), (0.16, 0), (0.16, 2.35), (0, 2.5)], 10, ICE)
            for i in range(6):  # sucre d'orge
                m.tube("clean", ring_at((s * 1.15, F + 0.2 + i * 0.4, z * (D + 0.25)), 0.165), 0.06, 5, RED, closed=True)
            m.solid((s * 1.15, F + 1.2, z * (D + 0.25)), (0.32, 2.4, 0.32))
        for i in range(9):  # glaçage en vagues et bonbons
            x = -W + 0.1 + i * (2 * W - 0.2) / 8
            m.lathe("clean", (x, F + H + 0.05, z * (D + 0.12)), [(0, -0.3 if i % 2 else -0.18), (0.16, -0.06), (0.2, 0.1), (0, 0.2)], 8, ICE, smooth=True)
        for i, (x, y) in enumerate(((-1.9, 0.5), (1.9, 0.5), (-2.1, 1.7), (2.1, 1.7), (0, 3.6), (-0.9, 3.3), (0.9, 3.3), (0, 4.6))):
            m.lathe("clean", (x, F + y, z * (D + 0.12)), [(0, 0), (0.2, 0), (0.15, 0.1), (0, 0.13)], 10, (RED, GREEN, GOLD, tint("f078b0"), BLUE)[i % 5], rot((1, 0, 0), 90 * z))
    a = math.degrees(math.atan(m_s))
    L = math.hypot(W + 0.55, (W + 0.55) * m_s)
    for s in (-1, 1):
        r = rot((0, 0, 1), -s * a)
        c = v3(s * (W + 0.55) / 2, F + H + (W + 0.1) * m_s - (W + 0.55) / 2 * m_s + 0.12, 0)
        both(m, "clean", c, (L, 0.24, 2 * D + 1.0), ICE, bevel=0.09, r=r)
        for i in range(4):
            for j in range(5):
                p = c + r @ v3((i - 1.5) * L / 4.3, 0.14, (j - 2) * 1.05)
                m.lathe("clean", p, [(0, 0), (0.17, 0), (0.12, 0.1), (0, 0.13)], 8, (RED, GOLD, GREEN, tint("f078b0"), BLUE)[(i + j) % 5], r)
    both(m, "plaster", (1.6, F + H + 2.4, -1.0), (0.7, 1.8, 0.7), G, bevel=0.05)
    m.box("clean", (1.6, F + H + 3.35, -1.0), (0.9, 0.24, 0.9), ICE, bevel=0.1)
    both(m, "clean", (0, F + 0.4, 0), (1.0, 0.7, 1.0), tint("f078b0"), bevel=0.2)
    for i in range(10):  # clôture de sucettes
        x = (-3.0 + (i % 5) * 0.42) if i < 5 else (1.35 + (i % 5) * 0.42)
        m.tube("clean", [(x, 0, 2.75), (x, 0.7, 2.75)], 0.03, 5, ICE)
        m.lathe("clean", (x, 0.62, 2.75), [(0, 0), (0.13, 0.06), (0.17, 0.18), (0.13, 0.3), (0, 0.36)], 9, (RED, GREEN, GOLD)[i % 3], smooth=True)
    m.points = {"light_in": (0, 2.4, 0), "smoke": (1.6, F + H + 3.6, -1.0)}


def ring_at(c, r, n=10):
    return [v3(*c) + v3(math.cos(math.tau * i / n) * r, 0, math.sin(math.tau * i / n) * r) for i in range(n)]


@model
def castle_keep(m):
    """Donjon, 11 x 11 m et 14 m de haut : quatre portes, salle basse, escalier vers une terrasse crénelée."""
    S, H, F = 5.0, 4.4, 0.25
    m.box("stone", (0, -0.8, 0), (11.2, 2.1, 11.2), tint((0.9, 0.9, 0.93)), bevel=0.08)
    m.solid((0, -0.8, 0), (11.2, 2.1, 11.2))
    door, slit = [(0, 2.4, 0, 2.9)], [(-3.2, 0.5, 1.4, 2.9), (0, 2.4, 0, 2.9), (3.2, 0.5, 1.4, 2.9)]
    m.box("cobble", (0, F - 0.02, 0), (9.6, 0.06, 9.6), bevel=0.01)
    for a, e in (((-S, S), (S, S)), ((S, -S), (-S, -S)), ((S, S), (S, -S)), ((-S, -S), (-S, S))):
        wall(m, a, e, F, F + H, slit, "stone", (1, 1, 1), 0.7)
        with m.at(((a[0] + e[0]) / 2, 0, (a[1] + e[1]) / 2), frame(v3(e[0] - a[0], 0, e[1] - a[1]))):
            for i in range(7):  # arc de pierre
                t = math.pi * (i + 0.5) / 7
                m.box("stone", (-math.cos(t) * 1.4, F + 2.35 + math.sin(t) * 0.85, 0.36), (0.55, 0.42, 0.2), tint((0.9, 0.88, 0.86)), rot((0, 0, 1), 90 - math.degrees(t) + 0) , 0.04)
            for x in (-1.9, 1.9):
                m.box("plaster", (x, F + 3.0, 0.42), (0.85, 2.0, 0.05), RED, bevel=0.012)
                m.box("plaster", (x, F + 2.0, 0.42), (0.6, 0.6, 0.05), RED, rot((0, 0, 1), 45), 0.012)
                m.lathe("clean", (x, F + 3.15, 0.45), [(0, 0), (0.24, 0), (0.2, 0.03), (0, 0.04)], 6, CREAM, rot((1, 0, 0), 90))
            snow_cap(m, (0, F + 3.4, 0.4), 2.6, 0.4, 0.12, 2)
    Y1 = F + H
    for c, s in (((1.0, Y1 + 0.15, 0), (8.0, 0.3, 10.0)), ((-4.0, Y1 + 0.15, 4.0), (2.0, 0.3, 2.0)), ((-4.0, Y1 + 0.15, -4.4), (2.0, 0.3, 1.2))):
        both(m, "stone", c, s, bevel=0.02)
    stairs(m, (-3.9, F, -3.5), (-3.9, Y1 + 0.3, 2.95), 1.6, "stone", (1, 1, 1), tint((0.9, 0.9, 0.9)))
    rail(m, [(-2.95, Y1 + 0.3, -3.7), (-2.95, Y1 + 0.3, 2.9)], 0.9, OAK, 1.3)
    for k in range(4):  # créneaux, ouverts au milieu de trois côtés pour y brancher un pont ou un escalier
        gap = k != 3  # côté -X : la trémie de l'escalier est juste derrière
        with m.at((0, 0, 0), turn(90 * k)):
            b, _ = m.xf[-1]
            for x, w in ((-3.35, 4.0), (3.35, 4.0)) if gap else ((0, 10.7),):
                m.box("stone", (x, Y1 + 0.75, S), (w, 0.9, 0.6), bevel=0.04)
                m.solid(b @ v3(x, Y1 + 0.75, S), (w, 0.9, 0.6), b)
            if gap:  # seuil jusqu'au bord du donjon
                m.box("stone", (0, Y1 + 0.15, S + 0.2), (2.8, 0.3, 0.9), bevel=0.02)
                m.solid(b @ v3(0, Y1 + 0.15, S + 0.2), (2.8, 0.3, 0.9), b)
            for i in range(6):
                x = -4.5 + i * 1.8
                if gap and abs(x) < 1.5:
                    continue
                m.box("stone", (x, Y1 + 1.55, S), (0.95, 0.75, 0.6), bevel=0.04)
                m.solid(b @ v3(x, Y1 + 1.55, S), (0.95, 0.75, 0.6), b)
                m.box("snow", (x, Y1 + 1.97, S), (1.0, 0.16, 0.66), bevel=0.06)
    # tour d'angle avec flèche, au centre de la terrasse
    m.lathe("stone", (1.6, Y1 + 0.3, 0), [(0, 0), (2.0, 0), (1.9, 0.3), (1.8, 4.6), (2.15, 5.0), (2.15, 5.7), (0, 5.7)], 16)
    for k in range(2):
        m.solid((1.6, Y1 + 3.1, 0), (3.4, 5.7, 1.8), turn(45 * k))
        m.solid((1.6, Y1 + 3.1, 0), (1.8, 5.7, 3.4), turn(45 * k)) if k == 0 else None
    m.lathe("roof", (1.6, Y1 + 5.9, 0), [(0, 0), (2.5, 0), (2.5, 0.08), (0.9, 3.0), (0.06, 5.6), (0, 5.6)], 16, tint("8a9ab8"))
    m.lathe("snow", (1.6, Y1 + 5.95, 0), [(0, 0.1), (2.52, 0.1), (2.4, 0.3), (1.6, 1.8), (1.35, 2.1), (0, 2.1)], 16, smooth=False)
    m.tube("metal", [(1.6, Y1 + 11.4, 0), (1.6, Y1 + 13.2, 0)], 0.04, 6, GOLD)
    prism(m, "plaster", [(1.62, Y1 + 12.3), (3.1, Y1 + 12.7), (1.62, Y1 + 13.1)], -0.02, 0.02, RED)
    for a in range(4):
        with m.at((1.6, Y1 + 3.4, 0), turn(90 * a)):
            with m.at((0, 0, 1.86)):
                window(m, 0.5, 1.2, tint((0.8, 0.8, 0.82)), bars=(0, 1), depth=0.2, back=False)
    for x in (-2.0, 2.4):  # piliers et trône
        for z in (-2.2, 2.2):
            m.lathe("stone", (x, F, z), [(0, 0), (0.5, 0), (0.36, 0.2), (0.32, H - 0.4), (0.55, H), (0, H)], 8)
            m.solid((x, F + H / 2, z), (0.62, H, 0.62))
    both(m, "board", (0.2, F + 0.45, 0), (1.2, 0.9, 3.2), OAK, bevel=0.05)
    for z in (-1.0, 1.0):
        lantern(m, (0.2, F + 1.1, z), 1.4)
    m.points = {"light_in": (0, 3.2, 0), "light_a": (0, 3.0, 5.9), "light_b": (0, 3.0, -5.9)}


@model
def catapult(m):
    """Catapulte à boules de neige, 4 m."""
    for z in (-0.9, 0.9):
        m.box("board", (0, 0.6, z), (4.0, 0.28, 0.24), OAK, bevel=0.03)
        m.beam("board", (-0.9, 0.7, z), (0.1, 2.3, z), 0.2, 0.22, OAK, up=(0, 0, 1))
        m.beam("board", (1.1, 0.7, z), (0.1, 2.3, z), 0.2, 0.22, OAK, up=(0, 0, 1))
        for x in (-1.5, 1.5):
            m.lathe("board", (x, 0.5, z + math.copysign(0.24, z)), [(0, -0.09), (0.5, -0.09), (0.5, 0.09), (0, 0.09)], 14, tint(PINE_, 0.85), rot((1, 0, 0), 90))
            m.lathe("metal", (x, 0.5, z + math.copysign(0.24, z)), [(0, -0.13), (0.12, -0.13), (0.12, 0.13), (0, 0.13)], 8, IRON, rot((1, 0, 0), 90))
    for x in (-1.8, 0.1, 1.8):
        m.box("board", (x, 0.62, 0), (0.24, 0.22, 1.8), OAK, bevel=0.03)
    m.tube("board", [(0.1, 2.3, -1.05), (0.1, 2.3, 1.05)], 0.12, 8, tint(OAK, 0.8))
    m.beam("board", (0.9, 0.95, 0), (-1.9, 2.75, 0), 0.2, 0.24, PINE_)
    m.lathe("board", (-2.0, 2.75, 0), [(0, 0), (0.3, 0.02), (0.5, 0.3), (0.42, 0.3), (0.26, 0.1), (0, 0.08)], 12, OAK)
    m.lathe("snow", (-2.0, 2.8, 0), [(0, 0), (0.28, 0.1), (0.4, 0.36), (0.28, 0.62), (0, 0.72)], 12, smooth=True)
    m.solid((0, 0.55, 0), (4.0, 0.9, 2.2))
    m.solid((0.1, 1.6, 0), (0.8, 1.4, 2.0))


@model
def icebreaker(m):
    """Brise-glace rouge, 26 m le long de X, pont à 2,8 m : deux passerelles, timonerie, passage couvert en cale."""
    L, DK = 13.0, 2.8
    HULL, WHITE_, GREY = tint("c8362c"), tint("f2f2ee"), tint("9aa4b0")

    def half(x):
        k = x / L
        return 3.1 * (1 - max(k - 0.35, 0) ** 2 * 2.25) * (1 - max(-k - 0.75, 0) ** 2 * 3)
    n = 26
    xs = [-L + 2 * L * i / n for i in range(n + 1)]
    gaps = (-1.4, 1.4)
    for s in (-1, 1):
        for lo, hi, c, t in ((-1.6, 0.35, tint("40444e"), 0.0), (0.35, DK + 0.05, HULL, 0.12), (DK + 0.05, DK + 0.95, WHITE_, 0.2)):
            segs = [(xs[0], xs[-1])] if lo < DK - 0.1 and lo < 0 else [(xs[0], gaps[0]), (gaps[1], xs[-1])]
            for a, b in segs:
                cnt = max(2, round((b - a) / 1.0))

                def skin(u, v, a=a, b=b, lo=lo, hi=hi, t=t, s=s):
                    x = a + (b - a) * u
                    y = lo + (hi - lo) * v
                    rake = 1.4 * max(x / L, 0) ** 5 * (y + 1.6) / 4
                    w = max(half(x) - 0.12 * max(0.35 - y, 0) - (0.05 if y < 0.35 else 0), 0.05) + 0.05 * (y > DK)
                    sheer = 0.9 * max(x / L, 0) ** 3 * (v if lo >= 0.3 else 0) if lo < DK else 0.9 * max(x / L, 0) ** 3
                    return (x + rake, y + sheer, s * (w - 0.14)), (x + rake, y + sheer, s * w)
                m.sheet("metal", cnt, 1, skin, c)
        for i in range(n):
            x = (xs[i] + xs[i + 1]) / 2
            w = half(x)
            d = (half(xs[i + 1]) - half(xs[i]))
            if abs(x) > 1.4:
                f = frame(v3(1, 0, s * d))
                m.solid((x, 1.0, s * (w - 0.08)), (1.05, 5.2, 0.2), f)
                m.solid((x, DK + 0.5, s * (w - 0.02)), (1.05, 1.0, 0.2), f)
    for i in range(n):
        x = (xs[i] + xs[i + 1]) / 2
        w = half(x) - 0.12
        sheer = 0.9 * max(x / L, 0) ** 3
        if w > 0.1:
            m.box("board", (x, DK - 0.06 + sheer, 0), (1.0, 0.12, 2 * w), tint("b88a60", rng.uniform(0.9, 1.05)), bevel=0.008, grain=0)
            m.solid((x, DK - 0.1 + sheer, 0), (1.02, 0.2, 2 * w))
    m.solid((0, -0.75, 0), (24, 1.5, 5.6))
    for y0, y1, c in ((-1.6, 0.35, tint("40444e")), (0.35, DK + 0.05, HULL), (DK + 0.05, DK + 0.95, WHITE_)):  # tableau arrière
        both(m, "metal", (-L + 0.05, (y0 + y1) / 2, 0), (0.14, y1 - y0, 2 * half(-L)), c, bevel=0.02)
    m.box("metal", (0, -0.05, 0), (22, 0.12, 5.4), GREY, bevel=0.01)
    for x in (-9.0, 9.0):
        both(m, "metal", (x, 1.3, 0), (0.2, 2.8, 5.2 if x < 0 else 4.4), GREY, bevel=0.02)
    # escalier de cale vers le pont, trappe
    crate(m, (-5.0, 0, 1.6), 1.2, turn(8), PINE_)
    crate(m, (5.0, 0, -1.4), 1.2, turn(-12), PINE_)
    barrel(m, (4.2, 0, 1.6), 1.1, BLUE)
    barrel(m, (-4.0, 0, -1.8), 1.1, RED)
    m.solids = [q for q in m.solids]
    # passerelles des deux bords, au milieu : par le bas dans la cale, par le côté sur le pont
    for s in (-1, 1):
        stairs(m, (s * 6.6, -0.5, s * 4.6), (s * 1.65, DK, s * 4.6), 1.5, "metal", GREY, tint("e8b030"))
        both(m, "metal", (s * 0.35, DK - 0.08, s * 4.15), (2.7, 0.16, 2.4), GREY, bevel=0.02)
        m.tube("metal", [(-s * 0.85, -0.6, s * 5.2), (-s * 0.85, DK - 0.1, s * 5.2)], 0.1, 7, tint("e8b030"))
    # timonerie : rez traversable, passerelle au-dessus
    X0, X1, B = -8.4, -2.6, 2.0
    Y = DK
    ws = [(-1.6, 1.2, 1.0, 1.9), (0.4, 1.2, 1.0, 1.9)]
    for a, e, q in (((X0, B), (X1, B), ws), ((X1, -B), (X0, -B), ws), ((X1, B), (X1, -B), [(0, 1.5, 0, 2.2)]), ((X0, -B), (X0, B), [(0, 1.5, 0, 2.2)])):
        wall(m, a, e, Y, Y + 2.6, q, "metal", WHITE_, 0.14)
        windows(m, a, e, Y, [k for k in q if k[2]], frame_c=GREY, bars=(0, 0), depth=0.2)
    both(m, "metal", (-5.5, Y + 2.68, 0), (6.4, 0.16, 4.8), WHITE_, bevel=0.02)
    stairs(m, (-11.8, Y, 1.2), (-8.6, Y + 2.76, 1.2), 1.1, "metal", GREY, HULL)
    rail(m, [(-8.6, Y + 2.76, 0.5), (-8.6, Y + 2.76, -2.3), (-2.4, Y + 2.76, -2.3), (-2.4, Y + 2.76, 2.3), (-8.6, Y + 2.76, 2.3), (-8.6, Y + 2.76, 1.9)], 0.95, HULL, 1.2, 0.035, "metal")
    Y2 = Y + 2.76
    for a, e, q in (((-6.6, 1.5), (-3.2, 1.5), [(0, 2.6, 0.9, 1.8)]), ((-3.2, -1.5), (-6.6, -1.5), [(0, 2.6, 0.9, 1.8)]), ((-3.2, 1.5), (-3.2, -1.5), [(0, 2.4, 0.9, 1.8)]), ((-6.6, -1.5), (-6.6, 1.5), [(0, 1.3, 0, 2.1)])):
        wall(m, a, e, Y2, Y2 + 2.3, q, "metal", WHITE_, 0.12)
        windows(m, a, e, Y2, [k for k in q if k[2]], frame_c=GREY, bars=(2, 0), depth=0.16)
    both(m, "metal", (-4.9, Y2 + 2.38, 0), (4.4, 0.16, 3.8), HULL, bevel=0.03)
    m.sheet("snow", 8, 8, lambda u, v: ((-7.05 + 4.3 * u, Y2 + 2.46, -1.85 + 3.7 * v), (-7.05 + 4.3 * u, Y2 + 2.47 + 0.18 * ((1 - (2 * u - 1) ** 6) * (1 - (2 * v - 1) ** 6)) ** 0.5, -1.85 + 3.7 * v)))
    m.lathe("metal", (-9.9, Y, -0.9), [(0, 0), (0.75, 0), (0.7, 3.6), (0.8, 3.7), (0.8, 4.0), (0, 4.0)], 14, HULL)
    m.lathe("metal", (-9.9, Y + 2.6, -0.9), [(0, 0), (0.76, 0), (0.75, 0.5), (0, 0.5)], 14, WHITE_)
    m.solid((-9.9, Y + 2.0, -0.9), (1.3, 4.0, 1.3))
    m.tube("metal", [(-4.9, Y2 + 2.4, 0), (-4.9, Y2 + 6.4, 0)], [0.09, 0.05], 7, WHITE_)
    m.tube("metal", [(-4.9, Y2 + 4.6, -1.4), (-4.9, Y2 + 4.6, 1.4)], 0.05, 6, WHITE_)
    m.box("metal", (-4.9, Y2 + 5.1, 0), (0.16, 0.24, 1.8), GREY, bevel=0.04)
    m.lathe("glow", (-4.9, Y2 + 6.4, 0), [(0, 0), (0.1, 0.08), (0, 0.22)], 7, (1.0, 0.3, 0.2))
    # plage avant : grue, écoutille, cabestan, caisses
    m.lathe("metal", (6.2, Y, 0), [(0, 0), (0.55, 0), (0.45, 0.4), (0.3, 0.5), (0.26, 2.6), (0, 2.6)], 12, tint("e8b030"))
    m.solid((6.2, Y + 1.3, 0), (0.7, 2.6, 0.7))
    m.beam("metal", (6.2, Y + 2.5, 0), (2.6, Y + 4.6, 1.2), 0.3, 0.36, tint("e8b030"))
    m.tube("metal", [(2.6, Y + 4.6, 1.2), (2.6, Y + 2.0, 1.2)], 0.03, 5, IRON)
    both(m, "metal", (3.0, Y + 0.45, -0.4), (2.4, 0.9, 2.2), GREY, bevel=0.05)
    both(m, "metal", (9.4, Y + 0.75, 0), (1.1, 0.9, 1.6), GREY, bevel=0.06)
    crate(m, (4.4, Y, 1.6), 1.0, turn(20), PINE_)
    for x in (-0.6, 8.0):
        snow_cap(m, (x, Y + (0.2 if x > 5 else 0), 1.7 * (1 if x < 0 else -1) * 0.8), 1.6, 0.8, 0.18, x)
    for s in (-1, 1):
        with m.at((6.3, 1.9, s * 3.09), turn(0 if s > 0 else 180)):
            text(m, "POLARIS", (0, 0, 0), 0.55, WHITE_, depth=0.3)
    m.points = {"light_in": (-5.5, Y + 2.2, 0), "light_hold": (0, 2.2, 0), "light_deck": (2, Y + 2.4, 0), "smoke": (-9.9, Y + 4.2, -0.9)}


@model
def snow_fort(m):
    """Fortin de neige en arc, 6 m : couvert à créneaux et tas de boules."""
    for i in range(7):
        a = math.radians(200 + i * 20 + 10)
        with m.at((math.cos(a) * 3.0, 0, math.sin(a) * 3.0 + 1.6), turn(90 - math.degrees(a))):
            b, o = m.xf[-1]
            m.box("snow", (0, 0.45, 0), (1.12, 1.5, 0.75), bevel=0.14)
            m.solid(b @ v3(0, 0.45, 0) + o, (1.08, 1.5, 0.7), b)
            if i % 2 == 0:
                m.box("snow", (0, 1.35, 0), (0.7, 0.55, 0.62), bevel=0.14)
                m.solid(b @ v3(0, 1.35, 0) + o, (0.7, 0.5, 0.6), b)
    k = 0
    for lay, cnt in ((0, 3), (1, 2), (2, 1)):
        for i in range(cnt):
            for j in range(cnt):
                p = v3((i - (cnt - 1) / 2) * 0.36, lay * 0.29, 1.0 + (j - (cnt - 1) / 2) * 0.36)
                m.lathe("snow", p, [(0, 0), (0.13, 0.05), (0.19, 0.19), (0.13, 0.33), (0, 0.38)], 9, smooth=True)
    m.solid((0, 0.4, 1.0), (1.1, 0.9, 1.1))
    m.tube("board", [(2.6, 0.8, 1.0), (2.6, 3.0, 1.0)], 0.04, 6, OAK)
    prism(m, "plaster", [(2.63, 2.2), (3.7, 2.5), (2.63, 2.85)], 0.98, 1.02, RED)


@model
def giant_gift(m):
    """Cadeau géant, 2,2 m : couvert plein."""
    both(m, "clean", (0, 0.75, 0), (2.2, 2.1, 2.2), GREEN, bevel=0.06)
    m.box("clean", (0, 1.75, 0), (2.36, 0.4, 2.36), tint(GREEN, 1.15), bevel=0.05)
    for r in (0, 90):
        m.box("clean", (0, 0.85, 0), (0.42, 2.26, 2.26), RED, turn(r), 0.02)
        m.box("clean", (0, 1.76, 0), (0.44, 0.42, 2.4), RED, turn(r), 0.02)
    for s in (-1, 1):
        pts = [v3(s * (0.05 + 0.45 * (1 - math.cos(math.tau * i / 12)) * 0.95), 2.1 + 0.32 * math.sin(math.tau * i / 12) + 0.2, 0) for i in range(12)]
        m.tube("clean", pts, 0.13, 7, RED, closed=True, up=(0, 0, 1))
    m.box("clean", (0, 2.2, 0), (0.34, 0.34, 0.4), RED, bevel=0.1)
    snow_cap(m, (0.55, 1.93, 0.6), 1.0, 0.9, 0.16, 3)


if __name__ == "__main__":
    main()
