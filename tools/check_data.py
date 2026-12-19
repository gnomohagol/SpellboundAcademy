"""Comprueba el vocabulario y los WAV PCM con la biblioteca estándar."""
import json
import re
import struct
import sys
import wave
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
# Segundos, con margen para cambios de ritmo y pausas.
LIMITS = {"word": (0.2, 4), "sentence": (0.5, 12)}


def check_audio(path, kind):
    with wave.open(str(path), "rb") as wav:
        frames = wav.getnframes()
        if not 8000 <= wav.getframerate() <= 96000:
            return "frecuencia fuera del intervalo de 8 a 96 kHz"
        if wav.getnchannels() not in (1, 2) or wav.getsampwidth() not in (1, 2):
            return "se espera PCM mono o estéreo de 8 o 16 bits"
        seconds = frames / wav.getframerate()
        low, high = LIMITS[kind]
        if not low <= seconds <= high:
            return f"{seconds:.2f} s fuera de [{low}, {high}]"
        data = wav.readframes(frames)
        if len(data) != frames * wav.getsampwidth() * wav.getnchannels():
            return "audio truncado"
        # Umbral de pico muy bajo para rechazar ruido residual.
        if wav.getsampwidth() == 1:
            audible = any(abs(x - 128) > 1 for x in data)
        else:
            audible = any(abs(x) > 32 for x, in struct.iter_unpack("<h", data))
        if not audible:
            return "audio en silencio"


def check(root):
    rows = json.loads((root / "data/words.json").read_text(encoding="utf-8"))
    if not isinstance(rows, list):
        return ["words.json debe contener una lista"]
    errors = []
    counts = Counter()
    seen = {}
    expected = {}
    for i, row in enumerate(rows, 1):
        if not isinstance(row, dict):
            errors.append(f"Entrada {i}: se esperaba un objeto")
            continue
        grade = row.get("grade")
        if type(grade) is int and grade in (6, 7):
            counts[grade] += 1
        else:
            errors.append(f"Entrada {i}: grade debe ser 6 o 7")
        for field in ("word", "meaning", "sentence"):
            value = row.get(field)
            if not isinstance(value, str) or not value.strip():
                errors.append(f"Entrada {i}: falta texto en {field}")
        word = row.get("word")
        if not isinstance(word, str) or not word.strip():
            continue
        if not re.fullmatch(r"[a-zA-Z]+", word):
            errors.append(f"Entrada {i}: word solo admite letras inglesas sin espacios")
            continue
        key = word.casefold()
        if key in seen:
            errors.append(f"{word}: duplicado en entradas {seen[key]} y {i}")
        else:
            seen[key] = i
        for kind in LIMITS:
            expected[f"{word}_{kind}.wav"] = kind

    for grade in (6, 7):
        if counts[grade] != 130:
            errors.append(f"Curso {grade}: {counts[grade]} palabras, se esperan 130")
    voice = root / "voice"
    files = {p.name for p in voice.iterdir() if p.is_file() and p.suffix.lower() == ".wav"}
    for name in sorted(files - expected.keys()):
        errors.append(f"WAV huérfano: {name}")
    for name, kind in expected.items():
        if name not in files:
            errors.append(f"Falta {name} (comprueba mayúsculas)")
            continue
        try:
            error = check_audio(voice / name, kind)
        except (OSError, EOFError, wave.Error, RuntimeError, ValueError, ZeroDivisionError) as exc:
            error = f"WAV ilegible ({str(exc) or type(exc).__name__})"
        if error:
            errors.append(f"{name}: {error}")
    return errors


if __name__ == "__main__":
    try:
        problems = check(ROOT)
    except (OSError, ValueError) as exc:
        sys.exit(f"Error de lectura: {exc}")
    if problems:
        sys.exit("\n".join(problems))
    print("Correcto: 130 palabras por curso (6 y 7), 520 WAV comprobados.")
