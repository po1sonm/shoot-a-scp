"""Mux the offline example. Requires NumPy and FFmpeg or imageio-ffmpeg."""
import subprocess
import tempfile
import re
import shutil
import wave
from pathlib import Path
import numpy as np
from stage_clock import clock, fps, frames, src

base=Path(__file__).parent
exe=shutil.which("ffmpeg")
if not exe:
    import imageio_ffmpeg
    exe=imageio_ffmpeg.get_ffmpeg_exe()
with wave.open(str(base/'Stage1.wav'),'rb') as wav:
    assert wav.getsampwidth()==2 and wav.getnchannels()==1
    sr=wav.getframerate()
    bank=np.frombuffer(wav.readframes(wav.getnframes()),dtype='<i2')
track=np.zeros(round(sr*frames/fps))
# Example 512 -> one pip, ×1. Denominator stays at one, so no ticks.
audio=(src/'CaptureAudio.luau').read_text(encoding="utf-8")
cues={key:list(map(float,row.split(','))) for key,row in
      re.findall(r'(\w+)=\{([0-9.,]+)\}',audio)}
for name,t in [('turn',clock['release']-.09),('catch',clock['catch']),
               ('shutter',clock['shutter']),('spin',clock['roll']),('stop',clock['last']),
               ('beam',clock['beam']),('hit',clock['hit']),('fold',clock['film']),('paper',clock['reveal'])]:
    i,d,g,_,*speed=cues[name]
    k=round(sr*t)
    clip=bank[round(i*sr):round((i+d)*sr)]
    length=round(sr*d/(speed or [1])[0])
    track[k:k+length]+=np.interp(np.linspace(0,len(clip)-1,length),np.arange(len(clip)),clip)*g
with tempfile.TemporaryDirectory() as tmp:
    path=Path(tmp)/'mix.wav'
    with wave.open(str(path),'wb') as wav:
        wav.setparams((1,2,sr,0,'NONE','NONE'))
        wav.writeframes(np.int16(np.clip(track,-32767,32767)).tobytes())
    subprocess.run([exe,'-y','-loglevel','error','-framerate',str(fps),'-start_number','1',
                    '-i',base/'frames/%04d.png','-i',path,'-t',str(frames/fps),
                    '-c:v','libx264','-threads','3','-crf','19','-pix_fmt','yuv420p','-c:a','aac',
                    '-movflags','+faststart',base/'Stage1.mp4'],check=True)
