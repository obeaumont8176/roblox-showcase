# Original 25-second soundtrack made entirely from maths (no samples, nothing licensed).   python make_audio.py
# Every moment below is a time from Timeline.luau. The end runs into the start, so it loops.
import numpy as np, wave, os
SR = 48000; END = 25.0; N = int(END * SR); HERE = os.path.dirname(os.path.abspath(__file__)); rng = np.random.default_rng(7); t = np.arange(N) / SR
buf = np.zeros((N, 2)); wet = np.zeros((N, 2)); PI2 = 2 * np.pi
def put(at, s, g=1., pan=0., send=.3):
    i = int(at * SR); s = s[:max(0, N - i)]; st = np.stack([s * min(1, 1 - pan), s * min(1, 1 + pan)], 1) * g; buf[i:i + len(s)] += st; wet[i:i + len(s)] += st * send
def band(x, lo, hi, o=2): F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(F / np.sqrt(1 + (lo / np.maximum(f, .5)) ** (2 * o)) / np.sqrt(1 + (f / hi) ** (2 * o)), len(x))
def noise(d, lo, hi, o=2): x = band(rng.normal(size=int(d * SR)), lo, hi, o); return x / (np.abs(x).max() + 1e-9)
X = lambda d: np.arange(int(d * SR)) / SR
env = lambda x, a, d: np.minimum(1, x / a) * np.exp(-np.maximum(x - a, 0) / d)
sat = lambda x, k: np.tanh(x * k) / np.tanh(k)
note = lambda m: 440 * 2 ** ((m - 69) / 12)
def sweep(d, f0, f1): x = X(d); return np.sin(PI2 * np.cumsum(f0 * (f1 / f0) ** (x / d)) / SR)
def sub(d, f0, f1, k, dec): x = X(d); return np.sin(PI2 * np.cumsum(f1 + (f0 - f1) * np.exp(-x * k)) / SR) * env(x, .004, dec)
def bell(m, d): x = X(d); f = note(m); return sum(a * np.sin(PI2 * f * r * x) * np.exp(-x * q) for r, a, q in ((1, 1, 2.2), (2.76, .5, 4), (5.4, .25, 7), (8.9, .12, 11)))
def ring(d, base): x = X(d); return sum(np.sin(PI2 * base * r * x + i) * np.exp(-x * (3 + i * 1.6)) / (i + 1) for i, r in enumerate((1, 1.52, 2.31, 3.17, 4.43)))
def choir(d, notes, a, r): # detuned saw-like voices, softened
    x = X(d); s = sum(np.sin(PI2 * note(m) * (1 + q) * h * x + q * 1e4 + m * h) / h ** 1.5 for m in notes for q in (-.003, 0, .0026) for h in (1, 2, 3, 4)); return s / (len(notes) * 3) * np.clip(x / a, 0, 1) * np.clip((d - x) / r, 0, 1)

# calm day: soft air and two birds; the same air returns for the last second
day = np.interp(t, [0, 1.9, 2.25, 23.98, 24.0, 25], [1, 1, 0, 0, 1, 1]); a = noise(END, 250, 1600)
for c in (0, 1): buf[:, c] += a * (.30 + .05 * np.sin(PI2 * (3 + c) * t / 25)) * day
for at, pan in ((.35, -.6), (1.05, .5), (24.45, -.3)): put(at, sweep(.09, 3100, 4300) * env(X(.09), .01, .04), .05, pan, .8); put(at + .13, sweep(.12, 4200, 3300) * env(X(.12), .01, .05), .04, pan, .8)
# sword: mist, unsheath, charge, flash, sky goes dark
put(1.86, noise(.7, 400, 3000) * np.sin(np.pi * X(.7) / .7) ** 2, .16); put(1.98, noise(.32, 3000, 11000) * np.linspace(.2, 1, int(.32 * SR)) ** 2, .26, .3); put(2.16, ring(1.6, 1240), .22, .3, .8)
put(2.0, sweep(.3, 260, 1500) * np.linspace(0, 1, int(.3 * SR)) ** 2, .12, .2); put(2.18, noise(.5, 700, 9000) * env(X(.5), .001, .07), .42, 0, .7); put(2.3, sat(sub(2.2, 120, 34, 7, .55), 2.2), .62, 0, .4)
y = X(3.0); hum = (np.sin(PI2 * 110 * y) + .5 * np.sin(PI2 * 220.7 * y) + .3 * np.sin(PI2 * 441 * y)) * (1 + .35 * np.sin(PI2 * 13 * y)); put(2.25, hum * np.clip(y / .2, 0, 1) * np.clip((3 - y) / .6, 0, 1), .075, .2)
storm = np.interp(t, [0, 2.2, 2.9, 5, 9, 11.8, 12.6, 25], [0, 0, 1, 1, 1.3, 1.1, 0, 0]); a, b = noise(END, 40, 420), noise(END, 300, 1500)
for c in (0, 1): buf[:, c] += (a * .17 + b * .05 * (1 + np.sin(PI2 * .4 * t + c))) * storm
# blade rain: whistles, metal hits and dust, in the same waves as the picture
for i in range(74):
    at = 3.05 + 1.7 * (i / 73) + rng.uniform(-.05, .05); pan = rng.uniform(-.85, .85); d = rng.uniform(.18, .3)
    if i % 3 == 0 and at - d > 2.6: put(at - d, sweep(d, rng.uniform(2600, 3600), rng.uniform(900, 1400)) * np.linspace(0, 1, int(d * SR)) ** 2, .035, pan, .5)
    put(at, noise(.12, 200, 3200) * env(X(.12), .001, .022), rng.uniform(.10, .26), pan, .4)
    if i % 2: put(at, ring(.6, rng.uniform(900, 2100)), rng.uniform(.02, .05), pan, .7)
