"""Rochers sculptés : facettes taillées, éclats et fissures, puis cuisson des détails
(couleur peinte et relief) sur un maillage léger. Rayon 1 m, hauteur 1,1 m, fermé jusqu'à -0,6."""
import math
import sys

import bpy
import numpy as np
from PIL import Image

from forge import OUT, reset, unit, write

SIZE = 1024
ROCK = np.asarray(Image.open(OUT.parent / "art" / "rock.jpg").convert("RGB").resize((1024, 1024), Image.LANCZOS)).astype(float) / 255


def noise3(p, seed, octaves=4, freq=1.0):
    """Bruit de valeur lissé, vectorisé."""
    out, amp, tot = np.zeros(len(p)), 1.0, 0.0
    for o in range(octaves):
        q = p * freq + seed * 17.31 + o * 5.7
        i = np.floor(q).astype(np.int64)
        f = q - i
        f = f * f * (3 - 2 * f)
        acc = 0
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    h = ((i[:, 0] + dx) * 374761393 + (i[:, 1] + dy) * 668265263 + (i[:, 2] + dz) * 2147483647) & 0xffffffff
                    h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
                    w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                    acc = acc + w * (((h ^ (h >> 16)) & 0xffff) / 65535.0)
        out += amp * (acc - 0.5) * 2
        tot += amp
        amp *= 0.5
        freq *= 2.1
    return out / tot


def unit_rows(a):
    return a / np.maximum(np.linalg.norm(a, axis=1, keepdims=True), 1e-9)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def sculpt(d, seed, tall):
    """Rayon dans chaque direction : réunion de cinq blocs taillés par des plans (facettes franches).
    Renvoie aussi le ton de la facette, la proximité d'une arête et celle d'un creux entre blocs."""
    g = np.random.default_rng(seed)
    warp = d + 0.05 * np.stack([noise3(d, seed + k, 3, 2.0) for k in range(3)], 1)
    blocks = []
    for b in range(5):
        sides = 8 if b else 9
        a = (np.arange(sides) + g.uniform(-0.32, 0.32, sides)) / sides * math.tau
        up = g.uniform(-0.05, 0.6, sides)
        flank = np.stack([np.cos(a), up, np.sin(a)], 1)
        a2 = (np.arange(6) + g.uniform(-0.4, 0.4, 6)) / 6 * math.tau
        crown = np.stack([np.cos(a2), g.uniform(0.7, 1.7, 6), np.sin(a2)], 1)
        cap = np.array([[g.uniform(-.2, .2), 1, g.uniform(-.2, .2)], [0, -1, 0]])
        n = np.concatenate([flank, crown, cap])
        n /= np.linalg.norm(n, axis=1, keepdims=True)
        h = np.concatenate([g.uniform(0.78, 1.0, sides), g.uniform(0.8, 0.98, 6) * tall ** 0.5, [0.78 * tall, 0.7]])
        if b:
            t = b * 1.7 + g.uniform(-0.4, 0.4)
            size, out, low = ((0.8, 0.34, -0.02), (0.68, 0.46, -0.2), (0.6, 0.52, -0.38), (0.5, 0.6, -0.42))[b - 1]
            h = h * size + n @ np.array((math.cos(t) * out, low, math.sin(t) * out))
            h[-1] = 0.7  # tous les blocs descendent aussi bas
        dist = np.maximum(h, 0.15)[None] / np.maximum(warp @ n.T, 0.04)
        k, k2 = np.argpartition(dist, 1, axis=1)[:, :2].T
        two = np.stack([dist.min(1), np.partition(dist, 1, axis=1)[:, 1]], 1)
        bend = 1 - np.einsum("ij,ij->i", n[k], n[k2])  # une arête peu marquée n'a pas de liseré
        gap = (two[:, 1] - two[:, 0]) / np.clip(bend * 2.2, 0.02, 1)
        k = np.argmin(dist, 1)
        blocks.append((two[:, 0] - 0.025 * np.exp(-(two[:, 1] - two[:, 0]) / 0.03), g.uniform(-1, 1, len(h))[k], gap))
    r = np.stack([q[0] for q in blocks], 1)
    k = np.argmax(r, 1)
    pick = np.arange(len(d))
    top = np.sort(r, 1)
    return top[:, 2], np.stack([q[1] for q in blocks], 1)[pick, k], np.stack([q[2] for q in blocks], 1)[pick, k], top[:, 2] - top[:, 1]


