"""Blender 4.5: authored bay, truss, utility run, service gate and roll-up door.
Axes: X follows the wall. Y is recess from the 48-stud line. Z is height."""
import bpy,math,json
from pathlib import Path
from mathutils import Vector
from math import sin,cos,atan2,hypot
root=Path(__file__).parent
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
assets=bpy.data.collections.new("ASSET");sc.collection.children.link(assets)
palette=dict(Cast="4b4d52",Block="45474c",Grout="23252a",Steel="34373c",Rail="61646a",Iron="26282e",Pit="111319",Gold="d8a52a",Amber="ffb652",Shutter="53555b",Slab="45474c",Band="17191e")
materials={}
for n,h in palette.items():
    m=bpy.data.materials.new(n);m.use_nodes=True
    c=[(int(h[i:i+2],16)/255)**2.2 for i in (0,2,4)]+[1]
    m.diffuse_color=c
    bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=c;bs.inputs['Roughness'].default_value=.79
    if n=='Amber':bs.inputs['Emission Color'].default_value=c;bs.inputs['Emission Strength'].default_value=2
    materials[n]=m
modules={}
def begin(name,offset):
    global mod,rows
    mod=bpy.data.collections.new(name);assets.children.link(mod)
    mod['offset']=offset;rows=[];modules[name]=rows
def part(n,m,x,y,z,w,d,h,a=0,pipe=False):
    # The same local axes and full sizes are exported to Studio without scaling a source mesh.
    if pipe:bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=d/2,depth=w,rotation=(0,math.pi/2,0))
    else:bpy.ops.mesh.primitive_cube_add(size=1)
    o=bpy.context.object;o.name=n
    if not pipe:o.scale=(w,d,h)
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    for col in list(o.users_collection):col.objects.unlink(o)
    mod.objects.link(o)
    o.location=Vector((x,y,z))+Vector(mod['offset']);o.rotation_euler.y=-a
    o.data.materials.append(materials[m])
    uv=o.data.uv_layers.active
    for p in o.data.polygons:
        axis=max(range(3),key=lambda i:abs(p.normal[i]))
        for l in p.loop_indices:
            v=o.data.vertices[o.data.loops[l].vertex_index].co
            uv.data[l].uv=(v[(axis+1)%3]/8,v[(axis+2)%3]/8)
    if not pipe and min(w,d,h)>.15:
        b=o.modifiers.new('Edge break','BEVEL');b.width=min(.045,min(w,d,h)*.08);b.segments=1
    rows.append([n,m,x,y,z,w,d,h,a,pipe])
def brace(n,m,x,y,z,dx,dz,d,t):
    part(n,m,x,y,z,hypot(dx,dz),d,t,atan2(dz,dx))
begin('Bay',(0,0,0))
part('Substrate','Grout',0,4.76,20.48,54,1.52,40.96)
for s in (-1,1):part('Sill','Steel',s*16.375,1.91,.23,21.25,3.82,.46)
part('Threshold','Iron',0,1.93,.0175,11.5,3.86,.035)
part('Crown','Block',0,2.38,40.08,54,3.24,1.76)
part('Drip','Steel',0,.69,39.31,54,.14,.22)
for k in [-1,1]:
    part('Cheek','Block',k*16.375,3.67,6.75,21.25,.66,13.5)
    for i in range(3):
        part('Formwork','Cast',k*(5.75+(i+.5)*21.25/3),3.29,7,21.25/3-.055,.1,12.95)
part('Lintel','Block',0,3.68,26.35,54,.64,25.7)
for i in range(6):
    for j in range(2):
        part('Panel','Cast' if (i+j)%3 else 'Block',i*9-22.5,3.3,19.925+j*12.85,8.94,.12,12.79)
for i,(z,r) in enumerate([(18.2,.30),(19.11,.40),(20.12,.36)]):
    part('Conduit','Steel' if i!=1 else 'Rail',0,2.56,z,54,r*2,r*2,pipe=True)
    for x in [-22,-7.7,7.7,22]:
        part('Coupling','Iron',x,2.56,z,.36,r*2+.15,r*2+.15,pipe=True)
for x in [-22,-7.7,7.7,22]:
    part('Saddle','Iron',x,3.08,19.15,.42,.3,3.25)
