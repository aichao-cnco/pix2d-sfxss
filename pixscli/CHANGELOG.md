# Changelog of pixscli

## Unreleased
* **Added: `tools/pixscli.jex` 0.2.0**, the command line tool of the engine pix2d, as a project of its own (it was in the engine folder until the owner asked for the tools to be separate on 2026-12-23): `pixscli info FILE [--slices N]`, `pixscli show FILE [--angle DEG] [--scale N] [--dark PCT] [--outline] [--mode letters|ascii|color] [--slices N]`, `pixscli spin FILE`, `pixscli help [COMMAND]`, `--version`; a short help page, a page per command with USAGE and EXAMPLES; a wrong word is `unknown word` with the marks `^^^` and `did you mean` (exit 2), a missing file is exit 1 (by `CLI-STANDARD.md`).
* **Added: `test.sh`** (14 checks of words, errors, exit codes and printed lines; the engine is looked for in `../pix2d/src` or `PIX2D=`) and `examples/disc.ascii`.
