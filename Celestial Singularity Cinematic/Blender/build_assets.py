# Builds every custom mesh, saves the editable .blend files and exports one data file for Studio.
# blender -b --factory-startup -P build_assets.py        Coordinates below are Roblox style: X right, Y up, -Z forward.
import bpy, bmesh, math, random, json, struct, base64, os
from mathutils import Vector, Matrix
HERE = os.path.dirname(os.path.abspath(__file__)); rnd = random.Random(5); S, C, PI = math.sin, math.cos, math.pi
bpy.ops.wm.read_factory_settings(use_empty=True)
MESH = {}; GROUP = {}
class G:
    def __init__(s): s.v, s.f = [], []
    def add(s, vs, fs): o = len(s.v); s.v += [tuple(p) for p in vs]; s.f += [tuple(i + o for i in f) for f in fs]
    def loft(s, rings, caps=True):
        n = len(rings[0]); vs = [p for r in rings for p in r]; fs = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(rings) - 1) for j in range(n)]
        if caps: fs += [tuple(range(n))[::-1], tuple(range((len(rings) - 1) * n, len(rings) * n))]
        s.add(vs, fs)
    def tube(s, pts, rad, sides=6, flat=1.0):
        rings = []; pts = [Vector(p) for p in pts]
        for i, p in enumerate(pts):
            t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); a = t.cross(Vector((0.13, .2, 1)) if abs(t.z) < .9 else Vector((0, 1, 0))).normalized(); b = t.cross(a)
            rings.append([p + (a * C(k / sides * 2 * PI) + b * S(k / sides * 2 * PI) * flat) * max(rad[i], .004) for k in range(sides)])
        s.loft(rings)
    def prism(s, poly, d, axis='z', at=0, inset=0):       # polygon in XY (or XZ) pushed through depth d, with an optional chamfer
        def P(p, h, k=1.0): return (p[0] * k + cx * (1 - k), p[1] * k + cy * (1 - k), at + h) if axis == 'z' else (p[0] * k + cx * (1 - k), at + h, p[1] * k + cy * (1 - k))
        cx = sum(p[0] for p in poly) / len(poly); cy = sum(p[1] for p in poly) / len(poly); k = 1 - inset
        s.loft([[P(p, -d / 2, k) for p in poly], [P(p, -d / 2 * (1 - inset), 1) for p in poly], [P(p, d / 2 * (1 - inset), 1) for p in poly], [P(p, d / 2, k) for p in poly]] if inset else [[P(p, -d / 2) for p in poly], [P(p, d / 2) for p in poly]])
    def cone(s, base, tip, r, sides=5): b, t = Vector(base), Vector(tip); s.tube([b, b.lerp(t, .55), t], [r, r * .62, .01], sides)
    def strip(s, a, b, w): # flat line on the floor plane
        a, b = Vector(a), Vector(b); d = (b - a).normalized(); n = Vector((-d.z, 0, d.x)) * w / 2; s.add([a - n, a + n, b + n, b - n], [(0, 1, 2, 3)])
    def arc(s, r0, r1, a0, a1, steps, taper=False):
        vs = []
        for i in range(steps + 1):
            u = i / steps; a = a0 + (a1 - a0) * u; k = S(PI * u) ** .7 if taper else 1; m = (r0 + r1) / 2; h = (r1 - r0) / 2 * k; vs += [(C(a) * (m - h), 0, S(a) * (m - h)), (C(a) * (m + h), 0, S(a) * (m + h))]
        s.add(vs, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(steps)])
def done(g, name, group, flat=False):
    me = bpy.data.meshes.new(name); me.from_pydata([(x, -z, y) for x, y, z in g.v], [], g.f); bm = bmesh.new(); bm.from_mesh(me)
    if not flat: bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005); bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=.0005); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free(); ob = bpy.data.objects.new(name, me); MESH[name] = ob; GROUP.setdefault(group, []).append(ob); return ob

