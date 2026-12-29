# Builds the whole film (planets, debris, cameras, compositing) from nothing.
# blender -b --factory-startup -P build.py -- wide|tall "<out.blend>" "<volumetrics folder>"
import bpy, sys, os, math, numpy as np
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nodes import Tree
from shots import SHOTS, FPS, DET, ease_keys
MODE, OUT, VOL = sys.argv[sys.argv.index('--') + 1:][:3]
rng = np.random.default_rng(11)
RA, RB = 10.0, 8.0
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene; S.name = 'Film'
def coll(n): c = bpy.data.collections.new(n); S.collection.children.link(c); return c
C = {n: coll(n) for n in ('Umbra (ancient world)', 'Aurelia (celestial world)', 'Debris', 'Cameras and lights')}
CA, CB, CD, CC = C.values()

# ---------- Director: every moving thing reads these five numbers ----------
D = bpy.data.objects.new('Director', None); CC.objects.link(D)
PROPS = dict(gap=60., te=-1., t=0., power=0., flash=0.)
for k, v in PROPS.items(): D[k] = v
def drive(owner, path, expr, index=-1, **vs):
    f = owner.driver_add(path, index) if index >= 0 else owner.driver_add(path)
    f.driver.type = 'SCRIPTED'
    for n in vs or {k: k for k in PROPS if k in expr}:
        v = f.driver.variables.new(); v.name = n; v.targets[0].id = D; v.targets[0].data_path = f'["{n}"]'
    f.driver.expression = expr
def dval(T, name):                                     # a node that carries a Director number
    n = T.t.nodes.new('ShaderNodeValue'); n.label = name; drive(n.outputs[0], 'default_value', name); return T.w(n.outputs[0])

# ---------- height fields, shared by the shape and the surface ----------
def heightA(T, p):
    w = p + (T.noise(p, 1.4, 4, vec=True) - .5) * .55
    base = T.noise(w, 1.55, 15, .56)
    ridge = 1 - (T.noise(w, 4.2, 12, .58) * 2 - 1).abs()
    return base, ridge ** 3
def heightB(T, p):
    w = p + (T.noise(p + 7.3, 1.9, 5, vec=True) - .5) * .7
    return T.noise(w + 3.1, 1.25, 15, .53), T.voronoi(w, 9.0, 'F1'), T.voronoi(w, 9.0, 'DISTANCE_TO_EDGE')

# ---------- materials ----------
def material(name, blend=False):
    m = bpy.data.materials.new(name); m.use_nodes = True; m.node_tree.nodes.clear()
    if blend: m.surface_render_method = 'BLENDED'; m.use_transparent_shadow = True
    return m, Tree(m.node_tree)
def heat_front(T):                                     # molten front that runs outward from the contact point (world origin)
    te, gap = dval(T, 'te'), dval(T, 'gap')
    dist = T.pos().length()
    far = T.max(te, 0) * 9.5 + T.clamp(1 - gap / 3.5) * 5.5
    n = T.noise(T.attr('rest'), 3, 6) * 7 - 3.5
    return T.clamp((far + n - dist) / 5.) * (1 - T.smooth(te, DET, DET + .1) * .80)
def molten(T, p, cool=1.):
    n = T.noise(p, 2.6, 10, .6, dist=1.1)
    return T.ramp(n, ((.30, (.012, .004, .006)), (.44, (.16, .012, .004)), (.52, (.95, .11, .01)), (.62, (1, .42, .06)), (.75, (1, .85, .5)))), n
