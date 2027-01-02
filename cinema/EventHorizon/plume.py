"""Original plasma veil and smoke wake. Drawn with the Roblox VFX Animation toolkit in bpy."""
import os,sys
from pathlib import Path
import numpy as np
D=Path(__file__).resolve().parent
sys.path.insert(0,str(Path.home()/'.codex/skills/roblox-vfx-animation/scripts'))
import vfx_blender as fx
fx._OUTPUT_DIR=str(D)
def sat(x):return np.clip(x,0,1)
a=fx.tex_noise(512,7,6,104)
b=fx.tex_noise(512,14,5,511)
def veil(t,n):
    x,y=fx.tex_coords(n)
    r=np.hypot(x,y)
    phi=np.arctan2(y,x)+.84*(1-r)+t*1.6
    u=.5+r*np.cos(phi)*.52;v=.5+r*np.sin(phi)*.52
    edge=fx.tex_sample(a,u+t*.21,v-.13*t)
    wisps=fx.tex_sample(b,u*.69-.31*t,v*.88+.32*t)
    w=r+.41*(edge-.5)+.19*(wisps-.5)
    gate=sat((.99-r)*8)*sat((.44+.4*t-w)*10)*sat((w+.25-.76*t)*5)
    heat=1.17-1.42*t+(wisps-.45)*1.74+.63*(edge-.5)+.12*x
    alpha=gate*sat(heat+.63)*sat((1-t)*4)*sat((t+.03)*14)
    rgb=np.stack([np.interp(heat,[-.6,-.13,.25,.5,.75,1,1.3],h) for h in (
        [.065,.18,.32,.49,.93,1,1],[.05,.14,.21,.23,.33,.79,.99],[.15,.42,.71,.86,.48,.52,.9])],axis=-1)
    return np.dstack((rgb,alpha))
fx.draw_flipbook("Quasar",veil,grid=8,mode="alpha",fps=48,padding=3)
