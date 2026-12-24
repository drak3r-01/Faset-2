#!/usr/bin/env python3
"""Fabrique les sols, les plantes et les ambiances des maps hors neige (numpy + pillow).

Usage : python3 tools/make_biomes.py [sols] [plantes] [sons]
"""
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import make_assets as ma
from make_assets import OUT, bell, bleed, hiss, ramp, save, t_, wav

S = 1024
rng = np.random.default_rng(21)
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/{0}.png"

[params]

compress/mode=2
compress/high_quality=false
compress/normal_map={1}
mipmaps/generate=true
detect_3d/compress_to=0
"""


def register(name, normal=0):
    """Compression et niveaux de détail, sinon Godot importe l'image comme une icône."""
    p = OUT / f"{name}.png.import"
    if not p.exists():
        p.write_text(IMPORT.format(name, normal))


# -------------------------------------------------------------------- sols
def big():
    """Passe les outils de make_assets en 1024 pixels."""
    ma.N = S
    ma.Y, ma.X = np.mgrid[0:S, 0:S] / S
    ma.rng = rng


def voronoi(n):
    """Écart entre les deux germes les plus proches, et numéro du plus proche ; se raccorde aux bords."""
    d1, d2 = np.full((S, S), 9.0, np.float32), np.full((S, S), 9.0, np.float32)
    cell = np.zeros((S, S), int)
    r = min(int(S * 3.2 / n ** 0.5), S // 2)  # au-delà, un germe n'est plus jamais le deuxième
    off = np.arange(-r, r)
    for i, (px, py) in enumerate(rng.random((n, 2)) * S):
        gx, gy = off + int(px), off + int(py)
        q = np.hypot((gx - px)[None], (gy - py)[:, None]).astype(np.float32) / S
        at = np.ix_(gy % S, gx % S)
        a, b, c = d1[at], d2[at], cell[at]
        near = q < a
        d2[at] = np.where(near, a, np.minimum(b, q))
        d1[at] = np.where(near, q, a)
        cell[at] = np.where(near, i, c)
    return d2 - d1, cell


def blur(a, r):
    pad = int(r * 4)
    img = Image.fromarray(np.uint8(np.clip(np.pad(a, pad, "wrap"), 0, 1) * 255)).filter(ImageFilter.GaussianBlur(r))
    return np.asarray(img, float)[pad:-pad, pad:-pad] / 255


def ground(name, rgb, height, strength):
    save(name, rgb, height, strength)
    register(name)
    register(name + "_n", 2)


def strokes(d, n, draw, room):
    """Dessine n traits ; ceux du bord sont répétés en face pour raccorder."""
    for i in range(n):
        x, y = rng.random(2) * S
        args = draw(i)
        for ox in (0, S if x < room else (-S if x > S - room else 0)):
            for oy in (0, S if y < room else (-S if y > S - room else 0)):
                if (ox or oy) and (ox == 0 and x < room or ox == 0 and x > S - room) and oy == 0:
                    continue
                args(x + ox, y + oy)
        if (x < room or x > S - room) and not (y < room or y > S - room):
            args(x + (S if x < room else -S), y)
        if (y < room or y > S - room) and not (x < room or x > S - room):
            args(x, y + (S if y < room else -S))


def grounds():
    big()
    noise = ma.noise
    # sable : rides de vent déformées, grains et petits coquillages
    n, f, w = noise(2.4), noise(0.5, 60), noise(2.6, 1, 8)
    rip = 0.5 + 0.5 * np.sin((ma.Y * 14 + w * 1.6 + n * 0.35) * 2 * np.pi)
    rip = rip ** 1.4
    rgb = ramp(rip * 0.42 + n * 0.38 + f * 0.2, (214, 176, 116), (238, 208, 150), (252, 233, 188))
    img = Image.fromarray(np.uint8(rgb))
    d = ImageDraw.Draw(img)

    def shell(i):
        r = rng.uniform(2, 5.5)
        c = [(255, 246, 226), (222, 176, 130), (188, 150, 112), (255, 214, 196)][rng.integers(4)]
        return lambda x, y: (d.ellipse([x - r, y - r * 0.7 + 2, x + r, y + r * 0.7 + 2], fill=(176, 140, 92)), d.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=c))
    strokes(d, 170, shell, 8)
    ground("sand", np.asarray(img, float), rip * 0.55 + n * 0.5 + f * 0.12, 9)

    # herbe : des milliers de brins peints, sombres au fond et clairs dessus
    n = noise(2.2)
    img = Image.fromarray(np.uint8(ramp(n, (44, 92, 40), (62, 118, 48), (80, 136, 54))))
    hi = Image.new("L", (S, S), 60)
    d, dh = ImageDraw.Draw(img), ImageDraw.Draw(hi)
    total = 15000

    def blade(i):
        k = i / total
        a, l, w_ = rng.uniform(0, 2 * np.pi), rng.uniform(16, 36), int(rng.uniform(2, 5))
        base = np.array([[78, 146, 52], [104, 170, 62], [128, 188, 72], [92, 160, 70], [160, 196, 84]][rng.integers(5)], float)
        c = tuple(np.uint8(np.clip(base * (0.55 + 0.52 * k + rng.uniform(-.08, .08)), 0, 255)).tolist())
        bend = rng.uniform(-0.6, 0.6)

        def go(x, y):
            p = [(x, y), (x + np.cos(a) * l * .5, y + np.sin(a) * l * .5), (x + np.cos(a + bend) * l, y + np.sin(a + bend) * l)]
            d.line(p, fill=c, width=w_)
            dh.line(p, fill=int(70 + 170 * k), width=w_)
        return go
    strokes(d, total, blade, 38)

    def daisy(i):
        c = [(255, 255, 250), (255, 226, 92), (240, 170, 214)][rng.integers(3)]
        return lambda x, y: [d.ellipse([x + np.cos(q) * 4 - 2.6, y + np.sin(q) * 4 - 2.6, x + np.cos(q) * 4 + 2.6, y + np.sin(q) * 4 + 2.6], fill=c) for q in np.arange(5) * 1.2566] + [d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(250, 180, 40))]
    strokes(d, 34, daisy, 8)
    ground("lawn", np.asarray(img, float), np.asarray(hi.filter(ImageFilter.GaussianBlur(1)), float) / 255, 6)

    # terre rouge : croûte craquelée, cailloux et poussière
    e, cell = voronoi(90)
    e2, _ = voronoi(420)
    n, f = noise(2.0), noise(0.6, 40)
    crack = np.clip(e / 0.012, 0, 1) ** 0.7
    keep = np.clip((noise(2.6, 1, 6) - 0.35) * 4, 0, 1)
    crack = 1 - (1 - crack) * keep
    fine = 1 - (1 - np.clip(e2 / 0.006, 0, 1)) * 0.4
    tone = rng.random(90)[cell]
    rgb = ramp(n * 0.6 + f * 0.2 + tone * 0.2, (176, 92, 54), (206, 122, 74), (230, 158, 104)) * (0.62 + 0.38 * crack * fine)[..., None]
    img = Image.fromarray(np.uint8(rgb))
    hi = Image.fromarray(np.uint8((crack * fine * 0.5 + n * 0.25) * 255))
    d, dh = ImageDraw.Draw(img), ImageDraw.Draw(hi)

    def stone(i):
        r = rng.uniform(3, 12) if i % 9 else rng.uniform(12, 22)
        c = np.array([[190, 118, 84], [214, 150, 112], [160, 96, 74]][rng.integers(3)], float)
        pts = [(np.cos(q) * r * rng.uniform(.75, 1.1), np.sin(q) * r * rng.uniform(.6, .9)) for q in np.arange(7) * 0.8976]

        def go(x, y):
            d.polygon([(x + a + 2, y + b + 4) for a, b in pts], fill=(120, 60, 40))
            d.polygon([(x + a, y + b) for a, b in pts], fill=tuple(np.uint8(c).tolist()))
            d.polygon([(x + a * .6 - r * .1, y + b * .55 - r * .2) for a, b in pts], fill=tuple(np.uint8(np.clip(c * 1.16, 0, 255)).tolist()))
            dh.polygon([(x + a, y + b) for a, b in pts], fill=225)
        return go
    strokes(d, 210, stone, 26)
    ground("dirt", np.asarray(img, float), np.asarray(hi.filter(ImageFilter.GaussianBlur(1.4)), float) / 255, 7)

    # sol lunaire : poussière fine et cratères de toutes tailles
    n, f = noise(2.0), noise(0.4, 80)
    h = n * 0.4 + f * 0.08
    shade = np.zeros((S, S))
    for i in range(130):
        r = rng.uniform(0.006, 0.02) if i > 16 else rng.uniform(0.03, 0.075)
        cx, cy = rng.random(2)
        dx, dy = (ma.X - cx + .5) % 1 - .5, (ma.Y - cy + .5) % 1 - .5
        q = np.hypot(dx, dy) / r
        bowl = np.where(q < 1, (q ** 2 - 1) * 0.55, 0) + np.exp(-((q - 1.05) / 0.16) ** 2) * 0.35
        h += bowl * r * 9
        shade += np.where(q < 1, -0.24 * (1 - q ** 3), 0) + np.exp(-((q - 1.08) / 0.14) ** 2) * 0.16
    rgb = ramp(np.clip(n * 0.65 + f * 0.2 + 0.1 + shade, 0, 1), (112, 114, 126), (160, 162, 172), (204, 204, 210))
    ground("moon", rgb, h, 9)

    # gravier clair des jardins secs
    e, cell = voronoi(1300)
    m = np.clip(e / 0.008, 0, 1) ** 0.6
    tone = rng.random(1300)[cell]
    n = noise(2.0)
    rgb = ramp(tone * 0.75 + n * 0.25, (176, 172, 164), (214, 210, 200), (242, 238, 230)) * (0.5 + 0.5 * m)[..., None]
    ground("gravel", rgb, m * 0.6 + tone * 0.35, 6)

    # terre battue des allées
    n, f = noise(1.8), noise(0.6, 50)
    rgb = ramp(n * 0.7 + f * 0.3, (128, 96, 66), (164, 128, 90), (192, 156, 112))
    img = Image.fromarray(np.uint8(rgb))
    d = ImageDraw.Draw(img)

    def pebble(i):
        r = rng.uniform(2, 8)
        g = rng.uniform(.8, 1.1)
        return lambda x, y: (d.ellipse([x - r, y - r * .7 + 2, x + r, y + r * .7 + 3], fill=(98, 72, 50)), d.ellipse([x - r, y - r * .7, x + r, y + r * .7], fill=(int(178 * g), int(156 * g), int(128 * g))))
    strokes(d, 420, pebble, 12)
    a = np.asarray(img, float)
    ground("earth", a, blur(a.mean(-1) / 255, 1.2), 7)

    # chaume : brins couchés par rangs
    img = Image.fromarray(np.uint8(ramp(noise(1.6), (132, 98, 50), (158, 120, 64))))
    hi = Image.new("L", (S, S), 30)
    d, dh = ImageDraw.Draw(img), ImageDraw.Draw(hi)
    for row in range(8, -1, -1):
        y0 = row * S / 8
        for i in range(620):
            x = rng.random() * S
            l, g = rng.uniform(120, 178), rng.uniform(.72, 1.14)
            c = np.array([[214, 172, 96], [196, 150, 78], [232, 196, 124], [172, 126, 64]][rng.integers(4)], float) * g
            w_ = int(rng.uniform(3, 7))
            for oy in (0, -S if row == 8 else 0):
                for ox in ((0, S) if x < 20 else ((0, -S) if x > S - 20 else (0,))):
                    p = [(x + ox, y0 + oy - 20), (x + ox + rng.uniform(-12, 12), y0 + oy + l - 20)]
                    d.line(p, fill=tuple(np.uint8(np.clip(c, 0, 255)).tolist()), width=w_)
                    dh.line(p, fill=int(110 + 130 * rng.random()), width=w_)
                if row < 8:
                    break
    ground("thatch", np.asarray(img, float), np.asarray(hi.filter(ImageFilter.GaussianBlur(1)), float) / 255, 6)

    # tuiles japonaises : canaux ronds et rangs superposés
    u, v = ma.X * 10, ma.Y * 8
    r = np.abs((u % 1) - 0.5) * 2
    round_ = np.sqrt(np.clip(1 - (r / 0.62) ** 2, 0, 1))
    lap = v % 1
    h = np.maximum(round_, 0.28 * (1 - np.clip((r - .62) / .38, 0, 1))) * 0.7 + (1 - lap) * 0.35
    edge = np.clip(lap / 0.09, 0, 1)
    tone = rng.random((8, 10))[v.astype(int) % 8, u.astype(int) % 10]
    rgb = ramp(round_ * 0.45 + tone * 0.25 + noise(1.4) * 0.3, (48, 58, 76), (82, 96, 118), (130, 146, 168)) * (0.55 + 0.45 * edge)[..., None]
    ground("tile", rgb, h, 9)


