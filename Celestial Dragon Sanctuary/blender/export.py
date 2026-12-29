# Writes dragon.bin / island.bin for Studio.   blender -b -P export.py -- dragon|island
# File: one JSON line, then per mesh: vertices (pos f32*3, normal f32*3, uv f32*2, rgba u8*4, bones u8*4, weights u8*4 = 44 bytes) and u16 indices, then the shadow blocks.
import sys, os, json, time; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from mathutils.bvhtree import BVHTree
what = sys.argv[-1]; HERE = os.path.dirname(os.path.abspath(__file__)); K, GROUND = 2.0, -11.0      # studs per unit, height of the baseplate
bpy.ops.wm.read_factory_settings(use_empty=True); t0 = time.time(); mod = __import__(what); mod.build(); f.use()
def pt(p): p = np.asarray(p, float); return np.stack([-p[..., 0], p[..., 2] - GROUND, p[..., 1]], -1) * K
def dr(p): p = np.asarray(p, float); return np.stack([-p[..., 0], p[..., 2], p[..., 1]], -1)
R = lambda a, n=4: np.round(np.asarray(a, float), n).tolist()
D = what == 'dragon'; meta = {}; bones = []; JN = list(JOINTS)
if D:
    F = [mod.on(s) for s in mod.KNOT]; ribs = [i for i, s in enumerate(mod.KNOT) if 4.5 < s < 21]; bones += [dict(n=f'Spine{i:02d}', p=0, at=R(pt(q[0]))) for i, q in enumerate(F)]; RIB = {}
    for i in ribs:
        for sd in (1, -1): RIB[i, sd] = len(bones); bones.append(dict(n=f'Rib{"L" if sd > 0 else "R"}{i:02d}', p=0, at=R(pt(F[i][0]))))
    meta = dict(length=mod.LEN * K, knots=len(F), up=R([dr(q[2]) for q in F]), side=R([dr(q[3]) for q in F]), radius=R([q[4] * K for q in F]), ribs=[[i, sd, b] for (i, sd), b in RIB.items()], legs={k: dict(s=float(v[0]) * K, bones=v[1:]) for k, v in mod.LEGS.items()}, strands=mod.STRANDS, axes={k: R(dr(v)) for k, v in mod.LIDAX.items()})
else:
    bones.append(dict(n='Still', p=0, at=[0, 0, 0])); M = mod.META; meta = dict(sway=M['sway'], petals=[R(pt(q[:3])) + [q[3] * K] for q in M['petals']], splash=[R(pt(q[:3])) + [q[3] * K, q[4] * K] for q in M['splash']], falls=[[n, w * K, R(pt(p))] for n, w, p in M['falls']], pools=[R(pt(q[:3])) + [q[3] * K, q[4] * K] for q in M['pools']])
J0_ = len(bones)
for n, j in JOINTS.items(): bones.append(dict(n=n, p=JN.index(j['parent']) + 1 + J0_ if j['parent'] else 0, at=R(pt(j['pivot']))))
def influence(v, s, tag):
    """Four bone slots per point: columns 0-3 bones, 4-7 weights (sum 255)."""
    n = len(v); o = np.zeros((n, 8), int)
    if s is not None:
        sv = np.full(n, float(s)) if np.ndim(s) == 0 else np.asarray(s, float); q = v if np.ndim(s) else np.tile(v.mean(0), (n, 1)); x = np.clip(sv / mod.LEN * (len(F) - 1), 0, len(F) - 1 - 1e-6); i = x.astype(int); u = x - i; u = u * u * (3 - 2 * u); w = np.zeros((n, 4)); b = np.zeros((n, 4), int); cache = {}
        for a in range(n):
            if sv[a] not in cache: cache[sv[a]] = mod.on(sv[a])
            p, _, _, sd, r = cache[sv[a]]; side = float((q[a] - p) @ sd / r); g = 1 if side > 0 else -1; e = .62 * min(1, abs(side)) * math.sin(math.pi * np.clip((sv[a] - 5.5) / 13.5, 0, 1)) ** .7 if (i[a], g) in RIB and (i[a] + 1, g) in RIB else 0
            b[a] = (i[a], i[a] + 1, RIB.get((i[a], g), 0), RIB.get((i[a] + 1, g), 0)); w[a] = ((1 - e) * (1 - u[a]), (1 - e) * u[a], e * (1 - u[a]), e * u[a])
        o[:, :4] = b; k = np.round(w * 255).astype(int); k[:, 0] += 255 - k.sum(1); o[:, 4:] = k
    elif tag[0]:
        q = f.weights(v, tag); o[:, :3] = q[:, :3] + J0_; o[:, 4:7] = q[:, 3:]
    return o