def surface_A():
    m, T = material('Umbra surface'); p = T.attr('rest'); h, r = heightA(T, p)
    land = T.smooth(h, .502, .512); coast = T.smooth(h, .455, .505); fine = T.noise(p, 22, 10, .62)
    sea = T.mix(coast, (.0015, .004, .022), (.006, .035, .11))
    vein = T.noise(p + (T.noise(p, 3, 4, vec=True) - .5) * .5, 5, 6, dist=.8)
    glow_sea = T.smooth(1 - (vein * 2 - 1).abs(), .955, 1.) * (1 - land) * T.smooth(T.noise(p, 1.7, 3), .5, .64)
    rock = T.mix(T.smooth(h + (fine - .5) * .08, .51, .62), (.022, .008, .035), (.105, .045, .15))
    rock = T.mix(T.smooth(r * (h - .42) * 6 + (fine - .5) * .5, .42, .95), rock, (.36, .27, .46))
    col = T.mix(land, sea, rock)
    wp = p + (T.noise(p, 5, 6, vec=True) - .5) * .22
    f1 = T.voronoi(wp, 3.1, 'DISTANCE_TO_EDGE'); f2 = T.voronoi(wp, 8.5, 'DISTANCE_TO_EDGE')
    zone = T.smooth(T.noise(p + 4.4, 1.5, 4), .47, .6) * land
    cracks = T.smooth(f1, .035, .004) * zone + T.smooth(f2, .045, .004) * T.smooth(zone, .55, 1) * .55
    halo = T.smooth(f1, .16, 0) ** 2 * zone * .16
    H = heat_front(T); mc, mn = molten(T, p * 2.2)
    net = T.max(T.smooth(f1, .10, .01), T.smooth(f2, .12, .01))
    hot = T.clamp(net * H * 2.2 + T.smooth(H, .72, 1.) * T.smooth(mn, .42, .55))
    b = T.bump((T.max(h, .507) * 5 + r * land * .45 + fine * land * .20 - cracks * .25) * .30, .85)
    bs = T.bsdf(T.mix(hot, col, (.01, .005, .005)), T.mixf(land, .34, .85), b, spec=T.mixf(land, .07, .12))
    em = T.vmul((1., .17, .02), (cracks * (fine * 1.5 + .35) * 7 + halo * 3)) + T.vmul((.03, .22, 1.), glow_sea * .55) + T.vmul(mc, hot * 5)
    T.out(T.addsh(bs, T.emit(em))); return m
def surface_B():
    m, T = material('Aurelia surface'); p = T.attr('rest'); h, cell, edge = heightB(T, p)
    land = T.smooth(h, .497, .505); fine = T.noise(p, 26, 9, .6); shelf = T.smooth(h, .40, .5)
    facets = T.voronoi_color(p + (T.noise(p + 7.3, 1.9, 5, vec=True) - .5) * .35, 17)
    sea = T.mix(shelf, (.0, .11, .19), (.02, .50, .55))
    gold = T.mix(T.smooth(h + (fine - .5) * .07, .50, .60), (.42, .17, .035), (.95, .58, .16))
    gold = T.mix(T.smooth(h + (fine - .5) * .05, .585, .66), gold, (1., .90, .68))
    gold = gold * (facets.x() * .5 + .68)
    col = T.mix(land, sea, gold)
    lat = T.smooth(edge, .03, .003) * land * T.smooth(T.noise(p + 1.1, 1.8, 3), .46, .58)
    pulse = (T.sin(p.length() * 0 + p.z() * 14 - dval(T, 't') * 1.6) * .5 + .5) ** 3
    H = heat_front(T); mc, mn = molten(T, p * 2.); net = T.max(T.smooth(edge, .16, .01), T.smooth(T.voronoi(p + (T.noise(p, 4, 5, vec=True) - .5) * .25, 3.2, 'DISTANCE_TO_EDGE'), .09, .01))
    hot = T.clamp(net * H * 2.2 + T.smooth(H, .72, 1.) * T.smooth(mn, .42, .55))
    b = T.bump((T.max(h, .50) * 5 + facets.y() * land * .32 + fine * land * .16) * .26, .8)
    bs = T.bsdf(T.mix(hot, col, (.02, .008, .004)), T.mixf(land, .16, .42), b, metal=land * .35, spec=.55)
    em = T.vmul((1., .72, .30), lat * (pulse * 3.2 + 1.2)) + T.vmul((.02, .50, .60), shelf * (1 - land) * .10) + T.vmul(mc, hot * 5)
    T.out(T.addsh(bs, T.emit(em))); return m
def clouds(name, col, lo, hi, scale, seed, stretch, storm):
    m, T = material(name, True); p = T.attr('rest'); q = p * stretch + seed
    te = dval(T, 'te'); gap = dval(T, 'gap'); t = dval(T, 't')
    turb = T.clamp(1 - gap / 9) * .55 + .45
    q = q + (T.noise(q + t * .01, scale * .8, 4, vec=True) - .5) * turb
    big = T.noise(q, scale, 14, .60, dist=.35); den = T.smooth(big, lo, hi) * T.smooth(T.noise(p + seed, 1.2, 3), .36, .58)
    H = heat_front(T); a = T.clamp(den) * .93 * (1 - T.smooth(H, .1, .75))
    bs = T.bsdf(col, .9, T.bump(big * .9, .55), spec=.05)
    flick = T.smooth(T.noise(p * 1. + T.floor(t * 9) * 3.7, 3.1, 1), .69, .76) * den * storm
    T.out(T.mixsh(a, T.transp(), T.addsh(bs, T.emit(T.vmul((.35, .55, 1.), flick * 9))))); return m