# ----------------------------------------------------------------- plantes
def sheet():
    img = Image.new("RGBA", (S, S))
    return img, ImageDraw.Draw(img)


def done(img, name, size=512):
    bleed(img).resize((size, size), Image.LANCZOS).save(OUT / f"{name}.png")
    register(name)


def col(c, g=1.0, a=255):
    return (*np.uint8(np.clip(np.array(c, float) * g, 0, 255)).tolist(), a)


def leaf(d, x, y, a, l, w, c, vein=None):
    """Feuille en amande, moitié ombrée, nervure."""
    t = np.linspace(0, 1, 9)
    ca, sa = np.cos(a), np.sin(a)
    prof = np.sin(np.pi * t ** 0.8) * w / 2
    up = [(x + ca * l * q - sa * p, y + sa * l * q + ca * p) for q, p in zip(t, prof)]
    dn = [(x + ca * l * q + sa * p, y + sa * l * q - ca * p) for q, p in zip(t, prof)]
    d.polygon(up + dn[::-1], fill=c)
    d.polygon(up + [(x + ca * l * q, y + sa * l * q) for q in t[::-1]], fill=col(c[:3], 0.82))
    if vein:
        d.line([(x, y), (x + ca * l, y + sa * l)], fill=vein, width=max(int(w / 12), 2))


