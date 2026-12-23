# Use

For: someone who plays sounds from a Jex program. Assumes: the first lessons of the language.

## The core: `src/sfxcore.j`

| call | what it does |
|---|---|
| `Sfx::init(rate)` | the sample rate in Hz; every voice is turned off |
| `Sfx::square(v, freq, vol)` | voice `v` (0 to 7): a square wave; volume 0 to 100 (100 is +-20000) |
| `Sfx::pcm(v, data, n, step, vol, loop)` | voice `v`: `n` samples of `i16` at `data`; `step` 65536 is normal speed; `loop` true plays again at the end |
| `Sfx::tone(v, wave, freq, vol)` | a synthesized voice: wave 1 square, 3 triangle, 4 saw, 5 noise |
| `Sfx::env(v, atk, dec, sus, rel)` | an ADSR envelope in samples (`Sfx::ms(n)` turns milliseconds into samples); `sus` is 0 to 100 |
| `Sfx::hold(v, n)` `Sfx::release(v)` | the gate closes after `n` samples / now; the voice fades during `rel` samples and is off |
| `Sfx::sweep(v, d)` | the pitch moves: the phase step changes by `d` after each sample |
| `Sfx::fx(v, id)` | a ready effect: `Sfx::FX_BEEP()` `FX_LASER()` `FX_JUMP()` `FX_COIN()` `FX_EXPLOSION()` `FX_POWERUP()` |
| `Sfx::stop(v)` `Sfx::active(v)` `Sfx::voices()` | switch a voice off; is it on; how many are on |
| `Sfx::mix(out, n)` | writes `n` samples to `out` (`i16^`): the sum of the voices, clipped; a pcm voice that ends is switched off |
| `Sfx::hash(buf, n)` | FNV-1a 32 bit of the samples, for a golden test |
| `Sfx::wav_info(bytes, n, info)` | reads the header of a WAV file in memory: `info[0]` where the samples start, `info[1]` the number of samples, `info[2]` the rate, `info[3]` the channels; false for anything that is not 16-bit PCM |

The core has no heap and makes no system call: the buffers are yours (a global `i16 out[N]` or memory from `Mem::alloc`).

## The file layer: `src/wavio.j`

`Wavio::write(path, samples, n, rate)` writes a mono 16-bit WAV file; `Wavio::read(path)` returns the bytes of a file (give them to `Sfx::wav_info`).

## Rules that catch mistakes

* The rate you give to `init` decides the pitch: `step = freq * 2^32 / rate`. A frequency that divides the rate gives an exact period; others drift by less than one sample in a second.
* Two loud voices clip. Lower the volumes when you play many (8 voices at volume 100 always clip).
* A pcm voice reads your memory while it plays: do not free `data` before the voice has ended or was stopped.

## The player and the song format: `src/player.j`, `src/trk.j`

| call | what it does |
|---|---|
| `Trk::load(text)` | reads a song (see [TRK.md](../TRK.md)): "" when it was read, else `line N: what is wrong`; then the song is ready to play |
| `Player::render(out, n)` | writes `n` samples of the song (silence after the end) |
| `Player::done()` | true when the last row has begun and no voice is left |
| `Player::reset()` `inst(...)` `note_on(row, ch, milli_hz, inst, vol)` `note_off(row, ch)` `begin(tempo, rows)` | fill the tables yourself instead of reading a text |
| `Player::row_start(r)` | the sample at which row `r` begins |
| `Trk::note_milli("c#4")` | a note name as thousandths of a Hz (A4 is 440000); -1 for a name that is not a note |

A row is a quarter of a beat; channel `n` plays on voice `n` (8 channels at most).
