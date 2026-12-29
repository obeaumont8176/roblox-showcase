# Everything Roblox needs, taken from the film itself: planet maps, sky, fragments, blast frames and the camera timeline.
# LOW=1 blender -b "<low.blend>" -P export_roblox.py -- "<output folder>"
import bpy, gpu, sys, os, json, math, struct, numpy as np, zstandard
from gpu_extras.batch import batch_for_shader
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); from shots import DET, FPS
OUT = sys.argv[-1]; os.makedirs(OUT, exist_ok=True); S = bpy.data.scenes['Film']; D = bpy.data.objects['Director']; bpy.context.window.scene = S
pack = zstandard.ZstdCompressor(level=19).compress; R = lambda v: np.stack([v[..., 0], v[..., 2], -v[..., 1]], -1); REP = []
def srgb(x): x = np.clip(x, 0, 1); return np.where(x <= .0031308, x * 12.92, 1.055 * np.maximum(x, 1e-9) ** (1 / 2.4) - .055)
def save(name, rgba):                                       # rows top to bottom, 8 bits a channel
    a = (np.clip(rgba, 0, 1) * 255 + .5).astype(np.uint8); h, w = a.shape[:2]; open(os.path.join(OUT, name + '.zst'), 'wb').write(pack(a.tobytes())); REP.append((name, w, h))
    im = bpy.data.images.new('p', w, h, alpha=True); im.pixels.foreach_set((a[::-1].astype(np.float32) / 255).ravel()); im.filepath_raw = os.path.join(OUT, name + '.png'); im.file_format = 'PNG'; im.save(); bpy.data.images.remove(im)
def pair(name, a): save(name + '0', a[:, :1024]); save(name + '1', a[:, 1024:])      # Roblox pictures stop at 1024, so each world wears two halves
# ---- maps, baked with Cycles from the film's own materials
W, H = 2048, 1024
def sheet(name, fn, nu, nv):                                # a surface laid out as a rectangle: u round, v from bottom to top
    u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv)); P = fn(u, v).reshape(-1, 3); q = [(j * nu + i, j * nu + i + 1, (j + 1) * nu + i + 1, (j + 1) * nu + i) for j in range(nv - 1) for i in range(nu - 1)]
    me = bpy.data.meshes.new(name); me.from_pydata(P.tolist(), [], q); me.shade_smooth(); me.attributes.new('rest', 'FLOAT_VECTOR', 'POINT').data.foreach_set('vector', P.astype(np.float32).ravel())
    uv = me.uv_layers.new(); vi = np.empty(len(me.loops), int); me.loops.foreach_get('vertex_index', vi); uv.data.foreach_set('uv', np.stack([u.ravel()[vi], v.ravel()[vi]], 1).astype(np.float32).ravel()); o = bpy.data.objects.new(name, me); S.collection.objects.link(o); return o
ball = lambda u, v: np.stack([np.cos(v * np.pi - np.pi / 2) * np.cos(u * 2 * np.pi), np.cos(v * np.pi - np.pi / 2) * np.sin(u * 2 * np.pi), np.sin(v * np.pi - np.pi / 2)], -1)
S.render.engine = 'CYCLES'; S.cycles.samples = 4; S.cycles.device = 'CPU'; S.render.bake.margin = 0; S.frame_set(0)
def bake(o, mat, sock, w=W, h=H):
    t = mat.node_tree; img = bpy.data.images.new('b', w, h, alpha=False, float_buffer=True); n = t.nodes.new('ShaderNodeTexImage'); n.image = img; e = t.nodes.new('ShaderNodeEmission'); out = next(x for x in t.nodes if x.type == 'OUTPUT_MATERIAL'); keep = out.inputs[0].links[0].from_socket
    if hasattr(sock, 'links'): t.links.new(sock, e.inputs[0])
    t.links.new(e.outputs[0], out.inputs[0]); t.nodes.active = n; o.data.materials.clear(); o.data.materials.append(mat); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.bake(type='EMIT', use_clear=True); a = np.empty(w * h * 4, np.float32); img.pixels.foreach_get(a); t.links.new(keep, out.inputs[0]); t.nodes.remove(n); t.nodes.remove(e); bpy.data.images.remove(img); return a.reshape(h, w, 4)[::-1, :, :3].astype(float)
