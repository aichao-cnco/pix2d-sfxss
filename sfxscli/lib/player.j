// player 0.1.0 -- the sequencer core of sfxss: a song as a table of note events on rows; it plays them on the voices of sfxcore (channel n is voice n), row by row, at a tempo.   #import "player"   (license: to be chosen)
//   Player::reset();                                       // an empty song (fixed tables: 16 instruments, 4096 events, 8 channels)
//   Player::inst(0, 1, 80, 2, 40, 60, 60);                 // instrument 0: wave 1 square (3 triangle, 4 saw, 5 noise), volume 80, envelope attack 2 ms, decay 40 ms, sustain 60 %, release 60 ms
//   Player::note_on(row, channel, milli_hz, inst, vol);    // a note on a row (rows must be given in order); vol 0 takes the volume of the instrument; 440000 is A4
//   Player::note_off(row, channel);                        // the gate closes: the voice fades by the release of its instrument
//   Player::begin(120, 64);                                // tempo in beats a minute (a row is a quarter of a beat), and the number of rows; the player is at the start
//   Player::render(out, n);                                // writes n samples (i16^) of the song (silence after the end); Player::done() is true when the last row has begun and no voice is left
//   Player::row_start(r)                                   // the sample at which row r begins: r * rate * 15 / tempo (whole numbers, so a long song does not drift)
// The song is data: a text format (.trk) is read into these tables by trk.j, a program can fill them itself. Like the core: no heap and no system call. A note on a channel stops the note that was there.
#import "sfxcore"

i64 i_wave[16];
i64 i_vol[16];
i64 i_atk[16];
i64 i_dec[16];
i64 i_sus[16];
i64 i_rel[16];
i64 e_row[4096];
i64 e_ch[4096];
i64 e_kind[4096];          // 1 note on, 2 note off
i64 e_mhz[4096];
i64 e_inst[4096];
i64 e_vol[4096];
i64 e_n;
i64 pl_tempo;
i64 pl_rows;
i64 pl_next_row;
i64 pl_pos;
i64 pl_ev;

struct Player {
    static void reset() {
        for i = 0 < 16; i++ { i_wave[i] = 1; i_vol[i] = 100; i_atk[i] = 0; i_dec[i] = 0; i_sus[i] = 100; i_rel[i] = 20; }
        e_n = 0; pl_tempo = 120; pl_rows = 0; pl_next_row = 0; pl_pos = 0; pl_ev = 0;
    }
    static bool inst(i64 i, i64 wave, i64 vol, i64 atk_ms, i64 dec_ms, i64 sus, i64 rel_ms) {
        if i < 0 || i >= 16 { return false; }
        i_wave[i] = wave; i_vol[i] = vol; i_atk[i] = atk_ms; i_dec[i] = dec_ms; i_sus[i] = sus; i_rel[i] = rel_ms;
        return true;
    }
    static bool add(i64 row, i64 ch, i64 kind, i64 mhz, i64 inst, i64 vol) {
        if e_n >= 4096 || ch < 0 || ch >= 8 || inst < 0 || inst >= 16 { return false; }
        if e_n > 0 && row < e_row[e_n - 1] { return false; }
        e_row[e_n] = row; e_ch[e_n] = ch; e_kind[e_n] = kind; e_mhz[e_n] = mhz; e_inst[e_n] = inst; e_vol[e_n] = vol;
        e_n += 1;
        return true;
    }
    static bool note_on(i64 row, i64 ch, i64 milli_hz, i64 inst, i64 vol) { return Player::add(row, ch, 1, milli_hz, inst, vol); }
    static bool note_off(i64 row, i64 ch) { return Player::add(row, ch, 2, 0, 0, 0); }
    static void begin(i64 tempo, i64 rows) {
        pl_tempo = tempo; pl_rows = rows; pl_next_row = 0; pl_pos = 0; pl_ev = 0;
    }
    static i64 row_start(i64 r) { return r * sfx_rate * 15 / pl_tempo; }
    static void fire(i64 e) {
        i64 ch = e_ch[e];
        if e_kind[e] == 2 { Sfx::release(ch); return; }
        i64 ins = e_inst[e];
        i64 vol = e_vol[e];
        if vol <= 0 { vol = i_vol[ins]; }
        Sfx::tone_milli(ch, i_wave[ins], e_mhz[e], vol);
        Sfx::env(ch, Sfx::ms(i_atk[ins]), Sfx::ms(i_dec[ins]), i_sus[ins], Sfx::ms(i_rel[ins]));
    }
    static void render(i16^ out, i64 n) {
        i64 done = 0;
        while done < n {
            while pl_next_row < pl_rows && Player::row_start(pl_next_row) <= pl_pos {
                while pl_ev < e_n && e_row[pl_ev] == pl_next_row { Player::fire(pl_ev); pl_ev += 1; }
                pl_next_row += 1;
            }
            i64 chunk = n - done;
            if pl_next_row < pl_rows {
                i64 until = Player::row_start(pl_next_row) - pl_pos;
                if until < chunk { chunk = until; }
            }
            if chunk < 1 { chunk = 1; }
            Sfx::mix((i16^)((i64)out + 2 * done), chunk);
            pl_pos += chunk;
            done += chunk;
        }
    }
    static bool done() { return pl_next_row >= pl_rows && Sfx::voices() == 0; }
}
