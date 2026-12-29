# R15 control rig, limb solver, quality checks and Roblox export.
#
# Space: Roblox axes in studs, origin on the ground under the character. X right, Y up, -Z forward.
# Every bone's rest axes ARE the Roblox joint axes and use CFrame.Angles order, so a rotation typed in Blender is
# the number Roblox plays. Feet and the sword hand are animated with control bones (C_*); solve() turns them into
# hip/knee/ankle and shoulder/elbow/wrist rotations, with knees and elbows that only bend like hinges.
import bpy, json, math, os
import numpy as np
from mathutils import Matrix, Vector, Euler
from bpy_extras import anim_utils

HERE = os.path.dirname(os.path.abspath(__file__))
SPEC = json.load(open(os.path.join(HERE, 'rig_spec.json')))
FPS = 30
J = {k: Vector(v) for k, v in SPEC['joints'].items()}
PARENT = {'LowerTorso': 'HumanoidRootPart', 'UpperTorso': 'LowerTorso', 'Head': 'UpperTorso'}
for s in ('Right', 'Left'):
    PARENT.update({s + 'UpperArm': 'UpperTorso', s + 'LowerArm': s + 'UpperArm', s + 'Hand': s + 'LowerArm',
                   s + 'UpperLeg': 'LowerTorso', s + 'LowerLeg': s + 'UpperLeg', s + 'Foot': s + 'LowerLeg'})
PARTS = list(PARENT)
C = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))          # Roblox axes <-> Blender axes (its own inverse)
ANKLE = J['RightFoot'].y
TOE = .5                                                # ankle to the front and back edge of the foot block
BLADE = 3.7                                             # sword length from the hand
CONTROLS = ('C_FootR', 'C_FootL', 'C_HandR', 'C_HandL', 'C_Blade', 'C_Swivel')


def ang(x, y=0, z=0):
    """CFrame.Angles in degrees."""
    r = math.radians
    return Matrix.Rotation(r(x), 3, 'X') @ Matrix.Rotation(r(y), 3, 'Y') @ Matrix.Rotation(r(z), 3, 'Z')


def euler(m, prev=None):
    e = m.to_euler('ZYX', prev) if prev else m.to_euler('ZYX')
    return e


def deg(m):
    e = m.to_euler('ZYX')
    return tuple(math.degrees(v) for v in e)


# ------------------------------------------------------------------ Blender rig
def boxes():
    """Preview block per part: (centre, size), from the measured rig."""
    out = {}
    for name, p in SPEC['parts'].items():
        if name in PARENT:
            out[name] = (Vector(p['center'] if 'center' in p else p['pos']), Vector(p['size']))
    return out


