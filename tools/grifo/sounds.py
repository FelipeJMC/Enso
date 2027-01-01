# Genera los sonidos del juego GRIFO (síntesis propia): Media/Sounds/grifo_*.ogg
# Uso: python3 tools/grifo/sounds.py   (necesita ffmpeg)
import os, subprocess
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "Media", "Sounds")
SR = 44100
rng = np.random.RandomState(4)

def t(sec): return np.arange(int(SR * sec)) / SR
def phase(freq): return 2 * np.pi * np.cumsum(freq) / SR
def noise(n, hold):  # ruido a saltos, como el de las consolas de 16 bits
    hold = np.broadcast_to(hold, n).astype(float)
    return rng.uniform(-1, 1, n + 2)[np.cumsum(1 / hold).astype(int)]
def low(x, a):  # filtro suave
    n = int(1 / a); return np.convolve(x, np.ones(n) / n, "same")
def fm(freq, ratio, index, n): return np.sin(phase(np.broadcast_to(freq, n)) + index * np.sin(phase(np.broadcast_to(freq, n) * ratio)))
def place(parts):  # [(segundo, sonido)]
    o = np.zeros(max(int(s * SR) + len(x) for s, x in parts))
    for s, x in parts: o[int(s * SR):int(s * SR) + len(x)] += x
    return o
def note(f, d, vol=1):
    k = t(d); return vol * fm(f, 2, 1.6 * np.exp(-k * 9), len(k)) * np.exp(-k * 5 / d * .8) * np.minimum(1, k * 300)

def boom(d, deep, grain):
    k = t(d); n = len(k)
    return noise(n, grain * (1 + 5 * k / d)) * np.exp(-k * 7 / d) * .7 + np.sin(phase(deep * np.exp(-k * 6 / d) + 28)) * np.exp(-k * 6 / d)

k = t(.3)
sounds = {
    "boom": (boom(.38, 150, 5), .42),
    "hit": (fm(520 * np.exp(-k * 9) + 70, 1.5, 3, len(k)) * np.exp(-k * 11) + .6 * noise(len(k), 9) * np.exp(-k * 16), .6),
    "up": (place([(i * .055, note(f, .16)) for i, f in enumerate((523, 659, 784, 1047))]), .4),
    "coin": (place([(0, note(988, .08)), (.06, note(1319, .22))]), .28),
    "bomb": (place([(0, boom(1.1, 190, 8)), (.05, .5 * boom(.9, 90, 16)), (0, .35 * fm(1400 * np.exp(-t(.5) * 5) + 60, 1, 2, len(t(.5))) * np.exp(-t(.5) * 6))]), .7),
    "warning": (place([(i * .75, fm(440 + 220 * np.minimum(1, t(.55) * 2.6), 1, 1.8, len(t(.55))) * np.minimum(1, t(.55) * 60) * np.minimum(1, (.55 - t(.55)) * 20)) for i in range(4)]), .42),
    "win": (place([(s, note(f, d, v)) for s, f, d, v in ((0, 523, .2, 1), (.14, 659, .2, 1), (.28, 784, .2, 1), (.42, 1047, .9, 1), (.42, 784, .9, .7), (.42, 659, .9, .6), (.42, 262, .9, .8))]), .5),
}
for name, (x, peak) in sounds.items():
    x = low(x, .25); x = x / np.abs(x).max() * peak
    e = min(len(x), 400); x[-e:] *= np.linspace(1, 0, e)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3",
                    os.path.join(OUT, "grifo_%s.ogg" % name)], input=(x * 32767).astype("<i2").tobytes(), check=True)