# ---------------------------------------------------------------- blades
def blade(stations, thick, guard, grip, pommel, prefix, group, hero=False):
    st, ed = G(), G()
    st.loft([[(-w * .80, y, 0), (-w * .30, y, thick * k), (0, y, thick * .55 * k), (w * .30, y, thick * k), (w * .80, y, 0), (w * .30, y, -thick * k), (0, y, -thick * .55 * k), (-w * .30, y, -thick * k)] for y, w, k in stations])
    for m in (-1, 1): # hot rim, one strip each side, thicker where it meets the steel
        ed.loft([[(m * w * .76, y, .035), (m * (w * 1.0 + .075), y - (.07 if i == len(stations) - 1 else 0), 0), (m * w * .76, y, -.035)] for i, (y, w, k) in enumerate(stations)])
    st.prism(guard, .24, inset=.12); y0, y1 = grip
    st.tube([(0, y0 + (y1 - y0) * i / 8, 0) for i in range(9)], [.105 + .03 * (i % 2) for i in range(9)], 8); st.tube([(0, y1 - .02, 0), (0, y1 + pommel * .5, 0), (0, y1 + pommel, 0)], [.06, pommel * .52, .04], 6)
    if hero:
        core, dark = G(), G()
        for z in (-1, 1): core.loft([[(-.05 * k - .01, y, z * thick * .5), (0, y, z * (thick * 1.05 + .01)), (.05 * k + .01, y, z * thick * .5)] for y, w, k in stations[:-1]])
        for z in (-1, 1): core.tube([(0, stations[0][0] + .13, z * .12), (0, stations[0][0] + .13, z * .22)], [.15, .05], 6)
        for i in range(5): y = -.35 - i * .62; [core.prism([(m * .10, y), (m * .27, y - .13), (m * .10, y - .26)], .16) for m in (-1, 1)]
        for i in range(7): y = y0 + (y1 - y0) * (i + .5) / 7; dark.tube([(0, y - .045, 0), (0, y + .045, 0)], [.15, .15], 8)
        done(core, prefix + 'Core', group); done(dark, prefix + 'Wrap', group)
    done(st, prefix + 'Steel', group); done(ed, prefix + 'Edge', group)
blade([(1.18, .27, 1), (.95, .36, 1), (.2, .29, 1), (-.9, .30, .95), (-1.75, .27, .8), (-2.2, .15, .5), (-2.5, .012, .05)], .085,
      [(-.95, 1.52), (-.72, 1.30), (-.25, 1.16), (0, 1.08), (.25, 1.16), (.72, 1.30), (.95, 1.52), (.55, 1.46), (.18, 1.40), (-.18, 1.40), (-.55, 1.46)], (1.38, 2.2), .3, 'Blade', 'Blades')
blade([(1.05, .24, 1), (.86, .44, 1), (.55, .30, 1), (.1, .33, 1), (-.9, .36, 1), (-1.9, .39, .95), (-2.7, .31, .8), (-3.2, .16, .5), (-3.6, .012, .05)], .10,
      [(-1.15, 1.86), (-1.02, 1.42), (-.62, 1.16), (-.70, .86), (-.34, 1.04), (0, .92), (.34, 1.04), (.70, .86), (.62, 1.16), (1.02, 1.42), (1.15, 1.86), (.72, 1.50), (.22, 1.38), (-.22, 1.38), (-.72, 1.50)], (1.36, 2.42), .36, 'Hero', 'CyanSword', True)

