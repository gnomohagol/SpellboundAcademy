"""Genera las dos etapas de iniciación con las voces locales de la academia."""
import json, sys, tempfile, wave
from pathlib import Path
import numpy as np
from parselmouth import Sound
from parselmouth.praat import call
from piper_tts import PiperVoice

root = Path(__file__).resolve().parents[1]
voice = PiperVoice.load(str(Path(sys.prefix).parent / 'alba.onnx'))
with tempfile.TemporaryDirectory() as tmp:
    for row in json.loads((root / 'data/words.json').read_text()):
        if 'stage' not in row:
            continue
        word = row['word']
        for kind in ('word', 'sentence'):
            src = root / 'student' / (word+'.wav') if kind=='word' else Path(tmp)/'sentence.wav'
            with wave.open(str(src),'wb') as stream:
                voice.synthesize_wav(row[kind],stream)
            original = Sound(str(src))
            freq = original.to_pitch(pitch_floor=100,pitch_ceiling=425).selected_array['frequency']
            hz = 102 * np.clip(np.median(freq[freq>0])/205,.94,1.07)
            sound = call(original,'Change gender',100,425,.79,float(hz),.87,1.18)
            sound.scale_peak(.87)
            sound.save(str(root/'voice'/f'{word}_{kind}.wav'),'WAV')
