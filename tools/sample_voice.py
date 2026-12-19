"""Generate practice clips with local Piper 1.9.2 models, outside the live audio bank."""
import json
import argparse
from check_data import check_audio
import wave
from pathlib import Path
from piper_tts import PiperVoice

ROOT = Path(__file__).resolve().parents[1]
words = {r["word"]: r for r in json.loads((ROOT / "data/words.json").read_text("utf8"))}
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("models", type=Path)
models = parser.parse_args().models
output = ROOT / "voice_candidates"
output.mkdir(exist_ok=True)
for name in ("alba", "northern_english_male"):
    voice = PiperVoice.load(str(models / (name + ".onnx")))
    for word in ("different", "neighbour", "rhythm", "February", "answer", "weight", "pronunciation"):
        if word not in words:
            parser.error(f"Falta {word} en el banco")
        for key in ("word", "sentence"):
            path = output / f"{name}_{word}_{key}.wav"
            temp = path.with_suffix(".wav.tmp")
            try:
                with wave.open(str(temp), "wb") as stream:
                    voice.synthesize_wav(words[word][key], stream)
                error = check_audio(temp, key)
                if error:
                    parser.error(f"{path}: {error}")
                temp.replace(path)
            finally:
                temp.unlink(missing_ok=True)
