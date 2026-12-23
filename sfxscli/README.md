<div align="center">

# sfxscli

**The command-line tool of the sound engine sfxss.**
Turn a song written as text into a WAV file, and look inside songs and sound files.

[About](#about) · [Getting started](#getting-started) · [Usage](#usage) · [Project structure](#project-structure) · [Roadmap](#roadmap) · [Changelog](CHANGELOG.md)

</div>

## About

`sfxss` is the engine (a mixer, a synthesizer and a song player that compute samples); `sfxscli` is a separate project that uses it from a terminal. A song is a text file (`.trk`, the format is described in the engine's `docs/TRK.md`).

* `sfxscli render` plays a song into a WAV file.
* `sfxscli info` tells what is in a song or a WAV file.
* The help follows the command-line standard: one short screen, a page for each command, and when you type a wrong word the tool shows your line, marks the word with `^^^^` and tells the near word.

## Built with

* [Jex](https://github.com/C2k-studio/Jexcmp) and its compiler `jexcmp`.
* The engine `sfxss` (a sibling project, found with the compiler option `-I ../sfxss/src`).
* Python 3 for the tests.

## Getting started

**Prerequisites:** `jexcmp` on the `PATH`, `python3`, and the engine in the folder `../sfxss` (or the folder named by `SFXSS`). If your libraries are not found, set `JCMP_LIB` to the folder of the standard library.

**Build**

```
jexcmp -I ../sfxss/src tools/sfxscli.jex -o sfxscli
```

**Test**

```
sh tests/run.sh
```

```
tool_test.py: PASS 50/50
all tests passed
```

## Usage

```
./sfxscli render ../sfxss/tests/songs/one_note.trk -o one.wav
./sfxscli info one.wav
```

```
wrote one.wav: 3000 samples, 0.375 s, 8000 Hz
file:      one.wav
format:    16-bit PCM, 1 channel(s)
rate:      8000 Hz
samples:   3000
length:    0.375 s
```

A wrong word:

```
./sfxscli rendr song.trk
```

```
sfxscli: this is not a command: rendr
  sfxscli rendr song.trk
          ^^^^^
did you mean:  sfxscli render
options:  render info help
see: sfxscli --help
```

(The error goes to the error output and the exit code is 2.) `./sfxscli` alone shows one screen of help and `./sfxscli help render` the page of a command. All the words are in [docs/use.md](docs/use.md).

## Project structure

```
sfxscli/
├── README.md          this page
├── CHANGELOG.md       every change with names and numbers
├── .gitignore
├── docs/
│   └── use.md         the commands, the exit codes, what is not done
├── tools/
│   └── sfxscli.jex    the tool: render, info, help
└── tests/
    ├── run.sh         runs the tests
    ├── tool_test.py   help, wrong words, every example, render against the engine's model, info
    └── songs/         three songs for the tests
```

## Roadmap

- [x] `render` and `info`, help pages and errors by the standard
- [ ] `play` (when the engine has a sink for Linux)
- [ ] `--json`, completion for bash and zsh
- [ ] move to the command-line library when it can carry it
- [ ] a window version (`sfxsgui`, the name is not decided)

## Contributing

Questions and ideas: open an issue. A change comes with a test and a line in `CHANGELOG.md`.

## License
MIT, see [../LICENSE](../LICENSE).

## Contact

Open an issue in this repository.
