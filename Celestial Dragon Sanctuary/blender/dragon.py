# The celestial dragon: spine path, scaled body, legs, head, mane, whiskers, tail and its rig joints.
from kit import *
J0, J1, J2, J3 = '#14573a', '#23804f', '#44a86a', '#92d99c'; TQ, TQ2 = '#1d7f86', '#5cc4bd'; CREAM, CREAM2 = '#d9b878', '#f7e6b4'
HORN, HORN2 = '#6b4326', '#f0d9a6'; MANE, MANE2, MANE3 = '#c98a2c', '#f3cf73', '#fff3cf'; CLAW, CLAW2 = '#4a3324', '#f3e2bd'; FINC, FINC2 = '#0f6b73', '#f2c565'

def polar(a, r, z): a = math.radians(a); return (r * math.cos(a), r * math.sin(a), z)
# point, body radius, which way the back faces. Head end first.
PATH = [((6.55, -7.0, 4.55), .74, (0, .2, 1)), ((7.0, -5.75, 4.95), .76, (.1, .35, 1)), ((8.1, -4.5, 4.35), .80, (.3, .8, .7)), ((9.0, -3.75, 2.9), .88, (.4, 1, .25)), ((9.15, -2.6, 1.35), .95, (.45, .9, .45)),
        ((8.7, -.8, .15), 1.06, (.45, .35, 1)), ((7.95, 1.6, -.55), 1.12, (.5, .1, 1)), (polar(52, 7.6, -.95), 1.12, None), (polar(90, 7.15, -1.3), 1.10, None), (polar(130, 6.95, -1.95), 1.08, None),
        (polar(175, 6.6, -2.75), 1.07, None), (polar(215, 6.15, -3.35), 1.06, None), (polar(252, 5.85, -3.85), 1.05, None), (polar(292, 5.5, -4.35), 1.0, None), (polar(335, 5.2, -4.95), .95, None),
        (polar(385, 4.8, -5.5), .88, None), (polar(435, 4.45, -5.95), .80, None), (polar(485, 4.5, -6.3), .72, None), (polar(530, 5.3, -6.45), .63, None), (polar(562, 7.0, -6.15), .54, None),
        (polar(580, 8.7, -5.2), .45, None), (polar(588, 9.9, -3.7), .36, (-.9, -.2, .2)), (polar(590, 10.1, -2.1), .28, (-1, -.2, .1)), (polar(587, 9.3, -.9), .21, (-.5, 0, .9)), (polar(583, 8.35, -.75), .15, (.2, .2, 1))]
N = 900
P = spline([p for p, _, _ in PATH], N); _t = np.linspace(0, len(PATH) - 1, N); RAD = np.interp(_t, range(len(PATH)), [r for _, r, _ in PATH])
_u = np.array([d if d else unit(np.array((p[0] * .5 / np.hypot(p[0], p[1]), p[1] * .5 / np.hypot(p[0], p[1]), 1.))) for p, _, d in PATH], float)
T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True)
UP = np.array([np.interp(_t, range(len(PATH)), _u[:, i]) for i in range(3)]).T; UP -= T * np.sum(UP * T, 1, keepdims=True); UP /= np.linalg.norm(UP, axis=1, keepdims=True)
SIDE = np.cross(T, UP)
ARC = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); LEN = ARC[-1]
def on(s):
    """Spine frame at arc length s: point, tangent (towards the tail), up, side, radius."""
    i = lambda A: np.array([np.interp(s, ARC, A[:, k]) for k in range(3)])
    return i(P), unit(i(T)), unit(i(UP)), unit(i(SIDE)), float(np.interp(s, ARC, RAD))
def s_at(k): return float(np.interp(k, _t, ARC))     # arc length at path row k

BONES = 56; KNOT = np.linspace(0, LEN, BONES)
def spine_bones(s):
    x = np.clip(s / LEN * (BONES - 1), 0, BONES - 1 - 1e-6); i = int(x); u = x - i; u = u * u * (3 - 2 * u)
    return [(f'Spine{i:02d}', 1 - u), (f'Spine{i + 1:02d}', u)] if u > .001 else [(f'Spine{i:02d}', 1.)]

def ringpoint(s, a, k=1.0):
    """Skin point at angle a round the body (0 = back, pi = belly), and its outward normal."""
    p, t, u, d, r = on(s); ca, sa = math.cos(a), math.sin(a); r *= k
    q = p + u * ca * r * (1.08 if ca > 0 else .88) + d * sa * r * .96; return q, unit(u * ca / 1.0 + d * sa)

