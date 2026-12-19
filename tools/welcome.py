"""Locución local del Archimago para la ceremonia de iniciación."""
import base64
import io
import sys
import wave
from pathlib import Path
import numpy as np
from parselmouth import Sound
from parselmouth.praat import call
from piper_tts import PiperVoice

model = Path(sys.prefix).parent / "alba.onnx"
name = sys.argv[1]
text = {"@ask": "What is your name, young apprentice?",
        "@fallback": "Welcome to Spellbound Academy, young apprentice!"}.get(
            name, f"Welcome to Spellbound Academy, {name}!")
if sys.argv[2:] == ["--feedback"]:
    text = name
source = io.BytesIO()
with wave.open(source, "wb") as stream:
    PiperVoice.load(str(model)).synthesize_wav(text, stream)
source.seek(0)
with wave.open(source) as stream:
    rate = stream.getframerate()
    samples = np.frombuffer(stream.readframes(stream.getnframes()), dtype="<i2")
original = Sound(samples.astype(float) / 32768, sampling_frequency=rate)
freq = original.to_pitch(pitch_floor=100, pitch_ceiling=425).selected_array["frequency"]
hz = 102 * np.clip(np.median(freq[freq > 0]) / 205, .94, 1.07)
voice = call(original, "Change gender", 100, 425, .79, float(hz), .87, 1.18)
voice.scale_peak(.87)
out = io.BytesIO()
with wave.open(out, "wb") as stream:
    stream.setparams((1, 2, rate, 0, "NONE", "NONE"))
    stream.writeframes((voice.values[0]*32767).astype("<i2").tobytes())
print(base64.b64encode(out.getvalue()).decode())
