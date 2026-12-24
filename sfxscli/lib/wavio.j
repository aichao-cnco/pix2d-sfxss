// wavio 0.1.0 -- a file layer of sfxss (outside the core: it makes system calls): write mono 16-bit samples as a WAV file, read a WAV file into memory.   #import "wavio"   (license: to be chosen)
//   Wavio::write("out.wav", samples, n, 8000);      // true when the file was written; samples: i16^ with n samples
//   i64 fd = Wavio::begin("out.wav", 8000, n);   Wavio::append(fd, samples, k);   Wavio::end(fd);     // the same in pieces: n is the total number of samples (known first, it is in the header); -1 when the file cannot be made
//   String bytes = Wavio::read("in.wav");           // the bytes of a file ("" when it cannot be read); give them to Sfx::wav_info
#import <stdlib>

struct Wavio {
    static void put32(String s, i64 v) { for i in 0..4 { s.push((char)((v >> (8 * i)) & 255)); } }
    static void put16(String s, i64 v) { for i in 0..2 { s.push((char)((v >> (8 * i)) & 255)); } }
    static bool write(String path, i16^ samples, i64 n, i64 rate) { return Wavio::write_ch(path, samples, n, rate, 1); }
    // `frames` frames of `channels` channels (1 or 2), the samples interleaved (left, right, left, right ...): frames * channels numbers
    static bool write_ch(String path, i16^ samples, i64 frames, i64 rate, i64 channels) {
        if channels < 1 || channels > 2 { return false; }
        i64 n = frames * channels;
        i64 fd = Sys::open_write(path.c());
        if fd < 0 { return false; }
        String h = "RIFF";
        Wavio::put32(h, 36 + n * 2);
        h.append("WAVEfmt ");
        Wavio::put32(h, 16); Wavio::put16(h, 1); Wavio::put16(h, channels); Wavio::put32(h, rate); Wavio::put32(h, rate * 2 * channels); Wavio::put16(h, 2 * channels); Wavio::put16(h, 16);
        h.append("data");
        Wavio::put32(h, n * 2);
        bool ok = Sys::write(fd, h.c(), h.len) == h.len;
        h.free();
        char buf[4096];
        i64 at = 0;
        while ok && at < n {
            i64 k = n - at;
            if k > 2048 { k = 2048; }
            for i in 0..k { i64 s = samples[at + i] & 65535; buf[2 * i] = s & 255; buf[2 * i + 1] = s >> 8; }
            if Sys::write(fd, (char^)@buf, 2 * k) != 2 * k { ok = false; }
            at += k;
        }
        Sys::close(fd);
        return ok;
    }
    static i64 begin(String path, i64 rate, i64 n) {
        i64 fd = Sys::open_write(path.c());
        if fd < 0 { return 0 - 1; }
        String h = "RIFF";
        Wavio::put32(h, 36 + n * 2);
        h.append("WAVEfmt ");
        Wavio::put32(h, 16); Wavio::put16(h, 1); Wavio::put16(h, 1); Wavio::put32(h, rate); Wavio::put32(h, rate * 2); Wavio::put16(h, 2); Wavio::put16(h, 16);
        h.append("data");
        Wavio::put32(h, n * 2);
        bool ok = Sys::write(fd, h.c(), h.len) == h.len;
        h.free();
        if !ok { Sys::close(fd); return 0 - 1; }
        return fd;
    }
    static bool append(i64 fd, i16^ samples, i64 n) {
        char buf[4096];
        i64 at = 0;
        while at < n {
            i64 k = n - at;
            if k > 2048 { k = 2048; }
            for i in 0..k { i64 s = samples[at + i] & 65535; buf[2 * i] = s & 255; buf[2 * i + 1] = s >> 8; }
            if Sys::write(fd, (char^)@buf, 2 * k) != 2 * k { return false; }
            at += k;
        }
        return true;
    }
    static void end(i64 fd) { Sys::close(fd); }
    static String read(String path) {
        String data = "";
        i64 fd = Sys::open_read(path.c());
        if fd < 0 { return data; }
        char buf[4096];
        i64 got = Sys::read(fd, @buf, 4096);
        while got > 0 { for i in 0..got { data.push(buf[i]); } got = Sys::read(fd, @buf, 4096); }
        Sys::close(fd);
        return data;
    }
}
