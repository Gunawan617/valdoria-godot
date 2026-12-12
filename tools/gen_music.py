"""Procedural chiptune-gothic music generator for Valdoria (stdlib only).
Run:  python tools/gen_music.py   -> writes assets/audio/bgm_*.wav (+ _combat stems)
Every zone track has an optional '_combat' stem (drums + driving bass) of identical length,
mixed in by main_game.gd when enemies are near. Lira's lullaby motif is hidden in each track as a quiet bell.
"""
import math, random, wave, struct, os, sys

SR = 16000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
TAU = 2 * math.pi

SCALES = {
    "minor": [0, 2, 3, 5, 7, 8, 10], "major": [0, 2, 4, 5, 7, 9, 11],
    "phrygian": [0, 1, 3, 5, 7, 8, 10], "harmonic": [0, 2, 3, 5, 7, 8, 11],
}
LULLABY = [2, 4, 2, 1, 0]  # Lira's hum, as scale degrees


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def note(f, dur, kind, atk=0.01, rel=0.12, amp=1.0):
    n = int((dur + rel) * SR)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        if t < atk:
            e = t / atk
        elif t < dur:
            e = 1.0
        else:
            e = max(0.0, 1.0 - (t - dur) / rel)
        p = (f * t) % 1.0
        if kind == "sine":
            s = math.sin(TAU * f * t)
        elif kind == "tri":
            s = 4 * abs(p - 0.5) - 1
        elif kind == "sq":
            s = 0.55 if p < 0.5 else -0.55
        elif kind == "saw":
            s = 2 * p - 1
        elif kind == "organ":
            s = (math.sin(TAU * f * t) + 0.5 * math.sin(TAU * 2 * f * t) + 0.33 * math.sin(TAU * 3 * f * t)
                 + 0.22 * math.sin(TAU * 4 * f * t)) / 2.0
        elif kind == "bell":
            d = math.exp(-t * 3.2)
            s = (math.sin(TAU * f * t) + 0.5 * math.sin(TAU * f * 2.76 * t) * math.exp(-t * 2)
                 + 0.25 * math.sin(TAU * f * 5.4 * t) * math.exp(-t * 4)) * d * 0.8
        elif kind == "pad":
            s = 0.5 * (2 * ((f * 0.996 * t) % 1.0) - 1) + 0.5 * (2 * ((f * 1.004 * t) % 1.0) - 1)
            s = 0.5 * s + 0.5 * math.sin(TAU * f * t)
            e *= min(1.0, t / 0.35)
        elif kind == "choir":
            ph = TAU * f * t + 0.6 * math.sin(TAU * 5.3 * t)
            s = (math.sin(ph) + 0.55 * math.sin(2 * ph) + 0.35 * math.sin(3 * ph) + 0.2 * math.sin(5 * ph)) / 2.0
            e *= min(1.0, t / 0.4)
        else:
            s = math.sin(TAU * f * t)
        out[i] = s * e * amp
    return out


def kick():
    out, ph = [], 0.0
    for i in range(int(0.28 * SR)):
        t = i / SR
        f = 45 + 110 * math.exp(-t * 20)
        ph += TAU * f / SR
        out.append(math.sin(ph) * math.exp(-t * 11) * 1.1)
    return out


def snare(rng):
    return [(rng.uniform(-1, 1) * 0.8 + 0.4 * math.sin(TAU * 190 * (i / SR))) * math.exp(-(i / SR) * 24) for i in range(int(0.2 * SR))]


def hat(rng):
    out, prev = [], 0.0
    for i in range(int(0.06 * SR)):
        n = rng.uniform(-1, 1)
        out.append((n - prev) * 0.5 * math.exp(-(i / SR) * 70))
        prev = n
    return out


class Buf:
    def __init__(self, n):
        self.d = [0.0] * n
        self.n = n

    def add(self, start, samples, vol=1.0):
        i0 = int(start * SR)
        d, n = self.d, self.n
        for k, v in enumerate(samples):
            d[(i0 + k) % n] += v * vol


