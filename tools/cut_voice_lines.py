"""Cut OiL's recording of the minions' lines into one clip per script line.

usage: python3 -I tools/cut_voice_lines.py <recording.m4a> <godot/assets/sfx/vo> [set ...]

Needs ffmpeg and numpy. The times below are listed per recording and picked by the file's name; line numbers
are those of the voice script (set.line). STYLE picks how each line is tuned; anything not listed is "cheeky",
and the hero's answers (sets 8 and 10, cut from the game again: they came too long after the tease; set 11 is what he shouts while stomping) are "hero".
"""
import os
import subprocess
import sys
import wave

import numpy as np

SR = 44100
OUT = 32000
CUTS = {
    "My recording 3": {
        "1.1": (2.3, 3.5), "1.2": (4.3, 7.3), "1.3": (8.0, 10.5), "1.4": (11.0, 13.4), "1.5": (14.4, 15.9),
        "1.6": (16.4, 18.5), "1.7": (19.5, 21.2), "1.8": (22.3, 25.5),
        "2.1": (26.7, 27.8), "2.2": (28.4, 29.9), "2.3": (30.4, 31.8), "2.4": (32.6, 35.3), "2.5": (36.0, 37.05),
        "2.6": (37.5, 38.4),
        "3.1": (39.8, 41.2), "3.2": (41.9, 43.1), "3.3": (43.6, 44.7), "3.4": (45.8, 47.6), "3.5": (48.1, 49.5),
        "3.6": (50.3, 52.6),
        "4.1": (54.3, 55.6), "4.2": (56.6, 58.4), "4.3": (59.4, 60.8), "4.4": (61.8, 62.9), "4.5": (64.3, 65.6),
        "4.6": (66.8, 68.6), "4.7": (69.3, 70.9), "4.8": (72.0, 73.5), "4.9": (74.6, 75.7), "4.10": (76.9, 77.6),
        "4.11": (78.6, 79.5), "4.12": (80.8, 82.6),
        "5.1": (84.2, 86.4), "5.2": (87.7, 88.9), "5.3": (90.3, 91.7), "5.4": (92.4, 94.6), "5.5": (95.7, 97.8),
        "5.6": (98.7, 100.3),
        "6.1": (101.4, 104.2), "6.2": (105.1, 106.5), "6.3": (107.4, 109.1), "6.4": (109.8, 110.7),
        "6.5": (111.7, 112.8),
        "7.1": (113.9, 115.4), "7.2": (116.1, 117.9), "7.3": (118.4, 120.3), "7.4": (121.5, 123.1),
        "7.5": (123.8, 125.6), "7.6": (126.4, 127.5), "7.7": (128.3, 130.0),
    },
    "My recording 4": {
        "8.1": (4.6, 6.1), "8.2": (12.1, 14.65), "8.3": (22.3, 24.9), "8.4": (30.4, 32.1),
        "8.5": (38.45, 40.45), "8.6": (44.4, 46.7), "8.7": (51.0, 53.55), "8.8": (57.8, 60.4),
        "8.9": (63.75, 64.85), "8.10": (68.1, 70.2), "8.11": (73.85, 76.25), "8.12": (78.2, 79.7),
        "8.13": (82.9, 84.75), "8.14": (87.8, 89.5), "8.15": (93.4, 95.6), "8.16": (99.0, 100.15),
        "8.17": (103.05, 105.45), "8.18": (109.1, 110.55), "8.19": (115.7, 118.1), "8.20": (122.7, 124.8),
        "8.21": (127.85, 128.8), "8.22": (129.5, 131.65),
        # set 11: short cries for the stomp, words lifted out of the answers (see also recording 5)
        "11.4": (69.86, 70.17), "11.5": (59.92, 60.37), "11.6": (105.09, 105.42), "11.7": (58.93, 59.33),
        "11.8": (4.6, 6.1),
    },
    "My recording 5": {
        "9.1": (0.3, 6.1), "10.1": (7.3, 9.45), "9.2": (11.9, 16.0), "10.2": (18.7, 20.55),
        "9.3": (22.1, 24.25), "10.3": (25.15, 26.8), "9.4": (28.25, 30.8), "10.4": (31.75, 34.75),
        "9.5": (46.1, 49.05), "10.5": (49.7, 51.9), "9.6": (53.8, 55.95), "10.6": (57.0, 58.3),
        "9.7": (59.45, 60.9), "10.7": (61.5, 63.65), "9.8": (65.0, 67.9), "10.8": (68.5, 70.45),
        "9.9": (72.5, 75.2), "10.9": (79.0, 81.05), "9.10": (83.1, 84.85), "10.10": (85.45, 88.25),
        "9.11": (93.05, 95.3), "10.11": (96.2, 98.2), "9.12": (100.3, 102.4), "10.12": (104.1, 107.15),
        "9.13": (108.85, 109.5), "10.13": (109.9, 110.85), "9.14": (111.75, 113.75), "10.14": (114.2, 115.3),
        "9.15": (116.25, 117.15), "10.15": (117.8, 119.25), "9.16": (120.2, 121.9), "10.16": (123.3, 125.7),
        "11.1": (124.42, 124.65), "11.2": (124.96, 125.17), "11.3": (125.36, 125.68), "11.9": (109.9, 110.85),
        "11.10": (114.2, 115.3),
    },
}
STYLE = {"4.3": "clean", "4.4": "clean", "5.4": "megaphone", "5.5": "megaphone"}
STYLE.update({k: "tough" for k in ("4.5", "4.6", "4.10", "4.11", "4.12", "7.1", "7.2")})
FAST = {"9.1": 1.3, "9.2": 1.12}  # spoken slowly in the recording
CLEAN = ("highpass=f=95,equalizer=f=280:t=q:w=1:g=-2.5,equalizer=f=3200:t=q:w=1:g=3,"
         "lowpass=f=9500,acompressor=threshold=-22dB:ratio=3:attack=4:release=90")


