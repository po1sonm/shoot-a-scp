import bpy,math
from mathutils import Vector
from pathlib import Path
s=bpy.context.scene
s.world=bpy.data.worlds.new("Studio")
s.world.color=(.07,.075,.09)
def aim(o):o.rotation_euler=(Vector((0,0,5.3))-o.location).to_track_quat('-Z','Y').to_euler()
for xyz,e in [((-6,-9,13),1100),((9,3,14),1400),((5,-8,6),410)]:
 bpy.ops.object.light_add(type='AREA',location=xyz)
 o=bpy.context.object;o.data.energy=e;o.data.size=6;aim(o)
bpy.ops.object.camera_add()
s.camera=bpy.context.object
s.camera.data.lens=61
s.render.engine='CYCLES'
s.cycles.samples=4
s.render.resolution_percentage=100
b='blockout' in bpy.data.filepath
s.render.resolution_x=340 if b else 780
s.render.resolution_y=410 if b else 960
for name,pos in [('angle',(9,-21,8)),('game',(-12,-27,14)),('front',(0,-23,6)),('side',(22,-5,9))]:
 s.camera.location=pos;aim(s.camera)
 s.render.filepath=str(Path(bpy.data.filepath).parent/('early' if b else 'preview')/(name+'.png'))
 bpy.ops.render.render(write_still=True)
 if b and name=='game':break
