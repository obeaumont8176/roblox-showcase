# Small helper: write node graphs as ordinary maths. Works for shaders and geometry nodes.
import bpy
class W:
    def __init__(s, T, k): s.T, s.k = T, k
    @property
    def v(s): return s.k.type in ('VECTOR', 'RGBA')
    def _b(a, op, b, r=False):
        T = a.T
        if a.v or (isinstance(b, W) and b.v) or isinstance(b, tuple):
            x, y = (b, a) if r else (a, b)
            if op == 'POWER': raise TypeError
            return T.vm(op, x, y)
        return T.m(op, b, a) if r else T.m(op, a, b)
    def __add__(a, b): return a._b('ADD', b)
    def __radd__(a, b): return a._b('ADD', b)
    def __sub__(a, b): return a._b('SUBTRACT', b)
    def __rsub__(a, b): return a._b('SUBTRACT', b, True)
    def __mul__(a, b): return a._b('MULTIPLY', b)
    def __rmul__(a, b): return a._b('MULTIPLY', b)
    def __truediv__(a, b): return a._b('DIVIDE', b)
    def __rtruediv__(a, b): return a._b('DIVIDE', b, True)
    def __pow__(a, b): return a.T.m('POWER', a, b)
    def __lt__(a, b): return a.T.m('LESS_THAN', a, b)
    def __ge__(a, b): return 1 - a.T.m('LESS_THAN', a, b)
    def abs(a): return a.T.m('ABSOLUTE', a)
    def length(a): return a.T.vm('LENGTH', a, out=1)
    def _s(a, i):
        if a.k.type == 'RGBA': a = a.T.vm('ADD', a, 0.)
        n = a.T.new('ShaderNodeSeparateXYZ'); a.T.link(a, n.inputs[0]); return a.T.w(n.outputs[i])
    def x(a): return a._s(0)
    def y(a): return a._s(1)
    def z(a): return a._s(2)
