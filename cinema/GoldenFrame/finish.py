"""Grade the Cycles shot, key the actual Luau titles and mux the stereo master."""
from pathlib import Path
import subprocess as sp, imageio_ffmpeg as ff,os,json
D=Path(__file__).parent.resolve()
W=Path(os.environ.get("GOLD_LAB",D.parents[2]/"GoldenLab"))
frames=json.loads((W/'gold.json').read_text())['frames']
assert len(frames)==280 and all((W/f'renders/{i:03}.png').is_file() for i in range(len(frames)))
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
for f,data in enumerate(frames):
    size=data['pop']*(1.08 if data['stage']==5 else .9)
    if size<.07:continue
    y=round(666+data['drop']*.72)
    r=round(size*100)
    ink=data['ink']
    effect=r'{\pos(640,%d)\fscx%d\fscy%d\frz%.2f}'%(y,r,r,-data['tilt'])
    for i,face in enumerate([r'{\1c&H%s&}'%bgr(ink,0),
                            r'{\clip(0,0,1280,%d)\1c&H%s&\bord0\shad0}'%(y+2,bgr(ink,.52)),
                            r'{\clip(0,0,1280,%d)\1c&H%s&\bord0\shad0}'%(y-round(11*size),bgr(ink,.87))]):
        cap+=f"Dialogue: {i},{tc(f)},{tc(f+1)},Foil,,0,0,0,,{effect}{face}{data['caption']}\n"
(W/'type.ass').write_text(cap,encoding='utf-8')
# Optical diffusion and halation. Copper exposure on the macro, cool catch at the iris.
vf=("[0:v]format=gbrp,split[scene][source];[source]lutrgb=r='max(0,val-188)*3.66':g='max(0,val-190)*3.86':b='max(0,val-192)*4',"
    "gblur=sigma=15:steps=3[hot];[scene][hot]blend=all_mode=screen:all_opacity=0.36,"
    "format=yuv444p,vignette=angle=PI/6,"
    "eq=contrast=1.05:saturation=1.08:brightness='0.22*exp(-pow((n-94)/1.44,2))+0.173*exp(-pow((n-186)/2.13,2))+0.093*exp(-pow((n-215)/1.75,2))':"
    "gamma_r='1+.46*exp(-pow((n-94)/9,2))+.7*exp(-pow((n-186)/6,2))':"
    "gamma_b='1-.48*exp(-pow((n-94)/9,2))-.43*exp(-pow((n-186)/6,2))':eval=frame,"
    "ass=type.ass,format=yuv420p[out]")
sp.run([ff.get_ffmpeg_exe(),'-hide_banner','-y','-filter_complex_threads','5','-framerate','30','-i','renders/%03d.png','-i',str(D/'Goldstrike.wav'),'-filter_complex',vf,
        '-map','[out]','-map','1:a','-c:v','libx264','-threads','6','-crf','19','-preset','medium','-c:a','aac','-b:a','256k','-movflags','+faststart',
        '-metadata','title=SCP Photo  /  Silver into Gold   •   05',str(D/'GoldenFrame.mp4')],check=True,cwd=W)
