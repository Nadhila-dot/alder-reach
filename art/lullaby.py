"""An original detuned music box phrase for the night cycle."""
import math, wave, array, random
from pathlib import Path
rate=22050
rng=random.Random(128)
samples=[0.]*(rate*15)
for t,n in [(0,0),(.79,7),(1.54,3),(2.31,2),(3.74,-5),(5.18,0),(6,7),(6.82,3),(7.56,2),(9.36,-4),(10.69,-5),(11.47,-12)]:
    pitch=440*2**(n/12)
    for i in range(rate*3):
        a=i/rate
        phase=math.tau*pitch*a+.14*math.sin(a*11)
        sample=(math.sin(phase)+.51*math.sin(phase*1.004)+.31*math.sin(phase*2.74)*math.exp(-3*a)+.24*rng.uniform(-1,1)*math.exp(-112*a))
        samples[int(rate*t)+i]+=sample*min(1,a*270)*math.exp(-2.7*a)
with wave.open(str(Path('assets/mercy/lullaby.wav')),'wb') as f:
    f.setparams((1,2,rate,0,'NONE','NONE'))
    f.writeframes(array.array('h',(int(v*11500) for v in samples)).tobytes())
