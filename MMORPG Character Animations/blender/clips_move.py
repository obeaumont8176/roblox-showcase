# Idles, walking, running, sprinting, crouching, starts, stops and turns.
import math
from mathutils import Matrix, Vector
from rig import ang, deg, FPS

CLIPS = []


def clip(name, length, keys, **o):
    c = dict(name=name, len=length, keys=keys, **o)
    CLIPS.append(c)
    return c


def P(base, **over):
    return {**base, **over}


# ------------------------------------------------------------------ base poses
STAND = dict(hip=(0, -.05, 0), hr=(0, 0, 0), ch=(-2, 0, 0), hd=(2, 0, 0), fr=(.10, 0, .10, 0, 10), fl=(.10, 0, -.08, 0, 8),
             ar=(2, 9, 6, 14), al=(4, 9, 6, 16))
# sword ready: left foot forward, knees soft, blade up and out to the right so the face stays clear
READY = dict(hip=(0, -.30, .05), hr=(-2, -22, 0), ch=(-10, 8, 0), hd=(9, 14, 0), fr=(.32, 0, .62, 0, 34), fl=(.22, 0, -.62, 0, 4),
             hR=(.12, -.86, -.92), b=(.12, .72, -.68), sw=(8, 0), al=(34, 16, 12, 70))
# relaxed with the sword drawn: point low, in front and outside the right foot
CARRY = dict(STAND, hR=(.42, -1.40, -.32), b=(.20, -.34, -.92), sw=(6, 0))
CARRY.pop('ar')
CROUCH = dict(hip=(0, -.86, .16), hr=(-6, -10, 0), ch=(-26, 6, 0), hd=(27, 4, 0), fr=(.26, 0, .50, -16, 20), fl=(.20, 0, -.52, 0, 8),
              ar=(26, 14, 8, 52), al=(34, 14, 10, 56))


