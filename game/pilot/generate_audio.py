"""Synthesize original PCM effects. Run with Python 3 to regenerate local WAV files."""
import array
import math
import pathlib
import random
import wave

root = pathlib.Path(__file__).parent
rate = 22050
tau = math.tau
rng = random.Random(391)
for name, duration in [('motor', 2), ('step', .18), ('horn', .8), ('pulse', .24), ('latch', .18)]:
    samples = array.array('h')
    filtered = 0
    for i in range(round(rate * duration)):
        t = i / rate
        noise = rng.uniform(-1, 1)
        filtered += .13 * (noise - filtered)
        if name == 'motor':
            phase = tau * (41*t + .025*math.sin(tau*2*t))
            value = sum(math.sin(h*phase + .15*h) / h**1.35 for h in range(1, 15)) * .44
        elif name == 'step':
            value = (filtered*1.6 + .48*math.sin(tau*(95*t-120*t*t))) * math.exp(-24*t)*min(1,t*160)
        elif name == 'horn':
            value = sum(math.sin(tau*f*t) + .25*math.sin(tau*3*f*t) for f in (335,409)) * .26 * min(1,t*30,(duration-t)*12)
        elif name == 'pulse':
            value = (.45*math.sin(tau*(450*t-640*t*t)) + noise*.17)*math.exp(-14*t)*min(1,t*240)
        else:
            value = filtered*math.exp(-35*t)*min(1,t*160) + .28*math.sin(tau*62*t)*math.exp(-38*t)
        samples.append(round(30000*max(-1,min(1,value))))
    with wave.open(str(root/(name+'.wav')), 'wb') as out:
        out.setparams((1,2,rate,len(samples),'NONE','not compressed'))
        out.writeframes(samples.tobytes())