def molten_mat():
    m, T = material('Molten rock'); p = T.attr('rest'); age = T.max(dval(T, 'te') - DET, 0)
    deep = T.smooth(p.length(), 1.0, .72); c, n = molten(T, p * 3.4)
    k = T.exp(age * -.30) * 6.5 + .5
    col = T.ramp(n * .55 + deep * .55 - T.min(age * .022, .22), ((.24, (.008, .004, .006)), (.40, (.17, .011, .003)), (.53, (.95, .10, .008)), (.68, (1, .40, .05)), (.86, (1, .86, .5))))
    T.out(T.addsh(T.bsdf((.05, .035, .045), .8, T.bump(n * .5, .8)), T.emit(T.vmul(col, k)))); return m
def rock_mat(name, base, glow):
    m, T = material(name); p = T.tex('Object'); n = T.noise(p, 2.2, 8, .6)
    b = T.bsdf(T.mix(n, (base[0] * .3, base[1] * .3, base[2] * .3), base), .85, T.bump(n, .7))
    if glow:
        hot = T.attr_inst('hot'); age = T.max(dval(T, 'te') - DET, 0)
        e = T.ramp(n * .6 + hot * .6 - T.min(age * .03, .3), ((.38, (0, 0, 0)), (.52, (.8, .06, .005)), (.70, (1, .36, .04)), (.9, (1, .8, .42))))
        b = T.addsh(b, T.emit(T.vmul(e, T.exp(age * -.25) * 7 + .5)))
    T.out(b); return m

# ---------- geometry ----------
def mesh_object(name, v, f, col, mats=(), smooth=True, attrs=None, face_mat=None):
    me = bpy.data.meshes.new(name); me.from_pydata(v, [], f); me.update()
    if smooth: me.shade_smooth()
    for k, a in (attrs or {}).items():
        a = np.asarray(a, np.float32); vec = a.ndim == 2
        me.attributes.new(k, 'FLOAT_VECTOR' if vec else 'FLOAT', 'POINT').data.foreach_set('vector' if vec else 'value', a.ravel())
    for m in mats: me.materials.append(m)
    if face_mat is not None: me.polygons.foreach_set('material_index', np.asarray(face_mat, np.int32))
    o = bpy.data.objects.new(name, me); col.objects.link(o); return o
def ico(n):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=n, radius=1); o = bpy.context.object; me = o.data
    v = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', v); f = np.empty(len(me.polygons) * 3, int); me.polygons.foreach_get('vertices', f)
    bpy.data.objects.remove(o); v = v.reshape(-1, 3); return v / np.linalg.norm(v, axis=1)[:, None], f.reshape(-1, 3)
def geo_nodes(o, build):
    g = bpy.data.node_groups.new(o.name + ' motion', 'GeometryNodeTree')
    g.interface.new_socket('Geometry', in_out='INPUT', socket_type='NodeSocketGeometry'); g.interface.new_socket('Geometry', in_out='OUTPUT', socket_type='NodeSocketGeometry')
    T = Tree(g); i = g.nodes.new('NodeGroupInput'); u = g.nodes.new('NodeGroupOutput')
    g.links.new(build(T, i.outputs[0]), u.inputs[0]); o.modifiers.new('Motion', 'NODES').node_group = g
LOW = bool(os.environ.get('LOW'))                      # the light version that goes to Roblox
V7, F7 = ico(4 if LOW else 7)
AX = {'A': Vector((.18, -.30, 1)).normalized(), 'B': Vector((-.38, -.22, 1)).normalized()}
def spun(T, p, who): return T.rotate(p, AX[who], dval(T, 't') * (.045 if who == 'A' else -.055) + (.5 if who == 'A' else 2.2))
def terrain(who):                                      # mountains and coast, worked out once from the same noise the surface uses
    o = mesh_object('tmp', V7, [], CA, attrs={'rest': V7})
    def build(T, geo):
        hs = heightA(T, T.attr('rest')) if who == 'A' else heightB(T, T.attr('rest'))
        up = T.max(hs[0], .505) * .10 - .0505 + (hs[1] * .006 * T.smooth(hs[0], .5, .56) if who == 'A' else 0)
        return T.set_pos(geo, T.vec(up, 0, 0))
    geo_nodes(o, build); me = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data; v = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', v); bpy.data.objects.remove(o); return v[::3]
