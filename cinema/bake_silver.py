"""Run with bpy 4.3 from repository root, passing the approved .blend as the last argument."""
import sys
from pathlib import Path
import math,bpy
bpy.ops.wm.open_mainfile(filepath=str(Path(sys.argv[-1]).resolve()),load_ui=False)
s=bpy.context.scene
d=bpy.data.objects
p=d['Negative']
a=d['Aperture carrier']
c=d['Living lens']
lines=[]
for f in sorted(set(range(274,844,3))|{280,289,300,306,312,317,323,365,371,396,417,447,490,540,545,556,575,611,698,712,717,724,731,741,796,827,843}):
 s.frame_set(f)
 row=[f,*p.location,*p.rotation_euler,p.scale.x,*s.camera.matrix_world.translation,*d['Aim'].location,math.radians(d['Focal and roll'].location.y),math.degrees(2*math.atan(36*9/32/s.camera.data.lens)),*a.location,a.scale.x,a.rotation_euler.x,d['Clock drive'].rotation_euler.y,d['Wing spindle'].rotation_euler.y,d['Yoke'].location.z,*c.location,c.scale.x]
 lines.append('    {'+','.join(str(round(x,4)) for x in row)+'},')
 if f in (274,300,323,611,717,741,843):print(lines[-1])

source=Path('src/CaptureStages.luau')
before,rest=source.read_text('utf8').split('local take={',1)
after=rest.split('\n}',1)[1]
source.write_text(before+'local take={\n'+'\n'.join(lines)+'\n}'+after,'utf8')