# ---------------------------------------------------------------- dragon, head forward is -Z
def ringpts(z, w, t, b): return [(w * .55, b, z), (w, b * .35, z), (w * 1.02, t * .25, z), (w * .74, t * .74, z), (w * .30, t, z), (0, t * 1.10, z), (-w * .30, t, z), (-w * .74, t * .74, z), (-w * 1.02, t * .25, z), (-w, b * .35, z), (-w * .55, b, z)]
h = G(); h.loft([ringpts(*r) for r in ((2.2, 1.15, 1.0, -.7), (1.2, 1.62, 1.55, -.75), (.2, 1.70, 1.62, -.62), (-.7, 1.36, 1.22, -.52), (-1.5, 1.02, .86, -.46), (-2.6, .92, .74, -.42), (-3.6, .98, .78, -.42), (-4.2, .74, .58, -.36), (-4.55, .34, .2, -.2))])
for m in (-1, 1):
    h.loft([[(m * x, y, z), (m * (x + .34), y - .12, z + .1), (m * (x + .1), y + .3, z + .2)] for x, y, z in ((.62, .78, -2.0), (.98, 1.18, -.9), (1.36, 1.62, .3), (1.7, 2.1, 1.9), (1.95, 2.7, 3.6))])             # brow ridge sweeping into a crest
    h.tube([(m * .45, .60, -3.9), (m * .62, .92, -3.7), (m * .60, .80, -3.1)], [.10, .24, .05], 6)
    for i in range(4): h.loft([[(m * (1.55 + .1 * i), -.35 - i * .22 + e, 1.1 + .1 * i), (m * (1.75 + .16 * i), -.35 - i * .22 + e * .6, 2.6), (m * (1.5 + .3 * i), -.55 - i * .32, 4.9 - i * .55)] for e in (-.26, .26)] , False)
    for i in range(8): z = -4.15 + i * .5; w = .72 if i == 0 else .95; L = .95 if i == 1 else .42; h.cone((m * w * .8, -.30, z), (m * w * .82, -.38 - L, z + .06), .15 if i == 1 else .10, 5)
for i in range(6): z = -3.2 + i * .85; h.prism([(z, .62 + i * .13), (z + .75, .7 + i * .13), (z + .95, 1.35 + i * .24)], .12); vs = h.v[-6:]; h.v[-6:] = [(q[2], q[1], q[0]) for q in vs]
done(h, 'DragonHead', 'Dragon')
j = G(); j.loft([[(w * .55, b, z), (w, b * .4, z), (w * .9, .0, z), (0, .05, z), (-w * .9, .0, z), (-w, b * .4, z), (-w * .55, b, z)] for z, w, b in ((1.1, 1.2, -.55), (.2, 1.3, -.72), (-1, 1.0, -.62), (-2.4, .82, -.5), (-3.5, .78, -.5), (-4.0, .42, -.26))])
for m in (-1, 1):
    for i in range(7): z = -3.7 + i * .52; j.cone((m * .70, -.05, z), (m * .74, .42 if i != 1 else .8, z), .10, 5)
    j.cone((m * .5, -.5, -2.6), (m * .75, -1.9, -1.4), .16, 5)
j.cone((0, -.45, -3.4), (0, -2.5, -2.6), .2, 5); done(j, 'DragonJaw', 'Dragon')
for m, nm in ((-1, 'L'), (1, 'R')):
    q = G(); P = [Vector((m * (.75 + 1.5 * u + .8 * S(u * 3)), 1.2 + 3.6 * u ** .9, 1.0 + 6.8 * u - 1.6 * u * u)) for u in (i / 13 for i in range(14))]; q.tube(P, [(.52 * (1 - i / 13) + .02) * (1.14 if i % 2 else .94) for i in range(14)], 7)
    q.tube([P[5], P[5] + Vector((m * .8, 1.3, .6)), P[5] + Vector((m * .9, 2.5, 1.9))], [.26, .17, .01], 6); done(q, 'DragonHorn' + nm, 'Dragon')
g, core = G(), G(); N = 9      # one body ring, radius 1, scales point backwards (+Z) and overlap the next ring
for i in range(N):
    a = PI / 2 + (i + .5) / N * 2 * PI; belly = S(a) < -.55; w = PI / N * (1.18 if belly else 1.08); T = 1.0 if belly else 1.45
    def at(r, b, z): return (C(b) * r, S(b) * r, z)
    lo = [at(.92, a - w * .7, -1), at(1.02, a - w, -.1), at(1.12, a - w * .72, .6), at(1.26 if not belly else 1.12, a, T), at(1.12, a + w * .72, .6), at(1.02, a + w, -.1), at(.92, a + w * .7, -1)]
    hi = [at(1.0, a, -1.02), at(1.20 if not belly else 1.1, a, .1)]
    g.add(lo + hi, [(0, 1, 8, 7), (1, 2, 8), (2, 3, 8), (3, 4, 8), (4, 5, 8), (5, 6, 7, 8), (0, 7, 6), (0, 6, 5, 1), (1, 5, 4, 2), (2, 4, 3)])
