"""Event Horizon, photographer-local cosmic finale. One preview frame = 1600 stereo samples. No reference audio."""
import wave,numpy as np,sys
from pathlib import Path
D=Path(__file__).parent.resolve()
rate=48000
def read(name):
    with wave.open(str(D/name)) as w:
        assert (w.getframerate(),w.getnchannels(),w.getsampwidth())==(rate,2,2)
        return np.frombuffer(w.readframes(w.getnframes()),'<i2').reshape(-1,2)/32768.
steel=read('../MetallicFrame/Tension.wav')
dust=read('../MetallicFrame/Filings.wav')
b=read('../GoldenFrame/Fragments.wav')
boom=read('../GoldenFrame/Bellows.wav')
servo=read('../GoldenFrame/Gate.wav')
ice=read('../GoldenFrame/Fissure.wav')
silver=read('../SilverPrint.wav')
master=np.zeros((360*1600,2))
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

# Use the new Sound performances for gravity and release. Earlier plate
# recordings are the approved series foley, not reference-video audio.
tide=read("Tide.wav")
nova=read("Nova.wav")
rng=np.random.default_rng(855)
def strike(source, onset, frame, tail, level, speed=1., pan=0, sweep=0, preroll=.013):
    put(source,onset-preroll,onset+tail,frame-30*preroll/speed,
        level,speed,pan,.001,min(.21,tail*.31),False,sweep)
def rush(f,stop,frequency,end,level,sweep=0,air=1.):
    n=(stop-f)*1600
    u=np.arange(n)/n
    rateNow=frequency+(end-frequency)*u**1.8
    phase=np.cumsum(rateNow)*2*np.pi/rate
    v=np.power(np.sin(np.pi*u),.76)
    tone=.52*np.sin(phase)+.28*np.sin(phase*2.013)+.16*np.sin(phase*4.094+.3)
    # A progressively moving resonance, with a different wind for each ear.
    for j in (0,1):
        noise=rng.standard_normal(n)
        airBand=np.convolve(noise,np.hanning(55)/5,'same')-np.convolve(noise,np.hanning(176)/17,'same')
        grain=np.convolve(noise,np.hanning(11)/2.46,'same')
        x=tone+air*(.47*airBand+.082*grain)
        gain=np.sqrt(1+(2*j-1)*sweep*np.cos(np.pi*u))
        master[f*1600:stop*1600,j]+=level*x*v*gain
# Match the end of the gold hand-off. Printed corners rattle across the pickup.
put(silver,505/30,538/30,0,.92,attack=.011,release=.19)
put(ice,1.71,2.38,15.9,.51,1.17,-.28,.001,.12,False,1.35)
put(steel,2.53,3.54,10,.4,1.21,.25,.13,.048,True,-.73)
put(dust,2,4.76,14,2.6,1.55,-.16,.087,.17,False,1.52)
put(tide,.15,6.875,0,1.18,1.058)
rush(19,46,46,177,.083,.32,.82)
strike(servo,3.523,38,.44,.53,1.24,-.36)
strike(ice,2.905,46,.71,1.13,.91,.03,1.6)
strike(steel,6.477,46,.62,.65,1.27)
put(boom,.81,1.84,46,.46,.91,.02,.08,.23,False,1.65)
put(b,4.28,5.87,51,.24,1.73,-.19,.08,.23,True,.69)
# The split disk opens. Infall tracks accelerate and narrow below the image.
rush(43,75,95,32,.137,-.28,.65)
rush(55,124,39,92,.071,-.58,.41)
put(servo,.145,2.87,54,.18,1.59,.1,.12,.17,True,-1.47)
put(b,1.14,3.59,73,.18,.72,-.06,.22,.21,True,-1.53)
strike(ice,6.305,71,.5,.7,.62,-.54)
put(boom,7.866,8.496,79,.43,.74,0,.12,.061,False,-1.38)
def accrete():
    n=(193-71)*1600
    u=np.arange(n)/n
    orbit=2*np.pi*(1.55*u+3.1*u**2+3.5*u**5)
    trans=np.cos(orbit)
    # Doppler flutter and inharmonic rippling over a very low pressure bed.
    carrier=np.cumsum(61+91*u**2+trans*(7+24*u))*2*np.pi/rate
    v= np.sin(np.pi*u)**.44 * (.5+.5*u)
    for j in (0,1):
        passing=np.sqrt(1+(-1)**j*.82*np.sin(orbit))
        high=(.026*np.sin(3.2*carrier+.86*trans)+.011*np.sin(8.61*carrier))*(.5+.5*trans)**3
        low=.064*np.sin(.567*carrier)+.035*np.sin(carrier)
        master[71*1600:193*1600,j]+=v*(high+low)*passing
