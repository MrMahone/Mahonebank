#!/usr/bin/env bash
# Baut dist/Mahonebank-<Version>.zip mit nur den Addon-Dateien.
set -euo pipefail
cd "$(dirname "$0")"
# Ohne Commit kennt git describe nichts, dann "dev"
version=$(git describe --tags --always --dirty 2>/dev/null || echo dev)
lua5.1 tests/queue_test.lua
lua5.1 tests/layout_test.lua
lua5.1 tests/alts_test.lua
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/Mahonebank"
cp Mahonebank.toc Bindings.xml *.lua LICENSE "$stage/Mahonebank/"
mkdir -p dist
rm -f "dist/Mahonebank-$version.zip"
(cd "$stage" && zip -qr - Mahonebank) > "dist/Mahonebank-$version.zip"
echo "dist/Mahonebank-$version.zip"
