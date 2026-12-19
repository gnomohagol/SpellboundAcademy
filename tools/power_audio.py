"""Soft elemental cues generated locally for the companions."""
from pathlib import Path
import numpy as np
import wave
rate = 44100
rng = np.random.default_rng(42)
folder = Path(__file__).resolve().parents[1] / 'ceremony'
for element,notes in [('nature',[392,523,659,784]),('ice',[1568,1976,2349,3136]),('fire',[330,415,494,659])]:
    t=np.arange(int(rate*1.05))/rate
    out=np.zeros_like(t)
    for i,f in enumerate(notes):
        u=np.maximum(0,t-i*(.039 if element=='ice' else .089))
        attack=1-np.exp(-u*(450 if element=='ice' else 91))
        phase=2*np.pi*f*u
        if element=='nature': phase+=np.sin(21*u)*4.3
        out+=attack*np.exp(-u*5)*(np.sin(phase)+.23*np.sin(phase*2.008))
    noise=np.convolve(rng.normal(size=len(t)),np.ones(27)/5.2,'same')
    if element=='nature':
        out+=.58*noise*np.exp(-38*(t-.28)**2)+1.4*np.sin(2*np.pi*87*t)*np.exp(-163*(t-.49)**2)
    if element=='ice':
        out+=.42*rng.normal(size=len(t))*np.exp(-460*(t-.26)**2)
    if element=='fire':
        out+=.21*noise*np.exp(-24*(t-.27)**2)+np.sin(2*np.pi*(230*t+160*t*t))*np.exp(-32*(t-.34)**2)
    out*=np.minimum(1,t*120)*np.minimum(1,(1.05-t)*15)
    with wave.open(str(folder/(element+'_power.wav')),'wb') as f:
        f.setparams((1,2,rate,0,'NONE','NONE'))
        f.writeframes((out/np.max(abs(out))*19500).astype('<i2').tobytes())
