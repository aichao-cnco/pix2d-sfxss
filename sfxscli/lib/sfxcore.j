// sfxcore 0.4.0 -- the core of the sound engine sfxss: a mixer with 8 voices (square, triangle, saw, noise, pcm) with envelopes, pitch sweeps and sound-effect recipes; it computes mono 16-bit samples into a buffer you give it.   #import "sfxcore"   (license: to be chosen)
//   Sfx::init(8000);                                  // the sample rate in Hz; all voices stop
//   Sfx::square(0, 1000, 100);                        // voice 0: a square wave of 1000 Hz at volume 100 (0 to 100: 100 is a level of +-20000)
//   Sfx::pcm(1, data, n, 65536, 100, false);          // voice 1: n samples of i16 at `data`; step 65536 = normal speed (32768 half, 131072 double); volume 0 to 100; true: play again from the start at the end
//   Sfx::mix(out, 256);                               // writes 256 samples to `out` (i16^): the sum of the voices, clipped to -32768 .. 32767; a voice that has ended is off
//   Sfx::stop(0);   Sfx::active(0);   Sfx::voices();  // stop one voice; is it on; how many are on
//   Sfx::hash(out, 256);                              // FNV-1a 32 bit of the samples (each as two bytes, low byte first): a golden number for a test
//   Sfx::wav_info(bytes, n, info);                    // reads the header of a WAV file in memory: info[0] first sample at (byte), info[1] samples, info[2] rate, info[3] channels; false when it is not 16-bit PCM
//   Sfx::tone(v, 6, 440, 80);                         // a sine wave (wave 6); Sfx::master(80) the volume of the whole mix; Sfx::limiter(1) a soft knee; Sfx::pan(v, -50) then Sfx::mix_stereo(out, n): left and right
//   Sfx::tone(v, 3, 440, 80);                         // any wave: 1 square, 3 triangle, 4 saw, 5 noise (the frequency of noise is ignored); the volume is 0 to 100
//   Sfx::tone_milli(v, 1, 440000, 80);                // the same with the frequency in thousandths of a Hz
//   Sfx::env(v, atk, dec, sus, rel);                  // an ADSR envelope in samples (Sfx::ms(rate-independent) = n * rate / 1000): attack 0 to full, decay to sus (0 to 100), sustain until the gate is closed, release to 0
//   Sfx::release(v);   Sfx::hold(v, samples);         // close the gate now / after that many samples (the voice then fades in `rel` samples and is off)
//   Sfx::sweep(v, d);                                  // the pitch moves: the phase step changes by d after every sample (d in the units of the 32-bit phase: Hz * 2^32 / rate per sample)
//   Sfx::fx(v, Sfx::FX_LASER());                       // a ready sound effect on voice v: FX_BEEP, FX_LASER, FX_JUMP, FX_COIN, FX_EXPLOSION, FX_POWERUP (recipes at the end of this file)
// The envelope: the level goes 0 -> 1 in the attack, 1 -> sus in the decay, stays at sus, and after the release falls linearly from where it was to 0 (levels in 16.16 fixed point; the sample is the wave times the level).
// The core makes no system call and no heap: the voices live in fixed global tables, the buffers are yours. Phases are whole numbers (a square wave of a frequency that divides the rate is exact: 1000 Hz at 8000 Hz is 8 samples a period).
// Not here (later steps): the envelope and the synthesis (A1), the tracker (A2), the sinks (A3, A4), decoders (A5).

i64 sfx_rate;
i64 v_kind[8];             // 0 off, 1 square, 2 pcm
i64 v_phase[8];            // a square: 32-bit phase; pcm: the position in 16.16 fixed point
i64 v_step[8];             // the phase step of a sample
i64 v_vol[8];
i64 v_data[8];             // the address of the samples of a pcm voice
i64 v_len[8];
i64 v_loop[8];
i64 v_sweep[8];            // added to the phase step after every sample
i64 v_noise[8];            // the state of a noise voice (xorshift32)
i64 v_envon[8];            // 1: the voice has an ADSR envelope
i64 v_atk[8];
i64 v_dec[8];
i64 v_sus[8];              // the sustain level, 0 .. 65536
i64 v_rel[8];
i64 v_stage[8];            // 0 attack, 1 decay, 2 sustain, 3 release
i64 v_t[8];                // samples spent in the stage
i64 v_level[8];            // the last level, 0 .. 65536
i64 v_from[8];             // the level at which the release began
i64 v_hold[8];             // samples of gate left before the release; -1: none
i64 v_pan[8];              // -100 (left) .. 100 (right); 0 the middle
i64 sfx_sin[65];           // a quarter of a sine wave in 256 steps: round(32768 * sin(2 pi i / 256)), i = 0 .. 64
i64 sfx_master;            // the volume of the whole mix, percent (default 100)
i64 sfx_limit;             // 1: a soft knee before the clip (see limiter)

