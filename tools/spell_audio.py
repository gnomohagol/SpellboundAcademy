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
rng.normal(size=len(t))  # Former ice draw: keeps the later cues unchanged.
save('earth',sum((tone(f,-30)+noise(35,400)*5)*pulse(s,.13) for s,f in [(.09,112),(.28,98),(.49,86),(.57,127)]))
save('water',noise(400,2200)*np.sin(t*np.pi)**2+sum(np.sin(6.283*(f*t+1900*(t-s)**2))*pulse(s,.049) for s,f in zip([.08,.23,.33,.41,.58,.67],[320,490,270,380,550,710])))
rng.normal(size=2*len(t))  # Former lightning draws.
save('heal',sum(tone(f)*pulse(.07+i*.145,.22) for i,f in enumerate([392,493.88,587.33,784,987.77])))
# Preserve the original Nature noise sequence.
t = np.arange(round(2.4*sr))/sr
save('nature',noise(1500,6500)*np.sin(np.pi*t/2.4)**2*(.6+.4*np.sin(2*np.pi*11*t))*.45+
     tone(320,370)*pulse(.12,.36)*.24+(noise(50,460)*4+tone(118,-39))*pulse(.93,.15)+
     sum(tone(f,-45)*pulse(s,.06) for s,f in zip([1.06,1.22,1.36,1.48],[165,196,147,220]))+
     sum(tone(f)*pulse(1.48+i*.15,.22) for i,f in enumerate([523.25,659.25,880]))*.35)
# Charged attacks: soft while the apprentice speaks, launch at .85 s, impact at 1.08 s.
t = np.arange(round(1.86*sr))/sr
charge = np.clip(t/.85,0,1)*np.clip((.89-t)/.08,0,1)
flight = np.clip((t-.85)/.04,0,1)*np.clip((1.12-t)/.06,0,1)
# Ice: rising crystals, a frosty rush and a shattering burst.
save('ice',sum(tone(f)*pulse(.08+i*.14,.16) for i,f in enumerate([1568,1976,2349,2637,3136]))*.07+
     flight*(noise(2500,7000)*.5+tone(900,2600)*.18)+
     noise(1800,11000)*pulse(1.08,.09)*1.5+tone(150,-60)*pulse(1.08,.12)*.8+
     sum(tone(f)*pulse(1.08+i*.035,.17) for i,f in enumerate([3951,2794,4699,2093,3322,5274]))*.3)
# Light: swelling harmonics, a shimmering beam and a radiant chord.
save('light',sum(tone(f) for f in [261.63,392,523.25,784])*charge**2*.045+
     flight*sum(tone(f,900) for f in [523.25,1046.5,1570])*(.8+.2*np.sin(2*np.pi*34*t))*.3+
     sum(tone(f) for f in [523.25,659.25,784,1046.5,1568])*pulse(1.08,.3)*.4+
     sum(tone(f)*pulse(1.14+i*.09,.18) for i,f in enumerate([2093,2637,3136]))*.25)
# Lightning: building static, an electric discharge and rolling thunder.
save('lightning',(tone(110)+.4*tone(220))*charge**2*.06+
     noise(2000,9000)*sum(pulse(s,.008) for s in [.18,.34,.47,.58,.66,.72,.77,.81])*.12+
     flight*noise(900,9000)*(.25+(np.sin(2*np.pi*55*t)>0))*.55+
     noise(400,12000)*pulse(1.08,.035)*2+
     (noise(35,220)*5+tone(58,-12)*.6)*pulse(1.09,.26)*(.75+.25*np.sin(2*np.pi*9*t)))
