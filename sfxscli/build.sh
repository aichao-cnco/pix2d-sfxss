#!/bin/sh
# builds sfxscli into _out/sfxscli (needs jexcmp 1.2.49 or newer; JCMP=path chooses the compiler). The engine sfxss is in lib/ (a copy of sfxss/src).
set -eu
cd "$(dirname "$0")"
mkdir -p _out
"${JCMP:-jexcmp}" -I lib sfxscli.jex -o _out/sfxscli
echo "built _out/sfxscli"