def build_rig():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scn = bpy.context.scene
    scn.render.fps = FPS
    arm = bpy.data.armatures.new('R15')
    rig = bpy.data.objects.new('R15', arm)
    scn.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode='EDIT')

    def bone(name, at, parent=None, length=.35):
        b = arm.edit_bones.new(name)
        b.head = C @ Vector(at)
        b.tail = b.head + Vector((0, 0, length))
        b.align_roll(C @ Vector((0, 0, 1)))
        if parent:
            b.parent = arm.edit_bones[parent]
    bone('HumanoidRootPart', (0, 0, 0))
    for p in PARTS:
        bone(p, J[p], PARENT[p])
    for c in CONTROLS:
        at = {'C_FootR': (J['RightFoot'].x, 0, 0), 'C_FootL': (J['LeftFoot'].x, 0, 0),
              'C_HandR': J['RightUpperArm'], 'C_HandL': J['LeftUpperArm']}.get(c, (0, 3, 0))
        bone(c, at, 'UpperTorso' if c.startswith('C_Hand') else 'HumanoidRootPart', .6)
    bpy.ops.object.mode_set(mode='OBJECT')
    for pb in rig.pose.bones:
        pb.rotation_mode = 'ZYX'
    col = arm.collections.new('Controls')
    for c in CONTROLS:
        col.assign(arm.bones[c])
        arm.bones[c].color.palette = 'THEME04'
    rig.show_in_front = True
    rig.animation_data_create()
    skin = {'Head': (.80, .58, .42, 1), 'RightHand': (.80, .58, .42, 1), 'LeftHand': (.80, .58, .42, 1)}
    for name, (c, size) in boxes().items():
        me = bpy.data.meshes.new(name)
        hx, hy, hz = size.x / 2, size.z / 2, size.y / 2
        me.from_pydata([(x * hx, y * hy, z * hz) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], [],
                       [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
        ob = bpy.data.objects.new('Block ' + name, me)
        scn.collection.objects.link(ob)
        m = bpy.data.materials.new(name)
        m.diffuse_color = skin.get(name) or ((.10, .22, .40, 1) if 'Torso' in name or 'Arm' in name else (.16, .13, .11, 1))
        me.materials.append(m)
        ob.parent, ob.parent_type, ob.parent_bone = rig, 'BONE', name
        b = arm.bones[name]
        ob.matrix_world = Matrix.Translation(C @ c)
        ob.matrix_parent_inverse = (b.matrix_local @ Matrix.Translation((0, b.length, 0))).inverted()
        ob.matrix_basis = Matrix.Translation(C @ c)
    me = bpy.data.meshes.new('Sword')
    s = J['RightHand'] + Vector((0, -.16, 0))
    def box(a, b):
        return [C @ Vector((x, y, z)) for x in (a[0], b[0]) for y in (a[1], b[1]) for z in (a[2], b[2])]
    v, f = [], []
    for a, b in (((-.05, -.17, -BLADE), (.05, .17, -.35)), ((-.12, -.45, -.38), (.12, .45, -.22)), ((-.09, -.09, -.22), (.09, .09, .65))):
        n = len(v)
        v += box(s + Vector(a), s + Vector(b))
        f += [tuple(n + i for i in q) for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]
    me.from_pydata(v, [], f)
    ob = bpy.data.objects.new('Sword', me)
    scn.collection.objects.link(ob)
    m = bpy.data.materials.new('Steel'); m.diffuse_color = (.75, .8, .85, 1); me.materials.append(m)
    ob.parent, ob.parent_type, ob.parent_bone = rig, 'BONE', 'RightHand'
    b = arm.bones['RightHand']
    ob.matrix_parent_inverse = (b.matrix_local @ Matrix.Translation((0, b.length, 0))).inverted()
    return rig


# ------------------------------------------------------------------ authoring
# A clip is {frame: pose}. A pose holds only the channels it keys:
#   hip (x, y, z) shift    hr hips   ch chest   hd head     each (rx, ry, rz) degrees
#   fr fl  planted foot: (x out, y up, z, toe pitch, yaw out). Pitch rolls over the toe or heel edge, so contact never slips
#   lr ll  free leg: (hip swing, out, twist in, knee bend, toe up)
#   ar al  free arm: (shoulder swing, out, twist in, elbow bend, wrist)
#   hR hL  hand by position: (x out, y, z) from its shoulder, riding on the chest
#   b  blade direction in character space;   sw (right, left) elbow swivel
#   lin=True  move at an even speed from this key to the next
def side_rot(right, x, out, twist):
    return (x, twist if right else -twist, out if right else -out)


def channels(pose):
    out = {}
    def put(bone, path, vals):
        for i, v in enumerate(vals):
            out[(bone, path, i)] = v
    rad = lambda t: [math.radians(v) for v in t]
    for k, v in pose.items():
        if k == 'hip':
            put('LowerTorso', 'location', v)
        elif k in ('hr', 'ch', 'hd'):
            put({'hr': 'LowerTorso', 'ch': 'UpperTorso', 'hd': 'Head'}[k], 'rotation_euler', rad(v))
        elif k in ('fr', 'fl'):
            r = k == 'fr'
            x, y, z, pitch, yaw = v
            put('C_FootR' if r else 'C_FootL', 'location', (x if r else -x, y, z))
            put('C_FootR' if r else 'C_FootL', 'rotation_euler', rad((pitch, -yaw if r else yaw, 0)))
        elif k in ('lr', 'll'):
            r, s = k == 'lr', 'Right' if k == 'lr' else 'Left'
            put(s + 'UpperLeg', 'rotation_euler', rad(side_rot(r, *v[:3])))
            put(s + 'LowerLeg', 'rotation_euler', rad((-v[3], 0, 0)))
            put(s + 'Foot', 'rotation_euler', rad((v[4], 0, 0)))
        elif k in ('ar', 'al'):
            r, s = k == 'ar', 'Right' if k == 'ar' else 'Left'
            put(s + 'UpperArm', 'rotation_euler', rad(side_rot(r, *v[:3])))
            put(s + 'LowerArm', 'rotation_euler', rad((v[3], 0, 0)))
            put(s + 'Hand', 'rotation_euler', rad((v[4] if len(v) > 4 else 0, 0, 0)))
        elif k in ('hR', 'hL'):
            put('C_HandR' if k == 'hR' else 'C_HandL', 'location', (v[0] if k == 'hR' else -v[0], v[1], v[2]))
        elif k == 'b':
            put('C_Blade', 'location', Vector(v).normalized())
        elif k == 'sw':
            put('C_Swivel', 'location', (v[0], v[1], 0))
    return out


ALIAS = {'fr': 'C_FootR', 'fl': 'C_FootL', 'hd': 'Head', 'ch': 'UpperTorso', 'ar': 'Right*Arm', 'al': 'Left*Arm', 'hR': 'C_HandR', 'b': 'C_Blade'}


def make(clip):
    """Write a clip's keys onto a Blender action (Bezier curves; loops wrap seamlessly)."""
    L, loop = clip['len'], clip.get('loop', False)
    curves = {}
    for f, pose in clip['keys'].items():
        lin = pose.get('lin')
        for ch, v in channels({k: v for k, v in pose.items() if k != 'lin'}).items():
            f2 = f
            for a, n in clip.get('lag', {}).items():
                pre, _, post = ALIAS[a].partition('*')
                if ch[0].startswith(pre) and ch[0].endswith(post) and (loop or 0 < f < L):
                    f2 = f + n if loop else min(f + n, L - .5)
            curves.setdefault(ch, []).append((f2, v, lin))
    act = bpy.data.actions.new(clip['name'])
    act.use_fake_user = True
    slot = act.slots.new(id_type='OBJECT', name='R15')
    bag = anim_utils.action_ensure_channelbag_for_slot(act, slot)
    for (bone, path, i), keys in curves.items():
        if loop:
            keys = [(f % L if f != L else 0, v, l) for f, v, l in keys if f < L or len(keys) == 1]
            keys = sorted({round(f, 4): (f, v, l) for f, v, l in keys}.values())
            keys = [(f + s * L, v, l) for s in (-1, 0, 1) for f, v, l in keys]
        keys.sort(key=lambda k: k[0])
        fc = bag.fcurves.new('pose.bones["%s"].%s' % (bone, path), index=i, group_name=bone)
        fc.keyframe_points.add(len(keys))
        for kp, (f, v, l) in zip(fc.keyframe_points, keys):
            kp.co = (f, v)
            kp.interpolation = 'LINEAR' if l else 'BEZIER'
            kp.handle_left_type = kp.handle_right_type = 'AUTO_CLAMPED'
        fc.update()
    for n, f in clip.get('marks', {}).items():
        act.pose_markers.new(n).frame = int(f)
    act.frame_start, act.frame_end, act.use_frame_range, act.use_cyclic = 0, L, True, loop
    act['speed'] = clip.get('speed', 0)
    clip['bag'] = bag
    return act


# ------------------------------------------------------------------ solving
def hinge(d2, a2b2, ab2):
    return math.acos(max(-1, min(1, (d2 - a2b2) / ab2)))


def frame3(a, b, c):
    return Matrix((a, b, c)).transposed()


THIGH = J['RightUpperLeg'].y - J['RightLowerLeg'].y
SHIN = J['RightLowerLeg'].y - J['RightFoot'].y


def leg(Rp, hipj, ankle, footR, right):
    """Two-bone leg: returns hip, knee and ankle joint rotations, and how far out of reach the target was."""
    w = ankle - hipj
    d = w.length
    reach = (THIGH + SHIN) * .998
    over = max(0, d - reach)
    d = min(d, reach)
    k = hinge(d * d, THIGH ** 2 + SHIN ** 2, 2 * THIGH * SHIN)
    rest = Vector((0, -THIGH, 0)) + Matrix.Rotation(-k, 3, 'X') @ Vector((0, -SHIN, 0))
    y1, y2 = rest.normalized(), w.normalized()
    ahead = (Rp @ Vector((0, 0, -1))) * .5 + (footR @ Vector((0, 0, -1))) * .5 + Rp @ Vector((0, .35, 0))   # knees point between hips and toes
    x2 = y2.cross(ahead).normalized()
    x1 = Vector((1, 0, 0))
    R = frame3(x2, y2, x2.cross(y2)) @ frame3(x1, y1, x1.cross(y1)).transposed()
    K = Matrix.Rotation(-k, 3, 'X')
    return Rp.transposed() @ R, K, (R @ K).transposed() @ footR, over


UP = J['RightLowerArm'] - J['RightUpperArm']
FORE = J['RightLowerArm'].y - J['RightHand'].y
MIR = Matrix.Diagonal((-1, 1, 1))


def arm(target, swivel, handR, axis=None):
    """Right arm to a wrist position in chest space (mirror for the left). The elbow is a pure hinge; forearm roll
    takes the hand's twist, like a real forearm."""
    d = target.length
    c0 = UP.x ** 2 + UP.y ** 2 + FORE ** 2
    lo, hi = math.sqrt(c0 - 2 * UP.y * FORE * math.cos(math.radians(150))), math.sqrt(c0 - 2 * UP.y * FORE) * .999
    over = max(0, d - hi, lo - d)
    d = max(lo, min(hi, d))
    e = hinge(d * d, c0, -2 * UP.y * FORE)
    w = UP + Matrix.Rotation(e, 3, 'X') @ Vector((0, -FORE, 0))
    dirn = target.normalized()
    R0 = w.normalized().rotation_difference(dirn).to_matrix()
    a = R0 @ Vector((1, 0, 0))
    x = dirn.x
    h = axis or Vector((1 - abs(x), max(x, 0), -max(-x, 0)))
    al = math.atan2(h.dot(dirn.cross(a)), h.dot(a - dirn * a.dot(dirn))) + math.radians(swivel)
    S = Matrix.Rotation(al, 3, dirn) @ R0
    E = Matrix.Rotation(e, 3, 'X')
    if handR is None:
        return S, E, Matrix.Identity(3), over
    rel = (S @ E).transposed() @ handR
    q = rel.to_quaternion()
    tw = 2 * math.atan2(q.y, q.w)
    tw = (tw + math.pi) % (2 * math.pi) - math.pi
    T = Matrix.Rotation(tw, 3, 'Y')
    return S, E @ T, T.transposed() @ rel, over


def sword_arm(goals, loop):
    """Right arm for a whole clip at once. Many elbow swivels and grips reach the same sword position, so every frame
    lists them all and the smoothest comfortable route through the clip wins. That is what stops elbow and wrist flips."""
    SW, RO = [i * 15 - 180 for i in range(24)], [i * 30 for i in range(12)]
    n = len(goals)
    order = list(range(n - 1)) * 3 + [0] if loop else list(range(n))
    opts, cost, quats, worst = [], [], [], 0.
    for t, bd, sw in goals:
        ref = (t - UP).normalized()
        y0 = -(ref - bd * ref.dot(bd))
        y0 = y0.normalized() if y0.length > .05 else bd.orthogonal().normalized()
        o, c = [], []
        for s in SW:
            for r in RO:
                y = Matrix.Rotation(math.radians(r), 3, bd) @ y0
                z = -bd
                S, E, W, over = arm(t, s + sw, frame3(y.cross(z), y, z))
                bend = math.degrees(2 * math.acos(min(1, abs(W.to_quaternion().w))))
                q = E.to_quaternion()
                tw = abs(math.degrees((2 * math.atan2(q.y, q.w) + math.pi) % (2 * math.pi) - math.pi))
                elbow = S @ UP
                inside = max(0, .62 - elbow.x) if abs(elbow.z) < .9 else 0
                o.append((S, E, W))
                c.append((s / 60) ** 2 + (bend / 40) ** 2 + (max(0, bend - 65) / 8) ** 2 + (tw / 75) ** 2 + (max(0, tw - 100) / 10) ** 2 + (inside * 6) ** 2 + max(0, elbow.y - .1) * 1.5)
        worst = max(worst, over)
        opts.append(o)
        cost.append(np.array(c))
        quats.append([np.array([list(m[k].to_quaternion()) for m in o]) for k in range(3)])
    score, back = cost[order[0]].copy(), []
    for a, b in zip(order, order[1:]):
        move = sum((np.degrees(2 * np.arccos(np.clip(np.abs(quats[a][k] @ quats[b][k].T), 0, 1))) / (14, 14, 18)[k]) ** 2 for k in range(3))
        total = score[:, None] + move
        back.append(total.argmin(0))
        score = total.min(0) + cost[b]
    i = int(score.argmin())
    path = [i]
    for bk in reversed(back):
        i = int(bk[i])
        path.append(i)
    path.reverse()
    if loop:
        path = path[n - 1:2 * n - 2]
        path.append(path[0])
    # The options are 15 and 30 degrees apart. Smooth the elbow hinge and the grip as directions, then solve once more
    # so the blade stays exactly on target.
    hinges = [opts[f][i][0] @ Vector((1, 0, 0)) for f, i in enumerate(path)]
    grips = [m[0] @ m[1] @ m[2] @ Vector((0, 1, 0)) for m in (opts[f][i] for f, i in enumerate(path))]
    def smooth(vs, axes, times):
        for _ in range(times):
            vs = [vs[(f - 1) % (n - 1) if loop else max(0, f - 1)] + vs[f] * 2 + vs[(f + 1) % (n - 1) if loop else min(n - 1, f + 1)] for f in range(n)]
            vs = [(v - a * v.dot(a)).normalized() for v, a in zip(vs, axes)]
        return vs
    grips = smooth(grips, [g[1] for g in goals], 2)
    hinges = smooth(hinges, [g[0].normalized() for g in goals], 3)
    return [arm(t, 0, frame3(y.cross(-bd), y, -bd), h)[:3] for (t, bd, _), y, h in zip(goals, grips, hinges)], worst

def fk(T, off):
    R, P = {'HumanoidRootPart': Matrix.Identity(3)}, {'HumanoidRootPart': J['HumanoidRootPart'].copy()}
    for p in PARTS:
        q = PARENT[p]
        base = J[p] - J[q]
        P[p] = P[q] + R[q] @ (base + (off if p == 'LowerTorso' else Vector()))
        R[p] = R[q] @ T[p]
    return R, P


CORNERS = {}


def corners():
    if not CORNERS:
        for n, (c, s) in boxes().items():
            CORNERS[n] = [c - J[n] + Vector((x * s.x / 2, y * s.y / 2, z * s.z / 2)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    return CORNERS


def lowest(R, P):
    return min((P[n] + R[n] @ v).y for n, vs in corners().items() for v in vs)


def solve(clip):
    """Evaluate the curves and solve every frame into joint rotations. Bakes them back into the action."""
    L, bag = clip['len'], clip['bag']
    cur = {}
    for fc in bag.fcurves:
        bone = fc.data_path.split('"')[1]
        cur[(bone, fc.data_path.rsplit('.', 1)[1], fc.array_index)] = fc
    def val(bone, path, f):
        return [cur[(bone, path, i)].evaluate(f) if (bone, path, i) in cur else 0. for i in range(3)]
    ikleg = {s: ('C_Foot' + s, 'location', 0) in cur for s in 'RL'}
    ikarm = {s: ('C_Hand' + s, 'location', 0) in cur for s in 'RL'}
    blade = ('C_Blade', 'location', 0) in cur
    routed = None
    if blade:
        goals = []
        for f in range(L + 1):
            T = {p: Euler(val(p, 'rotation_euler', f), 'ZYX').to_matrix() for p in PARTS}
            R, _ = fk(T, Vector())
            goals.append((Vector(val('C_HandR', 'location', f)), (R['UpperTorso'].transposed() @ Vector(val('C_Blade', 'location', f)).normalized()).normalized(), val('C_Swivel', 'location', f)[0]))
        routed, over = sword_arm(goals, clip.get('loop'))
    frames, qa = [], dict(reach=0., arm=0., low=9., clip=0., cut=0)
    g = clip.get('ground')                                  # frames where the lowest point of the body rests on the floor
    for f in range(L + 1):
        T = {p: Euler(val(p, 'rotation_euler', f), 'ZYX').to_matrix() for p in PARTS}
        off = Vector(val('LowerTorso', 'location', f))
        for it in range(2 if g else 1):
            R, P = fk(T, off)
            for s, full in (('R', 'Right'), ('L', 'Left')):
                if ikleg[s]:
                    c = Vector(val('C_Foot' + s, 'location', f)) + Vector((J[full + 'Foot'].x, 0, 0))
                    F = Euler(val('C_Foot' + s, 'rotation_euler', f), 'ZYX').to_matrix()
                    e = val('C_Foot' + s, 'rotation_euler', f)
                    flat = Euler((0, e[1], 0), 'ZYX').to_matrix()
                    for lift in range(0, 46, 3):            # a steep shin would dip into the floor, so the heel comes up instead
                        pitch = e[0] - math.radians(lift)
                        F = flat @ Matrix.Rotation(pitch, 3, 'X')
                        edge = Vector((0, 0, -TOE if pitch < 0 else TOE))
                        ankle = c + flat @ edge + F @ (Vector((0, ANKLE, 0)) - edge)
                        a, b, d, o = leg(R['LowerTorso'], P[full + 'UpperLeg'], ankle, F, s == 'R')
                        Rs = R['LowerTorso'] @ a @ b
                        if min((ankle + Rs @ (v + Vector((0, SHIN, 0)))).y for v in corners()[full + 'LowerLeg']) > -.035:
                            break
                    T[full + 'UpperLeg'], T[full + 'LowerLeg'], T[full + 'Foot'] = a, b, d
                    qa['reach'] = max(qa['reach'], o)
                if ikarm[s]:
                    t = Vector(val('C_Hand' + s, 'location', f))
                    if clip.get('handspace') == 'root':     # ladder and wall holds stay put in the world
                        t = R['UpperTorso'].transposed() @ (t + J[full + 'UpperArm'] - P[full + 'UpperArm'])
                    if s == 'R' and blade:
                        T['RightUpperArm'], T['RightLowerArm'], T['RightHand'] = routed[f]
                        qa['arm'] = max(qa['arm'], over)
                        continue
                    sw = val('C_Swivel', 'location', f)[0 if s == 'R' else 1]
                    if s == 'L':
                        t = MIR @ t
                    S, E, W, o = arm(t, sw, None)
                    if s == 'L':
                        S, E, W = (MIR @ m @ MIR for m in (S, E, W))
                    T[full + 'UpperArm'], T[full + 'LowerArm'], T[full + 'Hand'] = S, E, W
                    qa['arm'] = max(qa['arm'], o)
            R, P = fk(T, off)
            if g and it == 0:
                a, b = g
                w = max(0, min(1, (f - a) / 3 + 1, (b - f) / 3 + 1))
                off.y -= lowest(R, P) * w
        frames.append((T, off.copy(), R, P))
        qa['low'] = min(qa['low'], lowest(R, P))
        for n in ('RightLowerArm', 'LeftLowerArm', 'RightHand', 'LeftHand'):       # arms sunk into chest or head
            for v in corners()[n]:
                w = P[n] + R[n] @ (v * .8)
                for m in ('UpperTorso', 'Head'):
                    c, s = boxes()[m]
                    l = R[m].transposed() @ (w - P[m]) - (c - J[m])
                    depth = min(s.x / 2 - abs(l.x), s.y / 2 - abs(l.y), s.z / 2 - abs(l.z))
                    qa['clip'] = max(qa['clip'], depth)
        if clip.get('sword', blade):                                               # blade through the body
            hit = False
            for t in range(6, 38, 2):
                w = P['RightHand'] + R['RightHand'] @ Vector((0, -.16, -t / 10))
                for m in ('UpperTorso', 'Head', 'LowerTorso', 'LeftUpperLeg', 'RightUpperLeg', 'LeftLowerArm', 'LeftUpperArm'):
                    c, s = boxes()[m]
                    l = R[m].transposed() @ (w - P[m]) - (c - J[m])
                    hit = hit or min(s.x / 2 - abs(l.x), s.y / 2 - abs(l.y), s.z / 2 - abs(l.z)) > .06
            qa['cut'] += hit
    # foot slip: a planted edge must move at exactly the clip's ground speed
    slip = 0.
    v = Vector(clip.get('vel', (0, 0, 0))) / FPS
    if clip.get('speed'):
        for (Ta, _, Ra, Pa), (Tb, _, Rb, Pb) in zip(frames, frames[1:]):
            for n in ('RightFoot', 'LeftFoot'):
                for e in (Vector((0, -ANKLE, -TOE)), Vector((0, -ANKLE, TOE))):
                    a, b = Pa[n] + Ra[n] @ e, Pb[n] + Rb[n] @ e
                    if a.y < .004 and b.y < .004:
                        slip = max(slip, ((b - a) + v).length)
    qa['slip'] = slip
    pop, where = 0., ''
    for i, (a, b) in enumerate(zip(frames, frames[1:])):
        for p in PARTS:
            q = math.degrees((a[0][p].transposed() @ b[0][p]).to_quaternion().angle)
            q = min(q, 360 - q)
            if q > pop:
                pop, where = q, '%s@%d' % (p, i)
    qa['pop'], qa['popat'] = pop, where
    if clip.get('loop'):
        a, b = frames[0], frames[-1]
        qa['seam'] = max(math.degrees((a[0][p].transposed() @ b[0][p]).to_quaternion().angle) % 360 for p in PARTS)
    clip['frames'], clip['qa'] = frames, qa
    # bake the solved limbs back so the clip also plays in Blender
    done = {k[0] for k in cur if not k[0].startswith('C_')}
    for p in PARTS:
        limb = any(ik[s] and p.startswith(full) and kind in p for ik, kinds in ((ikleg, ('Leg', 'Foot')), (ikarm, ('Arm', 'Hand')))
                   for s, full in (('R', 'Right'), ('L', 'Left')) for kind in kinds)
        if limb:
            prev, rows = None, []
            for T, *_ in frames:
                prev = euler(T[p], prev)
                rows.append(prev.copy())
            for i in range(3):
                bake(bag, p, 'rotation_euler', i, [r[i] for r in rows])
    if g:
        for i in range(3):
            bake(bag, 'LowerTorso', 'location', i, [fr[1][i] for fr in frames])
    return qa


def bake(bag, bone, path, i, vals):
    dp = 'pose.bones["%s"].%s' % (bone, path)
    fc = bag.fcurves.find(dp, index=i)
    if fc:
        bag.fcurves.remove(fc)
    fc = bag.fcurves.new(dp, index=i, group_name=bone)
    fc.keyframe_points.add(len(vals))
    for f, (kp, v) in enumerate(zip(fc.keyframe_points, vals)):
        kp.co = (f, v)
        kp.interpolation = 'LINEAR'
    fc.update()


# ------------------------------------------------------------------ Roblox export
PRI = {'Core': 1000, 'Idle': 0, 'Movement': 1, 'Action': 2, 'Action2': 3, 'Action3': 4, 'Action4': 5}
KIDS = {}
for p in PARTS:
    KIDS.setdefault(PARENT[p], []).append(p)


def kf_xml(clip, ref):
    only = clip.get('only')                                 # upper-body layers leave the legs to the clip underneath
    use = lambda p: only is None or p in only
    keep = lambda p: use(p) or any(keep(k) for k in KIDS.get(p, []))
    def num(v):
        s = '%.5g' % v
        return '0' if s in ('-0', '0') else s
    def pose(p, T, off):
        ref[0] += 1
        m = T[p] if p in T and use(p) else Matrix.Identity(3)
        t = off if p == 'LowerTorso' and use(p) else Vector()
        cf = ''.join('<%s>%s</%s>' % (n, num(v), n) for n, v in zip(
            ('X', 'Y', 'Z', 'R00', 'R01', 'R02', 'R10', 'R11', 'R12', 'R20', 'R21', 'R22'), [*t] + [m[i][j] for i in range(3) for j in range(3)]))
        w = '' if p in T and use(p) else '<float name="Weight">0</float>'
        return '<Item class="Pose" referent="P%d"><Properties><CoordinateFrame name="CFrame">%s</CoordinateFrame><string name="Name">%s</string>%s</Properties>%s</Item>' % (
            ref[0], cf, p, w, ''.join(pose(k, T, off) for k in KIDS.get(p, []) if keep(k)))
    out = []
    for f, (T, off, *_) in enumerate(clip['frames']):
        ref[0] += 1
        marks = ''.join('<Item class="KeyframeMarker" referent="M%d_%s"><Properties><string name="Name">%s</string><string name="Value">%s</string></Properties></Item>' % (ref[0], n, n.rstrip('0123456789'), n)
                        for n, at in clip.get('marks', {}).items() if int(at) == f)
        out.append('<Item class="Keyframe" referent="K%d"><Properties><string name="Name">Keyframe</string><float name="Time">%.6f</float></Properties>%s%s</Item>' % (
            ref[0], f / FPS, marks, pose('HumanoidRootPart', T, off)))
    ref[0] += 1
    return '<Item class="KeyframeSequence" referent="S%d"><Properties><bool name="Loop">%s</bool><string name="Name">%s</string><token name="Priority">%d</token></Properties>%s</Item>' % (
        ref[0], str(bool(clip.get('loop'))).lower(), clip['name'], PRI[clip.get('pri', 'Action')], ''.join(out))


HEAD = '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'


# ------------------------------------------------------------------ contact sheets
COL = {'Head': (.85, .62, .45), 'Hand': (.85, .62, .45), 'Torso': (.13, .30, .55), 'RightUpperArm': (.20, .42, .70), 'RightLowerArm': (.28, .52, .80),
       'LeftUpperArm': (.10, .22, .42), 'LeftLowerArm': (.14, .28, .50), 'RightUpperLeg': (.62, .42, .22), 'RightLowerLeg': (.72, .52, .30),
       'LeftUpperLeg': (.36, .24, .13), 'LeftLowerLeg': (.44, .30, .17), 'RightFoot': (.25, .2, .2), 'LeftFoot': (.15, .12, .12)}
QUADS = ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))


def sheet(clips, path, n=9, views=(-35, -90)):
    """Every clip: one row three-quarter, one row from its right side. All poses go in one mesh, so it is one render."""
    verts, faces, cols, labels = [], [], [], []
    W, H = 4.6, 6.0
    def add(pts, col):
        k = len(verts)
        verts.extend(pts)
        for q in QUADS:
            faces.append([k + i for i in q])
            cols.append(col)
    row = 0
    for clip in clips:
        L = clip['len']
        ks = [round(i * L / (n if clip.get('loop') else n - 1)) for i in range(n)]
        for view in views:
            spin = Matrix.Rotation(math.radians(view), 3, 'Y')
            for i, f in enumerate(ks):
                T, off, R, P = clip['frames'][f]
                o = Vector((i * W, -row * H, 0))
                def place(v):
                    v = spin @ v
                    return Vector((-v.x, v.y, -v.z)) * 1 + o          # seen from the front
                for p, vs in corners().items():
                    c = next(v for k, v in COL.items() if k in p)
                    add([place(P[p] + R[p] @ v) for v in vs], c)
                if clip.get('sword', any(x['b'] for x in clip['keys'].values() if 'b' in x)):
                    for a, b, c in (((-.05, -.17, -BLADE), (.05, .17, -.35), (.9, .95, 1)), ((-.12, -.45, -.38), (.12, .45, -.22), (.8, .6, .1)), ((-.09, -.09, -.22), (.09, .09, .65), (.3, .1, .1))):
                        add([place(P['RightHand'] + R['RightHand'] @ (Vector((x, y - .16, z)))) for x in (a[0], b[0]) for y in (a[1], b[1]) for z in (a[2], b[2])], c)
                add([o + Vector((x, y, z)) for x in (-W / 2 + .1, W / 2 - .1) for y in (-.05, 0) for z in (-2, 2)], (.35, .37, .4))
                if view == views[0]:
                    labels.append((o + Vector((-W / 2 + .2, H - 1.0, 3)), ('%s ' % clip['name'] if i == 0 else '') + str(f)))
            row += 1
    scn = bpy.data.scenes.new('sheet')
    me = bpy.data.meshes.new('sheet')
    me.from_pydata(verts, [], faces)
    at = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
    at.data.foreach_set('color', [x for c in cols for _ in range(4) for x in (*c, 1)])
    ob = bpy.data.objects.new('sheet', me)
    scn.collection.objects.link(ob)
    for at_, text in labels:
        cu = bpy.data.curves.new('t', 'FONT'); cu.body = text; cu.size = .62
        t = bpy.data.objects.new('t', cu); t.location = at_; scn.collection.objects.link(t)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    scn.collection.objects.link(cam)
    scn.camera = cam
    cam.data.type = 'ORTHO'
    w, h = n * W, row * H
    cam.data.ortho_scale = max(w, h)
    cam.data.clip_end = 200
    cam.location = ((n - 1) * W / 2, 5.7 - h / 2, 60)
    cam.rotation_euler = (0, 0, 0)
    scn.render.engine = 'BLENDER_WORKBENCH'
    scn.display.shading.light, scn.display.shading.color_type = 'STUDIO', 'VERTEX'
    scn.display.shading.show_object_outline = True
    scn.display.shading.show_shadows = False
    w_ = bpy.data.worlds.new('w'); w_.color = (.12, .13, .15); scn.world = w_
    scn.view_settings.view_transform = 'Standard'
    k = 1700 / w
    scn.render.resolution_x, scn.render.resolution_y = 1700, round(h * k)
    scn.render.filepath = path
    bpy.ops.render.render(write_still=True, scene=scn.name)
    bpy.data.scenes.remove(scn)
