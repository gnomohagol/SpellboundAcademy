"""Render the two pet ceremonies and the six spoken spell prompts."""
from pathlib import Path
import numpy as np
import wave
from welcome import render

folder = Path(__file__).resolve().parents[1] / "ceremony"
for word in ("leaf", "forest", "snow", "frost", "spark", "flame"):
    (folder / f"spell_{word}.wav").write_bytes(render(word, True))

rate = 44100
t = np.arange(3 * rate) / rate
rng = np.random.default_rng(42)
for hatch in [True, False]:
    sound = np.zeros_like(t)
    for i, note in enumerate(([67,74,79,83,86] if hatch else [57,64,69,73,76,81,85,88])):
        u = np.maximum(0, t-i*(1.12/(4 if hatch else 7)))
        phase = 2*np.pi*440*2**((note-69)/12)*u
        sound += (np.sin(phase)+.24*np.sin(2.01*phase))*(1-np.exp(-65*u))*np.exp(-3.9*u)
    if hatch:
        for tick in [.23,.58,.86,1.08]:
            u = np.maximum(0,t-tick)
            sound += (.42*rng.normal(size=len(u))+np.sin(2100*u))*np.exp(-55*u)*(u>0)
    else:
        sound += .38*np.sin(2*np.pi*(122*t+115*t*t))*np.exp(-7*(t-.95)**2)
    for note in ([72,76,79,84] if hatch else [62,69,74,78,81,86]):
        u = np.maximum(0,t-1.17)
        phase = 2*np.pi*440*2**((note-69)/12)*u
        sound += .62*np.sin(phase)*(1-np.exp(-35*u))*np.exp(-2.2*u)
    sound *= np.clip((3-t)*3,0,1)
    with wave.open(str(folder/("hatch.wav" if hatch else "evolve.wav")),"wb") as w:
        w.setparams((1,2,rate,0,"NONE","NONE"))
        w.writeframes((sound/np.max(abs(sound))*21700).astype("<i2").tobytes())
