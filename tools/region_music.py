"""Master two original Sound suites (five 30 s movements each) as Godot loops.

Usage: python3 tools/region_music.py first-suite.wav second-suite.wav
The unedited masters are kept outside the project. Requires NumPy, SciPy and
ffmpeg with libvorbis. The order matches soundtrack.gd.
"""
import argparse
from pathlib import Path
import subprocess

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, resample_poly

ROOT = Path(__file__).resolve().parents[1]
TRACKS = ("forest", "tower", "glacier", "volcano", "castle",
          "temple", "sky", "desert", "mushroom", "clockwork")
RATE = 32000


def loop_points(samples):
    """Match timbre and attacks in the last bars to the opening bars."""
    mono = samples.mean(axis=1)
    # 40 ms windows with 20 ms stride.
    frame = RATE // 25
    windows = np.lib.stride_tricks.sliding_window_view(mono, frame)[::frame // 2]
    energy = np.log(1e-8 + np.linalg.norm(windows, axis=1))
    spectrum = np.abs(np.fft.rfft(windows * np.hanning(frame), axis=1))[:, 2:180]
    spectrum = np.sqrt(spectrum)
    spectrum /= 1e-8 + np.linalg.norm(spectrum, axis=1, keepdims=True)
    threshold = np.percentile(energy, 75) - 1.65
    best = (-np.inf, 0, 0)
    # An equal-power 1.2 s overlap avoids clicks without blurring the pulse.
    width = 60
    for start in range(3, 68, 3):
        points = np.arange(start + 1200, min(len(windows)-width, start + 1401))
        offsets = points[:, None] + np.arange(width)
        similarity = (spectrum[offsets] * spectrum[start:start+width]).sum(axis=2)
        differences = np.abs(energy[offsets] - energy[start:start+width])
        quiet = np.maximum(0, threshold - energy[offsets])
        score = (similarity - differences * .22 - quiet * .45).mean(axis=1)
        pick = score.argmax()
        best = max(best, (score[pick], start, points[pick]))
    _, start, end = best
    return (start * frame // 2, end * frame // 2, width * frame // 2)


def master(section):
    x = sosfilt(butter(2, 45, btype="highpass", fs=RATE, output="sos"), section, axis=0)
    start, end, size = loop_points(x)
    theta = np.linspace(0, np.pi / 2, size)[:, None]
    mixed = np.cos(theta) * x[end:end+size] + np.sin(theta) * x[start:start+size]
    loop = np.concatenate((mixed, x[start+size:end]))
    # Preserve regional dynamics but keep voices comfortably in front.
    gain = min(.085 / np.sqrt(np.mean(loop**2)), .84 / np.max(np.abs(loop)))
    return (loop * gain).astype("<f4")


def export(name, data):
    target = ROOT / "music" / (name + ".ogg")
    target.parent.mkdir(exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar",
                    str(RATE), "-ac", "2", "-i", "pipe:0", "-codec:a",
                    "libvorbis", "-q:a", "0", "-metadata", f"title={name}",
                    str(target)], input=data.tobytes(), check=True)
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(target),
                                   "-f", "f32le", "pipe:1"])
    clip = np.frombuffer(raw, dtype="<f4").reshape(-1, 2)
    assert abs(len(clip)-len(data)) < 1024
    peak = np.max(np.abs(clip))
    rms = np.sqrt(np.mean(clip**2))
    jump = np.max(np.abs(clip[0]-clip[-1]))
    assert peak < 1 and .025 < rms < .12 and jump < .09, name
    print(f"{name:10} {len(clip)/RATE:5.2f}s {target.stat().st_size/1024:5.0f} KiB "
          f"peak {peak:.3f} rms {20*np.log10(rms):.1f} dBFS seam {jump:.4f}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("suites", type=Path, nargs=2)
    for index, file in enumerate(parser.parse_args().suites):
        sr, source = wavfile.read(file)
        assert source.shape == (sr * 150, 2) and source.dtype == np.int16
        for position, section in enumerate(np.split(source, 5)):
            segment = resample_poly(section.astype(float) / 32768, RATE, sr, axis=0)
            export(TRACKS[index * 5 + position], master(segment))
