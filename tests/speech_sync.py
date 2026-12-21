"""Check the 40 Hz mouth animation against the duration of each recorded clip."""
import json
import math
from pathlib import Path
import wave

root = Path(__file__).resolve().parents[1]
tracks = json.loads((root / "speech.json").read_text())
count = 0
for folder in ("voice", "student", "letters"):
    for path in (root / folder).glob("*.wav"):
        with wave.open(str(path)) as clip:
            frames = math.ceil(clip.getnframes() / (clip.getframerate() / 40))
        if len(tracks.get(path.name, [])) != frames:
            raise SystemExit(f"Desfase en {path.name}. Ejecuta python3 tools/refresh_speech.py .")
        count += 1
print(f"Sincronización comprobada en {count} clips.")
