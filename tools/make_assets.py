#!/usr/bin/env python3
"""Fabrique toutes les textures et tous les sons du jeu (numpy + pillow).

Les images peintes de art/ sont mises au format du jeu, le reste est généré.

Usage : python3 tools/make_assets.py
Textures : RGB = couleur. Fichier *_n : normale (vert vers le haut).
"""
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT, ART = ROOT / "assets", ROOT / "art"
N = 512
rng = np.random.default_rng(7)
Y, X = np.mgrid[0:N, 0:N] / N


# ---------------------------------------------------------------- textures
def noise(beta=2.0, lo=1, hi=N):
    """Bruit fractal qui se répète sans raccord, normalisé entre 0 et 1."""
    f = np.hypot(*np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N))
    amp = np.where((f >= lo) & (f <= hi), 1.0 / np.maximum(f, 1) ** (beta / 2 + 0.5), 0)
    z = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * amp).real
    lo_, hi_ = np.percentile(z, [1, 99])
    return np.clip((z - lo_) / (hi_ - lo_), 0, 1)


def ramp(t, *cols):
    t = np.clip(t, 0, 1) * (len(cols) - 1)
    c = np.array(cols, float)
    i = np.minimum(t.astype(int), len(cols) - 2)
    return c[i] + (c[i + 1] - c[i]) * (t - i)[..., None]


