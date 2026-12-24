// trk 0.1.0 -- the text format of songs of sfxss (.trk): read a song from text into the tables of the player, notes to frequencies.   #import "trk"   (license: to be chosen)
//   String error = Trk::load(text);                       // "" when the song was read, else "line N: what is wrong"; then Player::render plays it (the rate is the one that the song says, 8000 by default)
//   Trk::note_milli("c#4")   Trk::note_milli("bb3")        // a note name to thousandths of a Hz (A4 = "a4" = 440000), or -1 when it is not a note
//   Trk::tempo()   Trk::rows()   Trk::rate()   Trk::channels()   Trk::title()     // what the song said (after load)
// The format: lines; a line that starts with # is a comment; empty lines do not count.
//   title: Little tune                  (free text)
//   rate: 8000                          (samples a second, 4000 to 48000; default 8000)
//   tempo: 120                          (beats a minute, 20 to 400; a row is a quarter of a beat; default 120)
//   inst lead: square vol=80 env=2,40,60,60       (name, wave: square triangle saw noise; volume 1 to 100; envelope attack ms, decay ms, sustain %, release ms)
//   pattern A:                          (the rows follow, one line for each row; the cells of the channels are separated by |)
//     c4 lead | e3 bass | -
//     off     | -       | hat
//   order: A A B                        (which patterns play, in this order)
// A cell is `-` (nothing: what plays goes on), `off` (the note stops: it fades by the release), or `NOTE INSTRUMENT` with an optional volume `v60` (1 to 100): `c#4 lead v60`. A note is a letter a to g, `#` or `b` for sharp or flat,
// and an octave 0 to 9 (`c4` is middle C, `a4` is 440 Hz). All rows have the same number of cells (the channels, 1 to 8). Limits: 16 instruments, 4096 events, 8 channels, 4096 rows; a longer song or an unknown word is an error with its line.
#import <stdlib>
#import "player"

i64 trk_tempo;
i64 trk_rows;
i64 trk_rate;
i64 trk_ch;
String trk_title;

