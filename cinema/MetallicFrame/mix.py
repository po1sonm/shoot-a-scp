"""Cold Press, terminal metal. One preview frame = 1600 stereo samples. No reference audio."""
import wave,numpy as np,sys
from pathlib import Path
D=Path(__file__).parent.resolve()
rate=48000
def read(name):
    with wave.open(str(D/name)) as w:
        assert (w.getframerate(),w.getnchannels(),w.getsampwidth())==(rate,2,2)
        return np.frombuffer(w.readframes(w.getnframes()),'<i2').reshape(-1,2)/32768.
steel=read('Tension.wav')
dust=read('Filings.wav')
b=read('../GoldenFrame/Fragments.wav')
boom=read('../GoldenFrame/Bellows.wav')
servo=read('../GoldenFrame/Gate.wav')
ice=read('../GoldenFrame/Fissure.wav')
silver=read('../SilverPrint.wav')
master=np.zeros((176*1600,2))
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

# Match the inherited exposure, then pan the three small rail latches.
put(silver,423/30,483/30,0,.92,attack=.026,release=.28)
for j,(f,pan) in enumerate([(7,.45),(20,.31),(33,-.3),(53.5,-.4)]):
    put(ice,.105,.462,f-.5,.82 if j==3 else .59,.89+j*.117,pan,attack=.002)
# Grain surrounds the lens and glides into the dies. Ratchet, cable strain
# and an air draw that stops two frames ahead of the actual contact.
put(dust,.33,4.14,18,3.8,1.94,.04,.12,.19,False,1.43)
put(servo,1.42,2.4,39.9,.65,1.17,-.16,.007,.084,False,-1.3)
put(steel,.148,1.74,40.5,.67,1.28,-.04,.002,.21)
put(ice,1.20,1.72,53.35,.71,.99,.38,.003)
put(steel,2.451,3.22,53.5,.76,1.69,.13,.001,.084)
put(steel,2.43,4.01,55.7,.52,1.97,-.02,.16,.053,True,1.49)
put(boom,.67,2.042,56.5,.68,1.79,0,.118,.053,False,-1.12)
put(servo,6.819,7.305,66.34,.66,1.93,-.02,.002,.04)
put(ice,2.887,3.477,69.65,1.07,1.84,.13,.002,.059,False,1.32)
master[79*1600:82*1600]*=np.interp(np.arange(4800),[0,1160,3980,4799],[1,.082,.08,1])[:,None]
# Shear: single sharp pin, two struck bodies, release hiss, then
# separately pitched steel fragments pass behind the hero.
put(steel,2.464,6.31,81.7,1.47,1.05,.05,.002,.63)
put(steel,6.465,8.48,81.6,.93,.84,-.03,.004,.71)
put(ice,.142,.54,81.5,1.32,1.42,.09,.003)
put(boom,3.578,5.61,81.58,.51,1.75,0,.002,.57,False,.87)
put(servo,3.458,4.34,83,.51,1.36,-.04,.012,.124,False,-1.5)
put(b,.085,1.715,84,.42,1.42,.07,.006,.42,False,1.57)
put(dust,3.25,5.32,84,5.7,1.81,-.13,.027,.29,False,-1.52)
put(ice,6.29,6.93,90.5,.67,1.39,.19,.018,.14)
put(steel,6.9,8.38,91,.56,2.23,.03,.046,.031,True,.89)
# Falling mass ends at the lower rail, small rebound and final pin.
put(steel,.156,2.27,111.48,1.38,.86,.04,.003,.48)
put(boom,2.087,2.91,111.55,.61,1.19,0,.003,.36)
put(servo,7.054,8.29,111.85,.56,1.56,-.11,.005,.34,False,.78)
put(b,4.304,5.54,112,.41,1.34,.03,.012,.33,False,-1.36)
put(ice,1.209,1.52,121.5,.72,1.08,-.24,.003)
put(steel,6.46,7.88,121.4,.51,1.97,-.2,.005,.22)
put(ice,.117,.529,133.45,.58,1.38,.07,.004)
put(ice,6.29,8.38,126,.64,1.36,0,.13,.48,False,.92)
put(dust,3.95,5.89,128,3.2,1.43,.04,.16,.51,False,-.82)
# Short, inharmonic metal after-ring; a separate mono bed keeps the
# bass coherent on headphones and speakers.
for f,level,pitch,decay in [(54,.043,804,.14),(70,.031,525,.13),(82,.079,344,.67),(112,.046,427,.39),(134,.036,908,.25)]:
    t=np.arange(min(round(rate*2.7*decay),len(master)-f*1600))/rate
    for i,m in enumerate([1.,1.462,2.79,4.308,6.51]):
        y=level*np.sin(2*np.pi*pitch*m*t)*np.exp(-t*(1+.45*i)/decay)*np.minimum(1,t/.003)/(1+i*.7)
        master[f*1600:f*1600+len(y)]+=y[:,None]*([1,.63] if i%2 else [.69,1])
for f,amp,base,dur in [(41,.14,71,.28),(54,.17,64,.28),(70,.25,72,.25),
                       (82,.61,44,.77),(112,.51,49,.68),(122,.17,63,.32),(134,.071,91,.16)]:
    t=np.arange(round(rate*dur))/rate
    phase=2*np.pi*(base*t+1.24*(1-np.exp(-53*t)))
    thump=(np.sin(phase)+.24*np.sin(2*phase))*np.exp(-4.89*t/dur)*np.minimum(1,t/.004)
    master[f*1600:f*1600+len(t)]+=amp*thump[:,None]
master=np.tanh(master*1.64)*.865
master[-22560:]*=np.linspace(1,0,22560)[:,None]
with wave.open(str(D/'ColdPress.wav'),'wb') as w:
    w.setparams((2,2,rate,0,'NONE','NONE'))
    w.writeframes((master*32767).astype('<i2').tobytes())
print('peak dBFS',20*np.log10(abs(master).max()),'RMS',20*np.log10(np.mean(master**2)**.5))
if '--measure' in sys.argv:
    sys.path.insert(0,str(Path.home()/'.codex/skills/scenario-blender-animation/scripts'))
    import bx_anim as bx
    env=bx.audio_envelope(str(D/'ColdPress.wav'),fps=30,start_frame=0)
    print(bx.accent_frames(env,floor=.08,min_gap=3,count=5))
