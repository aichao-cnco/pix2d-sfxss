<div align="center">

# pix2d-sfxss

**Two small engines for games and operating systems, and a command line tool for each. Written in [Jex](https://github.com/C2k-studio/Jexcmp).**

[Projects](#projects) · [Structure](#structure) · [Build and test](#build-and-test) · [License](#license)

</div>

---

<div align="center">

![A disc, a tree and a tower drawn by pix2d at 8 angles](pix2d/docs/images/gallery.png)

</div>

## Projects

An **engine** is a library: you use it from your own program. A **tool** is a separate program that uses the engine from the command line.

| Folder | Kind | What it is |
|---|---|---|
| [`pix2d/`](pix2d/) | engine | 2.5D pixel pictures: stacks of slices (sprite stacking), turned, scaled, shaded, outlined; `.ascii` stacks in and out |
| [`pixscli/`](pixscli/) | tool | the command line tool of `pix2d`: `info`, `show`, `spin`, `help` (a window version, `pixsgui`, is planned) |
| [`sfxss/`](sfxss/) | engine | sound: a mixer and a synthesizer that compute 16-bit samples (no heap, no system calls), sound effects, a tracker (`.trk`), WAV in and out |
| [`sfxscli/`](sfxscli/) | tool | the command line tool of `sfxss`: `render`, `info`, `help` (a window version, `sfxsgui`, is planned) |

Each folder has its own README, CHANGELOG and tests. They need only the Jex compiler (`jexcmp`) and its standard library (`pix2d` also uses the library `png`); there is nothing else to install.

## Structure

```
pix2d-sfxss/
├── pix2d/      the picture engine   (src/, tests/, examples/, docs/)
├── pixscli/    its command line tool (tools/, examples/, test.sh)
├── sfxss/      the sound engine     (src/, tests/, docs/)
├── sfxscli/    its command line tool (tools/, tests/, docs/)
├── LICENSE     MIT
└── README.md
```

A tool finds its engine in the folder next to it (`../pix2d`, `../sfxss`), or by `PIX2D=` / `SFXSS=`.

## Build and test

```sh
export J2K_PATH=$HOME/Jcmp-libs/libs        # the library png
sh pix2d/test.sh jexcmp                     # pix2d test: ok
sh pixscli/test.sh jexcmp                   # pixscli test: ok
sh sfxss/tests/run.sh                       # all tests passed
sh sfxscli/tests/run.sh                     # all tests passed
```

## License

MIT, see [LICENSE](LICENSE).