def planet(name, who, R, mat, col, lift=0.):
    s = 1 if who == 'A' else -1; o = mesh_object(name, V7, F7.tolist(), col, [mat], attrs={'rest': V7, 'up': terrain(who) if not lift else np.full(len(V7), lift)})
    def build(T, geo):
        p = T.attr('rest'); gap, te = dval(T, 'gap'), dval(T, 'te')
        q = spun(T, p * (T.attrf('up') + 1), who)
        k = T.clamp(1 - gap / 9) ** 2 * .17                                    # tidal stretch toward the other world
        face = T.max(q.x() * s, 0); x = q.x() + face ** 3 * k * s; sq = 1 - face * k * .55
        cx = -s * (gap * .5 + R); wx = x * R + cx
        over = T.max(wx * s + .02, 0)                                           # past the contact plane: flatten and splash sideways
        rad = sq * R * (over * .07 + 1) + 0
        P = T.vec(wx - over * s, q.y() * rad, q.z() * rad)
        return T.show(T.set_pos(geo, P), te < DET + .06)
    geo_nodes(o, build); return o
matA, matB, hotm = surface_A(), surface_B(), molten_mat()
planet('Umbra', 'A', RA, matA, CA); planet('Aurelia', 'B', RB, matB, CB)
planet('Umbra clouds', 'A', RA, clouds('Umbra storm clouds', (.42, .47, .72), .50, .66, 2.3, 3.3, (1, 1, 1.9), 1.), CA, .012)
planet('Aurelia clouds', 'B', RB, clouds('Aurelia pearl clouds', (1, .93, .82), .53, .70, 2.6, 9.1, (1, 1, 2.6), .25), CB, .013)

def rotm(ax, a):                                       # numpy rotation of points about an axis
    ax = np.asarray(ax); return lambda P: P * math.cos(a) + np.cross(ax, P) * math.sin(a) + np.outer(P @ ax, ax) * (1 - math.cos(a))
def noise3(P, f, seed):                                # cheap smooth wobble for fracture lines
    r = np.random.default_rng(seed); return sum(np.sin(P @ r.normal(size=3) * f * (1.7 ** i) + r.random() * 6) / 1.6 ** i for i in range(6))
