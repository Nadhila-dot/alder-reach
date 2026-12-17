"""Original whistle chord, bell, fire and cylinder beats."""
import math, random, array, wave
from pathlib import Path
rng=random.Random(756)
rate=24000
sin=math.sin
def sound(name,length,fn):
    values=array.array("h")
    for i in range(int(rate*length)):
        t=i/rate
        v=fn(t,rng.uniform(-1,1))*min(1,t*140,(length-t)*26)
        values.append(int(30700*math.tanh(v)))
    with wave.open(str(Path('assets/rail')/(name+'.wav')),'wb') as f:
        f.setparams((1,2,rate,0,'NONE','NONE'))
        f.writeframes(values.tobytes())
def whistle(t,n):
    u=t-.009*(1-math.exp(-t*10))+.00023*sin(t*21)
    return sum(sin(math.tau*k*u)+.24*sin(math.tau*2*k*u) for k in [309,387,462,614])*.19+.083*n
sound('whistle',1.93,whistle)
sound('bell',3.4,lambda t,n:sum(sin(math.tau*f*t)*math.exp(-t*d) for f,d in [(692,1.8),(1395,2.7),(1788,4.7),(2311,7)])*.35)
low=0.
def beat(t,n):
    global low
    low=.83*low+.17*n
    return (low*3+.45*sin(math.tau*(101-126*t)*t))*math.exp(-t*15)
sound('beat',.32,beat)
def fire(t,n):
    global low
    low=.95*low+.05*n
    return low+.29*(1+sin(t*6))*n*(.3 if rng.random()>.015 else 1)
sound('fire',3.,fire)

# A short flange strike with rail and sleeper resonances. Axles, rather
# than a fixed audio loop, determine the in-game timing of each pair.
def joint(t,n):
    body=.81*sin(math.tau*float(146-141*t)*t)*math.exp(-33*t)
    steel=sum(a*sin(math.tau*f*t)*math.exp(-d*t) for f,d,a in [
        (376,45,.52),(715,22,.22),(1269,39,.29),(2107,27,.11),(3493,43,.09)])
    return body+steel+n*(1.76*math.exp(-140*t)+.25*math.exp(-27*t))
sound('joint',.235,joint)
def slide(t,n):
    pulse=sin(27*t)+.4*sin(63*t)
    bands=sum(sin(math.tau*t*f+v*pulse)*a for f,v,a in [
        (683,1.24,.22),(1171,1.66,.115),(1358,1.94,.124),(2156,2.6,.061),(2760,1.1,.052)])
    return bands*(.79+.2*sin(13*t))+n*(.29+.07*sin(74*t))
sound('slide',2.75,slide)
def stoke(t,n):
    global low
    low=.78*low+.22*n
    v=0.
    for start in [.08,1.37]:
        if t>start:v+=joint(t-start,n)*.87
    v+=(n*.23+low*.49)*math.exp(-((t-.43)/.19)**2)
    for start,f in [(.58,272),(.63,470),(.68,185),(.74,303),(.86,384),(.93,612)]:
        if t>start:
            u=t-start
            v+=(n*.73+.53*sin(math.tau*f*u))*math.exp(-44*u)
    return v+(low+.17*n)*math.exp(-((t-1.03)/.28)**2)
sound('stoke',1.82,stoke)

# Steam at the cylinder drains and rolling steel stay independent of the
# exhaust beat. A slipping driver must not speed up the rail noise.
def drain(t,n):
    global low
    low=.63*low+.37*n
    return (.44*(n-low)+.92*low)*(.89+.08*sin(32*t)+.035*sin(101*t))
sound('drain',2.3,drain)
slow=0.
def rolling(t,n):
    global low,slow
    low=.87*low+.13*n
    slow=.977*slow+.023*n
    vibration=.075*sin(math.tau*57*t+.5*sin(43*t))+.052*sin(math.tau*96*t)
    return (slow*3.55+low*.41+vibration)*(.71+.18*sin(18*t)+.11*sin(67*t))
sound('rolling',4.7,rolling)
