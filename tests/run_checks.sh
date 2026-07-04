#!/bin/zsh
# Parse-error-robust check runner for autonomous (goal) execution.
# Godot returns exit code 0 even when a --script fails to COMPILE, so exit
# code alone cannot be trusted. This runner inspects output text instead.
set -u
GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
PROJ="/Users/haodong/Documents/GitHub/2026_gamejam_CiGA"
ERR_PAT="SCRIPT ERROR|Parse Error|Failed to load script|Can't open script"
fail=0

echo "== [1/2] gameplay model tests =="
OUT="$("$GODOT" --headless --path "$PROJ" --script tests/test_gameplay_model.gd 2>&1)"
echo "$OUT"
if echo "$OUT" | grep -qE "$ERR_PAT"; then
  echo ">> FAIL: model test script did not compile/run (parse or load error)"; fail=1
elif ! echo "$OUT" | grep -q "All gameplay model tests passed."; then
  echo ">> FAIL: model tests ran but did not report the success sentinel"; fail=1
else
  echo ">> PASS: model tests"
fi

echo ""
echo "== [2/2] main scene startup parse check =="
echo "   (headless catches parse + _ready/_process errors; it does NOT run _draw,"
echo "    so visual correctness still needs the screenshot harness or a human.)"
OUT2="$("$GODOT" --headless --path "$PROJ" --quit-after 5 2>&1)"
echo "$OUT2" | tail -15
if echo "$OUT2" | grep -qE "$ERR_PAT"; then
  echo ">> FAIL: main scene has a script/parse error"; fail=1
else
  echo ">> PASS: main scene starts without parse errors"
fi

echo ""
if [ "$fail" -ne 0 ]; then echo "OVERALL: FAIL"; exit 1; fi
echo "OVERALL: PASS"; exit 0
