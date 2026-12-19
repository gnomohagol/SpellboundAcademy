"""Variaciones locales de Alba. Requiere praat-parselmouth."""
from pathlib import Path
import numpy as np
from parselmouth import Sound
from parselmouth.praat import call

folder = Path(__file__).resolve().parents[1] / 'voice_candidates'
# Resonancia, frecuencia central (Hz), expresividad, duración relativa
profiles = {'maestro': (0.87, 136, 1.03, 1.04),
            'merlin': (0.82, 117, 0.94, 1.12),
            'archimago': (0.79, 102, 0.87, 1.18)}

for path in sorted(folder.glob('alba_*.wav')):
    original = Sound(str(path))
    pitch = original.to_pitch(pitch_floor=100, pitch_ceiling=425)
    freq = pitch.selected_array['frequency']
    median = np.median(freq[freq > 0])
    # Mantener diferencias de entonación entre las preguntas y los ejemplos.
    for name, (resonance, hz, variation, duration) in profiles.items():
        target = hz * np.clip(median / 205, 0.94, 1.07)
        sound = call(original, 'Change gender', 100, 425, resonance,
                     float(target), variation, duration)
        sound.scale_peak(0.87)
        sound.save(str(folder / path.name.replace('alba_', name + '_')), 'WAV')
