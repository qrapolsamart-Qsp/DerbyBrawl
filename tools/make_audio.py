"""Build the phase-2 audio: heavier hit sounds, body falls, crowd roar, and the stage music.

usage: python3 -I tools/make_audio.py <godot/assets> [song ...]   (only those songs, e.g. stage11)
Everything is synthesised here (numpy) from the existing sfx, so it is all original.
Music is written as WAV then encoded to OGG with ffmpeg (assets/music/*.ogg).
"""
import os, subprocess, sys, wave
import numpy as np

SR = 44100
A = sys.argv[1]
rng = np.random.default_rng(7)


def load(name):
    w = wave.open(f"{A}/sfx/{name}.wav")
    x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float32) / 32768
    return x


def save(path, x, sr=SR):
    x = np.clip(x, -1, 1)
    if x.ndim == 1:
        x = x[:, None]
    w = wave.open(path, "wb")
    w.setnchannels(x.shape[1]); w.setsampwidth(2); w.setframerate(sr)
    w.writeframes((x * 32767).astype(np.int16).tobytes())
    w.close()


def t_(dur):
    return np.arange(int(dur * SR)) / SR


def sweep(f0, f1, dur, k=18.0):
    t = t_(dur)
    f = f1 + (f0 - f1) * np.exp(-t * k)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def env(n, a=.002, d=.2):
    t = np.arange(n) / SR
    return np.minimum(t / a, 1) * np.exp(-t / d)


def noise(dur):
    return rng.uniform(-1, 1, int(dur * SR)).astype(np.float32)


def lp(x, cut):
    # one-pole low-pass, applied twice
    a = np.exp(-2 * np.pi * cut / SR)
    for _ in range(2):
        y = np.empty_like(x); s = 0.0
        for i in range(len(x)):
            s = (1 - a) * x[i] + a * s; y[i] = s
        x = y
    return x


def lp_fast(x, cut):
    from scipy.signal import butter, lfilter
    b, a = butter(2, cut / (SR / 2), "low")
    return lfilter(b, a, x).astype(np.float32)


def hp_fast(x, cut):
    from scipy.signal import butter, lfilter
    b, a = butter(2, cut / (SR / 2), "high")
    return lfilter(b, a, x).astype(np.float32)


def bp_fast(x, lo, hi):
    from scipy.signal import butter, lfilter
    b, a = butter(2, [lo / (SR / 2), hi / (SR / 2)], "band")
    return lfilter(b, a, x).astype(np.float32)


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n, np.float32)
    for p in parts:
        out[:len(p)] += p
    return out


def norm(x, peak=.9):
    return x / (np.abs(x).max() + 1e-9) * peak


def sat(x, drive=1.6):
    return np.tanh(x * drive) / np.tanh(drive)


# ---------------------------------------------------------------- sfx
def make_sfx():
    S = f"{A}/sfx"
    for i, src in enumerate(["punch1", "punch2", "punch3"], 1):
        p = load(src)
        thump = sweep(150, 52, .16) * env(int(.16 * SR), .001, .06) * .9
        crack = hp_fast(noise(.03), 2500) * env(int(.03 * SR), .0005, .008) * .5
        save(f"{S}/punch_h{i}.wav", norm(sat(mix(p * .9, thump, crack), 1.8), .95))
    for i, src in enumerate(["heavy1", "heavy2"], 1):
        p = load(src)
        boom = sweep(120, 38, .38, 10) * env(int(.38 * SR), .001, .14)
        save(f"{S}/kd_boom{i}.wav", norm(sat(mix(p, boom * 1.1), 2.0), .97))
    for i in (1, 2):
        body = sweep(95 + i * 10, 40, .22, 14) * env(int(.22 * SR), .001, .07)
        dirt = lp_fast(noise(.18), 900 + i * 300) * env(int(.18 * SR), .001, .05) * 1.4
        slap = hp_fast(noise(.04), 1500) * env(int(.04 * SR), .0005, .012) * .35
        save(f"{S}/fall{i}.wav", norm(sat(mix(body, dirt, slap), 1.5), .9))
    # crowd roar: the crowd bed pushed through a rising/falling swell plus a band of shouting noise
    c = load("crowd")[: int(2.6 * SR)]
    n = len(c)
    t = np.arange(n) / SR
    shape = np.minimum(t / .25, 1) * np.exp(-np.maximum(t - .6, 0) / .7)
    shout = bp_fast(noise(n / SR), 350, 2400)
    shout *= (1 + .35 * np.sin(2 * np.pi * 5.5 * t))  # rumble of many voices
    save(f"{S}/roar.wav", norm(sat((c * 2.2 + shout * .55) * shape, 1.4), .85))


