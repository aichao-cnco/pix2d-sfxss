"""An independent model of the song format (.trk) and of the player, written from the rules in the header of src/trk.j and src/player.j (not from the Jex code), on top of tests/model.py. It reads a song and gives the samples."""
import math, re
import model
def note_milli(name):
    m = re.fullmatch(r"([a-g])(#|b)?([0-9])", name)
    if not m: return -1
    semi = {"c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11}[m.group(1)] + {"#": 1, "b": -1, None: 0}[m.group(2)]
    n = 12 * (int(m.group(3)) + 1) + semi
    base = round(440000 * 2 ** ((n % 12 + 60 - 69) / 12))        # the note of octave 4 with the same name: the table of the player is this, rounded
    shift = n // 12 - 1 - 4
    return base << shift if shift >= 0 else base >> -shift
def parse(text):
    rate, tempo, insts, pats, order, cur = 8000, 120, [], {}, [], None
    waves = {"square": 1, "triangle": 3, "saw": 4, "noise": 5, "sine": 6}
    for raw in text.split("\n"):
        line = raw.strip()
        if not line or line.startswith("#"): continue
        if line.startswith("title:"): cur = None; continue
        if line.startswith("rate:"): rate = int(line[5:]); cur = None; continue
        if line.startswith("tempo:"): tempo = int(line[6:]); cur = None; continue
        if line.startswith("inst "):
            cur = None; head, rest = line[5:].split(":", 1); w = rest.split(); d = dict(x.split("=") for x in w[1:])
            env = [int(x) for x in d["env"].split(",")] if "env" in d else [0, 0, 100, 20]
            insts.append((head.strip(), waves[w[0]], int(d.get("vol", 100)), env)); continue
        if line.startswith("pattern "): cur = line[8:].split(":")[0].strip(); pats[cur] = []; continue
        if line.startswith("order:"): order = line[6:].split(); cur = None; continue
        pats[cur].append([c.strip() for c in line.split("|")])
    rows = [r for name in order for r in pats[name]]
    return rate, tempo, insts, rows
def render(text, extra=4000):
    rate, tempo, insts, rows = parse(text)
    names = [i[0] for i in insts]
    start = lambda r: r * rate * 15 // tempo
    total = start(len(rows)) + extra
    voices = {}
    out = []
    ev = {}
    for r, cells in enumerate(rows):
        for c, cell in enumerate(cells):
            if cell in ("-", ""): continue
            ev.setdefault(start(r), []).append((c, cell))
    for i in range(total):
        for c, cell in ev.get(i, []):
            if cell == "off":
                if c in voices: voices[c].release()
                continue
            w = cell.split(); mhz = note_milli(w[0]); name, wave, vol, env = insts[names.index(w[1])]
            if len(w) > 2: vol = int(w[2][1:])
            v = model.Voice(rate, wave, 1, vol); v.step = (mhz << 32) // (rate * 1000)
            m = lambda n: n * rate // 1000
            v.set_env(m(env[0]), m(env[1]), env[2], m(env[3])); voices[c] = v
        s = sum(v.next() for v in voices.values() if v.on)
        out.append(max(-32768, min(32767, s)))
    done = all(not v.on for v in voices.values())
    return out, total, len(rows), len(rows[0]) if rows else 0, done

def render_to_end(text, cap_seconds=5):
    """what `sfxscli render` writes: every row, then samples until no voice sounds (at most cap_seconds more)"""
    rate, tempo, insts, rows = parse(text)
    names = [i[0] for i in insts]
    start = lambda r: r * rate * 15 // tempo
    body = start(len(rows))
    ev = {}
    for r, cells in enumerate(rows):
        for c, cell in enumerate(cells):
            if cell in ("-", ""): continue
            ev.setdefault(start(r), []).append((c, cell))
    voices = {}
    out = []
    i = 0
    while i < body or (any(v.on for v in voices.values()) and i < body + cap_seconds * rate):
        for c, cell in ev.get(i, []):
            if cell == "off":
                if c in voices: voices[c].release()
                continue
            w = cell.split(); mhz = note_milli(w[0]); name, wave, vol, env = insts[names.index(w[1])]
            if len(w) > 2: vol = int(w[2][1:])
            v = model.Voice(rate, wave, 1, vol); v.step = (mhz << 32) // (rate * 1000)
            m = lambda n: n * rate // 1000
            v.set_env(m(env[0]), m(env[1]), env[2], m(env[3])); voices[c] = v
        out.append(max(-32768, min(32767, sum(v.next() for v in voices.values() if v.on))))
        i += 1
    return out, rate
