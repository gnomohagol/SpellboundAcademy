"""Genera un banco separado. Uso: python build_archimago.py /ruta/alba.onnx"""
import json
import shutil
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np
from parselmouth import Sound
from parselmouth.praat import call
from piper_tts import PiperVoice
from check_data import ROOT, check_audio

voice = PiperVoice.load(sys.argv[1])
folder = ROOT / 'voice_candidates'
output = folder / 'archimago'
output.mkdir(exist_ok=True)
with tempfile.TemporaryDirectory() as tmp:
    source = Path(tmp) / 'source.wav'
    for row in json.loads((ROOT / 'data/words.json').read_text('utf8')):
        for kind in ('word', 'sentence'):
            dest = output / f"{row['word']}_{kind}.wav"
            sample = folder / ('archimago_' + dest.name)
            pending = dest.with_suffix('.tmp')
            if sample.exists():
                shutil.copyfile(sample, pending)
            else:
                with wave.open(str(source), 'wb') as stream:
                    voice.synthesize_wav(row[kind], stream)
                original = Sound(str(source))
                freq = original.to_pitch(pitch_floor=100, pitch_ceiling=425).selected_array['frequency']
                voiced = freq[freq > 0]
                if not voiced.size:
                    raise ValueError(f'Sin tono detectable en {dest.name}')
                hz = 102 * np.clip(np.median(voiced) / 205, 0.94, 1.07)
                sound = call(original, 'Change gender', 100, 425, 0.79, float(hz), 0.87, 1.18)
                sound.scale_peak(0.87)
                sound.save(str(pending), 'WAV')
            error = check_audio(pending, kind)
            if error:
                raise ValueError(f'{dest.name}: {error}')
            pending.replace(dest)
