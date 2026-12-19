"""Generate the wizard's British English voice without pitch shifting."""
import base64
import io
import json
import sys
import wave
from pathlib import Path
from piper_tts import PiperVoice
from piper_tts.config import SynthesisConfig

model = Path(sys.prefix).parent / "northern_english_male.onnx"
voice = PiperVoice.load(str(model))
root = Path(__file__).resolve().parents[1]
lines = {"ask":"What is your name, young apprentice?",
         "fallback":"Welcome to Spellbound Academy, young apprentice!",
         "forest":"Take this staff, young apprentice. Cast your spells and clear the bridge!"}

# Treat isolated prompts as complete utterances so final stops are released.
MONOSYLLABLES = set("""
climb choose breathe height weight straight queue sun map red cat dog hat bag pen bed
box cup fox bus big run top milk frog fish star hand jump book tree rain moon lamp nest
tent sand ship wind pond bell gold king rock park desk bird play help fast pink snow
boat ring shop spell green plant leaf frost spark flame
""".split())

def render(text, single=False):
    pace = 1.21
    if single:
        pace = 1.48 if text.lower() in MONOSYLLABLES else 1.34
        text += "."
    buf = io.BytesIO()
    with wave.open(buf, "wb") as stream:
        voice.synthesize_wav(text, stream, SynthesisConfig(length_scale=pace, noise_scale=.38, noise_w_scale=.25))
        stream.writeframes(bytes(2*int(stream.getframerate()*(.18 if single else .12))))
    return buf.getvalue()

if __name__ == "__main__":
    if sys.argv[1:] == ["--bank"]:
        for row in json.loads((root/"data/words.json").read_text()):
            for kind in ("word","sentence"):
                path = root/"voice"/(row["word"]+"_"+kind+".wav")
                path.write_bytes(render(row[kind], kind=="word"))
        for name,text in lines.items():
            (root/"ceremony"/(name+".wav")).write_bytes(render(text))
    else:
        name = sys.argv[1]
        text = f"Welcome to Spellbound Academy, {name}!"
        if sys.argv[2:] == ["--feedback"]:
            text = name
        elif name.startswith("@"):
            text = lines.get(name[1:], text)
        print(base64.b64encode(render(text)).decode())
