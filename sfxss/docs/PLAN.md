# sfxss: the plan

**sfxss** is one engine project: a core, a tool and the sinks that carry its samples to a speaker. It is for games and for the first steps of an operating system, so the core must be able to run with nothing under it.

## Decisions

* The core is pure computing into a buffer: no system calls, no heap, fixed pools. It can be built for a bare machine (`#target bare`).
* The first sink inside a kernel is the PC speaker (it can be tested in a simulator of a PC).
* The music file is our own tracker **text** format, `.trk` (notes, instruments, effects), not a binary format; reading `.mod` or `.xm` is a later question.
* The engine is `sfxss`; the tools that use it have their own names: the command-line tool is its own project, `sfxscli` (`sfxscli play`, `sfxscli render song.trk -o out.wav`, `sfxscli info`); a window version (probably `sfxsgui`, the name is not decided) comes later.
* Speed is counted in instructions, not in milliseconds.

## Layers

| Layer | What | Needs from the machine |
|---|---|---|
| 0 Core | a mixer that fills a buffer of samples: N voices (volume, pan, pitch, loop), a master gain, a limiter; fixed pools, no heap | nothing: pure computing |
| 1 Synth | oscillators (square, triangle, saw, sine, noise), ADSR envelopes, a few filters; sound effects as small recipes (a jump, a coin) | nothing |
| 2 Sequencer | patterns and tracks: the text format `.trk` and a player; also plays events like MIDI | nothing |
| 3 Samples | WAV (later OGG and MP3 from decoders) as voices | files or memory |
| 4 Output | a sink: a callback "give me n samples" for Android (through an app), Linux (ALSA, Pulse), Windows (later); **in a kernel the sink is the driver**: PC speaker, Sound Blaster, Intel HDA, virtio-sound | the platform; the core never calls the system |

## Tests

* The exact samples of a square wave of 8 samples per period, worked out by hand.
* The mixer with two voices summed and clipped, by hand.
* A hash of 1 second of a known sound (golden PCM).
* Every change: hand-computed numbers or an independent model, and a line in `CHANGELOG.md` with names and numbers before and after.

## Steps

| Step | What | State |
|---|---|---|
| A0 | the core mixer and the WAV voice | done |
| A1 | synthesis, envelopes, sound-effect recipes | done; sine, master gain, limiter, pan and stereo mix added in sfxcore 0.4.0 (no filters yet) |
| A2 | the tracker format and the player | done |
| A3 | the command-line tool (the separate project `sfxscli`) and the sinks for Linux and an app | the tool (render, info) is done; the sinks are not |
| A4 | a bare-metal sink: the PC speaker | |
| A5 | decoders (OGG, MP3) as voices | |

Not in the code yet from the layers above: the filters.