def pitch(x, extra=""):  # higher or lower voice, a touch faster than spoken
    return f",asetrate={int(SR * x)},aresample={SR},atempo={1.06 / x:.4f}{extra}"


TUNE = {
    "clean": "",
    "tough": pitch(.84, ",bass=g=3:f=150"),
    "cheeky": pitch(1.19),
    "hero": pitch(.93, ",bass=g=2:f=150"),
    "megaphone": pitch(1.06, ",highpass=f=500,lowpass=f=3400,volume=6dB,alimiter=limit=0.5,aecho=0.8:0.5:45:0.25"),
}


def denoise(x, n=2048, hop=512, over=4.5, floor=.006):
    """Take the room's hiss out: its spectrum is learnt from the pauses, then each bin that is not clearly
    louder than that is turned down, and what is left of the pauses is faded further."""
    win = np.sqrt(np.hanning(n + 1)[:-1])
    pad = np.concatenate([np.zeros(n), x, np.zeros(n * 2)])
    k = (len(pad) - n) // hop
    S = np.array([np.fft.rfft(pad[i * hop:i * hop + n] * win) for i in range(k)])
    P = np.abs(S) ** 2
    e = P.sum(1)
    real = np.arange(k)[(np.arange(k) * hop >= n) & (np.arange(k) * hop + n <= n + len(x))]
    quiet = real[e[real] <= np.percentile(e[real], 18)]
    noise = P[quiet].mean(0)
    g = np.ones_like(P[0])
    prev = np.zeros_like(noise)
    out = np.zeros(len(pad))
    speech = e / noise.sum()
    for i in range(k):
        post = P[i] / (noise * over + 1e-20)
        prio = .94 * prev + .06 * np.maximum(post - 1, 0)  # smoothed over time, so no watery chirps
        prio = np.maximum(prio, .35 * np.maximum(post - 1, 0))
        g = np.maximum(prio / (1 + prio), floor)
        g = np.convolve(np.pad(g, 2, mode="edge"), np.ones(5) / 5, "valid")
        prev = g ** 2 * post
        near = speech[max(0, i - 5):i + 4].max()  # around 60 ms of speech either side stays untouched
        g = g * np.clip((10 * np.log10(near + 1e-9) - 5) / 11, .04, 1)
        out[i * hop:i * hop + n] += np.fft.irfft(S[i] * g, n) * win
    return out[n:n + len(x)] / 2


