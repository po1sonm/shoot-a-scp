"""Blender example using the same single-die clock and toss curves as the client."""
import math
import re
from pathlib import Path

src = Path(__file__).resolve().parents[1] / "src"
text = (src / "CaptureTiming.luau").read_text(encoding="utf-8")
clock = {k:float(v) for k,v in re.findall(r"(\w+)\s*=\s*([.0-9]+)\s*,", text.split("poses =")[0])}
poses = [list(map(float,row.split(","))) for row in
         re.findall(r"\{([\s.,\d-]+)\},", text.split("poses =")[1].split("function")[0])]
assert all(len(row)==7 for row in poses)
clock["last"] = clock["firstStop"]
for dest, start, length in [
    ("beam","last","orbit"), ("hit","beam","flight"), ("film","hit","hold"),
    ("transfer","film","collapse"), ("printAt","transfer","develop"), ("reveal","printAt","wobble"), ("finish","reveal","readout"),
]:
    clock[dest] = clock[start]+clock[length]
fps = 24
frames = math.ceil(fps*clock["finish"])


def unit(x):
    return min(1.,max(0.,x))


def smooth(x):
    u = unit(x)
    return u*u*(3-2*u)


def slope(i,k):
    if not 0 < i < len(poses)-1:
        return 0
    a,b,c = poses[i-1:i+2]
    left = (b[k]-a[k])/(b[0]-a[0])
    right = (c[k]-b[k])/(c[0]-b[0])
    return 2*left*right/(left+right) if left*right > 0 else 0


def pose(t):
    for i,(a,b) in enumerate(zip(poses,poses[1:])):
        if t <= b[0]:
            dt = b[0]-a[0]
            u = unit((t-a[0])/dt)
            return [a[k]+(b[k]-a[k])*smooth(u)+dt*u*(1-u)*(
                (1-u)*slope(i,k)-u*slope(i+1,k)) for k in range(1,7)]
    return poses[-1][1:]
