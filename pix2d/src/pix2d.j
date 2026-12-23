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

    void free(self) { self.px.free(); }
    i64 red(self, i64 z, i64 x, i64 y) { return self.px[((z * self.h + y) * self.w + x) * 4] & 255; }
    i64 green(self, i64 z, i64 x, i64 y) { return self.px[((z * self.h + y) * self.w + x) * 4 + 1] & 255; }
    i64 blue(self, i64 z, i64 x, i64 y) { return self.px[((z * self.h + y) * self.w + x) * 4 + 2] & 255; }
    i64 alpha(self, i64 z, i64 x, i64 y) { return self.px[((z * self.h + y) * self.w + x) * 4 + 3] & 255; }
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

// the readers (outside Stack: a Result<Stack, Error> cannot be made inside the struct it holds)
struct Pix2d {
    // the stack from the dots of a PNG picture: n slices side by side, each (width / n) wide
    static Result<Stack, Error> from_png_strip(String data, i64 n, i64 layer) {
        bool ok = false;
        Image im = Png::decode(data, @ok);
        if !ok { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: the picture is not a PNG that can be read")); }
        if n < 1 || im.w % n != 0 { return Result<Stack, Error>::Err(Error::make(ErrorKind::Invalid, "pix2d: the width of the strip is not a whole number of slices")); }
        Stack s;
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
