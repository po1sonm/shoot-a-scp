"""Original billowing ignition plate. Drawn with the Roblox VFX Animation toolkit in bpy."""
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
def flame(t,n):
    x,y=fx.tex_coords(n)
    X,Y=fx.tex_warp(x,y,.23,5,75,t*.36)
    u=X*.62+.4+t*.074;v=Y*.61+.59-t*.285
    boil=fx.tex_sample(a,u,v)
    curl=fx.tex_sample(b,u*.8+.29*boil,v+.26*boil)
    # Overlapping cauliflower lobes. Buoyancy accelerates the cap and tears the skirt.
    edge=np.full_like(x,20.)
    for j in range(13):
        theta=2*np.pi*j/13+.29*t
        r=(.22+.165*np.cos(j*2.7)**2)*(.54+.5*t)
        px=r*np.cos(theta)
        py=r*np.sin(theta)-.115+.28*t
        dist=np.hypot(X-px,Y-py)-(.23+.085*np.sin(j*1.9)+.088*np.sin(t*np.pi))
        edge=np.minimum(edge,dist)
    edge=np.minimum(edge,np.hypot(X,Y+.12-.26*t)-.43)
    q=edge-.43*(boil-.5)-.28*(curl-.5)
    alpha=sat(.55-q*17)*sat((.97-np.hypot(x,y))*8)*sat(2.1-t*2+2*(boil-.5))
    heat=1.48-1.56*t+.87*(curl-.5)+1.62*(boil-.5)-.37*y-.95*np.abs(q+.13)
    # Gold-white cavities, burnt orange limb and shaded purple soot.
    rgb=np.stack([np.interp(heat,[-.5,.04,.32,.55,.72,.95,1.22],ch) for ch in (
        [.08,.17,.48,.99,1,1,1],[.05,.10,.12,.32,.62,.92,1],[.12,.17,.09,.04,.025,.24,.89])],axis=-1)
    return np.dstack((rgb,alpha))
fx.draw_flipbook("Crucible",flame,grid=8,mode="alpha",fps=40,padding=3)
