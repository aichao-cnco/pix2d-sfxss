// pix2d 0.2.0 -- a 2.5D pixel engine: stacks of flat slices drawn one above the other (sprite stacking), on the CPU.   #import <pix2d>   (license: MPL-2.0)
//   using Pix2d;   // the short form
//   Result<Stack, Error> r = Pix2d::from_ascii(text);          // a stack written with characters (.ascii, see below)
//   Frame f = Frame::make(16, 16);   f.clear(0);                // a picture: w * h dots, each 0xRRGGBBAA
//   s.draw(@f, 8, 12);                                          // slice 0 at the bottom, every slice `layer` dots higher
// This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0. If a copy of the MPL was not
// distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.
// 0.1.0 (step X0 of docs/PLAN.md): the Stack (w x h x n dots in String px, 4 bytes each: red, green, blue, alpha, slice after slice),
// the reader of .ascii files and of PNG strips, a Frame to draw on and Stack::draw at angle 0, scale 1. Rotation, shading and outline come in 0.2.0.
//
// The .ascii file (a text a person can write):
//   pix2d-ascii 1
//   size 4 4 2            W H N  (slice 0 is the bottom)
//   height 3              how many dots one slice goes up (optional, default 1)
//   palette
//     . = transparent
//     r = #d03030
//   end
//   slice 0
//   .rr.
//   ...                   exactly H lines of W characters
//   slice 1
//   ...
// A line that starts with `#` is a note, and so is the end of a line after two blanks and a `#` (not inside a picture line). A character that is not in the palette is an error that names the line and the column.
#import <png>

// a picture to draw on: w * h dots, each dot 0xRRGGBBAA (alpha 0 = empty)
struct Frame {
    i64 w;
    i64 h;
    i64[] px;

    static Frame make(i64 w, i64 h) {
        Frame f;
        f.w = w;
        f.h = h;
        f.px = arr(w * h + 1);
        for i in 0..(w * h) { f.px.push(0); }
        return f;
    }
    // every dot of the colour `from` (0xRRGGBBAA, alpha included) becomes `to`: a recoloured enemy from the same sprite; the number of dots changed
    i64 swap_color(self, i64 from, i64 to) {
        i64 k = 0;
        for i = 0 < self.w * self.h; i++ { if self.px[i] == from { self.px[i] = to; k += 1; } }
        return k;
    }
    // every dot that is not empty moves pct percent of the way to the colour rgb (0xRRGGBB): 0 changes nothing, 100 gives the colour; the alpha stays
    void tint(self, i64 rgb, i64 pct) {
        if pct < 0 { pct = 0; }
        if pct > 100 { pct = 100; }
        i64 tr = (rgb >> 16) & 255; i64 tg = (rgb >> 8) & 255; i64 tb = rgb & 255;
        for i = 0 < self.w * self.h; i++ {
            i64 c = self.px[i];
            if (c & 255) == 0 { continue; }
            i64 r = (c >> 24) & 255; i64 g = (c >> 16) & 255; i64 b = (c >> 8) & 255;
            r = r + (tr - r) * pct / 100; g = g + (tg - g) * pct / 100; b = b + (tb - b) * pct / 100;
            self.px[i] = (r << 24) | (g << 16) | (b << 8) | (c & 255);
        }
    }
    // drawing: a filled rectangle (the part outside the picture is cut)
    void fill_rect(self, i64 x, i64 y, i64 w, i64 h, i64 color) {
        for yy = y < y + h; yy++ { for xx = x < x + w; xx++ { self.set(xx, yy, color); } }
    }
    // the outline of a rectangle, one dot wide
    void rect(self, i64 x, i64 y, i64 w, i64 h, i64 color) {
        if w < 1 || h < 1 { return; }
        for xx = x < x + w; xx++ { self.set(xx, y, color); self.set(xx, y + h - 1, color); }
        for yy = y < y + h; yy++ { self.set(x, yy, color); self.set(x + w - 1, yy, color); }
    }
    // a line of one dot between two dots (Bresenham: whole numbers, both ends included)
    void line(self, i64 x0, i64 y0, i64 x1, i64 y1, i64 color) {
        i64 dx = x1 - x0; if dx < 0 { dx = 0 - dx; }
        i64 dy = y1 - y0; if dy < 0 { dy = 0 - dy; }
        i64 sx = 1; if x0 > x1 { sx = 0 - 1; }
        i64 sy = 1; if y0 > y1 { sy = 0 - 1; }
        i64 err = dx - dy;
        while true {
            self.set(x0, y0, color);
            if x0 == x1 && y0 == y1 { break; }
            i64 e2 = 2 * err;
            if e2 > 0 - dy { err -= dy; x0 += sx; }
            if e2 < dx { err += dx; y0 += sy; }
        }
    }
    // the outline of a circle (the midpoint algorithm: whole numbers)
    void circle(self, i64 cx, i64 cy, i64 r, i64 color) {
        if r < 0 { return; }
        i64 x = r; i64 y = 0; i64 err = 1 - r;
        while x >= y {
            self.set(cx + x, cy + y, color); self.set(cx - x, cy + y, color); self.set(cx + x, cy - y, color); self.set(cx - x, cy - y, color);
            self.set(cx + y, cy + x, color); self.set(cx - y, cy + x, color); self.set(cx + y, cy - x, color); self.set(cx - y, cy - x, color);
            y += 1;
            if err < 0 { err += 2 * y + 1; } else { x -= 1; err += 2 * (y - x) + 1; }
        }
    }
    // the dots of `src` that are not empty are put on this picture with the top left at (x, y)
    void blit(self, Frame^ src, i64 x, i64 y) {
        for sy = 0 < src^.h; sy++ { for sx = 0 < src^.w; sx++ {
            i64 c = src^.px[sy * src^.w + sx];
            if (c & 255) != 0 { self.set(x + sx, y + sy, c); }
        } }
    }
    // how many dots are not empty
    i64 count(self) { i64 k = 0; for i = 0 < self.w * self.h; i++ { if (self.px[i] & 255) != 0 { k += 1; } } return k; }
    // the picture mirrored left to right, in place
    void flip_h(self) {
        for y = 0 < self.h; y++ {
            for x = 0 < self.w / 2; x++ {
                i64 a = self.px[y * self.w + x];
                self.px[y * self.w + x] = self.px[y * self.w + self.w - 1 - x];
                self.px[y * self.w + self.w - 1 - x] = a;
            }
        }
    }
    // the picture mirrored top to bottom, in place
    void flip_v(self) {
        for y = 0 < self.h / 2; y++ {
            for x = 0 < self.w; x++ {
                i64 a = self.px[y * self.w + x];
                self.px[y * self.w + x] = self.px[(self.h - 1 - y) * self.w + x];
                self.px[(self.h - 1 - y) * self.w + x] = a;
            }
        }
    }
    // a part of the picture as a new one (what is outside the picture is empty)
    Frame crop(self, i64 x0, i64 y0, i64 w, i64 h) {
        Frame f = Frame::make(w, h);
        for y = 0 < h; y++ {
            for x = 0 < w; x++ {
                i64 sx = x0 + x; i64 sy = y0 + y;
                if sx >= 0 && sy >= 0 && sx < self.w && sy < self.h { f.px[y * w + x] = self.px[sy * self.w + sx]; }
            }
        }
        return f;
    }
    // every dot k x k dots (the nearest neighbour: no new colours; k = 1 .. 16)
    Frame scale(self, i64 k) {
        if k < 1 { k = 1; }
        if k > 16 { k = 16; }
        Frame f = Frame::make(self.w * k, self.h * k);
        for y = 0 < f.h; y++ { for x = 0 < f.w; x++ { f.px[y * f.w + x] = self.px[(y / k) * self.w + x / k]; } }
        return f;
    }
    void free(self) { self.px.free(); }
    // the picture as text for a terminal: one character per dot by its brightness; `ramp` goes from dark to bright (for example " .:-=+*#%@"); an empty dot is a blank
    String to_ascii(self, String ramp) {
        String o = "";
        for y in 0..self.h {
            for x in 0..self.w {
                i64 c = self.px[y * self.w + x];
                if (c & 255) == 0 { o.push(' '); continue; }
                i64 lum = (((c >> 24) & 255) * 30 + ((c >> 16) & 255) * 59 + ((c >> 8) & 255) * 11) / 100;
                i64 k = lum * (ramp.len - 1) / 255;
                o.push(ramp[k]);
            }
            o.push('\n');
        }
        return o;
    }
    // the picture for a colour terminal: every dot two blanks with the colour of the dot as the background (ESC [ 48 ; 2 ; r ; g ; b m)
    String to_ansi(self) {
        String o = "";
        for y in 0..self.h {
            for x in 0..self.w {
                i64 c = self.px[y * self.w + x];
                if (c & 255) == 0 { o.append("  "); continue; }
                o.append("\x1b[48;2;" + stg((c >> 24) & 255) + ";" + stg((c >> 16) & 255) + ";" + stg((c >> 8) & 255) + "m  \x1b[0m");
            }
            o.push('\n');
        }
        return o;
    }
    // the picture as a PNG file (the bytes in a String; write it with Fs::write_bytes): every dot is `scale` x `scale` dots, an empty dot gets the colour `bg` (0xRRGGBB);
    // the data are not squeezed (stored blocks of deflate): the file is about the size of the picture, valid for every reader. 8 bits, red green blue.
    String to_png(self, i64 scale, i64 bg) {
        i64 w = self.w * scale;
        i64 h = self.h * scale;
        String raw = "";
        for y in 0..h {
            raw.push((char)0);                                         // the filter of the row: none
            for x in 0..w {
                i64 c = self.px[(y / scale) * self.w + (x / scale)];
                i64 r = (c >> 24) & 255;
                i64 g = (c >> 16) & 255;
                i64 b = (c >> 8) & 255;
                i64 a = c & 255;
                if a == 0 { r = (bg >> 16) & 255; g = (bg >> 8) & 255; b = bg & 255; }
                raw.push((char)r);
                raw.push((char)g);
                raw.push((char)b);
            }
        }
        // zlib: 78 01, stored blocks of at most 65535 bytes, the Adler-32 of the data
        String z = "";
        z.push((char)120);
        z.push((char)1);
        i64 at = 0;
        i64 a1 = 1;
        i64 a2 = 0;
        for i in 0..raw.len { a1 = (a1 + (raw[i] & 255)) % 65521; a2 = (a2 + a1) % 65521; }
        while at < raw.len || raw.len == 0 {
            i64 n = raw.len - at;
            if n > 65535 { n = 65535; }
            i64 last = 0;
            if at + n >= raw.len { last = 1; }
            z.push((char)last);
            z.push((char)(n & 255));
            z.push((char)((n >> 8) & 255));
            z.push((char)((65535 - n) & 255));
            z.push((char)(((65535 - n) >> 8) & 255));
            for i in 0..n { z.push(raw[at + i]); }
            at += n;
            if last == 1 { break; }
        }
        i64 ad = (a2 << 16) | a1;
        z.push((char)((ad >> 24) & 255)); z.push((char)((ad >> 16) & 255)); z.push((char)((ad >> 8) & 255)); z.push((char)(ad & 255));
        String o = "";
        o.push((char)137); o.append("PNG"); o.push((char)13); o.push((char)10); o.push((char)26); o.push((char)10);
        String ih = "";
        pix_put32(ih, w); pix_put32(ih, h);
        ih.push((char)8); ih.push((char)2); ih.push((char)0); ih.push((char)0); ih.push((char)0);
        pix_chunk(o, "IHDR", ih);
        pix_chunk(o, "IDAT", z);
        pix_chunk(o, "IEND", "");
        return o;
    }
    void clear(self, i64 c) { for i in 0..self.px.len { self.px[i] = c; } }
    void set(self, i64 x, i64 y, i64 c) {
        if x < 0 || y < 0 || x >= self.w || y >= self.h { return; }
        self.px[y * self.w + x] = c;
    }
    i64 get(self, i64 x, i64 y) {
        if x < 0 || y < 0 || x >= self.w || y >= self.h { return 0; }
        return self.px[y * self.w + x];
    }
    // the picture as text: one character per dot, "." for an empty dot, a letter for a colour (a, b, c ... in the order of the first appearance)
    String to_text(self) {
        String o = "";
        i64[] seen = arr(16);
        for y in 0..self.h {
            for x in 0..self.w {
                i64 c = self.px[y * self.w + x];
                if (c & 255) == 0 { o.push('.'); continue; }
                i64 k = 0 - 1;
                for q in 0..seen.len { if seen[q] == c { k = q; } }
                if k < 0 { seen.push(c); k = seen.len - 1; }
                o.push((char)('a' + k));
            }
            o.push('\n');
        }
        return o;
    }
}

