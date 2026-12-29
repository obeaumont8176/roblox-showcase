# The floating sanctuary: layered rock, terraces, pagoda, gates, bridge, cherry trees, planting and water.
from kit import *
GROUND = -11.0                                     # height of the Studio baseplate in modelling units
ROCKS = ('#8b8d8c', '#77797b', '#9b978d', '#686b70'); SOIL, SOIL2 = '#6a4a33', '#8a6344'; GR, GR2, GR3 = '#3d7a34', '#5fa343', '#93c95a'; MO, MO2 = '#4d6f2f', '#7a9a44'
RED, RED2, REDD = '#a5241d', '#c9382a', '#6d1613'; WOOD, WOOD2 = '#4a2f20', '#7a5236'; GOLD, GOLD2 = '#c08a2c', '#f0cb6a'; TILE, TILE2 = '#2b343d', '#4a5a66'; PL = '#efe2c8'
PINKS = (('#e2709c', '#f195b6', '#fcbcd0'), ('#e986a8', '#f6abc3', '#fdcfdd'), ('#d55f92', '#ea88b0', '#f8b3ca'))
META = dict(falls=[], splash=[], petals=[], pools=[], sway={})
def sway(name, at_, kind, amp, parent=None, lag=None):
    joint(name, parent, [at_], free=True); META['sway'][name] = dict(kind=kind, amp=amp, lag=float(rng.uniform(0, 1)) if lag is None else lag); return name

# ------------------------------------------------------------------ rock
FALLS = (math.atan2(-6, 1.85), math.atan2(-4.2, -5.0), 1.18)
def lip(a, z=.27): r = outline(a) * 1.05; return (r * math.cos(a), r * math.sin(a), z)      # just past the turf, where a fall lets go
def outline(a): return 6.2 * (1 + .065 * math.sin(3 * a + .5) + .045 * math.sin(5 * a + 2) + .03 * math.sin(9 * a + 1))
PROF = [(0, 1.0), (-.35, .985), (-.42, .94), (-.95, .95), (-1.05, .885), (-1.7, .90), (-1.8, .83), (-2.5, .80), (-2.62, .74), (-3.3, .71), (-3.42, .64), (-4.2, .60), (-4.32, .53), (-5.1, .49), (-5.2, .42), (-6.0, .37), (-6.1, .30), (-7.0, .235), (-7.1, .18), (-8.0, .12), (-9.3, .02)]
def prof(z): return float(np.interp(-z, [-p[0] for p in PROF], [p[1] for p in PROF]))
def edge(a, z=0): r = outline(a) * prof(z); return np.array((r * math.cos(a), r * math.sin(a), z))
def tier_r(a, rx, ry, sd): return (rx * ry / math.hypot(ry * math.cos(a), rx * math.sin(a))) * (1 + .05 * math.sin(4 * a + sd) + .035 * math.sin(7 * a + sd * 2))
T2 = (0., 1.0, 4.35, 3.55, 1.1, 1.3); T3 = (0., 1.55, 2.95, 2.55, 2.1, 4.1)     # centre x y, radii, top height, seed
def inside(x, y, T): a = math.atan2(y - T[1], x - T[0]); return math.hypot(x - T[0], y - T[1]) < tier_r(a, T[2], T[3], T[5])
def ground(x, y): return T3[4] if inside(x, y, T3) else T2[4] if inside(x, y, T2) else 0.0

def loft(rings, colour, mat, smooth=12, cap=True):
    k = len(rings[0]); v = np.vstack(rings); fa = [(i * k + j, (i + 1) * k + j, (i + 1) * k + (j + 1) % k, i * k + (j + 1) % k) for i in range(len(rings) - 1) for j in range(k)]
    if cap: fa += [tuple(range(k)), tuple(reversed(range((len(rings) - 1) * k, len(rings) * k)))]
    return add(v, fa, colour, kind=mat, smooth=smooth)

