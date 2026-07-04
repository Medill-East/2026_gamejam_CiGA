#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="$ROOT/assets/voices"
VOICE="${VOICE:-Tingting}"

mkdir -p "$OUT_DIR"

if ! command -v say >/dev/null 2>&1; then
  echo "ERROR: macOS 'say' command not found." >&2
  exit 1
fi

if ! command -v afconvert >/dev/null 2>&1; then
  echo "ERROR: macOS 'afconvert' command not found; cannot create WAV files." >&2
  exit 1
fi

lines=(
  "stage_0_up|嗯。"
  "stage_0_down|嗯。"
  "stage_0_left|嗯。"
  "stage_0_right|嗯。"
  "stage_1_up|要听话。"
  "stage_1_down|你该懂事。"
  "stage_1_left|再想想。"
  "stage_1_right|快一点。"
  "stage_2_up|按规矩来。"
  "stage_2_down|这是你的责任。"
  "stage_2_left|你确定吗？"
  "stage_2_right|机会不等人。"
  "stage_3_up|规矩。"
  "stage_3_down|责任。"
  "stage_3_left|再想。"
  "stage_3_right|别错过。"
  "warm|可以慢一点。"
)

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

for entry in "${lines[@]}"; do
  name="${entry%%|*}"
  text="${entry#*|}"
  tmp_aiff="$tmp_dir/$name.aiff"
  out_wav="$OUT_DIR/$name.wav"
  say -v "$VOICE" -r 170 -o "$tmp_aiff" -- "$text"
  afconvert "$tmp_aiff" -f WAVE -d LEI16@22050 "$out_wav"
  echo "wrote assets/voices/$name.wav"
done
