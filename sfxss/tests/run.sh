#!/bin/sh
# runs every test of sfxss: sh tests/run.sh   (the last line says how many passed)
cd "$(dirname "$0")/.." || exit 1
JEXCMP="${JEXCMP:-jexcmp}"
out="${TMPDIR:-/tmp}/sfxss-test-$$"
fail=0
for t in tests/*_test.jex; do
    "$JEXCMP" -I src "$t" -o "$out" 2>&1 | head -5
    r=$("$out" 2>&1 | tail -1)
    echo "$(basename "$t"): $r"
    case "$r" in PASS*) ;; *) fail=1 ;; esac
done
for t in tests/*_test.py; do
    r=$(python3 -I "$t" 2>&1 | tail -1)
    echo "$(basename "$t"): $r"
    case "$r" in PASS*) ;; *) fail=1 ;; esac
done
rm -f "$out"
if [ $fail = 0 ]; then echo "all tests passed"; else echo "SOME TESTS FAILED"; fi
exit $fail
