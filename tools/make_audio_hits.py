"""Hit sounds, take 2: meatier punches and the sounds for thrown objects.

usage: python3 -I tools/make_audio_hits.py <godot/assets>
Writes sfx/punch_l1-2, punch_h1-3 (replacing phase-2 ones), clang1-2 (metal), clack1-2 (plastic),
knock1-2 (wood), crash1-2 (object breaks), throw1 (heavy whoosh), pick1 (lift something).
All synthesised with numpy/scipy, so original.
"""
import sys, wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
A = sys.argv[1]
rng = np.random.default_rng(11)


def save(name, x, peak=.9):
    x = x / (np.abs(x).max() + 1e-9) * peak
    # tiny fade out to avoid clicks
    n = min(len(x), 200)
    x[-n:] *= np.linspace(1, 0, n)
    w = wave.open(f"{A}/sfx/{name}.wav", "wb")
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes()); w.close()


def T(d):
    return np.arange(int(d * SR)) / SR


def noise(d):
    return rng.uniform(-1, 1, int(d * SR))


def bp(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, hi], "band", fs=SR, output="sos"), x)


def lp(x, f, order=2):
    return sosfilt(butter(order, f, "low", fs=SR, output="sos"), x)


def hp(x, f, order=2):
    return sosfilt(butter(order, f, "high", fs=SR, output="sos"), x)


def sweep(f0, f1, d, k):
    t = T(d)
    f = f1 + (f0 - f1) * np.exp(-t * k)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def fit(x, n):
    y = np.zeros(n); y[:min(n, len(x))] = x[:n]; return y


def room(x, amt=.18):
    # a couple of short echoes: a small concrete space
    y = x.copy()
    for dl, g in ((.023, .5), (.041, .35), (.067, .22), (.097, .12)):
        k = int(dl * SR)
        y[k:] += x[:-k] * g * amt / .5
    return y


def punch(dur, body_f0, body_f1, body_d, slap_f, slap_d, crunch, seed_shift):
    global rng
    rng = np.random.default_rng(100 + seed_shift)
    n = int(dur * SR)
    t = T(dur)
    click = fit(hp(noise(.004), 2500) * np.linspace(1, 0, int(.004 * SR)), n) * .7
    slap = bp(noise(dur), slap_f * .6, slap_f * 1.6) * np.exp(-t / slap_d) * 1.1
    body = sweep(body_f0, body_f1, dur, 30) * np.exp(-t / body_d) * 1.3
    mid = sweep(body_f0 * 2.2, body_f1 * 2, dur, 45) * np.exp(-t / (body_d * .45)) * .5
    x = click + slap + body + mid
    if crunch:
        cr = lp(noise(dur), 1400) * np.exp(-t / .05) * crunch
        x += cr
    x = np.tanh(x * 2.2)  # a little grit
    return room(x, .12)


save("punch_l1", punch(.22, 190, 75, .055, 1700, .018, 0, 1), .8)
save("punch_l2", punch(.22, 210, 85, .05, 2100, .015, 0, 2), .8)
save("punch_h1", punch(.42, 160, 50, .11, 1500, .03, .7, 3))
save("punch_h2", punch(.42, 140, 46, .13, 1300, .028, .9, 4))
save("punch_h3", punch(.45, 175, 55, .12, 1800, .032, .6, 5))


def modal(freqs, decays, dur, amps, strike_noise=.3, seed=0):
    global rng
    rng = np.random.default_rng(200 + seed)
    t = T(dur)
    x = np.zeros(len(t))
    for f, d, a in zip(freqs, decays, amps):
        x += a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t / d)
    x += hp(noise(dur), 1500) * np.exp(-t / .006) * strike_noise
    return x


# metal bin / pipe: inharmonic ringing
save("clang1", room(modal([523, 1187, 1964, 2870, 3911], [.35, .25, .18, .12, .08], .8, [1, .7, .5, .35, .2], .5, 1), .15), .75)
save("clang2", room(modal([611, 1402, 2230, 3305], [.3, .22, .15, .09], .7, [1, .6, .45, .3], .5, 2), .15), .75)
# plastic chair / cone: short hollow bonk
def plastic(f, seed):
    t = T(.25)
    x = modal([f, f * 2.3, f * 3.9], [.05, .03, .02], .25, [1, .5, .25], .6, seed)
    x += sweep(f * .6, f * .45, .25, 40) * np.exp(-t / .03) * .6
    return room(np.tanh(x * 1.5), .1)
save("clack1", plastic(380, 3), .75)
save("clack2", plastic(450, 4), .75)
# wood crate: dull knock
def wood(f, seed):
    t = T(.3)
    x = modal([f, f * 2.6, f * 4.1], [.06, .035, .02], .3, [1, .4, .2], .4, seed)
    x += lp(noise(.3), 900) * np.exp(-t / .025) * .8
    return room(x, .12)
save("knock1", wood(210, 5), .8)
save("knock2", wood(260, 6), .8)
# break: burst + scattered debris clicks
def crash(seed):
    global rng
    rng = np.random.default_rng(300 + seed)
    t = T(.7)
    x = lp(noise(.7), 3000) * np.exp(-t / .09) * 1.2
    x += sweep(120, 45, .7, 20) * np.exp(-t / .08)
    for i in range(14):
        at = rng.uniform(.04, .5)
        k = int(at * SR)
        d = modal([rng.uniform(900, 3500)], [rng.uniform(.01, .03)], .06, [rng.uniform(.2, .5)], .4, seed * 50 + i)
        x[k:k + len(d)] += d[:len(x) - k] * np.exp(-at * 3)
    return room(np.tanh(x * 1.3), .15)
save("crash1", crash(1), .85)
save("crash2", crash(2), .85)
# heavy throw whoosh: filtered noise with a rising-falling band
t = T(.4)
nz = noise(.4)
env = np.sin(np.pi * np.clip(t / .4, 0, 1)) ** 1.5
x = bp(nz, 300, 1400) * env + bp(nz, 1400, 3000) * env * .3
save("throw1", x, .7)
# lift: cloth swish + small grunt of effort (low hum)
t = T(.3)
x = bp(noise(.3), 800, 2500) * np.exp(-((t - .08) / .05) ** 2) * .8
x += np.sin(2 * np.pi * 140 * t) * np.exp(-((t - .12) / .06) ** 2) * .4 * (1 + .3 * np.sin(2 * np.pi * 30 * t))
save("pick1", x, .6)
print("ok")
