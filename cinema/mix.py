"""Rebuild the original Stage 1 sound sprite. Input is the untouched Sound WAV."""
from pathlib import Path
from scipy.io import wavfile
from scipy.signal import resample_poly
import numpy as np
root=Path(__file__).parent
sr,a=wavfile.read(root/'ShutterRoll.wav')
a=a.astype(float).mean(axis=1)
hz=32000
def cut(start,end,duration):
    x=a[round(sr*start):round(sr*end)]
    x=resample_poly(x,hz,sr)
    y=np.interp(np.linspace(0,len(x)-1,round(hz*duration)),np.arange(len(x)),x)
    y*=np.minimum(1,np.arange(len(y))/65)*np.minimum(1,np.arange(len(y))[::-1]/(hz*.024))
    return y/(np.abs(y).max()+1e-9)
def stack(length,*events):
    y=np.zeros(round(hz*length))
    for t,x,g in events:
        k=round(t*hz)
        y[k:k+len(x)]+=x*g
    return y*.8/max(abs(y))
sounds=[
    ('turn',cut(.37,.849,.32)),
    ('shutter',stack(.34,(0,cut(.998,1.32,.23),1),(.063,cut(7,7.17,.17),.48))),
    ('spin',stack(.56,*[(t,cut(3,3.19,d),.54+t) for t,d in [(0,.14),(.06,.11),(.116,.14),(.21,.14),(.32,.115),(.416,.12)]])),
    ('stop',cut(7.01,7.16,.13)),
    ('beam',cut(4.05,4.94,.41)),
    ('hit',stack(.68,(0,cut(4.946,6.46,.61),1),(.12,cut(.4,.84,.31)[::-1],.36))),
    ('tick',cut(3,3.09,.057)),
    ('paper',stack(.46,(0,cut(7.005,7.18,.17),.9),(.02,cut(.42,.84,.23),.4),(.08,cut(5.00,5.76,.36),.24)))
]
bank=np.zeros(hz*len(sounds))
for i,(name,x) in enumerate(sounds):
    bank[i*hz:i*hz+len(x)]=x*.76
wavfile.write(root/'Stage1.wav',hz,np.int16(bank*32767))
