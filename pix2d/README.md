<div align="center">

# pix2d

**A small 2.5D pixel engine for Jex.**
Models are stacks of flat slices, drawn one above the other, turned, shaded and outlined. It runs on the CPU first, with shaders to come.

[About](#about) · [Getting started](#getting-started) · [Usage](#usage) · [Project structure](#project-structure) · [Roadmap](#roadmap) · [Contributing](#contributing) · [License](#license)

</div>

---

## About

`pix2d` turns a pile of flat pixel slices (a *stack*) into a picture that looks three-dimensional: the sprite-stacking technique. It is **only the engine** (a library). To use it from a terminal there is the separate tool [`pixscli`](../pixscli/) (and a window version is planned).

* **the core** (`src/pix2d.j`): the `Stack`, the readers (`.ascii` text files and PNG strips), the turning, scaling, shading and outline, the `Frame` you draw on, and pictures as text for a terminal;
* **the tests** (`tests/`, `test.sh`): every value is worked out by hand or by an independent Python model.

Design points: whole numbers only (every machine draws the same dots), no hidden dependencies (the standard library and `<png>`), light to install (one source file), pictures can go **in** and **out** as plain text.

### Built with

* [Jex](https://github.com/C2k-studio/Jexcmp), the language and its compiler `jexcmp` (it makes the executable itself: no other tool is needed)
* the library `png` (reads PNG strips), from [Jexcmp-libs](https://github.com/C2k-studio/Jexcmp-libs)

<div align="center">

![Three stacks (a disc, a tree, a tower) turned by 0, 45, 90 ... 315 degrees, shaded and outlined by pix2d](docs/images/gallery.png)

*Three stacks of `examples/` (`disc.ascii`, `tree.ascii`, `tower.ascii`), each at 8 angles, shaded from 55% (bottom slice) to 100% (top slice) and outlined. Made by `examples/gallery.jex`, 61 lines of Jex on top of the engine; nothing but the CPU drew it.*

</div>

## Getting started

### Prerequisites

* `jexcmp` 1.2.49 or newer (Linux ARM64; the library also builds for x86-64 with `-target x64`)
* the library `png` (and its `deflate`) on the library path

### Build and test

```sh
git clone <this repository> pix2d && cd pix2d
export J2K_PATH=$PWD/src:$HOME/Jcmp-libs/libs      # this engine + the libraries
sh test.sh jexcmp                                   # the library test and the tool test
```

```
pix2d test: ok
```

## Usage

### Look at a stack

Use the tool [`pixscli`](../pixscli/): `pixscli info examples/disc.ascii`, `pixscli show examples/disc.ascii --angle 45 --outline --mode color`.

### Use it in a program

```jex
#import <stdlib>
#import <deflate>
#import <png>
#import <pix2d>

fnv main() {
    Result<Stack, Error> r = Pix2d::from_ascii(Fs::read_text("examples/disc.ascii").unwrap());
    Stack s = r.take();
    Sprite sp = Render::stack(@s, 30, 2, 60);        // angle, scale, darkest percent
    sp.outline(0x000000ff);
    Frame screen = Frame::make(160, 90);
    screen.clear(0x202040ff);
    sp.draw(@screen, 80, 70);                        // the standing dot goes to (80, 70)
    jout << screen.to_ansi();
}
```

### The `.ascii` format

A stack you can write in any editor: one character is one dot.

```
pix2d-ascii 1
size 4 4 2            # W H N: width, height, number of slices (slice 0 is the bottom)
height 1              # how many dots one slice goes up
palette
  . = transparent
  r = #d03030
  w = #f0f0f0
end
slice 0
.rr.
rrrr
rrrr
.rr.
slice 1
....
.ww.
.ww.
....
```

An error names the line and the column: `pix2d: line 12 column 3: the character 'x' is not in the palette`.

## Project structure

```
pix2d/
├── src/
│   └── pix2d.j            the core: Stack, Frame, Sprite, Render, Pix2d readers
├── tests/
│   └── pix2d_test.jex     61 checks (worked out by hand and by a Python model)
├── examples/
│   ├── disc.ascii         a 6 x 6 x 3 example stack
│   ├── tree.ascii         a 9 x 9 x 12 tree
│   ├── tower.ascii        an 8 x 8 x 10 tower
│   └── gallery.jex        renders the three at 8 angles into one picture (PPM on the standard output)
├── docs/
│   ├── PLAN.md            the plan of the whole engine, the speed numbers, the decisions
│   └── images/gallery.png the picture above
├── test.sh                runs the library test and the tool test
├── CHANGELOG.md           every change, with names and numbers
└── README.md
```

## Roadmap

- [x] **X0** the stack, the `.ascii` reader, the PNG strip reader, a frame to draw on
- [x] **X1** turning (no holes), scaling, shading, outline, sprites, pictures as text
- [ ] **X2** baked rotations (a sprite sheet of 64 angles: about 30 to 50 times faster to draw), a list of only the lit dots, animation
- [ ] **X3** importers for `.vox` and `.obj`, a tool command to convert to a `.cge` file
- [ ] **X4** `.glb`
- [ ] **X5** export for games (a shared library, a sample game folder)
- [ ] **X6** the same drawing on the GPU with shaders; **X7** shader functions written in Jex
- [ ] **X8** a preview in a window

Speed today (measured, a 32 x 32 x 20 stack): about 1.9 ms to draw. See `docs/PLAN.md` for why, and how X2 fixes it.

## Contributing

Open an issue or a pull request. Keep the changes small, add a test with a value worked out by hand, and add a line to `CHANGELOG.md` with the names of what changed.

## License
MIT, see [../LICENSE](../LICENSE).

## Contact

The author's GitHub account (to be filled in when the repository is published).
