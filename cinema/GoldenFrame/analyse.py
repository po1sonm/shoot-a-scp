"""Only read frames locally. No reference pixels are included in the repository."""
import numpy as np,sys,json
from pathlib import Path
import imageio_ffmpeg as ff
def analyse(name):
    seq=ff.read_frames(str(name),output_params=["-vf","scale=144:144"],pix_fmt="rgb24")
    head=next(seq)
    data=[]
    last=None
    for i,buf in enumerate(seq):
        rgb=np.frombuffer(buf,np.uint8).reshape((144,144,3)).astype(np.float32)
        y=rgb@[.2126,.7152,.0722]
        data.append([i,round(i/head['fps'],4),round(y.mean(),1),round((y>221).mean()*100,1),round(float(abs(rgb-last).mean()),1) if last is not None else 0])
        last=rgb
    def peaks(k):
        a=[]
        for f in sorted(data,key=lambda d:-d[k]):
            if all(abs(f[0]-x)>5 for x in a):a.append(f[0])
            if len(a)==4:break
        return a
    print(Path(name).name,len(data),head["fps"],'white',peaks(3),'change',peaks(4))
    return data
if __name__=="__main__":
    output=Path(sys.argv[1])
    output.write_text(json.dumps({Path(n).name:analyse(n) for n in sys.argv[2:]}))