class Tree:
    def __init__(s, t): s.t = t; s.geo = t.bl_idname == 'GeometryNodeTree'; s.i = 0; s.cache = {}
    def new(s, id): n = s.t.nodes.new(id); s.i += 1; n.location = (s.i % 40 * 180, -(s.i // 40) * 260); return n
    def w(s, k): return W(s, k)
    def link(s, a, sock):
        if isinstance(a, W): s.t.links.new(a.k, sock); return
        if sock.type == 'RGBA' and hasattr(a, '__len__'): a = tuple(a)[:3] + (1.,)
        if sock.type == 'VECTOR' and not hasattr(a, '__len__'): a = (a,) * 3
        sock.default_value = a
    def m(s, op, a, b=0., c=None):
        n = s.new('ShaderNodeMath'); n.operation = op; s.link(a, n.inputs[0]); s.link(b, n.inputs[1]); return s.w(n.outputs[0])
    def vm(s, op, a, b=0., out=0):
        n = s.new('ShaderNodeVectorMath'); n.operation = op; s.link(a, n.inputs[0])
        if op != 'LENGTH': s.link(b, n.inputs[1])
        return s.w(n.outputs[out])
    def max(s, a, b): return s.m('MAXIMUM', a, b)
    def min(s, a, b): return s.m('MINIMUM', a, b)
    def sin(s, a): return s.m('SINE', a)
    def exp(s, a): return s.m('EXPONENT', a)
    def floor(s, a): return s.m('FLOOR', a)
    def clamp(s, a): return s.min(s.max(a, 0.), 1.)
    def smooth(s, a, lo, hi):
        n = s.new('ShaderNodeMapRange'); n.interpolation_type = 'SMOOTHSTEP'; inv = lo > hi
        for i, v in zip(range(5), (a, min(lo, hi), max(lo, hi), 1. if inv else 0., 0. if inv else 1.)): s.link(v, n.inputs[i])
        return s.w(n.outputs[0])
    def vec(s, x, y, z): n = s.new('ShaderNodeCombineXYZ'); [s.link(a, n.inputs[i]) for i, a in enumerate((x, y, z))]; return s.w(n.outputs[0])
    def vmul(s, c, f): n = s.new('ShaderNodeVectorMath'); n.operation = 'SCALE'; s.link(c, n.inputs[0]); s.link(f, n.inputs['Scale']); return s.w(n.outputs[0])
    def mix(s, f, a, b):
        n = s.new('ShaderNodeMix'); n.data_type = 'RGBA'; s.link(f, n.inputs[0]); s.link(a, n.inputs[6]); s.link(b, n.inputs[7]); return s.w(n.outputs[2])
    def mixf(s, f, a, b): n = s.new('ShaderNodeMix'); s.link(f, n.inputs[0]); s.link(a, n.inputs[2]); s.link(b, n.inputs[3]); return s.w(n.outputs[0])
    def noise(s, p, scale, detail=2, rough=.5, dist=0., vec=False):
        n = s.new('ShaderNodeTexNoise'); s.link(p, n.inputs['Vector'])
        for k, v in (('Scale', scale), ('Detail', detail), ('Roughness', rough), ('Distortion', dist)): n.inputs[k].default_value = v
        return s.w(n.outputs['Color' if vec else 0])
    def voronoi(s, p, scale, f): n = s.new('ShaderNodeTexVoronoi'); n.feature = f; s.link(p, n.inputs['Vector']); n.inputs['Scale'].default_value = scale; return s.w(n.outputs['Distance'])
    def voronoi_color(s, p, scale): n = s.new('ShaderNodeTexVoronoi'); s.link(p, n.inputs['Vector']); n.inputs['Scale'].default_value = scale; return s.w(n.outputs['Color'])
    def ramp(s, f, stops):
        n = s.new('ShaderNodeValToRGB'); s.link(f, n.inputs[0]); e = n.color_ramp.elements
        while len(e) < len(stops): e.new(.5)
        for x, (p, c) in zip(e, sorted(stops)): x.position = p
        for x, (p, c) in zip(e, sorted(stops)): x.color = (*c, 1)
        return s.w(n.outputs[0])
    # shader only
    def pos(s): n = s.new('ShaderNodeNewGeometry'); return s.w(n.outputs['Position'])
    def tex(s, k): return s.w(s.new('ShaderNodeTexCoord').outputs[k])
    def attr_inst(s, k): n = s.new('ShaderNodeAttribute'); n.attribute_name = k; n.attribute_type = 'INSTANCER'; return s.w(n.outputs['Fac'])
    def bump(s, h, k, d=1.): n = s.new('ShaderNodeBump'); s.link(h, n.inputs['Height']); n.inputs['Strength'].default_value = k; n.inputs['Distance'].default_value = d; return s.w(n.outputs[0])
    def bsdf(s, c, r, nrm=None, metal=0., spec=.5):
        n = s.new('ShaderNodeBsdfPrincipled')
        for k, v in (('Base Color', c), ('Roughness', r), ('Metallic', metal), ('Specular IOR Level', spec)): s.link(v, n.inputs[k])
        if nrm: s.link(nrm, n.inputs['Normal'])
        return s.w(n.outputs[0])
    def emit(s, c): n = s.new('ShaderNodeEmission'); s.link(c, n.inputs[0]); return s.w(n.outputs[0])
    def transp(s): return s.w(s.new('ShaderNodeBsdfTransparent').outputs[0])
    def addsh(s, a, b): n = s.new('ShaderNodeAddShader'); s.link(a, n.inputs[0]); s.link(b, n.inputs[1]); return s.w(n.outputs[0])
    def mixsh(s, f, a, b): n = s.new('ShaderNodeMixShader'); [s.link(v, n.inputs[i]) for i, v in enumerate((f, a, b))]; return s.w(n.outputs[0])
    def out(s, a): n = s.new('ShaderNodeOutputMaterial'); s.link(a, n.inputs[0])
    # both
    def attr(s, k, vec=True):
        if s.geo: n = s.new('GeometryNodeInputNamedAttribute'); n.data_type = 'FLOAT_VECTOR' if vec else 'FLOAT'; n.inputs[0].default_value = k; return s.w(n.outputs[0])
        n = s.new('ShaderNodeAttribute'); n.attribute_name = k; return s.w(n.outputs['Vector' if vec else 'Fac'])
    def attrf(s, k): return s.attr(k, False)
    def rotate(s, p, axis, a):
        n = s.new('ShaderNodeVectorRotate'); s.link(p, n.inputs['Vector']); s.link(axis if isinstance(axis, W) else tuple(axis), n.inputs['Axis']); s.link(a, n.inputs['Angle']); return s.w(n.outputs[0])
    # geometry only
    def set_pos(s, g, p): n = s.new('GeometryNodeSetPosition'); s.t.links.new(g, n.inputs[0]); s.link(p, n.inputs['Position']); return n.outputs[0]
    def show(s, g, cond): n = s.new('GeometryNodeSwitch'); n.input_type = 'GEOMETRY'; s.link(cond, n.inputs[0]); s.t.links.new(g, n.inputs[2]); return n.outputs[0]
    def instances(s, g, coll, rot, size):
        c = s.new('GeometryNodeCollectionInfo'); c.inputs[0].default_value = coll; c.inputs['Separate Children'].default_value = True; c.inputs['Reset Children'].default_value = True
        n = s.new('GeometryNodeInstanceOnPoints'); s.t.links.new(g, n.inputs['Points']); s.t.links.new(c.outputs[0], n.inputs['Instance']); n.inputs['Pick Instance'].default_value = True
        s.link(rot, n.inputs['Rotation']); s.link(size, n.inputs['Scale']); return n.outputs[0]