def fir(name, snow, green):
    """Branche de sapin : même dessin que celle de make_assets, plus ou moins enneigée."""
    img, d = sheet()
    twigs = [(S / 2, S, S / 2, 50)]
    for i in range(11):
        k = i / 11
        y = S - 60 - k * (S - 170)
        reach = S * 0.44 * (1 - k) ** 0.8 * min(1, 0.55 + k * 2.5) + 40
        for side in (-1, 1):
            r = reach * rng.uniform(0.86, 1.08)
            end = (S / 2 + side * r, y - r * rng.uniform(0.5, 0.75))
            twigs.append((S / 2, y, *end))
            for q in (0.35, 0.6, 0.82):
                bx, by = S / 2 + (end[0] - S / 2) * q, y + (end[1] - y) * q
                l = r * 0.3 * (1.15 - q)
                twigs += [(bx, by, bx + side * l * 0.35, by - l), (bx, by, bx + side * l, by + l * 0.12)]
    for x0, y0, x1, y1 in twigs:
        d.line([(x0, y0), (x1, y1)], fill=(84, 62, 48, 255), width=8)
        dx, dy = x1 - x0, y1 - y0
        ln = np.hypot(dx, dy)
        for i in range(int(ln * 0.85)):
            k, side = rng.random(), rng.choice([-1, 1])
            a = np.arctan2(dy, dx) + side * rng.uniform(0.4, 1.0)
            l = 46 * rng.uniform(0.6, 1.1) * (1 - 0.35 * k)
            px, py = x0 + dx * k, y0 + dy * k
            d.line([(px, py), (px + np.cos(a) * l, py + np.sin(a) * l)], fill=col(green, rng.uniform(0.6, 1.25)), width=int(rng.uniform(3, 7)))
    if snow > 0:
        for dy_, c in ((12, (158, 186, 224, 255)), (0, (241, 247, 255, 255))):
            state = np.random.default_rng(3)
            for x0, y0, x1, y1 in twigs:
                for k in np.arange(0, 1, 0.09):
                    if state.random() < snow:
                        q = 30 * state.uniform(0.6, 1.2) * (1 - 0.45 * k)
                        x, y = x0 + (x1 - x0) * k, y0 + (y1 - y0) * k
                        d.ellipse([x - q, y - q * .8 + dy_, x + q, y + q * .8 + dy_], fill=c)
    done(img, name)


