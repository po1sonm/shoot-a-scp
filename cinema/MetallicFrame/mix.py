"""Magnetic Forge, terminal metal. One preview frame = 1600 stereo samples. No reference audio."""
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
master=np.zeros((228*1600,2))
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

# Synchronous layers. All edit points use 30 fps. Raw Sound and the two
# approved project libraries are the only sampled sources in this score.
bed=read('Bedrock.wav')
finish=read('Flashover.wav')
def strike(source, onset, frame, tail, level, speed=1., pan=0, sweep=0, preroll=.013):
    put(source,onset-preroll,onset+tail,frame-30*preroll/speed,
        level,speed,pan,.001,min(.21,tail*.31),False,sweep)
# Match the film entry. Cut away before an old rail strike can read as a new one.
put(silver,423/30,440/30,0,.81,attack=.025,release=.14)
put(ice,1.713,2.25,12.95,.47,1.47,-.28,.001,.076)
put(steel,2.53,3.54,8.5,.51,2.19,.25,.13,.048,True,-.73)
put(dust,2,4.76,9,3.3,1.88,.18,.087,.17,False,1.44)
strike(boom,3.597,23,.83,.62,1.55)
put(servo,.145,2.87,26,.17,1.86,.14,.12,.17,False,-1.47)
put(boom,.81,1.84,34,.53,.78,.02,.22,.11,False,1.57)
put(b,4.28,5.87,24,.24,1.92,-.23,.08,.23,True,.69)
# The rotating field accelerates. Integrate the chirp in phase, then band
# shape filtered air into moving passes. No loop, no melody.
rng=np.random.default_rng(1284)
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
rush(9,23,71,193,.066,.32)
rush(20,32,118,32,.137,-.28)
rush(27,75,56,286,.075,-.6,.56)
# Near-field arcing with a moving stereo centre and nonperiodic current.
def magnet():
    t=np.arange(48*1600)/rate
    u=t/1.6
    cycle=2*np.pi*(1.07*u+3.09*u*u)
    phase=2*np.pi*(122*t+15.2*t*t+9*t**3)+.48*np.sin(cycle)
    flutter=.006*np.sin(t*235)+.013*np.sin(t*774)*np.sin(2.6*cycle)
    grains=np.power((.5+.5*np.cos(1.33*cycle+1.1)),7)
    buzz=(np.sin(phase*2.7+.61*np.cos(cycle))+np.sin(phase*5.4)*.36+np.sin(phase*9.3)*.14)
    energy=np.sin(np.pi*u)**.7*(.028+grains*.065+flutter)
    for j in (0,1):
        field=(1+(-1)**j*.82*np.sin(cycle))
        master[25*1600:73*1600,j]+=buzz*energy*field
magnet()
for i,(a,z) in enumerate([(30,42),(40,51),(49,58),(56,64),(62,69),(68,74)]):
    rush(a,z,176+i*25,53+i*10,.049+i*.006,(-1)**i*.94,2.52)
    put(boom,1.38,1.762,a,.29,11.46/(z-a),0,.05,.06,True,(-1)**i*1.72)
# Each pole has a different mass and resonance, the two side impacts are
# panned toward the photographed edge. No shared explosion on the welds.
strike(steel,.183,76,.58,1.05,1.26,.59)
strike(ice,.120,76,.29,.85,1.13,.58)
strike(b,.09,76.66,.53,.49,1.2,.19,-1.21)
strike(steel,2.474,90,.63,1.09,1,-.53)
strike(servo,3.523,90,.55,.69,1.45,-.58)
strike(ice,1.19,90.23,.53,.83,.97,-.3,1.12)
strike(steel,6.477,102,.68,1.4,.85,-.03)
strike(servo,7.13,102,.65,.81,1.52)
strike(ice,1.715,102.4,.35,.92,.89,.12,-.71)
strike(steel,.183,112,.77,.94,.79,.09)
strike(steel,2.474,112.3,1.09,.77,1.44,-.16)
strike(ice,2.905,112.18,.54,1.59,1.31)
strike(b,4.301,112.5,1.1,.42,.78,.03,1.6)
for a,z,r,pan in [(71,76,184,.91),(84,90,201,-.91),(98,102,233,.51),(108,112,268,-.49)]:
    rush(a,z,r,60,.134,pan,1.08)