def tint(s, a, z):
    """Jade back, turquoise flanks, pale edge near the belly, soft bands down the length."""
    band = .5 + .5 * math.sin(s * .55 + 1.3 * math.sin(s * .17)); x = abs(a) / math.pi
    base = mix(J1, J0, max(0, .55 - x) * 1.3 * (.5 + .5 * band)); base = mix(base, TQ, .55 * math.exp(-((x - .5) / .14) ** 2) * band); base = mix(base, J2, max(0, x - .42) * 1.25)
    return np.clip(base * z, 0, 1), np.clip(mix(mix(base, J3, .42), CREAM2, max(0, x - .56) * .8) * z, 0, 1)

def body():
    for q in np.linspace(.4, LEN - .8, 110):   # hidden blocks that cast its shadow
        p_, t_, u_, d_, r_ = on(q)
        for w in (0, .785):
            with tag(s=q): shadow(p_, t_, u_ * math.cos(w) + d_ * math.sin(w), (.95, r_ * 1.12, r_ * 1.12))
    m, k = 260, 18; v, c, ss = [], [], []
    with group('Dragon Body', 'DragonScales'):
        for i in range(m):
            s = LEN * i / (m - 1)
            for j in range(k):
                a = 2 * math.pi * j / k; a = a - 2 * math.pi if a > math.pi else a; q, _ = ringpoint(s, a, .97); v.append(q); c.append(col(CREAM) * .8 if abs(a) > 2.25 else tint(s, a, .62)[0]); ss.append(s)
        fa = [(i * k + j, (i + 1) * k + j, (i + 1) * k + (j + 1) % k, i * k + (j + 1) % k) for i in range(m - 1) for j in range(k)] + [tuple(range(k)), tuple(reversed(range((m - 1) * k, m * k)))]
        with tag(s=np.array(ss)): add(np.array(v), fa, np.array(c), smooth=60)
        # overlapping scales in staggered rows, pointing at the tail
        s, row = .35, 0
        while s < LEN - .25:
            r = on(s)[4]; w = .50 * r ** .72 + .05; n = max(5, int(round(4.5 * r / (w * .74)))); L = w * 1.35
            for j in range(-(n // 2) - 1, n // 2 + 2):
                a = (j + (row % 2) * .5) / n * 4.5
                if abs(a) > 2.2: continue
                q, nn = ringpoint(s, a, .985); z = rng.uniform(.86, 1.12); c0, c1 = tint(s, a, z); _, t, _, _, _ = on(s); r2 = on(min(s + L, LEN))[4]
                big = 1.12 if abs(a) < .3 else 1
                with tag(s=s): scale(q - nn * .03, t + nn * (.13 + (r2 - r) * .5) + rng.normal(0, .025, 3), nn, L * big * rng.uniform(.95, 1.07), w * 1.12, c0, c1, .075 * r + .03, .03)
            s += L * .52; row += 1
    with group('Dragon Underside', 'DragonBelly'):
        s = .5
        while s < LEN - 1.2:
            p, t, u, d, r = on(s); L = .34 * r + .12; vv, cc = [], []; A = np.linspace(2.1, 2 * math.pi - 2.1, 9)
            for x, h, sh in ((0, 1.02, .72), (.35, 1.10, 1.0), (1.18, 1.03, .92)):
                for a in A:
                    q, nn = ringpoint(min(s + x * L, LEN), a, h); vv.append(q); cc.append(mix(CREAM, CREAM2, .5 + .5 * math.sin((a - 2.1) / (2 * math.pi - 4.2) * math.pi)) * sh)
            with tag(s=s): add(np.array(vv), [(i * 9 + j, i * 9 + j + 1, i * 9 + j + 10, i * 9 + j + 9) for i in range(2) for j in range(8)], np.array(cc), smooth=25)
            s += L * .96
    with group('Dragon Dorsal Fins', 'DragonMane'):
        s = 1.2; i = 0
        while s < LEN - 1.6:
            p, t, u, d, r = on(s); h = (.55 + .5 * r) * (1 if i % 2 else .78) * (1.25 if s < 9 else 1); q, _ = ringpoint(s, 0, .98)
            with tag(s=s):
                plate(q - u * .05, u * .8 + t * .85, -t, h, .30 * r + .16, FINC, FINC2 if i % 2 else TQ2, .08, .28, FEATHER)
                for sd in (1, -1): plate(q - u * .08 + d * sd * .1, u * .5 + t * .95 + d * sd * .4, u + d * sd, h * .62, .2 * r + .1, FINC, TQ2, .06, .12, FEATHER)
            s += .42 * r + .2; i += 1

def tail():
    p, t, u, d, r = on(LEN); joint('TailTuft', None, [p, p + t * 1.0], free=True)
    with group('Dragon Tail Tuft', 'DragonMane'):
        for i in range(4):   # overlapping flame-shaped locks, fanned out
            for a in np.linspace(-1.15, 1.15, 7 - i):
                n = f'TailLock{int(round((a + 1.2) * 2))}';
                L = (2.1 - .75 * abs(a)) * (1 - .16 * i); dr = unit(t * math.cos(a) + d * math.sin(a) * .9 + u * (.18 * (i - 1.2))); use('TailTuft')
                q = p - t * (.1 + i * .16); plate(q, dr, u, L, .52 - .05 * i, (MANE, FINC)[i % 2], (MANE3, MANE2, TQ2)[i % 3], .1, .16 * (1 if a > 0 else -1), [(0, .4), (.22, .85), (.45, 1), (.72, .62), (1, .02)])
        use()

# ------------------------------------------------------------------ legs
LEGS = {}
def leg(name, s, pts, radii, palm, toes, aim, grip=.55):
    """pts: shoulder (inside the body), elbow, wrist, foot. aim: the way the toes point; palm: the way the sole faces."""
    pts = [np.asarray(q, float) for q in pts]; aim, palm = unit(aim), unit(palm); aim = unit(aim - palm * (aim @ palm)); side = np.cross(aim, palm)
    n1, n2, n3 = name + 'Upper', name + 'Lower', name + 'Foot'; joint(n1, None, [pts[0], pts[1]], free=True); joint(n2, n1, [pts[1], pts[2]], free=True); joint(n3, n2, [pts[2], pts[3], pts[3] + aim * .5], free=True); LEGS[name] = (s, n1, n2, n3)
    use(n1, n2, n3)
    with group('Dragon Legs', 'DragonScales'):
        b = Body(.055, .24, 5200, smooth=30); b.limb(pts, radii, J1, .2)
        b.ell((pts[0] * .55 + pts[1] * .45), (radii[0] * 1.12,) * 3, J1); b.ell(pts[1] * .45 + pts[2] * .55, (radii[2] * 1.28,) * 3, J1, .2)
        F = pts[3]; b.ell(F, (.36, .36, .30), J1, .15); T_ = []
        for i, a in enumerate(toes):
            dr = aim * math.cos(a) + side * math.sin(a); k = F + dr * .5 - palm * .16; e = F + dr * .86 + palm * grip * .45; b.limb([F + dr * .15, k, e], [.24, .2, .155], J1, .08); T_.append((k, e, dr))
        b.build(paint=lambda v, n, c: np.array([mix(J1, CREAM, .85) * .9 if nn @ palm > .45 and np.linalg.norm(q - F) < 1.1 else mix(J0, J1, .6) for q, nn in zip(v, n)]))
        ax = [(pts[i], pts[i + 1]) for i in range(3)]
        def flow(q): i = int(np.argmin([np.linalg.norm(q - (a + (c - a) * np.clip((q - a) @ (c - a) / ((c - a) @ (c - a)), 0, 1))) for a, c in ax])); return ax[i][1] - ax[i][0] if np.linalg.norm(q - F) > .5 else q - F + aim * .3
        def tone(q): x = rng.random(); c0 = mix(J0, J1, .4 + .6 * x) if x < .82 else col(TQ); return c0, mix(c0, J3, .42)
        coat(b, .185, .38, .34, flow, tone, lambda q, n: n @ palm < .5 or np.linalg.norm(q - F) > 1.0, .14, .05, .03, SCALE, vary=.14)
    with group('Dragon Claws', 'DragonClaws'):
        for k, e, dr in T_:
            d2 = unit(e - k); tube([e - d2 * .12, e + d2 * .26 + dr * .1, e + dr * .34 + palm * grip * .85], [.135, .10, .006], CLAW, CLAW2, 7, 7, smooth=45)
    with group('Dragon Mane', 'DragonMane'):   # flame tuft behind the elbow
        back = unit(pts[1] - (pts[0] + pts[2]) / 2); lo = unit(pts[2] - pts[1])
        for i in range(9): a = rng.normal(0, .42, 3); plate(pts[1] + back * radii[1] * .55 + lo * (i % 3 - 1) * .16, back - lo * .5 + a, np.cross(back, lo) + a, rng.uniform(.75, 1.25), .27, MANE, MANE3 if i % 2 else MANE2, .07, .22, FUR)
    use()

def legs():
    s1, s2 = s_at(5.35), s_at(12.25); p, t, u, d, r = on(s1); out = unit(np.array((p[0], p[1], 0)))
    leg('ForeL', s1, [p + out * .45 - u * .2, (10.35, -1.45, -1.05), (9.95, -3.1, -1.35), (9.35, -4.15, -.75)], [.62, .43, .29, .27], (.05, .15, 1), (-.95, -.3, .35, 1.0, 2.9), (-.35, -1, .12), .8)      # holds the pearl
    leg('ForeR', s1 + .5, [p - out * .5 - u * .1, (6.75, -1.75, .95), (6.35, -3.05, 1.0), (5.55, -3.75, .42)], [.60, .42, .29, .27], (-.25, .1, -1), (-.8, -.25, .3, .85, 2.9), (-.75, -.7, -.35), .9)          # grips the rim
    p, t, u, d, r = on(s2); out = unit(np.array((p[0], p[1], 0)))
    leg('HindR', s2, [p + u * .25 + out * .1, (-3.15, -6.55, -2.35), (-4.25, -5.85, -2.0), (-4.6, -5.0, -1.35)], [.62, .43, .29, .27], (.45, .9, -.15), (-.8, -.25, .3, .85, 2.9), (-.25, .3, 1), .8)
    leg('HindL', s2 + .5, [p - u * .3 + out * .35, (-1.25, -7.5, -4.75), (-2.05, -7.05, -5.95), (-2.0, -7.5, -6.75)], [.60, .42, .28, .26], (0, .55, -.85), (-.8, -.25, .3, .85, 2.9), (-.15, -.8, -.65), .7)
    c = np.array((9.0, -4.5, .12)); joint('Pearl', None, [c], free=True); use('Pearl')
    with group('Celestial Pearl', 'Pearl'): ico(c, .52, '#8fdccb', 3, smooth=80)
    use()

# ------------------------------------------------------------------ head. Local space: faces -Y, its left is +X
HEAD_AT, HEAD_ROT, HEAD_K = (6.3, -7.45, 4.85), (9, 0, -20), 1.46
EYE = (.50, -.50, .27); STRANDS = []; LIDAX = {}
def axis(v): return unit(np.array(f.FRAME[-1])[:3, :3] @ np.asarray(v, float))
def strand(name, parent, pts, n=4):
    """Bones along a flowing strand; STRANDS keeps them for the animation. Points are local to the head."""
    Q = spline(pts, n + 1); names = []
    for i in range(n): nm = f'{name}_{i + 1}'; joint(nm, names[-1] if names else parent, [Q[i], (Q[i] + Q[i + 1]) / 2, Q[i + 1]], pivot=Q[i], free=True); names.append(nm)
    STRANDS.append((name, names)); return names
def lock(name, pts, w, c0, c1, parent='Head', n=3, flat=.42, sides=6):
    use(*strand(name, parent, pts, n)); q = tube(pts, [w * .55, w, w * .92, w * .6, .012], c0, c1, sides, 11 if n < 5 else 30, flat=flat, smooth=30 if n < 5 else 70, up=(1, .2, .1)); use('Head'); return q

def head():
    with at(HEAD_AT, HEAD_ROT, HEAD_K):
        LIDAX['HeadRight'], LIDAX['HeadUp'], LIDAX['HeadBack'] = axis((1, 0, 0)), axis((0, 0, 1)), axis((0, 1, 0)); joint('Head', None, [(0, .1, 0), (0, -.8, .1), (0, -1.8, .05)], pivot=(0, .35, -.1), free=True)
        joint('Jaw', 'Head', [(0, -.3, -.5), (0, -1.6, -.62)], pivot=(0, .0, -.26), free=True); use('Head')
        with group('Dragon Head', 'DragonScales'):
            h = Body(.026, .11, 13000, smooth=32)
            h.ell((0, .18, .08), (.60, .74, .50), J1).cap((0, .5, -.05), (0, 1.0, -.15), .55, .52, J1, .2).cap((0, -.35, .06), (0, -1.62, -.02), .43, .285, J1, .16).ell((0, -.98, .22), (.15, .66, .12), J2, .08)
            h.cap((.17, -.62, .43), (.62, -.12, .56), .115, .17, J0, .07, sym=True).ell((.46, -.02, -.12), (.33, .46, .33), J1, .14, sym=True).ell((.27, -1.2, -.13), (.17, .66, .135), J2, .07, sym=True)
            h.ell((.19, -1.80, .13), (.205, .215, .175), J2, .06, sym=True).ell((0, -1.86, .02), (.2, .16, .16), J2, .08).ell((.245, -1.985, .15), (.07, .09, .058), J0, .02, cut=True, sym=True)
            h.ell((EYE[0] + .05, EYE[1] - .05, EYE[2] - .01), (.185, .215, .165), '#0b3a2c', .035, cut=True, sym=True).cap((0, -.2, -.42), (0, -1.9, -.36), .2, .16, '#6b1620', .03, cut=True)
            h.build(paint=lambda v, n, c: np.array([mix(q, CREAM, .75) if (p[2] < -.16 and p[1] < -.3) else q for p, q in zip(v, c)]))
            def tone(q): z = rng.uniform(.86, 1.12); c0 = mix(J0, J1, min(1, max(0, .4 + q[2]))) if q[1] > -.6 else mix(J1, J2, .5); return c0 * z, mix(c0, J3, .45) * z
            clear = lambda q: min(np.linalg.norm(q - np.array((s * EYE[0], EYE[1], EYE[2]))) for s in (1, -1)) > .27
            coat(h, .115, lambda q: .2 if q[1] > -.6 else .125, lambda q: .18 if q[1] > -.6 else .125, lambda q: V(q[0] * .4, 1, .05), tone, lambda q, n: q[2] > -.17 and q[1] > -1.66 and clear(q) and q[1] < .95, .13, .035, .02, SCALE, sink=.01, vary=.12)
            for i in range(7): plate((0, -1.62 + i * .19, h.hit((0, -1.62 + i * .19, 2), (0, 0, -1))[0][2] - .02), V(0, .9, .32), V(0, -.35, 1), .27, .2, J2, CREAM2, .07, .06, SCALE)   # nose-to-brow crest
        use('Jaw')
        with group('Dragon Jaw', 'DragonScales'):
            j = Body(.026, .1, 5000, smooth=32); j.cap((0, .05, -.42), (0, -1.5, -.62), .30, .185, CREAM, .1).ell((.2, -.9, -.56), (.13, .62, .11), J2, .08, sym=True).ell((0, -1.62, -.58), (.2, .2, .16), J2, .08).cap((0, .0, -.18), (0, -1.75, -.42), .22, .155, '#6b1620', .03, cut=True)
            j.build(paint=lambda v, n, c: np.array([col('#7a1d28') if (q[2] > .55 and abs(p[0]) < .19 and p[1] < -.1) else k for p, q, k in zip(v, n, c)]))
            for i in range(8):
                y = -1.4 + i * .2; q, n = j.near((0, y, -1.2));
                for s in (1, -1): plate(q + V(-.02 * s, 0, .02), V(s, .25, .32), n, .27, .24, CREAM, CREAM2, .05, -.1, SCALE)
        with group('Dragon Mouth', 'DragonMouth'): tube([(0, -.35, -.36), (0, -.9, -.38), (0, -1.45, -.40)], [.12, .13, .03], '#a83246', '#e2707c', 8, 8, flat=.45, smooth=60)
        with group('Dragon Teeth', 'DragonClaws'):
            def low(s):
                for i in range(7): x = .205 - .012 * abs(i - 2); y = -1.6 + i * .17; tube([(x, y, -.47), (x + .012, y - .01, -.47 + (.26 if i == 0 else .13))], [.045 if i == 0 else .034, .004], '#efe0bd', '#fffdf2', 6, 3, smooth=50)
            mirror(low); use('Head')
            def up(s):
                for i in range(8): x = .235 + .012 * i; y = -1.72 + i * .17; tube([(x, y, -.2), (x + .015, y - .025, -.2 - (.33 if i == 1 else .15))], [.058 if i == 1 else .036, .004], '#efe0bd', '#fffdf2', 6, 3, smooth=50)
            mirror(up)
        def side(s):
            L = 'L' if s > 0 else 'R'; e = np.array(EYE)
            with group('Dragon Eyes', 'DragonEyes'):
                joint('Eye' + L, 'Head', [e], free=True); use('Eye' + L); o = unit(V(.40, -.91, .02)); ico(e, .188, '#fff4d8', 3, smooth=80); sd = unit(np.cross((0, 0, 1), o)); uz = np.cross(o, sd)
                def disc(r, lift, c0, c1, sx=1.0):
                    k = 20; ring = [e + unit(o * math.sqrt(max(0, 1 - (r * q) ** 2)) + (sd * math.cos(a) * sx + uz * math.sin(a)) * r * q) * (.188 + lift) for q in (1, .5) for a in np.linspace(0, 2 * math.pi, k, endpoint=False)] + [e + o * (.188 + lift)]
                    add(np.array(ring), [(i, (i + 1) % k, k + (i + 1) % k, k + i) for i in range(k)] + [(k + i, k + (i + 1) % k, 2 * k) for i in range(k)], np.array([col(c0)] * k + [mix(c0, c1, .6)] * k + [col(c1)]), smooth=80)
                disc(.88, .004, '#8a3d08', '#ffb62e'); disc(.78, .007, '#e07a10', '#ffd95e'); disc(.60, .011, '#120a06', '#120a06', .46)
                ico(e + unit(o + uz * .42 + sd * .3) * .181, .026, '#ffffff', 2, 'Glow', 80); ico(e + unit(o - uz * .35 - sd * .28) * .187, .014, '#ffffff', 1, 'Glow', 80)
            with group('Dragon Eyelids', 'DragonLids'):   # half shells that roll shut
                for nm, sg in (('LidUp', 1), ('LidLow', -1)):
                    joint(nm + L, 'Head', [e], free=True); use(nm + L); LIDAX[nm + L] = np.cross(axis(uz * sg), axis(o)); vv, cc = [], []; A = np.linspace(-1.5, 1.5, 13); B = np.linspace(.50 if sg > 0 else .72, 2.75, 10)
                    for b in B:
                        for a in A: d = sd * math.sin(a) + (o * math.cos(b) + uz * sg * math.sin(b)) * math.cos(a); vv.append(e + d * (.212 if b > B[0] else .203)); cc.append(col(J0) * .7 if b == B[0] else mix(J1, J2, b / 2.75))
                    fa = [(i * 13 + q, i * 13 + q + 1, i * 13 + q + 14, i * 13 + q + 13) for i in range(9) for q in range(12)]; add(np.array(vv), fa if sg > 0 else [tuple(reversed(q)) for q in fa], np.array(cc), smooth=50)
            use('Head')
            with group('Dragon Brows', 'DragonMane'):
                for i in range(7): x = i / 6; q = V(.2 + .5 * x, -.70 + .62 * x, .50 + .13 * x); plate(q, V(.55 + .3 * x, .75, .42), V(.1, -.55, 1), .42 + .26 * x, .19, MANE, MANE3, .06, .16, FUR)
                for i in range(5): x = i / 4; plate((.42 + .25 * x, -.62 + .4 * x, .47 + .08 * x), V(.9, .45, .1), V(.2, -.5, 1), .3 + .2 * x, .14, J0, J2, .05, -.1, FUR)
            with group('Dragon Horns', 'DragonHorns'):   # antlers
                beam = [(.27, .22, .46), (.42, .62, .95), (.72, 1.0, 1.55), (.86, 1.05, 2.15), (.74, .82, 2.75)]; tube(beam, [.165, .14, .115, .085, .012], HORN, HORN2, 9, 17, smooth=40, ridges=.07)
                tube([(.44, .64, 1.0), (.62, .28, 1.32), (.62, .02, 1.72)], [.02, .10, .075, .008], HORN, HORN2, 8, 9, smooth=40, ridges=.05); tube([(.72, 1.0, 1.58), (1.08, .92, 1.85), (1.28, .72, 2.25)], [.02, .09, .065, .008], HORN, HORN2, 8, 9, smooth=40, ridges=.05)
                tube([(.86, 1.05, 2.1), (.9, 1.32, 2.4), (.82, 1.42, 2.75)], [.02, .07, .05, .006], HORN, HORN2, 7, 7, smooth=40)
            with group('Dragon Ears', 'DragonScales'):
                joint('Ear' + L, 'Head', [(.58, .32, .22), (1.15, .62, .32)], free=True); use('Ear' + L); plate((.52, .28, .2), V(.95, .55, .22), V(.1, -.75, .6), .85, .42, J1, J3, .08, -.1, LEAF); plate((.60, .26, .22), V(.95, .55, .22), V(.1, -.75, .6), .6, .24, '#c98a72', '#f0c3a2', .09, -.1, LEAF); use('Head')
            with group('Dragon Whiskers', 'DragonMane'):
                k = 1 if s > 0 else 1.12
                lock('WhiskerLong' + L, [(.30, -1.72, -.02), (.85, -2.05, -.12), (1.5, -1.85, .12 * k), (2.05, -1.25, -.18), (2.5, -.75, .18 * k), (3.05, -.55, -.12)], .062, MANE, MANE3, n=7, flat=1, sides=7)
                lock('WhiskerShort' + L, [(.28, -1.5, -.16), (.72, -1.62, -.42), (1.12, -1.35, -.72 * k), (1.5, -1.2, -.6)], .045, MANE, MANE2, n=4, flat=1, sides=6)
            with group('Dragon Mane', 'DragonMane'):   # swept locks round the back of the skull
                rows = [((.42, .5, .46), (.35, 1.0, .55), 1.5), ((.60, .45, .24), (.75, .95, .28), 1.55), ((.68, .38, -.02), (.95, .85, .02), 1.5), ((.64, .32, -.28), (.95, .75, -.3), 1.35), ((.50, .25, -.50), (.7, .65, -.65), 1.15), ((.22, .62, .55), (.12, 1.0, .72), 1.6),
                        ((.55, .85, .30), (.6, 1.0, .5), 1.5), ((.66, .80, -.05), (.85, 1.0, .1), 1.5), ((.58, .78, -.38), (.8, .9, -.35), 1.4)]
                for i, (o_, d_, ln) in enumerate(rows):
                    o_, d_ = np.array(o_, float), unit(d_); b_ = V(0, .25, -.32 if i % 2 else .18); ln *= rng.uniform(.9, 1.12)
                    lock(f'Mane{i}{L}', [o_ - d_ * .12, o_ + d_ * ln * .35 + b_ * .15, o_ + d_ * ln * .72 - b_ * .25, o_ + d_ * ln + b_ * .55], .17 - .008 * (i > 5), (MANE, '#b8741f', FINC)[i % 3], (MANE3, MANE2, TQ2)[i % 3], flat=.38)
            use('Jaw')
            with group('Dragon Beard', 'DragonMane'):
                for i, (o_, ln) in enumerate((((.12, -1.55, -.72), 1.0), ((.24, -1.2, -.68), .8), ((.30, -.75, -.64), .72), ((.34, -.3, -.6), .85))):
                    o_ = np.array(o_); use(*strand(f'Beard{i}{L}', 'Jaw', [o_, o_ + V(.08, .12, -.4) * ln, o_ + V(.1, .5, -.85) * ln], 2)); tube([o_ + V(0, 0, .1), o_ + V(.08, .1, -.35) * ln, o_ + V(.02, .3, -.7) * ln, o_ + V(.12, .55, -.95) * ln], [.08, .10, .065, .006], MANE, MANE3, 6, 8, flat=.55, smooth=30)
            use('Head')
        mirror(side)
        with group('Dragon Mane', 'DragonMane'): lock('ManeTop', [(0, .55, .5), (0, 1.0, .95), (0, 1.6, .95), (0, 2.1, 1.25)], .19, MANE, MANE3, flat=.4)
    # mane running down the back of the neck, rooted on the spine
    with group('Dragon Mane', 'DragonMane'):
        for i, s in enumerate(np.arange(.5, 7.6, .36)):
            for a in (-1.15, -.6, 0, .6, 1.15):
                q, n = ringpoint(s, a + rng.normal(0, .1), .97); p_, t, u, d, r = on(s); ln = (1.35 - .1 * s) * rng.uniform(.8, 1.15) + .25; k = int(rng.integers(3))
                with tag(s=s): plate(q, t * 1.1 + n * .55 + rng.normal(0, .12, 3), n, ln, .32, (MANE, '#b8741f', FINC)[k], (MANE3, MANE2, TQ2)[k], .09, .3 * rng.uniform(-.4, 1), FUR)
    use()

def build():
    body(); tail(); legs(); head()
    print('dragon parts', len(PARTS), 'joints', len(JOINTS), 'length', round(LEN, 1))