# ------------------------------------------------------------------ idles
def idles():
    s = STAND
    clip('Idle', 120, {
        0: P(s),
        15: dict(ch=(1.5, 0, 0), hd=(0, 0, 0), ar=(3, 12, 6, 17), al=(5, 12, 6, 19)),
        30: P(s, hip=(.13, -.07, 0), hr=(0, -3, 3.2), ch=(-2.5, 2, -4), hd=(3, 5, 1), ar=(0, 8, 6, 13), al=(6, 11, 6, 18)),
        46: dict(hip=(.14, -.06, 0), ch=(1.2, 2, -4), hd=(1, 7, 1), ar=(2, 11, 6, 16), al=(7, 14, 6, 21)),
        62: P(s, hip=(.02, -.05, 0)),
        77: dict(ch=(1.5, 0, 0), hd=(0, -2, 0), ar=(3, 12, 6, 17), al=(5, 12, 6, 19)),
        90: P(s, hip=(-.12, -.07, 0), hr=(0, 3, -3.2), ch=(-2.5, -2, 4), hd=(3, -6, -1), ar=(4, 11, 6, 17), al=(2, 8, 6, 14)),
        106: dict(hip=(-.11, -.06, 0), ch=(1.2, -2, 4), hd=(1, -5, -1), ar=(5, 14, 6, 20), al=(4, 11, 6, 17)),
    }, loop=True, pri='Idle', lag={'hd': 3, 'ar': 4, 'al': 6})
    # weight on one leg, a hand on the hip
    r = dict(hip=(.24, -.10, .02), hr=(0, -8, 6), ch=(-1, 6, -8), hd=(3, 8, 2), fr=(.04, 0, .10, 0, 12), fl=(.34, 0, -.34, 0, 22),
             ar=(-2, 7, 4, 10), hL=(.40, -1.12, .02), sw=(0, 34))
    clip('IdleRelaxed', 150, {
        0: P(r), 22: dict(ch=(3, 6, -8), hd=(0, 10, 2), ar=(0, 10, 4, 13)),
        46: P(r, hd=(4, 24, 1)), 68: dict(ch=(3, 5, -8), hd=(1, 26, 1), ar=(0, 10, 4, 13)),
        92: P(r, hip=(.21, -.12, .02), hd=(5, -8, 4)), 114: dict(ch=(3, 7, -8), hd=(1, -12, 5), ar=(0, 10, 4, 13)),
    }, loop=True, pri='Idle', lag={'hd': 2, 'ar': 4})
    # looks both ways, then rolls the right shoulder loose
    clip('IdleLookAround', 150, {
        0: P(s),
        16: P(s, hip=(-.08, -.08, 0), hr=(0, 5, -2), ch=(-2, 10, 2), hd=(-2, 38, 0), ar=(7, 9, 6, 20), al=(0, 9, 6, 12)),
        38: dict(hip=(-.09, -.07, 0), hr=(0, 6, -2), ch=(1, 11, 2), hd=(-4, 42, 0)),
        56: P(s, hip=(.10, -.09, 0), hr=(0, -6, 2.5), ch=(-3, -12, -3), hd=(4, -40, 0), ar=(-2, 10, 6, 12), al=(9, 9, 6, 24)),
        80: dict(hip=(.11, -.07, 0), hr=(0, -7, 2.5), ch=(1, -13, -3), hd=(0, -44, 2)),
        96: P(s, hd=(6, 4, 0)),
        106: dict(ch=(-4, 4, 4), hd=(5, 8, -8), ar=(20, 16, 4, 60)),
        116: dict(ch=(4, -6, 5), hd=(-2, 2, -10), ar=(-24, 26, 0, 70)),
        126: dict(ch=(-3, 0, -2), hd=(4, 0, 2), ar=(-4, 12, 4, 24)),
        140: P(s),
    }, loop=True, pri='Idle', lag={'hd': 1})
    c = CARRY
    clip('IdleWeapon', 120, {
        0: P(c), 18: dict(ch=(2, 0, 0), hd=(0, 0, 0), hR=(.45, -1.36, -.34), al=(5, 13, 6, 19)),
        40: P(c, hip=(.13, -.08, 0), hr=(0, -5, 3), ch=(-3, 3, -4), hd=(3, 12, 1), b=(.24, -.30, -.92)),
        60: dict(ch=(1.5, 3, -4), hd=(1, 14, 1), hR=(.46, -1.36, -.34), al=(6, 13, 6, 20)),
        86: P(c, hip=(-.10, -.07, 0), hr=(0, 2, -3), ch=(-2.5, -2, 4), hd=(3, -10, -1), b=(.16, -.36, -.92)),
        104: dict(ch=(1.5, -2, 4), hd=(1, -8, -1), hR=(.45, -1.36, -.34), al=(4, 12, 6, 18)),
    }, loop=True, pri='Idle', lag={'hd': 3, 'al': 5, 'b': 3})
    k = READY
    clip('IdleCombat', 48, {
        0: P(k), 12: dict(hip=(.03, -.38, .02), ch=(-13, 9, 0), hd=(12, 13, 0), hR=(.10, -.92, -.90), b=(.10, .68, -.72), al=(38, 18, 12, 74)),
        24: P(k, hip=(0, -.31, .05)), 36: dict(hip=(-.04, -.40, .07), ch=(-12, 6, 0), hd=(11, 16, 0), hR=(.13, -.92, -.90), b=(.15, .70, -.70), al=(30, 18, 12, 68)),
    }, loop=True, pri='Idle', lag={'hd': 1, 'al': 3, 'b': 2})
    q = CROUCH
    clip('CrouchIdle', 90, {
        0: P(q), 20: dict(hip=(0, -.83, .16), ch=(-22, 6, 0), hd=(24, 6, 0), ar=(28, 17, 8, 56), al=(36, 17, 10, 60)),
        45: P(q, hip=(.06, -.88, .14), hd=(27, 22, 0)), 66: dict(hip=(.05, -.84, .14), ch=(-22, 7, 0), hd=(24, 20, 0), ar=(28, 17, 8, 56), al=(36, 17, 10, 60)),
    }, loop=True, pri='Idle', lag={'hd': 2, 'ar': 3, 'al': 4})