# The flight crosses the listener twice. A rising whine breaks away
# at the crest and a falling whistle follows the lower rail to the floor.
put(boom,7.866,8.496,115,.62,.94,0,.12,.061,False,-1.38)
put(servo,3.418,4.79,121,.38,1.71,.15,.13,.18,False,-1.44)
rush(118,135,31,116,.139,-.78)
rush(125,132,165,48,.09,.94,2.05)
rush(132,139,276,51,.091,-.94,1.92)
put(dust,2.3,4.38,124,3.03,2.4,.06,.097,.14,False,1.57)
put(boom,.62,1.805,142,.76,2.99,.02,.093,.017,False,-1.43)
rush(142,154,482,47,.103,-.66,1.27)
# Bedrock has its own spacious initial hit. The cut kills the reflections
# right after the first bounce. The finishing sheen breaks this vacuum.
strike(bed,.945,154,1.81,.91,1.02)
strike(steel,6.477,154,.68,.78,1.32,-.18,.36)
strike(servo,3.51,154.16,.81,1.13,.89,.23,-.52)
strike(ice,.12,154,.53,.79,.87)
strike(b,.09,155,.78,.57,.99,0,-1.81)
strike(ice,1.715,164,.37,.69,1.28,-.38)
put(steel,2.467,2.677,164,.39,1.57,.29,.004,.08)
# Transient-dependent narrow metal partials. Change register and decay with each seat.
for f,level,pitch,decay in [(76,.048,536,.21),(90,.054,407,.24),(102,.046,327,.21),(112,.071,454,.52),
                            (154,.057,254,.43),(198,.033,1057,.28)]:
    t=np.arange(min(round(rate*2.7*decay),len(master)-f*1600))/rate
    for i,m in enumerate([1.,1.62,2.34,3.02,4.83,6.54]):
        y=level*np.sin(2*np.pi*pitch*m*t)*np.exp(-t*(1+.45*i)/decay)*np.minimum(1,t/.002)/(1+i*.7)
        master[f*1600:f*1600+len(y)]+=y[:,None]*([1,.63] if i%2 else [.69,1])
# Mono centre on the low end makes the drop hold up on small speakers too.
for f,amp,base,dur in [(23,.35,55,.42),(76,.31,82,.27),(90,.33,68,.33),(102,.41,55,.37),
                       (112,.47,51,.46),(123,.17,64,.24),(154,.64,42,.73),(164,.18,64,.31),(181,.13,86,.31)]:
    t=np.arange(round(rate*dur))/rate
    phase=2*np.pi*(base*t+1.24*(1-np.exp(-53*t)))
    thump=(np.sin(phase)+.27*np.sin(2*phase))*np.exp(-4.89*t/dur)*np.minimum(1,t/.004)
    master[f*1600:f*1600+len(t)]+=amp*thump[:,None]
for f in (76,90,102,112,154):
    master[(f-2)*1600:f*1600]*=np.interp(np.arange(3200),[0,1770,2960,3199],[1,.14,.12,1])[:,None]
master[164*1600:]*=np.interp(np.arange((228-164)*1600),[0,3100,6*1600,12*1600,15*1600],[1,.61,.006,.006,0])[:,None]
strike(finish,.345,181,2.14,.5,1.32,.08,1.03,preroll=.223)
strike(steel,2.474,181,1.67,.43,1.01,.03)
put(ice,1.18,1.5,197.67,.47,1.33,-.46,.003,.12)
# Late reflection bounces in from the opposite bank, with a damped top end.
for delay,atten in ((.087,.079),(.149,.061),(.247,.043)):
    n=round(delay*rate)
    src=master[68*1600:222*1600-n,::-1].copy()
    for ch in (0,1):
        src[:,ch]=np.convolve(src[:,ch],np.hanning(21)/10,'same')
    master[68*1600+n:222*1600]+=atten*src
strike(ice,6.305,198,.36,.91,1.27,.28)
put(dust,4,5.8,181,2.36,1.48,-.07,.2,.26,False,-.89)
# Duck even the late reflections for the short post-impact vacuum.
master[166*1600:181*1600]*=np.interp(np.arange(15*1600),[0,7000,15400,23999],[1,.075,.075,1])[:,None]
master=np.tanh(master*1.64)*.865
master[-22560:]*=np.linspace(1,0,22560)[:,None]
with wave.open(str(D/'MagneticForge.wav'),'wb') as w:
    w.setparams((2,2,rate,0,'NONE','NONE'))
    w.writeframes((master*32767).astype('<i2').tobytes())
print('peak dBFS',20*np.log10(abs(master).max()),'RMS',20*np.log10(np.mean(master**2)**.5))
if '--measure' in sys.argv:
    sys.path.insert(0,str(Path.home()/'.codex/skills/scenario-blender-animation/scripts'))
    import bx_anim as bx
    env=bx.audio_envelope(str(D/'MagneticForge.wav'),fps=30,start_frame=0)
    print(bx.accent_frames(env,floor=.08,min_gap=3,count=12))
