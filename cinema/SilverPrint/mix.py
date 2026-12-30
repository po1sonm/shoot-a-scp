"""30 fps, literal sample offsets. No reference audio is decoded here. All three takes are Sound originals."""
import numpy as np, wave, json
from pathlib import Path
D=Path(__file__).parent.resolve()
sr=48000
def load(path):
 with wave.open(str(path),'rb') as f:
  assert (f.getframerate(),f.getnchannels(),f.getsampwidth())==(sr,2,2)
  return np.frombuffer(f.readframes(f.getnframes()),'<i2').astype(float).reshape(-1,2)/32768
src=[load(p) for p in (D/'Aperture-FX.wav',D.parent/'ShutterRoll.wav',D.parent/'ExposureSource.wav')]
master=np.zeros((844*1600,2));stems={};cues=[]
def stretch(a,speed):
 n=round(len(a)/abs(speed));out=np.zeros((n,2))
 if speed<0:a=a[::-1]
 if abs(speed)==1:return a.copy()
 # Short sinc, blackman-windowed, to avoid aliasing in the short ratchets.
 x=np.arange(n)*abs(speed);base=np.floor(x).astype('int32')
 cut=min(1,1/abs(speed))*.96
 for k in range(-11,12):
  d=base+k-x
  w=(.42+.5*np.cos(d*np.pi/12)+.08*np.cos(d*np.pi/6))*np.sinc(d*cut)*cut
  out+=a[np.clip(base+k,0,len(a)-1)]*w[:,None]
 return out
def place(track,frame,index,lo,hi,anchor,db,speed=1,pan=0,tail=.064,fade=.008,tone=0):
 # Align the observed transient, not the beginning of the file.
 a=stretch(src[index][round(lo*sr):round(hi*sr)],speed)
 p=(anchor-lo if speed>0 else hi-anchor)*sr/abs(speed)
 start=round(frame*1600-p)
 if tone:
  freqs=np.fft.rfftfreq(len(a),d=1/sr)
  H=1/(1+(freqs/abs(tone))**4)
  if tone<0:H=1-H
  a=np.fft.irfft(np.fft.rfft(a,axis=0)*H[:,None],n=len(a),axis=0)
 n=np.arange(len(a))
 a*=(np.minimum(1,n/max(1,fade*sr))*np.minimum(1,n[::-1]/max(1,tail*sr))**2)[:,None]
 a*=10**(db/20)/max(.00001,np.abs(a).max())
 if isinstance(pan,tuple):pan=np.linspace(*pan,len(a))
 a[:,0]*=np.sqrt(1-pan);a[:,1]*=np.sqrt(1+pan)
 layer=stems.setdefault(track,np.zeros_like(master))
 i=max(start,0);j=min(start+len(a),len(layer))
 if j>i:layer[i:j]+=a[i-start:j-start]
 cues.append(dict(bus=track,frame=frame,bank=index,clip=[lo,hi],peak=anchor,db=db,speed=speed))
P=place
P('glass',12,2,.29,.59,.425,-15,.84,(.45,-.42))
P('glass',16,0,.39,2.98,2.58,-22,1.14,(-.12,.46))
P('glass',29,2,.74,1.12,.91,-14,.91,-.17)
P('glass',49,1,.47,.86,.73,-14,1.14,-.41)
P('glass',58,2,2.53,3.1,2.6,-12,1.21,.18)
P('glass',63,0,9.04,9.92,9.78,-14,-1.12,(-.54,.38),.26,.022,-340)
P('glass',71,2,1.32,2.1,1.46,-21,1.24,(-.35,.5))
P('glass',81,1,.41,.855,.753,-19,.69,(.42,-.09))
P('glass',88,2,.75,1.15,.903,-9,.76,-.15)
P('glass',89,2,8.6,9,8.674,-11,.83,-.12)
P('glass',103,2,1.29,2.15,1.42,-21,.84,.2)
P('glass',119,0,.32,3.15,2.74,-17,1.85,.21)
P('glass',129,1,.98,1.35,1.03,-6,.95)
P('glass',130,1,6.98,7.2,7.05,-10,.9,.15,.03)
P('glass',131,0,6.095,7.85,6.13,-19,1.4,-.12,.31)
for k,f in enumerate([144,150,157,163,168,172,175,179]):
 P('dice',f,1,3.0,3.124,3.04,-18+min(6,k),[1.08,.84,1.13,1.26,1,1.2,1.42,1.05][k],.29*np.cos(k*2.37),.036,.002)
