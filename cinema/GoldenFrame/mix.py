"""Two original Sound stems. Sample-locked to the client 30 Hz timeline."""
import wave,numpy as np,sys
from pathlib import Path
D=Path(__file__).parent.resolve()
rate=48000
def read(name):
    with wave.open(str(D/name)) as w:
        assert (w.getframerate(),w.getnchannels(),w.getsampwidth())==(rate,2,2)
        return np.frombuffer(w.readframes(w.getnframes()),'<i2').reshape(-1,2)/32768.
a=read('Pyro.wav')
b=read('Fragments.wav')
master=np.zeros((195*1600,2))
def put(source,lo,hi,at,level,speed=1.,pan=0,attack=.005,release=.04,back=False,sweep=0):
    x=source[int(lo*rate):int(hi*rate)]
    if back:x=x[::-1]
    t=np.arange(0,len(x)-1,speed)
    i=t.astype(int);k=(t-i)[:,None]
    x=x[i]*(1-k)+x[i+1]*k
    time=np.arange(len(t))/rate
    env=np.minimum(1,np.minimum(time/attack,time[::-1]/release))
    theta=np.clip(pan+sweep*(time/time[-1]-.5),-.97,.97)
    stereo=np.sqrt(np.stack([1-theta,1+theta],axis=1))
    start=round(at*1600);n=min(len(x),len(master)-start)
    master[start:start+n]+=level*(x*stereo*env[:,None])[:n]
# Cold latch, secondary answer, turbine rising out of a reversed shard wash.
put(a,.332,.62,2,.56,.81,-.15)
put(a,.721,1.08,11,.38,1.04,.24)
put(a,3.54,5.48,4,1.07,1.18,0,.21,.115,False,.58)
put(b,.085,1.53,7,.28,1.013,0,.2,.12,True,-1.45)
put(a,5.9,6.51,30,.36,.78,0,.05,.083,True)
# Negative space before frame 57. First pressure front and off-axis break-up.
put(a,5.892,10.8,56.7,.91,1,0,.002,1.57)
put(a,.338,.58,56.83,.56,1.28,.05,.002)
put(b,.08,2.4,57.83,.82,1.17,-.16,.003,.48,False,1.47)
put(b,.312,1.61,64,.55,.75,.19,.01,.49,False,-1.48)
put(b,4.27,4.63,73,.32,1.17,-.53)
put(a,4.499,5.47,78,.44,1,.12,.02,.15,True,-1.42)
# Opposite catches on the overhead shot, gathering momentum before contact.
for n,p in [(98,-.6),(102,.6)]:put(a,.34,.52,n-.1,.28,1.46,p)
put(a,5.95,6.42,97,.36,.85,0,.05,.045,True)
# Heavier, lower stamp. A short bright decay follows the body.
put(a,14.57,16.42,113.75,1.14,.91,.05,.003,.42)
put(a,5.893,7.65,113.79,.72,.74,0,.003,1.43)
put(b,4.283,6.42,113.54,.87,1.066,.03,.004,.32,False,-.56)
put(b,.079,1.903,115,.45,1.32,-.1,.005,.54,False,1.28)
put(a,.337,.56,130.75,.41,.72,-.29)
put(b,4.276,4.717,151.6,.31,1.72,-.55)
put(b,4.276,4.717,155.6,.25,1.94,.55)
# Extremely short contact resonance, no music. Sum lows to centre.
for f,level,dur in [(57,.32,.49),(114,.34,.57),(131,.11,.21)]:
    t=np.arange(round(rate*dur))/rate
    pulse=np.sin(np.pi*2*(38*t+1.09*(1-np.exp(-53*t))))*np.exp(-7*t)*np.minimum(1,t/.004)
    master[f*1600:f*1600+len(t)]+=level*pulse[:,None]
master=np.tanh(master*1.58)*.91
master[-19200:]*=np.linspace(1,0,19200)[:,None]
with wave.open(str(D/'Goldstrike.wav'),'wb') as w:
    w.setparams((2,2,rate,0,'NONE','NONE'))
    w.writeframes((master*32767).astype('<i2').tobytes())
print('peak dBFS',20*np.log10(abs(master).max()),'RMS',20*np.log10(np.mean(master**2)**.5))
if '--measure' in sys.argv:
    sys.path.insert(0,str(Path.home()/'.codex/skills/scenario-blender-animation/scripts'))
    import bx_anim as bx
    env=bx.audio_envelope(str(D/'Goldstrike.wav'),fps=30,start_frame=0)
    print(bx.accent_frames(env,floor=.08,min_gap=3,count=5))
