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
for name,pos in zip(['Side','Back','Front'],[(42,0,9),(0,45,9),(0,-45,9)]):
 o.location=pos;aim(o)
 sc.render.filepath=str(P/(sys.argv[-1]+name+'.png'));b.ops.render.render(write_still=True)
 if name=='Quarter' and 'block' in sys.argv: break