struct Trk {
    static i64 tempo() { return trk_tempo; }
    static i64 rows() { return trk_rows; }
    static i64 rate() { return trk_rate; }
    static i64 channels() { return trk_ch; }
    static String title() { return trk_title + ""; }
    // the thousandths of a Hz of the notes of octave 4, C to B (equal temperament from A4 = 440 Hz, rounded): other octaves shift
    static i64 base_milli(i64 semi) {
        if semi == 0 { return 261626; } if semi == 1 { return 277183; } if semi == 2 { return 293665; } if semi == 3 { return 311127; }
        if semi == 4 { return 329628; } if semi == 5 { return 349228; } if semi == 6 { return 369994; } if semi == 7 { return 391995; }
        if semi == 8 { return 415305; } if semi == 9 { return 440000; } if semi == 10 { return 466164; }
        return 493883;
    }
    static i64 note_milli(String name) {
        if name.len < 2 || name.len > 4 { return 0 - 1; }
        char l = name[0];
        i64 semi = 0 - 1;
        if l == 'c' { semi = 0; } else if l == 'd' { semi = 2; } else if l == 'e' { semi = 4; } else if l == 'f' { semi = 5; } else if l == 'g' { semi = 7; } else if l == 'a' { semi = 9; } else if l == 'b' { semi = 11; }
        if semi < 0 { return 0 - 1; }
        i64 at = 1;
        if name[at] == '#' { semi += 1; at += 1; }
        else if name[at] == 'b' && at + 1 < name.len && name[at + 1] >= '0' && name[at + 1] <= '9' { semi -= 1; at += 1; }
        if at != name.len - 1 { return 0 - 1; }
        char o = name[at];
        if o < '0' || o > '9' { return 0 - 1; }
        i64 oct = o - '0';
        i64 n = 12 * (oct + 1) + semi;               // the number of the note as in MIDI (c4 = 60)
        i64 octave = n / 12 - 1;
        i64 base = Trk::base_milli(n % 12);
        i64 sh = octave - 4;
        if sh >= 0 { return base << sh; }
        return base >> (0 - sh);
    }
    static i64 wave_of(String w) {
        if w == "square" { return 1; } if w == "triangle" { return 3; } if w == "saw" { return 4; } if w == "noise" { return 5; } if w == "sine" { return 6; }
        return 0 - 1;
    }
    static bool is_number(String s) {
        if s.len == 0 { return false; }
        for i = 0 < s.len; i++ { if s[i] < '0' || s[i] > '9' { return false; } }
        return true;
    }
    static String fail(i64 line, String why) { return "line " + stg(line) + ": " + why; }
    // the number after `key=` in a list of words, or -1
    static String option(String[] words, String key) {
        for i = 0 < words.len; i++ { if words[i].starts_with(key + "=") { return words[i].slice(key.len + 1, words[i].len); } }
        return "";
    }
    static String load(String text) {
        Player::reset();
        trk_tempo = 120; trk_rate = 8000; trk_rows = 0; trk_ch = 0; trk_title = "";
        String[] lines = text.split("\n");
        String[] iname = arr(8);
        String[] pname = arr(8);
        i64[] pstart = arr(8);
        i64[] plen = arr(8);
        String[] prow = arr(16);
        String[] plines = arr(16);          // the number of the line of each row, as text (for the errors)
        String order = "";
        i64 order_line = 0;
        String err = "";
        i64 cur = 0 - 1;                    // the pattern that is being read
        for ln = 0 < lines.len; ln++ {
            if err.len > 0 { break; }
            i64 no = ln + 1;
            String line = lines[ln].trim();
            if line.len == 0 || line[0] == '#' { continue; }
            if line.starts_with("title:") { cur = 0 - 1; trk_title = line.slice(6, line.len).trim() + ""; continue; }
            if line.starts_with("rate:") {
                cur = 0 - 1;
                String v = line.slice(5, line.len).trim();
                if !Trk::is_number(v) || v.to_int() < 4000 || v.to_int() > 48000 { err = Trk::fail(no, "rate: a whole number from 4000 to 48000 was expected"); continue; }
                trk_rate = v.to_int();
                continue;
            }
            if line.starts_with("tempo:") {
                cur = 0 - 1;
                String v = line.slice(6, line.len).trim();
                if !Trk::is_number(v) || v.to_int() < 20 || v.to_int() > 400 { err = Trk::fail(no, "tempo: a whole number from 20 to 400 was expected"); continue; }
                trk_tempo = v.to_int();
                continue;
            }
            if line.starts_with("inst ") {
                cur = 0 - 1;
                i64 colon = line.find(":");
                if colon < 0 { err = Trk::fail(no, "inst NAME: WAVE ... was expected"); continue; }
                String nm = line.slice(5, colon).trim();
                String[] w = line.slice(colon + 1, line.len).trim().split(" ");
                if nm.len == 0 || w.len == 0 { err = Trk::fail(no, "an instrument needs a name and a wave"); w.free(); continue; }
                i64 wave = Trk::wave_of(w[0]);
                if wave < 0 { err = Trk::fail(no, "the wave is square, triangle, saw, sine or noise, not " + w[0]); w.free(); continue; }
                i64 vol = 100;
                String vs = Trk::option(w, "vol");
                if vs.len > 0 { if !Trk::is_number(vs) || vs.to_int() < 1 || vs.to_int() > 100 { err = Trk::fail(no, "vol is 1 to 100"); w.free(); continue; } vol = vs.to_int(); }
                i64 env[4];
                env[0] = 0; env[1] = 0; env[2] = 100; env[3] = 20;
                String es = Trk::option(w, "env");
                if es.len > 0 {
                    String[] ev = es.split(",");
                    bool good = ev.len == 4;
                    if good { for k = 0 < 4; k++ { if !Trk::is_number(ev[k]) { good = false; } } }
                    if !good { err = Trk::fail(no, "env=attack,decay,sustain,release: four whole numbers"); ev.free(); w.free(); continue; }
                    for k = 0 < 4; k++ { env[k] = ev[k].to_int(); }
                    ev.free();
                    if env[2] > 100 { err = Trk::fail(no, "the sustain is 0 to 100"); w.free(); continue; }
                }
                i64 idx = iname.len;
                if !Player::inst(idx, wave, vol, env[0], env[1], env[2], env[3]) { err = Trk::fail(no, "more than 16 instruments"); w.free(); continue; }
                iname.push(nm);
                w.free();
                continue;
            }
            if line.starts_with("pattern ") {
                i64 colon = line.find(":");
                if colon < 0 { err = Trk::fail(no, "pattern NAME: was expected"); continue; }
                pname.push(line.slice(8, colon).trim()); pstart.push(prow.len); plen.push(0);
                cur = pname.len - 1;
                continue;
            }
            if line.starts_with("order:") {
                cur = 0 - 1;
                order = line.slice(6, line.len).trim() + "";
                order_line = no;
                continue;
            }
            if cur < 0 { err = Trk::fail(no, "a row outside a pattern, or a word that is not known: " + line); continue; }
            prow.push(line); plines.push(stg(no)); plen[cur] += 1;
        }
        if err.len == 0 && order.len == 0 { err = "line 0: there is no `order:` line"; }
        // play the order: every row of every pattern in turn
        if err.len == 0 {
            String[] names = order.split(" ");
            i64 row = 0;
            for oi = 0 < names.len; oi++ {
                if err.len > 0 { break; }
                if names[oi].len == 0 { continue; }
                i64 p = 0 - 1;
                for k = 0 < pname.len; k++ { if pname[k] == names[oi] { p = k; } }
                if p < 0 { err = Trk::fail(order_line, "the pattern " + names[oi] + " does not exist"); break; }
                for r = 0 < plen[p]; r++ {
                    if err.len > 0 { break; }
                    i64 at = pstart[p] + r;
                    i64 no = plines[at].to_int();
                    String[] cells = prow[at].split("|");
                    if trk_ch == 0 { trk_ch = cells.len; }
                    if cells.len != trk_ch { err = Trk::fail(no, "this row has " + stg(cells.len) + " cells, the song has " + stg(trk_ch) + " channels"); cells.free(); break; }
                    if trk_ch > 8 { err = Trk::fail(no, "more than 8 channels"); cells.free(); break; }
                    for c = 0 < cells.len; c++ {
                        String cell = cells[c].trim();
                        if cell == "-" || cell.len == 0 { continue; }
                        if cell == "off" { if !Player::note_off(row, c) { err = Trk::fail(no, "too many events"); } continue; }
                        String[] w = cell.split(" ");
                        i64 mhz = Trk::note_milli(w[0]);
                        if mhz < 0 { err = Trk::fail(no, "this is not a note: " + w[0]); w.free(); break; }
                        i64 inst = 0 - 1;
                        if w.len >= 2 { for k = 0 < iname.len; k++ { if iname[k] == w[1] { inst = k; } } }
                        if inst < 0 { err = Trk::fail(no, "an instrument was expected after the note " + w[0]); w.free(); break; }
                        i64 vol = 0;
                        if w.len >= 3 {
                            String vs = w[2];
                            bool vgood = vs.len >= 2 && vs[0] == 'v';
                            String vnum = "";
                            if vgood { vnum = vs.slice(1, vs.len); vgood = Trk::is_number(vnum); }
                            if vgood { vgood = vnum.to_int() >= 1 && vnum.to_int() <= 100; }
                            if !vgood { err = Trk::fail(no, "the volume is v1 to v100, not " + vs); w.free(); break; }
                            vol = vnum.to_int();
                        }
                        if !Player::note_on(row, c, mhz, inst, vol) { err = Trk::fail(no, "too many events"); w.free(); break; }
                        w.free();
                    }
                    cells.free();
                    row += 1;
                    if row > 4096 && err.len == 0 { err = Trk::fail(no, "more than 4096 rows"); }
                }
            }
            trk_rows = row;
            names.free();
        }
        lines.free(); iname.free(); pname.free(); pstart.free(); plen.free(); prow.free(); plines.free();
        if err.len == 0 { Sfx::init(trk_rate); Player::begin(trk_tempo, trk_rows); }
        return err;
    }
}
