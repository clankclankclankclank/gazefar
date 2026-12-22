import math, wave, sys, array
from pathlib import Path
# Acoustic cues generated once at build time.
for name, notes in {
    "remind": [(0,587.33,.2),(.17,784,.34)],
    "start": [(0,660,.16),(.13,495,.25)],
    "tick": [(0,480,.065)],
    "three": [(0,523.25,.19)],
    "two": [(0,659.25,.19)],
    "one": [(0,784,.19)],
    "finish": [(0,784,.48),(.16,1046.5,.72)]
}.items():
  for pack in ("Minimal","Nature","Mechanical"):
    rate=44100
    samples=array.array('h',[0])*int(rate*max(t+d for t,f,d in notes)+1)
    for t,f,d in notes:
        for i in range(int(d*rate)):
            u=i/rate
            env=min(1,u/.006)*math.exp(-5*u/d)*min(1,(d-u)*100)
            phase=2*math.pi*f*u
            tone=math.sin(phase)
            if pack=="Nature":
                tone=math.sin(phase*(1.8+0.26*math.sin(14*u)))*.65
            elif pack=="Mechanical":
                tone=(.6*math.sin(phase)+.4*math.sin(phase*3.73))*math.exp(-65*u)
            samples[int(rate*t)+i]+=int(14000*env*tone)
    with wave.open(str(Path(sys.argv[1])/(pack+name+'.wav')),'wb') as out:
        out.setparams((1,2,rate,0,'NONE',''))
        out.writeframes(samples.tobytes())