# ---------------------------------------------------------------- music
NOTE = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def kick():
    n = int(.25 * SR)
    return (sweep(160, 45, .25, 30) * env(n, .001, .09) + hp_fast(noise(.01), 3000)[:n].sum() * 0) * 1.0


def snare():
    n = int(.22 * SR)
    tone = sweep(260, 180, .22, 20) * env(n, .001, .05) * .5
    nz = bp_fast(noise(.22), 1200, 7000) * env(n, .001, .09)
    return tone + nz


def hat(open_=False):
    d = .18 if open_ else .05
    n = int(d * SR)
    return hp_fast(noise(d), 7000) * env(n, .0005, d / 3) * .45


def saw(f, dur, detune=0.0):
    t = t_(dur)
    x = 2 * ((f * t) % 1) - 1
    if detune:
        x = .5 * x + .5 * (2 * ((f * (1 + detune) * t) % 1) - 1)
    return x.astype(np.float32)


def pulse(f, dur, w=.25):
    t = t_(dur)
    return np.where((f * t) % 1 < w, 1.0, -1.0).astype(np.float32)


def place(buf, x, at):
    i = int(at * SR)
    if i >= len(buf):
        return
    j = min(len(buf), i + len(x))
    buf[i:j] += x[: j - i]


ONLY = sys.argv[2:]


def control_room(n, beat, bars):
    """The VAR room's own layer: a ticking clock, a radar ping with echoes, and a tape rewind into the loop."""
    x = np.zeros(n, np.float32)
    tick = bp_fast(noise(.03), 2500, 6000) * env(int(.03 * SR), .0005, .006)
    for q in range(bars * 4):
        place(x, tick * (.9 if q % 2 == 0 else .6), q * beat)
    t = t_(.5)
    ping = (np.sin(2 * np.pi * hz(85) * t) + .4 * np.sin(2 * np.pi * hz(97) * t)) * env(len(t), .002, .12)
    for b in range(0, bars, 2):
        for k, g in enumerate([.5, .25, .12]):
            place(x, ping * g, (b * 4 + 3 + k * .75) * beat)
    d = 2 * beat
    t = t_(d)
    f = 300 * 2 ** (t / d * 3) * (1 + .06 * np.sin(2 * np.pi * 14 * t))  # chirps faster and higher, like a tape spooling back
    place(x, np.sin(2 * np.pi * np.cumsum(f) / SR) * (t / d) * .28, (bars * 4 - 2) * beat)
    return x


