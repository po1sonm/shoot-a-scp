"""Mux the offline example. Requires ffmpeg, SciPy and NumPy."""
import subprocess
import tempfile
from pathlib import Path
import numpy as np
from scipy.io import wavfile
base=Path(__file__).parent
sr,bank=wavfile.read(base/'Stage1.wav')
track=np.zeros(round(sr*113/24))
# One die 512, threshold 1. No count-up ticks on an odds denominator of 1.
for i,t,d,g in [(0,0,.32,.34),(1,.48,.34,.5),(2,.62,.56,.28),(3,1.24,.13,.31),
                (4,1.66,.41,.26),(5,2.07,.68,.39),(7,2.87,.46,.38)]:
    k=round(sr*t)
    length=round(sr*d)
    track[k:k+length]+=bank[i*sr:i*sr+length]*g
with tempfile.TemporaryDirectory() as tmp:
    wav=Path(tmp)/'mix.wav'
    wavfile.write(wav,sr,np.int16(track))
    subprocess.run(['ffmpeg','-y','-loglevel','error','-framerate','24','-i',base/'frames/%04d.png',
                    '-i',wav,'-c:v','libx264','-crf','19','-pix_fmt','yuv420p','-c:a','aac',
                    '-movflags','+faststart',base/'Stage1.mp4'],check=True)
