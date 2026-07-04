# GPT-SoVITS Voice Slots

Godot looks here first for generated voice assets. If a WAV is missing, the game
falls back to procedural layered murmurs instead of macOS `say`.

Expected filenames:

- `stage_0_up.wav`, `stage_0_down.wav`, `stage_0_left.wav`, `stage_0_right.wav`
- `stage_1_up.wav`, `stage_1_down.wav`, `stage_1_left.wav`, `stage_1_right.wav`
- `stage_2_up.wav`, `stage_2_down.wav`, `stage_2_left.wav`, `stage_2_right.wav`
- `stage_3_up.wav`, `stage_3_down.wav`, `stage_3_left.wav`, `stage_3_right.wav`
- `warm.wav`

Generator helper:

```bash
tools/generate_voice_assets_gptsovits.py \
  --endpoint http://127.0.0.1:9880/tts \
  --ref-wav /path/to/reference.wav \
  --prompt-text "reference transcript"
```