part('Cable','Iron',0,2.2,17.56,54,.27,.25)
part('Walkway','Steel',0,1.86,31.25,54,2.76,.62)
part('Fascia','Rail',0,.38,31.34,54,.2,.39)
for z in [32.78,34.38]:
    for x,w in [(-21.22,11.56),(0,23.12),(21.22,11.56)]:part('Guardrail','Gold',x,.55,z,w,.13,.14)
for x in [-25,-20,-15.65,-11.35,-5.7,0,5.7,11.35,15.65,20,25]:part('Upright','Gold',x,.55,32.96,.14,.14,2.8)
for x in [-21,0,21]:
    part('Ballast','Iron',x,1.72,30.52,3.72,1.51,.84)
    part('Lamp','Amber',x,1.59,29.99,3.04,1.06,.22)
begin('Truss',(32,0,0))
part('Footing','Block',0,1.7,3.16,4.38,3.0,6.32)
part('Skirt','Steel',0,.14,3.71,4.41,.12,1.04)
part('Marker','Gold',0,.04,3.71,4.24,.08,.66)
part('Web','Iron',0,1.73,23.06,3.62,1.8,33.48)
for s in (-1,1):
    part('Flange','Steel',s*1.73,.46,23.06,.43,.84,33.48)
    part('Lip','Rail',s*1.74,.092,23.06,.16,.13,33.48)
for j in range(6):
    z=6.32+(j+.5)*5.58
    for s in (-1,1):brace('Cross','Rail',0,.46+.15*s,z,3.15,s*5.27,.23,.26)
    part('Tie','Steel',0,.5,z+2.67,3.26,.59,.22)
part('Head','Block',0,1.56,40.78,4.3,3.12,1.96)
begin('Frame',(45,0,0))
part('Recess','Pit',0,3.993,6.75,11.50,.014,13.5)
for s in (-1,1):
    part('Jamb','Iron',6.36*s,2.6,7.28,1.22,1.28,14.56)
    part('Guide','Rail',5.93*s,1.86,6.75,.28,.2,13.5)
    part('Shield','Steel',6.58*s,1.84,6.75,.67,.24,13.5)
part('Headrail','Steel',0,2.45,14.35,14.2,1.58,1.7)
part('Rebate','Iron',0,1.58,13.72,13.58,.16,.27)
part('IndicatorCase','Iron',0,2.58,15.92,3.22,.93,1.21)
part('Indicator','Amber',0,2.05,15.92,2.63,.19,.68)
begin('Shutter',(45,0,0))
part('Curtain','Iron',0,3.8,6.78,11.76,.21,13.48)
for j in range(11):
    part('Slat','Shutter',0,3.59,2.03+j*1.042,11.69,.2,.979)
    part('Fold','Steel',0,3.45,1.65+j*1.042,11.65,.08,.105)
part('Kick','Band',0,3.56,.8,11.7,.27,1.40)
for j in range(9):brace('Chevron','Gold',-4.96+j*1.24,3.385,.81,.62,1.0,.08,.56)
part('Seal','Iron',0,3.4,.12,11.66,.25,.16)
begin('Service',(64,0,0))
for s in (-1,1):
    part('Leaf','Iron',s*2.88,3.65,8.15,5.72,.45,10.66)
    part('Press','Steel',s*2.91,3.37,8.15,5.39,.11,10.26)
begin('KickPlate',(64,0,0))
part('Shoe','Steel',0,3.7,1.42,7.26,.39,2.76)
part('Flange','Iron',0,3.46,.36,7.26,.09,.43)
part('Trim','Rail',0,3.46,2.47,7.26,.09,.1)
begin('Apron',(0,18,0))
part('Bed','Grout',0,0,-.038,16,18,.02)
part('Slab','Slab',0,0,-.015,15.948,17.948,.03)
(root/'modules.json').write_text(json.dumps(dict(colors=palette,modules=modules),indent=1))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'SectorTwo.blend'),compress=True)
for key in ['SectorTwo','Garage']:
    bpy.ops.object.select_all(action='DESELECT')
    for o in assets.all_objects:
        if key=='SectorTwo' or o.users_collection[0].name in ('Frame','Shutter'):o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(root/(key+'.glb')),use_selection=True,export_apply=True,export_animations=False)