struct Stack {
    i64 w;
    i64 h;
    i64 n;
    i64 layer;                  // how many dots one slice goes up when drawn
    String px;                  // w * h * n * 4 bytes: slice 0 first, each slice row by row from the top; red, green, blue, alpha
    String nrm;                 // "" (the normals come from the open faces) or 3 bytes for each dot (x, y, z of the normal, each +128): a dot with 0 0 0 has no normal of its own
    String mat;                 // "" (every dot is matte) or w * h * n bytes: the material of each dot (0 matte, 1 emissive, 2 metal, 3 glass), see Render::lit

    void free(self) { self.px.free(); }
    i64 red(self, i64 z, i64 x, i64 y) { return self.px[((z * self.h + y) * self.w + x) * 4] & 255; }
    i64 green(self, i64 z, i64 x, i64 y) { return self.px[((z * self.h + y) * self.w + x) * 4 + 1] & 255; }
    i64 blue(self, i64 z, i64 x, i64 y) { return self.px[((z * self.h + y) * self.w + x) * 4 + 2] & 255; }
    i64 alpha(self, i64 z, i64 x, i64 y) { return self.px[((z * self.h + y) * self.w + x) * 4 + 3] & 255; }
    // the normal given for the dot (nx, ny, nz in -127..127), or false when it has none
    bool normal_of(self, i64 z, i64 x, i64 y, i64^ out) {
        if self.nrm.len == 0 { return false; }
        i64 at = ((z * self.h + y) * self.w + x) * 3;
        i64 a = (self.nrm[at] & 255) - 128; i64 b = (self.nrm[at + 1] & 255) - 128; i64 c = (self.nrm[at + 2] & 255) - 128;
        if a == 0 && b == 0 && c == 0 { return false; }
        out[0] = a; out[1] = b; out[2] = c;
        return true;
    }
    // the material of the dot: 0 matte, 1 emissive (glows), 2 metal (a bright spot where it faces the light), 3 glass
    i64 kind(self, i64 z, i64 x, i64 y) {
        if self.mat.len == 0 { return 0; }
        return self.mat[(z * self.h + y) * self.w + x] & 255;
    }
    // the dot as 0xRRGGBBAA
    i64 rgba(self, i64 z, i64 x, i64 y) {
        return (self.red(z, x, y) << 24) | (self.green(z, x, y) << 16) | (self.blue(z, x, y) << 8) | self.alpha(z, x, y);
    }

    // draw with the corner of slice 0 (its top left dot) at (x0, y0): slice z goes z * layer dots up; a later slice covers an earlier one
    void draw(self, Frame^ f, i64 x0, i64 y0) {
        for z in 0..self.n {
            for y in 0..self.h {
                for x in 0..self.w {
                    if self.alpha(z, x, y) != 0 { f^.set(x0 + x, y0 + y - z * self.layer, self.rgba(z, x, y)); }
                }
            }
        }
    }
}


i64 pix_isqrt(i64 v) { if v <= 0 { return 0; } i64 r = 1; while r * r <= v { r += 1; } return r - 1; }
// the colour of a dot of a material in the light: pct is the percent that the faces gave; best is the best light on an open face (0 to 1024)
i64 pix_material(i64 c, i64 kind, i64 pct, i64 best) {
    if kind == 1 { return pix_shade(c, 135); }                                   // emissive: it glows, whatever the light
    if kind == 2 { if best > 800 { return pix_shade(c, 135); } return pix_shade(c, pct * 80 / 100); }     // metal: dark, with a bright spot where a face looks at the light
    if kind == 3 { return pix_shade(c, 60 + best * 70 / 1024); }                 // glass: dark, bright where the light strikes
    return pix_shade(c, pct);
}

// ---- 0.2.0 (step X1): rotation, scale, shading, outline. Whole numbers only (a table of sine in 1/1024), so every machine draws the same dots.
String pix_sintab() { return "0,18,36,54,71,89,107,125,143,160,178,195,213,230,248,265,282,299,316,333,350,367,384,400,416,433,449,465,481,496,512,527,543,558,573,587,602,616,630,644,658,672,685,698,711,724,737,749,761,773,784,796,807,818,828,839,849,859,868,878,887,896,904,912,920,928,935,943,949,956,962,968,974,979,984,989,994,998,1002,1005,1008,1011,1014,1016,1018,1020,1022,1023,1023,1024,1024"; }
i64[] pix_sin_cache;
bool pix_sin_ready;
// sin(a degrees) * 1024, rounded; a is any whole number
i64 pix_sin(i64 a) {
    if !pix_sin_ready {
        String[] p = pix_sintab().split(",");
        pix_sin_cache = arr(100);
        for i in 0..p.len { pix_sin_cache.push(p[i].to_int()); }
        pix_sin_ready = true;
    }
    i64 m = a % 360;
    if m < 0 { m += 360; }
    if m <= 90 { return pix_sin_cache[m]; }
    if m <= 180 { return pix_sin_cache[180 - m]; }
    if m <= 270 { return 0 - pix_sin_cache[m - 180]; }
    return 0 - pix_sin_cache[360 - m];
}
i64 pix_cos(i64 a) { return pix_sin(a + 90); }
// the colour 0xRRGGBBAA with its red, green and blue multiplied by pct / 100
i64 pix_shade(i64 c, i64 pct) {
    i64 r = ((c >> 24) & 255) * pct / 100;
    i64 g = ((c >> 16) & 255) * pct / 100;
    i64 b = ((c >> 8) & 255) * pct / 100;
    if r > 255 { r = 255; }
    if g > 255 { g = 255; }
    if b > 255 { b = 255; }
    return (r << 24) | (g << 16) | (b << 8) | (c & 255);
}


// ---- the PNG writer: the CRC-32 of a chunk and the chunk itself
i64[] pix_crc_table;
bool pix_crc_ready;
void pix_put32(String o, i64 v) { o.push((char)((v >> 24) & 255)); o.push((char)((v >> 16) & 255)); o.push((char)((v >> 8) & 255)); o.push((char)(v & 255)); }
i64 pix_crc(String data) {
    if !pix_crc_ready {
        pix_crc_table = arr(300);
        for n in 0..256 {
            i64 c = n;
            for k in 0..8 { if (c & 1) != 0 { c = 3988292384 xor (c >> 1); } else { c = c >> 1; } }
            pix_crc_table.push(c);
        }
        pix_crc_ready = true;
    }
    i64 c = 4294967295;
    for i in 0..data.len { c = pix_crc_table[(c xor (data[i] & 255)) & 255] xor (c >> 8); }
    return c xor 4294967295;
}
void pix_chunk(String o, String tag, String body) {
    pix_put32(o, body.len);
    String tb = tag + body;
    o.append(tb);
    pix_put32(o, pix_crc(tb));
}


// a little-endian 32 bit number at `at` of the bytes of a String
i64 pix_le32(String d, i64 at) { return (d[at] & 255) | ((d[at + 1] & 255) << 8) | ((d[at + 2] & 255) << 16) | ((d[at + 3] & 255) << 24); }
// a drawn stack: a picture and the dot of it where the stack stands (ox, oy: the middle of the bottom slice)
struct Sprite {
    Frame f;
    i64 ox;
    i64 oy;
    void free(self) { self.f.free(); }
    // copy the dots that are not empty onto `to`, the standing dot at (x, y)
    void draw(self, Frame^ to, i64 x, i64 y) {
        for sy in 0..self.f.h {
            for sx in 0..self.f.w {
                i64 c = self.f.px[sy * self.f.w + sx];
                if (c & 255) != 0 { to^.set(x - self.ox + sx, y - self.oy + sy, c); }
            }
        }
    }
    // a dot that is empty and touches (up, down, left, right) a dot that is not empty becomes `color` (inside the picture; the picture has a margin of one scale)
    void outline(self, i64 color) {
        i64[] add = arr(64);
        for sy in 0..self.f.h {
            for sx in 0..self.f.w {
                if (self.f.get(sx, sy) & 255) != 0 { continue; }
                if (self.f.get(sx - 1, sy) & 255) != 0 || (self.f.get(sx + 1, sy) & 255) != 0 || (self.f.get(sx, sy - 1) & 255) != 0 || (self.f.get(sx, sy + 1) & 255) != 0 {
                    add.push(sy * self.f.w + sx);
                }
            }
        }
        for i in 0..add.len { self.f.px[add[i]] = color; }
        add.free();
    }
}

struct Render {
    // the stack lit from one side (H1): every dot gets a percent of its colour by the faces of its voxel that can be seen: a dot with nothing above it has its top face
    // in the light (100); another one by the lateral faces that have no neighbour: 55 + 45 * (the best of max(0, normal . light)) where the normal of a face is turned
    // by `angle` as the picture will be, and the light comes from la degrees on the screen: 0 from the right, 90 from the front (the viewer), 180 from the left,
    // 270 from behind; a dot with all its neighbours is 55. Draw the result with stack() / smooth() at the same angle.
    static Stack lit(Stack^ s, i64 angle, i64 la) {
        Stack r;
        r.mat = "";
        r.nrm = "";
        r.w = s^.w; r.h = s^.h; r.n = s^.n; r.layer = s^.layer;
        r.px = "";
        i64 cs = pix_cos(angle);
        i64 sn = pix_sin(angle);
        i64 lx = pix_cos(la);
        i64 ly = pix_sin(la);
        for z in 0..s^.n {
            for y in 0..s^.h {
                for x in 0..s^.w {
                    i64 pct = 55;
                    i64 bestl = 0;
                    if s^.alpha(z, x, y) == 0 { pct = 100; }
                    bool top = z + 1 >= s^.n;
                    if !top { top = s^.alpha(z + 1, x, y) == 0; }
                    if s^.alpha(z, x, y) == 0 {
                        pct = 100;
                    } else if top {
                        pct = 100;
                        bestl = 1024;
                    } else {
                        i64 best = 0;
                        for f in 0..4 {
                            i64 nx = 0;
                            i64 ny = 0;
                            if f == 0 { nx = 0 - 1; } else if f == 1 { nx = 1; } else if f == 2 { ny = 0 - 1; } else { ny = 1; }
                            i64 qx = x + nx;
                            i64 qy = y + ny;
                            bool open = qx < 0 || qy < 0 || qx >= s^.w || qy >= s^.h;
                            if !open { open = s^.alpha(z, qx, qy) == 0; }
                            if !open { continue; }
                            i64 sx = nx * cs - ny * sn;
                            i64 sy = nx * sn + ny * cs;
                            i64 dot = (sx * lx + sy * ly) >> 10;
                            if dot > best { best = dot; }
                        }
                        pct = 55 + 45 * best / 1024;
                        bestl = best;
                    }
                    i64 c = pix_material(s^.rgba(z, x, y), s^.kind(z, x, y), pct, bestl);
                    r.px.push((char)((c >> 24) & 255));
                    r.px.push((char)((c >> 16) & 255));
                    r.px.push((char)((c >> 8) & 255));
                    r.px.push((char)(c & 255));
                }
            }
        }
        return r;
    }

