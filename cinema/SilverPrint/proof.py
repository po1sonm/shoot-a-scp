import bpy,sys,os,math,time
from pathlib import Path
from mathutils import Vector
D=Path(__file__).parent.resolve()
W=Path(os.environ.get("SILVER_LAB",D.parents[2]/'PrintLab'))
def config(s,samples=4):
 s.render.engine='CYCLES'
 cp=bpy.context.preferences.addons['cycles'].preferences
 if '--cpu' not in sys.argv:
  devices=cp.get_devices_for_type('OPTIX')
  if any(d.type=='OPTIX' for d in devices):
   cp.compute_device_type='OPTIX'
   for dev in devices:dev.use=(dev.type=='OPTIX')
   s.cycles.device='GPU'
  else:s.cycles.device='CPU'
 else:s.cycles.device='CPU'
 s.render.threads_mode='FIXED';s.render.threads=8
 s.render.use_persistent_data=True;s.cycles.samples=samples;s.cycles.use_denoising=False;s.cycles.use_adaptive_sampling=False
 s.cycles.max_bounces=1;s.cycles.diffuse_bounces=0;s.cycles.glossy_bounces=1;s.cycles.transparent_max_bounces=5
 s.render.resolution_percentage=100
 s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA';s.render.image_settings.compression=8
 s.view_settings.view_transform='Khronos PBR Neutral'
 s.render.use_file_extension=True;s.render.fps=30
 print('device',s.cycles.device)
def import_pod():
 import shutil
 src=D.parents[1]/'assets/SCP-131/Walk/A.fbx'
 tmp=W/'pod.fbx'
 if not tmp.exists():shutil.copyfile(src,tmp)
 bpy.ops.import_scene.fbx(filepath=str(tmp),use_anim=False)
 o=bpy.data.objects['Core'];m=o.data.materials[0]
 for n in m.node_tree.nodes:
  if n.type=='TEX_IMAGE':
   if not n.image.packed_file:n.image.filepath=str(D.parents[1]/'assets/SCP-131/A.png');n.image.pack()
   # Maintain the source palette under the blue fill.
   bs=next(p for p in m.node_tree.nodes if p.type=='BSDF_PRINCIPLED')
   m.node_tree.links.new(n.outputs['Color'],bs.inputs['Emission Color']);bs.inputs['Emission Strength'].default_value=.22
   bs.inputs['Roughness'].default_value=.33
 return bpy.data.objects['EyeA']
def orient(cam,point):
 cam.rotation_euler=(Vector(point)-cam.location).to_track_quat('-Z','Y').to_euler()
if __name__=='__main__':
 bpy.ops.wm.read_factory_settings(use_empty=True)
 s=bpy.context.scene
 config(s,6)
 rig=import_pod();rig.scale=(3,)*3
 s.render.film_transparent=True
 s.world=bpy.data.worlds.new('Studio');s.world.color=(.4,.51,.73)
 for loc,p,c in [((-3,-3,6),520,(1,.84,.64)),((2,2,4),720,(.49,.94,1)),((4,-3,2),105,(.8,.9,1))]:
  bpy.ops.object.light_add(type='AREA',location=loc);l=bpy.context.object;l.data.energy=p;l.data.color=c;l.data.size=3.0;orient(l,(0,0,1.5))
 bpy.ops.object.camera_add(location=(1.9,-6,2.4));cam=s.camera=bpy.context.object;cam.data.lens=40;orient(cam,(0,0,1.5))
 s.render.resolution_x=s.render.resolution_y=480
 for j,theta in enumerate([0,math.pi,math.pi/2,-math.pi/2]):
  rig.rotation_euler.z=theta;s.render.filepath=str(W/f'proofs/plate{j}.png');t=time.time()
  bpy.ops.render.render(write_still=True);print('elapsed',time.time()-t)
