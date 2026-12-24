<p align="center">
  <img src="media/hero.png" alt="pix2d: an isometric landscape, a sports car and a tower, all made by the engine from code" width="100%" />
</p>

<h1 align="center">pix2d-sfxss</h1>

<p align="center"><b>A 2.5D pixel-art engine and a sound engine, written in <a href="https://github.com/C2k-studio/Jexcmp">Jex</a>.</b><br/>
Whole numbers only: the same program gives the same picture and the same samples on every machine. No GPU, no WebGL, no runtime dependencies.</p>

<p align="center">
  <img alt="licence MIT" src="https://img.shields.io/badge/licence-MIT-18181b?style=flat-square" />
  <img alt="dependencies 0" src="https://img.shields.io/badge/runtime%20dependencies-0-18181b?style=flat-square" />
  <img alt="GPU none" src="https://img.shields.io/badge/GPU-none-18181b?style=flat-square" />
  <img alt="language Jex" src="https://img.shields.io/badge/language-Jex-6d28d9?style=flat-square&labelColor=18181b" />
  <img alt="pix2d tests 124" src="https://img.shields.io/badge/pix2d%20checks-150-18181b?style=flat-square" />
  <img alt="sfxss tests 374" src="https://img.shields.io/badge/sfxss%20checks-374-18181b?style=flat-square" />
</p>

<p align="center">
  <a href="#whats-new">What's new</a> · <a href="#key-features">Features</a> ·
  <a href="#installation-and-requirements">Install</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#graphics-examples">Graphics</a> ·
  <a href="#audio-examples">Audio</a> ·
  <a href="#formats">Formats</a> ·
  <a href="#command-line">CLI</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#performance">Performance</a> ·
  <a href="#testing-and-verification">Tests</a> ·
  <a href="#limitations">Limitations</a> ·
  <a href="#roadmap">Roadmap</a>
</p>

**pix2d** turns small voxel models, text pictures and slice strips into shaded, outlined, lit, turning sprites and isometric scenes on a plain buffer of dots, and writes the result as PNG with its own PNG writer. **sfxss** mixes and synthesises sound into a buffer of 16-bit samples that you give it, plays songs written as text, and writes WAV files. Each has a command line tool (`pixscli`, `sfxscli`). Every picture in this page was made by the engine itself, with the programs in [`pix2d/examples/`](pix2d/examples).

## What's new

The full lists are in [`pix2d/CHANGELOG.md`](pix2d/CHANGELOG.md), [`pixscli/CHANGELOG.md`](pixscli/CHANGELOG.md), [`sfxss/CHANGELOG.md`](sfxss/CHANGELOG.md) and [`sfxscli/CHANGELOG.md`](sfxscli/CHANGELOG.md); every change is a line with the names of the functions, the tests and the numbers.

