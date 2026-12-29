# Materials, daylight and test stills.   blender -b -P look.py -- dragon|island|all view,view [height]
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, 'preview'); os.makedirs(OUT, exist_ok=True)
#        roughness, sheen/coat, bump scale, bump strength, colour variation, metallic
SPEC = dict(DragonScales=(.36, .35, 9, .10, .10, 0), DragonBelly=(.5, .1, 7, .10, .08, 0), DragonHorns=(.45, .2, 14, .25, .15, 0), DragonClaws=(.28, .4, 5, .03, .05, 0), DragonEyes=(.05, 1, 1, 0, 0, 0), DragonLids=(.4, .3, 9, .1, .08, 0),
            DragonMane=(.55, .1, 16, .12, .08, 0), DragonMouth=(.25, .4, 6, .05, .1, 0), Pearl=(.08, 1, 1, 0, 0, 0), Glow=(1, 0, 1, 0, 0, 0), Rock=(.9, 0, 3.2, .35, .20, 0), Soil=(.95, 0, 4, .3, .2, 0), Moss=(.95, 0, 9, .5, .22, 0), Grass=(.8, 0, 6, .25, .18, 0),
            Leaves=(.6, .05, 8, .1, .15, 0), Wood=(.65, .05, 11, .18, .14, 0), RedLacquer=(.38, .35, 8, .04, .08, 0), RoofTile=(.42, .25, 6, .06, .10, 0), Gold=(.3, .2, 6, .04, .05, .85), Plaster=(.85, 0, 6, .08, .05, 0), Window=(.5, 0, 1, 0, 0, 0), Stone=(.85, 0, 6, .25, .14, 0),
            Blossom=(.7, 0, 5, .05, .08, 0), Bark=(.85, 0, 9, .5, .18, 0), Petal=(.7, 0, 1, 0, 0, 0), Water=(.08, 0, 5, .15, 0, 0), Foam=(.6, 0, 5, .1, 0, 0), Cloud=(1, 0, 1, 0, 0, 0), Mist=(1, 0, 1, 0, 0, 0))
