#!/bin/zsh
set -u
GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
PROJ="/Users/haodong/Documents/GitHub/2026_gamejam_CiGA/round2"
OUT="$PROJ/builds/web/index.html"
WASM="$PROJ/builds/web/index.wasm"
ERR_PAT="Export template not found|No export template|Can't open|Failed to|Could not|Export failed|SCRIPT ERROR|Parse Error|ERROR:"

mkdir -p "$PROJ/builds/web"
rm -f "$PROJ"/builds/web/index.{html,js,pck,wasm}

LOG="$("$GODOT" --headless --path "$PROJ" --export-release "Web" "$OUT" 2>&1)"
echo "$LOG" | tail -25

if echo "$LOG" | grep -qiE "$ERR_PAT"; then
  echo ">> FAIL: export reported an error string"; exit 1
fi
if [ ! -f "$WASM" ]; then
  echo ">> FAIL: index.wasm was not produced"; exit 1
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