VIEW = tuple(Vector((.55, -.785, .28)).normalized())
def fracture(name, who, R, mat, col, n):               # the planet cut into thick jagged plates with molten insides
    s = 1 if who == 'A' else -1; V, F = V7, F7; sd = rng.normal(size=(n, 3)); sd[: n // 3] += np.array([s * 1.6, 0, 0]); sd /= np.linalg.norm(sd, axis=1)[:, None]
    W = V + np.stack([noise3(V, 5, 5 + i) for i in range(3)], 1) * .028; cell = np.argmax(W @ sd.T, 1); fc = cell[F[:, 0]]
    vs, fs, mi, cen, vel, ax, spin, rest = [], [], [], [], [], [], [], []; off = 0
    for c in range(n):
        f = F[fc == c]
        if len(f) < (12 if LOW else 30): continue
        ids, inv = np.unique(f, return_inverse=True); f = inv.reshape(-1, 3); P = V[ids]; k = len(P); mid = P.mean(0)
        be = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); _, ix, ct = np.unique(np.sort(be, 1), axis=0, return_index=True, return_counts=True); be = be[ix[ct == 1]]; bv = np.unique(be)
        for _ in range(9):                             # relax the outline so the plates do not show triangle teeth
            sm, nn = np.zeros_like(P), np.zeros(k)
            for x, y in ((0, 1), (1, 0)): np.add.at(sm, be[:, x], P[be[:, y]]); np.add.at(nn, be[:, x], 1)
            P[bv] = P[bv] * .4 + sm[bv] / nn[bv][:, None] * .6
        P[bv] /= np.linalg.norm(P[bv], axis=1)[:, None]
        th = rng.uniform(.16, .40); inner = P * (1 - th * (.75 + .16 * noise3(P, 6, 90 + c))[:, None].clip(.35, 1.4)); inner = inner + (mid * (1 - th) - inner) * rng.uniform(.15, .5)
        e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); key = np.sort(e, 1); _, ix, ct = np.unique(key, axis=0, return_index=True, return_counts=True); e = e[ix[ct == 1]]
        # rim gets its own vertices so the edge stays sharp
        rim = np.unique(e); ri = {a: i for i, a in enumerate(rim)}; m = len(rim); lv = 5; rows = []
        for l in range(lv):
            u = l / (lv - 1); Q = P[rim] * (1 - u) + inner[rim] * u; amp = math.sin(math.pi * u) * .035; rows.append(Q + np.stack([noise3(Q, 14, 40 + i) for i in range(3)], 1) * amp)
        verts = np.concatenate([P, inner] + rows); q = []
        for a, b in e:
            for l in range(lv - 1): x, y = 2 * k + l * m + ri[a], 2 * k + l * m + ri[b]; q.append((y, x, x + m, y + m))
        fs += (f + off).tolist() + (f[:, ::-1] + k + off).tolist() + [tuple(int(i) + off for i in z) for z in q]; mi += [0] * len(f) + [1] * (len(f) + len(q))
        N = len(verts); off += N; vs.append(verts); rest.append(verts); cen.append(np.tile(mid * (1 - th / 2), (N, 1)))
        d = mid / np.linalg.norm(mid) + np.array([-s * .62, 0, 0]) + rng.normal(size=3) * .22; d /= np.linalg.norm(d)
        vel.append(np.tile(d * rng.uniform(4.5, 13) * (60 / max(len(f), 60)) ** .12, (N, 1))); a = rng.normal(size=3); ax.append(np.tile(a / np.linalg.norm(a), (N, 1))); spin.append(np.full(N, rng.uniform(.10, .55)))
    cat = np.concatenate; o = mesh_object(name, cat(vs), fs, col, [mat, hotm], attrs=dict(rest=cat(rest), centre=cat(cen), vel=cat(vel), axis=cat(ax), spin=cat(spin)), face_mat=mi)
    def build(T, geo):
        te = dval(T, 'te'); d = T.max(te - DET, 0); far = (1 - T.exp(d * -1.5)) * 2.2 + d * .45
        c = spun(T, T.attr('centre'), who) * R; q = spun(T, T.attr('rest'), who) * R - c
        P = c + T.rotate(q, T.attr('axis'), T.attrf('spin') * far * 1.5) + spun(T, T.attr('vel'), who) * far + T.vec(-s * (dval(T, 'gap') * .5 + R), 0, 0)
        C0 = c + spun(T, T.attr('vel'), who) * far; along = T.vm('DOT_PRODUCT', C0, VIEW, out=1); side = C0 - T.vmul(VIEW, along); L_ = T.max(side.length(), .5)   # leave the last view of the new star clear
        P = P + side * (T.max(14 - L_, 0) / L_ * T.smooth(d, 3, 7) * T.smooth(along, 0, 6))
        return T.show(T.set_pos(geo, P), te >= DET + .06)
    geo_nodes(o, build); return o
fracture('Umbra fragments', 'A', RA, matA, CD, 34 if LOW else 74); fracture('Aurelia fragments', 'B', RB, matB, CD, 28 if LOW else 58)

# ---------- Aurelia's rings, dragged toward Umbra ----------
def ring_mat():
    m, T = material('Aurelia rings', True); p = T.attr('rest'); r = p.length()
    band = T.noise(T.vec(r * 9, 0, 0), 2.2, 9, .7); fineb = T.noise(T.vec(r * 60, 3, 0), 1.3, 4)
    a = T.smooth(band * .7 + fineb * .3, .40, .66) * T.smooth(r, 1.36, 1.44) * T.smooth(r, 2.22, 2.05) * (1 - T.smooth(r, 1.80, 1.82) * T.smooth(r, 1.88, 1.86))
    grit = T.noise(p, 60, 4) * .8 + .5
    c = T.mix(T.smooth(r, 1.4, 2.1), (1., .78, .42), (.55, .85, .95))
    T.out(T.mixsh(T.clamp(a * .72 * grit), T.transp(), T.addsh(T.bsdf(c, .8, None), T.emit(T.vmul(c, .05))))); return m
RQ = rotm((1, 0, 0), .42); RQ2 = rotm((0, 1, 0), -.26); tilt = lambda P: RQ2(RQ(P))
def ring_motion(T, p):
    gap, te = dval(T, 'gap'), dval(T, 'te'); P = p * RB + T.vec(gap * .5 + RB, 0, 0)
    side = T.smooth(p.x(), -.15, -2.1); pull = T.clamp(1 - gap / 13) ** 1.5
    n = T.noise(p, 2.4, 5, vec=True) - .5
    P = P + T.vec(side * pull * -6, P.y() * side * pull * -.62, P.z() * side * pull * -.62) + n * (pull * (side * 4 + .7))
    return P, T.max(te, 0)
