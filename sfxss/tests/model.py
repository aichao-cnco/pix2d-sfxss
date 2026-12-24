import math
"""An independent model of the voices of sfxcore, written from the rules in the header of src/sfxcore.j (not from the Jex code): the tests compare the Jex program with it. Integers only; division truncates toward zero as in Jex."""
M32 = 0xFFFFFFFF
def tdiv(a, b):
    q = abs(a) // abs(b)
    return q if (a >= 0) == (b > 0) else -q
class Voice:
    def __init__(self, rate, wave, freq, vol):
        self.wave = wave; self.rate = rate; self.step = (freq << 32) // rate; self.vol = max(0, min(100, vol)); self.phase = 0; self.sweep = 0
        self.noise = 2463534242; self.env = None; self.hold = -1; self.on = True
    def set_env(self, atk, dec, sus, rel):
        self.env = dict(atk=atk, dec=dec, sus=max(0, min(100, sus)) * 65536 // 100, rel=rel, stage=0, t=0, level=0, frm=0)
    def release(self):
        if not self.on: return
        if self.env is None: self.on = False; return
        e = self.env; e["frm"] = e["level"]; e["stage"] = 3; e["t"] = 0; self.hold = -1
    def level(self):
        e = self.env
        while True:
            if e["stage"] == 0:
                if e["atk"] <= 0: e["stage"] = 1; e["t"] = 0; continue
                l = e["t"] * 65536 // e["atk"]; e["t"] += 1
                if e["t"] >= e["atk"]: e["stage"] = 1; e["t"] = 0
                e["level"] = l; return l
            if e["stage"] == 1:
                if e["dec"] <= 0: e["stage"] = 2; continue
                l = 65536 - (65536 - e["sus"]) * e["t"] // e["dec"]; e["t"] += 1
                if e["t"] >= e["dec"]: e["stage"] = 2
                e["level"] = l; return l
            if e["stage"] == 2: e["level"] = e["sus"]; return e["sus"]
            if e["rel"] <= 0 or e["t"] >= e["rel"]: return -1
            l = e["frm"] * (e["rel"] - e["t"]) // e["rel"]; e["t"] += 1; e["level"] = l; return l
    def next(self):
        if self.hold == 0: self.release()
        if not self.on: return 0
        s = 20000 * self.vol // 100; x = (self.phase >> 16) & 0xFFFF
        if self.wave == 1: w = -s if (self.phase >> 31) & 1 else s
        elif self.wave == 3:
            t = x * 2 - 32768 if x < 32768 else (65535 - x) * 2 - 32768
            w = tdiv(t * s, 32768)
        elif self.wave == 4: w = tdiv((x - 32768) * s, 32768)
        elif self.wave == 6:
            x8 = (self.phase >> 24) & 255
            q, i = x8 >> 6, x8 & 63
            tab = lambda k: int(math.floor(32768 * math.sin(2 * math.pi * k / 256) + 0.5))
            t = tab(i) if q == 0 else tab(64 - i) if q == 1 else -tab(i) if q == 2 else -tab(64 - i)
            w = tdiv(t * s, 32768)
        else:
            q = self.noise; q ^= (q << 13) & M32; q ^= q >> 17; q ^= (q << 5) & M32; self.noise = q
            w = tdiv((((q >> 8) & 0xFFFF) - 32768) * s, 32768)
        self.phase = (self.phase + self.step) & M32
        self.step = max(0, self.step + self.sweep)
        if self.env is not None:
            l = self.level()
            if l < 0: self.on = False; return 0
            w = tdiv(w * l, 65536)
        if self.hold > 0: self.hold -= 1
        return w
def mix(voices, n):
    out = []
    for _ in range(n):
        s = sum(v.next() for v in voices if v.on)
        out.append(max(-32768, min(32767, s)))
    return out
def fnv(samples):
    h = 2166136261
    for s in samples:
        s &= 0xFFFF
        for b in (s & 255, s >> 8): h = ((h ^ b) * 16777619) & M32
    return h
def ms(rate, n): return n * rate // 1000
def sweep_for(rate, f0, f1, t): return tdiv((f1 - f0) * 4294967296 // rate if f1 >= f0 else -((f0 - f1) * 4294967296 // rate), ms(rate, t))
def fx(rate, id):
    m = lambda n: ms(rate, n)
    if id == 1: v = Voice(rate, 1, 880, 70); v.set_env(m(5), 0, 100, m(50)); v.hold = m(150)
    if id == 2: v = Voice(rate, 1, 1800, 60); v.sweep = sweep_for(rate, 1800, 300, 200); v.set_env(0, 0, 100, m(30)); v.hold = m(200)
    if id == 3: v = Voice(rate, 1, 300, 60); v.sweep = sweep_for(rate, 300, 900, 150); v.set_env(0, 0, 100, m(20)); v.hold = m(150)
    if id == 4: v = Voice(rate, 3, 1319, 80); v.set_env(m(2), m(120), 0, m(10)); v.hold = m(130)
    if id == 5: v = Voice(rate, 5, 0, 100); v.set_env(0, m(400), 0, m(50)); v.hold = m(450)
    if id == 6: v = Voice(rate, 4, 300, 50); v.sweep = sweep_for(rate, 300, 1200, 300); v.set_env(0, 0, 100, m(50)); v.hold = m(300)
    return v
