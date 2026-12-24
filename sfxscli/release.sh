#!/bin/sh
# release.sh [JCMP]: test, build dist/sfxscli and write SHA256SUMS. Then: gh release create sfxscli-vX.Y.Z dist/* --repo C2k-studio/cnf-pkg
set -eu
cd "$(dirname "$0")"
export JCMP=${1:-${JCMP:-jexcmp}}
sh ./test.sh > "${TMPDIR:-/tmp}/sfxscli_test.txt" 2>&1 || { tail -5 "${TMPDIR:-/tmp}/sfxscli_test.txt"; echo "release: the tests fail"; exit 1; }
rm -rf dist; mkdir dist
cp _out/sfxscli dist/sfxscli
( cd dist && sha256sum sfxscli > SHA256SUMS && ls -l )