struct Sfx {
    static void init(i64 rate) {
        sfx_rate = rate;
        sfx_master = 100;
        sfx_limit = 0;
        sfx_sin[0] = 0; sfx_sin[1] = 804; sfx_sin[2] = 1608; sfx_sin[3] = 2411; sfx_sin[4] = 3212; sfx_sin[5] = 4011; sfx_sin[6] = 4808; sfx_sin[7] = 5602; sfx_sin[8] = 6393; sfx_sin[9] = 7180; sfx_sin[10] = 7962; sfx_sin[11] = 8740; sfx_sin[12] = 9512; sfx_sin[13] = 10279; sfx_sin[14] = 11039; sfx_sin[15] = 11793; sfx_sin[16] = 12540; sfx_sin[17] = 13279; sfx_sin[18] = 14010; sfx_sin[19] = 14733; sfx_sin[20] = 15447; sfx_sin[21] = 16151; sfx_sin[22] = 16846; sfx_sin[23] = 17531; sfx_sin[24] = 18205; sfx_sin[25] = 18868; sfx_sin[26] = 19520; sfx_sin[27] = 20160; sfx_sin[28] = 20788; sfx_sin[29] = 21403; sfx_sin[30] = 22006; sfx_sin[31] = 22595; sfx_sin[32] = 23170; sfx_sin[33] = 23732; sfx_sin[34] = 24279; sfx_sin[35] = 24812; sfx_sin[36] = 25330; sfx_sin[37] = 25833; sfx_sin[38] = 26320; sfx_sin[39] = 26791; sfx_sin[40] = 27246; sfx_sin[41] = 27684; sfx_sin[42] = 28106; sfx_sin[43] = 28511; sfx_sin[44] = 28899; sfx_sin[45] = 29269; sfx_sin[46] = 29622; sfx_sin[47] = 29957; sfx_sin[48] = 30274; sfx_sin[49] = 30572; sfx_sin[50] = 30853; sfx_sin[51] = 31114; sfx_sin[52] = 31357; sfx_sin[53] = 31581; sfx_sin[54] = 31786; sfx_sin[55] = 31972; sfx_sin[56] = 32138; sfx_sin[57] = 32286; sfx_sin[58] = 32413; sfx_sin[59] = 32522; sfx_sin[60] = 32610; sfx_sin[61] = 32679; sfx_sin[62] = 32729; sfx_sin[63] = 32758; sfx_sin[64] = 32768;
        for i = 0 < 8; i++ { Sfx::clear(i); }
    }
    static void clear(i64 i) {
        v_kind[i] = 0; v_phase[i] = 0; v_step[i] = 0; v_vol[i] = 0; v_data[i] = 0; v_len[i] = 0; v_loop[i] = 0;
        v_sweep[i] = 0; v_noise[i] = 2463534242; v_envon[i] = 0; v_atk[i] = 0; v_dec[i] = 0; v_sus[i] = 65536; v_rel[i] = 0; v_stage[i] = 0; v_t[i] = 0; v_level[i] = 0; v_from[i] = 0; v_hold[i] = 0 - 1; v_pan[i] = 0;
    }
    static i64 ms(i64 n) { return n * sfx_rate / 1000; }
    static i64 clamp_vol(i64 v) { if v < 0 { return 0; } if v > 100 { return 100; } return v; }
    // a square wave: phase 0 starts on the high half
    static void square(i64 v, i64 freq, i64 vol) { Sfx::tone(v, 1, freq, vol); }
    // a synthesized voice: wave 1 square, 3 triangle, 4 saw, 5 noise; it starts from the beginning (no envelope until you call env)
    static void tone(i64 v, i64 wave, i64 freq, i64 vol) {
        if v < 0 || v >= 8 || sfx_rate < 1 { return; }
        if wave != 1 && wave != 3 && wave != 4 && wave != 5 && wave != 6 { return; }
        Sfx::clear(v);
        v_kind[v] = wave; v_step[v] = (freq << 32) / sfx_rate; v_vol[v] = Sfx::clamp_vol(vol);
    }
    // the same with the frequency in thousandths of a Hz (a note of the tracker: A4 is 440000)
    static void tone_milli(i64 v, i64 wave, i64 milli_hz, i64 vol) {
        if v < 0 || v >= 8 || sfx_rate < 1 { return; }
        if wave != 1 && wave != 3 && wave != 4 && wave != 5 && wave != 6 { return; }
        Sfx::clear(v);
        v_kind[v] = wave; v_step[v] = (milli_hz << 32) / (sfx_rate * 1000); v_vol[v] = Sfx::clamp_vol(vol);
    }
    static void env(i64 v, i64 atk, i64 dec, i64 sus, i64 rel) {
        if v < 0 || v >= 8 { return; }
        v_envon[v] = 1; v_atk[v] = atk; v_dec[v] = dec; v_sus[v] = Sfx::clamp_vol(sus) * 65536 / 100; v_rel[v] = rel; v_stage[v] = 0; v_t[v] = 0; v_level[v] = 0;
    }
    static void sweep(i64 v, i64 d) { if v >= 0 && v < 8 { v_sweep[v] = d; } }
    static void hold(i64 v, i64 samples) { if v >= 0 && v < 8 { v_hold[v] = samples; } }
    // the gate closes: the release begins from the level it has now (a voice with no envelope stops)
    static void release(i64 v) {
        if v < 0 || v >= 8 || v_kind[v] == 0 { return; }
        if v_envon[v] == 0 { v_kind[v] = 0; return; }
        v_from[v] = v_level[v]; v_stage[v] = 3; v_t[v] = 0; v_hold[v] = 0 - 1;
    }
    static void pcm(i64 v, i16^ data, i64 n, i64 step, i64 vol, bool loop) {
        if v < 0 || v >= 8 || n < 1 { return; }
        Sfx::clear(v); v_kind[v] = 2; v_phase[v] = 0; v_step[v] = step; v_vol[v] = Sfx::clamp_vol(vol); v_data[v] = (i64)data; v_len[v] = n;
        v_loop[v] = 0;
        if loop { v_loop[v] = 1; }
    }
    static void stop(i64 v) { if v >= 0 && v < 8 { v_kind[v] = 0; } }
    static bool active(i64 v) { if v < 0 || v >= 8 { return false; } return v_kind[v] != 0; }
    static i64 voices() { i64 c = 0; for i = 0 < 8; i++ { if v_kind[i] != 0 { c += 1; } } return c; }
    // the level (0 .. 65536) of the envelope for this sample; the stage moves on; a finished release returns -1
    static i64 level_of(i64 v) {
        while true {
            i64 st = v_stage[v];
            if st == 0 {
                if v_atk[v] <= 0 { v_stage[v] = 1; v_t[v] = 0; continue; }
                i64 l = v_t[v] * 65536 / v_atk[v];
                v_t[v] += 1;
                if v_t[v] >= v_atk[v] { v_stage[v] = 1; v_t[v] = 0; }
                v_level[v] = l;
                return l;
            }
            if st == 1 {
                if v_dec[v] <= 0 { v_stage[v] = 2; continue; }
                i64 l = 65536 - (65536 - v_sus[v]) * v_t[v] / v_dec[v];
                v_t[v] += 1;
                if v_t[v] >= v_dec[v] { v_stage[v] = 2; }
                v_level[v] = l;
                return l;
            }
            if st == 2 { v_level[v] = v_sus[v]; return v_sus[v]; }
            if v_rel[v] <= 0 || v_t[v] >= v_rel[v] { return 0 - 1; }
            i64 l = v_from[v] * (v_rel[v] - v_t[v]) / v_rel[v];
            v_t[v] += 1;
            v_level[v] = l;
            return l;
        }
        return 0;
    }
    // one sample of voice v, then the voice moves on
    static i64 next(i64 v) {
        if v_hold[v] == 0 { Sfx::release(v); }
        i64 k = v_kind[v];
        if k == 0 { return 0; }
        i64 w = 0;
        if k == 2 {
            i64 pos = v_phase[v] >> 16;
            if pos >= v_len[v] {
                if v_loop[v] == 1 { v_phase[v] = 0; pos = 0; } else { v_kind[v] = 0; return 0; }
            }
            i16^ d = (i16^)v_data[v];
            w = d[pos] * v_vol[v] / 100;
            v_phase[v] = v_phase[v] + v_step[v];
        } else {
            i64 s = 20000 * v_vol[v] / 100;
            i64 x = (v_phase[v] >> 16) & 65535;
            if k == 1 { if ((v_phase[v] >> 31) & 1) == 1 { w = 0 - s; } else { w = s; } }
            if k == 3 { i64 t = x * 2 - 32768; if x >= 32768 { t = (65535 - x) * 2 - 32768; } w = t * s / 32768; }
            if k == 4 { w = (x - 32768) * s / 32768; }
            if k == 6 {                                                    // sine: the 8 high bits of the phase pick a place in the quarter-wave table
                i64 x8 = (v_phase[v] >> 24) & 255;
                i64 qd = x8 >> 6;
                i64 ix = x8 & 63;
                i64 t = 0;
                if qd == 0 { t = sfx_sin[ix]; }
                if qd == 1 { t = sfx_sin[64 - ix]; }
                if qd == 2 { t = 0 - sfx_sin[ix]; }
                if qd == 3 { t = 0 - sfx_sin[64 - ix]; }
                w = t * s / 32768;
            }
            if k == 5 {
                i64 q = v_noise[v];
                q = q xor ((q << 13) & 4294967295);
                q = q xor (q >> 17);
                q = q xor ((q << 5) & 4294967295);
                v_noise[v] = q;
                w = (((q >> 8) & 65535) - 32768) * s / 32768;
            }
            v_phase[v] = (v_phase[v] + v_step[v]) & 4294967295;
            v_step[v] = v_step[v] + v_sweep[v];
            if v_step[v] < 0 { v_step[v] = 0; }
        }
        if v_envon[v] == 1 {
            i64 l = Sfx::level_of(v);
            if l < 0 { v_kind[v] = 0; return 0; }
            w = w * l / 65536;
        }
        if v_hold[v] > 0 { v_hold[v] -= 1; }
        return w;
    }
    // the volume of the whole mix in percent (default 100; 200 is twice as loud, the result is still clipped)
    static void master(i64 pct) { if pct < 0 { pct = 0; } if pct > 400 { pct = 400; } sfx_master = pct; }
    // 1: a soft knee before the clip: a sum beyond +-24576 grows a quarter as fast (28672 becomes 25600) so that a loud mix is not cut flat; 0 (default): only the clip
    static void limiter(i64 on) { sfx_limit = on; }
    // -100 (all to the left) .. 100 (all to the right); 0 the middle (both sides at full level); used by mix_stereo, mix ignores it. Call it after tone / pcm (they reset it)
    static void pan(i64 v, i64 p) { if v < 0 || v >= 8 { return; } if p < 0 - 100 { p = 0 - 100; } if p > 100 { p = 100; } v_pan[v] = p; }
    // the master volume, the soft knee and the clip of one summed sample
    static i64 finish(i64 sum) {
        sum = sum * sfx_master / 100;
        if sfx_limit == 1 {
            if sum > 24576 { sum = 24576 + (sum - 24576) / 4; }
            if sum < 0 - 24576 { sum = 0 - 24576 - ((0 - 24576 - sum) / 4); }
        }
        if sum > 32767 { sum = 32767; }
        if sum < 0 - 32768 { sum = 0 - 32768; }
        return sum;
    }
    // n frames of two samples (left, right, left, right ...): 2 * n samples are written; a voice at pan p has the left level (100 - max(p, 0)) percent and the right level (100 + min(p, 0)) percent
    static void mix_stereo(i16^ out, i64 n) {
        for i = 0 < n; i++ {
            i64 l = 0;
            i64 r = 0;
            for v = 0 < 8; v++ {
                if v_kind[v] != 0 {
                    i64 w = Sfx::next(v);
                    i64 p = v_pan[v];
                    i64 gl = 100;
                    i64 gr = 100;
                    if p > 0 { gl = 100 - p; }
                    if p < 0 { gr = 100 + p; }
                    l += w * gl / 100;
                    r += w * gr / 100;
                }
            }
            out[2 * i] = Sfx::finish(l);
            out[2 * i + 1] = Sfx::finish(r);
        }
    }
    static void mix(i16^ out, i64 n) {
        for i = 0 < n; i++ {
            i64 sum = 0;
            for v = 0 < 8; v++ { if v_kind[v] != 0 { sum += Sfx::next(v); } }
            out[i] = Sfx::finish(sum);
        }
    }
    static i64 hash(i16^ buf, i64 n) {
        i64 h = 2166136261;
        for i = 0 < n; i++ {
            i64 s = buf[i] & 65535;
            h = ((h xor (s & 255)) * 16777619) & 4294967295;
            h = ((h xor (s >> 8)) * 16777619) & 4294967295;
        }
        return h;
    }
    // the header of a WAV file (RIFF, "fmt " 16-bit PCM, "data"): the info numbers, or false
    static i64 le(char^ b, i64 at, i64 n) { i64 r = 0; for i = 0 < n; i++ { r = r | ((b[at + i] & 255) << (8 * i)); } return r; }
    static bool wav_info(char^ b, i64 len, i64^ info) {
        if len < 44 { return false; }
        if b[0] != 'R' || b[1] != 'I' || b[2] != 'F' || b[3] != 'F' || b[8] != 'W' || b[9] != 'A' || b[10] != 'V' || b[11] != 'E' { return false; }
        i64 at = 12;
        i64 rate = 0;
        i64 chans = 0;
        i64 ok = 0;
        while at + 8 <= len {
            i64 size = Sfx::le(b, at + 4, 4);
            bool is_fmt = b[at] == 'f' && b[at + 1] == 'm' && b[at + 2] == 't' && b[at + 3] == ' ';
            bool is_data = b[at] == 'd' && b[at + 1] == 'a' && b[at + 2] == 't' && b[at + 3] == 'a';
            if is_fmt && size >= 16 && at + 8 + 16 <= len {
                i64 fmt = Sfx::le(b, at + 8, 2);
                chans = Sfx::le(b, at + 10, 2);
                rate = Sfx::le(b, at + 12, 4);
                i64 bits = Sfx::le(b, at + 22, 2);
                if fmt != 1 || bits != 16 || chans < 1 || chans > 2 { return false; }
                ok = 1;
            }
            if is_data {
                if ok == 0 { return false; }
                i64 avail = len - (at + 8);
                if size > avail { size = avail; }
                info[0] = at + 8; info[1] = size / (2 * chans); info[2] = rate; info[3] = chans;
                return true;
            }
            at += 8 + size + (size & 1);
        }
        return false;
    }

