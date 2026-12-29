# blender -b -P build.py -- <move|action|all> [sheets] [only=Name,Name] [export]
# Builds the clips, checks them, draws contact sheets, saves the .blend and writes the Roblox files.
import sys, os, json, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, rig

args = sys.argv[sys.argv.index('--') + 1:]
which = args[0]
only = next((a[5:].split(',') for a in args if a.startswith('only=')), None)
OUT = os.path.join(rig.HERE, '..', '03 Exported Animations')
SHEETS = os.path.join(rig.HERE, '..', '06 Testing', 'sheets')
os.makedirs(SHEETS, exist_ok=True)
t0 = time.time()
clips = []
if which in ('move', 'all'):
    import clips_move
    clips += clips_move.CLIPS
if which in ('action', 'all'):
    import clips_action
    clips += [c for c in clips_action.CLIPS if c not in clips]
if only:
    clips = [c for c in clips if any(c['name'] == o or (o.endswith('*') and c['name'].startswith(o[:-1])) for o in only)]
arm = rig.build_rig()
bad = 0
for c in clips:
    if c.get('tracks'):                     # gaits key the feet and the body on their own frames
        c['keys'] = {}
        for (kind, f), v in c['tracks'].items():
            f = round(f, 3)
            while f in c['keys'] and set(c['keys'][f]) & set(v):
                f += .001
            c['keys'].setdefault(f, {}).update(v)
    c['act'] = rig.make(c)
    q = rig.solve(c)
    flags = [n for n, on in (('REACH', q['reach'] > .06), ('ARM', q['arm'] > .08), ('FLOOR', q['low'] < -.12 and not c.get('air')), ('SLIP', q['slip'] > .02 and not c.get('air')), ('POP', q['pop'] > (68 if 'Hit' in c.get('marks', {}) else 52) and not (c['name'].startswith('Run') and q['pop'] < 62)),
                             ('SEAM', q.get('seam', 0) > .5), ('INBODY', q['clip'] > .3), ('BLADE', q['cut'] > 0 and not c.get('only'))) if on]
    bad += bool(flags)
    print('QA %-18s %3df reach %.2f arm %.2f low %.2f slip %.3f in %.2f cut %d pop %2.0f %-18s %s' % (
        c['name'], c['len'], q['reach'], q['arm'], q['low'], q['slip'], q['clip'], q['cut'], q['pop'], q['popat'], ' '.join(flags)))
print('QA total', len(clips), 'clips', sum(c['len'] + 1 for c in clips), 'frames, flagged', bad, 'in %.1fs' % (time.time() - t0))
if 'sheets' in args:
    n = 5
    for i in range(0, len(clips), n):
        rig.sheet(clips[i:i + n], os.path.join(SHEETS, '%s_%02d.png' % (which, i // n)))
if 'export' in args:
    ref = [0]
    items = []
    for c in clips:
        x = rig.kf_xml(c, ref)
        items.append(x)
        folder = os.path.join(OUT, c['group'])
        os.makedirs(folder, exist_ok=True)
        open(os.path.join(folder, c['name'] + '.rbxmx'), 'w', encoding='utf-8').write(rig.HEAD + x + '</roblox>')
    open(os.path.join(OUT, 'All clips.xml'), 'w', encoding='utf-8').write(''.join(items))
    json.dump([dict(name=c['name'], group=c['group'], frames=c['len'], loop=bool(c.get('loop')), priority=c.get('pri', 'Action'), speed=c.get('speed', 0), heading=c.get('heading'),
                    marks={k: v for k, v in c.get('marks', {}).items()}, qa={k: v if isinstance(v, str) else round(v, 4) for k, v in c['qa'].items()}) for c in clips],
              open(os.path.join(OUT, 'clips.json'), 'w'), indent=1)
    arm.animation_data.action = clips[0]['act']
    arm.animation_data.action_slot = clips[0]['act'].slots[0]
    t = bpy.data.texts.new('READ ME')
    t.write('Every action is one animation. Feet and the sword hand are keyed on the C_ control bones; hips, chest, head and\n'
            'free arms are keyed directly. The solved limb keys are baked on top. To change a move, edit clips_move.py or\n'
            'clips_action.py and run build.py again: it re-solves, re-checks and re-exports everything.\n')
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(rig.HERE, 'MMORPG Character Animations.blend'))
print('done %.1fs' % (time.time() - t0))
