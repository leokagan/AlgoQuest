"""Records Bolt's lines with Kokoro-82M (Apache 2.0), voice af_heart.

Run after changing any spoken text, from the repo root:

  1. xcodebuild test -project AlgoQuest.xcodeproj -scheme AlgoQuest \
       -destination 'platform=iOS Simulator,name=<a simulator>' \
       -only-testing:AlgoQuestTests/VoiceTests      # rewrites tools/voice/lines.txt
  2. <venv>/bin/python tools/voice/generate.py --models <dir>

The venv needs Python 3.12 with `kokoro-onnx soundfile numpy`. <dir> holds kokoro-v1.0.onnx and
voices-v1.0.bin from github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0.
Only missing clips are made and unlisted ones removed; add --force after changing the settings below.
"""

import argparse
import hashlib
import subprocess
import tempfile
from pathlib import Path

VOICE, SPEED, THREADS = "af_heart", 0.9, 3
ROOT = Path(__file__).resolve().parents[2]
LINES = ROOT / "tools/voice/lines.txt"
CLIPS = ROOT / "AlgoQuest/Resources/Voice"


def clip_name(text):
    return hashlib.sha256(text.encode("utf-8")).hexdigest()[:16] + ".m4a"


def polish(samples, rate):
    """Trims silence and evens out the loudness."""
    import numpy as np

    loud = np.flatnonzero(np.abs(samples) > 0.01)
    pad = int(rate * 0.08)
    samples = samples[max(loud[0] - pad, 0) : loud[-1] + pad]
    speech = samples[np.abs(samples) > 0.01]
    gain = 0.1 / np.sqrt(np.mean(speech**2))  # -20 dBFS
    return samples * min(gain, 0.8 / np.max(np.abs(samples)))  # headroom for AAC


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--models", type=Path, required=True)
    parser.add_argument("--model", default="kokoro-v1.0.onnx", help="or kokoro-v1.0.int8.onnx, a smaller download")
    parser.add_argument("--force", action="store_true")
    args = parser.parse_args()

    rows = [line.split("\t") for line in LINES.read_text(encoding="utf-8").split("\n") if line]
    wanted = {clip_name(text): spoken for text, spoken in rows}
    CLIPS.mkdir(parents=True, exist_ok=True)
    for clip in CLIPS.glob("*.m4a"):
        if clip.name not in wanted:
            clip.unlink()
    missing = {n: s for n, s in wanted.items() if args.force or not (CLIPS / n).exists()}
    print(f"{len(wanted)} lines, {len(missing)} to record", flush=True)
    if not missing:
        return

    import onnxruntime
    import soundfile
    from kokoro_onnx import Kokoro

    options = onnxruntime.SessionOptions()
    options.intra_op_num_threads = THREADS
    options.inter_op_num_threads = 1
    session = onnxruntime.InferenceSession(
        str(args.models / args.model), options, providers=["CPUExecutionProvider"]
    )
    kokoro = Kokoro.from_session(session, str(args.models / "voices-v1.0.bin"))

    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "line.wav"
        for done, (name, spoken) in enumerate(missing.items(), 1):
            samples, rate = kokoro.create(spoken, voice=VOICE, speed=SPEED, lang="en-us")
            soundfile.write(wav, polish(samples, rate), rate, subtype="PCM_16")
            part = Path(tmp) / name
            subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b", "48000", wav, part], check=True)
            (CLIPS / name).write_bytes(part.read_bytes())
            if done % 25 == 0:
                print(done, flush=True)


if __name__ == "__main__":
    main()
