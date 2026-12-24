# pix2d benchmarks (measured 2026-12-24)

How to run: `jexcmp examples/bench.jex -o bench && ./bench` (from the repository root; the program needs `examples/house.vox`). Each line of the program is the best of 5 runs inside one run; the table gives
the **median of 3 runs of the program** (one after the other).

Machine: an Android phone, 8 cores (CPU part ids 0xd05 and 0xd40 in `/proc/cpuinfo`), native ARM64, Jexcmp 1.2.49.16, the phone was in normal use (not idle). These are wall-clock times of single-thread code:
read them as an order of magnitude, and measure on your own machine.

| what | time (median of 3) | the three runs |
|---|---|---|
| `Iso::model` of the car (1,136 dots, unit 2) | 353 us | 351, 353, 423 |
| `Iso::model` of a terrain (44 x 44 x 28) | 7.6 ms | 7.6, 7.5, 9.2 |
| `Render::smooth` of the house (sub 3) | 468 us | 468, 468, 567 |
| `Render::lit` of the house | 78 us | 77, 78, 96 |
| `Frame::to_png` of the terrain picture (x2, the own PNG writer) | 28.1 ms | 28.1, 27.8, 33.7 |
| `Fx::hd2d` on that picture | 14.0 ms | 13.9, 14.0, 16.7 |

The render cache (`RenderCache`, `examples/cache_bench.jex`): 10,000 sprites of one tree at 8 angles: 2.09 s drawn one by one, 0.21 s with the cache (the same picture, 108,078 dots).

Not measured: other machines, other targets (x86-64, RISC-V: the engine runs there but no timing was taken), a comparison with another engine (no other engine was run here: there is no comparison table on purpose).
