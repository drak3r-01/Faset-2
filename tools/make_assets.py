#!/usr/bin/env python3
"""Génère toutes les textures et tous les sons du jeu (numpy + pillow).

Usage : python3 tools/make_assets.py
Textures : RGB = couleur. Fichier *_n : normale (vert vers le haut).
"""
import wave
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets"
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


def textures():
    h = noise(2.2) * 0.7 + noise(0.6, 20) * 0.3
    save("snow", ramp(h, (214, 226, 242), (240, 246, 253), (255, 255, 255)), h, 7)

    e, _ = voronoi(14)
    warp = noise(2.0)
    crack = np.clip(1 - np.abs(e + (warp - 0.5) * 0.05) / 0.006, 0, 1)
    h = noise(2.4)
    save("ice", ramp(h, (88, 156, 204), (142, 203, 232), (196, 232, 246)) + crack[..., None] * 60,
         h * 0.4 - crack * 0.25, 5)

    k = 6
    row = np.floor(X * k).astype(int)
    fx = (X * k) % 1
    grain = noise(1.8)
    stretched = np.repeat(grain[::16, :], 16, 0)
    stretched = (stretched + np.roll(stretched, 5, 0) + np.roll(stretched, 10, 0)) / 3
    gap = np.clip(np.minimum(fx, 1 - fx) / 0.05, 0, 1)
    tone = rng.random(k)[row]
    h = gap * 0.8 + stretched * 0.35
    rgb = ramp(stretched * 0.6 + tone * 0.4, (104, 66, 42), (150, 98, 60), (188, 130, 82))
    save("wood", rgb * (0.45 + 0.55 * gap)[..., None], h, 9)

    e, tone = bricks(10, 5, 0.008)
    n = noise(1.4)
    rgb = ramp(tone * 0.7 + n * 0.3, (134, 58, 48), (172, 80, 62), (198, 104, 78))
    save("brick", rgb * e[..., None] + np.array([196, 188, 182]) * (1 - e)[..., None], e * 0.9 + n * 0.3, 7)

    e, cell = voronoi(30)
    m = np.clip(e / 0.018, 0, 1)
    n = noise(1.6)
    tone = rng.random(30)[cell]
    rgb = ramp(tone * 0.5 + n * 0.5, (92, 100, 118), (130, 138, 154), (166, 174, 188))
    save("stone", rgb * (0.5 + 0.5 * m)[..., None], m * 0.8 + n * 0.4, 8)

    # roche : couches de bruit, sans maçonnerie
    n = noise(2.0)
    r = 1 - np.abs(noise(2.2) - 0.5) * 2
    save("rock", ramp(n * 0.6 + r * 0.4, (70, 76, 92), (112, 118, 134), (156, 162, 176)), n + r * 0.6, 10)

    e, tone = bricks(12, 8, 0.01)
    fy = (Y * 12) % 1
    rgb = ramp(tone, (108, 44, 44), (138, 56, 52), (158, 74, 62))
    save("roof", rgb * (0.55 + 0.45 * e)[..., None], fy * 0.8 + e * 0.3, 7)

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


if __name__ == "__main__":
    textures()
    sounds()
    print("ok", sum(1 for _ in OUT.iterdir()), "fichiers")