def sc(spec, deg):
    s = SCALES[spec["scale"]]
    return spec["root"] + s[deg % 7] + 12 * (deg // 7)


def render(spec, stem=False):
    rng = random.Random(spec["seed"])
    bpm, bpb, bars = spec["bpm"], spec.get("bpb", 4), spec["bars"]
    beat = 60.0 / bpm
    bar = beat * bpb
    buf = Buf(int(bars * bar * SR))
    steps = bpb * 4
    step_dur = bar / steps
    prog = spec["prog"]
    kk, ss, hh = spec["drums"]
    cache = {"k": kick(), "s": snare(rng), "h": hat(rng)}
    dvol = spec.get("drum_vol", 0.8)
    for b in range(bars):
        t0 = b * bar
        deg = prog[b % len(prog)]
        # drums
        for st in range(steps):
            ts = t0 + st * step_dur
            if kk[st % len(kk)] == "x":
                buf.add(ts, cache["k"], dvol)
            if ss[st % len(ss)] == "x":
                buf.add(ts, cache["s"], dvol * 0.7)
            if hh[st % len(hh)] == "x":
                buf.add(ts, cache["h"], dvol * 0.5)
        # bass
        bm = sc(spec, deg) - 24
        style = "eighth" if stem else spec["bass"]
        if style == "drone":
            buf.add(t0, note(hz(bm), bar, "tri", 0.05, 0.3), 0.55)
        elif style == "beat":
            for q in range(bpb):
                buf.add(t0 + q * beat, note(hz(bm), beat * 0.85, "tri", 0.01, 0.08), 0.55)
        else:
            for e in range(bpb * 2):
                buf.add(t0 + e * beat / 2, note(hz(bm + (12 if e % 4 == 3 else 0)), beat * 0.45, "sq", 0.005, 0.05), 0.28)
        if stem:
            continue
        # pad chord
        extra = spec.get("extra", [])
        chord = [sc(spec, deg), sc(spec, deg + 2), sc(spec, deg + 4)] + [sc(spec, deg) + x for x in extra]
        for cm in chord:
            buf.add(t0, note(hz(cm), bar * 0.98, spec["pad"], 0.2, 0.4), spec.get("pad_vol", 0.2))
        # lead
        dens = spec["lead_density"]
        slot = beat / 2
        i = 0
        cur = deg + 4
        while i < bpb * 2:
            if rng.random() < dens:
                cur = max(deg, min(deg + 9, cur + rng.choice([-2, -1, -1, 0, 1, 1, 2])))
                ln = rng.choice([1, 1, 2, 3])
                m = sc(spec, cur) + 12 * spec.get("lead_oct", 1)
                buf.add(t0 + i * slot, note(hz(m), slot * ln * 0.9, spec["lead"], 0.01, 0.15), spec.get("lead_vol", 0.22))
                i += ln
            else:
                i += 1
        # Lira's lullaby, hidden as a quiet bell
        if b in spec.get("lullaby_bars", []):
            for k, d in enumerate(LULLABY):
                if k * beat < bar:
                    buf.add(t0 + k * beat, note(hz(sc(spec, d) + 24), beat * 0.9, "bell", 0.005, 0.5), 0.3)
    d = buf.d
    # gentle one-pole lowpass
    a = spec.get("lp", 0.55)
    y = 0.0
    for i in range(len(d)):
        y += a * (d[i] - y)
        d[i] = y
    peak = max(0.001, max(abs(v) for v in d))
    return [v / peak * 0.82 for v in d]


def save(name, data):
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 32000)) for v in data))
    print("wrote", name, round(len(data) / SR, 1), "s")


D16 = ("x...x...x...x...", "....x.......x...", "x.x.x.x.x.x.x.x.")
SPARSE = ("x.......x.......", "................", "..x...x...x...x.")
HEAVY = ("x..xx..xx..xx.x.", "....x.......x..x", "x.x.x.x.x.x.x.x.")