def plants():
    fir("fir", 0.0, (58, 122, 66))
    fir("fir_snow", 0.62, (50, 100, 76))

    # palme : nervure centrale et longues folioles
    img, d = sheet()
    for i in range(38):
        k = i / 38
        y = S - 40 - k * (S - 90)
        reach = S * 0.46 * np.sin(np.pi * min(k * 0.9 + 0.12, 1)) ** 0.55
        for side in (-1, 1):
            a = -np.pi / 2 + side * (1.12 - 0.72 * k) + rng.uniform(-.05, .05)
            leaf(d, S / 2, y, a, reach * rng.uniform(.8, 1.1) + 26, 25, col([(74, 142, 52), (92, 166, 60), (118, 184, 72)][rng.integers(3)], rng.uniform(.85, 1.1)))
    d.line([(S / 2, S), (S / 2, 40)], fill=(150, 160, 78, 255), width=15)
    done(img, "palm")

    # fougère et feuille tropicale géante
    img, d = sheet()
    for i in range(17):
        k = i / 17
        y = S - 40 - k * (S - 90)
        r = S * 0.44 * (1 - k) ** 0.75 + 20
        for side in (-1, 1):
            for j in range(int(r / 26)):
                q = j * 26 / r
                x, yy = S / 2 + side * r * q, y - r * q * 0.42
                for up in (-1, 1):
                    leaf(d, x, yy, np.arctan2(-0.42, side) + up * 1.1, 44 * (1 - q * .6), 20, col((86, 150, 62), rng.uniform(.75, 1.2)))
    d.line([(S / 2, S), (S / 2, 30)], fill=(96, 112, 54, 255), width=12)
    done(img, "fern")
    img, d = sheet()
    t = np.linspace(0, 1, 40)
    w = S * 0.4 * np.sin(np.pi * t ** 0.72) ** 0.8
    for side, g in ((-1, 1.0), (1, 0.84)):
        d.polygon([(S / 2, S - 30 - q * (S - 70)) for q in t] + [(S / 2 + side * p, S - 30 - q * (S - 70) - p * 0.25) for q, p in zip(t, w)][::-1], fill=col((64, 148, 66), g))
    for i in range(15):
        k = 0.06 + i / 17
        y, r = S - 30 - k * (S - 70), S * 0.4 * np.sin(np.pi * k ** 0.72) ** 0.8
        for side in (-1, 1):
            d.line([(S / 2, y), (S / 2 + side * r * .92, y - r * .55)], fill=(118, 190, 100, 255), width=7)
            if i % 3 == 1:  # entailles
                d.polygon([(S / 2 + side * r * 1.1, y - r * .28), (S / 2 + side * r * .45, y - r * .28), (S / 2 + side * r * 1.1, y - r * .42)], fill=(0, 0, 0, 0))
    d.line([(S / 2, S), (S / 2, 40)], fill=(150, 206, 122, 255), width=16)
    done(img, "tropic")

    # feuillage clair, teinté par instance (vert, érable rouge, automne) ; fleurs de cerisier
    img, d = sheet()
    for i in range(330):
        r, q = S * 0.42 * rng.random() ** 0.5, rng.random() * 2 * np.pi
        g = 0.62 + 0.42 * i / 330
        leaf(d, S / 2 + r * np.cos(q), S / 2 + r * np.sin(q), rng.random() * 6.28, rng.uniform(70, 120), rng.uniform(34, 54), col((236, 240, 224), g), col((255, 255, 246), g))
    done(img, "leafy")
    img, d = sheet()
    for i in range(16):
        a = rng.random() * 6.28
        d.line([(S / 2, S / 2), (S / 2 + np.cos(a) * S * .4, S / 2 + np.sin(a) * S * .4)], fill=(92, 62, 58, 255), width=9)
    for i in range(270):
        r, q = S * 0.43 * rng.random() ** 0.5, rng.random() * 2 * np.pi
        x, y, z = S / 2 + r * np.cos(q), S / 2 + r * np.sin(q), rng.uniform(17, 30)
        g = 0.8 + 0.24 * i / 270
        c = [(255, 188, 212), (255, 212, 228), (246, 160, 194), (255, 236, 242)][rng.integers(4)]
        o = rng.random() * 6.28
        for p in range(5):
            u, v = x + np.cos(o + p * 1.2566) * z * .8, y + np.sin(o + p * 1.2566) * z * .8
            d.ellipse([u - z * .62, v - z * .62, u + z * .62, v + z * .62], fill=col(c, g))
        d.ellipse([x - z * .3, y - z * .3, x + z * .3, y + z * .3], fill=(214, 84, 122, 255))
    done(img, "blossom")

    # bambou, herbe verte, herbe sèche, fleurs, rameaux givrés
    img, d = sheet()
    for i in range(120):
        r, q = S * 0.3 * rng.random() ** 0.5, rng.random() * 2 * np.pi
        leaf(d, S / 2 + r * np.cos(q), S / 2 + r * np.sin(q), rng.uniform(0.15, 2.99), rng.uniform(130, 230), rng.uniform(24, 36), col([(108, 172, 74), (140, 194, 88), (86, 146, 64)][rng.integers(3)], rng.uniform(.8, 1.1)))
    done(img, "bamboo")
    for name, tones, tip in (("grass_green", [(70, 138, 50), (96, 164, 60), (52, 112, 44)], (188, 214, 104)), ("grass_dry", [(206, 168, 96), (180, 140, 78), (224, 192, 120)], (246, 222, 160))):
        img, d = sheet()
        for i in range(150):
            x = rng.normal(S / 2, S * 0.14)
            lean, h = rng.normal(0, .28) + (x - S / 2) / S * 1.2, rng.uniform(.4, .97) * S
            base = np.array(tones[rng.integers(3)], float) * rng.uniform(.8, 1.1)
            pts = [(x + lean * h * t ** 1.8, S - h * t) for t in np.linspace(0, 1, 9)]
            for a, b, w_ in zip(pts, pts[1:], np.linspace(15, 3, 8)):
                t = 1 - a[1] / S
                d.line([a, b], fill=col(base * (1 - t * .45) + np.array(tip) * t * .45), width=int(w_))
        done(img, name, 256)
    img, d = sheet()
    for i in range(80):
        x = rng.normal(S / 2, S * .17)
        lean, h = rng.normal(0, .2), rng.uniform(.3, .85) * S
        d.line([(x, S), (x + lean * h * .4, S - h * .6), (x + lean * h, S - h)], fill=col((78, 142, 58), rng.uniform(.7, 1.1)), width=8)
        if i > 40:
            c = [(255, 92, 110), (255, 214, 74), (255, 255, 250), (232, 118, 226), (255, 150, 62)][rng.integers(5)]
            u, v, z = x + lean * h, S - h, rng.uniform(22, 38)
            for p in range(7):
                q = p * 0.8976
                d.ellipse([u + np.cos(q) * z - z * .55, v + np.sin(q) * z * .8 - z * .5, u + np.cos(q) * z + z * .55, v + np.sin(q) * z * .8 + z * .5], fill=col(c, .86 + .14 * (p % 2)))
            d.ellipse([u - z * .5, v - z * .45, u + z * .5, v + z * .45], fill=(250, 190, 50, 255))
    done(img, "flowers", 512)
    img, d = sheet()

    def twig(x, y, a, l, w_):
        if l < 22:
            return
        x2, y2 = x + np.cos(a) * l, y + np.sin(a) * l
        d.line([(x, y), (x2, y2)], fill=(104, 82, 74, 255), width=max(int(w_), 4))
        d.line([(x, y - w_ * .45), (x2, y2 - w_ * .45)], fill=(236, 244, 255, 255), width=max(int(w_ * .55), 3))
        for s_ in (-1, 1):
            twig(x2, y2, a + s_ * rng.uniform(.25, .6), l * rng.uniform(.66, .84), w_ * .72)
    for a in (-2.1, -1.57, -1.05):
        twig(S / 2, S - 10, a, S * .2, 22)
    done(img, "twigs")


