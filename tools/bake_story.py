"""Original Foley for the blackout, transfer and cut. No input recordings."""
from pathlib import Path
from math import exp, sin, tau
import random
import struct
import wave

RATE = 24000
rng = random.Random(909)


def bake(name, seconds, fn):
    samples = []
    low = mid = 0
    for i in range(round(seconds*RATE)):
        n = rng.uniform(-1, 1)
        low += .027*(n-low)
        mid += .29*(n-mid)
        t = i/RATE
        samples.append(fn(t,low,mid,n)*min(1,(seconds-t)*30))
    if name == 'approach':
        # Early reflections of the dry track from the walls and far door.
        dry = samples[:]
        for delay, level in [(.018,.19),(.039,-.12),(.071,.09),(.107,.055)]:
            offset = round(delay*RATE)
            for i in range(offset,len(samples)):
                samples[i] += dry[i-offset]*level*min(1,(len(samples)-i)/720)
    gain = 26500/max(map(abs,samples))
    with wave.open(str(Path(__file__).resolve().parents[1]/'game/sound'/f'{name}.wav'),'wb') as out:
        out.setparams((1,2,RATE,0,'NONE','NONE'))
        out.writeframes(struct.pack(f'<{len(samples)}h', *(round(v*gain) for v in samples)))


def env(t, start, attack, decay):
    a = max(t-start,0)
    return (1-exp(-attack*a))*exp(-decay*a)


# Heel contact, weight transfer, pitch and level vary between strides.
STRIDES = [(.074,.092,1.07,.46),(.612,.064,.94,.62),
           (1.065,.079,1.02,.82),(1.635,.116,.90,1.)]


def boot(t,l,m,n,toe,pitch):
    if t < -.07 or t > .58:
        return 0
    fabric = (.72*l+.23*m)*env(t,-.066,41,20)
    heel = (2.45*l+.32*m+.072*n)*env(t,0,1120,31)
    floor = sum(level*sin(tau*hz*pitch*t)*env(t,0,440,decay)
                for hz,level,decay in [(66,.23,14),(107,.19,22),(193,.13,32),(326,.07,43)])
    roll = (2.6*l+.48*m+.06*n)*env(t,toe,190,24)
    grit = (n-m)*sum(.19*env(t,toe*ratio,1700,220) for ratio in (.13,.86,1.22,1.61))
    scuff = (.47*m+.08*n)*env(t,toe+.045,36,15)*(1+.32*sin(154*t*pitch))
    return fabric+heel+floor+roll+grit+scuff


def scrape(t,l,m,n):
    return (2.1*l+.49*m+.084*n)*(.78+.14*sin(23*t)+.08*sin(74*t))*sum(
        env(t,s,13,3.7) for s in [0,.59,1.21])


def snap(t,l,m,n):
    return sum(env(t,s,4800,decay)*(n+.7*m+sin(tau*hz*t)+.55*sin(tau*hz*2.37*t))
               for s,decay,hz in [(0,92,1580),(.038,47,528),(.045,103,2300)])


bake('hammer',.24,snap)
bake('swish',.48,lambda t,l,m,n: (m+.27*n+1.2*l)*env(t,.015,23,11))

# Mix the whole blackout as one stream so dropped frames cannot skip footsteps.
def approach(t,l,m,n):
    steps = sum(gain*boot(t-start,l,m,n,toe,pitch) for start,toe,pitch,gain in STRIDES)
    return steps+.67*scrape(t-1.82,l,m,n)


bake('approach',3.8,approach)