u, w = np.meshgrid(np.linspace(0, 2 * math.pi, 721)[:-1], np.linspace(1.34, 2.24, 60)); P = tilt(np.stack([np.cos(u) * w, np.sin(u) * w, 0 * w], -1).reshape(-1, 3))
q = [(j * 720 + i, j * 720 + (i + 1) % 720, (j + 1) * 720 + (i + 1) % 720, (j + 1) * 720 + i) for j in range(59) for i in range(720)]
ring = mesh_object('Aurelia rings', P, q, CB, [ring_mat()], attrs={'rest': P})
def b(T, geo): P, x = ring_motion(T, T.attr('rest')); return T.show(T.set_pos(geo, P * (x * .10 + 1)), dval(T, 'te') < DET + .06)
geo_nodes(ring, b)

# ---------- rocks ----------
rocks = bpy.data.collections.new('Rock shapes')
def rock_shapes(tag, mat):
    c = bpy.data.collections.new('Rocks ' + tag)
    for i in range(6):
        V, F = ico(3); r = np.random.default_rng(i); 
        for _ in range(14): n = r.normal(size=3); n /= np.linalg.norm(n); d = V @ n; V = V - np.outer((d - r.uniform(.45, .8)).clip(0), n)
        V *= r.uniform(.6, 1.15, 3); V *= (1 + .05 * noise3(V, 5, i))[:, None]; o = mesh_object(f'Rock {tag} {i}', V, F.tolist(), c, [mat])
    return c
cold, hot = rock_shapes('cold', rock_mat('Cold rock', (.30, .25, .30), False)), rock_shapes('hot', rock_mat('Burning rock', (.12, .08, .09), True))
def scatter(name, attrs, shapes, motion):
    n = len(attrs['size']); o = mesh_object(name, attrs['p0'], [], CD, attrs=attrs)
    def build(T, geo):
        P, shown = motion(T); t = dval(T, 't')
        return T.show(T.instances(T.set_pos(geo, P), shapes, T.attr('axis') * (t * T.attrf('spin')), T.attrf('size')), shown)
    geo_nodes(o, build)
def common(n, lo, hi, e=3.): return dict(size=lo * (hi / lo) ** (rng.random(n) ** e), axis=rng.normal(size=(n, 3)), spin=rng.uniform(.1, .9, n), hot=rng.random(n))
n = 9000; a = rng.random(n) * 2 * math.pi; r = rng.uniform(1.42, 2.16, n); pr = tilt(np.stack([np.cos(a) * r, np.sin(a) * r, rng.normal(size=n) * .010], 1))
def m1(T): P, x = ring_motion(T, T.attr('p0')); return P * (x * .10 + 1), dval(T, 'te') < DET + .06
scatter('Ring boulders', dict(p0=pr, **common(n, .012, .16, 5)), cold, m1)
n = 1100; P = rng.normal(size=(n, 3)); P = P / np.linalg.norm(P, axis=1)[:, None] * (rng.uniform(4, 46, n)[:, None]) * np.array([.55, 1, 1])
def m2(T):                                             # loose rocks fall inward faster as the gap closes
    p = T.attr('p0'); gap = dval(T, 'gap'); k = T.clamp(1 - gap / 26); r = T.vec(0, p.y(), p.z()).length()
    q = T.rotate(p, (1, 0, 0), k ** 2 * 26 / (r + 5) + dval(T, 't') * .01); s = 1 - k ** 2 * .45
    return T.vec(q.x() * s, q.y() * s, q.z() * s), dval(T, 'te') < DET + .06
P[:, 0] = np.where(np.hypot(P[:, 1], P[:, 2]) < 11, P[:, 0] * .1, P[:, 0]); scatter('Drifting rocks', dict(p0=P, **common(n, .03, .55)), cold, m2)
n = 5200; P = rng.normal(size=(n, 3)); flat = rng.random(n) < .42; P[flat, 0] *= .09; P /= np.linalg.norm(P, axis=1)[:, None]; P[P @ np.array(VIEW) > .86] *= -1; sp = rng.uniform(3, 17, n) * np.where(flat, 1.25, 1)
def m3(T):
    d = T.max(dval(T, 'te') - DET, 0); far = (1 - T.exp(d * -1.7)) * 2.4 + d * .5; p = T.attr('p0')
    return p * 6 + p * (T.attrf('speed') * far), dval(T, 'te') >= DET + .06