for at in (3.08, 3.45, 3.85, 4.3, 4.72): put(at, sat(sub(.9, 96, 38, 13, .2), 1.8), .40, 0, .3)
# gold: a wave, then wind and orchestra that climb until the dragon
put(4.98, choir(1.8, (57, 64, 69, 73), .02, 1.4), .30, 0, .9); put(5.0, sat(sub(1.6, 88, 36, 8, .4), 1.8), .45); [put(5.0 + i * .06, bell((81, 85, 88, 93, 97)[i], 1.4), .035, (-.5, .5, -.2, .3, 0)[i], .9) for i in range(5)]
L = 5.2; y = X(L); u = y / L; put(5.65, noise(L, 70, 900) * (1 + .5 * np.sin(PI2 * np.cumsum(.8 + 4 * u) / SR)) * u ** 1.2, .52, 0, .4); put(5.65, noise(L, 1200, 6500) * u ** 2.4, .17, 0, .5)
for i, chord in enumerate(((45, 52, 57, 60), (41, 53, 57, 60), (43, 55, 59, 62), (45, 57, 61, 64, 69))): put(5.7 + i * 1.28, choir(1.5, chord, .18, .25), .22 + .08 * i, 0, .7)
p, gap = 6.0, .64
while p < 10.7: put(p, sat(sub(.7, 104, 42, 15, .16), 1.8), .22 + .06 * (p - 6), 0, .3); p += gap; gap = max(.16, gap * .9)
put(9.2, sweep(1.6, 70, 420) * (X(1.6) / 1.6) ** 3, .12, 0, .5)
# dragon: hit, screech, metal answering it
put(10.85, sat(sub(3.5, 150, 28, 6, .9), 2.8), .95, 0, .3); put(10.85, noise(1.8, 60, 4200) * env(X(1.8), .002, .3), .62, 0, .7); put(10.86, ring(2.4, 520), .26, 0, .9); put(10.88, choir(1.5, (45, 57, 64, 69, 76), .02, 1.1), .42, 0, .8)
def roar(d, f, bend): x = X(d); q = x / d; fr = f * (1 + bend * np.sin(np.pi * q) - .25 * q) * (1 + .02 * np.sin(PI2 * 27 * x)); ph = PI2 * np.cumsum(fr) / SR; s = sat(sum(np.sin(ph * h + h) / h ** .7 for h in range(1, 14)) + 2.2 * noise(d, 500, 4200), 1.4); return band(s, 180, 3600) * np.clip(x / .05, 0, 1) * np.clip((d - x) / (d * .5), 0, 1) ** 1.3
put(10.98, roar(1.05, 235, 1.1), .30, 0, .9); put(10.98, roar(1.1, 78, .5), .34, 0, .5); put(13.6, roar(1.0, 210, .8), .17, .5, 1.); put(15.6, roar(.9, 250, 1.), .15, -.4, 1.)
for at, pan in ((12.4, -.5), (13.05, .3), (13.7, .7), (14.35, .4), (15.0, -.3), (15.6, -.7), (16.1, -.2), (16.5, .4)): put(at, noise(.55, 90, 1500) * np.exp(-((X(.55) - .2) / .09) ** 2), .30, pan, .4)   # wing beats
# black hole: opens, pulls, rises, drops
put(12.02, sat(sub(3, 70, 26, 3, 1.1), 2.6), .72, 0, .3); L = 5.5; y = X(L); u = y / L; put(12.02, sat(noise(L, 24, 170, 3) * (.7 + 1.5 * u), 2.), .55, 0, .2); put(12.02, sat(np.sin(PI2 * 32 * y) + .6 * np.sin(PI2 * 48.4 * y + 2 * np.sin(PI2 * .7 * y)), 1.6) * (.5 + .7 * u), .26, 0, .1)
for k in range(6): q = (k / 6 + u * 1.5) % 1; put(12.02, np.sin(PI2 * np.cumsum(55 * 2 ** (q * 4)) / SR) * np.sin(np.pi * q) ** 2 * u ** 1.5, .10, (-.5, .4, -.2, .2, .5, -.4)[k], .5)       # endless rise
put(12.02, noise(L, 700, 6000) * u ** 4, .30, 0, .3)
for i in range(38): at = 12.9 + 4.4 * rng.random() ** .6; d = rng.uniform(.08, .35); put(at, noise(d, 120, rng.uniform(600, 3000)) * env(X(d), .002, d * .3), rng.uniform(.06, .2), rng.uniform(-.9, .9), .5)
put(17.0, noise(.55, 300, 7000) * (X(.55) / .55) ** 4, .5); put(17.55, sat(sub(.6, 170, 26, 6, 1.5), 3.), 1.15); put(17.55, noise(.5, 40, 7000) * env(X(.5), .001, .2), .85, 0, .2)
# blackout: 18 to 19, almost nothing
k = np.interp(t, [0, 17.93, 17.99, 23.99, 24, 25], [1, 1, 0, 0, 1, 1]); buf *= k[:, None]; dry = wet * k[:, None]; wet[:] = 0
for at, pan in ((18.25, -.4), (18.62, .5)): put(at, noise(.05, 1500, 7000) * env(X(.05), .001, .01), .05, pan, .6)
put(18.05, np.sin(PI2 * 41 * X(.95)) * np.sin(np.pi * X(.95) / .95), .05, 0, 0)
# cosmos: chime, wide warm synth, shimmer
put(18.98, sat(sub(2.4, 74, 36, 5, .8), 1.8), .46, 0, .4); [put(19.0 + i * .085, bell(m, 3.2), .085, (-.6, .6, -.3, .3, 0)[i], 1.) for i, m in enumerate((69, 76, 81, 85, 88))]
put(19.0, choir(3.1, (45, 52, 57, 61, 64, 71), .35, .5), .46, 0, 1.); put(21.9, choir(2.06, (42, 54, 57, 61, 66, 69), .25, .05), .46, 0, 1.)
for i in range(26): put(19.4 + rng.random() * 4.3, bell(rng.choice([81, 85, 88, 90, 93, 97]), 1.4), rng.uniform(.010, .026), rng.uniform(-.9, .9), 1.)
# glyph and the little dragon
for i in range(6): put(22.0 + i * .07, bell((73, 76, 81, 85, 88, 93)[i], 1.6), .07, (-.5, .5, -.3, .3, -.1, .1)[i], .9)
put(22.0, sweep(.6, 200, 880) * np.sin(np.pi * X(.6) / .6), .09, 0, .8); put(22.05, noise(.75, 1800, 9000) * np.sin(np.pi * X(.75) / .75) ** 2, .09, -.3, .9)
put(22.75, ring(1.0, 1500), .09, .2, .9); put(23.3, roar(.32, 640, .5), .07, .2, .9); put(23.02, sat(sub(.8, 90, 42, 9, .25), 1.6), .34); put(23.86, noise(.13, 500, 8000) * (X(.13) / .13) ** 3, .24)
# room, then cut clean at the two hard edits
n = int(2.6 * SR); y = np.arange(n) / SR
def room(w, g): out = np.zeros((N, 2)); m = N + n; [out.__setitem__((slice(None), c), np.fft.irfft(np.fft.rfft(w[:, c], m) * np.fft.rfft((lambda ir: ir / np.sqrt((ir ** 2).sum()))(band(np.random.default_rng(c).normal(size=n) * np.exp(-y * 2.2), 90, 6500)), m), m)[:N] * g) for c in (0, 1)]; return out
buf += room(dry, .6) * np.interp(t, [0, 17.93, 17.99, 25], [1, 1, 0, 0])[:, None] + room(wet, .75) * np.interp(t, [0, 23.97, 24.0, 25], [1, 1, 0, 0])[:, None]
buf *= np.interp(t, [0, .01, 23.985, 24, 24.02, 24.99, 25], [1, 1, 1, .2, 1, 1, 1])[:, None]
out = np.tanh(buf * .55); out *= .84 / np.abs(out).max(); assert np.isfinite(out).all()
with wave.open(os.path.join(HERE, 'Celestial Singularity soundtrack.wav'), 'wb') as h: h.setnchannels(2); h.setsampwidth(2); h.setframerate(SR); h.writeframes((out * 32767).astype('<i2').tobytes())
lv = lambda a, b: round(20 * np.log10(np.sqrt((out[int(a * SR):int(b * SR)] ** 2).mean()) + 1e-9), 1)
print({k: lv(*v) for k, v in dict(day=(.2, 1.8), sword=(2.1, 2.8), rain=(3, 4.9), gold=(5, 7), vortex=(8, 10.5), dragon=(10.85, 11.8), hole=(13, 16.5), impact=(17.55, 17.95), blackout=(18.05, 18.9), cosmos=(19, 21.9), glyph=(22, 23.9), day2=(24.1, 24.9)).items()}, 'peak', round(20 * np.log10(np.abs(out).max()), 1), 'join step', np.abs(out[0] - out[-1]).max().round(4))
