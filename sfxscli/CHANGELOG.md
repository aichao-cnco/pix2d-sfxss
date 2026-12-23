# Changelog of sfxscli

## Unreleased

* **The tool is its own project** (it was `tools/sfxss.jex` in the engine project): `tools/sfxscli.jex` 0.1.0, a plain main until a command-line library carries it. It finds the engine with `-I ../sfxss/src`.
  * `sfxscli render SONG.trk -o OUT.wav` (mono 16-bit WAV at the rate of the song; the file ends when the last note has faded, at most 5 seconds after the last row), `sfxscli info FILE` (a `.trk`: title, rate, tempo, channels, rows, length; a `.wav`: format, rate, samples, length), `sfxscli help [COMMAND]`, `--help`, `--version`, `--words`.
  * Help by the command-line standard: one short screen (under 24 lines) and a page for each command (USAGE, what happens, FLAGS, EXAMPLES, SEE ALSO, under 80 columns). A wrong word gives exit 2 with the line as typed, `^^^^` under the word, `did you mean:` (at most 2 edits) and the valid words; a missing value or word gives exit 2 with the shortest working form; an error of the work gives exit 1 with what to do next.
  * `tests/tool_test.py` `PASS 50/50`: the short help under 24 lines; every page in order and under 80 columns; every example of every page runs; the whole text of the errors with the exit codes; `render` of every test song gives a file that Python's `wave` reads with exactly the samples of the independent model of the engine (`sfxss/tests/trkmodel.py`); `info` by hand (one_note: 3 rows of 1000 samples at 8000 Hz = 0.375 s; fast_saw: 10 * 22050 * 15 / 187 = 17687 samples = 0.802 s).
  * Not done: `play`, `--json`, completion.