    // ---- sound-effect recipes: one voice each, the numbers are in milliseconds and Hz so that they do not depend on the rate
    static i64 FX_BEEP() { return 1; }
    static i64 FX_LASER() { return 2; }
    static i64 FX_JUMP() { return 3; }
    static i64 FX_COIN() { return 4; }
    static i64 FX_EXPLOSION() { return 5; }
    static i64 FX_POWERUP() { return 6; }
    // a pitch sweep from f0 to f1 Hz in `time_ms`: the step change for each sample
    static i64 sweep_for(i64 f0, i64 f1, i64 time_ms) { return (f1 - f0) * 4294967296 / sfx_rate / Sfx::ms(time_ms); }
    static void fx(i64 v, i64 id) {
        if id == 1 { Sfx::tone(v, 1, 880, 70); Sfx::env(v, Sfx::ms(5), 0, 100, Sfx::ms(50)); Sfx::hold(v, Sfx::ms(150)); }
        if id == 2 { Sfx::tone(v, 1, 1800, 60); Sfx::sweep(v, Sfx::sweep_for(1800, 300, 200)); Sfx::env(v, 0, 0, 100, Sfx::ms(30)); Sfx::hold(v, Sfx::ms(200)); }
        if id == 3 { Sfx::tone(v, 1, 300, 60); Sfx::sweep(v, Sfx::sweep_for(300, 900, 150)); Sfx::env(v, 0, 0, 100, Sfx::ms(20)); Sfx::hold(v, Sfx::ms(150)); }
        if id == 4 { Sfx::tone(v, 3, 1319, 80); Sfx::env(v, Sfx::ms(2), Sfx::ms(120), 0, Sfx::ms(10)); Sfx::hold(v, Sfx::ms(130)); }
        if id == 5 { Sfx::tone(v, 5, 0, 100); Sfx::env(v, 0, Sfx::ms(400), 0, Sfx::ms(50)); Sfx::hold(v, Sfx::ms(450)); }
        if id == 6 { Sfx::tone(v, 4, 300, 50); Sfx::sweep(v, Sfx::sweep_for(300, 1200, 300)); Sfx::env(v, 0, 0, 100, Sfx::ms(50)); Sfx::hold(v, Sfx::ms(300)); }
    }
}