def node(mat, kind): return [n for n in mat.node_tree.nodes if n.type == kind]
def director(**k):
    if D.animation_data: D.animation_data.action = None
    for a, b in k.items(): D[a] = b
    D.update_tag(); bpy.context.view_layer.update()
act = D.animation_data.action; o = sheet('bake ball', ball, 513, 257); M = bpy.data.materials
for w, name in (('Umbra', 'umbra'), ('Aurelia', 'aurelia')):
    m = M[w + ' surface']; director(gap=60., te=-1., t=0.); b = node(m, 'BSDF_PRINCIPLED')[0]; e = node(m, 'EMISSION')[0]; col = bake(o, m, b.inputs['Base Color'].links[0].from_socket); em = bake(o, m, e.inputs[0].links[0].from_socket); hgt = bake(o, m, node(m, 'BUMP')[0].inputs['Height'].links[0].from_socket)[..., 0]
    k = np.clip(em.max(-1) / (3.0 if name == 'umbra' else 2.2), 0, 1); hue = em / np.maximum(em.max(-1, keepdims=True), 1e-4); a = np.clip(k * 1.6, 0, 1)[..., None]; C_ = np.concatenate([srgb(col * (1 - a) + hue * a), np.ones_like(a)], -1); G_ = np.repeat(k[..., None], 4, -1) * [1, 1, 1, 0] + [0, 0, 0, 1]; pair(name + '_colour', C_); pair(name + '_glow', G_); save(name + '_piece', C_[::2, ::2]); save(name + '_pieceglow', G_[::2, ::2])
    gx = (np.roll(hgt, -1, 1) - np.roll(hgt, 1, 1)) * 34 / np.maximum(np.sin((np.arange(H) + .5) / H * np.pi), .15)[:, None]; gy = np.gradient(hgt, axis=0) * 68; n = np.stack([-gx, gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); pair(name + '_normal', np.concatenate([n * .5 + .5, np.ones_like(a)], -1))
    director(te=1.45); em = bake(o, m, e.inputs[0].links[0].from_socket); k = np.clip(em.max(-1, keepdims=True) / 1.4, 0, 1); save(name + '_molten', np.concatenate([srgb(np.clip(em / 3.2, 0, 1)), k], -1)[::2, ::2])
    c = M[{'umbra': 'Umbra storm clouds', 'aurelia': 'Aurelia pearl clouds'}[name]]; director(te=-1.); mx = [x for x in node(c, 'MIX_SHADER')][0]; al = bake(o, c, mx.inputs[0].links[0].from_socket)[..., :1]; save(name + '_clouds', np.concatenate([np.ones((H, W, 3)) * srgb(np.array(node(c, 'BSDF_PRINCIPLED')[0].inputs['Base Color'].default_value[:3])), al], -1)[::2, ::2])
rg = sheet('bake ring', lambda u, v: np.stack([np.cos(u * 2 * np.pi), np.sin(u * 2 * np.pi), 0 * u], -1) * (1.34 + .90 * v)[..., None], 721, 65); m = M['Aurelia rings']; al = bake(rg, m, node(m, 'MIX_SHADER')[0].inputs[0].links[0].from_socket, 1024, 256)[..., :1]; c = bake(rg, m, node(m, 'BSDF_PRINCIPLED')[0].inputs['Base Color'].links[0].from_socket, 1024, 256); save('rings', np.concatenate([srgb(c), al], -1))
wt = S.world.node_tree; m = M.new('sky'); m.use_nodes = True                                            # the sky, two halves of 1024 x 1024
for half in (0, 1):
    cam = bpy.data.cameras.new('pano'); co = bpy.data.objects.new('pano', cam); S.collection.objects.link(co); cam.type = 'PANO'; cam.panorama_type = 'EQUIRECTANGULAR'; co.rotation_euler = (math.pi / 2, 0, 0)
    for x in S.objects: x.hide_render = True
    # camera looks along +Y; longitude runs from -pi to pi, left to right
    cam.longitude_min, cam.longitude_max = (-math.pi, 0) if half == 0 else (0, math.pi); S.camera = co; S.timeline_markers.clear(); S.render.resolution_x = S.render.resolution_y = 1024; S.render.resolution_percentage = 100; S.cycles.samples = 16
    S.view_settings.view_transform = 'Standard'; S.render.image_settings.media_type = 'IMAGE'; S.render.image_settings.file_format = 'PNG'; S.render.filepath = os.path.join(OUT, 'sky.png'); bpy.ops.render.render(write_still=True); im = bpy.data.images.load(S.render.filepath, check_existing=False); a = np.empty(1024 * 1024 * 4, np.float32); im.pixels.foreach_get(a); save(f'sky{half}', a.reshape(1024, 1024, 4)[::-1]); bpy.data.images.remove(im)
# ---- the blast, from the film's own gas: fire frames on a clear background, and the ring and disc laid out flat
gpu.init()
def gas(X, Y, *defs):
    info = gpu.types.GPUShaderCreateInfo(); io = gpu.types.GPUStageInterfaceInfo('gas_io'); io.smooth('VEC2', 'vuv'); info.define('DET', f'{DET:.4f}'); [info.define(x, '1') for x in defs]; info.push_constant('VEC2', 'res')
    for i, n in enumerate(('beauty', 'depthTex', 'params')): info.sampler(i, 'FLOAT_2D', n)
    info.vertex_in(0, 'VEC2', 'pos'); info.vertex_out(io); info.fragment_out(0, 'VEC4', 'frag'); info.vertex_source('void main(){ vuv=pos; gl_Position=vec4(pos*2.-1.,0.,1.); }'); info.fragment_source(open(os.path.join(HERE, 'gas.glsl')).read()); sh = gpu.shader.create_from_info(info); quad = batch_for_shader(sh, 'TRIS', {'pos': ((0, 0), (2, 0), (0, 2))}); off = gpu.types.GPUOffScreen(X, Y, format='RGBA32F')
    tex = lambda a, f: gpu.types.GPUTexture((a.shape[1], a.shape[0]), format=f, data=gpu.types.Buffer('FLOAT', a.size, np.ascontiguousarray(a, np.float32).ravel())); tb, tz = tex(np.zeros((8, 8, 4)), 'RGBA16F'), tex(np.full((8, 8, 1), 1e5), 'R32F')
    def draw(rows):
        par = np.zeros((5, 1024, 4), np.float32); par[0, :10] = rows; tp = tex(par, 'RGBA32F')
        with off.bind(): gpu.state.blend_set('NONE'); sh.bind(); sh.uniform_float('res', (X, Y)); sh.uniform_sampler('beauty', tb); sh.uniform_sampler('depthTex', tz); sh.uniform_sampler('params', tp); quad.draw(sh); b = gpu.state.active_framebuffer_get().read_color(0, 0, X, Y, 4, 0, 'FLOAT')
        a = np.array(b, np.float32).reshape(Y, X, 4)[::-1]; al = np.clip(np.maximum(a[..., 3:], np.clip(a[..., :3].max(-1, keepdims=True) * .9, 0, 1)), 0, 1); return a[..., :3] / np.maximum(al, .02), al
    return draw
def tone(c, k): c = c * k / (1 + c.max(-1, keepdims=True) * k * .55); m = c.mean(-1, keepdims=True); return srgb(np.clip(m + (c - m) * 1.05, 0, 1)) ** np.array([1.45, 1.10, 1.30])
X, N_ = 768, 40; times = [DET + .02 + 11.9 * (i / (N_ - 1)) ** 1.8 for i in range(N_)]; strip, halves = [], []; draw = gas(X, X, 'SPRITE'); dirn = np.array([-.60, -.75, .25]); dirn /= np.linalg.norm(dirn); eye = dirn * 160; F = -dirn; Rt = np.cross(F, (0, 0, 1)); Rt /= np.linalg.norm(Rt); U = np.cross(Rt, F); y, x = np.mgrid[0:X, 0:X]; edge = np.clip((1 - np.hypot(x - X / 2, y - X / 2) / (X / 2)) * 6, 0, 1)[..., None]
for i, te in enumerate(times):
    d = te - DET; Rf = 8 + 17 * (1 - math.exp(-d / .9)) + .9 * d; half = Rf * 1.62; k = half / 160; halves.append(half)
    c, al = draw([(*eye, te), (*F, 100 + te * .6), (*(Rt * k), -5.2), (*(U * k), d), (-12.6, 0, 0, 10), (10.6, 0, 0, 8), (-.62, -.55, .56, 0), (X / 2, X / 2, 1e4, 0), (Rf, 1, 0, i), (0, 0, 0, 0)]); strip.append(np.concatenate([tone(c, 1.35), al * edge], -1))
raw = (np.clip(np.stack(strip), 0, 1) * 255 + .5).astype(np.uint8); raw[..., :3] = raw[..., :3] // 2 * 2; raw[raw[..., 3] < 4] = 0; big = zstandard.ZstdCompressor(level=15, threads=-1).compress(raw.tobytes()); open(os.path.join(OUT, 'blast.zst'), 'wb').write(big); print('BLAST MB', len(big) / 1e6)
pv = np.stack(strip)[:, ::4, ::4].copy(); pv[..., :3] *= pv[..., 3:]; pv[..., 3] = 1; save('blast_preview', np.concatenate([np.concatenate(list(pv[i:i + 8]), 1) for i in range(0, 40, 8)], 0))
flat = gas(1024, 1024, 'POLAR')
for name, te, lo, hi in (('blast_ring', DET + .5, 0., 38.), ('star_disc', 10., 5., 44.)):
    c, al = flat([(0, 0, 0, te), (1, 0, 0, 100.), (0, 1, 0, -5.2), (0, 0, 1, te - DET), (-12.6, 0, 0, 10), (10.6, 0, 0, 8), (-.62, -.55, .56, 0), (0, 0, lo, 0), (30, hi / 1.05, 0, 1), (0, 0, 0, 0)]); ramp = np.clip((np.linspace(hi, lo, 1024) / hi - .24) / .30, 0, 1)[:, None, None] if name == 'blast_ring' else 1; save(name, np.concatenate([tone(c, 1.5), al * ramp], -1))      # the sheet starts outside the fire
# ---- fragments
frag = []; blob = b''
for name, who in (('Umbra fragments', 'A'), ('Aurelia fragments', 'B')):
    me = bpy.data.objects[name].data; n = len(me.vertices); get = lambda k, v=True: (lambda a: (me.attributes[k].data.foreach_get('vector' if v else 'value', a), a.reshape(-1, 3) if v else a)[1])(np.empty(n * (3 if v else 1), np.float32))
    rest, cen, vel, ax, spin = get('rest'), get('centre'), get('vel'), get('axis'), get('spin', False); me.calc_loop_triangles(); tr = np.empty(len(me.loop_triangles) * 3, np.int32); me.loop_triangles.foreach_get('vertices', tr); tr = tr.reshape(-1, 3); mi = np.empty(len(tr), np.int32); me.loop_triangles.foreach_get('material_index', mi); _, cid = np.unique(cen.round(5), axis=0, return_inverse=True); cid = cid.reshape(-1)
    for c in range(cid.max() + 1):
        i0 = np.flatnonzero(cid == c)[0]; e = dict(who=who, c=R(cen[i0]).tolist(), v=R(vel[i0]).tolist(), a=R(ax[i0]).tolist(), s=float(spin[i0]), m=[])
        for k in (0, 1):
            t = tr[(cid[tr[:, 0]] == c) & (mi == k)]; ids, inv = np.unique(t, return_inverse=True); P = R(rest[ids] - cen[i0]) * (10 if who == 'A' else 8); r = rest[ids] / np.linalg.norm(rest[ids], axis=1)[:, None]; uv = np.stack([(np.arctan2(r[:, 1], r[:, 0]) / 2 / np.pi) % 1, .5 - np.arcsin(r[:, 2]) / np.pi], 1)
            tri = inv.reshape(-1, 3); cu = uv[tri]; w_ = cu[..., 0].max(1) - cu[..., 0].min(1) > .5; cu[w_, :, 0] = np.where(cu[w_, :, 0] < .5, cu[w_, :, 0] + 1, cu[w_, :, 0]); e['m'].append([len(ids), len(tri)]); blob += P.astype('<f4').tobytes() + tri.astype('<u2').tobytes() + cu.astype('<f4').tobytes()
        frag.append(e)
open(os.path.join(OUT, 'fragments.zst'), 'wb').write(pack(blob))
json.dump(dict(images=REP, blast=dict(size=X, times=times, half=halves), fragments=frag), open(os.path.join(OUT, 'index.json'), 'w'), separators=(',', ':'))
print('EXPORTED', REP, 'fragments', len(frag), 'tris', sum(m[1] for e in frag for m in e['m']))