g.prism([(-.8, .9), (.1, 1.75), (1.9, 2.45), (.95, 1.0)], .13, inset=.2); vs = g.v[-16:]; g.v[-16:] = [(q[2], q[1], q[0]) for q in vs]
done(g, 'DragonSegment', 'Dragon'); core.tube([(0, 0, -1.02), (0, 0, 0), (0, 0, 1.02)], [.86, .93, .86], 9); done(core, 'DragonCore', 'Dragon')
u = G(); u.loft([[(C(a) * r * (1 + .15 * S(a * 2)), y, S(a) * r * 1.25) for a in (k / 7 * 2 * PI for k in range(7))] for y, r in ((.25, .42), (-.2, .78), (-1.2, .7), (-2.3, .46), (-2.8, .5))])
for i in range(3): u.cone((0, -.3 - i * .8, .7), (0, .2 - i * .8, 1.8 - i * .2), .24)
done(u, 'DragonLimbUpper', 'Dragon'); u = G(); u.loft([[(C(a) * r, y, S(a) * r * 1.15) for a in (k / 7 * 2 * PI for k in range(7))] for y, r in ((.2, .4), (-.5, .52), (-1.6, .32), (-2.5, .28))]); u.cone((0, -.2, .35), (0, .9, 1.5), .22); u.cone((0, -1.2, .25), (0, -.5, 1.1), .16); done(u, 'DragonLimbLower', 'Dragon')
u = G(); u.loft([[(C(a) * r, S(a) * r * .55, z) for a in (k / 7 * 2 * PI for k in range(7))] for z, r in ((.5, .24), (.1, .5), (-.5, .58), (-.8, .4))])
for x, sp in ((-.42, -.5), (-.14, -.17), (.14, .17), (.42, .5)): u.tube([(x, 0, -.6), (x + sp * .5, .3, -1.3), (x + sp * .9, .12, -1.95), (x + sp, -.55, -2.35)], [.18, .19, .13, .01], 5)
u.tube([(.0, -.1, .4), (0, .15, 1.0), (0, -.35, 1.5)], [.17, .14, .01], 5); done(u, 'DragonClaw', 'Dragon')
u = G(); u.tube([(0, 0, 0), (0, 0, -.25), (0, 0, -5), (0, 0, -9.7), (0, 0, -10)], [.3, .75, .5, .46, .2], 7)
for i in range(4): u.cone((0, .35, -1.2 - i * 2.3), (0, 1.7, .1 - i * 2.3), .28)
done(u, 'DragonWingBone', 'Dragon')

# ---------------------------------------------------------------- black hole: rings of torn, tapered arcs. Hole radius is 1.
for b in range(8):
    r0, r1 = 1.32 + b * .27, 1.32 + (b + 1) * .27 + .1; g = G(); n = 34 - b
    for i in range(n):
        r = rnd.uniform(r0, r1); a = i / n * 2 * PI + rnd.uniform(-.15, .15); L = rnd.uniform(.5, 1.9) * (1.1 - b * .05); w = rnd.uniform(.010, .05) * (1 + .1 * b); y = rnd.uniform(-.035, .035); k = len(g.v); g.arc(r - w, r + w, a, a + L, 16, True)
        g.v[k:] = [(x * (1 + .012 * S(7 * math.atan2(z, x) + i)), y + .02 * S(5 * math.atan2(z, x) + i), z * (1 + .012 * S(7 * math.atan2(z, x) + i))) for x, _, z in g.v[k:]]
    done(g, f'Disk{b + 1}', 'BlackHole', True)
