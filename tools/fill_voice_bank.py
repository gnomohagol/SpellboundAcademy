"""Generate only missing British wizard and pupil clips, preserving hand-tuned audio."""
from welcome import root, render, PiperVoice, model
import wave
import json

pupil = PiperVoice.load(str(model.with_name('alba.onnx')))
for row in json.loads((root / 'data/words.json').read_text()):
    word = row['word']
    for kind in ('word', 'sentence'):
        path = root / 'voice' / f'{word}_{kind}.wav'
        if not path.exists():
            path.write_bytes(render(row[kind], kind == 'word'))
    path = root / 'student' / f'{word}.wav'
    if not path.exists():
        with wave.open(str(path), 'wb') as stream:
            pupil.synthesize_wav(word, stream)
