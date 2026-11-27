"""Generate original seamless sound beds using seeded noise and additive synthesis."""
from pathlib import Path
from array import array
from random import Random
from math import sin, tau, exp
import wave

folder = Path(__file__).resolve().parents[1] / "game" / "ambience"
folder.mkdir(exist_ok=True)
rate = 16000
length = 12
for sound in ("surf", "rain", "district", "dispatch"):
    rng = Random(403)
    samples = array("h")
    breeze = 0.0
    rumble = 0.0
    for i in range(rate*length):
        t = i / rate
        noise = rng.uniform(-1,1)
        breeze += .15*(noise-breeze)
        rumble += .014*(noise-rumble)
        if sound == "surf":
            value = (breeze + .21*noise)*(.55-.4*sin(tau*t/length*2))
        elif sound == "rain":
            value = .24*noise+.44*breeze
        elif sound == "district":
            value = rumble*1.4 + .026*sin(tau*60*t) + .019*sin(tau*83*t)
            for start in (1.2,1.51,6.7,7.16):
                d = t - start
                if 0 < d < .19:
                    value += .083*sin(tau*(1750*d+900*d*d))*sin(d/.19*3.14159)**2
        else:
            value = .18*sin(tau*590*t+165*sin(tau*t))+.07*sin(tau*1180*t+330*sin(tau*t))
        edge = min(1,t/.025,(length-t)/.025)
        samples.append(int(30000*max(-1,min(1,value))*edge))
    with wave.open(str(folder / (sound+".wav")),"wb") as out:
        out.setparams((1,2,rate,0,"NONE",""))
        out.writeframes(samples.tobytes())
