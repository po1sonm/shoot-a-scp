"""Mux the animated preview. Set EXPOSURE_DATA and PREVIEW_DIR for the full cut."""
import subprocess
import re
import shutil
import wave
import os
import json
import math
from pathlib import Path
import numpy as np
from stage_clock import clock, fps, frames, src

base=Path(__file__).parent
exe=shutil.which("ffmpeg")
if not exe:
    import imageio_ffmpeg
    exe=imageio_ffmpeg.get_ffmpeg_exe()
packet=None
if os.getenv('EXPOSURE_DATA'):
    packet=json.loads(Path(os.environ['EXPOSURE_DATA']).read_text(encoding="utf-8"))
    clock.update(packet['clock'])
    frames=math.ceil(clock['finish']*fps)
with wave.open(str(base/'Exposure.wav'),'rb') as wav:
    assert wav.getsampwidth()==2 and wav.getnchannels()==1
    sr=wav.getframerate()
    bank=np.frombuffer(wav.readframes(wav.getnframes()),dtype='<i2')
track=np.zeros(round(sr*frames/fps))
audio=(src/'CaptureAudio.luau').read_text(encoding="utf-8")
cues={key:list(map(float,row.split(','))) for key,row in
      re.findall(r'(\w+)=\{([0-9.]+,[0-9.]+,[0-9.]+),"',audio)}
events=[(clock['release']-.09,'turn'),(clock['catch'],'catch'),
        (clock['shutter'],'shutter'),(clock['roll'],'spin'),(clock['last'],'stop'),
        (clock['beam']-.51,'charge'),(clock['beam'],'beam'),(clock['hit'],'hit'),
        (clock['film'],'fold'),(clock['printAt'],'paper')]
if packet:
    events.extend(packet['events'])
for t,name,*params in events:
    gain,speed=params if params else (1,1)
    i,d,g=cues[name]
    k=round(sr*t)
    clip=bank[round(i*sr):round((i+d)*sr)]
    assert len(clip)==round(sr*d) and max(abs(clip))>1000
    length=round(sr*d/speed)
    sample=np.interp(np.linspace(0,len(clip)-1,length),np.arange(len(clip)),clip)*g*gain
    track[k:k+length]+=sample[:len(track)-k]
track[-round(sr*.13):]*=np.linspace(1.,0.,round(sr*.13))
track*=.85*32767/max(abs(track))
print('Mixed',len(events),'cues for',frames,'frames')
# Stream the sample-accurate mix straight into FFmpeg. This also works when
# the desktop app's virtual temp directory cannot be reopened by a subprocess.
pcm=np.clip(track,-32767,32767).astype('<i2').tobytes()
subprocess.run([exe,'-y','-loglevel','error','-framerate',str(fps),'-start_number','1',
                '-i',Path(os.getenv('PREVIEW_DIR',base/'frames'))/'%04d.png',
                '-f','s16le','-ar',str(sr),'-ac','1','-i','pipe:0',
                '-t',str(frames/fps),'-c:v','libx264','-threads','3','-crf','17',
                '-pix_fmt','yuv420p','-c:a','aac','-movflags','+faststart',
                base/('Exposure.mp4' if packet else 'Stage1.mp4')],input=pcm,check=True)