TRACKS = {
    "village_fire": dict(bpm=158, bars=16, root=50, scale="phrygian", prog=[0, 0, 1, 0, 5, 5, 1, 0], pad="saw", bass="eighth",
                         lead="sq", lead_density=0.7, drums=("x..xx...x..xx...", "....x.......x...", "x.x.x.x.x.x.x.x."), seed=1, combat=False, pad_vol=0.12),
    "camp": dict(bpm=68, bars=8, root=48, scale="major", prog=[0, 5, 3, 4], pad="pad", bass="drone", lead="tri", lead_density=0.3,
                 drums=("................", "................", "................"), seed=2, lullaby_bars=[0, 4], combat=False, lp=0.4),
    "jaws": dict(bpm=84, bars=16, root=45, scale="minor", prog=[0, 0, 5, 4, 0, 0, 6, 4], pad="pad", bass="beat", lead="bell", lead_density=0.25,
                 drums=SPARSE, seed=3, lullaby_bars=[7, 15], combat=True),
    "stomach": dict(bpm=58, bars=8, root=40, scale="phrygian", prog=[0, 1, 0, 5], pad="choir", bass="drone", lead="sine", lead_density=0.22,
                    drums=SPARSE, seed=4, extra=[1], lullaby_bars=[3], combat=True, lp=0.4),
    "heart": dict(bpm=76, bars=16, root=50, scale="harmonic", prog=[0, 5, 3, 4, 0, 2, 3, 4], pad="organ", bass="beat", lead="choir", lead_density=0.35,
                  drums=SPARSE, seed=5, lullaby_bars=[7, 15], combat=True),
    "belly": dict(bpm=62, bars=12, root=41, scale="minor", prog=[0, 5, 2, 6], pad="choir", bass="drone", lead="bell", lead_density=0.3,
                  drums=SPARSE, seed=6, lullaby_bars=[0, 4, 8], combat=True, lp=0.45),
    "boss_warden": dict(bpm=118, bars=16, root=48, scale="minor", prog=[0, 0, 5, 6], pad="saw", bass="eighth", lead="sq", lead_density=0.55,
                        drums=HEAVY, seed=7, combat=False, pad_vol=0.12),
    "boss_vespera": dict(bpm=138, bpb=3, bars=16, root=55, scale="harmonic", prog=[0, 3, 4, 0, 5, 3, 4, 0], pad="organ", bass="beat", lead="sq",
                         lead_density=0.65, drums=("x...........", "....x...x...", "x.x.x.x.x.x."), seed=8, combat=False),
    "boss_morvane": dict(bpm=132, bars=16, root=47, scale="phrygian", prog=[0, 1, 0, 5], pad="choir", bass="eighth", lead="choir", lead_density=0.5,
                         drums=HEAVY, seed=9, combat=False, pad_vol=0.25),
    "boss_malgoth2": dict(bpm=150, bars=16, root=40, scale="phrygian", prog=[0, 1, 0, 6, 0, 5, 1, 0], pad="saw", bass="eighth", lead="saw", lead_density=0.75,
                          drums=HEAVY, seed=10, combat=False, pad_vol=0.14),
    "ending_sad": dict(bpm=56, bars=8, root=45, scale="minor", prog=[0, 5, 3, 4], pad="pad", bass="drone", lead="bell", lead_density=0.28,
                       drums=("................",) * 3, seed=11, lullaby_bars=[2, 6], combat=False, lp=0.4),
    "ending_harvest": dict(bpm=72, bars=8, root=48, scale="major", prog=[0, 3, 4, 0, 5, 3, 4, 0], pad="pad", bass="drone", lead="bell", lead_density=0.4,
                           drums=("................",) * 3, seed=12, lullaby_bars=[0, 4, 7], combat=False, lp=0.4),
}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    only = set(sys.argv[1:])
    for name, spec in TRACKS.items():
        if only and name not in only:
            continue
        save("bgm_%s.wav" % name, render(spec))
        if spec.get("combat"):
            cs = dict(spec)
            cs["drums"] = D16
            cs["drum_vol"] = 0.85
            save("bgm_%s_combat.wav" % name, render(cs, stem=True))