def cliffs():
    k = 58; A = np.linspace(0, 2 * math.pi, k, endpoint=False); n1 = rng.uniform(-.05, .05, k); rings, cs = [], []
    with group('Island Rock', 'Rock'):
        for i, (z, p) in enumerate(PROF):
            if i % 3 == 0: n1 = rng.uniform(-.055, .055, k)
            r = [outline(a) * p * (1 + n1[j] * 1.4 + rng.uniform(-.012, .012)) for j, a in enumerate(A)]; dz = rng.uniform(-.10, .10, k) * (0 if i == 0 else 1)
            rings.append(np.array([(q * math.cos(a), q * math.sin(a), z + d) for q, a, d in zip(r, A, dz)])); ledge = i % 2 == 1
            b = col(SOIL2) if z > -.5 and i else col(ROCKS[(i // 2) % 4]); cs += [np.clip((mix(b, MO2, .62) if (ledge and rng.random() < .5 and z > -5) else b) * rng.uniform(.82, 1.12), 0, 1) for _ in A]
        loft(rings, np.array(cs), 'Rock')
        for z, s in ((-.9, 9.6), (-2.2, 8.0), (-3.4, 6.4), (-4.6, 4.9), (-5.8, 3.5), (-7.0, 2.1), (-8.1, 1.0)):
            for w in (0, 45): shadow((0, 0, z), (math.cos(math.radians(w)), math.sin(math.radians(w)), 0), (0, 0, 1), (s * .74, 1.3, s * .74))
        # boulders, buttresses and hanging spikes
        for i in range(150):
            a = rng.uniform(0, 2 * math.pi); z = -rng.uniform(.95, 6.8); q = edge(a, z); s = rng.uniform(.28, .62) * (1 + .5 * prof(z)) * .85
            if any(abs((a - x + math.pi) % (2 * math.pi) - math.pi) < .28 for x in FALLS) and z > -4: continue      # nothing juts through the falls
            c = ROCKS[int(rng.integers(4))]; rock(q * (.97, .97, 1), (s * rng.uniform(.7, 1.1), s * rng.uniform(.7, 1.1), s * rng.uniform(.9, 1.9)), c, mix(c, MO2, .55) if z > -4.5 and rng.random() < .45 else None, .2)
        for i in range(34):
            a = rng.uniform(0, 2 * math.pi); z = -rng.uniform(3.0, 7.6); q = edge(a, z) * (.85, .85, 1); L = rng.uniform(.9, 2.3); r = rng.uniform(.22, .5)
            tube([q + V(0, 0, .5), q - V(0, 0, L * .5), q - V(rng.uniform(-.1, .1), rng.uniform(-.1, .1), L)], [r, r * .6, .02], ROCKS[i % 4], '#5b5e63', 6, 5, smooth=12)
        tube([(0, 0, -7.4), (.15, -.1, -8.8), (.05, 0, -10.0)], [.75, .42, .03], ROCKS[1], '#55585e', 8, 6, smooth=12)
    with group('Floating Rocks', 'Rock'):
        for i, (x, y, z, s) in enumerate(((-7.8, -4.6, -6.9, .55), (-8.6, -2.6, -7.6, .34), (4.9, -6.1, -7.3, .5), (6.6, -4.2, -8.2, .3), (7.4, 4.8, -5.2, .6), (-6.8, 5.6, -5.6, .5), (2.4, 6.6, -7.8, .42), (-5.4, -6.7, -8.6, .26))):
            use(sway(f'Drift{i}', (x, y, z), 'bob', .28)); rock((x, y, z), (s, s * .9, s * 1.15), ROCKS[i % 4], None, .22, 2); ico((x, y, z + s * .72), (s * .82, s * .74, s * .3), GR2, 2, 'Grass', 15, .1); tube([(x, y, z), (x, y, z - s * 1.9)], [s * .7, .02], ROCKS[i % 4], None, 6, 3, smooth=12)
        use()

def terraces():
    k = 60; A = np.linspace(0, 2 * math.pi, k, endpoint=False)
    def cap(cx, cy, rad, z, seed):
        """Grass top with an uneven overhanging lip that drips over the rock."""
        g = np.random.default_rng(seed); drip = g.uniform(.10, .42, k); R = [rad(a) for a in A]; rings = []
        for s, dz in ((1.0, None), (1.035, 'd'), (1.045, -.05), (1.0, .06), (.86, .09), (.6, .12), (.3, .10), (.02, .11)): rings.append(np.array([(cx + r * s * math.cos(a), cy + r * s * math.sin(a), z + (-.12 if dz is None else -d if dz == 'd' else dz + (g.uniform(-.03, .03) if s > .1 else 0))) for r, a, d in zip(R, A, drip)]))
        cs = np.vstack([np.tile(col(c), (k, 1)) * g.uniform(.86, 1.12, (k, 1)) for c in (GR, GR, GR2, GR2, GR3, GR2, GR2, GR2)]); rings = rings[::-1]; loft(rings, np.clip(cs[::-1], 0, 1), 'Grass', 25, cap=False)
    with group('Terrain Grass', 'Grass'): cap(0, 0, outline, 0, 3); cap(T2[0], T2[1], lambda a: tier_r(a, *T2[2:4], T2[5]), T2[4], 4); cap(T3[0], T3[1], lambda a: tier_r(a, *T3[2:4], T3[5]), T3[4], 5)
    with group('Terrain Rock', 'Rock', shade=True):
        for T, z0 in ((T2, 0), (T3, T2[4])):
            h = T[4] - z0; shadow((T[0], T[1], z0 + h / 2 - .1), (1, 0, 0), (0, 1, 0), (T[2] * 1.3, T[3] * 1.3, h * .8)); n = int(12 * (T[2] + T[3]) / 2.6)
            loft([np.array([(T[0] + tier_r(a, *T[2:4], T[5]) * s * math.cos(a), T[1] + tier_r(a, *T[2:4], T[5]) * s * math.sin(a), z) for a in A]) for s, z in ((.97, T[4]), (1.0, z0 - .1))], col(SOIL), 'Rock')
            for lay in range(2):    # stacked, slightly tumbled stone blocks
                for i in range(n):
                    a = 2 * math.pi * (i + .5 * lay) / n + rng.uniform(-.04, .04); r = tier_r(a, *T[2:4], T[5]) + (.12 - .1 * lay); x, y = T[0] + r * math.cos(a), T[1] + r * math.sin(a); hh = h * (.58 if lay == 0 else .5) * rng.uniform(.85, 1.12); w = 2 * math.pi * r / n * rng.uniform(.92, 1.16)
                    box((x, y, z0 + (hh / 2 if lay == 0 else h - hh / 2 - .08)), (rng.uniform(.42, .62), w, hh), jit(ROCKS[int(rng.integers(4))], .1), math.degrees(a) + rng.uniform(-7, 7), rng.uniform(.82, .96), bevel=.07)
        for x, y, s in ((-5.2, 1.6, .5), (-1.6, 5.2, .55), (3.2, 4.9, .6), (5.3, 1.9, .5), (-2.9, -4.9, .42), (3.4, -5.0, .38), (-5.4, -1.6, .34), (4.9, -2.9, .36), (-3.4, 3.2, .5), (1.9, 3.6, .4), (-.2, 4.9, .45)):
            z = ground(x, y); c = ROCKS[int(rng.integers(4))]; rock((x, y, z + s * .3), (s, s * .85, s * 1.2), c, mix(c, MO2, .6), .18, 2); rock((x + s * .9, y - s * .4, z + s * .1), (s * .5, s * .5, s * .5), c, mix(c, MO2, .5))
    with group('Moss', 'Moss'):
        for i in range(70): a = rng.uniform(0, 2 * math.pi); z = -rng.uniform(.6, 4.2); q = edge(a, z); s = rng.uniform(.18, .42); ico(q, (s, s, s * .4), mix(MO, MO2, rng.random()), 1, smooth=20, rough=.15, rot=(0, 0, rng.uniform(0, 90)), top=MO2)

# ------------------------------------------------------------------ buildings (local frame: front is -Y, base at z = 0)
def roof(e, top, H, lift, ribs=.21, z=0.0, tip=.42):
    """Hipped roof: tiled, sagging, corners swept up, gold trim. e, top: half widths."""
    w = lambda v: e * (1 - v) + top * v
    def pt(x, v, off=0): ww = w(v); return V(x, -ww, z + H * v ** 1.55 + lift * min(1, abs(x) / ww) ** 3 * (1 - v) ** 2 + off)
    shadow((0, 0, z - .045), (1, 0, 0), (0, 1, 0), (e * 1.84, e * 1.84, .04)); shadow((0, 0, z + H * .16), (1, 0, 0), (0, 1, 0), (e * .85, e * .85, H * .34))
    U = np.linspace(-1, 1, 15); VV = np.linspace(0, 1, 8)
    for q in range(4):
        with at(rot=(0, 0, 90 * q)):
            g = np.array([pt(u * w(v), v) for v in VV for u in U]); fa = [(i * 15 + j, i * 15 + j + 1, i * 15 + j + 16, i * 15 + j + 15) for i in range(7) for j in range(14)]
            add(g, fa, np.array([mix(TILE, TILE2, .2 + .5 * v) for v in VV for _ in U]), kind='RoofTile', smooth=50)
            add(g * (.985, .985, 1) - V(0, 0, .075), [tuple(reversed(x)) for x in fa], col(REDD), kind='RedLacquer', smooth=50)
            for x in np.arange(-math.floor(e / ribs) * ribs, e, ribs):
                vm = 1 if abs(x) <= top else (e - abs(x)) / (e - top)
                if vm < .06: continue
                c = jit(TILE2, .12); tube([pt(x, v, .02) for v in np.linspace(0, vm * .98, 6)], [.052, .046], c, mix(TILE, TILE2, .5), 5, 6, 'RoofTile', smooth=50); p = pt(x, 0, .0); box(p + V(0, -.02, 0), (.10, .07, .10), GOLD2, kind='Gold')
                if int(round(x / ribs)) % 2 == 0: box(p + V(0, .24, -.10), (.055, .5, .06), RED2, kind='RedLacquer')
            tube([pt(u * e, 0, -.055) for u in U], [.045, .045], GOLD, GOLD2, 5, 15, 'Gold', smooth=60)
            hip = [pt(w(v), v, .05) for v in np.linspace(1, 0, 7)]; d = unit(hip[-1] - hip[-2]); tube(hip + [hip[-1] + d * tip * .5 + V(0, 0, tip * .22), hip[-1] + d * tip * .72 + V(0, 0, tip * .75)], [.075, .085, .085, .07, .012], TILE2, GOLD2, 6, 16, 'Gold', smooth=60)

def windows(a, h, z, bays, door=False):
    """One wall: red columns, panelled base, lit lattice windows."""
    w = 2 * a / bays
    for i in range(bays + 1): tube([(-a + i * w, -a, z), (-a + i * w, -a, z + h)], [.075, .062], RED, RED2, 8, 3, 'RedLacquer', smooth=50); box((-a + i * w, -a, z + .05), (.2, .2, .1), GOLD, kind='Gold')
    for i in range(bays):
        x = -a + (i + .5) * w; d = door and i == bays // 2; b, t = (z + .03, z + h * .84) if d else (z + h * .34, z + h * .82); ww = w * .74
        box((x, -a + .03, z + h * .5), (w, .06, h), WOOD, kind='Wood')
        if not d: box((x, -a - .02, z + h * .17), (w * .8, .05, h * .24), RED, kind='RedLacquer')
        box((x, -a - .015, (b + t) / 2), (ww, .03, t - b), '#f3b766' if not d else WOOD2, kind='Window' if not d else 'Wood')
        for k in range(5 if not d else 3): box((x - ww / 2 + ww * k / (4 if not d else 2), -a - .04, (b + t) / 2), (.028, .035, t - b), WOOD, kind='Wood')
        for k in range(4): box((x, -a - .042, b + (t - b) * k / 3), (ww + .03, .035, .028), WOOD, kind='Wood')
        if d: box((x - .05, -a - .06, (b + t) / 2), (.03, .03, .16), GOLD2, kind='Gold'); box((x + .05, -a - .06, (b + t) / 2), (.03, .03, .16), GOLD2, kind='Gold')
    box((0, -a - .02, z + h * .91), (2 * a + .16, .12, h * .1), RED2, kind='RedLacquer')

def railing(a, z, h=.24, gap=None):
    n = max(3, int(2 * a / .36))
    for i in range(n + 1):
        x = -a + 2 * a * i / n
        if gap and abs(x) < gap: continue
        box((x, -a, z + h / 2), (.05, .05, h), RED, kind='RedLacquer');
        if i in (0, n): box((x, -a, z + h + .03), (.08, .08, .07), GOLD2, kind='Gold')
    for zz in (h * .45, h * .92):
        if gap:
            for s in (1, -1): box((s * (a + gap) / 2, -a, z + zz), (a - gap, .045, .04), RED2, kind='RedLacquer')
        else: box((0, -a, z + zz), (2 * a, .045, .04), RED2, kind='RedLacquer')

def lantern(p, name, s=1.0):
    p = np.asarray(p, float); use(sway(name, p, 'hang', 1.0)); tube([p, p - V(0, 0, .14 * s)], [.012, .012], GOLD, None, 4, 2, 'Gold')
    with at(p - V(0, 0, .3 * s), scale=s): lathe([(.05, .17), (.12, .12), (.15, 0), (.12, -.12), (.05, -.17)], ['#d8402c', '#ea5a3a', '#ff7a4c', '#ea5a3a', '#d8402c'], 9, 'Glow', 60); lathe([(.06, .2), (.06, .16)], GOLD, 8, 'Gold'); lathe([(.06, -.16), (.05, -.2)], GOLD, 8, 'Gold'); tube([(0, 0, -.2), (0, 0, -.38)], [.03, .01], GOLD2, None, 5, 2, 'Gold')
    use()
def world_(p): return f.world(p)

def pagoda():
    with group('Pagoda', 'RedLacquer'), at((0, 1.55, T3[4] + .08)):
        for i, (r, h) in enumerate(((2.05, .22), (1.86, .2))): box((0, 0, .11 + i * .2), (2 * r, 2 * r, h), ('#8f8d86', '#a5a298')[i], kind='Stone', bevel=.12)
        shadow((0, 0, 1.0), (1, 0, 0), (0, 1, 0), (2.7, 2.7, 1.0))
        for i in range(3): box((0, -2.0 - .16 * (2 - i), .07 + .13 * i), (1.0, .34, .14), '#b0ada3', kind='Stone', bevel=.03)
        z = .42; A = [1.42, 1.18, .96, .76, .56]; H = [1.04, .84, .74, .66, .58]; RH = [.66, .58, .52, .46, .95]
        for i, (a, h, rh) in enumerate(zip(A, H, RH)):
            shadow((0, 0, z + h / 2), (1, 0, 0), (0, 1, 0), (1.85 * a, 1.85 * a, h * .9))
            box((0, 0, z + .04), (2 * a + .72, 2 * a + .72, .10), WOOD2, kind='Wood'); box((0, 0, z - .03), (2 * a + .6, 2 * a + .6, .08), REDD)
            for q in range(4):
                with at(rot=(0, 0, 90 * q)): windows(a, h, z + .08, 5 if i == 0 else 3, door=(q == 0 and i < 1) or (i > 0 and i % 2 == 0)); railing(a + .3, z + .09, .24 - .02 * i, .32 if (q == 0 and i == 0) else None)
            z += h + .08
            for q in range(4):   # bracket sets carrying the eaves
                with at(rot=(0, 0, 90 * q)):
                    for x in np.linspace(-a, a, 5 if i < 2 else 4):
                        for k in range(3): box((x, -a - .08 - .11 * k, z + .02 + .065 * k), (.10 + .05 * k, .2, .06), (RED2, GOLD, RED)[k], kind=('RedLacquer', 'Gold', 'RedLacquer')[k])
            e = a + .92 - .05 * i; roof(e, .06 if i == 4 else A[i + 1] + .22, rh, .30 - .02 * i, .2, z + .16)
            for q, (sx, sy) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))): lantern((sx * (e - .03), sy * (e - .03), z + .16 + .22), f'Lantern{i}{q}', .85 - .08 * i)
            z += .16 + rh - (.10 if i < 4 else 0)
        with at((0, 0, z - .06)): lathe([(.20, 0), (.22, .08), (.10, .14), (.13, .22), (.05, .28)], [GOLD, GOLD2, GOLD, GOLD2, GOLD], 10, 'Gold', 40); tube([(0, 0, .2), (0, 0, 1.45)], [.045, .02], GOLD, GOLD2, 6, 4, 'Gold')
        for k in range(6):
            with at((0, 0, z + .32 + .13 * k)): lathe([(.05, -.02), (.17 - .018 * k, -.01), (.17 - .018 * k, .015), (.05, .03)], GOLD2, 12, 'Gold', 30)
        ico((0, 0, z + 1.36), (.075, .075, .1), GOLD2, 2, 'Gold', 70); tube([(0, 0, z + 1.4), (0, 0, z + 1.66)], [.05, .004], GOLD2, None, 6, 3, 'Gold')