def song(name, bpm, root, prog, lead, bars=8, drive=1.0, boss=False, layer=None):
    """prog: chord roots (semitones from root) one per bar; lead: list of (bar, beat, semis, beats)."""
    if ONLY and name not in ONLY:
        return
    beat = 60.0 / bpm
    dur = bars * 4 * beat
    n = int(dur * SR) + SR  # tail, trimmed after so the loop is exact
    drums = np.zeros(n, np.float32); bass = np.zeros(n, np.float32)
    gtr = np.zeros(n, np.float32); ld = np.zeros(n, np.float32); arp = np.zeros(n, np.float32)
    K, Sn, H, HO = kick(), snare(), hat(), hat(True)
    base = 12 * 3 + NOTE[root]  # bass octave
    for b in range(bars):
        r = prog[b % len(prog)]
        for q in range(8):  # eighth notes
            at = (b * 4 + q / 2) * beat
            # drums: rock beat, boss gets double kicks
            if q in (0, 3, 4) or (boss and q in (1, 5, 6)):
                place(drums, K, at)
            if q in (2, 6):
                place(drums, Sn * 1.1, at)
            place(drums, (HO if q == 7 else H) * (1.0 if q % 2 == 0 else .7), at)
            # bass: driving eighths on the root, octave jump on the last
            m = base + r + (12 if q == 7 else 0)
            nl = beat / 2 * .9
            place(bass, lp_fast(saw(hz(m), nl), 900) * env(int(nl * SR), .003, .25), at)
            # power-chord chug (root + fifth), palm-muted
            ch = sum(saw(hz(m + 12 + iv), nl * .8, .006) for iv in (0, 7, 12)) / 3
            place(gtr, lp_fast(sat(ch * 2.5, 3.0), 2400) * env(int(nl * .8 * SR), .002, .09), at)
        # arpeggio, sixteenth notes, chord tones
        tones = [0, 3, 7, 12] if not boss else [0, 1, 7, 12]
        for s in range(16):
            at = (b * 4 + s / 4) * beat
            m = base + 24 + r + tones[s % 4]
            nl = beat / 4 * .8
            place(arp, pulse(hz(m), nl, .125) * env(int(nl * SR), .001, .05) * .35, at)
    for (b, bt, semi, beats) in lead:
        at = (b * 4 + bt) * beat
        nl = beats * beat * .95
        m = base + 24 + semi
        tone = pulse(hz(m), nl, .5) * .6 + saw(hz(m), nl, .004) * .4
        vib = 1 + .004 * np.sin(2 * np.pi * 5.5 * t_(nl))
        tone = tone * vib
        place(ld, lp_fast(tone, 3200) * env(int(nl * SR), .01, max(.3, nl)), at)
    out = (drums * .9 + bass * .75 + gtr * .38 * drive + arp * .3 + ld * .42)
    if layer:
        out += layer(n, beat, bars) * .5
    L = int(dur * SR)
    tail = out[L:L + SR]
    out = out[:L]
    out[:len(tail)] += tail  # wrap the tail into the start so the loop is seamless
    out = norm(sat(out * 1.2, 1.3), .89)
    # slight stereo: arp/lead width by delaying the right channel a touch
    R = np.roll(out, int(.012 * SR)) * .5 + out * .5
    st = np.stack([out, R], 1)
    wav = f"/tmp/{name}.wav"
    save(wav, st)
    os.makedirs(f"{A}/music", exist_ok=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4",
                    f"{A}/music/{name}.ogg"], check=True)
    print(name, round(dur, 1), "s")


def melody(phr):
    """phr: string like '0:0:0:1 0:1:3:1 ...' bar:beat:semis:beats."""
    out = []
    for tok in phr.split():
        b, bt, s, l = tok.split(":")
        out.append((int(b), float(bt), int(s), float(l)))
    return out