scatter('Ejecta', dict(p0=P, speed=sp, **common(n, .05, 1.15, 4)), hot, m3)

# ---------- space, lights ----------
W = S.world = bpy.data.worlds.new('Deep space'); W.use_nodes = True; W.node_tree.nodes.clear(); T = Tree(W.node_tree); p = T.tex('Generated')
def stars(sc, size, pw, seed):
    q = p + seed; d = T.voronoi(q, sc, 'F1'); c = T.voronoi_color(q, sc); lum = c.x() ** pw
    tint = T.mix(c.y(), (.55, .72, 1.), (1., .80, .58)); return T.vmul(tint, T.smooth(d, size, size * .25) * lum)
neb = T.noise(p + (T.noise(p, 1.5, 5, vec=True) - .5) * .9, 1.5, 12, .56); veil = T.smooth(neb, .38, .72) * T.smooth(T.noise(p + 5, .9, 4), .30, .62)
lane = T.smooth(T.noise(p + 2.2, 2.6, 10, .62), .36, .60)
nc = T.mix(T.smooth(T.noise(p + 8.8, 1.1, 3), .38, .62), (.085, .018, .17), (.012, .070, .14))
sky = T.vmul(nc, veil * (lane * .8 + .2) * 2.6) + T.vmul((.9, .30, .20), T.smooth(neb, .62, .86) * lane * .20) + (.0012, .0014, .0030) + stars(150, .075, 7, 0) * 5. + stars(60, .055, 9, 3) * 16. + stars(310, .11, 3, 6) * (veil * 1.2 + .55)
n = W.node_tree.nodes; bg = n.new('ShaderNodeBackground'); wo = n.new('ShaderNodeOutputWorld'); T.link(sky, bg.inputs[0]); W.node_tree.links.new(bg.outputs[0], wo.inputs[0])
def light(name, kind, col, energy, rot=None):
    l = bpy.data.lights.new(name, kind); l.color = col; l.energy = energy; o = bpy.data.objects.new(name, l); CC.objects.link(o)
    if rot: o.rotation_euler = (-Vector(rot)).to_track_quat('-Z', 'Y').to_euler()
    return o
SUN = Vector((-.62, -.55, .56)).normalized(); light('Sun', 'SUN', (1, .95, .88), 4.6, SUN).data; bpy.data.lights['Sun'].angle = .01; bpy.data.lights['Sun'].specular_factor = .35
light('Nebula fill', 'SUN', (.30, .42, 1.), .10, Vector((.8, .3, -.5))).data.use_shadow = False
x = light('Blast light', 'POINT', (1, .50, .20), 0); x.data.shadow_soft_size = 3; drive(x.data, 'energy', 'power')
x = light('Contact light', 'POINT', (.55, .62, 1.), 0); x.data.shadow_soft_size = 1.5; x.data.specular_factor = .05; x.data.use_shadow = False
drive(x.data, 'energy', 'max(0, 1 - gap / 6) ** 2 * 5200 * (1 if te < 1.5 else 0)')

# ---------- shots ----------
S.render.fps = FPS; S.render.resolution_x, S.render.resolution_y = (1920, 1080) if MODE == 'wide' else (1080, 1920)
frame = 0; clock = 0.; S['shots'] = []
for shot in SHOTS[MODE]:
    n = int(round(shot['dur'] * FPS)); cam = bpy.data.cameras.new(shot['name']); co = bpy.data.objects.new(shot['name'], cam); CC.objects.link(co); co.rotation_mode = 'QUATERNION'
    cam.clip_end = 3000; cam.clip_start = .05; cam.sensor_fit = 'HORIZONTAL' if MODE == 'wide' else 'VERTICAL'; cam.sensor_width = 36; cam.sensor_height = 36
    m = S.timeline_markers.new(shot['name'], frame=frame); m.camera = co; prev = None
    for i in range(n):
        u = i / (n - 1); f = frame + i; g, te = ease_keys(shot['gap'], u, shot.get('lin')), ease_keys(shot['te'], u, True)
        d = te - DET; dt = shot.get('rate', 1.) / FPS; clock += dt
        D['gap'], D['te'], D['t'] = float(g), float(te), clock
        D['power'] = float(0 if te < 0 else 9000 * te if d < 0 else 3.2e5 * math.exp(-d * 1.1) + 7e4 * math.exp(-d * .10))
        D['flash'] = float(math.exp(-max(d, 0) * 9) if d > -.02 else 0)
        for k in PROPS: D.keyframe_insert(f'["{k}"]', frame=f)
        pos, tar, roll, lens = (np.array(ease_keys([(a, k[j]) for a, k in shot['cam']], u)) for j in range(4))
        sh = shot.get('shake'); 
        if sh: a = sh(u, d) * .01; tt = i / FPS; tar = tar + a * np.linalg.norm(pos - tar) * np.array([math.sin(tt * 47) + math.sin(tt * 71 + 1), 0, math.sin(tt * 59 + 2) + math.sin(tt * 83)]) * .5
        co.location = pos; quat = (Vector(tar) - Vector(pos)).to_track_quat('-Z', 'Y') @ __import__('mathutils').Quaternion((0, 0, 1), math.radians(float(roll)))
        if prev and quat.dot(prev) < 0: quat.negate()
        prev = quat; co.rotation_quaternion = quat; cam.lens = float(lens)
        co.keyframe_insert('location', frame=f); co.keyframe_insert('rotation_quaternion', frame=f); cam.keyframe_insert('lens', frame=f)
    clock += 4; frame += n
