"""Petite forge de modèles : pièces simples -> maillage fermé, UV, ombres et .glb via Blender.

Repère de Godot : 1 unité = 1 m, Y en haut, façade vers +Z. UV comme en glTF (v vers le bas).
Couleur de sommet : RGB = teinte x ombre de contact, A = exposition à la neige (0 = abrité).
"""
import math
import random
from contextlib import contextmanager
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.noise import noise as _perlin

OUT = Path(__file__).resolve().parents[2] / "models"
# répétitions par mètre, comme scripts/world/mats.gd
TILING = {"snow": 0.2, "stone": 0.36, "roof": 0.32, "plaster": 0.35, "metal": 0.45, "ice": 0.22, "rock": 0.17, "bark": 0.8}
# planches sans neige peinte dans assets/wood.png : [haut, bas] en v
PLANKS = [(0.146, 0.232), (0.392, 0.478), (0.642, 0.73), (0.892, 0.978)]
rng = random.Random(4)


def v3(*a):
    return np.array(a, float)


def unit(a):
    return a / max(np.linalg.norm(a), 1e-9)


def fbm(x, y, z, seed=0.0):
    p = Vector((x + seed * 7.3, y - seed * 3.1, z + seed * 5.7))
    return _perlin(p) + 0.5 * _perlin(p * 2.1) + 0.25 * _perlin(p * 4.3)


def rot(axis, deg):
    a, c, s = unit(np.array(axis, float)), math.cos(math.radians(deg)), math.sin(math.radians(deg))
    x, y, z = a
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) * c + s * k + (1 - c) * np.outer(a, a)


def frame(d, up=(0, 1, 0)):
    """Base dont l'axe X suit d."""
    x = unit(np.array(d, float))
    z = np.cross(x, up)
    if np.linalg.norm(z) < 1e-4:
        z = np.cross(x, (0, 0, 1))
    z = unit(z)
    return np.stack([x, np.cross(z, x), z], 1)


