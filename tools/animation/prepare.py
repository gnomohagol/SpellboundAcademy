"""Añade la animación solo a la copia temporal de Archimago."""
import json
import math
import shutil
import sys
import wave
from array import array
from pathlib import Path

stage = Path(sys.argv[1])
shutil.copy(Path(__file__).with_name('actors.gd'), stage)
for asset in ("rig.gd", "classroom.png"):
    shutil.copy(Path(__file__).with_name(asset), stage)
# Precalcular la energía de la voz a 40 Hz, sin acceder al micrófono.
envelopes = {}
for path in (stage / 'voice').glob('*.wav'):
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
game = stage / 'academy.gd'
source = game.read_text()
anchor = 'add_child(voice)'
assert source.count(anchor) == 1
game.write_text(source.replace(anchor, anchor+'\n\tadd_child(preload("res://actors.gd").new())'))
