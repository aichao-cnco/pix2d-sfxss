<div align="center">

# sfxss

**A sound engine in Jex for games and operating systems.**
A mixer and a synthesizer that compute 16-bit samples into a buffer you give them: no heap, no system calls in the core.

[About](#about) · [Getting started](#getting-started) · [Usage](#usage) · [Project structure](#project-structure) · [Roadmap](#roadmap) · [Plan](docs/PLAN.md) · [Changelog](CHANGELOG.md)

</div>

## About

sfxss is one engine project: a core that makes the samples, a song player, and (later) the sinks that carry the samples to a speaker. The tools that use it are separate projects with their own names (`sfxscli` on the command line; a window version later).

**What is in it today**

* **Core** (`src/sfxcore.j`): a mixer of 8 voices (mono, 16-bit, clipped to -32768 .. 32767); square, triangle, saw and noise waves; PCM voices from memory at any speed with volume and loop; ADSR envelopes, a gate that closes by itself, pitch sweeps; six ready sound effects (beep, laser, jump, coin, explosion, power-up); a WAV header reader; a hash for golden tests.
* **File layer** (`src/wavio.j`): write and read WAV files (outside the core, it makes system calls).
* **Tests** (`tests/`): numbers worked out by hand, an independent model written from the rules, and Python's `wave` module as the judge of the WAV files.

**Design points**

* The core is pure computing: fixed global tables, no heap, no system call. It can be built for a bare machine, so the same code can sit under a game or inside a kernel.
* Whole numbers only: the phase is a 32-bit number, the envelope levels are 16.16 fixed point. The same program gives the same samples on every machine.
* Every sound can be tested exactly: a square wave of 1000 Hz at 8000 Hz is 8 samples a period, four at +20000 and four at -20000.
* Speed will be counted in instructions, not milliseconds.

## Built with

* [Jex](https://github.com/C2k-studio/Jexcmp) and its compiler `jexcmp`; the standard library only.
* Python 3 for the tests that compare with an independent model and with the `wave` module.

## Getting started

**Prerequisites:** the compiler `jexcmp` on the `PATH` and `python3`. If your libraries are not found, set `JCMP_LIB` to the folder of the standard library.

**Build and test**

```
sh tests/run.sh
```

```
player_test.jex: PASS 23/23
sfxcore_test.jex: PASS 73/73
sfxsynth_test.jex: PASS 57/57
fx_test.py: PASS 18/18
trk_test.py: PASS 149/149
wavio_test.py: PASS 21/21
all tests passed
```

**Build a program with it:** there is nothing to install; the engine is the source files of `src/`. Compile with that folder as `-I`:

```
jexcmp -I src my_game.jex -o my_game
```

## Usage

**A first example**

```jex
#import <stdlib>
#import "sfxcore"

i16 out[16];

void main() {
    Sfx::init(8000);                    // 8000 samples a second
    Sfx::square(0, 1000, 100);          // voice 0: a square wave of 1000 Hz, volume 100
    Sfx::mix((i16^)@out, 16);           // 16 samples: 4 high, 4 low, 4 high, 4 low
    jout << out[0] << " " << out[4] << "\n";
}
```

It prints:

```
20000 -20000
```

**Sound effects**

```jex
#import <stdlib>
#import "sfxcore"

i16 out[8000];

void main() {
    Sfx::init(8000);
    Sfx::fx(0, Sfx::FX_BEEP());             // the beep: 880 Hz, 150 ms
    Sfx::mix((i16^)@out, 8000);             // one second
    jout << Sfx::hash((i16^)@out, 8000) << " " << Sfx::voices() << "\n";
}
```

It prints the hash of the second of samples (the number that `tests/fx_test.py` also gets from its independent model) and `0` voices still on, because the beep ended:

```
553042920 0
```

The other recipes are `FX_LASER`, `FX_JUMP`, `FX_COIN`, `FX_EXPLOSION` and `FX_POWERUP`. All the calls are in [docs/use](docs/use/README.md).

**The tracker:** a song is text (`.trk`, described in [docs/TRK.md](docs/TRK.md)): instruments, patterns of rows with one cell for each channel, an order.

```jex
#import <stdlib>
#import "trk"

i16 out[2000];

void main() {
    String text = "inst a: square env=0,0,100,0\npattern P:\n  a4 a\n  off\norder: P\n";
    String e = Trk::load(text);
    if e.len > 0 { jout << e << "\n"; return; }
    Player::render((i16^)@out, 2000);
    jout << out[0] << " " << out[10] << " " << out[1000] << " " << Player::done() << "\n";
}
```

At 120 beats a minute a row is 1000 samples at 8000 Hz: the note A4 (440 Hz) sounds in row 0 (10 samples high, 9 low, ...) and `off` stops it at row 1. It prints:

```
20000 -20000 0 true
```

**The command-line tool** is a separate project, `sfxscli` (a folder next to this one): it turns a song into a WAV file (`sfxscli render song.trk -o song.wav`) and looks inside songs and sound files (`sfxscli info`). This project is only the engine.

## Project structure

```
sfxss/
├── README.md              this page
├── CHANGELOG.md           every change with names and numbers
├── .gitignore
├── docs/
│   ├── PLAN.md            the layers, the decisions, the steps
│   ├── TRK.md             the text format of songs (.trk)
│   ├── use/README.md      the calls of the core and of the file layer
│   └── learn/README.md    the lessons (none written yet)
├── src/
│   ├── sfxcore.j          the core: voices, waves, envelopes, sweeps, recipes, mixer, hash, WAV header
│   ├── player.j           the sequencer core: rows, events, tempo, render
│   ├── trk.j              the text format .trk: read a song into the player
│   └── wavio.j            the file layer: write and read WAV files
└── tests/
    ├── run.sh             runs every test
    ├── sfxcore_test.jex   the mixer and the pcm voice, by hand
    ├── sfxsynth_test.jex  waves, envelopes, hold, sweep, noise
    ├── fx_test.py         the six recipes against the model at 3 rates
    ├── fx_cases.jex       the program that fx_test.py runs
    ├── player_test.jex    the player: timing of rows, notes on and off, by hand
    ├── trk_test.py        songs against the model, the notes, the error texts
    ├── trk_cases.jex      the program that trk_test.py runs
    ├── trkmodel.py        an independent model of the format and the player
    ├── songs/             songs for the tests
    ├── wavio_test.py      WAV files against Python's wave module
    ├── wavio_cases.jex    the program that wavio_test.py runs
    └── model.py           an independent model of the voices
```

## Roadmap

- [x] **A0** the core mixer and the WAV voice
- [x] **A1** synthesis, envelopes, sound-effect recipes
- [x] **A2** the tracker format `.trk` and its player
- [x] **A3, first part** the command-line tool, in its own project `sfxscli` (`render`, `info`)
- [ ] **A3, rest** the sinks for Linux and an app (and `sfxscli play` on top of them)
- [ ] **A4** a bare-metal sink: the PC speaker
- [ ] **A5** decoders (OGG, MP3) as voices
- [ ] pan, master gain, limiter, the sine wave, filters (from the plan, not in the code yet)

## Contributing

Questions and ideas: open an issue. A change comes with a test whose numbers are worked out by hand or come from an independent model, and a line in `CHANGELOG.md` with the names and the numbers before and after.

## License
MIT, see [../LICENSE](../LICENSE).

## Contact

Open an issue in this repository.
