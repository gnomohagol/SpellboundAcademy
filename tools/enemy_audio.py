"""Five original counterattack cues. Start at 0.88 s, contact at 1.53 s."""
import wave
from pathlib import Path
import numpy as np

rng = np.random.default_rng(7)
rate = 44100
t = np.arange(int(rate * 1.08)) / rate
noise = rng.normal(size=t.size)
def filtered(width):
    return np.convolve(noise, np.ones(width)/np.sqrt(width), "same")
def bell(start, width):
    return np.exp(-((t-start)/width)**2)
def strike(start, pitch, decay=12, slope=0):
    u = np.maximum(0, t-start)
    return np.sin(2*np.pi*(pitch*u+slope*u*u))*np.exp(-decay*u)*(1-np.exp(-420*u))

for i, key in enumerate(["venom","boulder","glacier","flame","storm"]):
    out = np.zeros_like(t)
    if i == 0:
        for j in range(8):
            out += strike(.06+j*.082,225+52*(j%3),17,1570)
        out += filtered(20)*bell(.665,.06)*.35
    elif i == 1:
        out += filtered(60)*bell(.24,.12)*.28
        for u in [.31,.44,.55,.65]:
            out += strike(u,98,12,-70)*1.3+filtered(130)*bell(u,.03)*.65
    elif i == 2:
        for j in range(6):
            out += strike(.17+j*.09,[622,932,1244,1568,1864,2488][j],9)*.54
        out += noise*bell(.655,.025)*.35
    elif i == 3:
        out += (.52*filtered(64)+.22*filtered(8))*bell(.46,.29)
        out += strike(.15,122,3,-49)+strike(.65,74,9)
    else:
        out += np.sin(2*np.pi*(90*t+187*t*t))*bell(.3,.18)*.5
        for u in [.42,.55,.65,.705]:
            out += (noise*.23+filtered(115)*.56)*bell(u,.034)
        out += strike(.655,79,7,-46)*1.3
    out *= np.minimum(1,t*45)*np.minimum(1,(1.08-t)*25)
    with wave.open(str(Path(__file__).resolve().parents[1]/'ceremony'/(key+'_attack.wav')),'wb') as w:
        w.setparams((1,2,rate,0,'NONE','NONE'))
        w.writeframes((out/np.max(abs(out))*20000).astype('<i2').tobytes())
