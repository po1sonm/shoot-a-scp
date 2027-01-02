"""Audit the mux against the exported motion and 48 kHz edit, without a client."""
import json, os, subprocess as sp, wave
from pathlib import Path
import numpy as np
import imageio_ffmpeg as ff

D = Path(__file__).parent.resolve()
W = Path(os.environ.get("HORIZON_LAB", D.parents[2]/"HorizonLab"))
take = json.loads((W/"event.json").read_text())["frames"]
assert len(take) == 360
distance = np.array([np.linalg.norm(np.array(k["camera"][:3])-k["cf"][:3]) for k in take])
assert np.min(np.diff(distance))>=-.0001
assert np.min(np.diff([k["fov"] for k in take]))>=-.0001
print("Camera clearance", distance.min(),distance.max())
video = D/"EventHorizon.mp4"
reader = ff.read_frames(str(video), output_params=["-vf","scale=256:144"])
metadata = next(reader)
assert metadata["size"] == (1280,720) or metadata["source_size"] == (1280,720)
assert metadata["fps"] == 30
pictures = np.array([np.frombuffer(frame,np.uint8) for frame in reader], dtype=np.float32)
assert len(pictures) == len(take)
motion = abs(np.diff(pictures,axis=0)).mean(axis=1)
assert motion[206:225].mean() > 2*motion[324:339].mean()
assert take[209]["flare"]>.27 and all(take[n]["flare"]>.05 for n in (46,278))
assert take[339]["caption"]=="EVENT HORIZON" and take[339]["pop"]==1
with wave.open(str(D/"EventHorizon.wav")) as w:
    assert (w.getframerate(), w.getnchannels(), w.getnframes()) == (48000, 2, 360*1600)
    orig = np.frombuffer(w.readframes(w.getnframes()),"<i2").reshape(-1,2)/32768.
raw = sp.check_output([ff.get_ffmpeg_exe(),"-v","error","-i",str(video),
                      "-map","0:a:0","-f","f32le","-"])
decoded = np.frombuffer(raw,"<f4").reshape(-1,2)
assert len(orig) <= len(decoded) < len(orig)+1600
decoded = decoded[:len(orig)]
corr = np.corrcoef(orig.ravel(),decoded.ravel())[0,1]
rms = np.sqrt(np.mean(decoded.reshape(-1,1600,2)**2,axis=(1,2)))
assert corr > .97 and np.max(np.abs(decoded)) < 1 and np.std(decoded[:,0]-decoded[:,1]) > .005
for n in (46,209,278):
    assert rms[n]>rms[n-1]*1.6, (n,rms[n],rms[n-1])
assert rms[199:207].max()<.008 and rms[209:219].max()>.06 and rms[-1]<.003
print("PASS",len(take),"frames, AVC/AAC stereo, zero-lag correlation",round(corr,5))
print("dBFS",[(n,round(20*np.log10(max(1e-6,float(rms[n]))),2)) for n in (46,71,144,189,202,209,211,223,278,291,310,359)])
print("Biggest moves",list(np.argsort(-motion)[:9]+1),"peak",round(float(abs(decoded).max()),4))
