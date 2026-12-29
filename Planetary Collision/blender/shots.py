# The storyboard as data. gap = space between the two surfaces, te = seconds since they touched, DET = when the cores detonate.
# cam keys: (0..1, (position, look-at, roll degrees, lens mm)). Axis of the collision is X; the camera mostly looks along +Y.
import math
FPS, DET = 60, 1.5
def ease_keys(keys, u, linear=False):
    if u <= keys[0][0]: return keys[0][1]
    for i in range(len(keys) - 1):
        (a, x), (b, y) = keys[i], keys[i + 1]
        if u <= b:
            k = (u - a) / (b - a)
            if not linear:                                   # Catmull-Rom through the keys, soft at both ends
                p = keys[i - 1][1] if i else None; q = keys[i + 2][1] if i + 2 < len(keys) else None
                k = k if len(keys) > 2 else k * k * (3 - 2 * k) * .5 + k * .5
                f = lambda x, y, p, q: _cr(x, y, p, q, k)
            else: f = lambda x, y, p, q: x + (y - x) * k; p = q = None
            if hasattr(x, '__len__'): return [f(c, d, p[j] if p else None, q[j] if q else None) for j, (c, d) in enumerate(zip(x, y))]
            return f(x, y, p, q)
    return keys[-1][1]
def _cr(x, y, p, q, k):
    m0 = (y - p) / 2 if p is not None else (y - x); m1 = (q - x) / 2 if q is not None else (y - x)
    return (2*k**3 - 3*k*k + 1) * x + (k**3 - 2*k*k + k) * m0 + (-2*k**3 + 3*k*k) * y + (k**3 - k*k) * m1