_m = {}
def material(k):
    if k in _m: return _m[k]
    ro, coat_, bs, bst, var, met = SPEC[k]; m = bpy.data.materials.new(k); m.use_nodes = True; _m[k] = m; nt = m.node_tree; N = nt.nodes; L = nt.links; b = N['Principled BSDF']
    a = N.new('ShaderNodeVertexColor'); a.layer_name = 'Col'; b.inputs['Roughness'].default_value = ro; b.inputs['Coat Weight'].default_value = coat_ * .5; b.inputs['Coat Roughness'].default_value = .2; b.inputs['Metallic'].default_value = met
    out = a.outputs[0]
    if var or bst:
        tc = N.new('ShaderNodeTexCoord'); n = N.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = bs; n.inputs['Detail'].default_value = 3; L.new(tc.outputs['Object'], n.inputs['Vector'])
        if var:
            r = N.new('ShaderNodeMapRange'); r.inputs[1].default_value = .3; r.inputs[2].default_value = .7; r.inputs[3].default_value = 1 - var * 1.4; r.inputs[4].default_value = 1 + var
            x = N.new('ShaderNodeVectorMath'); x.operation = 'SCALE'; L.new(n.outputs[0], r.inputs[0]); L.new(out, x.inputs[0]); L.new(r.outputs[0], x.inputs['Scale']); out = x.outputs[0]
        if bst: u = N.new('ShaderNodeBump'); u.inputs['Strength'].default_value = bst; u.inputs['Distance'].default_value = .05; L.new(n.outputs[0], u.inputs['Height']); L.new(u.outputs[0], b.inputs['Normal'])
    L.new(out, b.inputs['Base Color'])
    if k in ('Glow', 'Window', 'Pearl'): L.new(out, b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = dict(Glow=2.5, Window=.9, Pearl=.55)[k]
    if k in ('Blossom', 'Petal', 'Leaves', 'Grass', 'DragonMane'): b.inputs['Subsurface Weight'].default_value = .12; b.inputs['Subsurface Radius'].default_value = (.2, .12, .1)
    if k in ('Cloud', 'Mist'):
        L.new(out, b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = .35
        if k == 'Mist': b.inputs['Alpha'].default_value = .32; m.surface_render_method = 'BLENDED'
    return m

def daylight(engine='BLENDER_EEVEE', h=960, samples=24):
    sc = bpy.context.scene; sc.render.engine = engine; sc.render.resolution_x, sc.render.resolution_y = h * 9 // 16, h; sc.render.fps = 30
    sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'; sc.view_settings.exposure = 0
    if engine == 'BLENDER_EEVEE':
        e = sc.eevee; e.taa_render_samples = samples; e.use_raytracing = True; e.ray_tracing_options.resolution_scale = '2'; e.use_fast_gi = True; e.fast_gi_distance = 4; e.use_shadows = True; e.shadow_ray_count = 2
    W = bpy.data.worlds.new('Sky'); sc.world = W; W.use_nodes = True; nt = W.node_tree; N = nt.nodes; L = nt.links; bg = N['Background']
    tc = N.new('ShaderNodeTexCoord'); sx = N.new('ShaderNodeSeparateXYZ'); r = N.new('ShaderNodeValToRGB'); L.new(tc.outputs['Generated'], sx.inputs[0]); mr = N.new('ShaderNodeMapRange'); mr.inputs[1].default_value = -.55; mr.inputs[2].default_value = .75; L.new(sx.outputs[2], mr.inputs[0]); L.new(mr.outputs[0], r.inputs[0])
    el = r.color_ramp.elements; el[0].color = (*srgb2lin(hexc('#b9dcef')), 1); el[1].position = 1; el[1].color = (*srgb2lin(hexc('#2f7fd0')), 1)
    for p, c in ((.38, '#d3ecf6'), (.52, '#9fd4f2'), (.72, '#5fb0ea')): x = el.new(p); x.color = (*srgb2lin(hexc(c)), 1)
    L.new(r.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = 1.0
    for nm, e, ang, rot, c in (('Sun', 4.6, .02, (48, 0, -42), '#fff1da'), ('Sky fill', .7, .6, (60, 0, 130), '#bfe0ff')):
        l = bpy.data.lights.new(nm, 'SUN'); l.energy = e; l.angle = ang; l.color = srgb2lin(hexc(c)); o = bpy.data.objects.new(nm, l); o.rotation_euler = [math.radians(a) for a in rot]; sc.collection.objects.link(o)
        if nm == 'Sky fill': l.use_shadow = False
    cam = bpy.data.cameras.new('Camera'); cam.sensor_fit = 'VERTICAL'; co = bpy.data.objects.new('Camera', cam); sc.collection.objects.link(co); sc.camera = co; cam.clip_end = 2000
    return sc, co
def aim(co, pos, look, fov): co.location = pos; co.data.angle = math.radians(fov); co.rotation_euler = (Vector(look) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
def orbit(a, el=14, d=52, look=(0, 0, .3)): a, e = math.radians(a), math.radians(el); return (look[0] + d * math.sin(a) * math.cos(e), look[1] - d * math.cos(a) * math.cos(e), look[2] + d * math.sin(e)), look
VIEWS = dict(front=(*orbit(0), 40), q=(*orbit(28), 40), left=(*orbit(-90), 40), right=(*orbit(90), 40), back=(*orbit(180), 40), top=(*orbit(20, 50), 40), low=(*orbit(-25, -12), 40),
             face=((3.6, -15.5, 5.6), (6.3, -7.9, 4.9), 38), side=((-2.5, -10.5, 5.2), (6.3, -7.6, 4.9), 45), paw=((10, -17, 2), (8.2, -3.8, .3), 36), pagoda=((-4, -17, 9), (0, 1.4, 5.4), 38), falls=((6, -17, 3), (1.8, -4.4, -.4), 40), hind=((-6, -17, -2), (-2.6, -6, -3.8), 38), garden=((-9, -13, 7), (-1.5, -1.5, 1), 42))

if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:]; bpy.ops.wm.read_factory_settings(use_empty=True)
    if a[0] in ('dragon', 'all'): import dragon; dragon.build()
    if a[0] in ('island', 'all'): import island; island.build()
    f.use(); build_objects(PARTS, material); sc, co = daylight(h=int(a[2]) if len(a) > 2 else 960)
    print('tris', sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == 'MESH' for p in o.data.polygons))
    for v in a[1].split(','): aim(co, *VIEWS[v]); sc.render.filepath = os.path.join(OUT, f'{a[0]}_{v}.png'); bpy.ops.render.render(write_still=True)