def save(name, rgb, height, strength):
    Image.fromarray(np.uint8(np.clip(rgb, 0, 255))).save(OUT / f"{name}.png")
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.stack([-dx, dy, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(np.uint8(n * 127.5 + 127.5)).save(OUT / f"{name}_n.png")


def voronoi(n):
    p = rng.random((n, 2))
    d = np.full((n * 9, N, N), 9.0, np.float32)
    for k, (ox, oy) in enumerate((a, b) for a in (-1, 0, 1) for b in (-1, 0, 1)):
        for i in range(n):
            d[k * n + i] = np.hypot(X - p[i, 0] - ox, Y - p[i, 1] - oy)
    order = np.argsort(d, 0)[:2]
    s = np.take_along_axis(d, order, 0)
    return s[1] - s[0], order[0] % n


def bricks(rows, cols, gap):
    r = np.floor(Y * rows)
    u = X * cols + (r % 2) * 0.5
    fx, fy = u % 1, (Y * rows) % 1
    edge = np.minimum(np.minimum(fx, 1 - fx) / cols, np.minimum(fy, 1 - fy) / rows)
    tone = rng.random((rows, cols))[r.astype(int), np.floor(u).astype(int) % cols]
    return np.clip(edge / gap, 0, 1), tone


def painted():
    """Textures peintes de art/ : raccord des bords et relief déduit de l'image."""
    # nom : force du relief, hauteur donnée à la neige dessinée (creux des pierres, dessus du toit)
    for name, (strength, snow_h) in {"snow": (5, None), "path": (7, None), "rock": (6, None), "ice": (2, None),
                                     "wood": (6, 0.5), "stone": (8, 0.25), "bark": (8, 0.2), "roof": (7, None)}.items():
        a = np.asarray(Image.open(ART / f"{name}.jpg").convert("RGB"), float)
        for axis in (0, 1):  # l'écart entre deux bords opposés est réparti sur 48 pixels
            a = np.moveaxis(a, axis, 0).copy()
            gap = (a[0] - a[-1]) / 2
            fade = (1 - np.arange(48) / 48)[:, None, None] ** 2
            a[:48] -= gap * fade
            a[-48:] += gap * fade[::-1]
            a = np.moveaxis(a, 0, axis)
        lum = a.mean(-1) / 255
        h = lum
        if snow_h is not None:
            snow = np.clip((lum - 0.6) / 0.15, 0, 1) * np.clip((a[..., 2] - a[..., 0]) / 12 + 1, 0, 1)
            h = lum * (1 - snow) + snow_h * snow
            if name == "wood":  # les mêmes planches à l'abri, joints sombres à la place de la neige
                bare = np.asarray(Image.fromarray(np.uint8(np.clip(a[..., 2] - a[..., 0] + 40, 0, 40) * 6)).filter(
                    ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1)), float)[..., None] / 240
                save("floor", a * (1 - bare) + np.array([74, 50, 38]) * bare, lum * (1 - bare[..., 0]), strength)
        tiled = Image.fromarray(np.uint8(np.pad(h, 8, "wrap") * 255)).filter(ImageFilter.GaussianBlur(1.6))
        save(name, a, np.asarray(tiled, float)[8:-8, 8:-8] / 255, strength)


def textures():
    painted()
    e, tone = bricks(10, 5, 0.008)
    n = noise(1.4)
    rgb = ramp(tone * 0.7 + n * 0.3, (134, 58, 48), (172, 80, 62), (198, 104, 78))
    save("brick", rgb * e[..., None] + np.array([196, 188, 182]) * (1 - e)[..., None], e * 0.9 + n * 0.3, 7)

    # crépi des façades, tôle ondulée des conteneurs, pavés enneigés
    n, f = noise(2.0), noise(0.7, 24)
    save("plaster", ramp(n * 0.6 + f * 0.4, (206, 196, 180), (232, 224, 210), (248, 243, 232)), n * 0.3 + f * 0.5, 5)
    wave_ = 0.5 + 0.5 * np.sin(X * 2 * np.pi * 8)
    rust = np.clip((noise(2.0) - 0.88) * 7, 0, 1)[..., None]
    rgb = ramp(noise(1.6) * 0.5 + wave_ * 0.3, (176, 180, 186), (214, 218, 222), (240, 242, 245))
    save("metal", rgb * (1 - rust) + np.array([128, 78, 52]) * rust, wave_ * 1.6 + noise(1.0) * 0.1, 9)
    e, cell = voronoi(70)
    m = np.clip(e / 0.02, 0, 1) ** 0.6
    tone = rng.random(70)[cell]
    n = noise(1.5)
    rgb = ramp(tone * 0.6 + n * 0.4, (104, 100, 104), (142, 136, 136), (178, 170, 166))
    save("cobble", rgb * m[..., None] + np.array([226, 234, 244]) * (1 - m)[..., None], m + n * 0.25, 8)
    foliage()

    # bruit pour l'eau, les nuages et le vent : deux échelles + une normale de vagues
    a, b = noise(1.8, 2), noise(1.6, 4)
    Image.fromarray(np.uint8(np.stack([a, b, noise(2.6, 1, 40)], -1) * 255)).save(OUT / "noise.png")
    w = noise(2.4, 3, 40)
    dx = (np.roll(w, -1, 1) - np.roll(w, 1, 1)) * 12
    dy = (np.roll(w, -1, 0) - np.roll(w, 1, 0)) * 12
    n = np.stack([-dx, dy, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(np.uint8(n * 127.5 + 127.5)).save(OUT / "waves_n.png")

    # éclat de neige (impact sur les murs et sur l'écran) et flocon doux
    y, x = np.mgrid[-1:1:256j, -1:1:256j]
    r, t = np.hypot(x, y), np.arctan2(y, x)
    edge = 0.52 + 0.1 * np.sin(t * 5 + 1) + 0.08 * np.sin(t * 9 + 2) + 0.06 * np.sin(t * 17)
    a = np.clip((edge - r) / 0.1, 0, 1)
    for _ in range(26):
        q, d = rng.random() * 2 * np.pi, 0.55 + rng.random() * 0.38
        a = np.maximum(a, np.clip((0.02 + rng.random() * 0.05 - np.hypot(x - d * np.cos(q), y - d * np.sin(q))) / 0.02, 0, 1))
    img = np.dstack([np.full((256, 256), 246), np.full((256, 256), 250), np.full((256, 256), 255), a * 255])
    Image.fromarray(np.uint8(img)).save(OUT / "splat.png")
    a = np.clip(1 - r, 0, 1) ** 1.6
    img = np.dstack([np.full((256, 256), 255)] * 3 + [a * 255])
    Image.fromarray(np.uint8(img)).resize((64, 64), Image.LANCZOS).save(OUT / "flake.png")


def bleed(img):
    """Étend la couleur sous les zones transparentes : pas de liseré sombre au loin."""
    a = np.asarray(img, float)
    rgb, w = a[..., :3] * a[..., 3:] / 255, a[..., 3:] / 255
    out, seen = rgb.copy(), w.copy()
    for r in (2, 6, 20, 60):
        blur = lambda z: np.asarray(Image.fromarray(np.uint8(z)).filter(ImageFilter.BoxBlur(r)), float)
        bw = blur(w[..., 0] * 255)[..., None] / 255
        bc = np.dstack([blur(rgb[..., i]) for i in range(3)])
        miss = seen < 0.02
        out = np.where(miss, bc / np.maximum(bw, 1e-4), out)
        seen = np.where(miss, bw, seen)
    out = np.where(w > 0.02, a[..., :3], np.clip(out, 0, 255))
    return Image.fromarray(np.uint8(np.dstack([out, a[..., 3]])))


def foliage():
    """Cartes de végétation : branche de sapin enneigée (base en bas), herbe, houx."""
    S = 1024
    img = Image.new("RGBA", (S, S))
    d = ImageDraw.Draw(img)

    def needles(x0, y0, x1, y1, n, length, snowy):
        dx, dy = x1 - x0, y1 - y0
        ln = np.hypot(dx, dy)
        ux, uy = dx / ln, dy / ln
        for i in range(n):
            k = rng.random()
            side = 1 if rng.random() < 0.5 else -1
            ang = side * rng.uniform(0.45, 1.0)
            c, s_ = np.cos(ang), np.sin(ang)
            nx, ny = ux * c - uy * s_, ux * s_ + uy * c
            l = length * rng.uniform(0.6, 1.1) * (1 - 0.35 * k)
            px, py = x0 + dx * k, y0 + dy * k
            g = rng.uniform(0.65, 1.15)
            col = (int(46 * g), int(96 * g), int(66 * g), 255)
            if rng.random() < snowy:
                w = int(rng.uniform(205, 250))
                col = (w - 8, w - 3, 255, 255)
            d.line([(px, py), (px + nx * l, py + ny * l)], fill=col, width=int(rng.uniform(3, 6)))

    def snow_on(x0, y0, x1, y1, r):
        """Neige en paquets irréguliers posés sur un rameau, ombrée dessous."""
        n = max(int(np.hypot(x1 - x0, y1 - y0) / (r * 0.75)), 1)
        blobs = [(x0 + (x1 - x0) * k, y0 + (y1 - y0) * k, r * rng.uniform(0.5, 1.15) * (1 - 0.45 * k))
                 for k in (np.arange(n) + rng.random(n) * 0.6) / n if rng.random() < 0.72]
        for dy, col in ((9, (158, 186, 224, 255)), (0, (240, 246, 255, 255))):
            for x, y, q in blobs:
                d.ellipse([x - q, y - q * 0.8 + dy, x + q, y + q * 0.8 + dy], fill=col)

    twigs = []
    for i in range(10):
        k = i / 10
        y = S - 60 - k * (S - 190)
        reach = S * 0.45 * (1 - k) ** 0.8 * min(1, 0.55 + k * 2.5) + 45
        for side in (-1, 1):
            r = reach * rng.uniform(0.88, 1.08)
            end = (S / 2 + side * r, y - r * rng.uniform(0.5, 0.72))
            twigs.append((S / 2, y, *end))
            for q in (0.35, 0.6, 0.82):  # ramilles
                bx, by = S / 2 + (end[0] - S / 2) * q, y + (end[1] - y) * q
                l = r * 0.3 * (1.15 - q)
                twigs.append((bx, by, bx + side * l * 0.35, by - l))
                twigs.append((bx, by, bx + side * l, by + l * 0.12))
    d.line([(S / 2, S), (S / 2, 60)], fill=(84, 62, 48, 255), width=16)
    for t in twigs:
        d.line([t[:2], t[2:]], fill=(84, 62, 48, 255), width=7)
        needles(*t, int(np.hypot(t[2] - t[0], t[3] - t[1]) * 0.8), 44, 0.05)
    needles(S / 2, S, S / 2, 40, 520, 56, 0.05)
    for t in twigs:
        snow_on(*t, 19)
    snow_on(S / 2, S - 30, S / 2, 70, 27)
    bleed(img).resize((512, 512), Image.LANCZOS).save(OUT / "branch.png")

    img = Image.new("RGBA", (S, S))
    d = ImageDraw.Draw(img)
    for i in range(150):
        x = rng.normal(S / 2, S * 0.13)
        lean, h = rng.normal(0, 0.28) + (x - S / 2) / S * 1.2, rng.uniform(0.4, 0.97) * S
        g = rng.uniform(0.75, 1.1)
        base = np.array([[176, 150, 96], [150, 132, 90], [196, 176, 128]][rng.integers(3)]) * g
        pts = [(x + lean * h * (t ** 1.8), S - h * t) for t in np.linspace(0, 1, 9)]
        for a, b, w in zip(pts, pts[1:], np.linspace(11, 3, 8)):
            t = 1 - a[1] / S
            c = base * (1 - t * 0.5) + np.array([236, 243, 255]) * t * 0.5  # givre au bout
            d.line([a, b], fill=(*np.uint8(np.clip(c, 0, 255)).tolist(), 255), width=int(w))
    bleed(img).resize((256, 256), Image.LANCZOS).save(OUT / "grass.png")

    img = Image.new("RGBA", (S, S))
    d = ImageDraw.Draw(img)
    for i in range(170):
        r, q = S * 0.44 * rng.random() ** 0.5, rng.random() * 2 * np.pi
        x, y, a, l = S / 2 + r * np.cos(q), S / 2 + r * np.sin(q), rng.random() * 2 * np.pi, rng.uniform(55, 95)
        g = rng.uniform(0.6, 1.15)
        col = (int(36 * g), int(92 * g), int(58 * g), 255) if rng.random() < 0.72 else (232, 240, 252, 255)
        ca, sa = np.cos(a), np.sin(a)
        shape = [(0, -1), (0.25, -0.55), (0.42, -0.5), (0.24, -0.1), (0.44, 0.1), (0.2, 0.45), (0, 1),
                 (-0.2, 0.45), (-0.44, 0.1), (-0.24, -0.1), (-0.42, -0.5), (-0.25, -0.55)]
        d.polygon([(x + (u * ca - v * sa) * l * 0.62, y + (u * sa + v * ca) * l * 0.62) for u, v in shape], fill=col)
    for i in range(26):
        x, y = S / 2 + rng.normal(0, S * 0.17, 2)
        d.ellipse([x - 17, y - 17, x + 17, y + 17], fill=(214, 40, 46, 255))
        d.ellipse([x - 9, y - 11, x - 1, y - 3], fill=(255, 170, 160, 255))
    bleed(img).resize((512, 512), Image.LANCZOS).save(OUT / "holly.png")

    # voile de givre et poussières pour les halos de lumière (saletés d'objectif)
    img = Image.new("L", (512, 288))
    d = ImageDraw.Draw(img)
    for i in range(110):
        x, y, r = rng.random() * 512, rng.random() * 288, rng.uniform(2, 26)
        d.ellipse([x - r, y - r, x + r, y + r], fill=int(rng.uniform(25, 120)))
    img.filter(ImageFilter.GaussianBlur(2.5)).convert("RGB").save(OUT / "lens.png")


# -------------------------------------------------------------------- sons
SR = 44100


def t_(d):
    return np.arange(int(SR * d)) / SR


def hiss(d, lo, hi):
    """Bruit filtré entre lo et hi Hz (se boucle sans clic)."""
    n = int(SR * d)
    s = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    z = np.fft.irfft(s * np.exp(-((np.log2(np.maximum(f, 1)) - np.log2((lo * hi) ** 0.5)) / np.log2(hi / lo) * 2) ** 2), n)
    return z / np.abs(z).max()


def wav(name, s, vol=0.8):
    s = np.asarray(s) / max(np.abs(s).max(), 1e-6) * vol
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1), w.setsampwidth(2), w.setframerate(SR)
        w.writeframes(np.int16(s * 32767).tobytes())


def bell(f, d, k=5.0):
    t = t_(d)
    return sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t * k * q)
               for m, a, q in ((1, 1, 1), (2.0, .35, 1.6), (3.01, .2, 2.4), (5.4, .1, 4)))