def hut(name, x, y, rz, a, h, tiers=1):
    with group(name, 'RedLacquer'), at((x, y, ground(x, y) + .06), (0, 0, rz)):
        box((0, 0, .1), (2 * a + .5, 2 * a + .5, .24), '#98958c', kind='Stone', bevel=.08); box((0, 0, .25), (2 * a + .34, 2 * a + .34, .07), WOOD2, kind='Wood'); shadow((0, 0, h * .5 + .2), (1, 0, 0), (0, 1, 0), (2 * a * .95, 2 * a * .95, h))
        for q in range(4):
            with at(rot=(0, 0, 90 * q)): windows(a, h, .28, 3 if a > .5 else 1, door=q == 0 and a > .5)
        z = .28 + h; roof(a + .46, .1, .62, .22, .17, z + .06, .3); box((0, 0, z + .72), (.16, .16, .12), GOLD, kind='Gold'); ico((0, 0, z + .84), .08, GOLD2, 2, 'Gold', 70)
        for s in (-1, 1): box((s * (a + .12), -a - .18, .5), (.05, .05, .5), RED2)

def torii(name, p, rz, s=1.0):
    with group(name, 'RedLacquer', shade=True), at(p, (0, 0, rz), s):
        for x in (-.78, .78): tube([(x * 1.06, 0, 0), (x, 0, 1.75)], [.115, .095], RED, RED2, 10, 5, smooth=60); lathe_at((x * 1.06, 0, .0), [(.18, 0), (.18, .14), (.13, .2)], '#2b2422'); box((x, 0, 1.28), (.2, .2, .06), GOLD, kind='Gold')
        box((0, 0, 1.36), (1.98, .13, .15), RED2, bevel=.02); box((0, 0, 1.55), (.2, .15, .3), GOLD, kind='Gold'); box((0, -.085, 1.55), (.13, .02, .22), '#1d2a36', kind='Wood')
        U = np.linspace(-1, 1, 11)
        for w, h, z0, c, k in ((.20, .14, 1.78, RED2, 'RedLacquer'), (.30, .10, 1.90, TILE, 'RoofTile')):
            v = []
            for u in U: L = 1.25 if k == 'RoofTile' else 1.18; zz = z0 + .17 * abs(u) ** 2.4; v += [(u * L, -w / 2, zz - h / 2), (u * L, w / 2, zz - h / 2), (u * L, w / 2, zz + h / 2), (u * L, -w / 2, zz + h / 2)]
            add(np.array(v), [(i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j)[::-1] for i in range(10) for j in range(4)] + [(0, 1, 2, 3)[::-1], (40, 41, 42, 43)], col(c), kind=k, smooth=25)
        rope = [(-.74, -.02, 1.24), (-.36, -.02, 1.08), (0, -.02, 1.03), (.36, -.02, 1.08), (.74, -.02, 1.24)]; tube(rope, [.035, .055, .035], '#d9bf86', '#efdcae', 6, 13, 'Plaster', ridges=.25)
        for i, x in enumerate((-.42, -.14, .14, .42)): z = float(np.interp(abs(x), (0, .36, .74), (1.03, 1.08, 1.24))); use(sway(f'{name}Paper{i}'.replace(' ', ''), (x, -.02, z), 'hang', 1.6)); add(np.array([(x - .05, -.03, z), (x + .05, -.03, z), (x + .01, -.05, z - .12), (x + .09, -.05, z - .12), (x - .03, -.03, z - .26), (x + .05, -.03, z - .26)]), [(0, 2, 3, 1), (2, 4, 5, 3), (1, 3, 2, 0), (3, 5, 4, 2)], col('#fffaf0'), kind='Plaster'); use()
