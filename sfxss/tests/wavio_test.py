#!/usr/bin/env python3
"""wavio + Sfx::wav_info against Python's wave module: a file that Jex writes must be read by `wave` (channels, width, rate, frames, every sample), and files that `wave` writes (mono 16-bit at several rates, stereo, 8-bit) must be read or refused by Sfx::wav_info.
Run from the folder of the project: python3 -I tests/wavio_test.py (the last line is PASS n/n)"""
import os, struct, subprocess, sys, tempfile, wave
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(here)
jc = os.environ.get("JEXCMP", "jexcmp")                     # the compiler, from PATH (JCMP_LIB, if the libraries are not found, is taken from the environment)
env = dict(os.environ)
tmp = tempfile.mkdtemp(prefix="wavt"); exe = os.path.join(tmp, "cases")
r = subprocess.run([jc, "-I", os.path.join(root, "src"), os.path.join(here, "wavio_cases.jex"), "-o", exe], env=env, capture_output=True, text=True)
if r.returncode: print(r.stdout + r.stderr); print("FAILED build"); sys.exit(1)
n = bad = 0
def check(what, ok, extra=""):
    global n, bad
    n += 1
    if not ok: bad += 1; print("FAIL", what, str(extra)[:300])
def run(*a): return subprocess.run([exe] + [str(x) for x in a], capture_output=True, text=True, timeout=60).stdout.strip()
def sq(i, rate):
    # a square of 1000 Hz: the phase is a 32-bit number that grows by (1000 << 32) // rate; the first half of the circle is high; volume 80 of 20000 is 16000
    phase = (i * ((1000 << 32) // rate)) % (1 << 32)
    return -16000 if phase >> 31 else 16000
for rate, count in ((8000, 100), (22050, 4000), (44100, 3), (8000, 1)):
    p = os.path.join(tmp, "o.wav")
    check("write %d" % rate, run("write", p, rate, count) == "true")
    with wave.open(p, "rb") as w:
        frames = w.readframes(w.getnframes())
        check("header %d" % rate, (w.getnchannels(), w.getsampwidth(), w.getframerate(), w.getnframes()) == (1, 2, rate, count), (w.getnchannels(), w.getsampwidth(), w.getframerate(), w.getnframes()))
        got = list(struct.unpack("<%dh" % count, frames))
        check("samples %d" % rate, got == [sq(i, rate) for i in range(count)])
    out = run("read", p)
    check("read back %d" % rate, out.startswith("ok 44 %d %d 1 " % (count, rate)), out)
for rate, ch, width, ok in ((8000, 1, 2, True), (44100, 2, 2, True), (11025, 1, 1, False)):
    p = os.path.join(tmp, "w.wav")
    with wave.open(p, "wb") as w:
        w.setnchannels(ch); w.setsampwidth(width); w.setframerate(rate)
        w.writeframes((struct.pack("<%dh" % (8 * ch), *range(1, 8 * ch + 1)) if width == 2 else bytes(range(8 * ch))))
    out = run("read", p)
    if ok: check("python wav %d ch %d" % (rate, ch), out.startswith("ok 44 8 %d %d 1 2 3" % (rate, ch)), out)
    else: check("8 bit refused", out == "refused", out)
open(os.path.join(tmp, "x.wav"), "wb").write(b"not a wav file at all, only text" * 3)
check("a text file is refused", run("read", os.path.join(tmp, "x.wav")) == "refused")
check("a missing file is refused", run("read", os.path.join(tmp, "nope.wav")) == "refused")
subprocess.run(["rm", "-r", tmp])
print("PASS %d/%d" % (n - bad, n) if not bad else "FAILED %d of %d" % (bad, n)); sys.exit(1 if bad else 0)
