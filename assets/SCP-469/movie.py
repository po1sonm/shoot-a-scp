import bpy as b,sys
from mathutils import Vector
from pathlib import Path
P=Path(__file__).parent
sc=b.context.scene
sc.world=b.data.worlds.new("Stage");sc.world.color=(.021,.018,.032)
sc.render.engine='CYCLES';sc.cycles.samples=4;sc.cycles.use_denoising=True
sc.render.resolution_percentage=100
sc.render.resolution_x=sc.render.resolution_y=480
def aim(o):o.rotation_euler=(Vector((0,0,9))-o.location).to_track_quat('-Z','Y').to_euler()
for pos,power,tint in [((-8,-11,23),5000,(1,.89,.83)),((12,-10,11),2100,(.72,.8,1)),((0,8,21),7000,(.77,.84,1))]:
 b.ops.object.light_add(type='AREA',location=pos);o=b.context.object;o.data.energy=power;o.data.size=11;o.data.color=tint;aim(o)
b.ops.object.camera_add();o=b.context.object;sc.camera=o;o.data.type='ORTHO';o.data.ortho_scale=22
rig=b.data.objects['SCP469']
sc.cycles.transparent_max_bounces=160;sc.cycles.samples=3;sc.render.resolution_x=480;sc.render.resolution_y=416
sc.render.image_settings.file_format='FFMPEG';sc.render.ffmpeg.format='MPEG4';sc.render.ffmpeg.codec='H264';sc.render.ffmpeg.constant_rate_factor='HIGH'
sc.render.fps=15;sc.frame_start=1;sc.frame_end=138;sc.render.filepath=str(P/'Flight.mp4')
# Assemble four clips as a single preview.
mix=b.data.actions.new('Preview')
for n,offset in [('Appear',0),('HoverIdle',21),('HoverMove',69),('Disappear',117)]:
 for f in b.data.actions[n].fcurves:
  d=mix.fcurves.find(f.data_path,index=f.array_index)
  if d is None:d=mix.fcurves.new(f.data_path,index=f.array_index)
  for key in f.keyframe_points:
   if key.co.x%2==1:d.keyframe_points.insert(offset+1+(key.co.x-1)/2,key.co.y)
rig.animation_data.action=mix
for fr,x in [(1,-5),(22,0),(68,0),(93,34),(117,7),(138,-4)]:
 o.location=(x,-43,12);aim(o);o.keyframe_insert(data_path='location',frame=fr);o.keyframe_insert(data_path='rotation_euler',frame=fr)
o.data.ortho_scale=26
if 'ends' in sys.argv:
 sc.cycles.samples=2
 sc.render.image_settings.file_format='PNG'
 for i in [7]+[j for j in [*range(1,22),*range(119,139)] if j!=7]:
  sc.frame_set(i)
  sc.render.filepath=str(P.parents[2]/'AngelQA'/('frame%03d.png'%i))
  b.ops.render.render(write_still=True)
else:b.ops.render.render(animation=True)