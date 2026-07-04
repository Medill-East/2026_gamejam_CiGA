#!/usr/bin/env python3
"""Generate replaceable Godot voice WAVs from a local GPT-SoVITS API server.

Expected server: GPT-SoVITS WebUI/API running locally.
Default endpoint follows the common api_v2 shape:
  POST http://127.0.0.1:9880/tts

The script intentionally does not start or install GPT-SoVITS. It only turns
the game's line table into WAV assets that Godot can load.
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path


LINES = {
    "stage_0_up": "听话。",
    "stage_0_down": "别添乱。",
    "stage_0_left": "再想想。",
    "stage_0_right": "快一点。",
    "stage_1_up": "要听话。",
    "stage_1_down": "你该懂事。",
    "stage_1_left": "再想想。",
    "stage_1_right": "快一点。",
    "stage_2_up": "按规矩来。",
    "stage_2_down": "这是你的责任。",
    "stage_2_left": "你确定吗？",
    "stage_2_right": "机会不等人。",
    "stage_3_up": "规矩。",
    "stage_3_down": "责任。",
    "stage_3_left": "再想。",
    "stage_3_right": "别错过。",
    "warm": "可以慢一点。",
}


def request_tts(endpoint: str, text: str, refer_wav: str, prompt_text: str) -> bytes:
    payload = {
        "text": text,
        "text_lang": "zh",
        "ref_audio_path": refer_wav,
        "prompt_text": prompt_text,
        "prompt_lang": "zh",
        "media_type": "wav",
        "streaming_mode": False,
    }
    data = json.dumps(payload, ensure_ascii=False).encode("utf-8")
    req = urllib.request.Request(
        endpoint,
        data=data,
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=120) as response:
            return response.read()
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode("utf-8", "replace")
        raise RuntimeError(f"GPT-SoVITS HTTP {exc.code}: {detail}") from exc


def low_whisper_mix(src: Path, dst: Path) -> None:
    """Create a murmur-ish layer from generated speech without external deps beyond ffmpeg."""
    if not shutil_which("ffmpeg"):
        src.replace(dst)
        return
    cmd = [
        "ffmpeg",
        "-y",
        "-hide_banner",
        "-loglevel",
        "error",
        "-i",
        str(src),
        "-filter_complex",
        "asetrate=22050*0.82,aresample=22050,lowpass=f=950,volume=0.72,"
        "aecho=0.55:0.45:38:0.24",
        str(dst),
    ]
    subprocess.run(cmd, check=True)


def shutil_which(command: str) -> str | None:
    from shutil import which

    return which(command)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--endpoint", default="http://127.0.0.1:9880/tts")
    parser.add_argument("--ref-wav", required=True, help="Reference speaker WAV for GPT-SoVITS")
    parser.add_argument("--prompt-text", required=True, help="Transcript of the reference WAV")
    parser.add_argument("--out", default="assets/voices/gptsovits")
    args = parser.parse_args()

    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)
    tmp_dir = out_dir / ".tmp"
    tmp_dir.mkdir(exist_ok=True)

    for name, text in LINES.items():
        raw = request_tts(args.endpoint, text, args.ref_wav, args.prompt_text)
        raw_path = tmp_dir / f"{name}.raw.wav"
        final_path = out_dir / f"{name}.wav"
        raw_path.write_bytes(raw)
        if name.startswith("stage_0") or name.startswith("stage_3"):
            low_whisper_mix(raw_path, final_path)
        else:
            final_path.write_bytes(raw)
        print(f"wrote {final_path}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
