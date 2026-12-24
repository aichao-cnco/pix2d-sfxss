#!/bin/sh
# the tests of pixscli: words, errors, exit codes and the lines that it prints (the engine has its own tests: ../pix2d/test.sh)
cd "$(dirname "$0")"
JC=${1:-${JCMP:-jexcmp}}
ENGINE=${PIX2D:-../pix2d}
export J2K_PATH="$ENGINE/src:${J2K_PATH:-$HOME/Jcmp-libs/libs}"
mkdir -p _out
"$JC" tools/pixscli.jex -o _out/pixscli 2>/dev/null || { echo "pixscli test: the tool does not compile (the engine is looked for in $ENGINE/src: set PIX2D=path)"; exit 1; }
T=./_out/pixscli
fail() { echo "pixscli test: $1"; exit 1; }
[ "$($T --version)" = "pixscli 0.3.0" ] || fail "--version"
$T info examples/disc.ascii | grep -q "6 x 6 x 3 (width x height x slices), 60 lit dots of 108" || fail "info line"
$T help show | grep -q "^USAGE" || fail "help show has a USAGE part"
$T help show | grep -q "^EXAMPLES" || fail "help show has an EXAMPLES part"
$T shw examples/disc.ascii 2> _out/err.txt; [ $? -eq 2 ] || fail "a wrong word is exit 2"
grep -q "did you mean:  pixscli show" _out/err.txt || fail "did you mean"
grep -q "\^\^\^" _out/err.txt || fail "the marks under the word"
$T show 2> _out/err.txt; [ $? -eq 2 ] || fail "show without a file is exit 2"
$T show nofile.ascii 2> _out/err.txt; [ $? -eq 1 ] || fail "a missing file is exit 1"
[ "$($T show examples/disc.ascii --angle 0 | wc -l)" -gt 6 ] || fail "show prints a picture"
$T spin examples/disc.ascii | grep -c "^angle" | grep -q "^8$" || fail "spin prints 8 angles"
$T show examples/disc.ascii --mode color --scale 2 --dark 60 --outline > /dev/null || fail "help example of show"
# render: a PNG that Python can read (a row of 4 angles of the disc: 4 cells of (6+6)*4+8 = 56 dots, height 56 + 3 slices * 4 = 68)
$T render examples/disc.ascii -o _out/r.png --sheet 4 --scale 4 --outline > _out/render.txt || fail "render runs"
python3 -I tests/png_valid.py _out/r.png 224 68 > /dev/null || fail "render makes a PNG that is not good"
grep -q "224 x 68 pixels, 4 angle(s)" _out/render.txt || fail "render says the size"
$T render examples/house.vox -o _out/h.png --sheet 2 --scale 3 > /dev/null || fail "render of a .vox file"
python3 -I tests/png_valid.py _out/h.png 132 93 > /dev/null || fail "the PNG of the .vox is not good"
$T render examples/house.vox -o _out/hd.png --sheet 4 --scale 5 --look hd2d > /dev/null || fail "render --look hd2d"
python3 -I tests/png_valid.py _out/hd.png 440 155 > /dev/null || fail "the PNG of --look hd2d is not good"
$T render examples/disc.ascii -o _out/x.png --look neon 2> _out/err.txt; [ $? -eq 2 ] || fail "a wrong --look is exit 2"
$T render examples/house.vox -o _out/lit.png --sheet 2 --scale 4 --light 135 > /dev/null || fail "render --light"
python3 -I tests/png_valid.py _out/lit.png 176 124 > /dev/null || fail "the PNG of --light is not good"
$T render examples/house.vox -o _out/src.png --scale 4 > /dev/null || fail "render for the pixelate input"
$T pixelate _out/src.png -o _out/px.png --size 24 --colors 8 --scale 3 > /dev/null || fail "pixelate"
python3 -I tests/png_valid.py _out/px.png 72 $(python3 -I -c "import sys,struct;d=open('_out/src.png','rb').read();w,h=struct.unpack('>II',d[16:24]);print(24*h//w*3)") > /dev/null || fail "the PNG of pixelate is not good"
$T pixelate _out/src.png -o _out/p25.png --size 20 --bits 3 --mode 2.5d --depth 3 --scale 2 > /dev/null || fail "pixelate 2.5d"
$T pixelate _out/src.png -o _out/phd.png --size 20 --bits 2 --mode hd --scale 2 > /dev/null || fail "pixelate hd"
$T pixelate _out/src.png -o _out/pbad.png --bits 9 2> _out/err.txt; [ $? -eq 2 ] || fail "pixelate --bits 9 is exit 2"
$T pixelate _out/src.png -o _out/pbad.png --mode 3d 2> _out/err.txt; [ $? -eq 2 ] || fail "pixelate --mode 3d is exit 2"
$T pixelate nosuchfile.jpg -o _out/x.png 2> _out/err.txt; [ $? -eq 1 ] || fail "pixelate of a missing file is exit 1"
$T info examples/house.vox | grep -q "10 x 10 x 9" || fail "info of a .vox file"
$T render examples/disc.ascii 2> _out/err.txt; [ $? -eq 2 ] || fail "render without -o is exit 2"
echo "pixscli test: ok"
