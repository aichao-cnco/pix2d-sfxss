#!/bin/sh
# runs the tests of sfxscli: sh tests/run.sh   (needs the engine sfxss next to this folder, or SFXSS=/path/to/sfxss)
cd "$(dirname "$0")/.." || exit 1
r=$(python3 -I tests/tool_test.py 2>&1 | tail -1)
echo "tool_test.py: $r"
case "$r" in PASS*) echo "all tests passed" ;; *) echo "SOME TESTS FAILED"; exit 1 ;; esac