# ------------------------------------------------------------------ walking and running in any direction
def gait(name, L, speed, stance, heading=0, lift=.4, kick=0, drop=.25, bob=.08, low=None, lean=6, hipyaw=7, twist=12, sway=.08, roll=3,
         arms=(26, 0, 18, 34, 9), toe=(12, 34), width=.40, crouch=False, sword=None, reach=0, pri='Movement', **o):
    """heading: travel direction, 0 forward, 90 right, 180 back. Hips turn into the travel direction while the chest keeps
    facing ahead. Each foot is locked to the ground at exactly `speed` for `stance` of the cycle, rolling heel to toe."""
    h = math.radians(heading)
    back = abs(heading) > 100
    trav = Vector((math.sin(h), 0, -math.cos(h)))
    face = heading - (180 if heading > 0 else -180) if back else heading      # the way the hips lean toward
    fh = math.radians(face)
    right = Vector((math.cos(fh), 0, math.sin(fh)))
    turn = -face * .58
    fy = face * .84                                                          # feet point nearly along the path
    sgn = -1 if back else 1
    T = L / FPS
    S = speed * stance * T
    keys = {}
    def put(f, **k):
        keys.setdefault(round(f, 3), {}).update(k)
    for side, start in (('fr', 0), ('fl', L / 2)):
        s = 1 if side == 'fr' else -1
        hipx = .5 * s
        def foot(u, along, y, pitch, lin=False):
            joint = ang(0, turn, 0) @ Vector((hipx, 0, 0))             # step from under its own hip, so side steps never overstretch
            p = trav * (along - reach + joint.dot(trav) * .9) + right * (width * s)
            put_f = (start + u * L) % L
            keys.setdefault((side, put_f), {}).update({side: ((p.x - hipx) * s, y, p.z, pitch, (fy + 5 * s) * s), 'lin': lin})
        a, b = toe
        # on the ground: even speed. The foot rolls from the leading edge onto the sole, then up over the trailing edge
        n = max(3, round(stance * L))
        for i in range(n + 1):
            t = i / n
            pitch = a * max(0, 1 - t / .22) if t < .22 else -b * max(0, (t - .55) / .45) ** 1.5
            foot(stance * t, S * (.5 - t), 0, pitch * sgn if abs(pitch) > .01 else 0, True)
        w = 1 - stance
        foot(stance + w * .22, -S * .5 - kick * .5, lift * .72, (-b - (2 if back else 22) - kick * 40) * sgn)
        foot(stance + w * .50, -S * .06, lift, (-b * .45) * sgn)
        foot(stance + w * .78, S * .42, lift * .55, (a * .9) * sgn)
    low = stance * .5 if low is None else low
    N = 12
    for i in range(N):
        f = L * i / N
        ph = 2 * math.pi * i / N                                              # 0 = right foot lands
        sup = math.cos(ph - math.pi * stance)                                 # +1 over the right foot
        y = -drop - bob * math.cos(2 * ph - 4 * math.pi * low)
        side = right * (sway * sup)
        pel = turn + hipyaw * math.cos(ph) * (1 if not back else -1)
        dirn = 1 if not back else -1
        Rp = ang(-min(7, abs(lean) * .4) * dirn * math.cos(fh), pel, roll * sup - min(7, abs(lean) * .4) * dirn * math.sin(fh))
        tw = -twist * math.cos(ph - .25) * dirn
        Rc = ang(-lean * dirn * math.cos(fh) - (24 if crouch else 0) + 1.5 * math.cos(2 * ph), turn * .22 + tw, -lean * dirn * math.sin(fh) - roll * .7 * sup)
        Rh = ang((-3 if crouch else -lean * .12 * dirn), turn * .06, -1.0 * sup)
        put(f, hip=(side.x, y, side.z + (.12 if crouch else 0)), hr=deg(Rp), ch=deg(Rp.transposed() @ Rc), hd=deg(Rc.transposed() @ Rh))
        A, bias, eb, ef, out = arms
        for arm, c in (('ar', -math.cos(ph - .35)), ('al', math.cos(ph - .35))):
            if arm == 'ar' and sword:
                hx, hy, hz = sword['hand']
                amp = sword.get('swing', .1)
                put(f, hR=(hx, hy + .04 * math.cos(2 * ph), hz - amp * c), b=Vector(sword['blade']) + Vector((0, .05 * math.cos(2 * ph - .6), 0)), sw=(sword.get('sw', 0), 0))
                continue
            c *= dirn
            k = (c + 1) / 2
            put(f, **{arm: (bias + A * c, out + 5 * (1 - k), 4 + 10 * k, eb + (ef - eb) * k)})
    merged = {}
    for k, v in keys.items():
        merged.setdefault(k if isinstance(k, tuple) else ('body', k), {}).update(v)
    clip(name, L, None, tracks=merged, loop=True, pri=pri, speed=speed, vel=tuple(trav * speed), heading=heading,
         marks={'Footstep1': 0, 'Footstep2': L // 2}, **o)


DIRS = {'Forward': 0, 'ForwardRight': 45, 'Right': 90, 'BackRight': 135, 'Back': 180, 'BackLeft': -135, 'Left': -90, 'ForwardLeft': -45}


def locomotion():
    for d, a in DIRS.items():
        back = abs(a) > 100
        gait('Walk' + d, 20, 5.5 if back else 7, .60 if back else .56, a, lift=.30, drop=.20 if a in (0, 180) else .25, bob=.075, low=.12, lean=2 if back else 5,
             hipyaw=8, twist=13, sway=.12, roll=3.5, arms=(27, 3, 14, 36, 9), toe=(12, 14) if back else (16, 36))
        gait('Run' + d, 18 if back else 16, 11 if back else 16, .36 if back else .30, a, reach=0 if back else .12, lift=.46 if back else .62, kick=.0 if back else .55, drop=.32 if a in (0, 180) else .36, bob=.15, lean=5 if back else 15,
             hipyaw=9, twist=18, sway=.05, roll=3, arms=(34, 12, 62, 84, 12) if back else (46, 0, 56, 86, 13), toe=(14, 16) if back else (8, 46), width=.34)
        gait('Crouch' + d, 26, 4.5 if back else 5, .62, a, lift=.28, drop=.80 if a in (0, 180) else .64, bob=.045, low=.12, lean=2 if back else 6, hipyaw=9, twist=9, sway=.09, roll=3,
             arms=(16, 26, 44, 58, 15), toe=(10, 12) if back else (8, 30), width=.52, crouch=True)
    gait('WalkWeapon', 20, 7, .56, 0, lift=.30, drop=.20, bob=.075, low=.12, lean=5, hipyaw=8, twist=9, sway=.12, roll=3.5, arms=(27, 3, 14, 36, 9), toe=(16, 36),
         sword=dict(hand=(.46, -1.40, -.18), blade=(.24, -.28, -.93), swing=.18))
    gait('RunWeapon', 16, 16, .30, 0, lift=.62, kick=.55, drop=.32, bob=.15, lean=20, hipyaw=9, twist=14, sway=.05, reach=.12, arms=(48, 0, 58, 86, 13), toe=(8, 46), width=.34,
         sword=dict(hand=(.55, -1.22, .62), blade=(.42, -.10, .90), swing=.14, sw=10))
    gait('Sprint', 14, 24, .23, 0, lift=.74, kick=.75, drop=.34, bob=.17, lean=24, hipyaw=11, twist=22, sway=.03, roll=2, reach=.22, arms=(60, 4, 60, 94, 12), toe=(4, 52), width=.28)
    gait('SprintWeapon', 14, 24, .23, 0, lift=.74, kick=.75, drop=.38, bob=.16, lean=31, hipyaw=11, twist=15, sway=.03, roll=2, reach=.22, arms=(58, 4, 62, 94, 13), toe=(4, 52), width=.28,
         sword=dict(hand=(.60, -.98, .92), blade=(.46, .06, .88), swing=.10, sw=16))


# ------------------------------------------------------------------ starts, stops, turns, crouch changes
RUNKEY = dict(hip=(0, -.30, -.05), hr=(-6, 6, 0), ch=(-12, -16, 0), hd=(15, 8, 0), fr=(-.14, .05, -1.05, 10, 0), fl=(-.14, .55, 1.15, -70, 0), ar=(-40, 14, 4, 58), al=(56, 9, 12, 96))
SKID = dict(hip=(0, -.52, .34), hr=(6, -16, 0), ch=(4, -10, 0), hd=(-6, 24, 0), fr=(.10, 0, -1.20, 16, 6), fl=(.18, 0, .62, -26, 14), ar=(42, 34, 8, 42), al=(30, 42, 6, 34))


def changes():
    s = STAND
    clip('RunStart', 12, {0: P(s), 3: dict(hip=(0, -.34, -.10), hr=(-8, -8, 0), ch=(-20, -8, 0), hd=(20, 12, 0), fr=(.05, 0, .34, -30, 6), fl=(-.05, .26, -.10, -20, 0), ar=(46, 10, 8, 78), al=(-34, 14, 4, 40)),
                          7: dict(hip=(0, -.22, -.16), hr=(-8, -10, 0), ch=(-18, 14, 0), hd=(20, -4, 0), fr=(-.08, .16, .95, -58, 0), fl=(-.10, .10, -.92, 12, 0), ar=(58, 9, 10, 96), al=(-44, 14, 4, 58)),
                          12: P(RUNKEY)}, pri='Action')
    clip('SprintStart', 12, {0: P(s), 3: dict(hip=(0, -.52, -.14), hr=(-10, -10, 0), ch=(-34, -10, 0), hd=(32, 14, 0), fr=(.05, 0, .52, -38, 6), fl=(-.05, .20, -.20, -24, 0), ar=(62, 10, 8, 84), al=(-56, 16, 4, 46)),
                             7: dict(hip=(0, -.32, -.26), hr=(-10, -11, 0), ch=(-34, 16, 0), hd=(34, -4, 0), fr=(-.10, .20, 1.05, -66, 0), fl=(-.14, .14, -.92, 6, 0), ar=(70, 8, 10, 104), al=(-60, 15, 4, 60)),
                             12: P(RUNKEY, ch=(-26, -20, 0), hd=(28, 10, 0), ar=(-56, 14, 4, 62), al=(72, 9, 12, 104))}, pri='Action')
    clip('RunStop', 18, {0: P(RUNKEY), 4: dict(hip=(0, -.40, .18), hr=(2, -10, 0), ch=(0, -6, 0), hd=(0, 14, 0), fr=(.06, 0, -.92, 12, 6), fl=(.12, .06, .48, -30, 10), ar=(26, 22, 8, 40), al=(18, 26, 6, 36)),
                         9: dict(hip=(0, -.30, -.04), hr=(-3, -5, 0), ch=(-10, -2, 0), hd=(10, 6, 0), fr=(.10, 0, -.50, 0, 8), fl=(.10, .12, .06, -14, 8), ar=(14, 14, 6, 30), al=(-6, 14, 6, 20)),
                         18: P(s, fr=(.10, 0, .10, 0, 10))}, pri='Action', lag={'hd': 1})
    clip('SprintStop', 24, {0: P(RUNKEY, ch=(-24, -18, 0), hd=(26, 10, 0)), 4: P(SKID, fr=(.10, 0, -1.02, 16, 6)), 9: P(SKID, hip=(0, -.64, .24), fr=(.10, 0, -1.02, 6, 6), ch=(-4, -8, 0), hd=(2, 22, 0), ar=(50, 38, 8, 46), al=(38, 46, 6, 38)),
                            15: dict(hip=(0, -.34, -.02), hr=(-3, -8, 0), ch=(-12, -4, 0), hd=(12, 10, 0), fr=(.10, 0, -.62, 0, 8), fl=(.12, .14, .02, -16, 10), ar=(8, 16, 6, 28), al=(-4, 16, 6, 20)),
                            24: P(s)}, pri='Action', lag={'hd': 1})
    # turning on the spot: the body starts wound back, the head leads, two quick steps bring the feet round
    for name, k in (('TurnLeft', 1), ('TurnRight', -1)):
        def y(a, b):
            return (a, b) if k > 0 else (b, a)
        w = -62 * k
        def feet(a, up=0, lead=None):
            q = math.radians(a)
            out = {}
            for f, sx in (('fr', 1), ('fl', -1)):
                p = Matrix.Rotation(q, 3, 'Y') @ Vector((.60 * sx, 0, .0))
                out[f] = ((p.x - .5 * sx) * sx, 0, p.z, 0, -a * sx + 9)
            return out
        a, m, z = feet(w), feet(w * .5), feet(0)
        first, second = ('fl', 'fr') if k > 0 else ('fr', 'fl')
        up = lambda v, h: (v[0], h, v[2], -12, v[4])
        clip(name, 14, {0: dict(hip=(0, -.06, 0), hr=(0, w, 0), ch=(-3, 10 * k, 0), hd=(2, 34 * k, 0), ar=(4, 10, 6, 16), al=(4, 10, 6, 16), **a),
                        3: {'hip': (0, -.14, 0), 'hr': (0, w * .72, 0), 'ch': (-5, 20 * k, 0), 'hd': (3, 24 * k, 0), 'ar': (12 * k, 14, 6, 26), 'al': (-12 * k, 14, 6, 26), first: up(m[first], .20), second: a[second]},
                        6: {'hip': (0, -.12, 0), 'hr': (0, w * .32, 0), 'ch': (-4, 12 * k, 0), 'hd': (3, 8 * k, 0), first: z[first], second: (*a[second][:3], -26, a[second][4])},
                        9: {'hip': (0, -.10, 0), 'hr': (0, w * .06, 0), 'ch': (-2, 0, 0), 'hd': (2, -2 * k, 0), second: up(m[second], .18), 'ar': (4, 12, 6, 18), 'al': (4, 12, 6, 18)},
                        14: P(s)}, pri='Action')
    clip('Turn180', 14, {0: P(RUNKEY, hr=(4, 168, 0), ch=(6, 6, 0), hd=(0, 8, 0), hip=(0, -.40, -.20), fr=(-1.10, 0, -.95, 14, -168), fl=(-.86, .10, .55, -30, 168)),
                         4: dict(hip=(0, -.66, -.22), hr=(0, 118, 8), ch=(-16, -26, -6), hd=(16, -40, 0), fr=(-.72, 0, -.86, 0, -120), fl=(-.34, .26, .40, -24, 110), ar=(40, 30, 8, 54), al=(-10, 34, 6, 40)),
                         8: dict(hip=(0, -.52, -.12), hr=(-6, 44, 4), ch=(-26, -18, -2), hd=(26, -14, 0), fr=(-.10, 0, .52, -34, -40), fl=(.02, .30, -.44, -6, 20), ar=(-36, 18, 6, 50), al=(48, 16, 10, 84)),
                         14: P(RUNKEY, fl=(-.10, .10, -.95, 8, 0), fr=(-.10, .34, 1.0, -60, 0), ar=(56, 9, 12, 96), al=(-40, 14, 4, 58), ch=(-14, 14, 0), hr=(-6, -6, 0), hd=(16, -6, 0))}, pri='Action')
    q = CROUCH
    clip('CrouchEnter', 9, {0: P(s), 4: dict(hip=(0, -.70, .12), hr=(-5, -7, 0), ch=(-30, 4, 0), hd=(26, 3, 0), fr=(.20, .10, .36, -20, 16), fl=(.16, .03, -.34, 0, 8), ar=(8, 20, 6, 40), al=(14, 20, 6, 44)),
                            6: P(q, hip=(0, -.93, .16)), 9: P(q)}, pri='Action')
    clip('CrouchExit', 10, {0: P(q), 5: dict(hip=(0, -.16, .02), hr=(-2, -4, 0), ch=(-8, 2, 0), hd=(8, 2, 0), fr=(.16, .08, .30, -16, 14), fl=(.12, 0, -.24, 0, 8), ar=(4, 13, 6, 26), al=(8, 13, 6, 28)),
                            7: P(s, hip=(0, .0, 0), ch=(1, 0, 0)), 10: P(s)}, pri='Action')
    clip('CrouchToRun', 12, {0: P(q), 4: dict(hip=(0, -.66, -.14), hr=(-10, -10, 0), ch=(-34, -8, 0), hd=(34, 12, 0), fr=(.05, 0, .66, -40, 6), fl=(-.05, .16, -.30, -10, 0), ar=(56, 10, 8, 84), al=(-46, 14, 4, 46)),
                             8: dict(hip=(0, -.32, -.20), hr=(-8, -10, 0), ch=(-24, 14, 0), hd=(26, -4, 0), fr=(-.08, .18, 1.0, -62, 0), fl=(-.10, .10, -.92, 10, 0), ar=(58, 9, 10, 98), al=(-46, 14, 4, 58)),
                             12: P(RUNKEY)}, pri='Action')

    # sword arm held ready while the legs walk or run in any direction
    clip('WeaponHold', 48, {0: dict(ch=(0, 0, 0), hR=READY['hR'], b=READY['b'], sw=(8, 0)), 24: dict(hR=(.10, -.92, -.90), b=(.10, .68, -.72))}, loop=True, pri='Action', only=['RightUpperArm', 'RightLowerArm', 'RightHand'], air=True)


idles()
locomotion()
changes()
