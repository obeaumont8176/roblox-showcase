# Original soundtrack: soft pad, plucked koto-style strings in a pentatonic scale, a low flute line, small bells, and the sound of falling water.
import numpy as np, wave, os
SR = 48000; END = 27.5; N = int(END * SR); t = np.arange(N) / SR; rng = np.random.default_rng(8); L = np.zeros(N); R = np.zeros(N); midi = lambda m: 440 * 2 ** ((m - 69) / 12)
def put(at, s, g=1., pan=0.):
    i = int(at * SR); s = s[:max(0, N - i)]; L[i:i + len(s)] += s * g * min(1, 1 - pan); R[i:i + len(s)] += s * g * min(1, 1 + pan)
def band(x, lo, hi): F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(F / np.sqrt(1 + (lo / np.maximum(f, 1)) ** 4) / np.sqrt(1 + (f / hi) ** 4), len(x))
def pluck(m, d=2.6):
    x = np.arange(int(d * SR)) / SR; f = midi(m) * (1 + .004 * np.exp(-x * 30)); p = 2 * np.pi * np.cumsum(f) / SR
    return sum(np.sin(k * p * (1 + .0004 * k * k)) * np.exp(-x * (1.3 + .9 * k)) / k ** 1.15 * abs(np.sin(k * .42)) for k in range(1, 12)) * np.minimum(1, x / .002)
def flute(m, d):
    x = np.arange(int(d * SR)) / SR; f = midi(m) * (1 + .006 * np.sin(2 * np.pi * 4.8 * x) * np.clip(x - .35, 0, 1)); p = 2 * np.pi * np.cumsum(f) / SR; br = band(rng.normal(size=len(x)), 900, 4000)
    return (np.sin(p) + .28 * np.sin(2 * p) + .08 * np.sin(3 * p) + br * .10) * np.minimum(1, x / .16) * np.minimum(1, (d - x) / .4)
def bell(m): x = np.arange(int(3 * SR)) / SR; return sum(np.sin(2 * np.pi * midi(m) * k * x) * np.exp(-x * (1.2 + k)) / k for k in (1, 2.76, 5.4)) * np.minimum(1, x / .002)
BAR = 60 / 72 * 4                                    # 72 beats a minute
for b, ch in enumerate(((50, 57, 62, 66), (47, 54, 59, 62), (43, 50, 59, 62), (45, 52, 57, 64), (50, 57, 62, 66), (47, 54, 62, 66), (43, 55, 59, 64), (45, 52, 57, 64), (50, 57, 62, 66))):
    x = np.arange(int((BAR + 1.6) * SR)) / SR; e = np.minimum(1, x / 1.2) * np.clip((BAR + 1.6 - x) / 1.6, 0, 1)
    for i, m in enumerate(ch): put(b * BAR, sum(np.sin(2 * np.pi * midi(m) * (1 + d) * x + i + d * 900) + .25 * np.sin(4 * np.pi * midi(m) * (1 + d) * x) for d in (-.002, .0015)) * e, .030, (-.35, .35, -.15, .2)[i])
    put(b * BAR, np.sin(2 * np.pi * midi(ch[0] - 12) * x) * e, .07)
scale = (62, 64, 66, 69, 71, 74, 76, 78, 81, 83); walk = 4; beat = 60 / 72 / 2
for i in range(int(END / beat) - 3):
    if i % 8 in (3, 6) and rng.random() < .6: continue
    walk = int(np.clip(walk + rng.choice((-2, -1, 1, 2)), 0, 9)); g = .13 * (1.25 if i % 8 == 0 else 1); put(i * beat + abs(rng.normal(0, .006)), pluck(scale[walk]), g, .3 * np.sin(i))
    if i % 8 == 0: put(i * beat + .02, pluck(scale[max(0, walk - 4)] - 12), .12, -.2)
for at, m, d in ((3.4, 78, 1.9), (5.2, 76, .9), (6.0, 74, 2.6), (10.0, 81, 1.7), (11.7, 78, .9), (12.6, 76, 2.8), (17.0, 74, 1.5), (18.5, 76, .9), (19.3, 78, 3.0), (23.4, 81, 1.2), (24.4, 78, 2.6)): put(at, flute(m, d), .055, .15)
for at, m in ((0, 86), (12.0, 90), (14.73, 88), (17.23, 86), (19.83, 90), (22.23, 88), (24.73, 93)): put(at, bell(m), .05, -.25)      # one on every camera change
def verb(x): n = int(2.4 * SR); ir = band(rng.normal(size=n) * np.exp(-np.arange(n) / SR * 2.6), 200, 6000); m = len(x) + n; w = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)[:len(x)]; return w / np.abs(w).max() * np.abs(x).max()
L, R = L + .32 * verb(L), R + .32 * verb(R)
near = np.interp(t, [0, 1, 5, 7, 11.9, 12.1, 17.1, 17.4, 19.7, 20, 27.5], [.7, 1, .5, .5, .9, .35, .35, 2.2, 2.2, .7, .8])      # the falls are louder in their close-up
for ch, s in ((L, 1), (R, 2)): w = band(np.random.default_rng(s).normal(size=N), 350, 5200); ch += w / np.abs(w).max() * near * .055
f = np.minimum(1, t / .25) * np.minimum(1, (END - t) / 1.3); A = np.stack([L * f, R * f], 1); A *= .8 / np.abs(A).max()
with wave.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'soundtrack.wav'), 'wb') as h: h.setnchannels(2); h.setsampwidth(2); h.setframerate(SR); h.writeframes((A * 32767).astype('<i2').tobytes())
print('soundtrack', END, 's, silent stretches:', int((np.abs(A).max(1).reshape(-1, SR // 2).max(1) < .01).sum()))
