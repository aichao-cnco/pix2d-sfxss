#!/usr/bin/env python3
"""The sound-effect recipes of sfxcore against the independent model tests/model.py (written from the rules in the header): the hash, the first and the last sample and the number of voices still on, for each recipe at 8000, 22050 and 44100 Hz.
Run: python3 -I tests/fx_test.py (the last line is PASS n/n)"""
import os, subprocess, sys, tempfile
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(here); sys.path.insert(0, here)
import model
jc = os.environ.get("JEXCMP", "jexcmp")                     # the compiler, from PATH (JCMP_LIB, if the libraries are not found, is taken from the environment)
env = dict(os.environ)
tmp = tempfile.mkdtemp(prefix="fxt"); exe = os.path.join(tmp, "cases")
r = subprocess.run([jc, "-I", os.path.join(root, "src"), os.path.join(here, "fx_cases.jex"), "-o", exe], env=env, capture_output=True, text=True)
if r.returncode: print(r.stdout + r.stderr); print("FAILED build"); sys.exit(1)
n = bad = 0
for rate, count in ((8000, 8000), (22050, 8000), (44100, 8000)):
    for fx in range(1, 7):
        m = model.mix([model.fx(rate, fx)], count) if False else None
        v = model.fx(rate, fx); samples = model.mix([v], count)
        want = "%d %d %d %d" % (model.fnv(samples), samples[0], samples[-1], 1 if v.on else 0)
        got = subprocess.run([exe, str(rate), str(fx), str(count)], capture_output=True, text=True, timeout=60).stdout.strip()
        n += 1
        if got != want: bad += 1; print("FAIL recipe", fx, "at", rate, "got", got, "want", want)
subprocess.run(["rm", "-r", tmp])
print("PASS %d/%d" % (n - bad, n) if not bad else "FAILED %d of %d" % (bad, n)); sys.exit(1 if bad else 0)
