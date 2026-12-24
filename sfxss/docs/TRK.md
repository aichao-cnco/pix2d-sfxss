# The song format (.trk)

A song is text. This page is the rules; `src/trk.j` reads it into the tables of `src/player.j`.

```
The format: lines; a line that starts with # is a comment; empty lines do not count.
  title: Little tune                  (free text)
  rate: 8000                          (samples a second, 4000 to 48000; default 8000)
  tempo: 120                          (beats a minute, 20 to 400; a row is a quarter of a beat; default 120)
  inst lead: square vol=80 env=2,40,60,60       (name, wave: square triangle saw noise sine; volume 1 to 100; envelope attack ms, decay ms, sustain %, release ms)
  pattern A:                          (the rows follow, one line for each row; the cells of the channels are separated by |)
    c4 lead | e3 bass | -
    off     | -       | hat
  order: A A B                        (which patterns play, in this order)
A cell is `-` (nothing: what plays goes on), `off` (the note stops: it fades by the release), or `NOTE INSTRUMENT` with an optional volume `v60` (1 to 100): `c#4 lead v60`. A note is a letter a to g, `#` or `b` for sharp or flat,
and an octave 0 to 9 (`c4` is middle C, `a4` is 440 Hz). All rows have the same number of cells (the channels, 1 to 8). Limits: 16 instruments, 4096 events, 8 channels, 4096 rows; a longer song or an unknown word is an error with its line.
```