    // the stack lit with normals (the shading of a rounded object): the normal of a dot is the sum of the faces of its voxel that are open (a top face, four side faces), so a dot at the edge
    // of a ball gets a slanted normal; the light comes from la degrees on the screen (0 right, 90 front, 180 left, 270 behind) and from 45 degrees above; the percent is
    // 45 + 55 * the cosine between the normal (turned by `angle`) and the light, at least 45. Materials as in lit().
    static Stack lit_smooth(Stack^ s, i64 angle, i64 la) {
        Stack r;
        r.mat = "";
        r.nrm = "";
        r.w = s^.w; r.h = s^.h; r.n = s^.n; r.layer = s^.layer;
        r.mat = s^.mat + "";
        r.nrm = s^.nrm + "";
        r.px = "";
        i64 cs = pix_cos(angle);
        i64 sn = pix_sin(angle);
        i64 el = pix_cos(45);                                                  // the light is 45 degrees above: the flat part of it is cos 45, the height sin 45
        i64 lx = pix_cos(la) * el / 1024;
        i64 ly = pix_sin(la) * el / 1024;
        i64 lz = pix_sin(45);
        for z in 0..s^.n {
            for y in 0..s^.h {
                for x in 0..s^.w {
                    i64 c0 = s^.rgba(z, x, y);
                    if s^.alpha(z, x, y) == 0 {
                        r.px.push((char)((c0 >> 24) & 255)); r.px.push((char)((c0 >> 16) & 255)); r.px.push((char)((c0 >> 8) & 255)); r.px.push((char)(c0 & 255));
                        continue;
                    }
                    i64 nx = 0; i64 ny = 0; i64 nz = 0;
                    if z + 1 >= s^.n || s^.alpha(z + 1, x, y) == 0 { nz = 1; }
                    for f in 0..4 {
                        i64 dx = 0; i64 dy = 0;
                        if f == 0 { dx = 0 - 1; } else if f == 1 { dx = 1; } else if f == 2 { dy = 0 - 1; } else { dy = 1; }
                        i64 qx = x + dx; i64 qy = y + dy;
                        bool open = qx < 0 || qy < 0 || qx >= s^.w || qy >= s^.h;
                        if !open { open = s^.alpha(z, qx, qy) == 0; }
                        if open { nx += dx; ny += dy; }
                    }
                    i64[] own = arr(4);
                    own.push(0); own.push(0); own.push(0);
                    if s^.normal_of(z, x, y, @own[0]) { nx = own[0]; ny = own[1]; nz = own[2]; }
                    own.free();
                    i64 pct = 45;
                    i64 dot = 0;
                    i64 len2 = nx * nx + ny * ny + nz * nz;
                    if len2 > 0 {
                        i64 sx = nx * cs - ny * sn;
                        i64 sy = nx * sn + ny * cs;                          // x 1024
                        i64 len = pix_isqrt(len2 * 1024 * 1024);              // the length x 1024
                        dot = ((sx * lx + sy * ly) / 1024 + nz * 1024 * lz / 1024) * 1024 / len;
                        if dot < 0 { dot = 0; }
                        if dot > 1024 { dot = 1024; }
                        pct = 45 + 55 * dot / 1024;
                    }
                    i64 c = pix_material(c0, s^.kind(z, x, y), pct, dot);
                    r.px.push((char)((c >> 24) & 255)); r.px.push((char)((c >> 16) & 255)); r.px.push((char)((c >> 8) & 255)); r.px.push((char)(c & 255));
                }
            }
        }
        return r;
    }

    // the same picture as stack(), looked at more closely: every dot of the picture is looked up sub x sub times inside its cell and gets the colour that most of
    // the samples have (an empty dot when fewer than half of the samples are lit): the edges of a turned stack are smoother and the holes of the 45 degrees picture are
    // gone. sub = 1 is stack(). At 0, 90, 180 and 270 degrees the result is the same as stack() (all the samples of a cell fall in one dot).
    static Sprite smooth(Stack^ s, i64 angle, i64 scale, i64 dark, i64 sub) {
        if sub < 2 { return Render::stack(s, angle, scale, dark); }
        i64 size = (s^.w + s^.h) * scale + 2 * scale;
        i64 up = s^.n * s^.layer * scale;
        Sprite sp;
        sp.f = Frame::make(size, size + up);
        sp.f.clear(0);
        sp.ox = size / 2;
        sp.oy = size / 2 + up;
        i64 cs = pix_cos(angle);
        i64 sn = pix_sin(angle);
        i64 px0 = s^.w / 2;
        i64 py0 = s^.h / 2;
        i64 ex = s^.w - 1 - px0;
        i64 ey = s^.h - 1 - py0;
        i64 r2 = 0;
        for cy in 0..2 {
            for cx in 0..2 {
                i64 ddx = px0;
                if cx == 1 { ddx = ex; }
                i64 ddy = py0;
                if cy == 1 { ddy = ey; }
                if ddx * ddx + ddy * ddy > r2 { r2 = ddx * ddx + ddy * ddy; }
            }
        }
        i64 rad = 1;
        while rad * rad < r2 { rad += 1; }
        i64 total = sub * sub;
        i64[] seen = arr(16);
        i64[] cnt = arr(16);
        for q in 0..16 { seen.push(0); cnt.push(0); }
        for z in 0..s^.n {
            i64 pct = 100;
            if dark < 100 && s^.n > 1 { pct = dark + (100 - dark) * z / (s^.n - 1); }
            for ry in (0 - rad)..(rad + 1) {
                for rx in (0 - rad)..(rad + 1) {
                    i64 kinds = 0;
                    i64 lit = 0;
                    for iy in 0..sub {
                        for ix in 0..sub {
                            i64 fx = rx * 1024 + ((2 * ix + 1) * 512) / sub - 512;
                            i64 fy = ry * 1024 + ((2 * iy + 1) * 512) / sub - 512;
                            i64 x = ((((fx * cs + fy * sn) >> 10) + 512) >> 10) + px0;
                            i64 y = ((((fy * cs - fx * sn) >> 10) + 512) >> 10) + py0;
                            if x < 0 || y < 0 || x >= s^.w || y >= s^.h { continue; }
                            if s^.alpha(z, x, y) == 0 { continue; }
                            lit += 1;
                            i64 c0 = s^.rgba(z, x, y);
                            i64 found = 0 - 1;
                            for q in 0..kinds { if seen[q] == c0 { found = q; } }
                            if found < 0 { seen[kinds] = c0; cnt[kinds] = 1; kinds += 1; } else { cnt[found] += 1; }
                        }
                    }
                    if lit * 2 < total || kinds == 0 { continue; }
                    i64 best = 0;
                    for q in 1..kinds { if cnt[q] > cnt[best] { best = q; } }
                    i64 c = pix_shade(seen[best], pct);
                    i64 bx = sp.ox + rx * scale;
                    i64 by = sp.oy + ry * scale - z * s^.layer * scale;
                    for qy in 0..scale { for qx in 0..scale { sp.f.set(bx + qx, by + qy, c); } }
                }
            }
        }
        return sp;
    }

    // the stack turned by `angle` degrees (around the dot (w / 2, h / 2)), every dot a block of scale x scale, shaded from `dark` percent (the bottom slice) to 100 percent (the top
    // slice) when dark < 100. The picture has a margin of `scale` dots on every side.
    static Sprite stack(Stack^ s, i64 angle, i64 scale, i64 dark) {
        i64 size = (s^.w + s^.h) * scale + 2 * scale;
        i64 up = s^.n * s^.layer * scale;
        Sprite sp;
        sp.f = Frame::make(size, size + up);
        sp.f.clear(0);
        sp.ox = size / 2;
        sp.oy = size / 2 + up;
        i64 cs = pix_cos(angle);
        i64 sn = pix_sin(angle);
        i64 px0 = s^.w / 2;
        i64 py0 = s^.h / 2;
        // for every dot of the turned picture look where it comes from (the opposite turn): no holes and no dots that fall on each other, at any angle
        i64 ex = s^.w - 1 - px0;
        i64 ey = s^.h - 1 - py0;
        i64 r2 = 0;
        for cy in 0..2 {
            for cx in 0..2 {
                i64 ddx = px0;
                if cx == 1 { ddx = ex; }
                i64 ddy = py0;
                if cy == 1 { ddy = ey; }
                if ddx * ddx + ddy * ddy > r2 { r2 = ddx * ddx + ddy * ddy; }
            }
        }
        i64 rad = 0;
        while rad * rad < r2 { rad += 1; }
        for z in 0..s^.n {
            i64 pct = 100;
            if dark < 100 && s^.n > 1 { pct = dark + (100 - dark) * z / (s^.n - 1); }
            for ry in (0 - rad)..(rad + 1) {
                for rx in (0 - rad)..(rad + 1) {
                    i64 x = ((rx * cs + ry * sn + 512) >> 10) + px0;
                    i64 y = ((ry * cs - rx * sn + 512) >> 10) + py0;
                    if x < 0 || y < 0 || x >= s^.w || y >= s^.h { continue; }
                    if s^.alpha(z, x, y) == 0 { continue; }
                    i64 c = pix_shade(s^.rgba(z, x, y), pct);
                    i64 bx = sp.ox + rx * scale;
                    i64 by = sp.oy + ry * scale - z * s^.layer * scale;
                    for qy in 0..scale { for qx in 0..scale { sp.f.set(bx + qx, by + qy, c); } }
                }
            }
        }
        return sp;
    }
}

