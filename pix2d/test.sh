#!/bin/sh
# the tests of pix2d: the library (61 hand-computed checks); the command line tool has its own project and tests: ../pixscli
cd "$(dirname "$0")"
JC=${1:-${JCMP:-jexcmp}}
export J2K_PATH="$PWD/src:${J2K_PATH:-$HOME/Jcmp-libs/libs}"
mkdir -p _out
"$JC" tests/pix2d_test.jex -o _out/lib_test 2>/dev/null || { echo "pix2d test: the library test does not compile"; exit 1; }
./_out/lib_test | grep -q "^PASS" || { echo "pix2d test: the library test failed"; ./_out/lib_test | head; exit 1; }
echo "pix2d test: ok"