S.frame_start, S.frame_end = 0, frame - 1; S.camera = bpy.data.objects[SHOTS[MODE][0]['name']]
e = S.eevee; e.taa_render_samples = 24; e.use_raytracing = False; e.use_shadows = True; e.use_volumetric_shadows = False
S.render.image_settings.media_type = 'MULTI_LAYER_IMAGE'; S.render.image_settings.file_format = 'OPEN_EXR_MULTILAYER'; S.render.image_settings.color_depth = '32'; S.render.image_settings.exr_codec = 'NONE'
S.view_layers[0].use_pass_z = True; S.view_settings.view_transform = 'ACES 1.3'

# ---------- compositing scene: volumetric frames in, finished picture out ----------
K = bpy.data.scenes.new('Compositing'); K.render.resolution_x, K.render.resolution_y = S.render.resolution_x, S.render.resolution_y; K.render.fps = FPS; K.frame_start, K.frame_end = 0, frame - 1
K.camera = S.camera; K.view_settings.view_transform = 'ACES 1.3'; K.render.image_settings.file_format = 'PNG'; K.render.image_settings.color_mode = 'RGB'; K.render.image_settings.compression = 15; K.eevee.taa_render_samples = 1
g = bpy.data.node_groups.new('Film finish', 'CompositorNodeTree'); g.interface.new_socket('Image', in_out='OUTPUT', socket_type='NodeSocketColor'); K.compositing_node_group = g
N = g.nodes.new; im = N('CompositorNodeImage'); im.name = 'Volumetrics'
gl = N('CompositorNodeGlare'); gl.name = 'Bloom'; st = N('CompositorNodeGlare'); st.name = 'Flash streaks'; ld = N('CompositorNodeLensdist'); cb = N('CompositorNodeColorBalance'); o = N('NodeGroupOutput')
for x, v in (('Type', 'Bloom'), ('Quality', 'High'), ('Threshold', 1.1), ('Smoothness', .4), ('Strength', .42), ('Size', .62), ('Maximum', 30.), ('Clamp', True)): gl.inputs[x].default_value = v
for x, v in (('Type', 'Streaks'), ('Quality', 'Medium'), ('Threshold', 6.), ('Strength', 0.), ('Streaks', 2), ('Streaks Angle', 0. if MODE == 'wide' else 0.), ('Iterations', 4), ('Fade', .94), ('Tint', (.45, .7, 1., 1.))): st.inputs[x].default_value = v
drive(st.inputs['Strength'], 'default_value', 'flash * .35')
ld.inputs['Dispersion'].default_value = .006; ld.inputs['Distortion'].default_value = 0.; ld.inputs['Fit'].default_value = True
L = g.links.new; img = bpy.data.images.new('Volumetrics', 4, 4, float_buffer=True); img.source = 'FILE'; img.filepath = os.path.join(VOL, '00000.exr'); im.image = img
L(im.outputs[0], gl.inputs[0]); L(gl.outputs[0], st.inputs[0]); L(st.outputs[0], ld.inputs[0]); L(ld.outputs[0], cb.inputs[0]); L(cb.outputs[0], o.inputs[0])
for i, x in enumerate((im, gl, st, ld, cb, o)): x.location = (i * 260, 0)
bpy.ops.wm.save_as_mainfile(filepath=OUT, compress=True); print('SAVED', OUT, 'frames', frame, 'verts', sum(len(m.vertices) for m in bpy.data.meshes))