// ---- HD-2D (step H0): the look of pixel art in a lit scene with depth: soft light, glow, a blurred distance, dark corners. Effects work on a Frame (the dots are 0xRRGGBBAA; the
// alpha is not changed; draw on an opaque background first: `Fx::background`). Whole numbers only, so every machine makes the same picture.
struct Fx {
    // every dot that is empty becomes `rgb` (0xRRGGBB) and opaque
    static void background(Frame^ f, i64 rgb) {
        for i in 0..f^.px.len { if (f^.px[i] & 255) == 0 { f^.px[i] = (rgb << 8) | 255; } }
    }
    // the colour of every dot multiplied by pct / 100 (more than 100 brightens, clamped)
    static void scale(Frame^ f, i64 pct) {
        for i in 0..f^.px.len { f^.px[i] = pix_shade(f^.px[i], pct); }
    }
    // a box blur: every dot becomes the average of the (2r+1) x (2r+1) dots around it (the border repeats its own dots); alpha is kept
    static void blur(Frame^ f, i64 r) {
        if r < 1 { return; }
        i64 w = f^.w;
        i64 h = f^.h;
        i64[] tmp = arr(w * h + 1);
        for i in 0..(w * h) { tmp.push(0); }
        i64 n = 2 * r + 1;
        for y in 0..h {                                                   // horizontal
            for x in 0..w {
                i64 sr = 0; i64 sg = 0; i64 sb = 0;
                for k in (0 - r)..(r + 1) {
                    i64 xx = x + k;
                    if xx < 0 { xx = 0; }
                    if xx >= w { xx = w - 1; }
                    i64 c = f^.px[y * w + xx];
                    sr += (c >> 24) & 255; sg += (c >> 16) & 255; sb += (c >> 8) & 255;
                }
                tmp[y * w + x] = ((sr / n) << 24) | ((sg / n) << 16) | ((sb / n) << 8) | (f^.px[y * w + x] & 255);
            }
        }
        for y in 0..h {                                                   // vertical
            for x in 0..w {
                i64 sr = 0; i64 sg = 0; i64 sb = 0;
                for k in (0 - r)..(r + 1) {
                    i64 yy = y + k;
                    if yy < 0 { yy = 0; }
                    if yy >= h { yy = h - 1; }
                    i64 c = tmp[yy * w + x];
                    sr += (c >> 24) & 255; sg += (c >> 16) & 255; sb += (c >> 8) & 255;
                }
                f^.px[y * w + x] = ((sr / n) << 24) | ((sg / n) << 16) | ((sb / n) << 8) | (f^.px[y * w + x] & 255);
            }
        }
        tmp.free();
    }
    // glow: the dots that are brighter than `threshold` (0..255, by 30% red + 59% green + 11% blue) are blurred with radius r and added, pct percent, to the picture
    static void bloom(Frame^ f, i64 threshold, i64 r, i64 pct) {
        Frame g = Frame::make(f^.w, f^.h);
        for i in 0..f^.px.len {
            i64 c = f^.px[i];
            i64 lum = (((c >> 24) & 255) * 30 + ((c >> 16) & 255) * 59 + ((c >> 8) & 255) * 11) / 100;
            if lum >= threshold { g.px[i] = c | 255; } else { g.px[i] = 255; }
        }
        Fx::blur(@g, r);
        for i in 0..f^.px.len {
            i64 c = f^.px[i];
            i64 b = g.px[i];
            i64 rr = ((c >> 24) & 255) + (((b >> 24) & 255) * pct) / 100;
            i64 gg = ((c >> 16) & 255) + (((b >> 16) & 255) * pct) / 100;
            i64 bb = ((c >> 8) & 255) + (((b >> 8) & 255) * pct) / 100;
            if rr > 255 { rr = 255; }
            if gg > 255 { gg = 255; }
            if bb > 255 { bb = 255; }
            f^.px[i] = (rr << 24) | (gg << 16) | (bb << 8) | (c & 255);
        }
        g.free();
    }
    // a point of light: the colour `rgb` (0xRRGGBB) added to the dots within `radius` of (x, y), strength pct percent in the middle and nothing at the radius (a straight fall)
    static void light(Frame^ f, i64 x, i64 y, i64 radius, i64 rgb, i64 pct) {
        if radius < 1 { return; }
        for yy in (y - radius)..(y + radius + 1) {
            for xx in (x - radius)..(x + radius + 1) {
                if xx < 0 || yy < 0 || xx >= f^.w || yy >= f^.h { continue; }
                i64 dx = xx - x;
                i64 dy = yy - y;
                i64 d2 = dx * dx + dy * dy;
                if d2 >= radius * radius { continue; }
                i64 d = 0;
                while d * d < d2 { d += 1; }
                i64 k = (radius - d) * pct / radius;                          // 0 .. pct
                i64 c = f^.px[yy * f^.w + xx];
                i64 rr = ((c >> 24) & 255) + (((rgb >> 16) & 255) * k) / 100;
                i64 gg = ((c >> 16) & 255) + (((rgb >> 8) & 255) * k) / 100;
                i64 bb = ((c >> 8) & 255) + ((rgb & 255) * k) / 100;
                if rr > 255 { rr = 255; }
                if gg > 255 { gg = 255; }
                if bb > 255 { bb = 255; }
                f^.px[yy * f^.w + xx] = (rr << 24) | (gg << 16) | (bb << 8) | (c & 255);
            }
        }
    }
    // dark corners: the picture is darkened by up to `pct` percent at the corners (by the square of the distance from the middle: nothing in the middle)
    static void vignette(Frame^ f, i64 pct) {
        i64 cx2 = f^.w - 1;                                               // twice the middle
        i64 cy2 = f^.h - 1;
        i64 dmax = cx2 * cx2 + cy2 * cy2;
        if dmax < 1 { return; }
        for y in 0..f^.h {
            for x in 0..f^.w {
                i64 dx = 2 * x - cx2;
                i64 dy = 2 * y - cy2;
                i64 k = 100 - pct * (dx * dx + dy * dy) / dmax;
                f^.px[y * f^.w + x] = pix_shade(f^.px[y * f^.w + x], k);
            }
        }
    }
    // a blurred distance: the rows within `band` rows of `focus_y` stay sharp; farther rows get more of the blurred picture (blur radius r), all of it after `ramp` more rows
    static void tilt_shift(Frame^ f, i64 focus_y, i64 band, i64 ramp, i64 r) {
        if ramp < 1 { ramp = 1; }
        Frame b = Frame::make(f^.w, f^.h);
        for i in 0..f^.px.len { b.px[i] = f^.px[i]; }
        Fx::blur(@b, r);
        for y in 0..f^.h {
            i64 d = y - focus_y;
            if d < 0 { d = 0 - d; }
            i64 wgt = 0;
            if d > band { wgt = (d - band) * 100 / ramp; }
            if wgt > 100 { wgt = 100; }
            if wgt == 0 { continue; }
            for x in 0..f^.w {
                i64 c = f^.px[y * f^.w + x];
                i64 o = b.px[y * f^.w + x];
                i64 rr = (((c >> 24) & 255) * (100 - wgt) + ((o >> 24) & 255) * wgt) / 100;
                i64 gg = (((c >> 16) & 255) * (100 - wgt) + ((o >> 16) & 255) * wgt) / 100;
                i64 bb = (((c >> 8) & 255) * (100 - wgt) + ((o >> 8) & 255) * wgt) / 100;
                f^.px[y * f^.w + x] = (rr << 24) | (gg << 16) | (bb << 8) | (c & 255);
            }
        }
        b.free();
    }
    // a soft shadow under an object: an ellipse (rx, ry) centred at (x, y) that darkens the dots by pct percent in the middle and nothing at the edge
    static void shadow(Frame^ f, i64 x, i64 y, i64 rx, i64 ry, i64 pct) {
        if rx < 1 || ry < 1 { return; }
        for yy in (y - ry)..(y + ry + 1) {
            for xx in (x - rx)..(x + rx + 1) {
                if xx < 0 || yy < 0 || xx >= f^.w || yy >= f^.h { continue; }
                i64 dx = xx - x;
                i64 dy = yy - y;
                i64 q = (dx * dx * 100) / (rx * rx) + (dy * dy * 100) / (ry * ry);      // 0 in the middle, 100 on the edge of the ellipse
                if q >= 100 { continue; }
                i64 k = 100 - pct * (100 - q) / 100;
                f^.px[yy * f^.w + xx] = pix_shade(f^.px[yy * f^.w + xx], k);
            }
        }
    }
    // the look of HD-2D in one call: a little glow, a blurred distance (the focus in the middle row), dark corners
    static void hd2d(Frame^ f) {
        Fx::bloom(f, 190, 3, 45);
        Fx::tilt_shift(f, f^.h / 2, f^.h / 6, f^.h / 4, 2);
        Fx::vignette(f, 38);
    }
}