def lathe_at(c, p, color, n=10, kind='Stone'):
    with at(c): lathe(p, color, n, kind, 30)

def stone_lantern(x, y, s=1.0):
    with group('Stone Lanterns', 'Stone', shade=True), at((x, y, ground(x, y) + .08), (0, 0, rng.uniform(-12, 12)), s):
        lathe([(.24, 0), (.24, .08), (.13, .14), (.085, .2), (.085, .52), (.2, .6), (.2, .66)], ['#8f8d86', '#a3a098', '#a3a098', '#96938b', '#a3a098', '#aca99f', '#aca99f'], 8, smooth=20); box((0, 0, .78), (.24, .24, .22), '#ffcf7d', kind='Glow')
        for a in (-1, 1):
            for b in (-1, 1): box((a * .12, b * .12, .78), (.055, .055, .24), '#8f8d86')
        lathe([(.06, 1.14), (.09, 1.06), (.16, .98), (.33, .90), (.30, .86)][::-1], ['#7d7b75', '#8f8d86', '#a3a098', '#a3a098', '#aca99f'], 8, smooth=20)

def bridge(c, rz, L=2.0, W=.62, rise=.42):
    with group('Bridges', 'RedLacquer', shade=True), at(c, (0, 0, rz)):
        z = lambda x: rise * (1 - (2 * x / L) ** 2)
        for i in range(17): x = -L / 2 + L * i / 16; s = math.degrees(math.atan(-8 * rise * x / L ** 2)); box((x, 0, z(x)), (L / 16 * .9, W, .055), jit(WOOD2, .1), kind='Wood', rot=(0, -s, 0))
        for sd in (-1, 1):
            y = sd * W / 2; tube([(x, y, z(x) - .07) for x in np.linspace(-L / 2, L / 2, 9)], [.055, .055], RED, RED2, 6, 13, smooth=50)
            for h in (.17, .34): tube([(x, y, z(x) + h) for x in np.linspace(-L / 2, L / 2, 9)], [.028, .028], RED2, None, 6, 13, smooth=50)
            for x in np.linspace(-L / 2, L / 2, 7): box((x, y, z(x) + .17), (.055, .055, .42), RED); ico((x, y, z(x) + .42), .05, GOLD2, 1, 'Gold', 60)