# -------------------------------------------------------------- ambiances
def loop(s, n):
    """Raccorde la fin au début sur n échantillons."""
    s = np.array(s)
    k = np.linspace(0, 1, n)
    s[:n] = s[:n] * k + s[-n:] * (1 - k)
    return s[:-n]


def sounds():
    ma.rng = rng
    t = t_(12)
    swell = (0.5 + 0.5 * np.sin(2 * np.pi * t / 6 - 1.2)) ** 2.2
    wav("waves", hiss(12, 180, 1400) * (0.18 + swell) + hiss(12, 2500, 8000) * swell ** 2 * 0.35, 0.5)

    t = t_(10)  # jardin : ruisseau, oiseaux, bambou qui bascule
    s = hiss(10, 500, 3200) * (0.10 + 0.05 * np.sin(2 * np.pi * t * 0.7)) * (0.7 + 0.3 * np.sin(2 * np.pi * t * 5.3))
    for at, f, n in ((0.8, 3100, 4), (2.9, 3600, 3), (4.6, 2700, 5), (7.2, 3300, 4), (8.6, 4000, 2)):
        for i in range(n):
            q = t_(0.09)
            b = np.sin(2 * np.pi * (f * q + 2600 * np.sin(np.pi * q / .09) * q)) * np.sin(np.pi * q / .09) ** 2
            s[int((at + i * .15) * ma.SR):][:len(b)] += b * 0.22
    for at in (1.9, 6.4):
        b = bell(420, .3, 26) + .6 * bell(910, .3, 34)
        s[int(at * ma.SR):][:len(b)] += b * 0.5
    wav("garden", s, 0.5)

    t = t_(8)  # base lunaire : souffle des machines
    s = np.sin(2 * np.pi * 55 * t) * .5 + np.sin(2 * np.pi * 82.5 * t) * .3 + np.sin(2 * np.pi * 110.25 * t) * .2 * (1 + np.sin(2 * np.pi * t / 4))
    s += hiss(8, 90, 500) * .5
    for at in (1.0, 5.0):
        b = bell(1568, .5, 9)
        s[int(at * ma.SR):][:len(b)] += b * .12
    wav("hum", s, 0.45)

    # limonaire : « L'Entrée des gladiateurs » (Julius Fučík, 1897, domaine public)
    beat = 60 / 210
    tune = [76, 75, 76, 75, 74, 73, 74, 73, 72, 71, 72, 71, 70, 69, 68, 67,
            67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 72, 67, 72, 0, 60, 0]
    tune = tune + [x + 5 if x and i < 24 else x for i, x in enumerate(tune)]
    s = np.zeros(int(ma.SR * beat / 2 * len(tune)) + 1)

    def add(at, m, d, g):
        q = t_(d)
        f = 440 * 2 ** ((m - 69) / 12)
        env = np.minimum(q / .012, 1) * np.minimum((d - q) / .03, 1)
        w = sum(a * np.sin(2 * np.pi * f * h * q + .25 * np.sin(2 * np.pi * 6 * q)) for h, a in ((1, 1), (2, .5), (3, .28), (4, .2)))
        idx = (int(at * ma.SR) + np.arange(len(q))) % len(s)
        s[idx] += w * env * g
    for i, m in enumerate(tune):
        if m:
            add(i * beat / 2, m, beat * .46, .5)
    for i in range(len(tune) // 2):
        root = (48, 48, 48, 48, 43, 43, 43, 48)[i // 4 % 8] + (5 if i >= len(tune) // 4 else 0)
        if i % 2 == 0:
            add(i * beat, root, beat * .5, .7)
        else:
            for k in (12, 16, 19):
                add(i * beat, root + k, beat * .3, .22)
    wav("fair", s, 0.5)


def board():
    """Bois clair tiré des planches peintes : les couleurs données aux pièces restent vives."""
    a = np.asarray(Image.open(OUT / "floor.png").convert("RGB")).astype(float) / 255
    g = a.mean(2, keepdims=True)
    a = a / a.mean((0, 1)) * .3 + g / g.mean() * .7
    a = np.clip(.8 * a ** .62, 0, 1)
    Image.fromarray((a * 255).astype(np.uint8)).save(OUT / "board.png")
    (OUT / "board_n.png").write_bytes((OUT / "floor_n.png").read_bytes())
    register("board")
    register("board_n", 2)


if __name__ == "__main__":
    for i, (name, make) in enumerate({"sols": grounds, "plantes": plants, "sons": sounds, "bois": board}.items()):
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            rng = np.random.default_rng(21 + i)
            make()
