"""SILVERPRINT · edit the Cycles frames on their native 30 Hz grid.
No source clip or sound from the reference is used in the master.
"""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageChops,ImageEnhance
import numpy as np,subprocess,sys,math,os,time
import imageio_ffmpeg as ff
D=Path(__file__).parent.resolve()
W=Path(os.environ.get('SILVER_LAB',D.parents[2]/'PrintLab'))
X,Y=1280,720
def take(f):return W/('renders' if f<539 and not 273<=f<=338 else 'retake')/('%04d.png'%f)
def ramp(a,b,x):
 u=max(0,min(1,(x-a)/(b-a)));return u*u*(3-2*u)
def pulse(f,a,b,c,d):return ramp(a,b,f)*(1-ramp(c,d,f))
def g(f,t,w=2):return math.exp(-((f-t)/w)**2)
def panels():
 y,x=np.mgrid[-1:1:720j,-1:1:1280j];d=np.maximum(x*x+y*y*.78-.23,0)
 return [Image.fromarray(np.uint8(np.minimum(d*strength,132))).convert('RGB') for strength in [29,57,86]],Image.fromarray(np.uint8(np.minimum(1,np.exp(-1.5*(x*x+y*y)))*255)).convert('RGB')
vig,rf=panels()
black=Image.new('RGB',(X,Y))
# One illustrative face six = highest row of the current Catalog table, x10.
def stamp():
 m=Image.new('RGBA',(1000,225));d=ImageDraw.Draw(m)
 font=ImageFont.truetype(os.getenv('SILVER_FONT','C:/Windows/Fonts/ariblk.ttf'),145)
 t='LUCK  ×10';d.text((504,118),t,font=font,anchor='mm',stroke_width=18,stroke_fill='#122442',fill='#122442')
 d.text((500,103),t,font=font,anchor='mm',stroke_width=14,stroke_fill='#081734',fill='#0F508C')
 d.text((500,96),t,font=font,anchor='mm',stroke_width=12,stroke_fill='#081734',fill='white')
 mask=Image.new('L',m.size);ImageDraw.Draw(mask).text((500,96),t,font=font,anchor='mm',fill=255)
 arr=np.zeros((225,1000,3),np.uint8)
 for y in range(225):
  for lo,hi,c in [(0,523,[(224,255,255),(47,252,238),(25,153,254)]),(523,1000,[(255,255,209),(255,213,53),(245,102,8)])]:
   arr[y,lo:hi]=[np.interp(y,[49,102,164],v) for v in zip(*c)]
 arr[92:97]=np.uint8(255-(255-arr[92:97])*.58)
 m.paste(Image.fromarray(arr),(0,0),mask)
 return m
luck=stamp()
def grade(img,f):
 frame=img.convert('RGB')
 twilight=pulse(f,542,619,791,842)
 dice=pulse(f,130,143,197,207)
 # Cold shadows with warm paper whites and an off-axis flare on the traveling front.
 frame=ImageEnhance.Color(frame).enhance(1.065)
 frame=ImageChops.multiply(frame,ImageChops.invert(vig[2 if dice>.49 else (1 if twilight>.51 else 0)]))
 if dice:
  frame=Image.blend(frame,ImageChops.multiply(frame,Image.new('RGB',(X,Y),(90,94,146))),.37*dice)
 if twilight:
  frame=Image.blend(frame,ImageChops.multiply(frame,Image.new('RGB',(X,Y),(142,120,239))),.33*twilight)
 # Illuminate only the brightest glass, light trails and hot metal. Two spatial frequencies.
 small=frame.resize((320,180),Image.Resampling.BILINEAR)
 a=np.asarray(small,dtype=np.float32)
 a*=np.clip((a.max(axis=2)-202)/44,0,1)[:,:,None]**1.66
 a*=np.clip((a.mean(axis=2)-59)/90,0,1)[:,:,None]
 m=Image.fromarray(a.clip(0,255).astype('uint8'))
 high=m.filter(ImageFilter.GaussianBlur(2.66))
 low=m.resize((160,90)).filter(ImageFilter.GaussianBlur(6.6)).resize((320,180))
 k=.14+.19*pulse(f,210,212,248,266)+.065*pulse(f,461,496,508,552)+twilight*.18+.13*pulse(f,742,764,797,823)
 layer=ImageChops.add(high,low,scale=1/k)
 frame=ImageChops.screen(frame,layer.resize(frame.size,Image.Resampling.BILINEAR))
 flashes=[(16,.42,(184,245,255)),(130,.79,(224,248,255)),(191,.19,(255,217,127)),(245,.52,(121,229,255)),(281,.2,(180,255,250)),(310,.1,(255,211,142)),(371,.42,(255,197,93)),(417,.22,(164,185,255)),(447,.32,(124,249,255)),(488,.21,(255,200,78)),(540,.25,(72,205,255)),(576,.19,(253,125,221)),(614,.2,(138,151,255)),(717,.69,(251,231,255)),(730,.41,(148,201,255)),(827,.18,(254,221,144))]
 for t,v,h in flashes:
  p=v*g(f,t,2.22 if f>=t else 1.27)
  if p>.005:frame=ImageChops.screen(frame,ImageChops.multiply(rf,Image.new('RGB',frame.size,tuple(round(x*p) for x in h))))
 # A warm wash behind the pivot into the eye. Protect the centre at the climax.
 warmth=.16*pulse(f,441,482,522,540)+.13*pulse(f,362,372,381,391)
 if warmth:
  frame=ImageChops.screen(frame,ImageChops.multiply(rf,Image.new('RGB',frame.size,(round(255*warmth),round(165*warmth),round(28*warmth)))))
 if 706<f<717:frame=ImageEnhance.Brightness(frame).enhance(1-.51*pulse(f,706,713,714,717))
 if 182<=f<207:
  k=pulse(f,181,189,201,207)*(1+.23*g(f,190,1.78)-.068*g(f,194,1.89))
  w=round(332*k)
  if w>3:
   label=luck.resize((w,round(w*.225)),Image.Resampling.LANCZOS)
   frame.paste(label,((X-w)//2,round(146-17*k-label.height/2)),label)
 return frame
def encode(path,original,crf):
 args=[ff.get_ffmpeg_exe(),'-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1280x720','-r','30','-i','-','-i',str(D/'SilverPrint.wav'),'-map','0:v:0','-map','1:a:0','-vf','scale=out_color_matrix=bt709','-color_primaries','bt709','-colorspace','bt709','-color_trc','bt709','-c:v','libx264','-crf',str(crf),'-threads','5','-preset','medium','-pix_fmt','yuv420p','-c:a','aac','-b:a','256k','-ar','48000','-movflags','+faststart',str(path)]
 p=subprocess.Popen(args,stdin=subprocess.PIPE)
 try:
  for f in range(844):
   fn=take(f)
   if not fn.exists():print('waiting on render',f)
   for attempt in range(600):
    try:
     with Image.open(fn) as raw:frame=grade(raw,f)
     break
    except (FileNotFoundError,OSError):time.sleep(.7)
   else:raise RuntimeError(f)
   p.stdin.write(frame.tobytes())
   if f%60==0:print('edit',f,flush=True)
 finally:
  p.stdin.close()
  if p.wait():raise RuntimeError('video encoding')
if __name__=='__main__':
 if '--stills' in sys.argv:
  for n in sys.argv[2:]:
   i=int(n);grade(Image.open(take(i)),i).save(W/f'G{i}.jpg',quality=95)
 else:encode(D/'SilverPrint.mp4',True,16)