def crunch(d, seed_gain=1.0):
    t = t_(d)
    grains = np.repeat(rng.random(len(t) // 180 + 1) ** 3, 180)[:len(t)]
    return hiss(d, 900, 5000) * grains * np.sin(np.pi * np.clip(t / d, 0, 1)) ** 0.7 * seed_gain


def sounds():
    t = t_(0.22)
    wav("throw", hiss(0.22, 500, 2600) * np.sin(np.pi * t / 0.22) ** 2, 0.5)
    t = t_(0.3)
    wav("splat", crunch(0.3) * np.exp(-t * 14) * 3 + np.sin(2 * np.pi * 95 * t) * np.exp(-t * 32), 0.8)
    t = t_(0.7)
    wav("boom", hiss(0.7, 60, 900) * np.exp(-t * 7) + np.sin(2 * np.pi * (70 - 30 * t) * t) * np.exp(-t * 8), 0.95)
    wav("hit", bell(1320, 0.18, 22) + 0.5 * bell(1980, 0.18, 26), 0.45)
    s = np.zeros(int(SR * 0.7))
    for i, f in enumerate((1047, 1319, 1568, 2093)):
        b = bell(f, 0.45, 9)
        s[int(i * 0.06 * SR):][:len(b)] += b
    wav("kill", s, 0.6)
    t = t_(0.35)
    wav("hurt", np.sin(2 * np.pi * (190 - 160 * t) * t) * np.exp(-t * 11) + crunch(0.35) * 0.8, 0.8)
    for i in range(3):
        wav(f"step{i}", crunch(0.16), 0.35)
    t = t_(0.18)
    wav("jump", hiss(0.18, 300, 1500) * np.exp(-t * 18), 0.4)
    t = t_(0.55)
    wav("slide", hiss(0.55, 700, 4500) * np.exp(-t * 5), 0.5)
    wav("reload", np.concatenate([crunch(0.22), np.zeros(2500), crunch(0.26)]), 0.5)
    t = t_(0.5)
    wav("wall", crunch(0.5) + np.sin(2 * np.pi * 70 * t) * np.exp(-t * 12) * 0.6, 0.8)
    wav("click", bell(880, 0.09, 40), 0.35)
    t = t_(6)
    wav("wind", hiss(6, 150, 900) * (0.65 + 0.35 * np.sin(2 * np.pi * t / 3)), 0.5)

    # « Vive le vent » (James Pierpont, 1857, domaine public) en boîte à musique
    note = {"C": 60, "D": 62, "E": 64, "F": 65, "G": 67, "A": 69, "B": 71, "c": 72, "d": 74, "e": 76, "f": 77, "g": 79}
    song = ("E1 E1 E2 E1 E1 E2 E1 G1 C1.5 D.5 E4 F1 F1 F1.5 F.5 F1 E1 E1 E.5 E.5 E1 D1 D1 E1 D2 G2 "
            "E1 E1 E2 E1 E1 E2 E1 G1 C1.5 D.5 E4 F1 F1 F1.5 F.5 F1 E1 E1 E.5 E.5 G1 G1 F1 D1 C4 "
            "G1 e1 d1 c1 G4 G1 e1 d1 c1 A4 A1 f1 e1 d1 B4 g1 g1 f1 d1 e4 "
            "G1 e1 d1 c1 G4 G1 e1 d1 c1 A4 A1 f1 e1 d1 g1 g1 g1 g1 A1 g1 f1 d1 c4").split()
    bass = "C C C C F C G G C C C C F C G C C C F F G G C C C C F F G G G C".split()
    beat = 60 / 172
    total = sum(float(x[1:]) for x in song) * beat
    s = np.zeros(int(SR * total))
    def add(at, w, g):  # la fin d'une note déborde sur le début : boucle parfaite
        idx = (int(at * SR) + np.arange(len(w))) % len(s)
        s[idx] += w * g
    hz = lambda m: 440 * 2 ** ((m - 69) / 12)
    p = 0.0
    for x in song:
        add(p, bell(hz(note[x[0]] + 12), 1.4, 4), 1)
        p += float(x[1:]) * beat
    chords = {"C": (48, 55, 64), "F": (53, 57, 60), "G": (43, 55, 59)}
    for i in range(int(round(total / beat / 4))):
        c = chords[bass[i % len(bass)]]
        for j, m in enumerate((c[0], c[1], c[2], c[1])):
            add((i * 4 + j) * beat, bell(hz(m), 0.9, 5), 0.38)
    for i in range(int(round(total / beat)) * 2):
        w = hiss(0.05, 6000, 12000) * np.exp(-t_(0.05) * 90)
        add(i * beat / 2, w, 0.13 if i % 2 else 0.22)
    wav("music", s, 0.6)


def powers():
    """Sons et images des pouvoirs et des cadeaux."""
    t = t_(0.35)
    wav("dash", hiss(0.35, 400, 4000) * np.sin(np.pi * (t / 0.35) ** 0.5) ** 2, 0.7)
    t = t_(0.7)
    sweep = np.sin(2 * np.pi * (220 * t + 420 * t ** 2)) * np.exp(-t * 4)
    wav("power", sweep + 0.5 * bell(660, 0.7, 6) + 0.4 * hiss(0.7, 200, 2000) * np.exp(-t * 6), 0.7)
    s = np.zeros(int(SR * 0.6))
    for i, f in enumerate((784, 988, 1175, 1568)):
        b = bell(f, 0.35, 9)
        s[int(i * 0.05 * SR):][:len(b)] += b
    wav("pickup", s, 0.55)
    t = t_(0.9)
    s = hiss(0.9, 2500, 11000) * np.exp(-t * 5) * 0.5
    for i in range(9):
        b = bell(rng.uniform(1800, 4200), 0.4, 14)
        s[int(rng.uniform(0, 0.45) * SR):][:len(b)] += b * 0.4
    wav("frost", s, 0.65)
    wav("head", bell(1760, 0.28, 14) + 0.7 * bell(2637, 0.28, 16) + 0.3 * crunch(0.28), 0.55)

    # rosace de givre : branches qui se divisent depuis le centre
    S = 1024
    img = Image.new("RGBA", (S, S))
    d = ImageDraw.Draw(img)

    def grow(x, y, a, l, w):
        if l < 16:
            return
        x2, y2 = x + np.cos(a) * l, y + np.sin(a) * l
        d.line([(x, y), (x2, y2)], fill=(236, 250, 255, 235), width=max(int(w), 2))
        for k in (-1, 1):
            grow(x + (x2 - x) * 0.55, y + (y2 - y) * 0.55, a + k * 1.0, l * rng.uniform(0.35, 0.5), w * 0.6)
        grow(x2, y2, a + rng.normal(0, 0.16), l * rng.uniform(0.72, 0.9), w * 0.8)
    for i in range(16):
        grow(S / 2, S / 2, 2 * np.pi * (i + rng.uniform(-.2, .2)) / 16, S * 0.115, 11)
    a = np.asarray(img, float)
    y, x = np.mgrid[-1:1:S * 1j, -1:1:S * 1j]
    r = np.hypot(x, y)
    base = np.clip((1 - r) / 0.12, 0, 1) * (0.42 + 0.2 * np.sin(r * 26))
    alpha = np.maximum(a[..., 3] / 255 * np.clip((1 - r) / 0.06, 0, 1), base)
    rgb = np.where(a[..., 3:] > 0, a[..., :3], np.array([150, 214, 250]))
    Image.fromarray(np.uint8(np.dstack([rgb, alpha * 255]))).resize((512, 512), Image.LANCZOS).save(OUT / "frost.png")


if __name__ == "__main__":
    import sys
    # « make_assets.py powers » ne refait que ce groupe ; le hasard repart de zéro à chaque groupe
    groups = {"textures": textures, "sounds": sounds, "powers": powers}
    for i, (name, make) in enumerate(groups.items()):
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            if i > 1:
                rng = np.random.default_rng(7 + i)
            make()
    print("ok", sum(1 for _ in OUT.iterdir()), "fichiers")
