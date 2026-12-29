# Shared kit: wraps the showcase sculpting kit (forge.py) with named groups, materials, spine rigging and wind.
# Units: Z up, front of the scene is -Y. Every piece lands in the current group (= one Blender object) with one material.
import sys, os, math
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'Creature Showcase', 'blender'))
import numpy as np, bpy, bmesh
import forge as f
from forge import *
from mathutils import Matrix, Vector, Quaternion

SHADOWS = []                                       # hidden blocks: meshes made in code cast no shadow in Studio, ordinary parts do
LOOP = 300                                         # frames in one seamless loop, at 30 fps
CUR = dict(group='x', mat='wood', s=None, wind=None)
_add = f.add
def _tagged(v, fa, c, uv=None, kind='stud', smooth=35, cores=False):
    p = _add(v, fa, c, uv, CUR['mat'] if kind == 'stud' else kind, smooth)
    p.update(group=CUR['group'], s=CUR['s'], wind=CUR['wind']); return p
f.add = _tagged; globals()['add'] = _tagged

def shadow(c, x, y, size, color=None):
    M = np.array(f.FRAME[-1]); c, x, y = np.asarray(c, float), unit(x), np.asarray(y, float); y = unit(y - x * (y @ x)); z = np.cross(x, y)
    A = [M[:3, :3] @ a for a in (x, y, z)]; s = np.asarray(size, float) * [np.linalg.norm(a) for a in A]
    SHADOWS.append(dict(c=M[:3, :3] @ c + M[:3, 3], x=unit(A[0]), y=unit(A[1]), size=s, s=CUR['s'], tag=f.TAG[0]))
def _core(c, x, y, size, color):
    s = np.asarray(size, float)
    if CUR.get('shade') and np.sort(s)[1] > .14: shadow(c, x, y, s)
f.core = _core
def scale(o, d, n, L, W, c0, c1, T=.07, curl=.03):
    """One overlapping scale seen from outside only: raised keel, pale tip."""
    o, d, n = np.asarray(o, float), unit(d), unit(n); n = unit(n - d * (n @ d)); s = np.cross(d, n); v, c = [], []
    for t, w in ((0, .8), (.38, 1), (.74, .8), (1, .1)):
        p = o + d * L * t + n * curl * L * t * t; w *= W / 2; cc = c0 * (1 - t) + c1 * t; v += [p - s * w - n * T * .5, p + n * T * (1 - t * .7), p + s * w - n * T * .5]; c += [cc * .84, np.clip(cc * 1.06, 0, 1), cc * .84]
    return add(np.array(v), [q for i in range(3) for q in ((i * 3, i * 3 + 1, i * 3 + 4, i * 3 + 3), (i * 3 + 1, i * 3 + 2, i * 3 + 5, i * 3 + 4))], np.array(c), smooth=22)

@contextmanager
def group(name, mat, **kw):
    old = dict(CUR); CUR.update(group=name, mat=mat, **kw)
    try: yield
    finally: CUR.clear(); CUR.update(old)
@contextmanager
def tag(**kw):
    old = dict(CUR); CUR.update(**kw)
    try: yield
    finally: CUR.clear(); CUR.update(old)

def box(c, size, color, rz=0, taper=1.0, kind='stud', rot=None, bevel=.0):
    """Block with an optional narrower top and chamfered edges."""
    x, y, z = np.asarray(size, float) / 2; b = min(bevel, x * .9, y * .9); v = []
    for zz, k in ((-z, 1), (z, taper)):
        X, Y = x * k, y * k
        v += [(-X + b, -Y, zz), (X - b, -Y, zz), (X, -Y + b, zz), (X, Y - b, zz), (X - b, Y, zz), (-X + b, Y, zz), (-X, Y - b, zz), (-X, -Y + b, zz)] if b else [(-X, -Y, zz), (X, -Y, zz), (X, Y, zz), (-X, Y, zz)]
    n = len(v) // 2; fa = [tuple(reversed(range(n))), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    with at(c, rot or (0, 0, rz)): return add(np.array(v), fa, col(color), kind=kind, smooth=20)

def rock(c, r, color=None, top=None, rough=.16, sub=1, kind='stud', rot=None):
    a = color or ('#7d7f80', '#8c8a83', '#6d7074', '#98948a')[int(rng.integers(4))]
    return ico(c, r, jit(a, .08), sub, kind, 15, rough, rot or tuple(rng.uniform(-25, 25, 3)), top=top)

# ------------------------------------------------------------ PARTS -> Blender objects
def srgb2lin(c): c = np.clip(c, 0, 1); return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)

