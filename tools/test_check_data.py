"""Prueba el comando de producción en una copia temporal de los datos."""
import json
import shutil
import subprocess
import sys
import tempfile
import unittest
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class BankTest(unittest.TestCase):
    def test_command(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for name in ("data", "voice"):
                shutil.copytree(ROOT / name, root / name)
            (root / "tools").mkdir()
            script = shutil.copy(ROOT / "tools/check_data.py", root / "tools")

            def run():
                return subprocess.run([sys.executable, script], cwd=tmp,
                                      capture_output=True, text=True)

            result = run()
            self.assertEqual(result.returncode, 0, result.stderr)
            bank = root / "data/words.json"
            rows = json.loads(bank.read_text(encoding="utf8"))
            rows.pop()
            rows[2]["word"] = "../bad"
            rows[1]["word"] = rows[0]["word"].upper()
            del rows[0]["meaning"]
            bank.write_text(json.dumps(rows), encoding="utf8")
            folder = root / "voice"
            (folder / "February_word.wav").rename(folder / "february_word.wav")
            (folder / "weight_sentence.wav").write_bytes(b"broken")
            target = folder / "queue_word.wav"
            target.write_bytes(target.read_bytes()[:-32])
            for word, frames in (("answer", 8000), ("rhythm", 50)):
                with wave.open(str(folder / f"{word}_word.wav"), "wb") as wav:
                    wav.setparams((1, 2, 8000, 0, "NONE", "PCM"))
                    wav.writeframes(bytes(frames * 2))
            result = run()
            self.assertEqual(result.returncode, 1)
            for issue in ("duplicado", "meaning", "Curso 7", "huérfano: february_word.wav",
                          "Entrada 3: word",
                          "Falta February_word.wav", "weight_sentence.wav: WAV ilegible",
                          "queue_word.wav: audio truncado", "answer_word.wav: audio en silencio",
                          "rhythm_word.wav: 0.01 s fuera"):
                self.assertIn(issue, result.stderr)
            bank.write_text("[", encoding="utf8")
            self.assertEqual(run().returncode, 1)
