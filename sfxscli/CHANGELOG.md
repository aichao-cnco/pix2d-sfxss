# Changelog of sfxscli

## 0.1.5
* **Added: `sfxscli fx ... --reverb D1,D2,D3,FEEDBACK,MIX`** (a room of three echo lines, `Fxa::reverb` of the refreshed `lib/sfxfx.j`: 59 checks of the engine); it runs after `--echo` and before `--softclip`; a wrong number of values is exit 2.
* **Fixed: `--reverse` after `--speed` used the old length** (`Fxa::reverse(sam, n)` instead of the new length `nn`: the effect worked on the wrong range of the shorter buffer): found by reading the code while adding `--reverb`.
* **Added: 3 lines of checks in `test.sh`** (an impulse of 1000 with `--reverb 4,6,10,50,100`: 1000, 0 at 3, 166 at 4 and 6, 83 at 8, 166 at 10, 125 at 12; `--reverb` with 3 values is exit 2; a ramp 0..1500 with `--speed 200 --reverse` has 8 samples, the first 1500 and the last 0).

## 0.1.4
* **Added: `sfxscli fx` works on a STEREO file** (each channel gets the effects on its own, the channels stay apart; the file is written with 2 channels): before, a stereo file was refused. Needs the new `Wavio::write_ch(path, samples, frames, rate, channels)` of `lib/wavio.j` (sfxss; its mono `write` is the same as before).
* **Added: 6 lines of checks in `test.sh`** on a stereo file made by hand (8 frames of left 1000 / right 2000): `--gain 50` gives left 500 and right 1000 with 2 channels and 8 frames; `--speed 200` gives 4 frames with the channels apart (1000 and 2000).

## 0.1.3
* **Added: `sfxscli fx ... --speed PCT`** (25 to 400: play faster or slower; the length and the pitch change together, made with `Fxa::resample`): `--speed 200` halves the length and goes an octave up.
* **Added: 3 checks in `test.sh`** (`--speed 200` on 16 samples gives 8 samples at 8000 Hz and a flat signal stays flat; `--speed 50` gives 32; `--speed 900` is exit 2). Measured on the pitch demo (28,000 samples, 440 Hz in the first second): `--speed 200` writes 14,000 samples and the first 0.5 s measure 878 Hz.

## 0.1.2
* **Added: `sfxscli fx IN.wav -o OUT.wav [--gain PCT] [--lowpass A] [--highpass A] [--tremolo PERIOD,DEPTH] [--echo DELAY,FEEDBACK,MIX] [--softclip T] [--bitcrush BITS] [--downsample K] [--reverse] [--fade FROM,TO] [--normalize PEAK]`**: effects on a mono 16-bit WAV file with the engine's `Fxa` (`lib/sfxfx.j`, new in `lib/`), applied in the order of the line, whole numbers only; a stereo file is refused with a message (mono only for now). `sfxscli help fx` / `fx --help` show the page; `--words` lists `fx`.
* **Fixed: the first line of `--words` said `# sfxscli 0.1.0` while the tool is 0.1.1** (the release script only changes `sfxscli X` strings written the same way).
* **Added: 12 lines of checks in `test.sh`** on a WAV made by hand (16 samples of 1000 at 8000 Hz): `--gain 50` gives 500 everywhere, `--echo 4,50,100` gives 1000 at sample 3 and 1500 at sample 4, `--bitcrush 8 --reverse` gives 768, a missing `-o`, a wrong flag exit 2, the help page: `sfxscli test: ok`. Measured on the pitch demo (28,000 samples): `fx --echo 2400,45,60 --fade 100,0 --normalize 20000` writes a file with the same length and rate.

## 0.1.1
* **Changed: the engine sfxss 0.4.0 in `lib/`**: the `.trk` format has a `sine` wave (`inst sn: sine vol=80 env=...`); master gain, limiter and stereo pan exist in the engine (the tool renders mono); a song `examples/sine_scale.trk`.

## 0.1.0
* **First release in cnf** (`cnf install sfxscli`): the tool of the engine `sfxss` as a project of its own; the engine source is copied into `lib/` so that it builds with `sh build.sh`; see the repository pix2d-sfxss of the author for the history.