verts, faces, base = [], [], 0
for p in PARTS: verts.append(p['v']); faces += [tuple(i + base for i in q) for q in p['f']]; base += len(p['v'])
bvh = BVHTree.FromPolygons(np.vstack(verts).tolist(), faces); g = np.random.default_rng(1).normal(size=(9, 3)); DIRS = g / np.linalg.norm(g, axis=1, keepdims=True); print('verts', base, 'built', round(time.time() - t0, 1), flush=True)
BARE = {'Glow', 'Water', 'Cloud', 'Foam', 'Pearl', 'Window'}
def ao(v, n):
    out = np.ones(len(v)); cast = bvh.ray_cast
    for i in range(len(v)):
        w = DIRS @ n[i]; sg = np.where(w < 0, -1., 1.); d = DIRS * sg[:, None]; w = np.abs(w); o = Vector(v[i] + n[i] * .03); hit = 0
        for k in range(9):
            r = cast(o, Vector(d[k]), 1.1)[3]
            if r is not None: hit += w[k] * (1 - r / 1.1)
        out[i] = 1 - .6 * hit / max(w.sum(), 1e-6)
    return out
sets = {}
for p in PARTS: sets.setdefault((p['group'], p['kind']), {}).setdefault(p['smooth'], []).append(p)
VT = np.dtype([('p', '<f4', 3), ('n', '<f4', 3), ('t', '<f4', 2), ('c', 'u1', 4), ('b', 'u1', 8)]); head, blob, total = [], [], 0
for (grp, kind), by in sets.items():
    corners, cb = [], []
    for sm, ps in by.items():
        v = np.vstack([p['v'] for p in ps]); fa, off = [], 0
        for p in ps: fa += [tuple(i + off for i in q) for q in p['f']]; off += len(p['v'])
        me = bpy.data.meshes.new('m'); me.from_pydata(v.tolist(), [], fa); me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(sm)); me.calc_loop_triangles()
        vi = np.empty(len(me.loops), int); me.loops.foreach_get('vertex_index', vi); cn = np.empty(len(me.loops) * 3); me.corner_normals.foreach_get('vector', cn); cn = cn.reshape(-1, 3); lt = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get('loops', lt)
        vn = np.empty(len(v) * 3); me.vertex_normals.foreach_get('vector', vn); vn = vn.reshape(-1, 3); c = np.vstack([p['c'] for p in ps])
        if kind not in BARE: c = c * ((ao(v, vn)[:, None] * (.45 if kind == 'Blossom' else 1) + (.55 if kind == 'Blossom' else 0)) ** V(1.15, 1.1, .85)) * (1 + .08 * vn[:, 2:3])
        uv = np.zeros((len(vi), 2)); k = 0
        for p in ps:
            for i, q in enumerate(p['f']):
                if p['uv']: uv[k:k + len(q)] = p['uv'][i]
                k += len(q)
        A = np.zeros(len(lt), VT); w = np.vstack([influence(p['v'], p['s'], p['tag']) for p in ps]); x = vi[lt]
        A['p'] = pt(v)[x].round(3); A['n'] = dr(cn)[lt].round(2); A['t'] = uv[lt].round(3); A['c'][:, :3] = np.clip(c[x] * 255 + .5, 0, 255); A['c'][:, 3] = 255; cb.append(w[x]); corners.append(A); bpy.data.meshes.remove(me)
    A = np.concatenate(corners); w = np.concatenate(cb); T = A['p'].reshape(-1, 3, 3).astype(float); ok = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) > 1e-6; ok = np.repeat(ok, 3); A, w = A[ok], w[ok]
    if w[:, 4:].any() and not D: w[w[:, 4:].sum(1) == 0] = (0, 0, 0, 0, 255, 0, 0, 0)      # in a rigged mesh Studio hides points that follow no bone
    for s in range(0, len(A), 45000):
        a, ww = A[s:s + 45000].copy(), w[s:s + 45000]; used = np.unique(ww[:, :4][ww[:, 4:] > 0]); assert len(used) < 256
        if len(used): a['b'][:, :4] = np.searchsorted(used, np.where(ww[:, 4:] > 0, ww[:, :4], used[0])); a['b'][:, 4:] = ww[:, 4:]
        raw = np.unique(a.view('V44').reshape(-1), return_index=True, return_inverse=True); vb, ix = a[raw[1]], raw[2].reshape(-1); assert len(vb) < 60000
        head.append(dict(g=grp, m=kind, nv=len(vb), ni=len(ix), b=[int(i) + 1 for i in used])); blob += [vb.tobytes(), ix.astype('<u2').tobytes()]; total += len(ix) // 3
S = np.zeros((len(SHADOWS), 13), '<f4')
for i, q in enumerate(SHADOWS):
    w = influence(q['c'][None], q['s'], q['tag'])[0]; b = int(w[np.argmax(w[4:])]) + 1 if w[4:].any() else 0
    if q['s'] is not None: b = int(round(q['s'] / mod.LEN * (len(F) - 1))) + 1
    S[i] = (*pt(q['c']), *dr(q['x']), *dr(q['y']), *(np.asarray(q['size']) * K), b)
os.makedirs(os.path.join(HERE, 'out'), exist_ok=True)
with open(os.path.join(HERE, 'out', what + '.bin'), 'wb') as h: h.write(json.dumps(dict(bones=bones, meta=meta, meshes=head, shadows=len(S)), separators=(',', ':')).encode() + b'\n' + b''.join(blob) + S.tobytes())
print('WROTE', what, 'tris', total, 'verts', sum(m['nv'] for m in head), 'meshes', len(head), 'bones', len(bones), 'shadows', len(S), 'secs', round(time.time() - t0, 1), flush=True)
