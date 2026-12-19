"""Campanas en re mayor con ecos estéreo para el descubrimiento de la cara."""
import wave
import numpy as np
rate = 44100
t = np.arange(int(rate * 2.85)) / rate
mix = np.zeros((len(t), 2))
for i, (start, note) in enumerate(zip(
        [0, .13, .25, .36, .46, .55, .65, .76, .9, 1.07, 1.12, 1.2],
        [62, 69, 74, 78, 81, 86, 90, 93, 98, 74, 81, 90])):
    f = 440 * 2**((note-69)/12)
    for echo in range(3):
        u = np.maximum(0, t-start-.17*echo)
        a = 2*np.pi*f*u
        tone = (np.sin(a)+.32*np.sin(2.003*a)+.11*np.sin(3.92*a)*np.exp(-7*u))
        env = (1-np.exp(-150*u))*np.exp(-u*(2.5+f/1500))
        pan = .45*np.sin(i*1.6+echo*3.14)
        mix += np.outer(tone*env*.33**echo*(440/f)**.32, [1-pan,1+pan])
mix *= np.minimum(1, (2.85-t)*4)[:,None]
with wave.open("ceremony/chimes.wav","wb") as w:
    w.setparams((2,2,rate,0,"NONE","NONE"))
    w.writeframes((mix/np.max(abs(mix))*21500).astype("<i2").tobytes())
