"""Check actual speech length, not just the silence around each wizard prompt."""
from array import array
from pathlib import Path
import sys
import wave

prompts = sorted((Path(__file__).resolve().parents[1] / "voice").glob("*_word.wav"))
for path in prompts:
    with wave.open(str(path), "rb") as wav:
        rate = wav.getframerate()
        samples = array("h", wav.readframes(wav.getnframes()))
    if sys.byteorder == "big":
        samples.byteswap()
    first = next(i for i, x in enumerate(samples) if abs(x) > 150)
    tail = next(i for i, x in enumerate(reversed(samples)) if abs(x) > 150)
    duration = (len(samples) - first - tail) / rate
    if duration < 0.32 or tail / rate < 0.15:
        sys.exit(f"Check {path.name}: {duration:.3f}s speech, {tail / rate:.3f}s tail")
print(f"Checked speech and trailing silence in {len(prompts)} word prompts.")