def build_objects(parts, mats, spine_bones=None, joints=None, parent=None, coll=None):
    """One object per (group, material). spine_bones(s) -> [(bone, weight)]; joints: names in forge.JOINTS order."""
    sets = {}
    for p in parts: sets.setdefault((p['group'], p['kind']), []).append(p)
    out = []
    for (g, k), ps in sets.items():
        V_ = np.vstack([p['v'] for p in ps]); C_ = np.vstack([p['c'] for p in ps]); F_, off, sharp = [], 0, []
        for p in ps: F_ += [tuple(i + off for i in q) for q in p['f']]; off += len(p['v'])
        me = bpy.data.meshes.new(f'{g}.{k}'); me.from_pydata(V_.tolist(), [], F_); me.validate(clean_customdata=False)
        ca = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); ca.data.foreach_set('color', np.hstack([srgb2lin(C_), np.ones((len(C_), 1))]).ravel())
        if any(p['uv'] for p in ps):
            ul = me.uv_layers.new(name='UV'); u = []
            for p in ps:
                for i, q in enumerate(p['f']): u += [c for t in (p['uv'][i] if p['uv'] else [(0, 0)] * len(q)) for c in t]
            if len(u) == len(ul.data) * 2: ul.data.foreach_set('uv', np.array(u, float).ravel())
        me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(np.median([p['smooth'] for p in ps])))
        ob = bpy.data.objects.new(f'{g}.{k}', me); me.materials.append(mats(k)); (coll(g) if coll else bpy.context.scene.collection).objects.link(ob)
        ob['group'] = g
        if spine_bones:
            W, off = {}, 0
            for p in ps:
                n = len(p['v'])
                if p['s'] is not None:
                    s = np.broadcast_to(np.asarray(p['s'], float), (n,)) if np.ndim(p['s']) else None
                    if s is None:
                        for b, w in spine_bones(p['s']):
                            for i in range(n): W.setdefault(b, []).append((off + i, w))
                    else:
                        for i, x in enumerate(s):
                            for b, w in spine_bones(x): W.setdefault(b, []).append((off + i, w))
                else:
                    q = f.weights(p['v'], p['tag'])
                    for i in range(n):
                        for j in range(3):
                            if q[i, 3 + j]: W.setdefault(joints[q[i, j]], []).append((off + i, q[i, 3 + j] / 255))
                off += n
            for b, l in W.items():
                vg = ob.vertex_groups.new(name=b); by = {}
                for i, w in l: by.setdefault(round(w, 2), []).append(i)
                for w, ii in by.items(): vg.add(ii, w, 'ADD')
            if parent: ob.parent = parent; m = ob.modifiers.new('Rig', 'ARMATURE'); m.object = parent
        if any(p['wind'] for p in ps): wind_keys(ob, ps, V_)
        out.append(ob)
    return out

# Wind: two pairs of shape keys in quadrature. offset = a(x) cos(wt) + b(x) sin(wt) is a wave rolling through the leaves.
def gust(t): return .62 + .22 * math.sin(2 * math.pi * t - 1) + .55 * math.exp(-((t - .34) / .075) ** 2) + .4 * math.exp(-((t - .8) / .06) ** 2)
def wind_keys(ob, ps, V_):
    O = [np.zeros_like(V_) for _ in range(4)]; off = 0; d = np.array((.86, -.42, 0.))
    for p in ps:
        n = len(p['v'])
        if p['wind']:
            base, amp, flutter, stiff = p['wind']   # pivot height, sway per unit height, local flutter, one phase for the whole piece?
            v = p['v']; q = np.tile(v.mean(0), (n, 1)) if stiff else v; h = np.abs(q[:, 2] - base)[:, None]
            a = (q @ np.array((.55, .3, .2)))[:, None]; b = (q @ np.array((2.3, 1.7, 2.9)))[:, None]
            O[0][off:off + n] = d * h * amp * np.cos(a); O[1][off:off + n] = d * h * amp * np.sin(a)
            w = np.array((.3, .25, .9)) * flutter
            O[2][off:off + n] = w * np.cos(b); O[3][off:off + n] = w * np.sin(b)
        off += n
    ob.shape_key_add(name='Rest')
    for i, o in enumerate(O):
        k = ob.shape_key_add(name=('SwayCos', 'SwaySin', 'FlutterCos', 'FlutterSin')[i], from_mix=False); k.slider_min = -3; k.slider_max = 3
        k.points.foreach_set('co', (V_ + o).ravel())
        for fr in range(0, LOOP + 1, 5):
            t = fr / LOOP; w = 2 * math.pi * t * (3 if i < 2 else 11); g = gust(t % 1)
            k.value = g * (math.cos(w) if i % 2 == 0 else math.sin(w)); k.keyframe_insert('value', frame=fr)
    cyclic(ob.data.shape_keys)

def curves(idb):
    act = idb.animation_data.action if idb.animation_data else None
    if not act: return []
    return [c for l in act.layers for st in l.strips for cb in st.channelbags for c in cb.fcurves]
def cyclic(idb, linear=False):
    for c in curves(idb):
        if not c.modifiers: c.modifiers.new('CYCLES')
        if linear:
            for k in c.keyframe_points: k.interpolation = 'LINEAR'