C = lambda pos, tar=(0, 0, 0), roll=0., lens=35.: (pos, tar, roll, lens)
pre = [(0, -1.), (1, -1.)]
quake = lambda u, d: 0 if d < -1.5 else (.25 * (d + 1.5) if d < 0 else 1.6 * math.exp(-d * 1.3))
SHOTS = {
 'wide': [
  dict(name='01 Establishing', dur=5, gap=[(0, 48), (1, 40)], te=pre, cam=[(0, C((-34, -124, 26), (2, 0, 3), -4)), (1, C((-20, -98, 18), (0, 0, 1), 0))]),
  dict(name='02 Umbra', dur=4.6, gap=[(0, 56), (1, 54)], te=pre, cam=[(0, C((-50.5, -14.5, 6.5), (-36.5, 4, .5), 9, 32)), (1, C((-46, -23, 1.5), (-35.0, 0, .2), 2, 34))]),
  dict(name='03 Aurelia', dur=4.6, gap=[(0, 50), (1, 47)], te=pre, cam=[(0, C((14, -17, 7.5), (32.5, 2, .5), -7, 28)), (1, C((23.5, -29, 9.5), (30, 0, 0), 2, 32))]),
  dict(name='04 Approach', dur=5, gap=[(0, 30), (1, 8.5)], te=pre, cam=[(0, C((-24, -84, -15), (-1, 0, 0), 5, 34)), (1, C((-7, -60, -3), (-1, 0, 0), -2, 34))]),
  dict(name='05 Atmospheres', dur=5, gap=[(0, 7.6), (1, 2.4)], te=pre, cam=[(0, C((7, -25, 7), (-.5, 0, 0), -8, 32)), (1, C((-3, -18.5, 1.), (0, 0, 0), 4, 30))]),
  dict(name='06 Final moments', dur=3.2, gap=[(0, 2.4), (1, .03)], lin=1, te=[(0, -1), (1, 0)], cam=[(0, C((-9, -31, -15), (0, 0, 0), 12, 30)), (1, C((-4, -26, -10), (0, 0, 0), 5, 32))]),
  dict(name='07 Collision', dur=4.4, gap=[(0, 0), (.66, -5.2), (1, -5.2)], te=[(0, 0), (.66, 1.5), (1, 2.35)], rate=.7, shake=quake, cam=[(0, C((-13, -37, 7), (0, 0, 0), -3, 31)), (.66, C((-19, -44, 10), (0, 0, 0), -1, 30)), (1, C((-34, -72, 20), (0, 0, 0), 1, 28))]),
  dict(name='08 Explosion', dur=6, gap=[(0, -5.2), (1, -5.2)], te=[(0, 2.05), (.35, 3.4), (1, 6.2)], rate=.7, shake=lambda u, d: .25 * math.exp(-u * 4), cam=[(0, C((-52, -80, 26), (0, 0, 0), -5, 28)), (1, C((-88, -84, 34), (0, 0, 0), 2, 28))]),
  dict(name='09 Through the debris', dur=4.6, gap=[(0, -5.2), (1, -5.2)], te=[(0, 5.0), (1, 6.7)], rate=.55, cam=[(0, C((44, -56, -17), (4, 0, 2), 10, 24)), (1, C((34, -44, -7), (0, 0, 0), 1, 25))]),
  dict(name='10 Aftermath', dur=7.4, gap=[(0, -5.2), (1, -5.2)], te=[(0, 9.5), (1, 13.5)], rate=.5, cam=[(0, C((82, -76, 40), (0, 0, 0), 5, 32)), (1, C((84, -120, 38), (0, 0, 0), -2, 32))]),
 ],
 # Upright film: the camera is rolled so the collision runs bottom-left to top-right and the blast ring spreads across the screen.
 'tall': [
  dict(name='T1 Both worlds', dur=3.6, gap=[(0, 27), (1, 13)], te=pre, cam=[(0, C((-22, -76, 16), (-1, 0, 0), -62, 34)), (1, C((-8, -62, 6), (-1, 0, 0), -68, 35))]),
  dict(name='T2 Over the rings', dur=3.2, gap=[(0, 13), (1, 8.5)], te=pre, cam=[(0, C((33, -19, 12), (7, 0, -1), -38, 28)), (1, C((22, -33, 9), (0, 0, 0), -58, 32))]),
  dict(name='T3 Atmospheres', dur=4, gap=[(0, 7.4), (1, 2.0)], te=pre, cam=[(0, C((6, -33, 7), (0, 0, 0), -80, 34)), (1, C((-3, -24, 1), (0, 0, 0), -68, 33))]),
  dict(name='T4 Final moments', dur=2.4, gap=[(0, 2.0), (1, .03)], lin=1, te=[(0, -1), (1, 0)], cam=[(0, C((-10, -42, -17), (-.5, 0, 0), -58, 33)), (1, C((-5, -37, -11), (-.5, 0, 0), -66, 34))]),
  dict(name='T5 Collision', dur=4.4, gap=[(0, 0), (.62, -5.2), (1, -5.2)], te=[(0, 0), (.62, 1.5), (1, 2.45)], rate=.7, shake=quake, cam=[(0, C((-15, -50, 8), (-.5, 0, 0), -72, 34)), (.62, C((-22, -57, 11), (-.5, 0, 0), -70, 34)), (1, C((-48, -102, 26), (0, 0, 0), -68, 32))]),
  dict(name='T6 Explosion', dur=5.4, gap=[(0, -5.2), (1, -5.2)], te=[(0, 2.2), (.35, 3.4), (1, 6.0)], rate=.7, shake=lambda u, d: .25 * math.exp(-u * 4), cam=[(0, C((-60, -96, 30), (0, 0, 0), -62, 30)), (1, C((-88, -106, 34), (0, 0, 0), -74, 30))]),
  dict(name='T7 Through the debris', dur=3.4, gap=[(0, -5.2), (1, -5.2)], te=[(0, 5.0), (1, 6.4)], rate=.55, cam=[(0, C((48, -64, -16), (4, 0, 2), -50, 27)), (1, C((38, -52, -6), (0, 0, 0), -64, 28))]),
  dict(name='T8 Aftermath', dur=5.2, gap=[(0, -5.2), (1, -5.2)], te=[(0, 9.5), (1, 12.8)], rate=.5, cam=[(0, C((94, -106, 50), (0, 0, 0), -60, 33)), (1, C((104, -146, 46), (0, 0, 0), -70, 33))]),
 ]}
