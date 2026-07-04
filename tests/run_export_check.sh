#!/bin/zsh
# Robust web-export check. Like run_checks.sh, it does not trust the exit code:
# it re-exports from scratch, scans output for known failure strings, and proves
# the real artifacts landed. Browser load / audio-on-input / colors still need a
# human or the visual harness (this only proves the export itself succeeded).
set -u
GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
PROJ="/Users/haodong/Documents/GitHub/2026_gamejam_CiGA"
OUT="$PROJ/builds/web/index.html"
WASM="$PROJ/builds/web/index.wasm"
ERR_PAT="Export template not found|No export template|Can't open|Failed to|Could not|Export failed"

mkdir -p "$PROJ/builds/web"
rm -f "$WASM"                       # so a stale wasm can't produce a false pass

LOG="$("$GODOT" --headless --path "$PROJ" --export-release "Web" "$OUT" 2>&1)"
echo "$LOG" | tail -20

if echo "$LOG" | grep -qiE "$ERR_PAT"; then
  echo ">> FAIL: export reported an error string"; exit 1
fi
if [ ! -f "$WASM" ]; then
  echo ">> FAIL: index.wasm was not produced (export did not complete)"; exit 1
fi
SIZE=$(stat -f%z "$WASM" 2>/dev/null || echo 0)
if [ "$SIZE" -lt 1000000 ]; then
  echo ">> FAIL: index.wasm is suspiciously small ($SIZE bytes)"; exit 1
fi
for f in index.html index.js index.pck; do
  [ -f "$PROJ/builds/web/$f" ] || { echo ">> FAIL: builds/web/$f missing"; exit 1; }
done
echo ">> PASS: web export produced index.wasm ($SIZE bytes) + shell files"
echo "OVERALL: PASS"; exit 0
