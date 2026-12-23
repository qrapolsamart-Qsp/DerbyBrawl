"""Cut OiL's recording of the minions' lines into one clip per script line.

usage: python3 -I tools/cut_voice_lines.py <recording.m4a> <godot/assets/sfx/vo>

Needs ffmpeg and numpy. The times below belong to "My recording 3.m4a"; line numbers are those of the
voice script (set.line). STYLE picks how each line is tuned; anything not listed is "cheeky".
"""
import os
import subprocess
import sys
import wave

import numpy as np

SR = 44100
OUT = 32000
CUTS = {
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
}
STYLE = {"4.3": "clean", "4.4": "clean", "5.4": "megaphone", "5.5": "megaphone"}
STYLE.update({k: "tough" for k in ("4.5", "4.6", "4.10", "4.11", "4.12", "7.1", "7.2")})
CLEAN = ("highpass=f=95,equalizer=f=280:t=q:w=1:g=-2.5,equalizer=f=3200:t=q:w=1:g=4,"
         "treble=g=2:f=8000,acompressor=threshold=-24dB:ratio=4:attack=4:release=90:makeup=2")


def pitch(x, extra=""):  # higher or lower voice, a touch faster than spoken
    return f",asetrate={int(SR * x)},aresample={SR},atempo={1.06 / x:.4f}{extra}"


TUNE = {
    "clean": "",
    "tough": pitch(.84, ",bass=g=3:f=150"),
    "cheeky": pitch(1.19),
    "megaphone": pitch(1.06, ",highpass=f=500,lowpass=f=3400,volume=6dB,alimiter=limit=0.5,aecho=0.8:0.5:45:0.25"),
}


def denoise(x, n=2048, hop=512, over=2.2, floor=.03):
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
        g = g * np.clip((10 * np.log10(near + 1e-9) - 3) / 9, .15, 1)
        out[i * hop:i * hop + n] += np.fft.irfft(S[i] * g, n) * win
    return out[n:n + len(x)] / 2


def level(x, target=-12.0):  # same loudness for every line, peaks rounded off instead of clipped
    for _ in range(3):
        e = np.sqrt((x[:len(x) // 640 * 640].reshape(-1, 640) ** 2).mean(1))
        x = np.tanh(x * 10 ** (target / 20) / np.sqrt((e[e > e.max() * .15] ** 2).mean()))
    return x * .92


def main(src, out):
    os.makedirs(out, exist_ok=True)
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", src, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                         check=True, capture_output=True).stdout
    clean = denoise(np.frombuffer(raw, np.float32).astype(np.float64)).astype("<f4")
    for n, (s, e) in CUTS.items():
        s, e = max(0, s - .06), e + .14
        af = CLEAN + TUNE[STYLE.get(n, "cheeky")]
        raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-af",
                              f"{af},aresample={OUT}",
                              "-ac", "1", "-f", "f32le", "-"], check=True, capture_output=True,
                             input=clean[int(s * SR):int(e * SR)].tobytes()).stdout
        x = level(np.frombuffer(raw, np.float32).astype(np.float64))
        a, z = int(.008 * OUT), int(.05 * OUT)
        x[:a] *= np.linspace(0, 1, a)
        x[-z:] *= np.linspace(1, 0, z)
        with wave.open(os.path.join(out, "v" + n.replace(".", "_") + ".wav"), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(OUT)
            w.writeframes((x * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    main(*sys.argv[1:3])
