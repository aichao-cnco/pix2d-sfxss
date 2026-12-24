// sfxfx 0.1.0 -- effects on a buffer of samples (i16), whole numbers only, the same result on every machine. Each call changes the buffer in place.
//   Fxa::gain(buf, n, pct);                      // the volume in percent (100 = as it is), clipped to the range of i16
//   Fxa::lowpass(buf, n, a);                     // a one-pole filter: y += (x - y) * a / 256 (a 1 to 256: 256 lets all through, 16 is dark)
//   Fxa::highpass(buf, n, a);                    // what the low pass takes away (x - low), the bass goes
//   Fxa::echo(buf, n, delay, feedback, mix);     // each sample gets the output of `delay` samples before it times feedback percent; mix = how much of it is heard (percent)
//   Fxa::fade(buf, n, from, to);                 // the volume goes in a line from `from` to `to` percent over the n samples
//   Fxa::peak(buf, n);                           // the biggest absolute sample
//   Fxa::tremolo(buf, n, period, depth);       // the volume swings between 100 and 100 - depth percent along a triangle of `period` samples (whole numbers)
//   Fxa::softclip(buf, n, threshold);          // above the threshold the sound is bent: the part over it counts a quarter (a gentle distortion), never over 32767
//   Fxa::bitcrush(buf, n, bits);               // keeps the top `bits` bits of each sample (1 to 16): a rough, old-computer sound
//   Fxa::downsample(buf, n, factor);           // every `factor` samples repeat the first one (sample and hold): the sound of a low sample rate
//   Fxa::reverb(buf, n, d1, d2, d3, feedback, mix); // three echo lines of different lengths in parallel (a room): each line repeats what it heard, feedback percent; the average is mixed in (percent)
//   Fxa::reverse(buf, n);                      // the sound backwards
//   Fxa::mix_into(dst, src, n, pct);           // dst[i] += src[i] * pct / 100, clipped (two sounds at once)
//   Fxa::resample(src, n_in, dst, n_out);      // the sound made longer or shorter (the pitch goes with it): linear interpolation, whole numbers
//   Fxa::normalize(buf, n, target);              // makes the peak `target` (1 to 32767) when there is something to make bigger
struct Fxa {
    static i64 clip(i64 v) { if v > 32767 { return 32767; } if v < 0 - 32768 { return 0 - 32768; } return v; }
    static void gain(i16^ buf, i64 n, i64 pct) {
        for i = 0 < n; i++ { buf[i] = (i16)Fxa::clip((i64)buf[i] * pct / 100); }
    }
    static void lowpass(i16^ buf, i64 n, i64 a) {
        if a < 1 { a = 1; }
        if a > 256 { a = 256; }
        i64 y = 0;
        for i = 0 < n; i++ {
            y = y + ((i64)buf[i] - y) * a / 256;
            buf[i] = (i16)Fxa::clip(y);
        }
    }
    static void highpass(i16^ buf, i64 n, i64 a) {
        if a < 1 { a = 1; }
        if a > 256 { a = 256; }
        i64 y = 0;
        for i = 0 < n; i++ {
            i64 x = buf[i];
            y = y + (x - y) * a / 256;
            buf[i] = (i16)Fxa::clip(x - y);
        }
    }
    static void echo(i16^ buf, i64 n, i64 delay, i64 feedback, i64 mix) {
        if delay < 1 { return; }
        for i = delay < n; i++ {
            i64 wet = (i64)buf[i - delay] * feedback / 100;
            buf[i] = (i16)Fxa::clip((i64)buf[i] + wet * mix / 100);
        }
    }
    static void fade(i16^ buf, i64 n, i64 from, i64 to) {
        if n < 2 { return; }
        for i = 0 < n; i++ {
            i64 pct = from + (to - from) * i / (n - 1);
            buf[i] = (i16)Fxa::clip((i64)buf[i] * pct / 100);
        }
    }
    // the volume swings: phase 0 is 100 percent, half a period is 100 - depth percent
    static void tremolo(i16^ buf, i64 n, i64 period, i64 depth) {
        if period < 2 { return; }
        if depth < 0 { depth = 0; }
        if depth > 100 { depth = 100; }
        for i = 0 < n; i++ {
            i64 ph = i % period;
            i64 tri = ph * 2;
            if tri > period { tri = (period - ph) * 2; }                // 0 .. period .. 0
            i64 pct = 100 - depth * tri / period;
            buf[i] = (i16)Fxa::clip((i64)buf[i] * pct / 100);
        }
    }
    // above the threshold the part over it counts a quarter
    static void softclip(i16^ buf, i64 n, i64 threshold) {
        if threshold < 1 { threshold = 1; }
        for i = 0 < n; i++ {
            i64 x = buf[i];
            i64 a = x;
            if a < 0 { a = 0 - a; }
            if a > threshold { a = threshold + (a - threshold) / 4; }
            if x < 0 { a = 0 - a; }
            buf[i] = (i16)Fxa::clip(a);
        }
    }
    // keeps the top `bits` bits: the low (16 - bits) bits are cut (the arithmetic shift rounds towards minus infinity, as an old DAC did)
    static void bitcrush(i16^ buf, i64 n, i64 bits) {
        if bits < 1 { bits = 1; }
        if bits >= 16 { return; }
        i64 sh = 16 - bits;
        for i = 0 < n; i++ { buf[i] = (i16)(((i64)buf[i] >> sh) << sh); }
    }
    // sample and hold: the samples 0, factor, 2 * factor ... are kept and repeated
    static void downsample(i16^ buf, i64 n, i64 factor) {
        if factor < 2 { return; }
        i64 hold = 0;
        for i = 0 < n; i++ {
            if i % factor == 0 { hold = buf[i]; }
            buf[i] = (i16)hold;
        }
    }
    // a simple room: three comb lines c[i] = feedback * (x[i - d] + c[i - d]) / 100 (the dry sound x is the input of all three); the average of the three lines, times mix / 100, is added
    static void reverb(i16^ buf, i64 n, i64 d1, i64 d2, i64 d3, i64 feedback, i64 mix) {
        if d1 < 1 || d2 < 1 || d3 < 1 || n < 2 { return; }
        i16^ c1 = (i16^)Mem::alloc(n * 2);
        i16^ c2 = (i16^)Mem::alloc(n * 2);
        i16^ c3 = (i16^)Mem::alloc(n * 2);
        i16^ dry = (i16^)Mem::alloc(n * 2);
        for i = 0 < n; i++ { dry[i] = buf[i]; c1[i] = 0; c2[i] = 0; c3[i] = 0; }
        for i = 0 < n; i++ {
            if i >= d1 { c1[i] = (i16)Fxa::clip(((i64)dry[i - d1] + (i64)c1[i - d1]) * feedback / 100); }
            if i >= d2 { c2[i] = (i16)Fxa::clip(((i64)dry[i - d2] + (i64)c2[i - d2]) * feedback / 100); }
            if i >= d3 { c3[i] = (i16)Fxa::clip(((i64)dry[i - d3] + (i64)c3[i - d3]) * feedback / 100); }
            i64 wet = ((i64)c1[i] + (i64)c2[i] + (i64)c3[i]) / 3;
            buf[i] = (i16)Fxa::clip((i64)dry[i] + wet * mix / 100);
        }
        Mem::free(c1); Mem::free(c2); Mem::free(c3); Mem::free(dry);
    }
    static void reverse(i16^ buf, i64 n) {
        for i = 0 < n / 2; i++ {
            i16 a = buf[i];
            buf[i] = buf[n - 1 - i];
            buf[n - 1 - i] = a;
        }
    }
    static void mix_into(i16^ dst, i16^ src, i64 n, i64 pct) {
        for i = 0 < n; i++ { dst[i] = (i16)Fxa::clip((i64)dst[i] + (i64)src[i] * pct / 100); }
    }
    // n_out samples that cover the n_in of src from the first to the last (n_out and n_in at least 2)
    static void resample(i16^ src, i64 n_in, i16^ dst, i64 n_out) {
        if n_in < 2 || n_out < 2 { return; }
        for j = 0 < n_out; j++ {
            i64 pos = j * (n_in - 1) * 256 / (n_out - 1);      // the place in 1/256 of a sample
            i64 p = pos >> 8;
            i64 fr = pos & 255;
            i64 a = src[p];
            i64 b = a;
            if p + 1 < n_in { b = src[p + 1]; }
            dst[j] = (i16)Fxa::clip(a + (b - a) * fr / 256);
        }
    }
    static i64 peak(i16^ buf, i64 n) {
        i64 m = 0;
        for i = 0 < n; i++ { i64 v = buf[i]; if v < 0 { v = 0 - v; } if v > m { m = v; } }
        return m;
    }
    static void normalize(i16^ buf, i64 n, i64 target) {
        i64 p = Fxa::peak(buf, n);
        if p == 0 { return; }
        for i = 0 < n; i++ { buf[i] = (i16)Fxa::clip((i64)buf[i] * target / p); }
    }
}