def make_music():
    # stage 1: rainy home ground, E minor, steady rock
    song("stage1", 132, "E", [0, 0, 8, 10, 0, 0, 3, 10], melody(
        "0:0:7:1.5 0:1.5:10:.5 0:2:12:2 1:0:10:1 1:1:7:1 1:2:3:2 2:0:8:1.5 2:1.5:7:.5 2:2:3:2 3:0:5:4 "
        "4:0:7:1.5 4:1.5:10:.5 4:2:15:2 5:0:14:1 5:1:12:1 5:2:10:2 6:0:15:2 6:2:14:1 6:3:12:1 7:0:10:4"))
    # stage 2: the Kop, A minor, faster, chant-like lead
    song("stage2", 140, "A", [0, 5, 3, 10, 0, 5, 7, 7], melody(
        "0:0:12:1 0:1:12:1 0:2:15:2 1:0:17:1 1:1:15:1 1:2:12:2 2:0:15:1 2:1:15:1 2:2:19:2 3:0:17:4 "
        "4:0:12:1 4:1:12:1 4:2:15:2 5:0:17:1 5:1:19:1 5:2:20:2 6:0:19:2 6:2:17:2 7:0:19:4"))
    # stage 3: marble halls, D minor, grander
    song("stage3", 128, "D", [0, 8, 5, 7, 0, 8, 10, 7], melody(
        "0:0:12:2 0:2:15:1 0:3:17:1 1:0:20:2 1:2:19:2 2:0:17:2 2:2:15:1 2:3:12:1 3:0:14:4 "
        "4:0:12:2 4:2:15:1 4:3:17:1 5:0:20:2 5:2:22:2 6:0:24:2 6:2:22:1 6:3:20:1 7:0:19:4"))
    # stage 4: west London night, G minor, driving
    song("stage4", 136, "G", [0, 0, 3, 5, 0, 0, 8, 7], melody(
        "0:0:7:1 0:1:10:1 0:2:12:1 0:3:10:1 1:0:7:2 1:2:5:2 2:0:3:1 2:1:5:1 2:2:7:2 3:0:10:4 "
        "4:0:12:1 4:1:15:1 4:2:17:1 4:3:15:1 5:0:12:2 5:2:10:2 6:0:8:1 6:1:10:1 6:2:12:2 7:0:14:4"))
    # stage 5 (Newcastle): coal and iron, F minor, heavy and slow-marching
    song("stage5", 126, "F", [0, 0, 8, 7, 0, 3, 10, 7], melody(
        "0:0:0:1 0:1:7:1 0:2:12:2 1:0:10:1 1:1:12:1 1:2:7:2 2:0:8:2 2:2:12:1 2:3:15:1 3:0:14:4 "
        "4:0:12:1 4:1:15:1 4:2:19:2 5:0:15:1 5:1:19:1 5:2:22:2 6:0:17:2 6:2:14:1 6:3:17:1 7:0:19:4"), drive=1.2)
    # stage 6 (Villa): the villain's mansion, E minor, sneaking up in half steps
    song("stage6", 132, "E", [0, 0, 1, 0, 8, 7, 1, 7], melody(
        "0:0:12:1 0:1:11:1 0:2:12:1 0:3:15:1 1:0:19:2 1:2:18:2 2:0:13:1 2:1:12:1 2:2:13:1 2:3:17:1 3:0:12:3 3:3:7:1 "
        "4:0:20:1 4:1:19:1 4:2:15:2 5:0:19:1 5:1:18:1 5:2:14:2 6:0:13:1 6:1:17:1 6:2:20:2 7:0:19:4"), drive=1.1)
    # stage 7 (Everton): the sweet factory, D, bouncy
    song("stage7", 144, "D", [0, 5, 0, 7, 9, 5, 7, 0], melody(
        "0:0:12:.5 0:.5:16:.5 0:1:19:1 0:2:16:1 0:3:12:1 1:0:17:.5 1:.5:21:.5 1:1:24:1 1:2:21:2 2:0:19:1 2:1:16:1 2:2:12:1 2:3:16:1 3:0:14:2 3:2:19:2 "
        "4:0:21:1 4:1:16:1 4:2:12:2 5:0:21:.5 5:.5:19:.5 5:1:17:1 5:2:21:2 6:0:19:1 6:1:23:1 6:2:26:2 7:0:24:4"))
    # stage 8 (Sunderland): the black cats' cave, B minor, sneaking low notes that pounce
    song("stage8", 138, "B", [0, 0, 5, 1, 0, 8, 7, 7], melody(
        "0:0:12:.5 0:1:12:.5 0:1.5:15:.5 0:2:18:2 1:0:17:1 1:1:15:1 1:2:12:2 2:0:17:.5 2:1:17:.5 2:1.5:20:.5 2:2:24:2 3:0:13:1 3:1:17:1 3:2:13:2 "
        "4:0:24:1 4:1:23:1 4:2:19:2 5:0:20:1 5:1:19:1 5:2:15:2 6:0:14:1 6:1:19:1 6:2:23:2 7:0:19:4"), drive=1.1)
    # stage 9 (Spurs): the golden rooster's ring, A minor, a fighting march with crowing leaps
    song("stage9", 150, "A", [0, 0, 8, 10, 0, 5, 7, 7], melody(
        "0:0:12:.5 0:.5:12:.5 0:1:19:1 0:2:24:1 0:3:19:1 1:0:15:1 1:1:14:1 1:2:12:2 2:0:8:.5 2:.5:12:.5 2:1:15:1 2:2:20:2 3:0:19:1 3:1:17:1 3:2:14:2 "
        "4:0:12:.5 4:.5:12:.5 4:1:19:1 4:2:24:1 4:3:27:1 5:0:26:1 5:1:24:1 5:2:20:2 6:0:19:1 6:1:23:1 6:2:26:1 6:3:23:1 7:0:19:4"), drive=1.1)
    # stage 10 (City): the golden ship above the clouds, G major, wide and proud
    song("stage10", 138, "G", [0, 7, 9, 5, 0, 7, 5, 7], melody(
        "0:0:12:1.5 0:1.5:16:.5 0:2:19:2 1:0:23:1 1:1:21:1 1:2:19:2 2:0:21:1.5 2:1.5:19:.5 2:2:16:2 3:0:17:1 3:1:21:1 3:2:24:2 "
        "4:0:24:1.5 4:1.5:23:.5 4:2:19:2 5:0:23:1 5:1:26:1 5:2:23:2 6:0:24:1 6:1:21:1 6:2:17:2 7:0:19:4"))
    # stage 11 (the VAR room): C sharp minor, a cold machine that keeps checking, sixteen bars for the one long room
    song("stage11", 134, "C#", [0, 0, 1, 0, 8, 6, 1, 7], melody(
        "0:0:12:.5 0:1:12:.5 0:2:18:1.5 1:0:12:.5 1:1:12:.5 1:2:19:1.5 2:0:13:.5 2:1:13:.5 2:2:20:1.5 3:0:19:1 3:1:18:1 3:2:12:2 "
        "4:0:15:1 4:1:20:1 4:2:24:2 5:0:18:1 5:1:22:1 5:2:21:2 6:0:20:1 6:1:17:1 6:2:13:2 7:0:14:2 7:2:19:2 "
        "8:0:24:1 8:1:19:1 8:2:27:1.5 8:3.5:26:.5 9:0:24:2 9:2:18:2 10:0:25:1 10:1:20:1 10:2:29:2 11:0:27:1 11:1:24:1 11:2:19:2 "
        "12:0:20:1 12:1:24:1 12:2:27:2 13:0:30:1 13:1:27:1 13:2:22:2 14:0:25:1 14:1:29:1 14:2:32:2 15:0:31:2"), bars=16, drive=1.1, layer=control_room)
    # boss: C minor, fast, double kick, half-step menace
    song("boss", 156, "C", [0, 1, 0, 1, 8, 7, 1, 7], melody(
        "0:0:12:.5 0:.5:13:.5 0:1:12:1 0:2:19:2 1:0:18:1 1:1:13:1 1:2:12:2 2:0:12:.5 2:.5:13:.5 2:1:12:1 2:2:20:2 "
        "3:0:19:2 3:2:13:2 4:0:20:1 4:1:19:1 4:2:15:2 5:0:19:2 5:2:14:2 6:0:13:1 6:1:12:1 6:2:24:2 7:0:23:4"), drive=1.3, boss=True)


if __name__ == "__main__":
    if not ONLY:
        make_sfx()
    make_music()
