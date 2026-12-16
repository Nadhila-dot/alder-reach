"""Seamless mono shore wash. Three bands of filtered noise on overlapping swells."""
from array import array
from math import exp, tanh
from pathlib import Path
from random import Random
import wave

rng=Random(265)
rate=22050
length=19
pcm=array('h')
bass=wash=spray=0.
for j in range(rate*length):
    t=j/rate
    bass+=.031*(rng.uniform(-1,1)-bass)
    wash+=.217*(rng.uniform(-1,1)-wash)
    spray+=.81*(rng.uniform(-1,1)-spray)
    rise=0.
    for at,strength in [(1.2,.76),(5.8,.49),(8.64,.84),(12.2,.41),(16.05,.82)]:
        d=(t-at+length/2)%length-length/2
        rise+=strength*exp(-((d/(.67 if d<0 else 1.68))**2))
    edge=min(1,t*12,(length-t)*12)
    v=bass*(1.3+1.9*rise)+wash*(.13+.42*rise)+spray*(.026+.099*rise)
    pcm.append(int(29200*tanh(v)*edge))
with wave.open(str(Path('assets/sound/surf.wav')),'wb') as track:
    track.setparams((1,2,rate,0,'NONE','NONE'))
    track.writeframes(pcm.tobytes())