for b in range(3): # arcs that always face the camera: the bent-light look
    g = G()
    for i in range(26): r = 1.06 + b * .13 + rnd.uniform(0, .14); a = rnd.uniform(0, 2 * PI); g.arc(r, r + rnd.uniform(.008, .03), a, a + rnd.uniform(.6, 2.4), 18, True)
    done(g, f'Halo{b + 1}', 'BlackHole', True)
g = G(); g.arc(1.02, 1.085, 0, 2 * PI, 96); done(g, 'PhotonRing', 'BlackHole', True)
g = G(); g.arc(.965, 1.0, 0, 2 * PI, 120); done(g, 'ThinRing', 'BlackHole', True)

# ---------------------------------------------------------------- debris
for i in range(4):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1); g = G(); k = [rnd.uniform(.5, 1.15) for _ in range(3)]; pl = [Vector([rnd.uniform(-1, 1) for _ in range(3)]).normalized() for _ in range(9)]
    bm.verts.ensure_lookup_table(); vs = []
    for v in bm.verts:
        p = v.co.copy()
        for q in pl:
            e = p.dot(q) - .72
            if e > 0: p -= q * e
        vs.append((p.x * k[0], p.y * k[1], p.z * k[2]))
    g.add(vs, [[v.index for v in f.verts] for f in bm.faces]); bm.free(); done(g, f'Rock{i + 1}', 'Debris')
for i in range(4):
    n = rnd.randint(6, 8); poly = [(C(a) * r * 1.2, S(a) * r) for a, r in ((k / n * 2 * PI + rnd.uniform(-.2, .2), rnd.uniform(.62, 1.05)) for k in range(n))]; g = G(); g.prism(poly, .36, 'y', inset=.1); done(g, f'Slab{i + 1}', 'Debris')

# ---------------------------------------------------------------- glyph: six flat layers, each turned on its own
def circle(g, r, w, n=96): g.arc(r - w / 2, r + w / 2, 0, 2 * PI, n)
def on(r, a): return (C(a) * r, 0, S(a) * r)
g = G(); circle(g, 9.6, .10); circle(g, 9.1, .05)
for i in range(72): a = i / 72 * 2 * PI; g.strip(on(9.1, a), on(9.6 if i % 6 else 10.1, a), .05 if i % 6 else .12)
done(g, 'Glyph1', 'MagicGlyph', True)
g = G(); circle(g, 8.7, .05); circle(g, 7.3, .05)
for i in range(24): # runes, each drawn from its own strokes on a 3 x 4 grid
    a = i / 24 * 2 * PI; F = Vector(on(1, a)); T = Vector((-F.z, 0, F.x)); q = random.Random(i * 7 + 2); P = lambda x, y: F * (8.0 + (y - 1.5) * .30) + T * (x - 1) * .30
    x, y = q.choice((0, 2)), 0; g.strip(P(1, 0), P(1, 3), .07)
    for _ in range(4):
        nx, ny = q.randint(0, 2), q.randint(0, 3)
        if (nx, ny) != (x, y): g.strip(P(x, y), P(nx, ny), .07); x, y = nx, ny
done(g, 'Glyph2', 'MagicGlyph', True)
g = G(); circle(g, 6.9, .09)
for k in range(2): p = [on(6.9, k * PI / 4 + i * PI / 2) for i in range(4)]; [g.strip(p[i], p[(i + 1) % 4], .10) for i in range(4)]; p = [on(6.2, k * PI / 4 + i * PI / 2) for i in range(4)]; [g.strip(p[i], p[(i + 1) % 4], .04) for i in range(4)]
done(g, 'Glyph3', 'MagicGlyph', True)
g = G()
for i in range(8):
    c = Vector(on(4.9, i * PI / 4)); k = len(g.v); circle(g, .62, .06, 28); circle(g, .30, .05, 6); g.v[k:] = [(x + c.x, 0, z + c.z) for x, _, z in g.v[k:]]; g.arc(4.87, 4.93, i * PI / 4 + .135, (i + 1) * PI / 4 - .135, 10)
