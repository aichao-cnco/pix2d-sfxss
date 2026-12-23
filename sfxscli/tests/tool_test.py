#!/usr/bin/env python3
"""The tool sfxscli (it needs the engine sfxss: the folder next to this one, or SFXSS=...): the help pages (one short screen under 24 lines, a page for each command with USAGE, FLAGS, EXAMPLES), every example of a help page runs, wrong words give exit 2 with the line, ^^^^ under the word and the near word,
the work errors give exit 1 with what to do next, `render` writes a WAV file that Python's wave module reads with exactly the samples of the independent model (tests/trkmodel.py), `info` tells what is in a song and in a WAV file.
Run: python3 -I tests/tool_test.py (the last line is PASS n/n)"""
import os, re, subprocess, sys, tempfile, wave, struct
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(here)
jc = os.environ.get("JEXCMP", "jexcmp")
engine = os.path.abspath(os.environ.get("SFXSS", os.path.join(root, "..", "sfxss")))      # the folder of the engine (next to this one by default)
sys.path.insert(0, os.path.join(engine, "tests"))
import trkmodel
tmp = tempfile.mkdtemp(prefix="tool"); exe = os.path.join(tmp, "sfxscli")
r = subprocess.run([jc, "-I", os.path.join(engine, "src"), os.path.join(root, "tools", "sfxscli.jex"), "-o", exe], capture_output=True, text=True)
if r.returncode: print(r.stdout + r.stderr); print("FAILED build"); sys.exit(1)
n = bad = 0
def check(what, ok, extra=""):
    global n, bad
    n += 1
    if not ok: bad += 1; print("FAIL", what, str(extra)[:300])
def run(*a, cwd=None):
    p = subprocess.run([exe] + list(a), capture_output=True, text=True, timeout=120, cwd=cwd); return p.returncode, p.stdout, p.stderr
songs = os.path.join(here, "songs")
# help
code, out, err = run(); check("no words: the short help, exit 0", code == 0 and out.startswith("sfxscli: render songs"), (code, out[:60]))
check("the short help is under 24 lines", len(out.strip().split("\n")) < 24, len(out.split("\n")))
check("it names the commands, the exit codes and what is not done", all(x in out for x in ("render  info  help", "EXIT CODES", "Not yet")))
for flag in ("--help", "-h"): check(flag + " is the same screen", run(flag)[1] == out)
check("--version", run("--version")[1] == "sfxscli 0.1.0\n" and run("-V")[1] == "sfxscli 0.1.0\n")
words = run("--words")[1].split("\n"); check("--words: the first line names the version", words[0] == "# sfxscli 0.1.0"); check("--words lists the commands", words[1:4] == ["render", "info", "help"])
for c in ("render", "info", "help"):
    page = run("help", c)[1]
    check("help " + c + ": the parts in order", [page.find(x) for x in ("USAGE", "EXAMPLES", "SEE ALSO")] == sorted(page.find(x) for x in ("USAGE", "EXAMPLES", "SEE ALSO")) and "USAGE" in page and "EXAMPLES" in page and "SEE ALSO" in page)
    check("help " + c + ": lines under 80 columns", all(len(l) < 80 for l in page.split("\n")), max(len(l) for l in page.split("\n")))
    check("sfxscli " + c + " --help is the same page", c == "help" or run(c, "--help")[1] == page)
check("help with no command prints every page", all(x in run("help")[1] for x in ("sfxscli render SONG.trk", "sfxscli info FILE", "sfxscli help [COMMAND]")))
check("FLAGS in the pages that have flags", "FLAGS" in run("help", "render")[1] and "FLAGS" in run("help", "info")[1])
# every example of every page runs (in a folder with the files that they name)
work = os.path.join(tmp, "w"); os.makedirs(work)
open(os.path.join(work, "song.trk"), "w").write(open(os.path.join(songs, "one_note.trk")).read())
for c in ("render", "info"):
    page = run("help", c)[1]; ex = page.split("EXAMPLES\n")[1].split("\n\n")[0]
    for line in ex.split("\n"):
        line = line.strip()
        if not line.startswith("sfxscli "): continue
        if "song.wav" in line and "info" in line: continue   # the file exists only after render
        code, o, e = run(*line.split()[1:], cwd=work)
        check("example runs: " + line, code == 0, (code, e))
