"""Toit alpin à deux pentes, commun au chalet et à la gare : charpente, ardoises, rives, neige, glaçons."""
import math

from forge import fbm, rng, rot, tint, v3

LOG, INNER, DARK = (0.95, 0.82, 0.7), (1, 0.93, 0.82), (0.62, 0.5, 0.42)
END = (1, 0.95, 0.84)
RED, CREAM = tint("b8322c"), tint("f3e6d0")


def gable_roof(m, apex, slope, eave, gable, drop=0.75):
    """Faîte le long de Z. apex : altitude du dessous au faîte ; eave, gable : débords en X et Z.
    drop : recul maximal de la neige au-dessus de l'égout."""
    tilt = math.degrees(math.atan(slope))

    def under(x):
        return apex - abs(x) * slope

    def snow(u, v):
        z, t = u * 2 - 1, v * 2 - 1
        wave = 0.5 + 0.8 * fbm(z * 2.2, 3 * math.copysign(1, t), 1.7)
        edge = eave + 0.1 - drop * min(max(wave, 0), 1) ** 1.5
        x = math.copysign(abs(t) ** 0.85, t) * edge
        gz = gable + 0.07 + 0.05 * fbm(x * 1.3, z * 5, 9) - 0.14 * max(fbm(x * 0.9, math.copysign(2, z), 5), 0)
        zz = math.copysign(abs(z) ** 0.9, z) * gz
        fall = (max(1 - abs(t) ** 7, 0) ** 0.5) * (max(1 - abs(z) ** 12, 0) ** 0.5)
        thick = (0.2 + 0.07 * fbm(x * 0.9, zz * 0.9, 4) + 0.05 * abs(t)) * fall
        over = max(abs(x) - eave, 0) + max(abs(zz) - gable, 0)
        low = under(x) + 0.095 - 0.04 * math.exp(-(x / 0.25) ** 2) + (0.05 if fall < 0.01 else 0) - over * 0.5
        return (x, low, zz), (x + math.copysign(thick * 0.35, x) * abs(t), low + thick + 0.012, zz)

    length = math.hypot(eave, eave * slope)
    for s in (-1, 1):
        r = rot((0, 0, 1), -s * tilt)
        rafters = round(2 * gable)
        for i in range(rafters):
            z = (i - (rafters - 1) / 2) * (2 * gable - 0.6) / (rafters - 1)
            a, b = v3(s * 0.06, under(0) - 0.05, z), v3(s * (eave - 0.08), under(eave - 0.08) - 0.05, z)
            m.beam("wood", a, b, 0.1, 0.12, tint(DARK, 1.2), bevel=0.012)
        with m.details():
            for i in range(12):  # voliges
                x = (i + 0.5) / 12 * eave
                m.box("wood", (s * x, under(x) + 0.03, 0), (length / 12 - 0.008, 0.035, 2 * gable - 0.1), tint(INNER, rng.uniform(0.6, 0.78)), r, 0.005, 2)
        m.solid(v3(s * eave / 2, under(eave / 2) + 0.14, 0), (length, 0.24, 2 * gable), r)

        # ardoises : un rang de texture = un rang de géométrie, chaque rang chevauche le suivant
        step = 1 / 0.32 / 12
        down = v3(s, -slope, 0) / math.hypot(1, slope)
        up = v3(s * slope, 1, 0) / math.hypot(1, slope)
        top = v3(0, under(0) + 0.055, 0)
        segs = 4
        for k in range(math.ceil(length / step)):
            s1 = length + 0.05 - k * step
            s0 = max(s1 - step - 0.05, 0.0)
            lift = [0.05 + 0.012 * fbm(j * 0.9, k * 1.7, s) for j in range(segs + 1)]
            v, uv, no, f = [], [], [], []
            for j in range(segs + 1):
                z = -gable + 2 * gable * j / segs
                t = z * 0.32 * -s
                row = -k / 12 - 0.002
                q = [top + down * s0 + up * 0.012, top + down * s1 + up * lift[j], top + down * s1, top + down * s0]
                pts = [q[0], q[1], q[1], q[2], q[2], q[3], q[3], q[0]]
                nn = [up, up, down, down, -up, -up, -down, -down]
                vv = [row - (s1 - s0) * 0.32, row, row, row - 0.012, row, row - 0.08, row, row - 0.01]
                for p, a, b in zip(pts, nn, vv):
                    v.append(p + v3(0, 0, z))
                    no.append(a)
                    uv.append((t, b))
            for j in range(segs):
                for q in range(4):
                    a = j * 8 + q * 2
                    f.append((a + 1, a + 9, a + 8, a) if s < 0 else (a, a + 8, a + 9, a + 1))
            for j, sg in ((0, -1), (segs, 1)):  # tranches
                b = len(v)
                for q in (0, 1, 3, 5):
                    v.append(v[j * 8 + q])
                    no.append((0, 0, sg))
                    uv.append(uv[j * 8 + q])
                f.append((b + 3, b + 2, b + 1, b) if (sg > 0) != (s < 0) else (b, b + 1, b + 2, b + 3))
            m.add("roof", v, f, no, uv, tint((1, 1, 1), rng.uniform(0.88, 1.08)))
        for sz in (-1, 1):  # planches de rive et leur festonnage
            a, b = v3(0, under(0), sz * gable), v3(s * (eave + 0.04), under(eave + 0.04), sz * gable)
            m.beam("plaster", a, b, 0.05, 0.24, RED, bevel=0.0121)
            with m.details():
                n = round(length / 0.36)
                for i in range(n):
                    p = a + (b - a) * (i + 0.9) / (n + 0.6)
                    m.box("plaster", p + v3(0, -0.145, sz * 0.002), (0.17, 0.17, 0.045), RED, rot((0, 0, 1), 45 - s * tilt), 0.012)
                m.beam("plaster", a + v3(0, 0.09, sz * 0.03), b + v3(0, 0.09, sz * 0.03), 0.02, 0.05, CREAM, bevel=0.006)
        x = s * (eave + 0.02)
        m.beam("wood", (x, under(eave), -gable), (x, under(eave), gable), 0.05, 0.14, DARK)
        z = -gable + 0.2
        while z < gable - 0.1:  # glaçons sous l'égout, groupés
            if fbm(z * 1.1, s * 3, 0) > -0.25:
                m.icicle((s * (eave + 0.045), under(eave) - 0.06, z), rng.uniform(0.12, 0.5), rng.uniform(0.022, 0.04))
            z += rng.uniform(0.12, 0.4)
    for sz in (-1, 1):  # épis de faîtage
        m.lathe("plaster", (0, under(0) - 0.32, sz * (gable + 0.01)), [(0, 0), (0.05, 0.05), (0.07, 0.14), (0.04, 0.24), (0.055, 0.3), (0.04, 0.62), (0.075, 0.7), (0.05, 0.8), (0, 0.98)], 7, CREAM, smooth=True)
    m.sheet("snow", 20, 18, snow)