// the readers (outside Stack: a Result<Stack, Error> cannot be made inside the struct it holds)
struct Pix2d {
    // the stack from the dots of a PNG picture: n slices side by side, each (width / n) wide
    static Result<Stack, Error> from_png_strip(String data, i64 n, i64 layer) {
        bool ok = false;
        Image im = Png::decode(data, @ok);
        if !ok { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: the picture is not a PNG that can be read")); }
        if n < 1 || im.w % n != 0 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: the width of the strip is not a whole number of slices")); }
        Stack s;
        s.mat = "";
        s.nrm = "";
        s.w = im.w / n;
        s.h = im.h;
        s.n = n;
        s.layer = layer;
        s.px = "";
        for z in 0..n {
            for y in 0..s.h {
                for x in 0..s.w {
                    s.px.push((char)im.red(z * s.w + x, y));
                    s.px.push((char)im.green(z * s.w + x, y));
                    s.px.push((char)im.blue(z * s.w + x, y));
                    s.px.push((char)im.alpha(z * s.w + x, y));
                }
            }
        }
        return Result<Stack, Error>::Ok(s);
    }

    // the stack from a MagicaVoxel file (.vox, version 150 or 200): the model of the first SIZE / XYZI chunks; a voxel (x, y, z) becomes the dot (x, size_y - 1 - y) of the slice z
    // (the model stands on its z = 0 layer; the front of MagicaVoxel, y = 0, is the bottom of the picture); the colours come from the RGBA chunk (when the file has none, the dots are
    // shades of grey by the colour index: the default palette of MagicaVoxel is not built in); the transforms of a scene (nTRN, nGRP, nSHP, models after the first) are not read.
    static Result<Stack, Error> from_vox(String d) {
        if d.len < 20 || d[0] != 'V' || d[1] != 'O' || d[2] != 'X' || d[3] != ' ' { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: this is not a .vox file (it must start with VOX )")); }
        i64 at = 8;
        i64 sx = 0; i64 sy = 0; i64 sz = 0;
        i64 nvox = 0; i64 vat = 0;
        i64[] pal = arr(260);
        bool have_pal = false;
        bool have_size = false;
        bool have_xyzi = false;
        while at + 12 <= d.len {
            String tag = d.slice(at, at + 4) + "";
            i64 n = pix_le32(d, at + 4);
            i64 kids = pix_le32(d, at + 8);
            i64 body = at + 12;
            if tag == "MAIN" { at = body; continue; }                      // the children follow at once
            if body + n > d.len { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: the .vox file is cut short")); }
            if tag == "SIZE" && !have_size { sx = pix_le32(d, body); sy = pix_le32(d, body + 4); sz = pix_le32(d, body + 8); have_size = true; }
            if tag == "XYZI" && have_size && !have_xyzi { nvox = pix_le32(d, body); vat = body + 4; have_xyzi = true; if vat + nvox * 4 > d.len { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: the voxels are cut short")); } }
            if tag == "RGBA" && n >= 1024 {
                for q in 0..256 { pal.push(((d[body + q * 4] & 255) << 24) | ((d[body + q * 4 + 1] & 255) << 16) | ((d[body + q * 4 + 2] & 255) << 8) | 255); }
                have_pal = true;
            }
            at = body + n + kids;
        }
        if !have_size || !have_xyzi { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: the .vox file has no SIZE and XYZI chunk")); }
        if sx < 1 || sy < 1 || sz < 1 || sx * sy * sz > 4000000 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: the size of the model is not usable")); }
        i64[] col = arr(256);                                           // colour index 1..255 of the voxel -> 0xRRGGBBAA
        for q in 0..256 {
            if have_pal { col.push(pal[q]); } else { i64 g = (q * 255) / 255; col.push((g << 24) | (g << 16) | (g << 8) | 255); }
        }
        String px = "";
        i64 total = sx * sy * sz;
        for q in 0..total * 4 { px.push((char)0); }
        for v in 0..nvox {
            i64 x = d[vat + v * 4] & 255;
            i64 y = d[vat + v * 4 + 1] & 255;
            i64 z = d[vat + v * 4 + 2] & 255;
            i64 ci = d[vat + v * 4 + 3] & 255;
            if x >= sx || y >= sy || z >= sz || ci == 0 { continue; }
            // the palette entry of the index i is the entry i - 1 of the RGBA chunk
            i64 c = col[ci - 1];
            i64 o = ((z * sy + (sy - 1 - y)) * sx + x) * 4;
            px[o] = (char)((c >> 24) & 255);
            px[o + 1] = (char)((c >> 16) & 255);
            px[o + 2] = (char)((c >> 8) & 255);
            px[o + 3] = (char)255;
        }
        Stack st;
        st.mat = "";
        st.nrm = "";
        st.w = sx;
        st.h = sy;
        st.n = sz;
        st.layer = 1;
        st.px = px;
        return Result<Stack, Error>::Ok(st);
    }

    // the stack from the text of an .ascii file
    static Result<Stack, Error> from_ascii(String text) {
        String[] lines = text.split("\n");
        i64 w = 0;
        i64 h = 0;
        i64 n = 0;
        i64 layer = 1;
        i64[] pal_ch = arr(8);               // the characters of the palette
        i64[] pal_col = arr(8);              // their colours 0xRRGGBBAA
        Stack s;
        s.mat = "";
        s.nrm = "";
        s.px = "";
        bool header = false;
        bool in_pal = false;
        bool have_size = false;
        i64 slice = 0 - 1;                   // the slice being read
        i64 row = 0;                         // the next line of the slice
        i64 ln = 0;
        while ln < lines.len {
            String raw = lines[ln] + "";
            ln += 1;
            String l = raw + "";
            if slice < 0 {
                // a note: a line that starts with #, or the end of a line after two blanks and a #  (a colour  r = #d03030  has one blank)
                i64 hash = l.find("  #");
                if hash >= 0 { l = l.slice(0, hash) + ""; }
            }
            String t = l.trim() + "";
            if slice < 0 && t.starts_with("#") { continue; }
            if slice >= 0 && row < h {
                // a line of the picture: exactly w characters (blanks count)
                if l.len == 0 && raw.len == 0 { continue; }
                if l.len != w { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: line " + stg(ln) + ": a line of a slice has " + stg(l.len) + " characters, " + stg(w) + " were expected")); }
                for x in 0..w {
                    i64 k = 0 - 1;
                    for q in 0..pal_ch.len { if pal_ch[q] == l[x] { k = q; } }
                    if k < 0 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: line " + stg(ln) + " column " + stg(x + 1) + ": the character '" + l.slice(x, x + 1) + "' is not in the palette")); }
                    i64 c = pal_col[k];
                    s.px.push((char)((c >> 24) & 255));
                    s.px.push((char)((c >> 16) & 255));
                    s.px.push((char)((c >> 8) & 255));
                    s.px.push((char)(c & 255));
                }
                row += 1;
                continue;
            }
            if t.len == 0 { continue; }
            if !header {
                if t != "pix2d-ascii 1" { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: line " + stg(ln) + ": the first line must be  pix2d-ascii 1")); }
                header = true;
                continue;
            }
            if in_pal {
                if t == "end" { in_pal = false; continue; }
                // "r = #d03030"  or  ". = transparent"
                i64 eq = t.find("=");
                if eq < 1 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: line " + stg(ln) + ": a palette line is  CHARACTER = #rrggbb  or  CHARACTER = transparent")); }
                String ch = t.slice(0, eq).trim() + "";
                String val = t.slice(eq + 1, t.len).trim() + "";
                if ch.len != 1 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: line " + stg(ln) + ": the left side of a palette line is one character")); }
                i64 col = 0;
                if val != "transparent" {
                    if val.len != 7 || val[0] != '#' { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: line " + stg(ln) + ": a colour is #rrggbb")); }
                    for q in 1..7 {
                        i64 d = val[q];
                        i64 v = 0 - 1;
                        if d >= '0' && d <= '9' { v = d - '0'; }
                        if d >= 'a' && d <= 'f' { v = d - 'a' + 10; }
                        if d >= 'A' && d <= 'F' { v = d - 'A' + 10; }
                        if v < 0 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: line " + stg(ln) + ": a colour is #rrggbb")); }
                        col = col * 16 + v;
                    }
                    col = (col << 8) | 255;
                }
                pal_ch.push(ch[0]);
                pal_col.push(col);
                continue;
            }
            if t == "palette" { in_pal = true; continue; }
            if t.starts_with("size ") {
                String[] p = t.slice(5, t.len).split(" ");
                if p.len != 3 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: line " + stg(ln) + ": size W H N")); }
                w = p[0].to_int();
                h = p[1].to_int();
                n = p[2].to_int();
                if w < 1 || h < 1 || n < 1 || w * h * n > 4000000 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: line " + stg(ln) + ": the size is not usable")); }
                have_size = true;
                continue;
            }
            if t.starts_with("height ") { layer = t.slice(7, t.len).to_int(); continue; }
            if t.starts_with("slice ") {
                if !have_size { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: line " + stg(ln) + ": the line  size W H N  comes before the first slice")); }
                if slice >= 0 && row < h { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: line " + stg(ln) + ": the slice " + stg(slice) + " has " + stg(row) + " lines, " + stg(h) + " were expected")); }
                i64 want = t.slice(6, t.len).to_int();
                if want != slice + 1 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: line " + stg(ln) + ": the slices are numbered 0, 1, 2 ... in order")); }
                slice = want;
                row = 0;
                continue;
            }
            return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: line " + stg(ln) + ": not understood: " + t));
        }
        if !header || !have_size { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: the file has no header or no size")); }
        if slice + 1 != n || row != h { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: the file has " + stg(slice + 1) + " slices (the last with " + stg(row) + " lines), size says " + stg(n) + " slices of " + stg(h) + " lines")); }
        s.w = w;
        s.h = h;
        s.n = n;
        s.layer = layer;
        return Result<Stack, Error>::Ok(s);
    }
}

// ---- 0.4.0 (step M1): voxel models made in code. A Model is a block of w x h x n dots that you fill with shapes (box, sphere, cylinder); to_stack() makes the Stack that Render
// draws. Whole numbers only. A dot is 0xRRGGBBAA; 0 is empty. x goes right, y goes to the front (down on the picture), z goes up.
struct Model {
    i64 w;
    i64 h;
    i64 n;
    i64[] c;
    i64[] nm;                   // the normal of each dot (3 numbers each, -127..127; 0 0 0: none); made by the first call of set_normal
    i64[] mk;                   // the material of each dot (0 matte, 1 emissive, 2 metal, 3 glass); made by the first call of set_kind / box_kind

    static Model make(i64 w, i64 h, i64 n) {
        Model m;
        m.w = w; m.h = h; m.n = n;
        m.c = arr(w * h * n + 1);
        for i in 0..(w * h * n) { m.c.push(0); }
        m.mk = arr(1);
        m.nm = arr(1);
        return m;
    }
    void free(self) { self.c.free(); }
    i64 get(self, i64 x, i64 y, i64 z) {
        if x < 0 || y < 0 || z < 0 || x >= self.w || y >= self.h || z >= self.n { return 0; }
        return self.c[(z * self.h + y) * self.w + x];
    }
    void set(self, i64 x, i64 y, i64 z, i64 rgba) {
        if x < 0 || y < 0 || z < 0 || x >= self.w || y >= self.h || z >= self.n { return; }
        self.c[(z * self.h + y) * self.w + x] = rgba;
    }
    // the dots of the block from (x0, y0, z0) up to but not with (x1, y1, z1)
    void box(self, i64 x0, i64 y0, i64 z0, i64 x1, i64 y1, i64 z1, i64 rgba) {
        for z in z0..z1 { for y in y0..y1 { for x in x0..x1 { self.set(x, y, z, rgba); } } }
    }
    // a ball: the dots whose centre is at most r from the centre (cx, cy, cz) (the numbers are in half dots: 2 * cx + 1 is the middle of the dot cx)
    void sphere(self, i64 cx, i64 cy, i64 cz, i64 r, i64 rgba) {
        for z in (cz - r)..(cz + r + 1) { for y in (cy - r)..(cy + r + 1) { for x in (cx - r)..(cx + r + 1) {
            i64 dx = x - cx; i64 dy = y - cy; i64 dz = z - cz;
            if dx * dx + dy * dy + dz * dz <= r * r + r / 2 { self.set(x, y, z, rgba); }
        } } }
    }
    // a round pole along the axis a (0 x, 1 y, 2 z): the centre (cx, cy, cz), the radius r, from `from` to `to` along the axis
    void cylinder(self, i64 axis, i64 cx, i64 cy, i64 cz, i64 r, i64 from, i64 to, i64 rgba) {
        for t in from..to {
            for u in (0 - r)..(r + 1) { for v in (0 - r)..(r + 1) {
                if u * u + v * v > r * r + r / 2 { continue; }
                if axis == 0 { self.set(t, cy + u, cz + v, rgba); }
                else if axis == 1 { self.set(cx + u, t, cz + v, rgba); }
                else { self.set(cx + u, cy + v, t, rgba); }
            } }
        }
    }
    // the dots that are lit become empty inside the box (to cut a window or a hole)
    // the normal of a dot (a normal map): a vector that need not be of length 1 (nx, ny, nz up to 127); lit_smooth uses it in place of the one of the open faces
    void set_normal(self, i64 x, i64 y, i64 z, i64 nx, i64 ny, i64 nz) {
        if x < 0 || y < 0 || z < 0 || x >= self.w || y >= self.h || z >= self.n { return; }
        if self.nm.len == 0 { self.nm = arr(self.w * self.h * self.n * 3 + 1); for q = 0 < self.w * self.h * self.n * 3; q++ { self.nm.push(0); } }
        i64 at = ((z * self.h + y) * self.w + x) * 3;
        self.nm[at] = nx; self.nm[at + 1] = ny; self.nm[at + 2] = nz;
    }
    void clear_box(self, i64 x0, i64 y0, i64 z0, i64 x1, i64 y1, i64 z1) { self.box(x0, y0, z0, x1, y1, z1, 0); }
    // the material of the dots of a block that are there now (see Stack::kind)
    void box_kind(self, i64 x0, i64 y0, i64 z0, i64 x1, i64 y1, i64 z1, i64 kind) {
        if self.mk.len == 0 { self.mk = arr(self.w * self.h * self.n + 1); for q in 0..(self.w * self.h * self.n) { self.mk.push(0); } }
        for z in z0..z1 { for y in y0..y1 { for x in x0..x1 {
            if x < 0 || y < 0 || z < 0 || x >= self.w || y >= self.h || z >= self.n { continue; }
            self.mk[(z * self.h + y) * self.w + x] = kind;
        } } }
    }
    // the normal given for the dot (nx, ny, nz), or false when it has none
    bool normal_at(self, i64 x, i64 y, i64 z, i64^ out) {
        if self.nm.len == 0 || x < 0 || y < 0 || z < 0 || x >= self.w || y >= self.h || z >= self.n { return false; }
        i64 at = ((z * self.h + y) * self.w + x) * 3;
        if self.nm[at] == 0 && self.nm[at + 1] == 0 && self.nm[at + 2] == 0 { return false; }
        out[0] = self.nm[at]; out[1] = self.nm[at + 1]; out[2] = self.nm[at + 2];
        return true;
    }
    i64 kind(self, i64 x, i64 y, i64 z) {
        if self.mk.len == 0 || x < 0 || y < 0 || z < 0 || x >= self.w || y >= self.h || z >= self.n { return 0; }
        return self.mk[(z * self.h + y) * self.w + x];
    }
    i64 count(self) { i64 k = 0; for i in 0..self.c.len { if (self.c[i] & 255) != 0 { k += 1; } } return k; }
    Stack to_stack(self, i64 layer) {
        Stack s;
        s.mat = "";
        s.nrm = "";
        s.w = self.w; s.h = self.h; s.n = self.n; s.layer = layer;
        s.px = "";
        s.mat = "";
        s.nrm = "";
        if self.nm.len > 0 { for q = 0 < self.nm.len; q++ { s.nrm.push((char)(self.nm[q] + 128)); } }
        if self.mk.len > 0 { for q in 0..self.mk.len { s.mat.push((char)self.mk[q]); } }
        for i in 0..self.c.len {
            i64 c = self.c[i];
            s.px.push((char)((c >> 24) & 255));
            s.px.push((char)((c >> 16) & 255));
            s.px.push((char)((c >> 8) & 255));
            s.px.push((char)(c & 255));
        }
        return s;
    }
}

// the models that are made in code (M1): each gives a Model; the colours are 0xRRGGBBAA
struct Make {
    // a sports car (24 long, 11 wide, 9 high): a body in `paint`, a cabin with dark glass, four wheels, lights, a wing at the back
    static Model car(i64 paint) {
        Model m = Model::make(26, 11, 10);
        i64 dark = 0x14161cff;
        i64 glass = 0x1d2a3cff;
        i64 chrome = 0xc8ccd2ff;
        m.box(2, 1, 2, 24, 10, 5, paint);                       // the body
        m.box(1, 2, 2, 25, 9, 4, paint);                        // the rounded ends
        m.box(7, 1, 5, 17, 10, 7, paint);                       // the cabin
        m.box(8, 1, 7, 16, 10, 8, paint);                       // the roof
        m.box(8, 0, 5, 16, 1, 8, glass);                        // the side windows (left)
        m.box(8, 10, 5, 16, 11, 8, glass);                      // (right)
        m.box(17, 2, 5, 18, 9, 7, glass);                       // the windscreen
        m.box(6, 2, 5, 7, 9, 7, glass);                         // the rear glass
        m.box(2, 3, 5, 6, 8, 6, paint);                         // the boot
        m.box(0, 2, 5, 4, 9, 6, 0x00000000);                    // (nothing)
        m.box(21, 2, 5, 24, 9, 6, paint);                       // the bonnet
        m.box(0, 2, 7, 3, 9, 8, dark);                          // the wing at the back
        m.box(1, 1, 5, 2, 2, 7, dark); m.box(1, 9, 5, 2, 10, 7, dark);       // its legs
        m.box(24, 2, 3, 25, 4, 4, 0xfff2a8ff); m.box(24, 7, 3, 25, 9, 4, 0xfff2a8ff);   // the head lights
        m.box(1, 2, 3, 2, 4, 4, 0xe02828ff); m.box(1, 7, 3, 2, 9, 4, 0xe02828ff);       // the tail lights
        m.box(24, 4, 2, 25, 7, 3, dark);                        // the air intake
        m.box(2, 0, 2, 24, 1, 3, dark); m.box(2, 10, 2, 24, 11, 3, dark);                // the side skirts
        // the wheels: poles along y at the front and at the back axle, both sides
        m.cylinder(1, 6, 0, 3, 2, 0, 2, dark); m.cylinder(1, 6, 0, 3, 2, 9, 11, dark);
        m.cylinder(1, 19, 0, 3, 2, 0, 2, dark); m.cylinder(1, 19, 0, 3, 2, 9, 11, dark);
        m.cylinder(1, 6, 0, 3, 1, 0, 1, chrome); m.cylinder(1, 6, 0, 3, 1, 10, 11, chrome);
        m.cylinder(1, 19, 0, 3, 1, 0, 1, chrome); m.cylinder(1, 19, 0, 3, 1, 10, 11, chrome);
        m.box_kind(8, 0, 5, 16, 1, 8, 3); m.box_kind(8, 10, 5, 16, 11, 8, 3); m.box_kind(17, 2, 5, 18, 9, 7, 3); m.box_kind(6, 2, 5, 7, 9, 7, 3);   // the glass
        m.box_kind(24, 2, 3, 25, 4, 4, 1); m.box_kind(24, 7, 3, 25, 9, 4, 1);                                  // the head lights glow
        m.box_kind(1, 2, 3, 2, 4, 4, 1); m.box_kind(1, 7, 3, 2, 9, 4, 1);                                      // and the tail lights
        m.box_kind(2, 1, 2, 24, 10, 5, 2);                                                                     // the paint is metallic
        return m;
    }
    // a tree: a trunk and a round crown of leaves
    static Model tree(i64 seed) {
        Model m = Model::make(15, 15, 22);
        m.cylinder(2, 7, 7, 0, 1, 0, 8, 0x6b4a2bff);
        i64 g = 0x2f8f3fff;
        m.sphere(7, 7, 13, 6, g);
        m.sphere(4, 8, 11, 4, 0x3aa84aff);
        m.sphere(10, 6, 12, 4, 0x2a7f37ff);
        m.sphere(7, 7, 18, 3, 0x45bb55ff);
        return m;
    }
    // a tower with a pointed roof and a door
    static Model tower() {
        Model m = Model::make(13, 13, 30);
        m.cylinder(2, 6, 6, 0, 5, 0, 20, 0xa8a49cff);
        m.cylinder(2, 6, 6, 0, 4, 1, 20, 0xb8b4acff);
        for k in 0..9 { m.cylinder(2, 6, 6, 20 + k, 6 - k * 6 / 9, 20 + k, 21 + k, 0xb03a2eff); }
        m.box(5, 11, 0, 8, 13, 5, 0x5a3a22ff);
        m.box(5, 0, 11, 8, 2, 14, 0x1d2a3cff);
        m.box(5, 11, 11, 8, 13, 14, 0x1d2a3cff);
        return m;
    }
}

// ---- 0.4.0 (step M2): the isometric view. Every dot of a Model is drawn as a small cube with three faces (the top in the light, the left and the right darker): the view that most
// pictures of voxel models have. Whole numbers only. u is the size of the unit: a cube is 4u wide and 3u high on the picture.
struct Iso {
    // the model turned a quarter turn `k` times around its vertical axis (k = 0 to 3)
    static Model turn(Model^ m, i64 k) {
        i64 q = k % 4;
        if q == 0 {
            Model r = Model::make(m^.w, m^.h, m^.n);
            for i in 0..m^.c.len { r.c[i] = m^.c[i]; }
            return r;
        }
        i64 nw = m^.h;
        i64 nh = m^.w;
        if q == 2 { nw = m^.w; nh = m^.h; }
        Model r = Model::make(nw, nh, m^.n);
        for z in 0..m^.n { for y in 0..m^.h { for x in 0..m^.w {
            i64 c = m^.get(x, y, z);
            if (c & 255) == 0 { continue; }
            i64 kd = m^.kind(x, y, z);
            if q == 1 { r.set(m^.h - 1 - y, x, z, c); if kd != 0 { r.box_kind(m^.h - 1 - y, x, z, m^.h - y, x + 1, z + 1, kd); } }
            else if q == 2 { r.set(m^.w - 1 - x, m^.h - 1 - y, z, c); if kd != 0 { r.box_kind(m^.w - 1 - x, m^.h - 1 - y, z, m^.w - x, m^.h - y, z + 1, kd); } }
            else { r.set(y, m^.w - 1 - x, z, c); if kd != 0 { r.box_kind(y, m^.w - 1 - x, z, y + 1, m^.w - x, z + 1, kd); } }
            i64[] nv = arr(4);
            nv.push(0); nv.push(0); nv.push(0);
            if m^.normal_at(x, y, z, @nv[0]) {                              // the normal turns with the model: (dx, dy) -> (-dy, dx), (-dx, -dy), (dy, -dx)
                if q == 1 { r.set_normal(m^.h - 1 - y, x, z, 0 - nv[1], nv[0], nv[2]); }
                else if q == 2 { r.set_normal(m^.w - 1 - x, m^.h - 1 - y, z, 0 - nv[0], 0 - nv[1], nv[2]); }
                else { r.set_normal(y, m^.w - 1 - x, z, nv[1], 0 - nv[0], nv[2]); }
            }
            nv.free();
        } } }
        return r;
    }

    // one face: the rows of a parallelogram or a diamond are set with the colour c
    static void cube(Frame^ f, i64 sx, i64 sy, i64 u, i64 c, i64 tl, i64 tr) {
        // the top: a diamond of 4u x 2u (the first row is at sy)
        i64 top = pix_shade(c, 100);
        i64 left = pix_shade(c, tl);
        i64 right = pix_shade(c, tr);
        for dy in 0..(2 * u) {
            i64 rel = dy;
            if dy >= u { rel = 2 * u - 1 - dy; }
            i64 half = 2 * (rel + 1);
            for dx in (0 - half)..half { f^.set(sx + dx, sy + dy, top); }
        }
        // the left face: from the lower left edge of the top down by 2u
        for col in 0..(2 * u) {
            i64 edge = sy + u + (col + 1) / 2;
            for dy in 0..(2 * u) { f^.set(sx - 2 * u + col, edge + dy, left); }
        }
        // the right face
        for col in 0..(2 * u) {
            i64 edge = sy + 2 * u - (col + 1) / 2;
            for dy in 0..(2 * u) { f^.set(sx + col, edge + dy, right); }
        }
    }

    // the model seen from the front-right and above, turned `yaw` quarter turns: a picture with an empty background and a margin of u dots
    static Frame model(Model^ m0, i64 yaw, i64 u) {
        Model m = Iso::turn(m0, yaw);
        // the box of the picture
        i64 minx = 1 << 40; i64 maxx = 0 - (1 << 40); i64 miny = 1 << 40; i64 maxy = 0 - (1 << 40);
        for z in 0..m.n { for y in 0..m.h { for x in 0..m.w {
            if (m.get(x, y, z) & 255) == 0 { continue; }
            i64 sx = (x - y) * 2 * u;
            i64 sy = (x + y) * u - z * 2 * u;
            if sx - 2 * u < minx { minx = sx - 2 * u; }
            if sx + 2 * u > maxx { maxx = sx + 2 * u; }
            if sy < miny { miny = sy; }
            if sy + 4 * u > maxy { maxy = sy + 4 * u; }
        } } }
        if maxx < minx { Frame e = Frame::make(1, 1); return e; }
        Frame f = Frame::make(maxx - minx + 2 * u, maxy - miny + 2 * u);
        f.clear(0);
        for x in 0..m.w { for y in 0..m.h { for z in 0..m.n {
            i64 c = m.get(x, y, z);
            if (c & 255) == 0 { continue; }
            i64 sx = (x - y) * 2 * u - minx + u;
            i64 sy = (x + y) * u - z * 2 * u - miny + u;
            // a face that a neighbour covers is not drawn: the drawing order does it, so every cube is drawn whole
            Iso::cube(@f, sx, sy, u, c, 72, 50);
        } } }
        return f;
    }
}

// value noise (whole numbers): a hash of the corner of a cell, smoothed between the corners; the result is 0 to 255
i64 pix_hash(i64 x, i64 y, i64 seed) {
    i64 h = (x * 374761393 + y * 668265263 + seed * 1274126177) & 4294967295;
    h = ((h xor (h >> 13)) * 1274126177) & 4294967295;
    h = (h xor (h >> 16)) & 4294967295;
    return h & 255;
}
i64 pix_noise(i64 x, i64 y, i64 cell, i64 seed) {
    i64 cx = x / cell; i64 cy = y / cell;
    i64 fx = (x % cell) * 256 / cell; i64 fy = (y % cell) * 256 / cell;
    fx = fx * fx * (768 - 2 * fx) / 65536 / 256 * 256 / 256;            // smooth: 3t^2 - 2t^3 in 1/256
    fy = fy * fy * (768 - 2 * fy) / 65536 / 256 * 256 / 256;
    i64 a = pix_hash(cx, cy, seed); i64 b = pix_hash(cx + 1, cy, seed);
    i64 c = pix_hash(cx, cy + 1, seed); i64 d = pix_hash(cx + 1, cy + 1, seed);
    i64 top = a + (b - a) * fx / 256;
    i64 bot = c + (d - c) * fx / 256;
    return top + (bot - top) * fy / 256;
}

struct Land {
    // a landscape of w x h columns and n dots high: water at the bottom, sand, grass, rock and snow by height; trees on the grass
    static Model terrain(i64 w, i64 h, i64 n, i64 seed) {
        Model m = Model::make(w, h, n);
        for y in 0..h { for x in 0..w {
            i64 v = (pix_noise(x, y, 16, seed) * 5 + pix_noise(x, y, 8, seed + 1) * 3 + pix_noise(x, y, 4, seed + 2) * 2) / 10;     // 0 to 255
            i64 hgt = 1 + v * (n - 2) / 255;
            i64 sea = n / 3;
            for z in 0..hgt {
                i64 col = 0x6b5a45ff;                                                  // earth
                if z == hgt - 1 {
                    if hgt <= sea + 1 { col = 0xd9c98aff; }                                // sand
                    else if hgt <= n * 5 / 8 { col = 0x4aa84aff - (z & 1) * 0x08080800; } // grass
                    else if hgt <= n * 7 / 8 { col = 0x8d8a86ff; }                      // rock
                    else { col = 0xf4f6f8ff; }                                         // snow
                }
                m.set(x, y, z, col);
            }
            for z in hgt..(sea + 1) { m.set(x, y, z, 0x2a66c8ff); }                    // the sea fills what is low
        } }
        // trees on grass, a few
        for y in 2..(h - 2) { for x in 2..(w - 2) {
            i64 hgt = 0;
            for z in 0..n { if (m.get(x, y, z) & 255) != 0 { hgt = z + 1; } }
            if hgt > n / 3 + 1 && hgt <= n * 5 / 8 && pix_hash(x, y, seed + 9) < 12 {
                m.cylinder(2, x, y, hgt, 0, hgt, hgt + 2, 0x6b4a2bff);
                m.sphere(x, y, hgt + 3, 2, 0x2f8f3fff);
            }
        } }
        return m;
    }
}

// ---- 0.5.0 (step C1): the readers of the 3D formats. A Wavefront .obj (with its .mtl) becomes a Stack: the triangles are drawn into a grid of `res` dots along the longest side.
// Whole numbers only: a decimal number is read as a fixed point number with 16 bits after the point.
// the number in s[at..end) as a fixed point number (x 65536): "-1.25", "3", ".5", "1e-3"
i64 pix_fixed(String s, i64 at, i64 end) {
    i64 i = at;
    bool neg = false;
    if i < end && s[i] == '-' { neg = true; i += 1; } else if i < end && s[i] == '+' { i += 1; }
    i64 ip = 0;
    while i < end && s[i] >= '0' && s[i] <= '9' { ip = ip * 10 + (s[i] - '0'); i += 1; }
    i64 fp = 0;
    i64 den = 1;
    if i < end && s[i] == '.' {
        i += 1;
        while i < end && s[i] >= '0' && s[i] <= '9' {
            if den < 1000000000000 { fp = fp * 10 + (s[i] - '0'); den = den * 10; }
            i += 1;
        }
    }
    i64 v = ip * 65536 + fp * 65536 / den;
    if i < end && (s[i] == 'e' || s[i] == 'E') {
        i += 1;
        bool eneg = false;
        if i < end && s[i] == '-' { eneg = true; i += 1; } else if i < end && s[i] == '+' { i += 1; }
        i64 ex = 0;
        while i < end && s[i] >= '0' && s[i] <= '9' { ex = ex * 10 + (s[i] - '0'); i += 1; }
        while ex > 0 { if eneg { v = v / 10; } else { v = v * 10; } ex -= 1; }
    }
    if neg { v = 0 - v; }
    return v;
}

// the words of a line, split on blanks
String[] pix_words(String line) {
    String[] w = arr(8);
    String cur = "";
    for i in 0..line.len {
        char c = line[i];
        if c == ' ' || c == '\t' || c == '\r' { if cur.len > 0 { w.push(cur + ""); cur = ""; } }
        else { cur.push(c); }
    }
    if cur.len > 0 { w.push(cur + ""); }
    return w;
}

String pix_str(i64 v) { if v == 0 { return "0"; } String o = ""; i64 a = v; if a < 0 { a = 0 - a; } String r = ""; while a > 0 { r.push((char)(48 + a % 10)); a = a / 10; } if v < 0 { o.push('-'); } for i in 0..r.len { o.push(r[r.len - 1 - i]); } return o; }

// ---- 0.6.0: animation and sprite sheets. A sheet is the frames of an animation in a row (frame i at x = i * cw), every frame of the same size; the manifest says how to cut it.
struct Sheet {
    Frame f;
    i64 cw;
    i64 ch;
    i64 n;
    i64 fps;
    void free(self) { self.f.free(); }
    // the manifest (JSON): the program that plays the sheet needs only this and the picture
    String json(self, String name) {
        String o = "{\"format\": \"pix2d-sheet/1\", \"image\": \"" + name + "\", \"cell\": [" + pix_str(self.cw) + ", " + pix_str(self.ch) + "], \"frames\": " + pix_str(self.n) + ", \"fps\": " + pix_str(self.fps) + "}\n";
        return o;
    }
}

struct Anim {
    static Sheet make(i64 cw, i64 ch, i64 n, i64 fps) {
        Sheet sh;
        sh.f = Frame::make(cw * n, ch);
        sh.cw = cw; sh.ch = ch; sh.n = n; sh.fps = fps;
        return sh;
    }
    // frame i of the sheet gets the dots of the sprite (not empty ones), moved down by dy
    static void put(Sheet^ sh, i64 i, Sprite^ sp, i64 dy) {
        for y in 0..sp^.f.h {
            for x in 0..sp^.f.w {
                i64 c = sp^.f.px[y * sp^.f.w + x];
                if (c & 255) == 0 { continue; }
                i64 tx = i * sh^.cw + x;
                i64 ty = y + dy;
                if x < sh^.cw && ty >= 0 && ty < sh^.ch { sh^.f.set(tx, ty, c); }
            }
        }
    }
    // the object turning once round in n frames
    static Sheet turntable(Stack^ s, i64 n, i64 scale, i64 fps) {
        Sprite first = Render::stack(s, 0, scale, 100);
        Sheet sh = Anim::make(first.f.w, first.f.h, n, fps);
        first.free();
        for i in 0..n {
            Sprite sp = Render::stack(s, 360 * i / n, scale, 100);
            Anim::put(@sh, i, @sp, 0);
            sp.free();
        }
        return sh;
    }
    // the object standing still and going up and down by amp dots (a bounce, a sine over the n frames)
    static Sheet bob(Stack^ s, i64 n, i64 scale, i64 amp, i64 fps) {
        Sprite base = Render::stack(s, 45, scale, 100);
        Sheet sh = Anim::make(base.f.w, base.f.h + 2 * amp, n, fps);
        for i in 0..n {
            i64 dy = amp - amp * pix_sin(360 * i / n) / 1024;
            Anim::put(@sh, i, @base, dy);
        }
        base.free();
        return sh;
    }
}

// ---- 0.7.0: a scene: sprites placed on a plane, drawn from the back to the front (the smaller y first), seen through a camera (a shift and a whole zoom).
struct Scene {
    Sprite[] items;
    i64[] xs;
    i64[] ys;
    i64 cam_x;                  // the camera: the dot of the world that is at the left edge of the picture
    i64 cam_y;
    i64 zoom;                   // 1, 2, 3 ...: every dot of the world is zoom x zoom dots of the picture
    static Scene make() {
        Scene sc;
        sc.items = arr(4);
        sc.xs = arr(4);
        sc.ys = arr(4);
        sc.cam_x = 0; sc.cam_y = 0; sc.zoom = 1;
        return sc;
    }
    // a sprite standing with its foot at (x, y) of the world
    void add(self, Sprite sp, i64 x, i64 y) {
        self.items.push(sp);
        self.xs.push(x);
        self.ys.push(y);
    }
    // the picture w x h: sorted by y (a stable order for equal y), each sprite with its foot at the place seen by the camera
    Frame draw(self, i64 w, i64 h, i64 bg) {
        Frame f = Frame::make(w, h);
        for i in 0..(w * h) { f.px[i] = bg; }
        i64[] order = arr(self.items.len + 1);
        for i in 0..self.items.len { order.push(i); }
        for i = 1 < order.len; i++ {                                   // insertion sort by y, stable
            i64 cur = order[i];
            i64 j = i - 1;
            while j >= 0 && self.ys[order[j]] > self.ys[cur] { order[j + 1] = order[j]; j -= 1; }
            order[j + 1] = cur;
        }
        for k = 0 < order.len; k++ {
            i64 q = order[k];
            i64 fx = (self.xs[q] - self.cam_x) * self.zoom;
            i64 fy = (self.ys[q] - self.cam_y) * self.zoom;
            for sy = 0 < self.items[q].f.h; sy++ {
                for sx = 0 < self.items[q].f.w; sx++ {
                    i64 c = self.items[q].f.px[sy * self.items[q].f.w + sx];
                    if (c & 255) == 0 { continue; }
                    i64 px0 = fx + (sx - self.items[q].ox) * self.zoom;
                    i64 py0 = fy + (sy - self.items[q].oy) * self.zoom;
                    for zy = 0 < self.zoom; zy++ { for zx = 0 < self.zoom; zx++ { f.set(px0 + zx, py0 + zy, c); } }
                }
            }
        }
        order.free();
        return f;
    }
}

// ---- 0.8.0: a render cache. Drawing the same stack at the same angle and scale again and again (a field of trees, a row of enemies) renders it once: the sprite is kept under
// the key (id of the stack, angle, scale, dark); `id` is the number that the caller gives to the stack (it must change when the stack changes). A full cache is emptied (simple, and
// the cost is one more render of what is still used).
struct RenderCache {
    Sprite[] items;
    i64[] keys;
    i64 cap;
    i64 hits;
    i64 misses;
    static RenderCache make(i64 cap) {
        RenderCache c;
        c.items = arr(4);
        c.keys = arr(4);
        c.cap = cap;
        c.hits = 0;
        c.misses = 0;
        return c;
    }
    // the sprite of the stack `s` (known as `id`) at the angle and the scale: from the cache, or rendered and kept
    Sprite^ get(self, i64 id, Stack^ s, i64 angle, i64 scale, i64 dark) {
        i64 key = (((id * 1024 + (angle % 360)) * 64 + scale) * 256) + dark;
        for i = 0 < self.keys.len; i++ {
            if self.keys[i] == key { self.hits += 1; return @self.items[i]; }
        }
        self.misses += 1;
        if self.keys.len >= self.cap {
            for q = 0 < self.items.len; q++ { self.items[q].free(); }
            self.items = arr(4);
            self.keys = arr(4);
        }
        self.items.push(Render::stack(s, angle, scale, dark));
        self.keys.push(key);
        return @self.items[self.items.len - 1];
    }
}

struct Obj {
    // the colour of a material of the .mtl text: Kd r g b (0 to 1) as 0xRRGGBBFF; names and colours go in the two lists
    static void mtl(String text, String[] names, i64[] cols) {
        String[] ls = text.split("\n");
        String cur = "";
        for i in 0..ls.len {
            String[] w = pix_words(ls[i] + "");
            if w.len >= 2 && w[0] == "newmtl" { cur = w[1] + ""; }
            else if w.len >= 4 && w[0] == "Kd" && cur.len > 0 {
                i64 r = pix_fixed(w[1], 0, w[1].len) * 255 / 65536;
                i64 g = pix_fixed(w[2], 0, w[2].len) * 255 / 65536;
                i64 b = pix_fixed(w[3], 0, w[3].len) * 255 / 65536;
                if r > 255 { r = 255; } if g > 255 { g = 255; } if b > 255 { b = 255; }
                names.push(cur + "");
                cols.push((r << 24) | (g << 16) | (b << 8) | 255);
            }
        }
    }

    // the kind of each material of the .mtl text (see Stack::kind): Ke (emissive colour) other than black = 1 glows, Pm (metallic) from 0.5 = 2 metal, d (opacity) under 0.99 = 3 glass; names and kinds go in the two lists
    static void mtl_kinds(String text, String[] names, i64[] kinds) {
        String[] ls = text.split("\n");
        String cur = "";
        i64 k = 0;
        for i = 0 < ls.len; i++ {
            String[] w = pix_words(ls[i] + "");
            if w.len >= 2 && w[0] == "newmtl" {
                if cur.len > 0 { names.push(cur + ""); kinds.push(k); }
                cur = w[1] + ""; k = 0;
            } else if w.len >= 4 && w[0] == "Ke" {
                i64 sum = pix_fixed(w[1], 0, w[1].len) + pix_fixed(w[2], 0, w[2].len) + pix_fixed(w[3], 0, w[3].len);
                if sum > 0 { k = 1; }
            } else if w.len >= 2 && w[0] == "Pm" {
                if pix_fixed(w[1], 0, w[1].len) >= 32768 && k == 0 { k = 2; }
            } else if w.len >= 2 && w[0] == "d" {
                if pix_fixed(w[1], 0, w[1].len) < 64880 && k == 0 { k = 3; }
            }
        }
        if cur.len > 0 { names.push(cur + ""); kinds.push(k); }
    }

    // the model: res dots along the longest side; fill: the columns are filled between the lowest and the highest dot of the surface (a solid object)
    static Result<Stack, Error> to_stack(String obj, String mtl_text, i64 res, bool fill, i64 layer) {
        if res < 2 || res > 256 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Other, "the resolution is 2 to 256")); }
        String[] mn = arr(4);
        i64[] mc = arr(4);
        if mtl_text.len > 0 { Obj::mtl(mtl_text, mn, mc); }
        String[] kn = arr(4);
        i64[] kv = arr(4);
        if mtl_text.len > 0 { Obj::mtl_kinds(mtl_text, kn, kv); }
        i64[] mk2 = arr(mn.len + 1);                                              // the kind of each material of the list mn / mc
        for q = 0 < mn.len; q++ {
            i64 kd = 0;
            for z2 = 0 < kn.len; z2++ { if kn[z2] == mn[q] { kd = kv[z2]; } }
            mk2.push(kd);
        }
        i64[] vx = arr(64); i64[] vy = arr(64); i64[] vz = arr(64);
        i64[] ta = arr(64); i64[] tb = arr(64); i64[] tc = arr(64); i64[] tm = arr(64);
        i64 cur_mat = 0 - 1;
        String[] ls = obj.split("\n");
        for i in 0..ls.len {
            String[] w = pix_words(ls[i] + "");
            if w.len == 0 { continue; }
            if w[0] == "v" && w.len >= 4 {
                vx.push(pix_fixed(w[1], 0, w[1].len)); vy.push(pix_fixed(w[2], 0, w[2].len)); vz.push(pix_fixed(w[3], 0, w[3].len));
            } else if w[0] == "usemtl" && w.len >= 2 {
                cur_mat = 0 - 1;
                for q in 0..mn.len { if mn[q] == w[1] { cur_mat = q; } }
            } else if w[0] == "f" && w.len >= 4 {
                i64[] idx = arr(8);
                for q in 1..w.len {
                    String t = w[q] + "";
                    i64 slash = t.find("/");
                    String num = t;
                    if slash >= 0 { num = t.slice(0, slash) + ""; }
                    i64 n = num.to_int();
                    if n < 0 { n = vx.len + n; } else { n = n - 1; }
                    if n < 0 || n >= vx.len { return Result<Stack, Error>::Err(Error::make(ErrorKind::Other, "a face names a vertex that is not there")); }
                    idx.push(n);
                }
                for q in 1..(idx.len - 1) { ta.push(idx[0]); tb.push(idx[q]); tc.push(idx[q + 1]); tm.push(cur_mat); }
            }
        }
        if vx.len == 0 || ta.len == 0 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Other, "no triangles in the .obj")); }
        i64 minx = vx[0]; i64 maxx = vx[0]; i64 miny = vy[0]; i64 maxy = vy[0]; i64 minz = vz[0]; i64 maxz = vz[0];
        for i in 1..vx.len {
            if vx[i] < minx { minx = vx[i]; } if vx[i] > maxx { maxx = vx[i]; }
            if vy[i] < miny { miny = vy[i]; } if vy[i] > maxy { maxy = vy[i]; }
            if vz[i] < minz { minz = vz[i]; } if vz[i] > maxz { maxz = vz[i]; }
        }
        i64 ext = maxx - minx;
        if maxy - miny > ext { ext = maxy - miny; }
        if maxz - minz > ext { ext = maxz - minz; }
        if ext <= 0 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Other, "the model has no size")); }
        // the grid: x goes right, the depth of the .obj (z) goes to the front, the height (y) goes up; one dot is ext / (res - 1)
        i64 gw = (maxx - minx) * (res - 1) / ext + 1;
        i64 gh = (maxz - minz) * (res - 1) / ext + 1;
        i64 gn = (maxy - miny) * (res - 1) / ext + 1;
        Model m = Model::make(gw, gh, gn);
        for t in 0..ta.len {
            // the three corners in grid units (x 65536)
            i64 ax = (vx[ta[t]] - minx) * (res - 1) * 65536 / ext; i64 ay = (vz[ta[t]] - minz) * (res - 1) * 65536 / ext; i64 az = (vy[ta[t]] - miny) * (res - 1) * 65536 / ext;
            i64 bx = (vx[tb[t]] - minx) * (res - 1) * 65536 / ext; i64 by = (vz[tb[t]] - minz) * (res - 1) * 65536 / ext; i64 bz = (vy[tb[t]] - miny) * (res - 1) * 65536 / ext;
            i64 cx = (vx[tc[t]] - minx) * (res - 1) * 65536 / ext; i64 cy = (vz[tc[t]] - minz) * (res - 1) * 65536 / ext; i64 cz = (vy[tc[t]] - miny) * (res - 1) * 65536 / ext;
            i64 el = 0;                                                        // the longest side in dots (x 1): the steps are twice as many
            i64 d1 = (bx - ax) / 65536; if d1 < 0 { d1 = 0 - d1; } i64 d2 = (by - ay) / 65536; if d2 < 0 { d2 = 0 - d2; } i64 d3 = (bz - az) / 65536; if d3 < 0 { d3 = 0 - d3; }
            if d1 > el { el = d1; } if d2 > el { el = d2; } if d3 > el { el = d3; }
            d1 = (cx - ax) / 65536; if d1 < 0 { d1 = 0 - d1; } d2 = (cy - ay) / 65536; if d2 < 0 { d2 = 0 - d2; } d3 = (cz - az) / 65536; if d3 < 0 { d3 = 0 - d3; }
            if d1 > el { el = d1; } if d2 > el { el = d2; } if d3 > el { el = d3; }
            d1 = (cx - bx) / 65536; if d1 < 0 { d1 = 0 - d1; } d2 = (cy - by) / 65536; if d2 < 0 { d2 = 0 - d2; } d3 = (cz - bz) / 65536; if d3 < 0 { d3 = 0 - d3; }
            if d1 > el { el = d1; } if d2 > el { el = d2; } if d3 > el { el = d3; }
            i64 n = el * 2 + 2;
            i64 col = 0;
            if tm[t] >= 0 && tm[t] < mc.len { col = mc[tm[t]]; }
            for i in 0..(n + 1) {
                for j in 0..(n + 1 - i) {
                    i64 px = ax + (bx - ax) * i / n + (cx - ax) * j / n;
                    i64 py = ay + (by - ay) * i / n + (cy - ay) * j / n;
                    i64 pz = az + (bz - az) * i / n + (cz - az) * j / n;
                    i64 gx = (px + 32768) / 65536; i64 gy = (py + 32768) / 65536; i64 gz = (pz + 32768) / 65536;
                    if col != 0 { m.set(gx, gy, gz, col); if tm[t] >= 0 && tm[t] < mk2.len && mk2[tm[t]] != 0 { m.box_kind(gx, gy, gz, gx + 1, gy + 1, gz + 1, mk2[tm[t]]); } }
                    else {                                                    // no colour in the .mtl: a grey-blue that gets lighter with the height
                        i64 sh = 110 + gz * 120 / gn;
                        m.set(gx, gy, gz, (sh << 24) | ((sh + 12) << 16) | ((sh + 30) << 8) | 255);
                    }
                }
            }
        }
        if fill {
            for y in 0..gh { for x in 0..gw {
                i64 lo = 0 - 1; i64 hi = 0 - 1;
                for z in 0..gn { if (m.get(x, y, z) & 255) != 0 { if lo < 0 { lo = z; } hi = z; } }
                if lo >= 0 {
                    i64 c = m.get(x, y, hi);
                    for z in lo..hi { if (m.get(x, y, z) & 255) == 0 { m.set(x, y, z, c); } }
                }
            } }
        }
        return Result<Stack, Error>::Ok(m.to_stack(layer));
    }
}

// ---- 0.9.0: glTF binary (.glb): the triangles of the meshes (positions and indices) and the base colour of the materials become an Obj text and a Mtl text, then Obj::to_stack makes the stack.
// Not read (said, not guessed): the transforms of the nodes, textures, skins, animations, sparse accessors, and any file that is not a .glb (a .gltf with the data in another file).
struct Gltf {
    static i64 le(String b, i64 at, i64 n) { i64 v = 0; for i = 0 < n; i++ { v = v | ((b[at + i] & 255) << (8 * i)); } return v; }
    // the bits of a float32 as a fixed point number x 65536 (whole numbers only: sign, exponent, 24 bits of the mantissa)
    static i64 f32_fixed(i64 bits) {
        i64 sign = (bits >> 31) & 1;
        i64 e = (bits >> 23) & 255;
        i64 m = bits & 8388607;
        if e == 0 { return 0; }
        i64 mm = m | 8388608;
        i64 v = 0;
        if e >= 134 { v = mm << (e - 134); } else if e >= 110 { v = mm >> (134 - e); }
        if sign == 1 { return 0 - v; }
        return v;
    }
    // a fixed point number as text with 4 decimals: "-12.3456"
    static String fixed_text(i64 v) {
        String o = "";
        i64 a = v;
        if a < 0 { o.push('-'); a = 0 - a; }
        o = o + pix_str(a / 65536) + ".";
        i64 fr = (a % 65536) * 10000 / 65536;
        String f = pix_str(fr);
        for z = 0 < 4 - f.len; z++ { o.push('0'); }
        return o + f;
    }
    // one accessor: the numbers of its elements as fixed point (floats) or whole numbers (indices); `comps` numbers for each element
    static i64[] read_accessor(JsonDoc^ d, i64 bin_at, String glb, i64 acc, i64 views, i64 accs, i64 comps, bool as_float) {
        i64[] out = arr(64);
        i64 a = d^.at(accs, acc);
        i64 count = d^.integer(d^.get(a, "count"));
        i64 ctype = d^.integer(d^.get(a, "componentType"));
        i64 view = d^.at(views, d^.integer(d^.get(a, "bufferView")));
        i64 off = bin_at + d^.integer(d^.get(view, "byteOffset"));
        if d^.has(a, "byteOffset") { off += d^.integer(d^.get(a, "byteOffset")); }
        i64 size = 4;
        if ctype == 5123 { size = 2; } else if ctype == 5121 { size = 1; }
        i64 stride = size * comps;
        if d^.has(view, "byteStride") { stride = d^.integer(d^.get(view, "byteStride")); }
        for k = 0 < count; k++ {
            for c = 0 < comps; c++ {
                i64 raw = Gltf::le(glb, off + k * stride + c * size, size);
                if as_float { out.push(Gltf::f32_fixed(raw)); } else { out.push(raw); }
            }
        }
        return out;
    }
    static Result<Stack, Error> to_stack(String glb, i64 res, bool fill, i64 layer) {
        if glb.len < 20 || Gltf::le(glb, 0, 4) != 1179937895 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Other, "not a .glb file (the first word must be glTF)")); }
        i64 jlen = Gltf::le(glb, 12, 4);
        if Gltf::le(glb, 16, 4) != 1313821514 || 20 + jlen > glb.len { return Result<Stack, Error>::Err(Error::make(ErrorKind::Other, "the first chunk of the .glb is not JSON")); }
        String jtext = glb.slice(20, 20 + jlen) + "";
        i64 bin_at = 20 + jlen + 8;
        if 20 + jlen + 8 > glb.len || Gltf::le(glb, 20 + jlen + 4, 4) != 5130562 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Other, "the .glb has no BIN chunk (the data is in another file)")); }
        Result<JsonDoc, Error> jr = Json::parse(jtext);
        if jr.is_err() { return Result<Stack, Error>::Err(Error::make(ErrorKind::Other, "the JSON of the .glb is bad")); }
        JsonDoc d = jr.take();
        i64 root = d.root();
        i64 accs = d.get(root, "accessors");
        i64 views = d.get(root, "bufferViews");
        i64 meshes = d.get(root, "meshes");
        i64 mats = d.get(root, "materials");
        if accs < 0 || views < 0 || meshes < 0 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Other, "the .glb has no meshes")); }
        String obj = "";
        String mtl = "";
        if mats >= 0 {
            for q = 0 < d.len(mats); q++ {
                i64 pbr = d.get(d.at(mats, q), "pbrMetallicRoughness");
                String r = "0.5"; String g = "0.5"; String b = "0.5";
                bool has_bc = false;
                if pbr >= 0 { String kbc = "baseColorFactor"; has_bc = d.has(pbr, kbc); }
                if has_bc {
                    i64 bc = d.get(pbr, "baseColorFactor");
                    r = Gltf::fixed_text((i64)(d.number(d.at(bc, 0)) * 65536.0));
                    g = Gltf::fixed_text((i64)(d.number(d.at(bc, 1)) * 65536.0));
                    b = Gltf::fixed_text((i64)(d.number(d.at(bc, 2)) * 65536.0));
                }
                mtl = mtl + "newmtl m" + pix_str(q) + "\nKd " + r + " " + g + " " + b + "\n";
            }
        }
        i64 vbase = 0;
        for mi = 0 < d.len(meshes); mi++ {
            i64 prims = d.get(d.at(meshes, mi), "primitives");
            for pi = 0 < d.len(prims); pi++ {
                i64 pr = d.at(prims, pi);
                i64 attrs = d.get(pr, "attributes");
                bool has_pos = false;
                if attrs >= 0 { String kpos = "POSITION"; has_pos = d.has(attrs, kpos); }
                if !has_pos { continue; }
                i64[] pos = Gltf::read_accessor(@d, bin_at, glb, d.integer(d.get(attrs, "POSITION")), views, accs, 3, true);
                for v = 0 < pos.len / 3; v++ { obj = obj + "v " + Gltf::fixed_text(pos[v * 3]) + " " + Gltf::fixed_text(pos[v * 3 + 1]) + " " + Gltf::fixed_text(pos[v * 3 + 2]) + "\n"; }
                if d.has(pr, "material") { obj = obj + "usemtl m" + pix_str(d.integer(d.get(pr, "material"))) + "\n"; }
                i64[] idx = arr(4);
                if d.has(pr, "indices") { idx = Gltf::read_accessor(@d, bin_at, glb, d.integer(d.get(pr, "indices")), views, accs, 1, false); }
                else { for v = 0 < pos.len / 3; v++ { idx.push(v); } }
                for t = 0 < idx.len / 3; t++ { obj = obj + "f " + pix_str(vbase + idx[t * 3] + 1) + " " + pix_str(vbase + idx[t * 3 + 1] + 1) + " " + pix_str(vbase + idx[t * 3 + 2] + 1) + "\n"; }
                vbase += pos.len / 3;
            }
        }
        if obj.len == 0 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Other, "the .glb has no triangles")); }
        return Obj::to_stack(obj, mtl, res, fill, layer);
    }
}