| Date | Where | What |
|---|---|---|
| 2026-12-24 | sfxss | **Reverb** (`Fxa::reverb`: a room of three echo lines) with an example (`sfxss/examples/reverb_demo.jex`): the dry note is silent after 1 s, with the room it keeps a tail (measured); 59 checks. |
| 2026-12-24 | sfxscli | **`sfxscli fx`**: effects on a mono WAV file from the command line (gain, filters, tremolo, echo, soft clip, bit crush, down-sample, reverse, fade, normalize); `--speed` changes the speed and the pitch; works on stereo files too (`Wavio::write_ch`); `--reverb` adds a room; released as sfxscli 0.1.5. |
| 2026-12-24 | sfxss | **Reverse, mix and resample** (`Fxa::reverse`, `mix_into`, `resample`: pitch up or down) with a pitch demo (439 / 878 / 220 Hz measured); the example arpeggio `retro_demo` was fixed (its notes overlapped). 51 checks. |
| 2026-12-24 | sfxss | **Bit crush and down-sample** (`Fxa::bitcrush`, `Fxa::downsample`): the sound of an old computer; an example arpeggio (`sfxss/examples/retro_demo.jex`); 42 checks. |
| 2026-12-24 | sfxss | **Tremolo and soft clip** (`Fxa::tremolo`, `Fxa::softclip`) and an example that makes 3 seconds of sound (`sfxss/examples/fx_demo.jex`, writes a WAV); 33 checks. |
| 2026-12-24 | sfxss | **Effects** (`sfxfx`): gain, low pass, high pass, echo with feedback, fade, peak and normalize on a buffer of samples, whole numbers only; 23 checks with hand-worked numbers. |
| 2026-12-24 | pix2d / pixscli | **glTF models (`.glb`)**: `Gltf::to_stack` reads the meshes and the base colours of a `.glb` (no node transforms, textures or animations yet) and `pixscli` takes `.glb` in `info`, `render`, `convert`, `view`; checked against the same cube as an `.obj` (same size, same dots, same colours). 220 checks; pixscli 0.3.5. |
| 2026-12-24 | pixscli | **`pixscli draw`**: draw a picture dot by dot from the command line (`--fill`, `--rect`, `--line`, `--circle`, `--bg`, `--scale`) and see how many dots differ from the background; released as pixscli 0.3.4. |
| 2026-12-24 | pix2d | **Drawing tools** for a pixel picture: `Frame::fill_rect`, `rect`, `line`, `circle`, `blit` (colours are 0xRRGGBBAA); an example scene drawn only with them (`pix2d/examples/draw.jex`). 220 checks. |
| 2026-12-24 | pix2d | **Recolouring**: `Frame::swap_color` and `Frame::tint` make variants of one sprite (see `pix2d/examples/recolor.jex`); 220 checks. |
| 2026-12-24 | pixscli | **`pixscli transform`**: mirror, cut and enlarge a PNG or JPEG picture from the command line (`--flip-h --flip-v --crop X,Y,W,H --scale K`); `--tint` and `--swap` recolour it; released as pixscli 0.3.3. |
| 2026-12-24 | pix2d | **Sprite tools**: `Frame::flip_h`, `flip_v`, `crop`, `scale` (nearest neighbour); the benchmark page `pix2d/docs/BENCHMARKS.md` (measured). 220 checks. |
| 2026-12-24 | pix2d | **Render cache** (`RenderCache`): a sprite rendered once for an (id, angle, scale) is reused: 10,000 trees in 0.21 s instead of 2.09 s (measured on a phone, same picture). 220 checks. |
| 2026-12-24 | pix2d | **Normals turn with the model** (`Iso::turn`), and an example that shows a normal map: a flat disc and a dome-mapped disc lit from four sides (`pix2d/examples/normals.jex`). 220 checks. |
| 2026-12-24 | pix2d | **Normal maps and `.mtl` materials**: `Model::set_normal` gives a dot its own normal for `lit_smooth`; `Obj::mtl_kinds` reads `Ke` (glows), `Pm` (metal), `d` (glass) from an `.mtl`; `Scene` places sprites with a camera. 220 checks. |
| 2026-12-24 | pix2d / pixscli | **Animation sheets**: `Anim::turntable` (the model turning once round in N frames) and `Anim::bob` (up and down) put the frames side by side; `Sheet::json` writes the manifest `pix2d-sheet/1` (cell, frames, fps); `pixscli sheet FILE -o OUT.png --frames N [--bob AMP] [--fps N]`. 220 checks. |
| 2026-12-24 | pix2d | **Materials and normals**: dots can be matte, emissive (they glow), metal (a bright spot where a face looks at the light) or glass; `Render::lit_smooth` shades with the normal of a dot (the sum of its open faces) so that rounded objects look round; the car has glowing lights, glass and metallic paint. 220 checks. |
| 2026-12-24 | pix2d | **Rendering checks at every angle** (P0): a turned square keeps 90 to 110 percent of its area at 72 angles; the quarter turns are exact; 37 and 397 degrees are one picture; four quarter turns give the model back. |
| 2026-12-24 | pix2d / pixscli | **`.obj` reader** (`Obj::to_stack`, with `.mtl` colours) and **`pixscli convert`**: a model becomes a slice strip PNG, a manifest `pix2d-stack/1` and a turntable sheet; `pixscli inspect` reads the manifest back. |
| 2026-12-24 | pixscli | **`pixscli pixelate`**: a photograph becomes pixel art (`--bits 1..8`, `--mode 2d / 2.5d / hd`); **`pixscli view`**: the model in the popup window of the cmf app, turned with a finger. |
| 2026-12-24 | pix2d | **Models in code and the isometric view**: `Model`, `Make::car / tree / tower`, `Iso::model`, `Land::terrain`; lighting by face (`Render::lit`). |
| 2026-12-23 | pix2d | **HD-2D effects** (`Fx`: shadow, light, bloom, tilt shift, vignette, blur); `pixscli render --look hd2d`. |
| 2026-12-23 | sfxss | **sfxcore 0.4.0**: a sine wave, master volume, a soft limiter, pan and a stereo mix; `sine` in `.trk` songs. |