accrete()
for i,(a,z) in enumerate([(83,104),(103,119),(129,144),(146,158),(159,169),(171,179),(180,186)]):
    rush(a,z,134+i*22,52+i*12,.041+i*.004,(-1)**i*.94,1.97)
    put(boom,1.38,1.762,a,.18,11.46/(z-a),0,.05,.06,True,(-1)**i*1.72)
put(dust,4,6.11,130,2.12,1.02,-.09,.24,.14,True,-1.64)
put(ice,.59,1.72,146,.49,.954,.03,.127,.056,True,1.4)
rush(144,191,35,221,.092,.13,.49)
rush(177,196,151,23,.125,-.73,.69)
strike(steel,2.474,189,.36,.71,.64,-.26)
# A single core impact. Follow with the shock front, then airborne debris
# and a smaller settling catch in the grass, without reusing the blast.
strike(nova,.301,209,4.2,1.03,1.,preroll=.035)
strike(servo,7.13,209,.73,.61,1.06)
strike(ice,.120,209,.37,.7,.91,.37,-1.16)
strike(b,.09,211,.99,.47,1.14,-.11,1.6)
rush(210,240,112,31,.125,-.81,1.26)
put(dust,2.46,4.45,216,2.85,1.08,-.06,.14,.33,False,1.61)
strike(ice,1.715,223,.68,.78,1.12,-.33,1.02)
rush(226,261,53,92,.051,.23,.69)
put(boom,2.31,3.4,243,.26,.99,.04,.22,.18,True,-1.56)
rush(258,278,189,37,.083,.71,1.07)
strike(steel,.183,278,.76,.82,.81)
strike(b,4.301,278,.83,.4,.75,-.18,.92)
put(dust,3.27,5.84,278,1.7,1.18,-.21,.05,.28,False,.69)
strike(ice,1.19,291,.56,.47,.89,.24,-1.1)
strike(ice,6.305,310,.69,.58,1.18,-.42)
# Slowly beating steel/glass partials trail into the air after the release.
for f,level,pitch,decay in [(46,.046,397,.26),(71,.022,726,.48),(144,.024,537,.41),
                            (209,.058,239,.91),(223,.036,657,.74),(278,.043,393,.43),
                            (291,.019,854,.51),(310,.018,1042,.54)]:
    t=np.arange(min(round(rate*3.4*decay),len(master)-f*1600))/rate
    for i,m in enumerate([1.,1.62,2.34,3.02,4.83,6.54]):
        y=level*np.sin(2*np.pi*pitch*m*t)*np.exp(-t*(1+.45*i)/decay)*np.minimum(1,t/.005)/(1+i*.7)
        master[f*1600:f*1600+len(y)]+=y[:,None]*([1,.63] if i%2 else [.69,1])
# Low end remains mono in the stereo field.
for f,amp,base,dur in [(46,.39,55,.52),(71,.21,59,.55),(144,.13,67,.37),
                       (189,.52,39,.32),(209,.64,42,.89),(223,.18,52,.52),(278,.32,64,.38),(291,.11,78,.28)]:
    t=np.arange(round(rate*dur))/rate
    phase=2*np.pi*(base*t+1.24*(1-np.exp(-53*t)))
    thump=(np.sin(phase)+.27*np.sin(2*phase))*np.exp(-4.89*t/dur)*np.minimum(1,t/.004)
    master[f*1600:f*1600+len(t)]+=amp*thump[:,None]
for delay,atten in ((.079,.089),(.137,.069),(.276,.05),(.535,.032)):
    n=round(delay*rate)
    src=master[:-n,::-1].copy()
    for ch in (0,1):
        src[:,ch]=np.convolve(src[:,ch],np.hanning(21)/10,'same')
    master[n:]+=atten*src
# Silence the returns as well as the dry sound. Preserve the leading edge of Nova.
master[193*1600:209*1600]*=np.interp(np.arange(16*1600),[0,8000,24400,25599],[1,0,0,1])[:,None]
master=np.tanh(master*1.46)*.865
master[-22560:]*=np.linspace(1,0,22560)[:,None]
with wave.open(str(D/'EventHorizon.wav'),'wb') as w:
    w.setparams((2,2,rate,0,'NONE','NONE'))
    w.writeframes((master*32767).astype('<i2').tobytes())
print('peak dBFS',20*np.log10(abs(master).max()),'RMS',20*np.log10(np.mean(master**2)**.5))
if '--measure' in sys.argv:
    sys.path.insert(0,str(Path.home()/'.codex/skills/scenario-blender-animation/scripts'))
    import bx_anim as bx
    env=bx.audio_envelope(str(D/'EventHorizon.wav'),fps=30,start_frame=0)
    print(bx.accent_frames(env,floor=.08,min_gap=3,count=12))