done(g, 'Glyph4', 'MagicGlyph', True)
g = G(); circle(g, 3.6, .08); circle(g, 1.5, .05)
for i in range(6): a = i * PI / 3; g.strip(on(3.6, a), on(3.6, a + 2 * PI / 3), .08); g.strip(on(1.5, a), on(2.4, a), .06); g.arc(2.55, 2.62, a - .3, a + .3, 8)
done(g, 'Glyph5', 'MagicGlyph', True)
g = G()
for i in range(12): a = i * PI / 6; g.arc(10.7, 10.95, a, a + .36, 8); g.arc(11.3, 11.36, a + .1, a + .46, 8); g.strip(on(11.0, a + .43), on(11.9, a + .43), .10); g.strip(on(11.9, a + .43), on(11.5, a + .49), .06); g.strip(on(11.9, a + .43), on(11.5, a + .37), .06)
done(g, 'Glyph6', 'MagicGlyph', True)

# ---------------------------------------------------------------- export for Studio: positions, triangles, one normal per triangle
head, blob = [], b''
for name, ob in MESH.items():
    bm = bmesh.new(); bm.from_mesh(ob.data); bmesh.ops.triangulate(bm, faces=bm.faces); bm.verts.ensure_lookup_table(); R = lambda v: (v.x, v.z, -v.y); tris = [f for f in bm.faces if f.calc_area() > 1e-7]
    head.append({'n': name, 'v': len(bm.verts), 't': len(tris)}); blob += b''.join(struct.pack('<3f', *R(v.co)) for v in bm.verts) + b''.join(struct.pack('<3H', *[v.index for v in f.verts]) for f in tris) + b''.join(struct.pack('<3f', *R(f.normal)) for f in tris); bm.free()