P('dice',190,2,8.61,9.1,8.672,-10,.87)
P('dice',191,2,6.99,8.2,7.097,-15,1.79,.12,.3,.023,-730)
P('light',211,0,.24,3.17,2.754,-12,2.15,(-.01,-.49),.066)
P('light',213,2,10.15,10.91,10.391,-10,1.1,-.48)
P('light',244,0,3.44,7.99,6.066,-5.8,1.86,(-.55,.1),.23)
P('light',244,2,16.27,16.62,16.304,-11,.71,.19,.16,.004,-1800)
P('light',245,1,4.9,6.13,4.986,-7.6,.81,0,.44,.028,300)
P('light',247,0,6.16,7.96,6.25,-19,.69,.25,.53)
P('light',255,2,17.05,18.23,17.444,-22,1.23,(.38,-.26),.4,.09)
P('contact',279,0,9.0,9.91,9.792,-12,.94,(.4,0))
P('contact',282,2,2.54,3.07,2.597,-12,1.35,.09)
P('contact',284,2,1.35,2.15,1.413,-22,.96,.17)
P('contact',297,1,.43,.841,.767,-18,.87,(-.43,0))
P('contact',300,2,8.63,8.99,8.668,-8,.76,-.21)
P('contact',300,2,.741,1.2,.903,-11,1.39,-.19,.1,.024,-880)
P('contact',307,1,.48,.84,.75,-18,-1.17,.08,.09)
P('contact',312,1,6.95,7.22,7.052,-14,.74,.1)
P('contact',312,2,8.633,8.96,8.67,-16,.96,.13)
P('contact',323,2,11.38,11.55,11.42,-21,1.34)
P('contact',323,0,6.11,8,6.16,-20,1.38,(0,.22),.5)
P('flight',363,0,9.01,9.9,9.794,-15,.78,(-.15,.14))
P('flight',371,2,10.13,11.01,10.4,-9,.78)
P('flight',371,0,20.81,23.48,20.957,-10,1.32,.09,.39,.039)
P('flight',382,2,16.86,18.09,17.28,-20,.9,(-.45,.45))
P('flight',396,2,13.07,13.84,13.663,-18,.77,(.52,-.21),.17,.14)
P('flight',418,0,9,9.91,9.79,-13,1.06,(.51,-.21))
P('flight',418,1,6.981,7.15,7.048,-13,.79,-.13)
P('brass',447,0,11.03,15.75,13.968,-9,1.59,(-.22,.14),.32)
for i,f in enumerate([438,444,450,456,478,481,484,487]):
 p=[-.14,.4,0,-.45,-.35,.35,.29,-.32][i]
 P('brass',f,2,2.542,2.96,2.595,-15.8 if i!=7 else -11,1.19+i*.083,p)
 P('brass',f+.4,2,11.391,11.53,11.421,-17,1.62-i*.062,p,.054,.004)
P('brass',488,0,13.87,15.46,13.969,-12,.64,-.06,.45)
P('brass',505,2,18.46,21.11,20.448,-15,1.31,(-.61,.56),.29)
P('brass',514,2,6.988,8.43,7.082,-19,.86,.19,.56,.08)
P('anomaly',539,0,9.04,9.935,9.795,-11,.89,(-.65,.26))
P('anomaly',544,2,10.19,10.92,10.39,-12,1.1,-.13)
P('anomaly',577,0,11.19,15.84,13.973,-9,1.02,.04,.41)
P('anomaly',593,2,17.06,18.21,17.45,-21,.6,(.52,-.36))
P('anomaly',611,0,5.24,7.77,6.065,-11,.8,(.42,-.24),.56)
P('anomaly',611,2,23.27,25.86,23.52,-12,.98,-.06,.69)
P('anomaly',627,2,1.36,2.03,1.43,-19,.47,(-.53,.47))
P('anomaly',648,2,14.11,15.75,14.886,-16,.67,(-.34,.36))
P('anomaly',684,0,.19,3.39,2.76,-19,.83,(-.59,.48),.56)
P('eclipse',718,0,17.1,25.98,20.918,-4.2,.96,0,1.02,.35)
P('eclipse',718,1,.973,1.42,1.04,-10,.74)
P('eclipse',722,2,6.97,8.5,7.103,-12,.82,.07,.55)
P('eclipse',732,0,13.86,15.56,13.975,-10,.67,.02,.5,.062)
P('eclipse',732,2,23.315,25.91,23.506,-7.6,.8,0,.5,.07,400)
P('resolve',761,2,18.39,21.07,20.454,-20,1.53,(-.65,.72),.19)
P('resolve',783,0,.36,3.01,2.68,-22,1.25,(.55,-.4))
P('resolve',797,2,14.11,15.81,14.884,-17,.82,(-.45,.45),.2)
P('resolve',814,0,6.16,8.13,6.212,-17,1.58,.12,.45)
P('resolve',827,1,6.991,7.152,7.05,-12,1.06)
P('resolve',828,2,7.078,8.39,7.106,-19,2.32,0,.32,.036)
# A short valley reflection for transients only. Preserve the intake before the main closure.
for bus,L in stems.items():
 master+=L
 for ms,g in ((.039,.089),(.077,.065),(.116,.036),(.173,.024)):
  n=int(sr*ms);master[n:]+=L[:-n,::-1]*g
for t,width,minimum in [(366.8,2.3,.12),(713.5,2.84,.019)]:
 ix=np.arange(round((t-width)*1600),round((t+width)*1600))
 master[ix]*=(1-(1-minimum)*np.sin(np.linspace(0,np.pi,len(ix)))**.45)[:,None]
master[-12000:]*=np.linspace(1,0,12000)[:,None]
master=.9*np.tanh(1.6*master)
def out(path,x):
 with wave.open(str(path),'wb') as w:
  w.setnchannels(2);w.setsampwidth(2);w.setframerate(sr);w.writeframes(np.array(x.clip(-.999,.999)*32767,dtype='<i2').tobytes())
out(D/'SilverPrint.wav',master)
(D/'edits.json').write_text(json.dumps(cues,indent=1),encoding='utf-8')
print('cues',len(cues),'peak',20*np.log10(abs(master).max()),'RMS',20*np.log10(np.mean(master**2)**.5))
