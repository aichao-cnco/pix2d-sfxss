# pix2d: a 2.5D engine for Jex (plan only, 2026-12-23; the owner decides, nothing here is built)

**Name: `pix2d`** (the owner, 2026-12-23). It must also read `.ascii` files (section 6). A music and sound engine for games and for the kernel is part of the same plan (section 7).

Model to learn from: `ply2d` (sprite stacking: a model is a pile of flat slices, drawn one above the other with a small vertical
shift, rotated as a whole; shaded and outlined; **drawn on the CPU, no WebGL, no shaders**; imports `.vox`, `.obj`, `.glb`, `.aseprite`,
PNG slice strips). The engine below keeps that idea and adds what the owner asked: shaders, and an export for games.
It is a part of the Jaric Engine (layer 0 chip, layer 1 framework, layer 2 scene); it is one more
library on layers 1 and 0. The game itself is written by the owner: this plan is only tools and libraries.

## 1. How it works on the CPU (the first version; runs everywhere, even in Termux)
* **Data:** a *stack* = `W x H x N` pixels (N slices, each `W x H` RGBA) + the height of one slice in screen pixels. File `.cge` (small, our own:
  header, N, W, H, RGBA planes, optional per-slice normal/light hints). A PNG strip (N slices side by side) is read with `<png>`.
