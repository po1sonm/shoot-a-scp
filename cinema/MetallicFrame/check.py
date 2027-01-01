"""Audit the mux against the exported motion and 48 kHz edit, without a client."""
import json, os, subprocess as sp, wave
from pathlib import Path
import numpy as np
import imageio_ffmpeg as ff

D = Path(__file__).parent.resolve()
W = Path(os.environ.get("METAL_LAB", D.parents[2]/"MetalLab"))
take = json.loads((W/"metal.json").read_text())["frames"]
assert len(take) == 176
video = D/"MetallicFrame.mp4"
reader = ff.read_frames(str(video), output_params=["-vf","scale=256:144"])
metadata = next(reader)
assert metadata["size"] == (1280,720) or metadata["source_size"] == (1280,720)
assert metadata["fps"] == 30
pictures = np.array([np.frombuffer(frame,np.uint8) for frame in reader], dtype=np.float32)
assert len(pictures) == len(take)
motion = abs(np.diff(pictures,axis=0)).mean(axis=1)
assert motion[81:89].mean() > 2*motion[136:150].mean()
assert take[82]["flare"] > .2 and take[112]["flare"] > .1
assert take[155]["caption"] == "METALLIC FRAME" and take[155]["pop"] == 1
with wave.open(str(D/"ColdPress.wav")) as w:
    assert (w.getframerate(), w.getnchannels(), w.getnframes()) == (48000, 2, 176*1600)
    orig = np.frombuffer(w.readframes(w.getnframes()),"<i2").reshape(-1,2)/32768.
raw = sp.check_output([ff.get_ffmpeg_exe(),"-v","error","-i",str(video),
                      "-map","0:a:0","-f","f32le","-"])
decoded = np.frombuffer(raw,"<f4").reshape(-1,2)
assert len(orig) <= len(decoded) < len(orig)+1600
decoded = decoded[:len(orig)]
corr = np.corrcoef(orig.ravel(),decoded.ravel())[0,1]
rms = np.sqrt(np.mean(decoded.reshape(-1,1600,2)**2,axis=(1,2)))
assert corr > .97 and np.max(np.abs(decoded)) < 1 and np.std(decoded[:,0]-decoded[:,1]) > .005
assert rms[82] > 4*rms[80] and rms[112] > 2*rms[111] and rms[-1] < .003
print("PASS",len(take),"frames, AVC/AAC stereo, zero-lag correlation",round(corr,5))
print("dBFS",[(n,round(20*np.log10(float(rms[n])),2)) for n in (54,70,80,82,112,122,134,175)])
print("Biggest moves",list(np.argsort(-motion)[:9]+1),"peak",round(float(abs(decoded).max()),4))