def tint(c, k=1.0):
    """Couleur « rrggbb » ou triplet, multipliée."""
    if isinstance(c, str):
        c = [int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(min(x * k, 1.0) for x in c)


class Model:
    def __init__(self, name):
        self.name = name
        self.parts = []  # (matière, sommets, faces, normales, uv, couleur)
        self.solids = []  # (sommets, faces)
        self.points = {}
        self.detail = False  # True : pièces fines, sans ombre portée et masquées au loin
        self.fine = []  # une valeur de `detail` par pièce
        self.xf = [(np.eye(3), np.zeros(3))]  # repère courant

    # ------------------------------------------------------------ bas niveau
    def add(self, mat, v, f, n, uv, color=(1, 1, 1)):
        """n et uv : un par sommet. n = None : lissé."""
        v = np.array(v, float)
        if n is None:
            n = np.zeros_like(v)
            for q in f:
                c = np.cross(v[q[1]] - v[q[0]], v[q[2]] - v[q[0]])
                if len(q) == 4:
                    c = c + np.cross(v[q[2]] - v[q[0]], v[q[3]] - v[q[0]])
                for i in q:
                    n[i] += c
        n = np.array(n, float)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        b, o = self.xf[-1]
        col = np.array(color, float)
        col = np.tile(col, (len(v), 1)) if col.ndim == 1 else col
        self.fine.append(self.detail)
        self.parts.append((mat, v @ b.T + o, [tuple(q) for q in f], n @ b.T, np.array(uv, float), col))

    @contextmanager
    def details(self):
        before, self.detail = self.detail, True
        yield
        self.detail = before

    def at(self, pos, basis=None):
        """with m.at(pos, rot) : place ce qui suit dans un repère local."""
        m = self

        class Ctx:
            def __enter__(self):
                b, o = m.xf[-1]
                m.xf.append((b @ (np.eye(3) if basis is None else basis), b @ np.array(pos, float) + o))

            def __exit__(self, *_):
                m.xf.pop()
        return Ctx()

    # ------------------------------------------------------------ pièces
    def box(self, mat, c, size, color=(1, 1, 1), r=None, bevel=0.015, grain=None):
        """Boîte biseautée. grain : axe du fil du bois (par défaut le plus long)."""
        c, s = np.array(c, float), np.array(size, float) * 0.5
        r = np.eye(3) if r is None else r
        plain = bevel <= 0.012  # biseau invisible en jeu : 12 triangles au lieu de 44
        bev = 0 if plain else min(bevel, s.min() * 0.6)
        grain = int(np.argmax(s)) if grain is None else grain
        v, n, uv, idx = [], [], [], {}
        off = rng.random()
        for ax in range(3):
            a, b = [i for i in range(3) if i != ax]
            if (mat == "wood" and b == grain) or (mat != "wood" and a == 1):
                a, b = b, a  # u suit le fil ; ailleurs v suit la hauteur
            for d in (-1, 1):
                band = rng.choice(PLANKS)
                for sa in (-1, 1):
                    for sb in (-1, 1):
                        p = np.zeros(3)
                        p[ax], p[a], p[b] = d * s[ax], sa * (s[a] - bev), sb * (s[b] - bev)
                        q = np.zeros(3)
                        q[ax] = d
                        key = (tuple((np.sign(p)).astype(int)), ax)
                        idx[key] = len(v)
                        v.append(p)
                        n.append(q)
                        if mat == "wood":
                            w = min(s[b] / 0.09, 1.0) * 0.5
                            uv.append((off + p[a] * 0.55, band[0] + (band[1] - band[0]) * (0.5 + sb * w)))
                        else:
                            t = TILING.get(mat, 0.4)
                            w = c + p
                            uv.append((w[a] * t, -w[b] * t))
        f = []
        S = [(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
        for ax in range(3):
            a, b = (ax + 1) % 3, (ax + 2) % 3
            for d in (-1, 1):
                def k(sa, sb, face=ax, ax=ax, a=a, b=b, d=d):
                    q = [0, 0, 0]
                    q[ax], q[a], q[b] = d, sa, sb
                    return idx[(tuple(q), face)]
                quad = [k(-1, -1), k(1, -1), k(1, 1), k(-1, 1)]
                f.append(quad if d > 0 else quad[::-1])
        for ax in range(0 if plain else 3):  # arêtes le long de ax
            a, b = (ax + 1) % 3, (ax + 2) % 3
            for sa in (-1, 1):
                for sb in (-1, 1):
                    def k(sx, face, ax=ax, a=a, b=b, sa=sa, sb=sb):
                        q = [0, 0, 0]
                        q[ax], q[a], q[b] = sx, sa, sb
                        return idx[(tuple(q), face)]
                    quad = [k(-1, a), k(1, a), k(1, b), k(-1, b)]
                    f.append(quad if sa * sb < 0 else quad[::-1])
        for q in () if plain else S:
            t = [idx[(q, 0)], idx[(q, 1)], idx[(q, 2)]]
            f.append(t if q[0] * q[1] * q[2] > 0 else t[::-1])
        v = np.array(v)
        self.add(mat, v @ r.T + c, f, np.array(n) @ r.T, uv, color)

    def beam(self, mat, a, b, w, h, color=(1, 1, 1), up=(0, 1, 0), bevel=0.015):
        a, b = np.array(a, float), np.array(b, float)
        self.box(mat, (a + b) / 2, (np.linalg.norm(b - a), h, w), color, frame(b - a, up), bevel, 0)

    def tube(self, mat, pts, r, sides=8, color=(1, 1, 1), caps=True, cap=None, closed=False, up=(0, 1, 0)):
        """Tube le long de pts ; r : rayon ou liste de rayons. cap : couleur des bouts."""
        pts = [np.array(p, float) for p in pts]
        rs = r if isinstance(r, (list, tuple)) else [r] * len(pts)
        v, n, uv, f = [], [], [], []
        band, off, run = rng.choice(PLANKS), rng.random(), 0.0
        t = TILING.get(mat, 0.4)
        m = len(pts)
        for i, p in enumerate(pts):
            before = pts[i - 1] if i or closed else p
            after = pts[(i + 1) % m] if i < m - 1 or closed else p
            if i:
                run += np.linalg.norm(p - pts[i - 1])
            fr = frame(unit(after - p) + unit(p - before), up)
            slope = 0.0
            if 0 < m - 1 and not closed:
                j = min(i, m - 2)
                slope = (rs[j] - rs[j + 1]) / max(np.linalg.norm(pts[j + 1] - pts[j]), 1e-6)
            for s in range(sides + 1):
                a = math.tau * s / sides
                d = fr[:, 1] * math.cos(a) + fr[:, 2] * math.sin(a)
                v.append(p + d * rs[i])
                n.append(d + fr[:, 0] * slope)
                if mat == "wood":  # une planche, en miroir sur le tour
                    k = abs(1 - 2 * s / sides)
                    uv.append((off + run * 0.5, band[0] + (band[1] - band[0]) * k))
                else:
                    uv.append((s / sides * max(1, round(math.tau * max(rs) * t)), run * t))
        for i in range(m if closed else m - 1):
            for s in range(sides):
                a, b = i * (sides + 1) + s, ((i + 1) % m) * (sides + 1) + s
                f.append((a, a + 1, b + 1, b))
        self.add(mat, v, f, n, uv, color)
        if caps and not closed:
            for i, sg in ((0, -1), (m - 1, 1)):
                if rs[i] < 1e-3:
                    continue
                ring = [v[i * (sides + 1) + s] for s in range(sides)]
                d = unit(pts[1] - pts[0]) * -1 if i == 0 else unit(pts[-1] - pts[-2])
                fr = frame(d)
                q = [((p - pts[i]) @ fr[:, 1], (p - pts[i]) @ fr[:, 2]) for p in ring]
                cuv = [(off + x * 0.3, 0.44 + y * 0.12 / max(rs[i], 0.05)) if mat == "wood" else (x * t, y * t) for x, y in q]
                order = tuple(range(sides)) if sg > 0 else tuple(range(sides))[::-1]
                self.add(mat, ring, [order], [d] * sides, cuv, cap or color)

    def lathe(self, mat, base, prof, sides=16, color=(1, 1, 1), r=None, smooth=False):
        """prof : (rayon, hauteur) de bas en haut, autour de Y. Fermé si les bouts ont un rayon nul."""
        r = np.eye(3) if r is None else r
        t = TILING.get(mat, 0.4)
        for i in range(len(prof) - 1):
            (r0, y0), (r1, y1) = prof[i], prof[i + 1]
            if smooth:
                continue
            v, n, uv = [], [], []
            for (rad, y) in prof[i:i + 2]:
                for s in range(sides + 1):
                    a = math.tau * s / sides
                    v.append((math.cos(a) * rad, y, math.sin(a) * rad))
                    n.append((math.cos(a) * (y1 - y0), r0 - r1, math.sin(a) * (y1 - y0)))
                    uv.append((s / sides * max(1, round(math.tau * max(r0, r1) * t)), -y * t) if abs(y1 - y0) > abs(r1 - r0) else (v[-1][0] * t, v[-1][2] * t))
            f = []
            for s in range(sides):
                a, b = s, s + sides + 1
                if r0 < 1e-6:
                    f.append((a, b, b + 1))
                elif r1 < 1e-6:
                    f.append((a, b, a + 1))
                else:
                    f.append((a, b, b + 1, a + 1))
            self.add(mat, np.array(v) @ r.T + np.array(base, float), f, np.array(n) @ r.T, uv, color)
        if smooth:
            rings = [[(math.cos(math.tau * s / sides) * a, y, math.sin(math.tau * s / sides) * a) for s in range(sides)] for a, y in prof]
            self.skin(mat, [[r @ np.array(p) + np.array(base, float) for p in q] for q in rings], color)

    def skin(self, mat, rings, color=(1, 1, 1)):
        """Peau fermée sur des anneaux de même taille, lissée, bouts bouchés."""
        m = len(rings[0])
        v = [p for q in rings for p in q]
        f = []
        for i in range(len(rings) - 1):
            for s in range(m):
                a, b = i * m + s, i * m + (s + 1) % m
                f.append((a, a + m, b + m, b))
        v += [np.mean(rings[0], 0), np.mean(rings[-1], 0)]
        k = len(v) - 2
        for s in range(m):
            f.append((k, s, (s + 1) % m))
            f.append((k + 1, k - m + (s + 1) % m, k - m + s))
        if sum(np.dot(v[q[0]], np.cross(v[q[i]], v[q[i + 1]])) for q in f for i in range(1, len(q) - 1)) < 0:
            f = [q[::-1] for q in f]
        t = TILING.get(mat, 0.4)
        self.add(mat, v, f, None, [(p[0] * t, p[2] * t) for p in v], color)

    def mound(self, c, sx, sy, sz, seed=0, rings=4, sides=10, mat="snow", color=(1, 1, 1), under=0.35):
        """Tas de neige fermé, irrégulier, prolongé de `under` sous sa base."""
        c = np.array(c, float)
        out = [[c + (math.cos(math.tau * s / sides) * sx * 0.9, -under, math.sin(math.tau * s / sides) * sz * 0.9) for s in range(sides)]]
        for i in range(rings):
            a = i / rings * math.pi / 2
            ring = []
            for s in range(sides):
                b = math.tau * s / sides
                k = 1 + 0.22 * fbm(math.cos(b), i * 0.4, math.sin(b), seed)
                ring.append(c + (math.cos(b) * math.cos(a) * sx * k, math.sin(a) * sy, math.sin(b) * math.cos(a) * sz * k))
            out.append(ring)
        out.append([c + (math.cos(math.tau * s / sides) * sx * 0.12, sy, math.sin(math.tau * s / sides) * sz * 0.12) for s in range(sides)])
        self.skin(mat, out, color)

    def sheet(self, mat, nu, nv, fn, color=(1, 1, 1)):
        """Nappe épaisse fermée : fn(u, v) -> (dessous, dessus), u et v de 0 à 1."""
        lo, hi = [], []
        for i in range(nu + 1):
            for j in range(nv + 1):
                a, b = fn(i / nu, j / nv)
                lo.append(np.array(a, float))
                hi.append(np.array(b, float))
        w, k = nv + 1, len(lo)
        f = []
        for i in range(nu):
            for j in range(nv):
                q = (i * w + j, i * w + j + 1, (i + 1) * w + j + 1, (i + 1) * w + j)
                f.append(tuple(x + k for x in q))
                f.append(q[::-1])
        rim = [(0, j) for j in range(nv)] + [(i, nv) for i in range(nu)] + [(nu, j) for j in range(nv, 0, -1)] + [(i, 0) for i in range(nu, 0, -1)]
        rim = [i * w + j for i, j in rim]
        for a, b in zip(rim, rim[1:] + rim[:1]):
            f.append((a, b, b + k, a + k))
        v = lo + hi
        if sum(np.dot(v[q[0]], np.cross(v[q[i]], v[q[i + 1]])) for q in f for i in range(1, len(q) - 1)) < 0:
            f = [q[::-1] for q in f]
        t = TILING.get(mat, 0.4)
        self.add(mat, v, f, None, [(p[0] * t, p[2] * t) for p in v], color)

    def icicle(self, p, length, r=0.035):
        p = np.array(p, float)
        with self.details():
            self.tube("ice", [p + (0, 0.03, 0), p - (0, length * 0.45, 0), p - (rng.uniform(-.01, .01), length, 0)], [r, r * 0.6, 0.0], 4, (0.85, 0.95, 1), True)

    # ------------------------------------------------------------ collisions
    def solid(self, c, size, r=None):
        c, s = np.array(c, float), np.array(size, float) * 0.5
        r = np.eye(3) if r is None else r
        v = [r @ (s * (x, y, z)) + c for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
        self.solids.append((v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]))

    # ------------------------------------------------------------ sortie
    def shade(self, reach=1.3, rays=40, strength=0.6, ground=True):
        """Ombre de contact et exposition au ciel, par lancer de rayons sur chaque sommet."""
        verts, polys = [], []
        for mat, v, f, *_ in self.parts:
            k = len(verts)
            verts += [Vector(p) for p in v]
            polys += [[i + k for i in q] for q in f]
        if ground:
            k = len(verts)
            verts += [Vector(p) for p in ((-40, 0, -40), (-40, 0, 40), (40, 0, 40), (40, 0, -40))]
            polys.append([k, k + 1, k + 2, k + 3])
        tree = BVHTree.FromPolygons(verts, polys)
        g = random.Random(1)
        dirs = []
        for i in range(rays):  # répartition en cosinus autour de +Z
            u, a = (i + 0.5) / rays, i * 2.39996 + g.random() * 0.1
            dirs.append((math.sqrt(u) * math.cos(a), math.sqrt(u) * math.sin(a), math.sqrt(1 - u)))
        ups = [Vector(unit(v3(x, 1.6, z))) for x, z in ((0, 0), (.5, 0), (-.5, 0), (0, .5), (0, -.5), (.35, .35), (-.35, -.35))]
        out = []
        for mat, v, f, n, uv, col in self.parts:
            rgba = np.ones((len(v), 4))
            rgba[:, :3] = col
            for i in range(len(v)):
                fr = frame(n[i])
                o = Vector(v[i] + n[i] * 0.012)
                sky = sum(tree.ray_cast(o, d, 12.0)[0] is None for d in ups) / len(ups)
                rgba[i, 3] = sky
                if mat == "glow":
                    continue
                hit = 0.0
                for x, y, z in dirs:
                    h = tree.ray_cast(o, Vector(fr @ np.array((z, x, y))), reach)
                    if h[0] is not None:
                        hit += 1 - h[3] / reach
                k = 1 - strength * min(hit / rays * 1.5, 1.0) * (0.45 if mat == "snow" else 1.0)
                # ombre légèrement bleutée, comme dans les textures peintes
                rgba[i, :3] *= (k, k ** 0.94, k ** 0.85)
            out.append((mat, v, f, n, uv, rgba))
        self.parts = out

    def _object(self, name, fine):
        parts = [p for p, q in zip(self.parts, self.fine) if q == fine]
        if not parts:
            return
        mats = sorted({p[0] for p in parts})
        v, f, loops_n, loops_uv, loops_c, fm = [], [], [], [], [], []
        for mat, pv, pf, n, uv, c in parts:
            k = len(v)
            v += [(p[0], -p[2], p[1]) for p in pv]
            for q in pf:
                f.append([i + k for i in q])
                fm.append(mats.index(mat))
                for i in q:
                    loops_n.append((n[i][0], -n[i][2], n[i][1]))
                    loops_uv += [uv[i][0], 1 - uv[i][1]]
                    loops_c += [float(x) for x in c[i]]
        me = bpy.data.meshes.new(name)
        me.from_pydata(v, [], f)
        for m in mats:
            me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
        me.polygons.foreach_set("material_index", fm)
        me.polygons.foreach_set("use_smooth", [True] * len(f))
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", loops_uv)
        ca = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
        ca.data.foreach_set("color", loops_c)
        me.color_attributes.active_color = ca
        me.normals_split_custom_set(loops_n)
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)

    def check(self):
        """Chaque pièce doit être fermée et tournée vers l'extérieur : rien de transparent."""
        bad = []
        for i, (v, f) in enumerate(self._closed()):
            edges = {}
            vol = 0.0
            for q in f:
                for a, b in zip(q, q[1:] + q[:1]):
                    edges[(a, b)] = edges.get((a, b), 0) + 1
                for j in range(1, len(q) - 1):
                    vol += np.dot(v[q[0]], np.cross(v[q[j]], v[q[j + 1]])) / 6
            open_ = sum(edges.get((b, a), 0) != c for (a, b), c in edges.items())
            if open_ or vol < 0:
                bad.append((i, open_, round(float(vol), 5), np.round(v.mean(0), 2).tolist()))
        return bad

    def _closed(self):
        """Regroupe les morceaux qui se touchent par leurs sommets (tube + bouts, tour...)."""
        key, faces = {}, []
        pts = []
        for _, v, f, *_ in self.parts:
            ids = []
            for p in v:
                k = tuple(np.round(p, 4))
                if k not in key:
                    key[k] = len(pts)
                    pts.append(p)
                ids.append(key[k])
            for q in f:
                q = tuple(dict.fromkeys(ids[i] for i in q))
                if len(q) > 2:
                    faces.append(q)
        parent = list(range(len(pts)))

        def find(i):
            while parent[i] != i:
                parent[i] = parent[parent[i]]
                i = parent[i]
            return i
        for q in faces:
            for i in q[1:]:
                parent[find(i)] = find(q[0])
        groups = {}
        for q in faces:
            groups.setdefault(find(q[0]), []).append(q)
        pts = np.array(pts)
        for g in groups.values():
            used = {i: k for k, i in enumerate(sorted({i for q in g for i in q}))}
            yield pts[list(used)], [tuple(used[i] for i in q) for q in g]

    def export(self):
        bad = self.check()
        assert not bad, f"{self.name} : pièces ouvertes ou retournées {len(bad)}\n" + "\n".join(map(str, bad[:30]))
        reset()
        self.shade()
        self._object(self.name, False)
        self._object(self.name + "_detail", True)
        if self.solids:
            v, f = [], []
            for sv, sf in self.solids:
                f += [[i + len(v) for i in q] for q in sf]
                v += [(p[0], -p[2], p[1]) for p in sv]
            me = bpy.data.meshes.new("solid")
            me.from_pydata(v, [], f)
            bpy.context.collection.objects.link(bpy.data.objects.new("solid-colonly", me))
        for name, p in self.points.items():
            e = bpy.data.objects.new(name, None)
            e.location = (p[0], -p[2], p[1])
            bpy.context.collection.objects.link(e)
        write(self.name)
        tris = [sum(len(q) - 2 for p, d in zip(self.parts, self.fine) if d == k for q in p[2]) for k in (False, True)]
        print(f"{self.name} : {tris[0]} triangles + {tris[1]} de détail, {len(self.parts)} pièces fermées")


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def write(name):
    OUT.mkdir(exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT / f"{name}.glb"), export_format="GLB", export_yup=True,
        export_normals=True, export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False,
        export_materials="EXPORT", export_animations=False, export_extras=False)
