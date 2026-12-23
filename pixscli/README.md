<div align="center">

# pixscli

**The command line tool of the [pix2d](../pix2d/) engine: look at a stack of pixel slices in the terminal.**

[About](#about) · [Getting started](#getting-started) · [Usage](#usage) · [Project structure](#project-structure) · [Roadmap](#roadmap) · [License](#license)

</div>

---

## About

`pix2d` is the engine (a library: stacks of flat slices, turning, scaling, shading, outlines). `pixscli` is a separate program that uses it from the command line:

* `pixscli info FILE`: what a stack is (size, slices, lit dots)
* `pixscli show FILE`: draw it turned, scaled, shaded, outlined, as letters, as characters by brightness, or in colour
* `pixscli spin FILE`: draw it at 8 angles
* `pixscli help [COMMAND]`: a page for each command

It reads `.ascii` files (and PNG strips with `--slices N`). A window version (`pixsgui`) is planned.

### Built with

* [Jex](https://github.com/C2k-studio/Jexcmp) (`jexcmp`)
* the engine [pix2d](../pix2d/) (found by the compiler path)

## Getting started

### Prerequisites

* `jexcmp` 1.2.49 or newer, the library `png`, and the engine `pix2d` in the folder next to this one (or `PIX2D=/path/to/pix2d`)

### Build and test

```sh
export J2K_PATH=../pix2d/src:$HOME/Jcmp-libs/libs
jexcmp tools/pixscli.jex -o pixscli
sh test.sh jexcmp                                   # prints: pixscli test: ok
```

## Usage

```sh
./pixscli info examples/disc.ascii
```
```
examples/disc.ascii: 6 x 6 x 3 (width x height x slices), 60 lit dots of 108, a slice goes up 1 dot(s)
```
```sh
./pixscli show examples/disc.ascii
```
```
......aa......
.....aaaa.....
....baaaab....
....bbaabb....
....bbbbbb....
.....bbbb.....
......bb......
```
```sh
./pixscli show examples/disc.ascii --angle 45 --scale 2 --dark 60 --outline --mode color
./pixscli spin examples/disc.ascii
```

A wrong word says what is wrong, marks it and names the word that was meant (exit code 2):

```
pixscli: unknown word "shw"

  pixscli shw
          ^^^

did you mean:  pixscli show

words: info show spin help
see: pixscli help
```

Exit codes: 0 ok, 1 an error of the work (a missing file), 2 wrong words.

## Project structure

```
pixscli/
├── tools/
│   └── pixscli.jex      the tool
├── examples/
│   └── disc.ascii       a 6 x 6 x 3 stack
├── test.sh              words, errors, exit codes, the lines it prints
├── CHANGELOG.md
└── README.md
```

## Roadmap

- [x] `info`, `show`, `spin`, `help`
- [ ] `bake` (a sheet of rotations) and `convert` (to `.cge`), after the engine steps X2 and X3
- [ ] `--json` and shell completion
- [ ] the window version `pixsgui`

## License
MIT, see [../LICENSE](../LICENSE).
