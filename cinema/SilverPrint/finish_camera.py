"""Non-destructive trims after projected bounds and a shot-camera review."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from proof import *
from mathutils import Euler, Matrix
bpy.ops.wm.open_mainfile(filepath=str(W/'SilverPrint.blend'),load_ui=False)
sc=bpy.context.scene;cam=sc.camera
sc.render.fps=30;sc.render.fps_base=1.0
def ease(a,b,x):
 x=max(0,min(1,(x-a)/(b-a)));return x*x*(3-2*x)
def window(a,b,c,d,f):return ease(a,b,f)*(1-ease(c,d,f))
fc=next(k for k in cam.data.animation_data.action.fcurves if k.data_path=='lens')
for k in fc.keyframe_points:
 f=k.co.x
 k.co.y*=1-.107*window(565,590,684,705,f)-.061*window(725,742,843,866,f)
fc.update()
# Give the sensor a quieter opening, prepare the read of the photograph.
for name in ['SCP-131  /  A','S I L V E R    •    0 1']:
 o=bpy.data.objects.get(name)
 if o: o.data.offset=.0026 if '131' in name else .001
# Keep label legible while the travelling light rolls across the metal.
for o in bpy.data.objects:
 if o.type=='FONT':o.visible_shadow=False
 if o.name.startswith('Column'):
  x=o.location.x
  o.location.x=x*1.17
for o in bpy.data.objects:
 if o.name.startswith('Shutter streak'):
  o.scale.x=1.38
# Stage the distant machine as a canopy, and keep two planes of separation in the night.
o=bpy.data.objects['Aperture carrier']
for fc in o.animation_data.action.fcurves:
 for k in fc.keyframe_points:
  f=k.co.x
  if fc.data_path=='scale':
   k.co.y*=1+.24*window(715,735,786,823,f)
  if fc.data_path=='location' and fc.array_index==2:
   k.co.y+=3*window(715,735,786,823,f)
 fc.update()
for i in [-1,1]:
 ld=bpy.data.lights.new('Polar edge','AREA');ld.color=(.57,.14,1.) if i<0 else (.04,.83,1.);ld.size=8
 l=bpy.data.objects.new('Polar edge',ld);sc.collection.objects.link(l)
 l.location=(14*i,1,23);orient(l,(0,13,17))
 for f,v in [(543,0),(579,5900),(670,9400),(715,0),(744,11300),(795,8100),(836,0)]:
  ld.energy=v;ld.keyframe_insert('energy',frame=f)
# Break up a uniform inversion. An optical wipe brings back the iris before the corners.
m=bpy.data.materials['Gelatin / solarisation'];n=m.node_tree
sep=next(x for x in n.nodes if x.type=='SEPXYZ');inv=next(x for x in n.nodes if x.type=='INVERT')
def mathnode(op,a,b):
 x=n.nodes.new('ShaderNodeMath');x.operation=op
 for k,q in enumerate([a,b]):
  if type(q)==float:x.inputs[k].default_value=q
  else:n.links.new(q,x.inputs[k])
 return x.outputs[0]
x=mathnode('SUBTRACT',sep.outputs['X'],.49);z=mathnode('SUBTRACT',sep.outputs['Z'],.456)
d=mathnode('ADD',mathnode('MULTIPLY',x,x),mathnode('MULTIPLY',z,z))
threshold=n.nodes.new('ShaderNodeValue');threshold.name='Latent image'
for f,val in [(265,.8),(280,.74),(284,-.054),(303,-.054),(306,-.015),(311,.132),(316,.43),(319,.65)]:
 threshold.outputs[0].default_value=val;threshold.outputs[0].keyframe_insert('default_value',frame=f)
k=mathnode('MULTIPLY',mathnode('SUBTRACT',d,threshold.outputs[0]),32.0)
k.node.use_clamp=True
n.links.new(k,inv.inputs[0])
# Retain the actual audio in the playback scene. The FFmpeg master carries the same PCM edit.
snd=D/'SilverPrint.wav'
if snd.exists():
 ed=sc.sequence_editor_create()
 strip=ed.sequences.new_sound('Exposure | stereo',str(snd),1,0)
 strip.sound.pack()
sc.render.use_sequencer=False
sc.sync_mode='AUDIO_SYNC'
sc.frame_set(580)
bpy.context.preferences.filepaths.save_version=0
sc.render.resolution_x=1280;sc.render.resolution_y=720;sc.cycles.samples=7
bpy.ops.wm.save_as_mainfile(filepath=str(W/'Trimmed.blend'),compress=True)
