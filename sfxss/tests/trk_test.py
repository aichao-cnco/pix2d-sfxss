#!/usr/bin/env python3
"""The tracker: songs of tests/songs/ are read and played by Jex and by tests/trkmodel.py (an independent model written from the rules of the format); the hash of the whole song, its length, rows, channels and "done" must be the same.
The names of the notes are checked against the equal-temperament formula (440 Hz at A4) for all 120 notes, and the error messages against the texts that the format promises. Run: python3 -I tests/trk_test.py (the last line is PASS n/n)"""
import os, subprocess, sys, tempfile
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(here); sys.path.insert(0, here)
import model, trkmodel
jc = os.environ.get("JEXCMP", "jexcmp")
env = dict(os.environ)
tmp = tempfile.mkdtemp(prefix="trkt"); exe = os.path.join(tmp, "cases")
r = subprocess.run([jc, "-I", os.path.join(root, "src"), os.path.join(here, "trk_cases.jex"), "-o", exe], env=env, capture_output=True, text=True)
if r.returncode: print(r.stdout + r.stderr); print("FAILED build"); sys.exit(1)
n = bad = 0
def check(what, ok, extra=""):
    global n, bad
    n += 1
    if not ok: bad += 1; print("FAIL", what, str(extra)[:300])
def run(*a): return subprocess.run([exe] + [str(x) for x in a], capture_output=True, text=True, timeout=60).stdout.strip()
songs = os.path.join(here, "songs")
for f in sorted(os.listdir(songs)):
    text = open(os.path.join(songs, f)).read()
    samples, total, rows, ch, done = trkmodel.render(text)
    want = "ok %d %d %d %d %s" % (model.fnv(samples), total, rows, ch, "true" if done else "false")
    check("song " + f, run("hash", os.path.join(songs, f)) == want, (run("hash", os.path.join(songs, f)), want))
# the notes: all of c0 .. b9 against the formula, and the rule of the table
names = ["c", "c#", "d", "d#", "e", "f", "f#", "g", "g#", "a", "a#", "b"]
for o in range(10):
    for k, nm in enumerate(names):
        midi = 12 * (o + 1) + k
        exact = 440000 * 2 ** ((midi - 69) / 12)
        got = int(run("milli", "%s%d" % (nm, o)))
        check("note %s%d" % (nm, o), got == trkmodel.note_milli("%s%d" % (nm, o)) and abs(got - exact) <= 1 + 0.5 * 2 ** max(o - 4, 0), (got, exact))
check("a4 is 440 Hz", run("milli", "a4") == "440000"); check("a flat is a sharp below", run("milli", "ab4") == run("milli", "g#4")); check("bb3 is a#3", run("milli", "bb3") == run("milli", "a#3")); check("b3 is not a flat", run("milli", "b3") == str(493883 >> 1))
for bad_name in ("h4", "c", "c10", "cb", "c##4", "4c", "", "cc4"): check("not a note: %r" % bad_name, run("milli", bad_name if bad_name else "''") in ("-1", ""), run("milli", bad_name))
# errors
def song(text):
    p = os.path.join(tmp, "s.trk"); open(p, "w").write(text); return run("hash", p)
base = "inst a: square\n"
cases = [
 ("inst x: wobble\n", "error line 1: the wave is square, triangle, saw, sine or noise, not wobble"),
 ("tempo: 5\n", "error line 1: tempo: a whole number from 20 to 400 was expected"),
 ("rate: 100\n", "error line 1: rate: a whole number from 4000 to 48000 was expected"),
 (base + "pattern P:\n  c4 a\n", "error line 0: there is no `order:` line"),
 (base + "pattern P:\n  c4 a\norder: Z\n", "error line 4: the pattern Z does not exist"),
 (base + "pattern P:\n  x9 a\norder: P\n", "error line 3: this is not a note: x9"),
 (base + "pattern P:\n  c4 b\norder: P\n", "error line 3: an instrument was expected after the note c4"),
 (base + "pattern P:\n  c4 a v0\norder: P\n", "error line 3: the volume is v1 to v100, not v0"),
 (base + "pattern P:\n  c4 a | c4 a\n  c4 a\norder: P\n", "error line 4: this row has 1 cells, the song has 2 channels"),
 ("c4 lead\n", "error line 1: a row outside a pattern, or a word that is not known: c4 lead"),
 ("inst a: square vol=0\n", "error line 1: vol is 1 to 100"),
 ("inst a: square env=1,2,3\n", "error line 1: env=attack,decay,sustain,release: four whole numbers"),
 ("inst a: square env=1,2,300,4\n", "error line 1: the sustain is 0 to 100"),
]
for text, want in cases: check("error: " + want[:60], song(text) == want, (song(text), want))
many = "".join("inst i%d: square\n" % i for i in range(17))
check("17 instruments are refused", song(many) == "error line 17: more than 16 instruments", song(many))
subprocess.run(["rm", "-r", tmp])
print("PASS %d/%d" % (n - bad, n) if not bad else "FAILED %d of %d" % (bad, n)); sys.exit(1 if bad else 0)
