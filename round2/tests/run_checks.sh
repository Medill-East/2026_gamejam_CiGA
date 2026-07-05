#!/bin/zsh
set -u
GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
PROJ="/Users/haodong/Documents/GitHub/2026_gamejam_CiGA/round2"
ERR_PAT="SCRIPT ERROR|Parse Error|Failed to load script|Can't open script|Invalid call|Parser Error|ERROR:"
fail=0

echo "== [1/3] driving model tests =="
OUT="$("$GODOT" --headless --path "$PROJ" --script tests/test_driving_model.gd 2>&1)"
echo "$OUT"
if echo "$OUT" | grep -qE "$ERR_PAT"; then
  echo ">> FAIL: model test script did not compile/run"; fail=1
elif ! echo "$OUT" | grep -q "All round2 driving model tests passed."; then
  echo ">> FAIL: model tests ran without success sentinel"; fail=1
else
  echo ">> PASS: model tests"
fi

echo ""
echo ""
echo "== [2/3] presentation tests =="
OUT_PRESENT="$("$GODOT" --headless --path "$PROJ" --script tests/test_main_presentation.gd 2>&1)"
echo "$OUT_PRESENT"
if echo "$OUT_PRESENT" | grep -qE "$ERR_PAT"; then
  echo ">> FAIL: presentation test script did not compile/run"; fail=1
elif ! echo "$OUT_PRESENT" | grep -q "All round2 presentation tests passed."; then
  echo ">> FAIL: presentation tests ran without success sentinel"; fail=1
else
  echo ">> PASS: presentation tests"
fi

echo ""
echo "== [3/3] main scene startup parse check =="
OUT2="$("$GODOT" --headless --path "$PROJ" --quit-after 5 2>&1)"
echo "$OUT2" | tail -20
if echo "$OUT2" | grep -qE "$ERR_PAT"; then
  echo ">> FAIL: main scene has a script/parse/runtime error"; fail=1
else
  echo ">> PASS: main scene starts"
fi

echo ""
if [ "$fail" -ne 0 ]; then echo "OVERALL: FAIL"; exit 1; fi
echo "OVERALL: PASS"; exit 0
