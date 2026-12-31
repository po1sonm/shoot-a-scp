"""Grade the Cycles shot, add the landing caption and mux the two-stem master."""
from pathlib import Path
import subprocess as sp, imageio_ffmpeg as ff,os
D=Path(__file__).parent.resolve()
W=Path(os.environ.get("GOLD_LAB",D.parents[2]/"GoldenLab"))
assert all((W/f'renders/{i:03}.png').is_file() for i in range(195))
cap=r"""[Script Info]
ScriptType: v4.00+
PlayResX: 1280
PlayResY: 720
ScaledBorderAndShadow: yes

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Foil,Arial Black,62,&H0004C6FF,&H00FFFFFF,&H001E0D22,&H00130F24,1,0,0,0,100,100,0,0,1,5,4,5,0,0,0,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""
effect=r'{\pos(640,668)\fad(48,0)\fscx22\fscy22\frz-4\t(0,135,0.64,\fscx118\fscy118\frz1.5)\t(135,255,\fscx96\fscy96\frz0)\t(255,450,\fscx100\fscy100)}'
for i,face in enumerate([r'{\1c&H4092FF&}',r'{\clip(0,0,1280,671)\1c&H4CE3FF&\bord0\shad0}',r'{\clip(0,0,1280,662)\1c&HBFFAFF&\bord0\shad0}']):
    cap+=f"Dialogue: {i},0:00:03.80,0:00:06.50,Foil,,0,0,0,,{effect}{face}GOLDEN FRAME\n"
(W/'type.ass').write_text(cap,encoding='utf-8')
# Optical diffusion from high values, with two limited exposures on physical contact.
vf=("[0:v]format=gbrp,split[scene][source];[source]lutrgb=r='max(0,val-186)*3.66':g='max(0,val-190)*3.86':b='max(0,val-192)*4',"
    "gblur=sigma=15:steps=3[hot];[scene][hot]blend=all_mode=screen:all_opacity=0.32,"
    "format=yuv444p,vignette=angle=PI/6,eq=contrast=1.04:saturation=1.06:brightness='0.16*exp(-pow((n-57)/1.44,2))+0.097*exp(-pow((n-114)/1.87,2))':eval=frame,"
    "ass=type.ass,format=yuv420p[out]")
sp.run([ff.get_ffmpeg_exe(),'-hide_banner','-y','-filter_complex_threads','5','-framerate','30','-i','renders/%03d.png','-i',str(D/'Goldstrike.wav'),'-filter_complex',vf,
        '-map','[out]','-map','1:a','-c:v','libx264','-threads','6','-crf','15','-preset','medium','-c:a','aac','-b:a','256k','-movflags','+faststart',
        '-metadata','title=SCP Photo  /  Golden Frame   •   05',str(D/'GoldenFrame.mp4')],check=True,cwd=W)