## Contents

1. [Key features](#key-features) · 2. [Installation and requirements](#installation-and-requirements) · 3. [Quick start](#quick-start) · 4. [Graphics examples](#graphics-examples) · 5. [Audio examples](#audio-examples) · 6. [Formats](#formats) · 7. [Command line](#command-line) · 8. [Architecture](#architecture) · 9. [Rendering pipeline](#rendering-pipeline) · 10. [Audio pipeline](#audio-processing-pipeline) · 11. [Performance](#performance) · 12. [Testing and verification](#testing-and-verification) · 13. [Project structure](#project-structure) · 14. [Limitations](#limitations) · 15. [Roadmap](#roadmap) · 16. [Contributing](#contributing) · 17. [Prior art](#prior-art) · 18. [License](#license)

## Key features

| | pix2d (graphics) | sfxss (sound) |
|---|---|---|
| **Makes** | sprites from stacks of slices, isometric views of voxel models, landscapes from noise | samples of 8 voices: square, triangle, saw, sine, noise, PCM from memory |
| **Shapes** | `Model`: box, sphere, cylinder; made-in-code car, tree, tower; `Land::terrain` | ADSR envelope, pitch sweep, gate and release; 6 sound-effect recipes |
| **Look** | turn by any angle, scale, smoothing (`sub` samples a dot), lighting by face, outline, shadow, HD-2D (glow, blurred distance, dark corners) | master volume, soft limiter, pan, stereo mix |
| **Reads** | `.ascii` text stacks, MagicaVoxel `.vox`, PNG slice strips; photographs (JPEG, PNG) for `pixelate` | WAV (header and samples), `.trk` songs (text) |
| **Writes** | PNG (own writer), text, ANSI colour | WAV |
| **Deterministic** | whole numbers: a fixed table of sines, no floating point in the render | phase is a 32-bit number, levels are 16.16 fixed point |
| **Core** | no system call except for files | no heap, no system call in the core |
| **Tool** | `pixscli` (`info show spin render pixelate convert inspect view`) | `sfxscli` (`render info`) |

## Installation and requirements

You need the Jex compiler, **jexcmp 1.2.49.14 or newer** ([Jexcmp](https://github.com/C2k-studio/Jexcmp)), and the standard libraries of [Jexcmp-libs](https://github.com/C2k-studio/Jexcmp-libs) (`deflate`, `png`, `jpeg`, `popupcanvas`). A ready tool can be installed with the package tool `cnf`:

```bash
cnf install pixscli        # the released version is 0.2.0 (info, show, spin, render with --look hd2d)
cnf install sfxscli
```

This repository holds newer sources (pixscli 0.4.0: `pixelate`, `--light`, `convert`, `inspect`, `view`), built from source:

```bash
export J2K_PATH=$PWD/pix2d/src:$HOME/Jcmp-libs/libs     # the engine and the libraries
jexcmp pixscli/tools/pixscli.jex -o pixscli
```

Verified: Linux on ARM64 (the phone that made these pictures); the same pixscli 0.2.0 gives byte-identical PNG and WAV files on x86-64 Linux (qemu) and on a Windows exe (`md5` equal), see `docs/RELEASING.md`. Not verified: macOS, RISC-V, 32-bit ARM.

## Quick start

```bash
sh pix2d/test.sh                       # the engine: 220 checks worked out by hand
pixscli render pix2d/examples/house.vox -o house.png --sheet 4 --scale 5 --light 135 --smooth 3 --outline --look hd2d
sfxscli render sfxscli/examples/sine_scale.trk -o scale.wav
```

In a program (Jex):

```jex
#import <stdlib>
#import <deflate>
#import <png>
#import <pix2d>

fnv main() {
    Model car = Make::car(0x1f5fd0ff);                // a sports car of 1,136 dots, made in code
    Frame scene = Frame::make(200, 120);
    Fx::background(@scene, 0x7aa6d6);
    Sprite sp;
    sp.f = Iso::model(@car, 1, 2);                    // from the second side; one dot of the model is a cube of 2 units
    sp.ox = sp.f.w / 2;
    sp.oy = sp.f.h - 6;                               // the foot of the car is the point that is placed
    Fx::shadow(@scene, 100, 96, 34, 9, 55);
    sp.draw(@scene, 100, 100);
    Fx::hd2d(@scene);                                 // glow, blurred distance, dark corners
    Fs::write_bytes("car.png", scene.to_png(3, 0));
}
```

## Graphics examples

<p align="center"><img src="media/gallery/models.png" width="85%" alt="A car, a tree and a tower from four sides" /><br/><sub><code>examples/showcase.jex</code>: models made in code, turned to four sides.</sub></p>

<p align="center"><img src="media/gallery/car.png" width="100%" alt="The sports car in four isometric views" /><br/><sub>Isometric view (<code>Iso::model</code>): every dot of the model is a cube with three faces. <code>examples/car.jex</code>.</sub></p>

<p align="center"><img src="media/gallery/land.png" width="100%" alt="A landscape from four sides" /><br/><sub><code>Land::terrain(44, 44, 28, seed)</code>: sea, sand, grass, rock, trees; the same seed gives the same land.</sub></p>

**Shading, outline and light** (the same house; left to right: flat, shaded by height, lit, lit + smoothed + outline, turned):

<p align="center"><img src="media/comparisons/shading_row.png" width="100%" alt="One house in five looks" /></p>
<p align="center"><img src="media/comparisons/light_directions.png" width="75%" alt="The light from the right, the front, the left, the back" /><br/><sub><code>Render::lit(stack, angle, light_degrees)</code>: 0 from the right, 90 from the front, 180 from the left, 270 from behind.</sub></p>
<p align="center"><img src="media/comparisons/outline_smooth.png" width="60%" alt="Without and with smoothing and outline" /></p>

**From a text picture to a sprite** (the slices of `examples/tree.ascii`, then the lit and outlined sprite):

<p align="center"><img src="media/pipeline/tree_slices_to_sprite.png" width="90%" alt="The slices of a tree and the finished sprite" /></p>

**HD-2D:**

<p align="center"><img src="media/gallery/hd2d_scene.png" width="70%" alt="A scene with houses and trees in the HD-2D look" /></p>

**A photograph to pixel art** (`pixscli pixelate PHOTO -o OUT.png --bits 4 --mode 2d|2.5d|hd`): the picture is made small, its lightness stretched, its edges sharpened, the colours cut down to a palette (median cut, then k-means), single dots cleaned; the `2.5d` mode stands bright dots up as a relief.

## Audio examples

```jex
#import <stdlib>
#import "sfxcore"
#import "wavio"

i16 buf[8000];
fnv main() {
    Sfx::init(8000);
    Sfx::tone(0, 3, 440, 80);                // voice 0: a triangle wave, 440 Hz, volume 80
    Sfx::env(0, Sfx::ms(5), Sfx::ms(60), 50 * 655, Sfx::ms(80));     // attack, decay, sustain level (0..65536), release
    Sfx::hold(0, Sfx::ms(300));
    Sfx::mix((i16^)@buf, 8000);              // one second of samples, clipped to 16 bits
    // Wav::write(...) puts them in a file (see sfxss/docs)
}
```

Ready sounds: `Sfx::fx(voice, Sfx::FX_LASER())` (also `FX_BEEP`, `FX_JUMP`, `FX_COIN`, `FX_EXPLOSION`, `FX_POWERUP`). Songs are text (`.trk`):

```
tempo: 120
inst sn: sine vol=80 env=2,40,70,60
pattern P:
  c4 sn
  e4 sn
  g4 sn
  off
order: P
```

`sfxscli render song.trk -o song.wav` writes the WAV; `sfxscli info song.wav` reads the header back. Master volume, a soft limiter, pan per voice and a stereo mix (`Sfx::master`, `Sfx::limiter`, `Sfx::pan`, `Sfx::mix_stereo`) are in the core.

## Formats

| Format | In / out | Where | Kept |
|---|---|---|---|
| `.ascii` (text stack) | in | `Pix2d::from_ascii` | slices separated by blank lines, a palette of letters |
| `.obj` (Wavefront, with `.mtl`) | in | `Obj::to_stack`, `pixscli convert` | triangles, quads and n-gons, negative indices, `Kd` colours; drawn into `res` dots (`--fill` for a solid) |
| `.vox` (MagicaVoxel) | in | `Pix2d::from_vox` | the voxels and their palette colours (the first model) |
| PNG slice strip | in | `Pix2d::from_png_strip` | N slices side by side |
| JPEG, PNG photograph | in | `pixscli pixelate` | decoded by the libraries `jpeg`, `png` (baseline JPEG; progressive and CMYK are not read) |
| code | in | `Model`, `Make`, `Land` | boxes, spheres, poles, noise terrain |
| PNG | out | `Frame::to_png(scale, background)` | RGBA, stored deflate blocks (no compression), an own CRC and Adler-32 |
| text, ANSI | out | `Frame::to_ascii`, `to_ansi` | for a terminal |
| `.trk` song | in | `sfxscli render` | tempo, instruments with envelopes, patterns, order |
| WAV | in / out | `sfxss/src/wavio.j` | 16-bit mono PCM header and samples |

## Command line

```
pixscli info FILE                       size, slices, dots
pixscli show FILE [--angle D] [--scale N] [--mode letters|ascii|color]     draw in the terminal
pixscli spin FILE                       the model at 0, 45 ... 315 degrees
pixscli render FILE -o OUT.png [--angle D | --sheet N] [--scale N] [--smooth N] [--light D] [--outline] [--look flat|hd2d]
pixscli pixelate PHOTO -o OUT.png [--size N] [--bits 1..8] [--mode 2d|2.5d|hd] [--dither N] [--saturate P] [--sharpen P] [--outline P]
pixscli convert FILE -o OUTDIR [--resolution N] [--fill] [--sheet N]     slice strip PNG + manifest pix2d-stack/1 + turntable sheet
pixscli inspect OUT/NAME.stack.json     what a manifest holds
pixscli view FILE                       the screen (popup) window of the cmf app: drag to turn, + - zoom, l light, h HD-2D
sfxscli render SONG.trk -o OUT.wav      sfxscli info FILE.wav
```

`pixscli help COMMAND` and `sfxscli help COMMAND` give the page of a command. Exit codes: 0 ok, 1 an error of the work, 2 wrong words (with the nearest right word).

## Architecture

```
pix2d/src/pix2d.j         the engine: Frame (dots), Stack (slices), Sprite, Render, Fx, Model, Make, Iso, Land, Pix2d (readers)
pixscli/tools/pixscli.jex the tool: commands over the engine and the libraries png, jpeg, popupcanvas
sfxss/src/sfxcore.j       the core: 8 voices, waves, envelopes, mix (no heap, no system call)
sfxss/src/trk.j, player.j the song format and the player that drives the core
sfxss/src/wavio.j         WAV files
sfxscli/tools/sfxscli.jex the tool
```

Public API: the `struct`s and static functions named above (see the header comments of `pix2d.j` and `sfxcore.j`). Memory: a `Frame` is an array of 64-bit dots (`i64[]`), a `Stack` a `String` of bytes; they free themselves at the end of their block. Errors are `Result` values (`Pix2d::from_vox` and the file functions); the tools turn them into a message and an exit code.

## Rendering pipeline

1. **Source**: a `Stack` (slices of dots) from a file, or a `Model` made in code (`Model::to_stack`).
2. **Light** (optional): `Render::lit` gives each dot a percent by the faces of its voxel that can be seen (top 100; side faces 55 to 100 by the angle between the face, turned as the picture will be, and the light).
3. **Turn and scale**: `Render::stack` (one sample for a dot) or `Render::smooth` (`sub` x `sub` samples inside each dot, the colour that most of them have; an empty dot when fewer than half are lit). A table of sines in 1/1024: no floating point.
4. **Edges and shadow**: `Sprite::outline`, `Fx::shadow` (an ellipse that darkens).
5. **Scene**: `Sprite::draw` places sprites on a `Frame`; `Iso::model` draws a model as cubes from back to front.
6. **Effects** (optional): `Fx::bloom`, `Fx::light`, `Fx::tilt_shift`, `Fx::vignette`, `Fx::hd2d` (the last three together).
7. **Output**: `Frame::to_png(scale, background)`.

## Audio processing pipeline

`Sfx::tone / pcm / fx` fill a voice -> `Sfx::env`, `hold`, `sweep` shape it -> `Sfx::mix` (or `mix_stereo`) sums the 8 voices sample by sample (phase 32-bit, envelope 16.16) -> master volume -> optional soft knee (`limiter`) -> clip to 16 bits -> the buffer you gave. `.trk` songs are read by `trk.j` and driven by `player.j`; `wavio.j` writes the WAV.

## Performance

Measured with `pix2d/examples/bench.jex` and a bench of `Sfx::mix` (the best of 5 runs) on a phone (ARM64, Termux) **while the machine was busy with other jobs**: read the numbers as an order of size, not as a limit.

| Work | Time |
|---|---|
| `Iso::model` of the car (1,136 dots) | 2.0 ms |
| `Iso::model` of the landscape (44 x 44 x 28, about 21,000 dots) | 60 ms |
| `Render::smooth` of the house (`sub` 3) | 2.1 ms |
| `Render::lit` of the house | 0.35 ms |
| `Fx::hd2d` on a 660 x 400 picture | 92 ms |
| `Frame::to_png` of that picture | 133 ms |
| `Sfx::mix`: 8 voices, 1 second at 44,100 Hz | 31 ms (32 x real time) |

`pixscli pixelate` of a 542 x 565 JPEG to 128 dots: 0.17 s. Memory is not measured here yet. There is no comparison with other engines: they run on other targets (browsers, GPUs) and a fair comparison needs the same machine.

## Testing and verification

| | What | How |
|---|---|---|
| pix2d | 220 checks | numbers worked out by hand (a box of 4 dots, a cube of unit 1 is 14 dots, blur 255/3 = 85 ...): `sh pix2d/test.sh` |
| pixscli | commands, exit codes, the PNG written is a valid PNG (read back by Python) | `sh pixscli/test.sh` |
| sfxss | 374 checks: the numbers of the waves and envelopes by hand, an independent model in Python, Python's `wave` as the judge of the WAV files | `sh sfxss/tests/run.sh` |
| sfxscli | commands and the md5 of a rendered song | `sh sfxscli/test.sh` |
| other machines | the same bytes on x86-64 and Windows | `docs/RELEASING.md` |

## Project structure

```
pix2d/         engine, tests, examples (showcase.jex, car.jex, land.jex, models.jex, bench.jex, gallery.jex, hd2d_scene.jex), docs
pixscli/       tool, tests, examples
sfxss/         engine, tests, docs
sfxscli/       tool, tests
media/         the pictures of this page (made by pix2d/examples/showcase.jex)
docs/          how to release
```

## Limitations

* No `.glb` or Aseprite reader yet; models come from `.obj`, `.vox`, `.ascii`, PNG strips, or code. An `.obj` is drawn as dots (a surface, or solid with `--fill`): no textures.
* No animation, no sprite-sheet manifest, no normal, material or emissive maps (the light comes from the faces of the voxels).
* The PNG writer does not compress (the files are bigger than they could be).
* `pixscli view` needs the screen window of the [cmf](https://github.com/C2k-studio) app; elsewhere use `show` or `render`.
* sfxss has no sound output yet (no `play`): it writes WAV files; no filters; the core is mono (a stereo mix is made on top).
* Measured on one phone, loaded; no memory figures; macOS and RISC-V not verified.

## Roadmap

- [x] H0 HD-2D effects, H1 lighting by face, M1 `Model` and `Make`, M2 `Iso`, M3 `Land`, pixelate with bits and 2D / 2.5D / HD modes
- [x] `.obj` reader, `pixscli convert` (strip, manifest `pix2d-stack/1`, turntable sheet), `inspect`
- [ ] `.glb` and Aseprite readers; textures for `.obj`
- [ ] X2: speed (a list of lit dots, baked turns), a compressing PNG writer
- [ ] Palette effects, animation, sprite sheets, camera
- [ ] `pixsgui` / `sfxsgui` (windows of the cmf app), a sound output and filters for sfxss

## Contributing

Open an issue or a pull request. Keep the rule of the project: whole numbers only, every number of a test worked out by hand, the change written in the `CHANGELOG.md` of the project it touches, and the tests passing.

## Prior art

Sprite stacking is an old technique of 2.5D games. The idea of a zero-dependency engine with a command line converter and a clear README is also that of [ply2d](https://github.com/danielwh2/ply2d) (MIT, JavaScript, browser and engine adapters), which this page learned from; pix2d is a separate, native engine with its own code. MagicaVoxel's `.vox` format is read, not copied.

## License

MIT, see [LICENSE](LICENSE).
