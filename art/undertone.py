"""Render the original negative, shutter and porcelain cues using Python 3."""
from array import array
from math import exp, pi, sin, tau, tanh
from pathlib import Path
from random import Random
import sys
import wave

out=Path(__file__).resolve().parents[1]/'assets/sound/haunts'
rate=24000
rng=Random(216)

def render(name,seconds,notes,clicks,reverse=0):
    count=int(seconds*rate)
    tracks=[[0.]*count for _ in range(2)]
    for when,hz,decay,gain,pan in notes:
        # Inharmonic partials of a struck, cracked bell. The two halves
        # of the casting gradually drift apart as the metal cools.
        for multiple,weight in [(1.,1.),(1.012,.39),(2.72,.19),(4.08,.08)]:
            end=min(count-int(when*rate),int(rate*decay*6))
            for i in range(end):
                t=i/rate
                p=(tau*hz*multiple*t-.33*t*t+.024*sin(t*11.))
                v=gain*weight*exp(-t*multiple/decay)*min(1.,i/97.)*sin(p)
                index=int(when*rate)+i
                tracks[0][index]+=v*(1-pan)*.5
                tracks[1][index]+=v*(1+pan)*.5
    for when,gain,length in clicks:
        a=0.
        for i in range(int(length*rate)):
            n=int(when*rate)+i
            a=.72*a+rng.uniform(-.49,.49)
            v=gain*exp(-6*i/(length*rate))*a
            tracks[0][n]+=v
            tracks[1][n]+=v*.82
    for a,b in [(0,1),(1,0)]:
        for delay,gain in [(.083,.17),(.266,.21),(.547,.12)]:
            offset=int(rate*delay)
            for i in range(offset,count):
                tracks[a][i]+=tracks[b][i-offset]*gain
    pcm=array('h')
    for i in range(count):
        for ch in tracks:
            v=ch[i]+reverse*ch[-1-i]
            pcm.append(round(27600*tanh(v)*min(1.,i/72.,(count-i)/2400.)))
    if sys.byteorder=='big':pcm.byteswap()
    with wave.open(str(out/(name+'.wav')),'wb') as fp:
        fp.setparams((2,2,rate,0,'NONE','not compressed'))
        fp.writeframes(pcm.tobytes())

render('silver_salts',5.6,[(.03,196,1.8,.37,-.51),(.67,293.4,2.4,.19,.66),
    (1.37,207.6,1.43,.28,.06),(2.48,57.7,2.7,.27,-.1)],[(.01,.62,.13),(.18,.23,.06)],.32)
render('shutter',1.34,[(.021,918,.056,.23,.37),(.1,156,.44,.39,-.32)],
    [(0.,1.36,.07),(.026,.49,.036),(.112,.88,.074),(.2,.25,.043)])
render('splintered_choir',3.7,[(.091,49.,1.36,.66,-.1),(.11,622.,.56,.17,.72),
    (.026,296.,1.37,.21,-.84),(.245,156.,1.69,.28,.49)],[(.11,1.14,.61),(.24,.64,.38),(.67,.38,.54)],.27)
