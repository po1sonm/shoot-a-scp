"""Fifth-tier sound edit. One preview frame = 1600 stereo samples. No reference audio."""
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
gold=read('Aurum.wav')
boom=read('Bellows.wav')
servo=read('Gate.wav')
ice=read('Fissure.wav')
silver=read('../SilverPrint.wav')
master=np.zeros((280*1600,2))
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
# Punch-in on our SilverPrint master; keep its noise floor through the cut.
put(silver,423/30,495/30,0,.98,attack=.034,release=.18)
# Layered contacts of upper, right, bottom and left clamp. Brush of filings.
for j,(f,pan) in enumerate([(7,.45),(20,.31),(33,-.3),(53.5,-.4)]):
    put(ice,.105,.462,f-.5,.83 if j==3 else .59,.89+j*.117,pan,attack=.002)
put(ice,1.66,2.1,39,.63,1.32,-.17,.003,.06,False,.58)
put(gold,.213,.7,53,.86,.93,-.35,.002)
put(boom,3.588,4.7,53.42,.24,1.74,0,.002,.41)
# The last lock winds up, the energy pitches up and vanishes before f94.
put(servo,.089,2.83,53,.45,2.16,-.05,.029,.084,False,1.28)
put(gold,3.09,5.55,55,.91,1.97,0,.127,.106,False,-1.23)
put(boom,.415,2.04,65,.77,1.83,.12,.08,.066,False,-1.08)
put(ice,1.187,1.58,76,.62,1.36,-.17,.002)
put(servo,3.428,3.934,85,.54,1.84,.29,.02,.025)
# Front edge locked to f94. Weight below the crack, then stereo grains.
put(boom,3.578,6.94,93.49,.77,1.12,0,.002,.99)
put(a,5.887,7.88,93.53,.39,1.36,0,.002,.64)
put(ice,2.89,3.57,93.45,1.75,.91,0,.002,.059,False,1.32)
put(boom,2.106,2.78,93.5,.67,1.22,-.04,.002,.18)
put(servo,3.443,4.345,96,.83,.94,.13,.01,.133,False,-1.55)
put(b,.082,1.36,96.8,.46,1.29,-.15,.003,.33,False,1.41)
put(b,.352,1.86,102,.38,.84,.13,.009,.42,False,-1.54)
put(gold,6.32,7.98,94,.37,.784,.04,.008,.42)
# Gilt edge zips, followed by two physical ground contacts.
for f,pan in [(123,-.61),(127,.61)]:
    put(gold,.21,.56,f-.5,.54,1.41,pan,.001)
    put(ice,6.294,6.46,f,.92,1.33+pan*.27,pan,.001)
put(servo,3.43,4.29,132,.72,1.21,.04,.003,.148,False,1.2)
put(ice,1.138,1.61,132,.59,.9,.13)
put(ice,6.275,7.986,140,1.19,1.73,.02,.007,.08,False,-1.09)
# Suck the fragments back in, register the second gate, catch the last click
# of the zoom. Leave near-silence where the photo fills the lens.
put(ice,2.886,3.61,143,.71,.74,.05,.05,.009,True,1.31)
put(ice,.105,.54,148,.73,1.12,-.36,.002)
put(servo,3.412,4.33,155,.53,1.31,-.23,.04,.01,True,-1.28)
put(boom,.15,2.08,153,.84,1.91,.08,.183,.081,False,1.32)
put(gold,3.28,5.37,154,.67,2.19,0,.17,.07,False,-.78)
put(ice,1.13,1.624,168,.84,1.27,.14,.003)
put(gold,.219,.55,176,.96,1.55,-.16,.002)
# Second impact is broad and deep. The wings ratchet in sequentially.
put(a,14.555,16.895,185.14,.76,.91,0,.002,.95)
put(boom,3.575,5.63,185.18,.54,.79,0,.002,1.29)
put(ice,2.875,3.5,201.3,.92,1.29,.19,.006,.09,False,-1.07)
put(servo,6.871,8.48,184.83,.50,1.17,.07,.002,.5)
put(ice,2.883,3.58,185.31,1.09,1,-.23,.003,.13,False,-.54)
put(b,.08,1.36,188,.39,1.14,.15,.003,.36,False,-1.6)
put(boom,7.94,10.22,189,.47,1.62,0,.04,.55,False,.9)
put(servo,.121,2.86,190,.32,3.13,.025,.004,.046,False,1.19)
for f,pan in [(193,-.54),(197,.52),(201.5,-.31),(207,.39)]:
    put(ice,.11,.448,f-.5,.51,1.02+pan*.4,pan,.003)
# Huge shutter and bell. Keep its tail in the readout, no third explosion.
put(ice,1.683,2.078,211,.71,1.39,-.08,.003)
put(gold,.208,.633,214.2,.83,.78,.07,.003)
put(gold,6.335,10.8,214.54,1.02,1.08,.03,.004,1.15,False,.71)
put(b,4.292,5.394,216,.29,1.02,.04,.006,.42,False,-1.07)
put(servo,3.36,4.31,228,.29,.89,.1,.047,.18,False,-1.1)
put(ice,6.31,7.76,234,.42,1.31,.1,.031,.18,False,.69)
put(gold,.212,.63,258.45,.46,1.08,-.04,.003)
# Small rising glass accents in the falling tail, as the real counter settles.
put(ice,7.007,8.79,237,.53,1.37,.04,.019,.084,False,-.62)
put(gold,6.327,8.61,215.54,.27,.54,-.03,.026,1.73)
# Short physical resonances, with the sub band in mono and soft peak control.
for f,amp,base,dur in [(53,.19,63,.29),(94,.50,47,.65),(133,.27,61,.38),
                       (147,.089,78,.15),(186,.58,39,.68),(202,.19,65,.27),(215,.275,53,.39)]:
    t=np.arange(round(rate*dur))/rate
    phase=2*np.pi*(base*t+1.24*(1-np.exp(-53*t)))
    thump=(np.sin(phase)+.24*np.sin(2*phase))*np.exp(-4.89*t/dur)*np.minimum(1,t/.004)
    master[f*1600:f*1600+len(t)]+=amp*thump[:,None]
master=np.tanh(master*1.72)*.865
master[-22560:]*=np.linspace(1,0,22560)[:,None]
with wave.open(str(D/'Goldstrike.wav'),'wb') as w:
    w.setparams((2,2,rate,0,'NONE','NONE'))
    w.writeframes((master*32767).astype('<i2').tobytes())
print('peak dBFS',20*np.log10(abs(master).max()),'RMS',20*np.log10(np.mean(master**2)**.5))
if '--measure' in sys.argv:
    sys.path.insert(0,str(Path.home()/'.codex/skills/scenario-blender-animation/scripts'))
    import bx_anim as bx
    env=bx.audio_envelope(str(D/'Goldstrike.wav'),fps=30,start_frame=0)
    print(bx.accent_frames(env,floor=.08,min_gap=3,count=5))