open(f'{HERE}/meshes.b64', 'w').write(base64.b64encode(json.dumps(head).encode() + b'\n' + blob).decode())
print('MESHES', len(head), 'triangles', sum(m['t'] for m in head), '|', ' '.join(f"{m['n']}:{m['t']}" for m in head), '| KB', len(blob) // 1024)

# ---------------------------------------------------------------- editable projects, one per asset set; the dragon is assembled on an armature
COL = {'Steel': (.55, .6, .75), 'Edge': (.2, .7, 1), 'Core': (.7, .95, 1), 'Wrap': (.05, .07, .14), 'Dragon': (.85, .52, .12), 'DragonCore': (1, .3, .03), 'Disk': (1, .45, .1), 'Halo': (1, .8, .5), 'Rock': (.3, .29, .31), 'Slab': (.39, .37, .39), 'Glyph': (.4, .7, 1), 'Ring': (1, .9, .7)}
def mat(name):
    k = max((c for c in COL if c in name), key=len, default='Rock'); m = bpy.data.materials.get(k) or bpy.data.materials.new(k); m.diffuse_color = (*COL[k], 1); m.metallic = .6 if k in ('Steel', 'Dragon') else 0; m.roughness = .35; return m
for ob in MESH.values(): ob.data.materials.append(mat(ob.name))
def save(name, obs, extra=None):
    sc = bpy.data.scenes.new(name); [sc.collection.objects.link(o) for o in obs]
    if extra: extra(sc)
    bpy.data.libraries.write(f'{HERE}/{name}.blend', {sc}, fake_user=False, compress=True); return sc
def rig(sc):
    arm = bpy.data.armatures.new('DragonRig'); ro = bpy.data.objects.new('DragonRig', arm); sc.collection.objects.link(ro); bpy.context.window.scene = sc; bpy.context.view_layer.objects.active = ro; bpy.ops.object.mode_set(mode='EDIT')
    n = 40; P = [Vector((9 * S(i * .33), i * 2.6, 12 + 6 * C(i * .27) - i * .16)) for i in range(n + 1)]; rad = lambda i: (1.5 + 1.1 * min(i / 7, 1)) * (1 - (i / n) ** 2.2) + .15; prev = None; names = []
    b = arm.edit_bones.new('Root'); b.head, b.tail = (0, 14, 0), (0, 14, 4)
    for i in range(n): nm = 'Neck%02d' % i if i < 9 else 'Body%02d' % i if i < 27 else 'Tail%02d' % i; b = arm.edit_bones.new(nm); b.head, b.tail = P[i], P[i + 1]; b.parent = prev or arm.edit_bones['Root']; prev = b; names.append(nm)
    D = (P[0] - P[1]).normalized(); hd = arm.edit_bones.new('Head'); hd.head, hd.tail = P[0], P[0] + D * 5; hd.parent = arm.edit_bones[names[0]]; jw = arm.edit_bones.new('Jaw'); jw.head, jw.tail = P[0] - Vector((0, 0, .6)), P[0] + D * 4 - Vector((0, 0, 2)); jw.parent = hd
    LIMB = []
    for m, sd in ((-1, 'L'), (1, 'R')):
        for at, tag in ((11, 'Fore'), (24, 'Hind')): k = P[at] + Vector((m * 2.4, 0, -.6)); e = k + Vector((m * 1.6, .6, -3)); f = e + Vector((m * .3, -1.4, -2.6)); u = arm.edit_bones.new(tag + 'Upper' + sd); u.head, u.tail = k, e; u.parent = arm.edit_bones[names[at]]; l = arm.edit_bones.new(tag + 'Lower' + sd); l.head, l.tail = e, f; l.parent = u; LIMB += [(u.name, k, e, 'DragonLimbUpper', 2.8), (l.name, e, f, 'DragonLimbLower', 2.5)]
        k = P[10] + Vector((m * 1.8, 0, 1.6)); e = k + Vector((m * 11, 1, 8)); f = e + Vector((m * 14, 3, 1)); a = arm.edit_bones.new('WingInner' + sd); a.head, a.tail = k, e; a.parent = arm.edit_bones[names[10]]; c = arm.edit_bones.new('WingOuter' + sd); c.head, c.tail = e, f; c.parent = a; LIMB += [(a.name, k, e, 'W', 10), (c.name, e, f, 'W', 10)]
    bpy.ops.object.mode_set(mode='OBJECT')
    def put(mesh, M, bone): o = bpy.data.objects.new(mesh + '_' + bone, bpy.data.objects[mesh].data); sc.collection.objects.link(o); o.matrix_world = M; g = o.vertex_groups.new(name=bone); g.add(range(len(o.data.vertices)), 1, 'REPLACE'); md = o.modifiers.new('Rig', 'ARMATURE'); md.object = ro; o.parent = ro; return o
    def frame(p, back, sc_=(1, 1, 1)): y = -back.normalized(); y = -y; x = y.cross(Vector((0, 0, 1))).normalized(); z = x.cross(y); return Matrix.Translation(p) @ Matrix((x, y, z)).transposed().to_4x4() @ Matrix.Diagonal((*sc_, 1))
    # mesh -Z forward is Blender +Y, so +Y here points at the head
    for i, nm in enumerate(names): F = frame((P[i] + P[i + 1]) / 2, P[i] - P[i + 1], (rad(i), 1.5, rad(i))); put('DragonSegment', F, nm); put('DragonCore', F, nm)
    F = frame(P[0] + D * 1.5, D, (1.3,) * 3); [put(k, F, 'Head') for k in ('DragonHead', 'DragonHornL', 'DragonHornR')]; put('DragonJaw', F @ Matrix.Translation((0, 0, -.45)) @ Matrix.Rotation(-.35, 4, 'X'), 'Jaw')
    for nm, a, e, mesh, L in LIMB:
        d = (e - a)
        if mesh == 'W': put('DragonWingBone', frame(a, d, (1, d.length / L, 1)), nm)
        else: z = -d.normalized(); x = Vector((0, 1, 0)).cross(z).normalized(); y = z.cross(x); put(mesh, Matrix.Translation(a) @ Matrix((x, y, z)).transposed().to_4x4() @ Matrix.Scale(d.length / L, 4), nm); mesh == 'DragonLimbLower' and put('DragonClaw', Matrix.Translation(e) @ Matrix.Scale(1.1, 4), nm)
        if mesh == 'W':
            outer = 'Outer' in nm; m = 1 if d.x > 0 else -1
            for i in range(11): u = i / 10; th = (-1.7 + .55 * u) if not outer else (-1.1 + 1.25 * u); q = Vector((m * C(th), -.15, S(th))); L2 = 9 + (4 if outer else 2) * u; p = a.lerp(e, u) + q * L2 / 2; z = -q; x = Vector((0, 1, 0)).cross(z).normalized(); y = z.cross(x); Mx = Matrix.Translation(p) @ Matrix((y, x, z)).transposed().to_4x4() @ Matrix.Scale(L2 / 5, 4); put('BladeSteel', Mx, nm); put('BladeEdge', Mx, nm)
    cam = bpy.data.cameras.new('Cam'); cam.lens = 30; co = bpy.data.objects.new('Cam', cam); sc.collection.objects.link(co); co.location = (32, -62, 34); co.rotation_euler = (Vector((0, 34, 12)) - co.location).to_track_quat('-Z', 'Y').to_euler(); sc.camera = co
dragon = save('Golden Dragon', GROUP['Dragon'], rig)
for k, f in (('Blades', 'Golden Blades'), ('CyanSword', 'Cyan Sword'), ('BlackHole', 'Black Hole'), ('Debris', 'Debris'), ('MagicGlyph', 'Magic Glyph')): save(f, GROUP[k])
# preview pictures
def shoot(sc, path, loc, look, lens=40, hide=()):
    bpy.context.window.scene = sc; cam = bpy.data.cameras.new('P'); cam.lens = lens; o = bpy.data.objects.new('P', cam); sc.collection.objects.link(o); o.location = loc; o.rotation_euler = (Vector(look) - o.location).to_track_quat('-Z', 'Y').to_euler(); sc.camera = o
    sc.render.engine = 'BLENDER_WORKBENCH'; s = sc.display.shading; s.light = 'STUDIO'; s.color_type = 'MATERIAL'; s.show_cavity = True; s.show_specular_highlight = True; sc.render.resolution_x, sc.render.resolution_y = 960, 540; sc.render.filepath = path; bpy.ops.render.render(write_still=True)
for o in GROUP['Dragon']: o.hide_render = True
shoot(dragon, f'{HERE}/preview dragon.png', (30, -50, 30), (0, 30, 12), 28); shoot(dragon, f'{HERE}/preview head.png', (9, -13, 17), (0, -1, 17.5), 40)
sc = bpy.data.scenes.new('kit'); x = 0
for nm, px, py, s in (('BladeSteel', -9, 3, 1), ('BladeEdge', -9, 3, 1), ('HeroSteel', -6, 3, 1), ('HeroEdge', -6, 3, 1), ('HeroCore', -6, 3, 1), ('HeroWrap', -6, 3, 1), ('DragonClaw', -3, 3, 1), ('DragonSegment', 1, 3, 1.3), ('Rock1', 5, 3, 1.3), ('Slab1', 8.5, 3, 1.3)):
    o = bpy.data.objects.new('k_' + nm, MESH[nm].data); sc.collection.objects.link(o); o.location = (px, 0, py); o.scale = (s,) * 3; o.rotation_euler = (0, 0, .5)
for i in range(8): o = bpy.data.objects.new('d', MESH[f'Disk{i + 1}'].data); sc.collection.objects.link(o); o.location = (-5.5, 0, -4); o.rotation_euler = (1.2, 0, 0); o.scale = (1.2,) * 3
for i in range(6): o = bpy.data.objects.new('g', MESH[f'Glyph{i + 1}'].data); sc.collection.objects.link(o); o.location = (5.5, 0, -4); o.rotation_euler = (PI / 2, 0, 0); o.scale = (.36,) * 3
shoot(sc, f'{HERE}/preview kit.png', (0, -26, 0), (0, 0, -.5), 36)