* **Draw one stack at angle `a`, scale `s`, position `(px, py)`:** for slice `z` from the bottom: for every non-transparent pixel `(x, y)` of the slice,
  rotate it around the centre by `a` (`x' = cx + (x-cx)cos a - (y-cy) sin a`, `y'` likewise), then the screen point is
  `(px + x'*s, py + y'*s*tilt - z*layer_h*s)`. Draw a `s x s` block there. Later slices cover earlier ones (painter's order): no depth buffer is needed.
* **Shading:** a light direction; per pixel a light value from the slice index (top faces brighter) and from the neighbours (a pixel with an empty
  neighbour on the light side is an edge: darker/lighter). **Outline:** a pass after the draw: a pixel next to an empty one gets the outline colour.
* **Speed:** cost = covered pixels x N. Two tricks: bake the 360 (or 64) rotations once into a sprite sheet (then it is a normal sprite draw), and draw only
  the pixels that can be seen (the top and the sides). Pixel art is small (32 x 32 x 20), so the CPU is enough; our code is about 3-12x slower than `gcc -O2`, still fine.
* **Tests:** a 2 x 2 x 2 stack worked out by hand (the exact framebuffer for 3 angles), a pixel compare, a golden image of a small model, a speed number as
  instructions counted by `simucli` (not milliseconds).

## 2. Shaders: what we have, and the syntax question (the owner decides)
Have now: `<opengl3>` (OpenGL ES 3.1, a compute shader), `<vulkan>` (compute), `<glcanvas>`/`<canvas2d>`; all of them take the shader as **GLSL text**. The spec (open question 7) says
"a shader as a kind of function: `shader vec4 frag(vec2 uv) { ... }`, compiles to GLSL; liked; after generics". Generics exist now. Options:
| | Form | For | Against |
|---|---|---|---|
| **A** | `shader vec4 frag(vec2 uv, Texture2D t) { return t.sample(uv) * tint; }` a new function kind; the compiler turns it into GLSL (later SPIR-V) | types checked, one language, shared helper functions | a new keyword; a big compiler job (a restricted subset: no heap, no pointers, no recursion) |
| **B** | GLSL as text in a `String`: `Gpu::program(vs_text, fs_text)` | nothing to build; works today | no checking, errors only at run time, two languages |
| **C** | a separate file `water.jsh` (like the `.j` component files), compiled to GLSL and embedded as a constant | clean split, the shader files can be tested alone | one more file kind |
| **D** | the same Jex function, marked `gpu fn`, can run on the CPU **and** on the GPU | the CPU version is the test of the shader (compare pixels), and the fallback where there is no GPU | needs A's compiler work and the restricted subset |
My recommendation: **B now** (S0, no language work), then **A + D together** (one keyword, the function also runs on the CPU, which is how we test it). The words and the spelling are the owner's.

## 3. Export for games
* **A library** `<stack25>` (name open) with a small C-like API: `Stack::load`, `Stack::draw(canvas, x, y, angle, scale)`, `Stack::bake(angles)`; works on `<canvas2d>`/`<gamej>`.
* **A tool** (name open, e.g. `stackj`): `stackj import model.vox -o model.cge`, `stackj preview model.cge` (spins it in the terminal / a window), `stackj bake`, `stackj info`;
  help and errors by `CLI-STANDARD.md`.
* **Export of a game:** the existing `makej dist` (Android apk, Jaric OS, Linux) already packs a program with its assets; the stacks are assets (`.cge`). A shared library
  (`export` + `-l`) lets a game in another language call the engine.
* **Formats in, in this order:** PNG strip, `.vox` (MagicaVoxel: a simple chunked binary), `.obj` (voxelized by filling the mesh), `.glb` (JSON + binary buffers: after the JSON library is checked), `.aseprite` last.

## 4. Steps (each has tests and a changelog line; small rounds)
| Step | What | Done when |
|---|---|---|
| X0 | `.cge` format + PNG-strip reader + draw at angle 0 | the hand-made 2x2x2 stack gives the exact pixels |
| X1 | rotation, scale, tilt; shading; outline | golden images of 3 angles equal |
| X2 | baked rotations (sheet), animation (a list of stacks), batch draw in `<spritebatch>` | 1000 stacks per frame, instruction count noted |
| X3 | `.vox` and `.obj` importers + the tool `stackj` | a real model round trip |
| X4 | `.glb` importer | one sample file |
| X5 | export: `makej dist` sample, shared library | a sample game directory builds for the three targets |
| X6 | shader S0: stack draw on the GPU with a GLSL program through `<glcanvas>` | same picture as the CPU one (pixel compare, small tolerance) |
| X7 | shader S1: the owner's syntax (A/D) | the shader function runs on the CPU and the GPU with equal results |
| X8 | an editor preview in the Jaric app | later |

## 5. Questions for the owner
1. Names: the library is `pix2d` (decided); the tool: `pix2dj`? `stackj`? and the stack file extension `.cge`? (open).
2. Where it lives: the Jaric repository (engine) or the libraries repository (a library everyone can use).
3. Is the CPU version the v1 (my recommendation), shaders after?
4. Shader syntax: A, B, C or D (or another)? (Syntax is yours: I will not lock it.)
5. License of the engine (the libraries are MPL-2.0; the Jaric repository is private).

## 6. The `.ascii` format (pix2d reads it; designed by AI at user request, adjustable: the owner said "support .ascii" and did not say what it is: tell me if you meant another form)
A text file a person can write in any editor: a stack drawn with characters.
```
pix2d-ascii 1
size 4 4 2            # W H N  (width, height, number of slices; slice 0 is the bottom)
height 3              # the height of one slice in screen pixels (optional)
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
Rules: one character = one pixel; the palette maps a character to a colour (the characters `.` and space may be transparent); a slice has exactly H lines of W characters;
`#` starts a note. A plain picture without the header (only lines of characters) is read as a stack of one slice with the default palette (`.` transparent, any other letter a colour from a fixed table).
Tests: read a file, compare with the same stack built from a PNG strip (pixel equal); an error for a wrong line length names the file, line and column.

## 7. The music and sound engine (for games and for the kernel; name open, the owner chooses)
Today: `<wav>` (read/write WAV), the app `afsic` (player and beat maker, with its own decoders: `audio-decoders-plan.md`). Missing: a **game audio engine**. Layers:
| Layer | What | Needs from the machine |
|---|---|---|
| 0 Core | a mixer that fills a buffer of samples: N voices (volume, pan, pitch, loop), a master gain, a limiter; fixed pools, no heap | nothing: pure computing, so it also runs in a kernel (`#target bare`) |
| 1 Synth | oscillators (square, triangle, saw, sine, noise), ADSR envelopes, a few filters; sound effects as small recipes (a jump, a coin) | nothing |
| 2 Sequencer | patterns and tracks: a tracker style file (text `.trk`: notes, instruments, effects) and a player; also plays MIDI-like events | nothing |
| 3 Samples | WAV (and later OGG/MP3 from the afsic decoders) as voices | files (or memory) |
| 4 Output | a sink: "give me `n` samples" callbacks to Android (through the app), Linux (ALSA/Pulse), Windows (later); **in the kernel the sink is the driver**: PC speaker (a beep), Sound Blaster, Intel HDA, virtio-sound | the platform; the core never calls the system |
Tests: the exact samples of a square wave of 8 samples per period worked out by hand; a hash of 1 second of a known song (golden PCM); the mixer with 2 voices summed and clipped by hand.
Steps: A0 core mixer + WAV voice; A1 synth + envelopes + sound-effect recipes; A2 tracker format + player; A3 sink for Linux and the app; A4 a bare-metal sink (PC speaker first, in the simulator `simucli` PC core); A5 decoders from afsic as voices.
Questions: the name of the engine (`snd2d`? `jaudio`? `pixsnd`?), the tracker file format (own text format first, or read `.mod`/`.xm`), and whether the kernel sink starts with the PC speaker.

## 8. pix2d also makes ASCII pictures (the owner, 2026-12-23)
Two directions, both in pix2d: **in** (`.ascii` files, section 6) and **out**: `Frame::to_ascii(ramp)` turns a drawn picture into text, one or two characters per dot, so a game or a tool
can show the engine in a terminal or a log (and a test can compare a picture as text, as `to_text` does today). Modes: (a) a brightness ramp (` .:-=+*#%@`), (b) one letter per colour (as `to_text`),
(c) ANSI colour blocks (`ESC[48;2;r;g;bm  `) for a colour terminal, (d) half blocks (`▀` with two colours) for twice the height. Step X1b, after the draw at an angle. The preview of the
tool (`stackj preview`) uses mode (c) or (d), so the engine can be seen in Termux and in the kernel console without a window.

## Decisions of the owner (2026-12-23)
* Name: `pix2d`. Sound: `sfxss`. The file of a stack/model: `.cge` (the owner: "3. file cge"). The engine must be light: little to install (the core has no dependencies except the standard library and `<png>`; no big toolchain).
* Shader: a function kind (option A), spec section 140; later.

## Speed of the CPU draw (measured 2026-12-23, ARM64 phone, the machine was busy with a test suite, so read it as an upper bound)
* X0 `Stack::draw`, a 32 x 32 x 20 stack (about 12,600 lit dots, 20,500 dots looked at), angle 0: **about 1.9 ms per draw** (1000 draws = 1.94 s). That is about 8 stacks per frame at 60 fps: too slow for a scene, as expected from a first version
  (every dot goes through `alpha()` and `rgba()`, 4 string reads each, and `Frame::set` checks the edges).
* What will make it fast (in this order): (1) a list of only the lit dots made once at load (no empty dots looked at), written straight into the frame (about 3-5x); (2) **baked rotations**: draw the stack once for each of 64 angles
  into a sprite sheet, then every draw is a plain sprite copy of about 600 dots (about 30-50x faster: hundreds of stacks per frame); (3) the shader path (thousands). The numbers will be re-measured with instruction counts (`simucli`), not time.

* **Tools (owner, 2026-12-23): the engine is only the engine; to use it there are `pixscli` (command line) and a window version (`pixsgui`, name by the pattern of `simucli` / `simugui`: to be confirmed).** The sound engine `sfxss` has `sfxscli` and a window version (`sfxsgui`).
