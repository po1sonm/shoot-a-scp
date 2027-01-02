"""Stereo pickup, mechanical stops, then a sample-locked handoff to the approved disk."""
from pathlib import Path
import wave, os, numpy as np
D=Path(__file__).resolve().parent
W=Path(os.getenv('EXPOSURE_LAB',D.parents[2]/'ContinuityLab'))
sr=48000
def read(p):
    with wave.open(str(p),'rb') as f:
        assert (f.getframerate(),f.getnchannels(),f.getsampwidth())==(48000,2,2)
        return np.frombuffer(f.readframes(f.getnframes()),'<i2').reshape(-1,2).astype('float64')/32768
a=read(D.parent/'SilverPrint.wav')
b=read(D.parent/'EventHorizon'/'EventHorizon.wav')
china=read(D.parent/'ShutterRoll.wav')
master=np.zeros((865*1600,2))
cut=505*1600
master[:cut]=a[:cut]
master[cut:]=b
n=round(.094*sr)
master[cut:cut+n]=a[cut:cut+n]*np.linspace(1,0,n)[:,None]+b[:n]*np.linspace(0,1,n)[:,None]
def spot(frame,lo,hi,speed,gain,pan):
    start=round(frame*1600)
    source=china[round(lo*sr):round(hi*sr)].mean(axis=1)
    source=np.interp(np.arange(0,len(source)-1,speed),np.arange(len(source)),source)
    source-=source.mean()
    source[:86]*=np.linspace(0,1,86)
    source[-756:]*=np.linspace(1,0,756)
    source*=gain/max(.001,np.max(abs(source)))
    master[start:start+len(source)]+=source[:,None]*np.sqrt([1-pan,1+pan])
# Contacts are in optical time. The server fixture has four dice.
for i in range(4):
    pan=(i-1.5)*.38
    f=142+(1.06+.04*i)*48/1.18
    spot(f-.42,7.012,7.14,1.14-.071*i,.154+.016*i,pan)
    spot(f+6.1,3,3.096,1.21+.075*i,.053,pan)
    spot(142+i*1.55,3,3.19,.79+.115*i,.069,pan)
spot(128.68,7.015,7.134,1.24,.144,.1)
spot(131.36,7.013,7.098,1.74,.069,-.24)
master[-11520:]*=np.linspace(1,0,11520)[:,None]
master*=.88/np.abs(master).max()
for f in (129,142,186,211,244,284,300,371,404,477,542,714,783):
    v=master[1600*f:1600*(f+5)]
    assert np.std(v)>.0008,f
print('frames',len(master)//1600,'peak',abs(master).max(),'rms',np.std(master,axis=0))
with wave.open(str(W/'Continuity.wav'),'wb') as out:
    out.setparams((2,2,sr,0,'NONE',''))
    out.writeframes((master*32767).round().astype('<i2').tobytes())