code, o, e = run("info", "song.wav", cwd=work); check("info song.wav after the render examples", code == 0 and "samples:   3000" in o, (code, o, e))
# wrong words: exit 2, the line, ^^^^ under the word, the near word, the options, where to read on
code, o, e = run("rendr", "song.trk")
check("wrong command: exit 2, stdout empty", code == 2 and o == "")
check("wrong command: the whole message", e == 'sfxscli: this is not a command: rendr\n  sfxscli rendr song.trk\n          ^^^^^\ndid you mean:  sfxscli render\noptions:  render info help\nsee: sfxscli --help\n', e)
code, o, e = run("render", "song.trk", "--outpt", "a.wav")
check("wrong flag: the whole message", code == 2 and e == 'sfxscli: render: this flag is not known\n  sfxscli render song.trk --outpt a.wav\n                          ^^^^^^^\ndid you mean:  --output\noptions:  -o --output -h --help\nsee: sfxscli --help\n', e)
code, o, e = run("help", "nope"); check("help of a word that is not a command", code == 2 and "^^^^" in e and "options:  render info help" in e and "did you mean" not in e, e)
code, o, e = run("zzzzzz"); check("a word far from every command has no suggestion", code == 2 and "did you mean" not in e and "^^^^^^" in e, e)
code, o, e = run("render", "a.trk", "b.trk"); check("two songs", code == 2 and "one song only" in e and "^^^^^" in e, e)
code, o, e = run("render", "song.trk", "-o"); check("a missing value says which flag needs it and the shortest form", code == 2 and e == 'sfxscli: render: -o needs a file name\nthe shortest working form:  sfxscli render song.trk -o song.wav\nsee: sfxscli help render\n', e)
code, o, e = run("render"); check("render with no words", code == 2 and "the song file is missing" in e and "shortest working form" in e, e)
code, o, e = run("render", "song.trk"); check("render with no output", code == 2 and "the output file is missing" in e and "sfxscli render song.trk -o song.wav" in e, e)
code, o, e = run("info"); check("info with no file", code == 2 and "the file is missing" in e, e)
# errors of the work: exit 1 and what to do
code, o, e = run("render", "nope.trk", "-o", "x.wav", cwd=work); check("a file that is not there", code == 1 and e.startswith("sfxscli: cannot read nope.trk\n") and "see: sfxscli help render" in e, e)
open(os.path.join(work, "bad.trk"), "w").write("inst a: square\npattern P:\n  x9 a\norder: P\n")
code, o, e = run("render", "bad.trk", "-o", "x.wav", cwd=work); check("a song with a mistake", code == 1 and e.startswith("sfxscli: bad.trk: line 3: this is not a note: x9\n"), e)
code, o, e = run("render", "song.trk", "-o", "/nonexistent-folder/x.wav", cwd=work); check("an output that cannot be written", code == 1 and e.startswith("sfxscli: cannot write /nonexistent-folder/x.wav\n"), e)
open(os.path.join(work, "x.txt"), "w").write("hi"); code, o, e = run("info", "x.txt", cwd=work); check("info of another kind of file", code == 1 and "must end in .trk or .wav" in e, e)
open(os.path.join(work, "t.wav"), "wb").write(b"RIFFxxxx" + b"junk" * 20); code, o, e = run("info", "t.wav", cwd=work); check("info of a broken wav", code == 1 and "not a 16-bit PCM WAV file" in e, e)
# render against the model, for every song of the tests
for f in sorted(os.listdir(songs)):
    text = open(os.path.join(songs, f)).read(); samples, rate = trkmodel.render_to_end(text)
    p = os.path.join(tmp, f + ".wav"); code, o, e = run("render", os.path.join(songs, f), "-o", p)
    with wave.open(p, "rb") as w:
        got = list(struct.unpack("<%dh" % w.getnframes(), w.readframes(w.getnframes()))); hdr = (w.getnchannels(), w.getsampwidth(), w.getframerate())
    check("render " + f + ": header", code == 0 and hdr == (1, 2, rate), (code, hdr))
    check("render " + f + ": every sample equals the model (%d samples)" % len(samples), got == samples, (len(got), len(samples)))
    check("render " + f + ": the message", o == "wrote %s: %d samples, %d.%03d s, %d Hz\n" % (p, len(samples), len(samples) * 1000 // rate // 1000, len(samples) * 1000 // rate % 1000, rate), o)
# info of a song, by hand: one_note is 3 rows at 120 beats a minute = 3000 samples at 8000 Hz = 0.375 s
code, o, e = run("info", os.path.join(songs, "one_note.trk")); f = os.path.join(songs, "one_note.trk")
check("info of a song", o == "file:      %s\ntitle:     (none)\nrate:      8000 Hz\ntempo:     120 beats a minute\nchannels:  1\nrows:      3\nlength:    0.375 s (until the last row begins)\n" % f, o)
code, o, e = run("info", os.path.join(songs, "two_voices.trk")); check("info of a song with a title: 12 rows of 1000 samples = 1.500 s", "title:     Two voices" in o and "rows:      12" in o and "length:    1.500 s" in o and "channels:  3" in o, o)
code, o, e = run("info", os.path.join(songs, "fast_saw.trk")); check("info at another rate and tempo: 10 rows at 187 and 22050 Hz = 10 * 22050 * 15 / 187 = 17687 samples = 0.802 s", "rate:      22050 Hz" in o and "tempo:     187 beats a minute" in o and "length:    0.802 s" in o, o)
subprocess.run(["rm", "-r", tmp])
print("PASS %d/%d" % (n - bad, n) if not bad else "FAILED %d of %d" % (bad, n)); sys.exit(1 if bad else 0)