def chips(p, seed, count, tilt, bowl):
    """Éclats : chaque point suit le plan incliné de son éclat, les plans se coupent en arêtes nettes."""
    g = np.random.default_rng(seed + 500)
    s = p[g.choice(len(p), count, replace=False)]
    t = g.normal(size=(count, 3)) * tilt
    best = np.full((len(p), 2), np.inf)
    who = np.zeros(len(p), int)
    for i in range(count):
        q = p - s[i]
        h = q @ t[i] + bowl * np.einsum("ij,ij->i", q, q)
        closer = h < best[:, 0]
        best[:, 1] = np.where(closer, best[:, 0], np.minimum(best[:, 1], h))
        best[:, 0] = np.where(closer, h, best[:, 0])
        who[closer] = i
    return best[:, 0], best[:, 1] - best[:, 0], g.uniform(-1, 1, count)[who]


def build(name, seed, tall):
    reset()
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=8, radius=1)
    high = bpy.context.object
    me = high.data
    n = len(me.vertices)
    d = np.empty(n * 3)
    me.vertices.foreach_get("co", d)
    d = d.reshape(-1, 3)[:, [0, 2, 1]] * (1, 1, -1)  # repère de Godot
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    r, tone, edge, crease = sculpt(d, seed, tall)
    p = d * r[:, None]
    # la peinture se projette sur la forme générale, sinon elle s'étire dans les éclats
    me.vertices.foreach_set("co", (p[:, [0, 2, 1]] * (1, -1, 1)).ravel())
    me.update()
    flat, soft = p.copy(), np.empty(n * 3)
    me.vertices.foreach_get("normal", soft)
    soft = soft.reshape(-1, 3)[:, [0, 2, 1]] * (1, 1, -1)
    e = np.empty(len(me.edges) * 2, np.int64)
    me.edges.foreach_get("vertices", e)
    a, b = e.reshape(-1, 2).T
    deg = (np.bincount(a, minlength=n) + np.bincount(b, minlength=n))[:, None]
    for _ in range(40):
        soft = np.stack([np.bincount(a, soft[b, i], n) + np.bincount(b, soft[a, i], n) for i in range(3)], 1) / deg
    big, ridge1, tone1 = chips(p, seed, 46, 0.34, 0.9)
    small, _, _ = chips(p, seed + 1, 210, 0.2, 1.6)
    some = smooth(-0.1, 0.2, noise3(p, seed + 11, 2, 1.6))  # petits éclats par endroits seulement
    p += d * (np.clip(big, -0.16, 0.05) + some * np.clip(small, -0.06, 0.03))[:, None]
    cut = np.zeros(n)
    g = np.random.default_rng(seed + 90)
    for i in range(4):  # fissures : plans gauchis, interrompus
        q = unit(g.normal(size=3) * (1, 0.5, 1))
        line = np.abs(p @ q - g.uniform(-0.5, 0.5) + 0.10 * noise3(p, seed + 31 + i, 4, 1.8))
        cut = np.maximum(cut, np.exp(-(line / 0.007) ** 2) * smooth(0.05, 0.25, noise3(p, seed + 37 + i, 2, 1.0)))
    p -= d * (0.025 * cut)[:, None]
    p += d * (0.006 * noise3(p, seed + 41, 3, 4.0))[:, None]
    # gabarit commun : rayon 1, de -0,6 à 1,1
    lo, hi = p[:, 1].min(), p[:, 1].max()
    p[:, 1] = (p[:, 1] - lo) / (hi - lo) * 1.72 - 0.62
    for ax in (0, 2):  # même emprise dans les deux sens, à peu près
        p[:, ax] -= (p[:, ax].min() + p[:, ax].max()) / 2
        p[:, ax] *= 0.96 / np.abs(p[:, ax]).max()

    me.vertices.foreach_set("co", (p[:, [0, 2, 1]] * (1, -1, 1)).ravel())
    me.update()
    no = np.empty(n * 3)
    me.vertices.foreach_get("normal", no)
    no = no.reshape(-1, 3)[:, [0, 2, 1]] * (1, 1, -1)
    # couleur peinte : ton par facette, arêtes claires, creux bleutés, coups de pinceau de la texture de Gabriel
    w = np.abs(unit_rows(soft)) ** 8
    w /= w.sum(1, keepdims=True)
    t = 0.34
    paint = np.zeros((n, 3))
    for ax, (u, v) in enumerate(((2, 1), (0, 2), (0, 1))):
        x = ((flat[:, u] * t + seed * 0.37) % 1 * 1024).astype(int) % 1024
        y = ((-flat[:, v] * t + seed * 0.21) % 1 * 1024).astype(int) % 1024
        paint += ROCK[y, x] * w[:, ax:ax + 1]
    mean = ROCK.reshape(-1, 3).mean(0)
    base = mean * (1 + 0.06 * tone + 0.09 * tone1)[:, None]
    base = base * (1 + 0.85 * (paint / mean - 1))
    # lumière peinte : chaque facette prend son ton selon son orientation, comme dans la texture
    base *= 1.12 * (0.76 + 0.36 * np.clip(no @ unit(np.array((-0.4, 0.8, 0.45))), -0.35, 1))[:, None] ** np.array((1.08, 1.0, 0.86))
    base *= (0.84 + 0.2 * smooth(-0.3, 0.9, p[:, 1]))[:, None]
    line = np.maximum(np.exp(-(edge / 0.012) ** 2), 0.8 * np.exp(-(ridge1 / 0.006) ** 2))
    light = line * (0.3 + 0.6 * noise3(p, seed + 67, 2, 2.2)) * smooth(-0.3, 0.3, no[:, 1])
    base += (np.array((0.72, 0.8, 0.86)) - base) * np.clip(light, 0, 0.6)[:, None]
    dark = np.maximum(np.exp(-crease / 0.05) * 0.55, cut * 0.6)
    base *= (1 - dark)[:, None] ** np.array((1.05, 0.98, 0.88))
    base = np.clip(base, 0, 1)

    ca = me.color_attributes.new("paint", "FLOAT_COLOR", "POINT")
    ca.data.foreach_set("color", np.concatenate([base ** 2.2, np.ones((n, 1))], 1).ravel())
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    hm = bpy.data.materials.new("high")
    hm.use_nodes = True
    nt = hm.node_tree
    nt.nodes.clear()
    at, em, ou = (nt.nodes.new(k) for k in ("ShaderNodeAttribute", "ShaderNodeEmission", "ShaderNodeOutputMaterial"))
    at.attribute_name = "paint"
    nt.links.new(at.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs[0], ou.inputs[0])
    me.materials.append(hm)

    # maillage de jeu
    low = high.copy()
    low.data = me.copy()
    low.data.materials.clear()
    bpy.context.collection.objects.link(low)
    bpy.ops.object.select_all(action="DESELECT")
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    mod = low.modifiers.new("d", "DECIMATE")
    mod.ratio = 1500 / len(me.polygons)
    bpy.ops.object.modifier_apply(modifier="d")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.012)
    bpy.ops.object.mode_set(mode="OBJECT")
    lm = bpy.data.materials.new(name)
    lm.use_nodes = True
    low.data.materials.append(lm)
    tn = lm.node_tree.nodes.new("ShaderNodeTexImage")
    lm.node_tree.nodes.active = tn
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 4
    high.select_set(True)
    for kind, suffix, space in (("EMIT", "", "sRGB"), ("NORMAL", "_n", "Non-Color")):
        img = bpy.data.images.new(name + suffix, SIZE, SIZE)
        img.colorspace_settings.name = space
        tn.image = img
        bpy.ops.object.bake(type=kind, use_selected_to_active=True, cage_extrusion=0.06, max_ray_distance=0.14, margin=10)
        img.filepath_raw = str(OUT / f"{name}{suffix}.png")
        img.file_format = "PNG"
        img.save()
    lm.node_tree.nodes.remove(tn)

    ca = low.data.color_attributes
    for c in list(ca):
        ca.remove(c)
    c = ca.new("Color", "FLOAT_COLOR", "CORNER")
    c.data.foreach_set("color", [1.0] * 4 * len(low.data.loops))
    ca.active_color = c
    # volume solide : enveloppe convexe simplifiée
    q = low.copy()
    q.data = low.data.copy()
    q.name = "solid-convcolonly"
    bpy.context.collection.objects.link(q)
    q.data.materials.clear()
    bpy.data.objects.remove(high)
    bpy.ops.object.select_all(action="DESELECT")
    q.select_set(True)
    bpy.context.view_layer.objects.active = q
    mod = q.modifiers.new("d", "DECIMATE")
    mod.ratio = 0.12
    bpy.ops.object.modifier_apply(modifier="d")
    low.name = name
    edges = {}
    for f in low.data.polygons:
        for k in f.edge_keys:
            edges[k] = edges.get(k, 0) + 1
    assert set(edges.values()) == {2}, f"{name} n'est pas fermé"
    write(name)
    print(f"{name} : {len(low.data.polygons)} triangles")


if __name__ == "__main__":
    for spec in (("rock_a", 3, 1.0), ("rock_b", 8, 0.8), ("rock_c", 5, 1.3)):
        if len(sys.argv) < 2 or spec[0] in sys.argv[1:]:
            build(*spec)
