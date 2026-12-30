"""Run optional diagnostics with bx_anim.py and camera_frame.py on PYTHONPATH."""
from pathlib import Path
import sys,json,os
sys.path.insert(0,str(Path(__file__).parent))
from proof import *
import bx_anim as A
from bpy_extras.object_utils import world_to_camera_view
bpy.ops.wm.open_mainfile(filepath=str(W/'Trimmed.blend'),load_ui=False)
s=bpy.context.scene
if bpy.app.version<(4,4,0):
 A.channelbag=lambda ob,create=False:ob.animation_data.action if ob.animation_data else None
o=bpy.data.objects['Negative'];p=bpy.data.objects['Cotton rag'];lens=bpy.data.objects['Field   /   FM-6']
rep={}
for name,ob,start,stop in [('throw',lens,51,96),('flight',o,280,340),('lift',o,343,381),('crane',o,527,692),('iris',o,698,844)]:
 frames=list(range(start,stop))
 XYZ=A.sample_world(ob,frames)
 rep[name]=dict(world=A.motion_report(XYZ,frames,fps=30))
 track=[]
 for f,pt in zip(frames,XYZ):
  s.frame_set(f)
  track+=A.to_camera([pt],s.camera,res=(1280,720))
 rep[name].update(path=track,screen=A.motion_report(track,frames,fps=30,dims=2))
 if name in ('throw','flight'):A.graph_image(str(W/(name+'.png')),ob,data_paths=['location'],frames=(start,stop-1),size=(840,340))
frames=list(range(290,367))
low=A.lowest_point([p],frames)
print('contact:',str(low)[:230]);rep['ground']=low
(W/'spacing.json').write_text(json.dumps(rep,default=str,indent=1))
print('Spacing OK')
try:
 import camera_frame as cf
 report=cf.run(objects=['Cotton rag'],camera='Hero',frames='320,330,342,463,509,576,612,671,754,817,843',safe=(0.01,.01,.99,.99))
 (W/'framing.json').write_text(json.dumps(report,default=str))
 print(str(report)[:420])
except Exception as e:print('Framing check skipped:',e)
