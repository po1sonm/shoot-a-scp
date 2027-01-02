"""Grade the Cycles shot, key the actual Luau titles and mux the stereo master."""
from pathlib import Path
import subprocess as sp, imageio_ffmpeg as ff,os,json
D=Path(__file__).parent.resolve()
W=Path(os.environ.get("EXPOSURE_LAB",D.parents[2]/"ContinuityLab"))
frames=json.loads((W/'event.json').read_text())['frames']
assert len(frames)==591 and all((W/f'renders/{i:03}.png').is_file() for i in range(865))
cap=r"""[Script Info]
ScriptType: v4.00+
PlayResX: 1280
PlayResY: 720
ScaledBorderAndShadow: yes

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Foil,Arial Black,68,&H0004C6FF,&H00FFFFFF,&H001E0D22,&H00130F24,1,0,0,0,100,100,0,0,1,5,4,5,0,0,0,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""
def tc(f):
    return '0:00:%02d.%02d'%divmod(f*100//30,100)
def bgr(color,v):
    return ''.join('%02X'%int(k+(255-k)*v) for k in bytes.fromhex(color)[::-1])
def mark(start,stop,y,txt,size,color):
    global cap
    for f in range(start,stop):
        u=min(1,(f-start)/5,(stop-f)/5)
        alpha=round(255*(1-u))
        cap+=f"Dialogue: 4,{tc(f)},{tc(f+1)},Foil,,0,0,0,,{{\\pos(640,{y})\\fs{size}\\alpha&H{alpha:02X}&\\1c&H{bgr(color,.1)}&}}{txt}\n"
mark(141,189,184,'LUCK',49,'E8FBA5')
mark(189,207,184,'Luck ×144',64,'CDFF73')
dial=json.loads((W/'odds.json').read_text())
for f,val in enumerate(dial):
    if f<288:continue
    sz=round(40+2.3*abs(val-dial[f-1])**.3)
    pop=round(255*(1-min(1,(f-288)/6)))
    text=('%0.3f'%val).rstrip('0').rstrip('.')
    if f>=844 and abs(val-float(text))>1e-9:text='≈'+text
    cap+=f'Dialogue: 5,{tc(f)},{tc(f+1)},Foil,,0,0,0,,{{\\pos(640,58)\\fs{sz}\\bord3\\shad2\\alpha&H{pop:02X}&\\1c&HFFF8EC&}}[1 in {text}]\n'
for f,data in enumerate(frames,274):
    size=data.get('pop',1)*(1.04 if f>=720 else .9)
    if f<298 or size<.07:continue
    if f>=844:data['caption']='СИНГУЛЯРНОСТЬ'
    if f<323:size=.79*min(1,(f-298)/5)
    if f>=323 and f<369:size=.77
    size*=.88
    y=round(660+data['drop']*.72)
    r=round(size*100)
    ink=data['ink']
    effect=r'{\pos(640,%d)\fscx%d\fscy%d\frz%.2f}'%(y,r,r,-data['tilt'])
    for i,face in enumerate([r'{\1c&H%s&}'%bgr(ink,0),
                            r'{\clip(0,0,1280,%d)\1c&H%s&\bord0\shad0}'%(y+2,bgr(ink,.52)),
                            r'{\clip(0,0,1280,%d)\1c&H%s&\bord0\shad0}'%(y-round(11*size),bgr(ink,.87))]):
        cap+=f"Dialogue: {i},{tc(f)},{tc(f+1)},Foil,,0,0,0,,{effect}{face}{data.get('caption','NORMAL')}\n"
(W/'type.ass').write_text(cap,encoding='utf-8')
# Light the surrounding air at induction, outburst and contact, never at the
# expense of the printed subject. Keep a cooler toe before the implosion.
vf=("[0:v]format=gbrp,split[scene][source];[source]lutrgb=r='max(0,val-188)*3.66':g='max(0,val-190)*3.86':b='max(0,val-192)*4',"
    "gblur=sigma=15:steps=3[hot];[scene][hot]blend=all_mode=screen:all_opacity=0.36,"
    "format=yuv444p,vignette=angle=PI/6,"
    "eq=contrast=1.04:saturation=1.05:brightness='.052*exp(-pow((n-505-46)/1.68,2))+.168*exp(-pow((n-505-210)/2.28,2))"
    "-.038*exp(-pow((n-505-149)/64,2))-.074*exp(-pow((n-505-202)/7,2))+.056*exp(-pow((n-505-278)/2.9,2))':"
    "gamma_g='1-.14*exp(-pow((n-505-166)/78,2))':"
    "gamma_b='1+.16*exp(-pow((n-505-148)/81,2))+.19*exp(-pow((n-505-215)/12,2))':eval=frame,"
    "scale=1280:720:flags=lanczos,ass=type.ass,format=yuv420p[out]")
sp.run([ff.get_ffmpeg_exe(),'-hide_banner','-y','-filter_complex_threads','5','-framerate','30','-i','renders/%03d.png','-i',str(W/'Continuity.wav'),'-filter_complex',vf,
        '-map','[out]','-map','1:a','-c:v','libx264','-threads','6','-crf','18','-maxrate','2640k','-bufsize','3800k','-preset','slow','-c:a','aac','-b:a','224k','-movflags','+faststart',
        '-metadata','title=SCP Photo  /  CONTINUOUS EXPOSURE',str(D/'Continuity.mp4')],check=True,cwd=W)