def steps(p0, p1, n, w=.8):
    p0, p1 = np.array(p0, float), np.array(p1, float); d = p1 - p0; rz = math.degrees(math.atan2(d[1], d[0])) + 90
    with group('Stone Steps', 'Stone', shade=True):
        for i in range(n): q = p0 + d * (i + .5) / n; box((q[0], q[1], q[2] + d[2] / n * .5 - .16), (w * rng.uniform(.94, 1.04), math.hypot(d[0], d[1]) / n * 1.25, .42), jit('#a7a49a', .07), -rz if False else rz, bevel=.035)
def path(pts, n):
    with group('Garden Paths', 'Stone'):
        Q = spline([(*p, 0) for p in pts], n); D = np.gradient(Q, axis=0)
        for q, d in zip(Q, D):
            sd = unit(np.cross(d, (0, 0, 1)))
            for k in (-1, 1): r = rng.uniform(.14, .2); x, y = (q + sd * k * .17 + rng.normal(0, .02, 3))[:2]; ico((x, y, ground(x, y) + .10), (r, r * .9, .05), jit('#aaa69b', .1), 1, smooth=15, rough=.1, rot=(0, 0, rng.uniform(0, 90)))

# ------------------------------------------------------------------ trees and planting
def tree(name, x, y, H, lean, spread, pal, seed, puffs=5):
    global rng; g = np.random.default_rng(seed); z = ground(x, y) - .05; o = V(x, y, z); ln = V(*lean, 0); C = PINKS[pal]; base = sway(name, o, 'tree', 1.0)
    trunk = [o, o + V(0, 0, H * .22) + ln * .25 + V(.08, .05, 0) * H, o + V(0, 0, H * .45) + ln * .55 - V(.06, .03, 0) * H, o + V(0, 0, H * .66) + ln]; tip = trunk[-1]; r = .15 * H ** .8
    with group('Cherry Trunks', 'Bark', shade=True):
        use(base); tube(trunk, [r * 1.25, r * .85, r * .72, r * .5], '#3f2a22', '#6b4a3a', 9, 12, smooth=25, rib=.10)
        for i in range(5): a = i * 1.257 + .4; d = V(math.cos(a), math.sin(a), 0); tube([o + V(0, 0, r * 1.1) + d * r * .4, o + d * r * 1.7 + V(0, 0, .1), o + d * r * 2.9], [r * .5, r * .32, .02], '#3f2a22', '#5b4033', 6, 5, smooth=25)
        ends = []
        for i in range(puffs):
            a = 2 * math.pi * i / puffs + g.uniform(-.35, .35); d = V(math.cos(a), math.sin(a), 0); s0 = spline(trunk, 20)[int(g.integers(10, 18))]; e = tip + d * spread * g.uniform(.62, 1.0) + V(0, 0, H * g.uniform(.02, .24)); m = (s0 + e) / 2 + V(0, 0, -.10 * H) + d * .1
            tube([s0, m, e], [r * .48, r * .32, r * .12], '#573c30', '#7a5746', 7, 8, smooth=25); k = m * .5 + e * .5; e2 = k + unit(np.cross(d, (0, 0, 1)) * g.choice((-1, 1)) + V(0, 0, .8)) * spread * .4; tube([k, (k + e2) / 2 + V(0, 0, -.04), e2], [r * .22, r * .16, r * .07], '#6b4a3a', '#7a5746', 5, 5, smooth=25); ends.append(e)
        ends.append(tip + V(0, 0, H * .30)); tube([tip, ends[-1]], [r * .45, r * .15], '#573c30', '#7a5746', 6, 4, smooth=25)
    with group('Cherry Blossoms', 'Blossom'):
        for i, e in enumerate(ends):
            use(sway(f'{name}Puff{i}', e - V(0, 0, .15), 'puff', 1.0, base)); s = spread * g.uniform(.50, .64) * (1.12 if i == len(ends) - 1 else 1); shadow(e, (1, 0, 0), (0, 1, 0), (s * .8, s * .8, s * .5))
            for j in range(5):   # fused lumps, dark below and pale on top, then loose petals standing off the surface
                q = e + g.normal(0, 1, 3) * (s * .36, s * .36, s * .16) * (j > 0); rr = s * (g.uniform(.62, .72) if j == 0 else g.uniform(.38, .52)); ico(q, (rr, rr, rr * .72), C[0], 2, smooth=14, rough=.09, rot=(0, 0, g.uniform(0, 90)), top=C[2])
                for _ in range(int(20 * rr / .5)):
                    n = unit(g.normal(0, 1, 3)); n[2] = abs(n[2]) * .9 - .15; n = unit(n); p = q + n * (rr, rr, rr * .72); c = C[min(2, int(g.integers(0, 2)) + (n[2] > .35))]; a = unit(np.cross(n, g.normal(0, 1, 3))); b = np.cross(n, a); w = g.uniform(.055, .095); u = n * w * .7
                    add(np.array([p - n * .02, p + a * w + u, p + (a + b) * w * .8 + u * 1.3, p + b * w + u, p - a * w + u, p - (a + b) * w * .8 + u * 1.3, p - b * w + u]), [(0, 1, 2, 3), (0, 4, 5, 6)], col(c) * g.uniform(.94, 1.04))
            META['petals'].append([*e, float(s)])
        for i in range(26): a, rr = g.uniform(0, 6.28), g.uniform(.2, 1.3) * spread; px, py = x + rr * math.cos(a), y + rr * math.sin(a); use();
        use()
    with group('Fallen Petals', 'Petal'):
        for i in range(60):
            a, rr = g.uniform(0, 6.28), g.uniform(.1, 1.5) * spread; px, py = tip[0] + rr * math.cos(a), tip[1] + rr * math.sin(a)
            if math.hypot(px, py) < outline(math.atan2(py, px)) * .93: w = g.uniform(.04, .075); pz = ground(px, py) + .135; t = g.uniform(0, 6.28); u, v = V(math.cos(t), math.sin(t), .12) * w, V(-math.sin(t), math.cos(t), 0) * w * .7; add(np.array([V(px, py, pz) + u, V(px, py, pz) + v, V(px, py, pz) - u, V(px, py, pz) - v]), [(0, 1, 2, 3)], col(C[1 + i % 2]))

