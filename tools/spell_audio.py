"""Generate original mono spell cues with a quiet onset for the spoken answer."""
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt
from scipy.io.wavfile import write
out = Path(__file__).resolve().parents[1] / 'ceremony'
sr = 44100
rng = np.random.default_rng(42)
t = np.arange(sr)/sr
def tone(f, slide=0):
    return np.sin(2*np.pi*(f*t+slide*t*t/2))
def noise(lo,hi):
    return sosfilt(butter(3,[lo,hi],fs=sr,btype='band',output='sos'),rng.normal(size=len(t)))
def pulse(start,decay):
    x = np.maximum(0,t-start)
    return (1-np.exp(-x*300))*np.exp(-x/decay)
def save(name,x):
    x *= np.minimum(1,(len(t)/sr-t)*15)
    write(out/('spell_'+name+'.wav'),sr,(x/np.max(abs(x))*26000).astype('<i2'))
save('fire',noise(90,900)*np.sin(np.pi*t)**2 + .15*tone(170,-130)*pulse(.39,.17)+
     noise(1800,5600)*sum(pulse(s,.012) for s in [.32,.45,.51,.63,.79])*.35)
save('ice',sum(tone(f)*pulse(.09+i*.087,.19) for i,f in enumerate([1568,2349,3136,1976,3951]))+noise(5000,9000)*pulse(.46,.13))
save('earth',sum((tone(f,-30)+noise(35,400)*5)*pulse(s,.13) for s,f in [(.09,112),(.28,98),(.49,86),(.57,127)]))
save('water',noise(400,2200)*np.sin(t*np.pi)**2+sum(np.sin(6.283*(f*t+1900*(t-s)**2))*pulse(s,.049) for s,f in zip([.08,.23,.33,.41,.58,.67],[320,490,270,380,550,710])))
save('light',sum(tone(f,8)*np.sin(np.pi*t)**2 for f in [523.25,659.25,784,1046.5])+tone(1568)*pulse(.48,.25))
save('lightning',noise(750,8600)*sum(pulse(s,.041) for s in [.15,.21,.38,.43,.48])+noise(65,480)*pulse(.46,.21)*3)
save('heal',sum(tone(f)*pulse(.07+i*.145,.22) for i,f in enumerate([392,493.88,587.33,784,987.77])))
# Kept last so the shared random sequence leaves the earlier cues unchanged.
t = np.arange(round(2.4*sr))/sr
save('nature',noise(1500,6500)*np.sin(np.pi*t/2.4)**2*(.6+.4*np.sin(2*np.pi*11*t))*.45+
     tone(320,370)*pulse(.12,.36)*.24+(noise(50,460)*4+tone(118,-39))*pulse(.93,.15)+
     sum(tone(f,-45)*pulse(s,.06) for s,f in zip([1.06,1.22,1.36,1.48],[165,196,147,220]))+
     sum(tone(f)*pulse(1.48+i*.15,.22) for i,f in enumerate([523.25,659.25,880]))*.35)
