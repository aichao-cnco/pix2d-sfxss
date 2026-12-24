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
* `pixscli render FILE -o OUT.png`: make a **PNG picture** (one angle, or a row of angles with `--sheet N`)
* `pixscli help [COMMAND]`: a page for each command

It reads `.ascii` files, **MagicaVoxel `.vox` files** and PNG strips (`--slices N`). A window version (`pixsgui`) is planned.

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

### Make a picture of your own model

```sh
./pixscli render examples/house.vox -o house.png --sheet 8 --scale 5 --dark 70 --outline --smooth 3
```
```
house.png: 880 x 155 pixels, 8 angle(s)
```

<div align="center">

![A house from MagicaVoxel (examples/house.vox) at 8 angles, drawn by pixscli](docs/images/house_vox.png)

</div>

Any model you make in [MagicaVoxel](https://ephtracy.github.io/) and save as `.vox`, or any stack you write as `.ascii`, works the same. `--angle DEG` draws one angle, `--scale N` makes every dot N x N pixels, `--smooth N` looks at every dot N x N times (smoother turns), `--bg RRGGBB` sets the background. **`pixscli pixelate PHOTO -o OUT.png --size 96 --colors 24`** turns a photograph (JPEG or PNG) into pixel art (`--dither`, `--saturate`, `--look hd2d`). **`--light DEG`** lights the model from one side (0 right, 90 front, 180 left, 270 behind); **`--look hd2d`** gives the HD-2D look: a shadow under every model, a glow around the bright parts, a blurred distance and dark corners.

A wrong word says what is wrong, marks it and names the word that was meant (exit code 2):

```
pixscli: unknown word "shw"

  pixscli shw
          ^^^

did you mean:  pixscli show

words: info show spin render help
see: pixscli help
```

Exit codes: 0 ok, 1 an error of the work (a missing file), 2 wrong words.

## Project structure

```
pixscli/
├── tools/
│   └── pixscli.jex      the tool
├── examples/
│   ├── disc.ascii       a 6 x 6 x 3 stack
│   └── house.vox        a 10 x 10 x 9 model made for MagicaVoxel
├── docs/images/         the picture of the README
├── tests/png_valid.py   reads the PNG that `render` writes with Python (CRC, size, data)
├── test.sh              words, errors, exit codes, the lines it prints, the PNG files
├── CHANGELOG.md
└── README.md
```

## Roadmap

- [x] `info`, `show`, `spin`, `help`
- [x] `render` (PNG) and the `.vox` reader
- [ ] `bake` (a sheet of rotations) and `convert` (to `.cge`), after the engine steps X2 and X3
- [ ] `--json` and shell completion
- [ ] the window version `pixsgui`

## License

MIT, see [../LICENSE](../LICENSE).