def keepout(x, y): return any(math.hypot(x - a, y - b) < r for a, b, r in KEEP)
KEEP = [(0, 1.55, 2.55), (3.15, -.25, .95), (2.75, -3.1, 1.25), (2.2, -4.7, .8), (-1.25, -4.55, .55), (-1.15, -3.3, .85), (-.4, -1.8, .75), (-4.15, -2.95, 1.0), (-3.0, -.55, .85), (4.6, -1.35, .75), (.3, -4.7, .5)]
def planting():
    clump = {}
    def wind(x, y, z):
        k = (int(math.floor(x / 1.7)), int(math.floor(y / 1.7)), int(z > .5) + int(z > 1.6))
        if k not in clump: clump[k] = sway(f'Wind{len(clump)}', V((k[0] + .5) * 1.7, (k[1] + .5) * 1.7, z), 'grass', 1.0, lag=(k[0] * .13 + k[1] * .09) % 1)
        use(clump[k])
    pts = []
    for i in range(900):
        a, r = rng.uniform(0, 6.283), math.sqrt(rng.random()); x, y = outline(a) * .95 * r * math.cos(a), outline(a) * .95 * r * math.sin(a)
        if not keepout(x, y) and all(not (.94 < math.hypot(x - T[0], y - T[1]) / tier_r(math.atan2(y - T[1], x - T[0]), *T[2:4], T[5]) < 1.12) for T in (T2, T3)): pts.append((x, y, ground(x, y) + .08))
    with group('Grass Tufts', 'Leaves'):
        for x, y, z in pts[:330]:
            wind(x, y, z); h = rng.uniform(.14, .3)
            for k in range(5): d = V(rng.normal(0, .45), rng.normal(0, .45), 1); s = unit(np.cross(d, (rng.normal(), rng.normal(), 0))) * .022; p = V(x, y, z) + V(rng.normal(0, .05), rng.normal(0, .05), 0); t = p + d * h; add(np.array([p - s, p + s, t]), [(0, 1, 2), (0, 2, 1)], np.array([col(GR), col(GR), mix(GR3, '#d8ea8a', rng.random() * .5)]))
    with group('Flowers', 'Leaves'):
        for x, y, z in pts[330:420]:
            wind(x, y, z); c = ('#ffffff', '#ffe07a', '#c9a2ff', '#ff9fb8')[int(rng.integers(4))]; h = rng.uniform(.12, .24); tube([(x, y, z), (x + .02, y, z + h)], [.012, .01], GR, None, 4, 2)
            for k in range(5): a = k * 1.257; d = V(math.cos(a), math.sin(a), .25); plate(V(x + .02, y, z + h), d, (0, 0, 1), .085, .065, c, c, .012, 0, LEAF)
            ico((x + .02, y, z + h + .012), .024, '#ffc23a', 1)
    with group('Ferns and Shrubs', 'Leaves'):
        for x, y, z in pts[420:475]:
            wind(x, y, z); n = int(rng.integers(6, 9)); L = rng.uniform(.3, .52)
            for k in range(n): a = 2 * math.pi * k / n + rng.uniform(-.2, .2); plate((x, y, z), V(math.cos(a), math.sin(a), .95), V(-math.cos(a) * .7, -math.sin(a) * .7, 1), L, .13, GR, GR3, .025, -.55, LEAF)
        for x, y, z in pts[475:505]:
            wind(x, y, z); s = rng.uniform(.16, .3)
            for k in range(3): ico(V(x, y, z + s * .5) + rng.normal(0, s * .4, 3) * (1, 1, .4), (s, s, s * .8), GR, 2, smooth=14, rough=.12, top=GR3)
    with group('Pines', 'Leaves'):   # cloud-pruned niwaki pines
        for i, (x, y, h) in enumerate(((-4.9, 1.0, 1.5), (4.7, 2.9, 1.7), (1.5, 4.6, 1.3), (-1.9, -1.55, .95), (5.3, -1.0, 1.0))):
            z = ground(x, y); use(sway(f'Pine{i}', V(x, y, z), 'tree', .8)); s = 1 if i % 2 else -1; tk = [V(x, y, z), V(x + .18 * s, y, z + h * .35), V(x - .16 * s, y + .06, z + h * .68), V(x + .05, y, z + h)]; tube(tk, [.1 * h, .075 * h, .055 * h, .03], '#4a3327', '#6b4a3a', 7, 10, 'Bark', smooth=25)
            for q, r in zip(spline(tk, 6)[2:], (.46, .42, .36, .30)): q = q + V(rng.uniform(-.2, .2), rng.uniform(-.12, .12), .05) * h; ico(q, (r * h * .9, r * h * .8, r * h * .32), '#24562f', 2, smooth=14, rough=.10, top='#5d9a4a'); shadow(q, (1, 0, 0), (0, 1, 0), (r * h, r * h, r * h * .3))
    with group('Hanging Vines', 'Leaves'):
        for i in range(44):
            a = rng.uniform(0, 6.283); q = edge(a, -.05) * (1.03, 1.03, 1); L = rng.uniform(.8, 2.4)
            if any(abs((a - b + math.pi) % (2 * math.pi) - math.pi) < .2 for b in (math.atan2(-5.9, 1.75), math.atan2(-4.0, -4.9))): continue
            n1 = sway(f'Vine{i}a', q, 'vine', 1.0); mid = q - V(0, 0, L * .5); n2 = sway(f'Vine{i}b', mid, 'vine', 1.4, n1, META['sway'][n1]['lag'] + .12); d = unit(V(q[0], q[1], 0)); P_ = spline([q + V(0, 0, .1), q + d * .1 - V(0, 0, L * .4), q + d * .02 - V(0, 0, L)], 12); use(n1, n2); tube(P_, [.022, .02, .01], '#3f6b2c', GR2, 4, 12)
            for j, p in enumerate(P_[1:]):
                for k in (-1, 1): sd = unit(np.cross(d, (0, 0, 1))) * k; plate(p, sd + d * .5 - V(0, 0, .5), d, .15, .11, GR, GR3 if j % 3 else GR2, .015, .1, LEAF)
        use()

