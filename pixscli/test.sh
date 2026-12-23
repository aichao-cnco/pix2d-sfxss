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
[ "$($T --version)" = "pixscli 0.2.0" ] || fail "--version"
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
echo "pixscli test: ok"
