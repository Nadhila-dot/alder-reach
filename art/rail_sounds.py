"""Cut the CC0 field recordings in CREDITS.md into No. 28's mono 3D voices.

Requires ffmpeg plus NumPy and SciPy. From the project root run
    uv run --no-project --with numpy --with scipy python art/rail_sounds.py
Optionally pass a directory containing the cached Freesound HQ previews.
"""
import hashlib
import subprocess
import sys
import urllib.request
import wave
from pathlib import Path

import numpy as np
from scipy.signal import butter, resample_poly, sosfiltfilt

CACHE = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / ".cache" / "alder-rail"
OUT = Path(__file__).resolve().parents[1] / "assets/rail"
RATE = 32000
# Pin the exact takes so a replaced source can never silently shift the cuts.
TAKES = {
    803177: (3081145, "06ca4831d21787cc12b9066c3cce31362c9d21a12add37982f4c0842af59873a"),
    675309: (2524442, "fc08dfd0f380d030e93177f717cb45f46ff22bb3f3445fba34794960e6c1490e"),
    277497: (5339600, "bfe6e0db494dd92cc8230955a519a588a385c11176283089bb1c7a0764d7e462"),
    700035: (14219512, "42b231351fd4eb7220ba2504bb8192469c812baaa8c03452e0a6976cbd3843e6"),
    9922: (21830, "28d38d416e09692426651f03d3f44cb425a1ac776fc629f207639324fd79ebce"),
    438756: (2524442, "15d3cff6dae183d4cc92a437e9cc4be558f989d4db0421d747e1563f7f768f2b"),
    613590: (13582756, "5e8b4f398b9cfdc9e61a5b79047a6b6ba531fcaa73455802d517fe31f507a5e3"),
    386144: (1655965, "c57786855af0af8691921e28c04702fac17a575bd3f04124440a9310d752f8d2"),
}


def recording(number):
    author, digest = TAKES[number]
    path = CACHE / f"{number}.mp3"
    if not path.exists():
        CACHE.mkdir(exist_ok=True, parents=True)
        url = f"https://cdn.freesound.org/previews/{number//1000}/{number}_{author}-hq.mp3"
        with urllib.request.urlopen(url, timeout=60) as response:
            data = response.read()
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError(f"Unexpected preview for {number}")
        path.write_bytes(data)
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        raise ValueError(f"Check the recording in {path}")
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1",
                                   "-ar", str(RATE), "-f", "f32le", "-"])
    return np.frombuffer(raw, dtype="<f4")


def cut(x, start, length, lo, hi):
    section = x[round(start*RATE):round((start+length)*RATE)]
    return sosfiltfilt(butter(3, (lo, hi), "bandpass", fs=RATE, output="sos"), section)


def level(x):
    return x / np.sqrt(np.mean(x*x))


def fade(x, attack=.006, release=.08):
    y = x.copy()
    a, b = round(RATE*attack), round(RATE*release)
    y[:a] *= np.linspace(0, 1, a)
    y[-b:] *= np.linspace(1, 0, b)**2
    return y


def join(x, y, seconds):
    n = round(RATE*seconds)
    a = np.linspace(0, np.pi/2, n)
    return np.r_[x[:-n], x[-n:]*np.cos(a) + y[:n]*np.sin(a), y[n:]]


def loop(x, overlap):
    # Put the seam in the middle of the uncut take, crossfade the two ends.
    mid = len(x)//2
    return join(x[mid:], x[:mid], overlap)


def save(name, x, gain=.22):
    y = .92*np.tanh(level(x)*gain)
    with wave.open(str(OUT / (name+".wav")), "wb") as f:
        f.setparams((1, 2, RATE, 0, "NONE", "NONE"))
        f.writeframes(np.rint(y*32767).astype("<i2").tobytes())


def exhaust(departure, passing):
    # The low register comes from a slower, heavier engine. Keep the bite of
    # each valve opening and let its tail continue under the following stroke.
    starting = recording(675309)
    strokes = []
    for i, start in enumerate([51.484, 51.891, 52.293, 53.091, 53.495, 53.892, 54.239, 54.648]):
        top = level(cut(departure, start, .30, 96, 8500))
        body = level(cut(starting, [5.399, 6.327, 7.273, 8.112][i % 4], .30, 45, 330))
        stroke = fade(top + .57*body, .012, .17)
        strokes.append(stroke)
        if i < 4:
            save("beat" if not i else f"beat_{i+1}", stroke, .19)

    # Four revolutions per seamless running take. At high rpm the short,
    # breathier blasts coalesce. These are mixed offline so the audio clock
    # can carry the rhythm even on a slow render frame.
    close = [level(cut(passing, s, .105, 72, 7800)) for s in
             [24.19, 24.30, 24.42, 24.53, 24.638, 24.74, 24.84, 24.97]]
    rng = np.random.default_rng(28)
    for hz in [8, 13, 20]:
        mix = np.zeros(round(16*RATE/hz))
        for i in range(16):
            x = strokes[(i*3+i//8) % 8].copy()
            x[:len(close[0])] += fade(close[(i*5+i//8) % 8], .015, .045) * (hz*.068)
            x = x[:round(RATE*min(.30, 1.97/hz))]
            x = fade(x, .006, .66*len(x)/RATE)
            x *= [1.1, .91, .99, .84][i % 4] * rng.uniform(.92, 1.08)
            at = round(RATE*(i/hz + rng.uniform(-.002, .002)))
            mix[(at+np.arange(len(x))) % len(mix)] += x
        save(f"run_{hz}", mix)


def main():
    departure, passing = recording(803177), recording(277497)
    exhaust(departure, passing)
    # Keep the weight of the rail hit and the shorter metallic ring above it.
    for i, start in enumerate([69.14, 70.166, 71.287, 72.346]):
        strike = level(cut(departure, start, .235, 62, 9200))
        ring = level(cut(departure, [60.052, 60.619, 61.613, 62.347][i], .235, 980, 8500))
        save("joint" if not i else f"joint_{i+1}", fade(strike+.52*ring, .004, .135), .18)

    save("rolling", loop(cut(passing, 32.95, 6.12, 40, 5200), .44))
    save("idle", loop(cut(departure, 5.22, 5.3, 120, 5200), .59))
    save("drain", loop(cut(departure, 11.1, 4.1, 250, 8700), .39))
    # Take the edge off the very high flange squeal and retain rail vibration.
    squeal = resample_poly(cut(recording(700035), 0, 3.54, 330, 4300), 3, 2)
    save("slide", loop(squeal, .34), .18)

    # Preserve the whistle's real attack and dying echo, condense the sustain.
    whistle = recording(9922)
    rise = cut(whistle, 4.425, 1.65, 180, 10500)
    end = cut(whistle, 8.57, 2.94, 180, 10500)
    save("whistle", fade(join(rise*np.linspace(5.4, 3.55, len(rise)), end, .66), .03, .44), .235)
    bell = cut(recording(438756), 9.575, .774, 375, 9000)
    save("bell", fade(resample_poly(bell, 8, 5), .005, .41), .165)
    save("fire", loop(cut(recording(613590), .35, 14.83, 48, 7200), .65), .14)
    # The metal lip, then the main load of coal at the shovel's release.
    shovel = cut(recording(386144), .026, 1.63, 60, 11400)
    stoke = np.pad(level(shovel), (round(.205*RATE), 0))
    clang = level(fade(cut(departure, 71.807, .27, 160, 8000)))
    stoke[:len(clang)] += .68*clang
    save("stoke", fade(stoke, .004, .12), .16)


if __name__ == "__main__":
    main()