# ------------------------------------------------------------------ water. UV v runs along the flow in texture tiles; Studio scrolls it.
AQ, AQ2, WH = '#35b6d6', '#8fe6f0', '#f4feff'
def ribbon(name, pts, W, n, bulge=.10, tile=1.6, fade=False):
    """Water sheet along a path: a shallow arched strip with frayed edges."""
    Q = spline(pts, n); D = np.gradient(Q, axis=0); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]); k = 9; v, c, uv = [], [], []; W = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(W)), W)
    for i in range(n):
        t = unit(D[i]); h = unit(np.cross(t, (0, 0, 1)) if abs(t[2]) < .93 else np.cross(t, unit(np.append(-Q[i][:2], 0)))) if i == 0 or True else 0
        if i and h @ prev < 0: h = -h
        prev = h; nn = unit(np.cross(h, t)); nn = nn if (nn[2] > 0 if abs(t[2]) < .8 else nn[:2] @ Q[i][:2] > 0) else -nn
        for j in range(k): x = j / (k - 1) * 2 - 1; fr = 1 + .10 * math.sin(i * 1.9 + (3 if x > 0 else 0)) * abs(x); v.append(Q[i] + h * x * W[i] / 2 * fr + nn * bulge * (1 - x * x)); c.append(mix(AQ2, WH, abs(x) ** 3 * .8)); uv.append((j / (k - 1) * max(1, round(W.mean() / .7)) * .5, L[i] / tile))
    fa = [(i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j) for i in range(n - 1) for j in range(k - 1)]; m = np.array(v); q = fa[(n // 2) * (k - 1) + 4]; nr = np.cross(m[q[1]] - m[q[0]], m[q[3]] - m[q[0]]); i = n // 2
    out_ = np.append(m[i * k + 4][:2], 0) if abs(unit(D[i])[2]) > .6 else V(0, 0, 1)
    if nr @ out_ < 0: fa = [tuple(reversed(x)) for x in fa]      # Studio draws both sides; normals must face out
    if 'Fall' in name or 'Strand' in name: META['falls'].append([name, float(W.mean()), Q[::2].tolist()])
    with group(name, 'Water'): add(m, fa, np.array(c), [[uv[a] for a in x] for x in fa], smooth=80)
def pool(name, x, y, z, rx, ry):
    with group(name, 'Water'):
        k = 28; v = [(x, y, z)] + [(x + rx * s * (1 + .06 * math.sin(3 * a)) * math.cos(a), y + ry * s * (1 + .06 * math.sin(3 * a)) * math.sin(a), z) for s in (.35, .7, 1) for a in np.linspace(0, 2 * math.pi, k, endpoint=False)]
        fa = [(0, 1 + j, 1 + (j + 1) % k) for j in range(k)] + [(1 + i * k + j, 1 + (i + 1) * k + j, 1 + (i + 1) * k + (j + 1) % k, 1 + i * k + (j + 1) % k) for i in range(2) for j in range(k)]; add(np.array(v), fa, np.array([mix('#1f8fb5', AQ2, min(1, math.hypot((p[0] - x) / rx, (p[1] - y) / ry))) for p in v]), [[((v[i][0]) / 2.2, (v[i][1]) / 2.2) for i in q] for q in fa], smooth=80)
    with group('Pool Stones', 'Rock', shade=True):
        for a in np.linspace(0, 2 * math.pi, int(9 * (rx + ry) / 1.6), endpoint=False):
            px, py = x + rx * 1.08 * math.cos(a), y + ry * 1.08 * math.sin(a); s = rng.uniform(.12, .22)
            if all(math.hypot(px - q[0], py - q[1]) > .42 for q in OUT): c = ROCKS[int(rng.integers(4))]; rock((px, py, z + .02), (s, s, s * .8), c, mix(c, MO2, .45))
    META['pools'].append([x, y, z, rx, ry])
def basin(i, p, r):
    """Where a long fall lands on the baseplate: a churned pool ringed with foam that heaves."""
    with group(f'Water Splash Pool{i}', 'Water'):
        k = 30; w = [1 + .10 * math.sin(5 * a + i) + .06 * math.sin(9 * a) for a in np.linspace(0, 2 * math.pi, k, endpoint=False)]; v = [(p[0], p[1], GROUND + .10)] + [(p[0] + r * s * w[j] * math.cos(2 * math.pi * j / k), p[1] + r * s * w[j] * math.sin(2 * math.pi * j / k), GROUND + z) for s, z in ((.5, .10), (.92, .09), (1, .0)) for j in range(k)]
        fa = [(0, 1 + j, 1 + (j + 1) % k) for j in range(k)] + [(1 + q * k + j, 1 + (q + 1) * k + j, 1 + (q + 1) * k + (j + 1) % k, 1 + q * k + (j + 1) % k) for q in range(2) for j in range(k)]; add(np.array(v), fa, np.array([col(WH)] + [mix(AQ2, WH, .7)] * k + [col(AQ2)] * k + [col(WH)] * k), [[(v[a][0] / 2.2, v[a][1] / 2.2) for a in q] for q in fa], smooth=80)
    with group('Splash Foam', 'Foam'):
        for j in range(26):
            a = 2 * math.pi * j / 26 + rng.uniform(-.1, .1); d = r * (rng.uniform(.93, 1.05) if j % 2 else rng.uniform(.2, .5)); q = V(p[0] + d * math.cos(a), p[1] + d * math.sin(a), GROUND + .08); s = rng.uniform(.13, .24) * r * (.75 if j % 2 else 1.1); use(sway(f'Foam{i}_{j}', q, 'foam', s)); ico(q, (s, s, s * .75), '#d9f3fa', 2, smooth=60, rough=.05, top='#ffffff')
    use()
OUT = [(3.05, -1.05), (2.95, -2.1), (2.2, -4.05), (-3.9, -2.15), (-4.6, -3.5), (2.8, .3)]
def fall_path(p, d, out, z1, n=9):
    p = np.asarray(p, float); d = unit(np.asarray((*d, 0), float)); H = p[2] - z1; return [p + d * out * math.sqrt(t) * (1 - .25 * t) - V(0, 0, H * t) for t in np.linspace(0, 1, n) ** 1.15]
def water():
    # spring on the top terrace > high pool > low pool > under the bridge > off the front rim
    pool('Water High Pool', 3.15, -.25, T2[4] + .16, .78, .74); pool('Water Low Pool', 2.75, -3.1, .15, 1.12, .92); pool('Water Lily Pond', -4.15, -2.95, .15, .82, .72)
    ribbon('Water Spring Fall', [(2.05, .75, 2.32), (2.45, .55, 2.30), (2.72, .30, 2.0), (2.86, .12, T2[4] + .16)], [.42, .5, .62], 14)
    ribbon('Water Middle Fall', [(3.1, -.8, T2[4] + .19), (3.08, -1.3, T2[4] + .20), (3.02, -2.0, T2[4] - .05), (2.96, -2.28, .55), (2.92, -2.42, .16)], [.55, .6, .72, .85], 18)
    ribbon('Water Stream', [(2.5, -3.8, .17), (2.25, -4.4, .25), (2.0, -5.1, .29), lip(FALLS[0])], [.8, .66, .72, .95], 16)
    F1 = fall_path(lip(FALLS[0]), (.12, -1), 1.75, GROUND + .06); ribbon('Water Great Fall', F1, [.95, 1.0, 1.05, 1.15, 1.3, 1.5], 44, .16, 2.0)
    for i, (dx, w) in enumerate(((-.62, .16), (.66, .2), (.25, .22))): ribbon(f'Water Great Strand{i}', [q + V(dx * (1 + .25 * t), -.12 - .1 * (i == 2), 0) for t, q in zip(np.linspace(0, 1, 9), F1)], [w, w * 1.3, w * .7, w * 1.5], 36, .07, 1.5)
    ribbon('Water Pond Fall', [(-3.25, -1.25, T2[4] + .2), (-3.5, -1.72, T2[4] + .1), (-3.72, -2.05, .6), (-3.82, -2.3, .16)], [.4, .46, .55], 14); ribbon('Water Pond Stream', [(-4.45, -3.45, .17), (-4.72, -3.85, .26), lip(FALLS[1])], [.5, .44, .52], 9)
    F2 = fall_path(lip(FALLS[1]), (-.75, -.66), 2.3, GROUND + .06); ribbon('Water Garden Fall', F2, [.52, .5, .56, .7, .8], 40, .1, 1.7)
    a = 1.18; q = lip(a); F3 = fall_path(q, (math.cos(a), math.sin(a)), 3.4, GROUND + .06); ribbon('Water Rear Stream', [(1.4, 3.75, .2 + 1.0), (1.75, 4.3, .75), (2.05, 4.8, .29), q], [.3, .42, .5], 14); ribbon('Water Rear Fall', F3, [.55, .55, .7, .85], 38, .1, 1.7)
    for p, r, k in ((F1[-1], 1.5, 1.0), (F2[-1], .95, .65), (F3[-1], .95, .6), ((2.90, .02, T2[4] + .18), .3, .16), ((2.92, -2.5, .17), .45, .26), ((-3.84, -2.4, .17), .3, .16)): META['splash'].append([*map(float, p), r, k])
    for i, (p, r) in enumerate(((F1[-1], 1.9), (F2[-1], 1.25), (F3[-1], 1.25))): basin(i, p, r)
    with group('Lily Pads', 'Leaves'):
        for x, y, s in ((-4.5, -2.7, .15), (-4.3, -3.2, .19), (-3.85, -3.25, .13), (3.3, -3.4, .17), (3.1, -2.75, .13)):
            use(sway(f'Lily{int(abs(x * 100 + y * 10))}', V(x, y, .16), 'lily', 1.0)); A = np.linspace(.25, 6.03, 13); add(np.array([(x, y, .19)] + [(x + s * math.cos(a), y + s * math.sin(a), .185) for a in A]), [(0, i + 1, i + 2) for i in range(12)], col(GR2))
            for k in range(6): a = k * 1.047; plate((x, y, .19), V(math.cos(a), math.sin(a), 1.1), V(-math.cos(a), -math.sin(a), 1), .1, .055, '#f48fb1', '#ffe3ec', .01, 0, LEAF)
    use()

def clouds():
    with group('Clouds', 'Cloud'):
        for i, (x, y, z, s) in enumerate(((-9.5, 4.5, -4.4, 1.25), (9.6, 6.0, -5.6, 1.35), (-7.6, -7.4, -9.2, .85), (7.9, -7.6, -8.8, 1.0), (.5, 10.0, -7.0, 1.5), (-11.0, -1.5, -8.0, 1.0), (11.2, -.5, -7.2, .9))):
            use(sway(f'Cloud{i}', V(x, y, z), 'cloud', 1.0))
            for j in range(7): k = (j - 3) / 3; r = s * (.62 - .34 * abs(k)) * rng.uniform(.9, 1.15); ico((x + k * s * 1.35, y + rng.uniform(-.55, .55) * s, z + r * .35), (r * 1.15, r, r * .78), '#dfeef6', 2, smooth=60, rough=.04, top='#ffffff')
        use()

def build():
    cliffs(); terraces(); pagoda()
    hut('Tea House', -3.0, -.35, -28, .62, .72); hut('Water Shrine', 4.55, -1.45, 24, .36, .5); hut('Rear Shrine', -2.6, 4.35, 160, .48, .6)
    torii('Great Torii', (-1.25, -4.55, .1), 8, 1.12); torii('Upper Torii', (-.22, -2.12, T2[4] + .1), 4, .72); torii('Rear Torii', (.2, 5.6, .1), 186, .8)
    steps((-1.2, -3.95, .06), (-1.05, -2.6, T2[4]), 7, 1.0); steps((-.2, -2.05, T2[4]), (-.08, -1.0, T3[4]), 6, .95); steps((.2, 5.45, .06), (.1, 4.5, T2[4]), 5, .85); path([(-1.6, -5.4), (-1.25, -4.7), (-1.2, -4.05)], 6); path([(-1.0, -4.2), (.2, -4.6), (1.1, -4.72)], 8); path([(3.25, -4.55), (4.4, -3.4), (4.6, -2.3)], 9); path([(-1.5, -3.9), (-2.7, -3.6), (-3.2, -2.9)], 7); path([(-1.0, -2.35), (-.5, -2.2)], 3)
    bridge((2.15, -4.62, .14), 4, 2.1); bridge((-4.72, -3.72, .12), -42, 1.15, .42, .24)
    for x, y, s in ((-1.95, -5.4, .85), (-.5, -5.45, .85), (-2.0, -3.55, .75), (.75, -1.7, .75), (4.0, -4.1, .8), (3.9, .55, .7), (-4.9, -.7, .8), (1.6, 5.0, .8)): stone_lantern(x, y, s)
    tree('CherryA', -5.0, -1.55, 2.7, (-.55, -.25), 1.25, 0, 11, 6); tree('CherryB', 4.6, .75, 3.0, (.45, .1), 1.35, 1, 12, 6); tree('CherryC', -4.0, 2.4, 2.6, (-.4, .3), 1.2, 2, 13, 5); tree('CherryD', 3.3, 3.5, 2.5, (.3, .45), 1.15, 0, 14, 5); tree('CherryE', .75, -3.35, 1.45, (.12, -.1), .62, 1, 15, 4); tree('CherryF', -2.95, -4.35, 1.25, (-.2, -.12), .55, 2, 16, 4)
    planting(); water(); clouds()
    print('island parts', len(PARTS), 'joints', len(JOINTS), 'shadows', len(SHADOWS))
