"""Actualiza speech.json desde las voces locales. Uso: python3 tools/refresh_speech.py ."""
import json
import math
import sys
import wave
from array import array
from pathlib import Path

stage = Path(sys.argv[1])
# Precalcular la energía de la voz a 40 Hz, sin acceder al micrófono.
envelopes = {}
for path in list((stage / "voice").glob("*.wav")) + list((stage / "letters").glob("*.wav")) + list((stage / "student").glob("*.wav")):
    with wave.open(str(path), 'rb') as wav:
        assert wav.getsampwidth() == 2 and wav.getnchannels() == 1
        samples = array('h', wav.readframes(wav.getnframes()))
        if sys.byteorder == 'big':
            samples.byteswap()
        step = wav.getframerate() / 40
        values = []
        for i in range(math.ceil(len(samples) / step)):
            part = samples[int(i * step):int((i + 1) * step)]
            rms = math.sqrt(sum(x*x for x in part) / max(1, len(part)))
            values.append(round(min(1, max(0, (rms-95)/3300)**0.55), 3))
        envelopes[path.name] = values
(stage / 'speech.json').write_text(json.dumps(envelopes))
