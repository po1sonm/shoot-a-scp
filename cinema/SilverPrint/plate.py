"""Light a second exposure of the project subject for the actual emulsion."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from proof import *
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
config(s,56);rig=import_pod();rig.scale=(3.55,)*3;rig.rotation_euler.z=math.radians(17)
s.world=bpy.data.worlds.new('Studio');s.world.color=(.24,.39,.61)
for loc,p,c in [((-4,-4,7),595,(1,.72,.44)),((3,3,5),890,(.41,.94,1)),((4,-3,2),96,(.7,.91,1))]:
 bpy.ops.object.light_add(type='AREA',location=loc);l=bpy.context.object;l.data.energy=p;l.data.color=c;l.data.size=4;orient(l,(0,0,1.6))
bpy.ops.object.camera_add(location=(1.61,-5.84,1.64));cam=s.camera=bpy.context.object;cam.data.lens=53;orient(cam,(0,0,1.72))
s.render.resolution_x=s.render.resolution_y=1024
s.render.film_transparent=True
s.render.filepath=str(W/'Isolate.png')
bpy.ops.render.render(write_still=True)
from PIL import Image
import numpy as np
x,y=np.meshgrid(np.linspace(-1,1,1024),np.linspace(-1,1,1024))
k=np.exp(-1.6*(x*x+(y-.32)**2))
star=.5+.5*np.cos(17*np.arctan2(y-.14,x)+.14*np.sin(23*x))
dots=((np.floor(x*68)%2==0)&(np.floor(y*68)%2==0))
a=np.array([9,23,60])+np.array([9,182,180])*(k+.12*star+.033*dots)[:,:,None]
a+=np.array([5,15,28])*np.cos((y+x)*9)[:,:,None]*.31
a*=1-.76*np.exp(-5*x**2-118*(y-.88)**2)[:,:,None]
im=Image.fromarray(np.uint8(a.clip(0,255)));p=Image.open(W/'Isolate.png');im.paste(p,(0,0),p);im.save(W/'Plate.png')
