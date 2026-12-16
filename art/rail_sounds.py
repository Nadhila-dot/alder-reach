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
