# Original sound for both cuts, made entirely from maths (no samples).   python make_audio.py
import numpy as np, wave, os
SR = 48000; HERE = os.path.dirname(os.path.abspath(__file__))
def make(name, end, hit, det, elec, passes, after):
    N = int(end * SR); t = np.arange(N) / SR; rng = np.random.default_rng(3); buf = np.zeros((N, 2)); wet = np.zeros((N, 2))
    def put(at, s, g=1., pan=0., send=.3):
        i = int(at * SR); s = s[max(0, -i):]; i = max(i, 0); s = s[:max(0, N - i)]; st = np.stack([s * min(1, 1 - pan), s * min(1, 1 + pan)], 1) * g; buf[i:i + len(s)] += st; wet[i:i + len(s)] += st * send
    def band(x, lo, hi, o=2): F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(F / np.sqrt(1 + (lo / np.maximum(f, .5)) ** (2 * o)) / np.sqrt(1 + (f / hi) ** (2 * o)), len(x))
    def noise(d, lo, hi, o=2): x = band(rng.normal(size=int(d * SR)), lo, hi, o); return x / (np.abs(x).max() + 1e-9)
    X = lambda d: np.arange(int(d * SR)) / SR
    env = lambda x, a, d: np.minimum(1, x / a) * np.exp(-np.maximum(x - a, 0) / d)
    def sub(d, f0, f1, k, dec): x = X(d); f = f1 + (f0 - f1) * np.exp(-x * k); return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(x, .004, dec)
    sat = lambda x, k: np.tanh(x * k) / np.tanh(k)
    # space: a deep bed that never quite sits still
    fade = np.interp(t, [0, 1.2, hit - 1, det - .3, det - .05, det + 5, after, end], [0, 1, 1.1, 1.2, 0, 0, .9, .9])
    for f, g, w in ((36.7, .22, .07), (55, .16, .11), (73.4, .09, .17), (110.2, .035, .23)): buf[:, 0] += np.sin(2 * np.pi * f * t + 2 * np.sin(2 * np.pi * w * t)) * g * fade; buf[:, 1] += np.sin(2 * np.pi * f * 1.004 * t + 2 * np.cos(2 * np.pi * w * t)) * g * fade
    for c in (0, 1): a = band(rng.normal(size=N), 90, 420); buf[:, c] += a / np.abs(a).max() * .16 * fade * (1 + .4 * np.sin(2 * np.pi * (.13 + .03 * c) * t)); a = band(rng.normal(size=N), 2500, 9000); buf[:, c] += a / np.abs(a).max() * .010 * fade
    # tension: rising tones, faster and faster low pulses, air being pulled in
    L = hit - elec; x = X(L); u = x / L
    for k in range(5): f = 48 * 2 ** (k * .5 + u * 1.25); put(elec, np.sin(2 * np.pi * np.cumsum(f) / SR) * u ** 2 * np.sin(np.pi * np.clip((k + u) / 5, 0, 1)), .085, (-.4, .3, 0, .4, -.3)[k], .5)
    s = noise(L, 60, 900) * u ** 2.2; put(elec, s, .34, 0, .4); s = noise(L, 1500, 7000) * u ** 4; put(elec, s, .10, 0, .5)
    p, gap = elec - 3.2, 1.15
    while p < hit - .15: put(p, sat(sub(.9, 92, 40, 16, .20), 1.6), .30 + .28 * np.clip((p - elec) / L, 0, 1)); p += gap; gap = max(.20, gap * .88)
    # electricity
    p = elec + .2
    while p < hit + 1.6:
        k = np.clip((p - elec) / L, 0, 1); d = rng.uniform(.05, .28); y = X(d); gate = (np.interp(y, np.linspace(0, d, 40), rng.random(40)) > .45) * 1.; hum = np.sign(np.sin(2 * np.pi * rng.choice([88, 118, 176]) * y + 6 * np.sin(2 * np.pi * 31 * y)))
        put(p, (noise(d, 1600, 11000) * gate + band(hum, 300, 5000) * .35 * gate) * env(y, .002, d * .45), (.10 + .20 * k) * rng.uniform(.5, 1), rng.uniform(-.8, .8), .5); p += rng.exponential(.42 - .30 * k) + .03
    # contact: two crusts meeting, then grinding that swells
    put(hit, sat(sub(3, 120, 31, 7, .8), 2.4), .85, 0, .4); put(hit, noise(1.6, 40, 1700) * env(X(1.6), .004, .28), .75, 0, .6); put(hit, noise(.25, 1500, 9000) * env(X(.25), .001, .05), .35, 0, .6)
    G = det - hit; y = X(G); g = noise(G, 28, 260, 3) * (1 + .8 * noise(G, 5, 14)); put(hit, sat(g * (y / G) ** .8, 2.2) * (1 - np.clip((y - G + .16) / .14, 0, 1)), .60, 0, .2)
    for _ in range(int(26 * G)): a = rng.random() ** .7 * (G - .3); d = rng.uniform(.06, .3); put(hit + a, noise(d, 120, rng.uniform(700, 3500)) * env(X(d), .002, d * .3), rng.uniform(.12, .34), rng.uniform(-.8, .8), .4)
    y = X(1.1); put(det - 1.15, noise(1.1, 300, 5000) * (y / 1.1) ** 5, .42, 0, .1)                   # everything drawn inward, then a breath of silence
    # detonation, layer by layer
    put(det, noise(.05, 900, 14000) * env(X(.05), .0006, .012), .9, 0, .5); put(det, sat(sub(7, 150, 25, 5, 2.1), 3.), 1.15, 0, .15); put(det + .01, sat(sub(4, 66, 38, 2, 1.2), 2.), .5, 0, .2)
    y = X(6); put(det, sat(noise(6, 30, 900) * env(y, .006, .8) * 1.6, 2.), 1.0, 0, .5); put(det, noise(6, 500, 5200) * env(y, .004, .42), .55, 0, .7)
    for c, q in ((-.7, 5), (.7, 6)): put(det + .05, band(rng.normal(size=len(y)), 24, 150) * 3 * env(y, .10, 1.9), .55, c, .2)
    put(det + .55, sat(sub(3, 74, 28, 5, .9), 2.), .60, 0, .4); y = X(2.6); put(det + .30, noise(2.6, 160, 2600) * np.exp(-((y - .55) / .38) ** 2), .50, 0, .5)      # the shock front goes past
    for i in range(46): a = .5 + rng.exponential(1.9); d = rng.uniform(.10, .7); put(det + a, noise(d, 60, rng.uniform(300, 2400)) * env(X(d), .003, d * .3), .30 * np.exp(-a * .28) * rng.uniform(.4, 1), rng.uniform(-.9, .9), .8)
    for a, pan in passes: d = 1.3; y = X(d); s = noise(d, 90, 1300) * np.exp(-((y - .6) / .20) ** 2); w = np.interp(y, [0, d], [-pan, pan]); i = int(a * SR); m = min(len(s), N - i); buf[i:i + m] += np.stack([s * (1 - w), s * (1 + w)], 1)[:m] * .26
    # aftermath: open, quiet, a little warm
    y = X(end - after + 1.5); e = np.clip(y / 3.0, 0, 1) ** 1.5
    for m, g in ((38, .11), (45, .09), (50, .07), (57, .05), (62, .035), (69, .022)): f = 440 * 2 ** ((m - 69) / 12); put(after - 1.5, sum(np.sin(2 * np.pi * f * (1 + q) * y + q * 1e4 + m) for q in (-.0021, 0, .0017)) / 3 * e * (1 + .25 * np.sin(2 * np.pi * .19 * y + m)), g * 1.5, (m % 5 - 2) * .2, .7)
    for i in range(int((end - after) * 2.2)): f = 440 * 2 ** ((rng.choice([86, 93, 98, 81]) - 69) / 12); z = X(2.); put(after + rng.random() * (end - after - .5), np.sin(2 * np.pi * f * z) * env(z, .02, .5), .010, rng.uniform(-.9, .9), 1.)
    n = int(4.5 * SR); y = np.arange(n) / SR; m = N + n
    for c in (0, 1): ir = band(rng.normal(size=n) * np.exp(-y * 1.35), 60, 4200); ir /= np.sqrt((ir ** 2).sum()); buf[:, c] += np.fft.irfft(np.fft.rfft(wet[:, c], m) * np.fft.rfft(ir, m), m)[:N] * .85
    buf *= (np.minimum(1, t / .4) * np.minimum(1, (end - t) / 1.6))[:, None]; quiet = np.interp(t, [0, det - .02, det, det + 3, end], [1.15, 1.15, 1, 1, 1.5])[:, None]
    out = np.tanh(buf * quiet * .95); out *= .89 / np.abs(out).max(); assert np.isfinite(out).all()
    with wave.open(os.path.join(HERE, name), 'wb') as h: h.setnchannels(2); h.setsampwidth(2); h.setframerate(SR); h.writeframes((out * 32767).astype('<i2').tobytes())
    lv = lambda a, b: 20 * np.log10(np.sqrt((out[int(a * SR):int(b * SR)] ** 2).mean()) + 1e-9)
    print(name, end, 's | before', round(lv(1, elec), 1), 'tension', round(lv(hit - 2, hit), 1), 'grind', round(lv(hit, det - .2), 1), 'breath', round(lv(det - .05, det - .005), 1), 'blast', round(lv(det, det + 1), 1), 'after', round(lv(after + 1, end - 2), 1), 'dB; peak at', round(np.abs(out).max(1).argmax() / SR, 2), 'blast at', det)
make('soundtrack wide.wav', 49.8, 27.4, 30.304, 19.2, [(38.4, 1), (39.7, -1), (41.0, 1)], 42.4)
make('soundtrack tall.wav', 31.6, 13.2, 15.928, 6.8, [(23.3, 1), (24.6, -1), (25.4, 1)], 26.4)
