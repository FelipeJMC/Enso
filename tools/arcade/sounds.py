# Genera los sonidos de Serpiente y Pila (síntesis propia): Media/Sounds/arcade_*.ogg
# Uso: python3 tools/arcade/sounds.py   (necesita ffmpeg)
import os, subprocess
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "Media", "Sounds")
SR = 44100
rng = np.random.RandomState(9)

def t(sec): return np.arange(int(SR * sec)) / SR
def phase(f): return 2 * np.pi * np.cumsum(f) / SR
def fm(f, ratio, index): return np.sin(phase(f) + index * np.sin(phase(f * ratio)))
def noise(n, hold): return rng.uniform(-1, 1, n + 2)[np.cumsum(1 / np.broadcast_to(hold, n)).astype(int)]
def place(parts):
    o = np.zeros(max(int(s * SR) + len(x) for s, x in parts))
    for s, x in parts: o[int(s * SR):int(s * SR) + len(x)] += x
    return o
def note(f, d, v=1):
    k = t(d); return v * fm(np.full(len(k), float(f)), 2, 1.5 * np.exp(-k * 10)) * np.exp(-k * 4 / d) * np.minimum(1, k * 300)

a, b, c, g = t(.13), t(.09), t(.16), t(.5)
sounds = {
    # mordisco: sube de golpe
    "eat": (place([(0, fm(300 + 2600 * a, 1, 1.2) * np.exp(-a * 22)), (.05, note(880, .1, .7))]), .34),
    "jar": (place([(0, noise(len(c), 3) * np.exp(-c * 30)), (.02, note(1760, .1, .5)), (.05, note(2217, .12, .4)), (.09, note(1480, .12, .4))]), .36),
    "gate": (place([(i * .07, noise(len(b), 14) * np.exp(-b * 45) * .8 + note(98 + i * 8, .09, .8)) for i in range(5)] + [(.38, note(523, .3)), (.46, note(784, .4))]), .42),
    "turn": (fm(520 + 900 * t(.05), 1, .6) * np.exp(-t(.05) * 60), .16),
    "land": (np.sin(phase(150 * np.exp(-a * 14) + 45)) * np.exp(-a * 26) + .25 * noise(len(a), 10) * np.exp(-a * 60), .4),
    "row": (place([(0, noise(len(c), 4) * np.exp(-c * 26) * .5)] + [(i * .045, note(f, .2)) for i, f in enumerate((659, 831, 988, 1319))]), .38),
}
for name, (x, peak) in sounds.items():
    x = np.convolve(x, np.ones(4) / 4, "same"); x = x / np.abs(x).max() * peak
    e = min(len(x), 400); x[-e:] *= np.linspace(1, 0, e)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3",
                    os.path.join(OUT, "arcade_%s.ogg" % name)], input=(x * 32767).astype("<i2").tobytes(), check=True)
