// sfxfx 0.1.0 -- effects on a buffer of samples (i16), whole numbers only, the same result on every machine. Each call changes the buffer in place.
//   Fxa::gain(buf, n, pct);                      // the volume in percent (100 = as it is), clipped to the range of i16
//   Fxa::lowpass(buf, n, a);                     // a one-pole filter: y += (x - y) * a / 256 (a 1 to 256: 256 lets all through, 16 is dark)
//   Fxa::highpass(buf, n, a);                    // what the low pass takes away (x - low), the bass goes
//   Fxa::echo(buf, n, delay, feedback, mix);     // each sample gets the output of `delay` samples before it times feedback percent; mix = how much of it is heard (percent)
//   Fxa::fade(buf, n, from, to);                 // the volume goes in a line from `from` to `to` percent over the n samples
//   Fxa::peak(buf, n);                           // the biggest absolute sample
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
