# Renders frames: EEVEE solids -> gas pass (gas.glsl on the graphics card) -> Blender compositor -> PNG.
# blender -b "<film.blend>" -P render.py -- <work folder> <start> <end> <step> [percent] [samples]
import bpy, gpu, sys, os, math, time, numpy as np, OpenImageIO as oiio
from mathutils import Vector
from gpu_extras.batch import batch_for_shader
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from shots import DET
a = sys.argv[sys.argv.index('--') + 1:]; WORK, F0, F1, STEP = a[0], int(a[1]), int(a[2]), int(a[3]); PCT = int(a[4]) if len(a) > 4 else 100
gpu.init(); S, K = bpy.data.scenes['Film'], bpy.data.scenes['Compositing']; D = bpy.data.objects['Director']
for x in (S, K): x.render.resolution_percentage = PCT
if len(a) > 5: S.eevee.taa_render_samples = int(a[5])
X, Y = S.render.resolution_x * PCT // 100, S.render.resolution_y * PCT // 100
for f in ('gas', 'png'): os.makedirs(os.path.join(WORK, f), exist_ok=True)
info = gpu.types.GPUShaderCreateInfo(); io = gpu.types.GPUStageInterfaceInfo('gas_io'); io.smooth('VEC2', 'vuv')
info.define('DET', f'{DET:.4f}'); info.push_constant('VEC2', 'res'); info.sampler(0, 'FLOAT_2D', 'beauty'); info.sampler(1, 'FLOAT_2D', 'depthTex'); info.sampler(2, 'FLOAT_2D', 'params')
info.vertex_in(0, 'VEC2', 'pos'); info.vertex_out(io); info.fragment_out(0, 'VEC4', 'frag')
info.vertex_source('void main(){ vuv=pos; gl_Position=vec4(pos*2.-1.,0.,1.); }'); info.fragment_source(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'gas.glsl')).read())
sh = gpu.shader.create_from_info(info); quad = batch_for_shader(sh, 'TRIS', {'pos': ((0, 0), (2, 0), (0, 2))}); off = gpu.types.GPUOffScreen(X, Y, format='RGBA32F')
def tex(arr, fmt): h, w, c = arr.shape; return gpu.types.GPUTexture((w, h), format=fmt, data=gpu.types.Buffer('FLOAT', w * h * c, np.ascontiguousarray(arr, np.float32).ravel()))
SUN = Vector((-.62, -.55, .56)).normalized(); RA, RB = 10., 8.
r0 = np.random.default_rng(5); TR = r0.normal(size=(150, 3)); TR[:60, 0] *= .12; TR /= np.linalg.norm(TR, axis=1)[:, None]; TS = r0.uniform(9, 24, 150); TC = r0.random(150)
def reach(d): return (1 - np.exp(-1.7 * d)) * 2.4 + d * .5
def lines(gap, te, t, frame, proj):
    out = []; d = te - DET
    if gap < 8.5 and te < 1.2:                                        # bolts jump the gap; more and longer as it closes
        pull = max(0, 1 - gap / 8.5); cA, cB = np.array([-(RA + gap / 2), 0, 0]), np.array([RB + gap / 2, 0, 0])
        for i in range(int(3 + 15 * pull)):
            life = 9 + i * 5 % 8; seed = (frame + i * 13) // life; age = ((frame + i * 13) % life) / life; r = np.random.default_rng(seed * 97 + i)
            if r.random() > .30 + .6 * pull: continue
            ph = r.random() * 6.283; al = r.uniform(.05, .22 + .30 * pull); ph2 = ph + r.normal() * .35; al2 = al * RA / RB * r.uniform(.8, 1.25)
            n = lambda al, ph, s: np.array([s * math.cos(al), math.sin(al) * math.cos(ph), math.sin(al) * math.sin(ph)])
            swell = 1 + .17 * max(0, 1 - gap / 9) ** 2; p, q = cA + RA * n(al, ph, 1) * swell, cB + RB * n(al2, ph2, -1) * swell; L = np.linalg.norm(q - p)
            pts = np.stack([p, q]); r2 = np.random.default_rng(seed * 97 + i + frame // 3 * 1000); amp = L * .20
            for _ in range(4): mid = (pts[1:] + pts[:-1]) / 2 + r2.normal(size=(len(pts) - 1, 3)) * amp; z = np.empty((len(pts) * 2 - 1, 3)); z[::2], z[1::2] = pts, mid; pts = z; amp *= .52
            u = np.linspace(0, 1, len(pts)); pts[:, 1:] *= (1 + .5 * np.sin(u * np.pi) * al)[:, None]; I = (1 - age) ** 1.3 * r.uniform(1.0, 3.2) * (r2.random() * .5 + .6)
            col = np.array([(.42, .52, 1.), (.75, .45, 1.), (1., .72, .38)][int(r.random() * 2.7)]); out += [(pts[j], pts[j + 1], I, .035 + .03 * r.random(), col, 1, 1) for j in range(len(pts) - 1)]
            if r.random() < .6: k = int(r.integers(4, 11)); w = pts[k]; e = w + r2.normal(size=3) * L * .22; m = (w + e) / 2 + r2.normal(size=3) * L * .05; out += [(w, m, I * .5, .025, col, 1, .7), (m, e, I * .35, .02, col, .7, .1)]
    if 0 < d < 7:
        for v, s, c in zip(TR, TS, TC):
            p, q = v * (6 + s * reach(d)), v * (6 + s * reach(max(d - .10 - .12 * d, 0))); out.append((p, q, 2.6 * math.exp(-d * .55) * (.4 + c), .10 + .12 * c, np.array([1., .42 + .3 * c, .10 + .25 * c]), 1, .05))
    res = []
    for p, q, I, w, c, w0, w1 in out:
        (x0, y0, z0), (x1, y1, z1) = proj(p), proj(q)
        if min(z0, z1) > .5: res.append((x0, y0, z0, I, x1, y1, z1, w * proj.k / ((z0 + z1) / 2), c, w0, w1))
    return res[:1000]
T0 = time.time(); N = 0
for f in range(F0, F1 + 1, STEP):
    png = os.path.join(WORK, 'png', f'{f:05d}.png')
    if os.path.exists(png) and os.path.getsize(png): continue
    t0 = time.time(); S.frame_set(f); m = [x for x in S.timeline_markers if x.frame <= f]; S.camera = max(m, key=lambda x: x.frame).camera
    raw = os.path.join(WORK, f'raw{F0}.exr'); S.render.filepath = raw; bpy.ops.render.render(write_still=True, scene='Film'); t1 = time.time()
    i = oiio.ImageInput.open(raw); rgb = i.read_image(0, 0, 0, 3, oiio.FLOAT)[::-1]; z = np.minimum(i.read_image(1, 0, 0, 1, oiio.FLOAT)[::-1].reshape(Y, X, 1), 1e5); i.close()
    cam = S.camera; M = cam.matrix_world; R, U, F = (np.array(M.col[j][:3]) for j in range(3)); F = -F; o = np.array(M.translation); big = 18 / cam.data.lens
    tx, ty = (big, big * Y / X) if X > Y else (big * X / Y, big)
    def proj(p): q = np.asarray(p) - o; zz = max(q @ F, 1e-3); return (q @ R / zz / tx * .5 + .5) * X, (q @ U / zz / ty * .5 + .5) * Y, float(q @ F)
    proj.k = Y * .5 / ty
    gap, te, t, fl = (float(D[k]) for k in ('gap', 'te', 't', 'flash')); d = te - DET; dd = max(d, 0)
    Rf = 8 + 17 * (1 - math.exp(-dd / .9)) + .9 * dd; Rs = 10 + 62 * (1 - math.exp(-dd * .55)) + 7 * dd; Rsh = 6 + 9.5 * te if d < 0 else 20 + 40 * (1 - math.exp(-dd * .8)) + 5 * dd
    par = np.zeros((5, 1024, 4), np.float32); c = proj((0, 0, 0)); sg = lines(gap, te, t, f, proj)
    par[0, :10] = [(*o, te), (*F, t), (*(R * tx), gap), (*(U * ty), d), (-(RA + gap / 2), 0, 0, RA), (RB + gap / 2, 0, 0, RB), (*SUN, fl), (c[0], c[1], Rs, 0), (Rf, Rsh, min(1, dd * 6), f), (len(sg), 0, 0, 0)]
    for j, s in enumerate(sg): par[1, j] = s[:4]; par[2, j] = s[4], s[5], 0, s[7]; par[3, j] = (*s[8], s[6]); par[4, j] = s[9], s[10], 0, 0
    tb, tz, tp = tex(np.concatenate([rgb, np.ones_like(z)], 2), 'RGBA16F'), tex(z, 'R32F'), tex(par, 'RGBA32F'); tb.extend_mode('EXTEND'); tz.extend_mode('EXTEND'); tz.filter_mode(False)
    with off.bind():
        gpu.state.blend_set('NONE'); gpu.state.depth_test_set('NONE'); sh.bind(); sh.uniform_float('res', (X, Y)); sh.uniform_sampler('beauty', tb); sh.uniform_sampler('depthTex', tz); sh.uniform_sampler('params', tp); quad.draw(sh)
        buf = gpu.state.active_framebuffer_get().read_color(0, 0, X, Y, 4, 0, 'FLOAT')
    out = np.array(buf, np.float32).reshape(Y, X, 4)[::-1, :, :3]; t2 = time.time()
    exr = os.path.join(WORK, 'gas', f'{f:05d}.exr'); w = oiio.ImageOutput.create(exr); sp = oiio.ImageSpec(X, Y, 3, oiio.HALF); sp.attribute('compression', 'dwaa:45'); w.open(exr, sp); w.write_image(np.ascontiguousarray(out)); w.close()
    K.frame_set(f); im = bpy.data.images['Volumetrics']; im.filepath = exr; im.reload(); K.render.filepath = png; bpy.ops.render.render(write_still=True, scene='Compositing'); N += 1
    if os.environ.get('KEEP_GAS') != '1': os.remove(exr)
    if STEP > 1 or N % 50 == 1 or F1 - F0 < 9: print(f'FRAME {f} eevee {t1 - t0:.2f} gas {t2 - t1:.2f} comp {time.time() - t2:.2f}', flush=True)
print('DONE', N, 'frames', round(time.time() - T0, 1), 's', flush=True)
