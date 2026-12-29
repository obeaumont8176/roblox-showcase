# The film's camera and motion for Roblox, 30 steps a second.   blender -b "<film.blend>" -P export_timeline.py -- wide|tall "<Exported Assets>"
import bpy, sys, os, math, numpy as np, zstandard
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from shots import SHOTS, FPS
mode, OUT = sys.argv[-2:]; S = bpy.data.scenes['Film']; D = bpy.data.objects['Director']; R = lambda v: np.stack([v[0], v[2], -v[1]]); T, f = [], 0; cams = {x.name: x for x in S.objects if x.type == 'CAMERA'}
for m in S.objects:
    if m.type == 'MESH': m.modifiers.clear()
for i, s in enumerate(SHOTS[mode]):
    c = cams[s['name']]; n = int(round(s['dur'] * FPS)); half = 16 / 9 if mode == 'wide' else 1
    for fr in range(f, f + n, 2):
        S.frame_set(fr); q = c.matrix_world; T += [*R(np.array(q.translation)), *R(np.array(q.col[0][:3])), *R(np.array(q.col[1][:3])), math.degrees(2 * math.atan(18 / c.data.lens / half)), D['gap'], D['te'], D['t'], i]
    f += n
open(os.path.join(OUT, f'timeline_{mode}.zst'), 'wb').write(zstandard.ZstdCompressor(level=19).compress(np.array(T, '<f4').tobytes())); print('TIMELINE', mode, len(T) // 14, 'steps')