def hush(x, sr, below=17.0, ratio=1.6, most=38.0):
    """Turn down whatever is clearly quieter than the speech around it: breath, room, the tail after a word.
    `below` is how many dB under the line's speech it starts, `most` is the largest cut."""
    n = sr // 100
    m = len(x) // n + 1
    e = np.sqrt((np.pad(x, (0, m * n - len(x))).reshape(m, n) ** 2).mean(1)) + 1e-9
    d = 20 * np.log10(e / np.sqrt((e[e > e.max() * .15] ** 2).mean()))
    d = np.array([d[max(0, i - 2):i + 4].max() for i in range(m)])  # opens 30 ms early, closes 20 ms late
    cut = -np.clip((-d - below) * ratio, 0, most)
    cut = np.convolve(np.pad(cut, 1, mode="edge"), np.ones(3) / 3, "valid")
    return x * 10 ** (np.interp(np.arange(len(x)), (np.arange(m) + .5) * n, cut) / 20)


def tighten(x, keep=.16):
    """Shorten the pauses inside a line, so an answer is not left hanging in the middle of a fight."""
    n = SR // 100
    e = np.sqrt((x[:len(x) // n * n].reshape(-1, n) ** 2).mean(1))
    loud = np.nonzero(e > e.max() * .03)[0]
    out, last = [], 0
    for a, b in zip(loud, loud[1:]):
        if (b - a) * .01 > keep + .06:
            h = int(keep / 2 * SR)
            out.append(x[last:(a + 1) * n + h])
            last = b * n - h
    out.append(x[last:])
    f = SR // 200  # 5 ms joins, so the cuts do not click
    for i in range(1, len(out)):
        out[i - 1][-f:] *= np.linspace(1, 0, f)
        out[i][:f] *= np.linspace(0, 1, f)
    return np.concatenate(out)


def level(x, target=-12.0):  # same loudness for every line, peaks rounded off instead of clipped
    for _ in range(3):
        e = np.sqrt((x[:len(x) // 640 * 640].reshape(-1, 640) ** 2).mean(1))
        x = np.tanh(x * 10 ** (target / 20) / np.sqrt((e[e > e.max() * .15] ** 2).mean()))
    return x * .92


def main(src, out, *sets):
    os.makedirs(out, exist_ok=True)
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", src, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                         check=True, capture_output=True).stdout
    clean = denoise(np.frombuffer(raw, np.float32).astype(np.float64)).astype("<f4")
    for n, (s, e) in CUTS[os.path.splitext(os.path.basename(src))[0]].items():
        if sets and n.split(".")[0] not in sets:
            continue
        s, e = max(0, s - .06), e + .14
        x = clean[int(s * SR):int(e * SR)].copy()
        if int(n.split(".")[0]) >= 8:
            x = tighten(x)
        af = CLEAN + TUNE[STYLE.get(n, "hero" if n.split(".")[0] in ("8", "10", "11") else "cheeky")]
        if n in FAST:
            af += f",atempo={FAST[n]}"
        raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-af",
                              f"{af},aresample={OUT}",
                              "-ac", "1", "-f", "f32le", "-"], check=True, capture_output=True,
                             input=x.tobytes()).stdout
        x = hush(level(np.frombuffer(raw, np.float32).astype(np.float64)), OUT)
        a, z = int(.008 * OUT), int(.05 * OUT)
        x[:a] *= np.linspace(0, 1, a)
        x[-z:] *= np.linspace(1, 0, z)
        with wave.open(os.path.join(out, "v" + n.replace(".", "_") + ".wav"), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(OUT)
            w.writeframes((x * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    main(*sys.argv[1:])
