import bpy,math,json
from pathlib import Path
from mathutils import Vector
from math import sin,cos,atan2,hypot
root=Path(__file__).parent
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
assets=bpy.data.collections.new("ASSET");sc.collection.children.link(assets)
palette=dict(White="d8e6ff",Cast="4b4d52",Block="45474c",Grout="23252a",Steel="34373c",Rail="61646a",Iron="26282e",Pit="111319",Gold="d8a52a",Amber="ffb652",Shutter="53555b",Slab="45474c",Band="17191e")
materials={}
for n,h in palette.items():
    m=bpy.data.materials.new(n);m.use_nodes=True
    c=[(int(h[i:i+2],16)/255)**2.2 for i in (0,2,4)]+[1]
    m.diffuse_color=c
    bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=c;bs.inputs['Roughness'].default_value=.79
    if n in ('Amber','White'):bs.inputs['Emission Color'].default_value=c;bs.inputs['Emission Strength'].default_value=2
    materials[n]=m
modules={}
def begin(name,offset):
    global mod,rows
    mod=bpy.data.collections.new(name);assets.children.link(mod)
    mod['offset']=offset;rows=[];modules[name]=rows
def part(n,m,x,y,z,w,d,h,a=0,pipe=False):
    # The same local axes and full sizes are exported to Studio without scaling a source mesh.
    if pipe:bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=w/2,depth=d,rotation=(math.pi/2,0,0))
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
begin('Transition',(0,0,0))
# Local X points towards Sector 02. Y=0 is the clear collision line.
part('Spine','Iron',1.48,.76,19.8,6.32,1.52,39.6)
part('Socket','Block',1.48,.62,1.19,6.42,2.14,2.38)
part('Bevel','Rail',1.48,.62,2.45,6.34,1.98,.14)
part('Shoulder','Steel',1.48,.62,2.63,6.26,1.8,.22)
part('Coping','Steel',1.48,.18,40.28,6.38,1.04,1.36)
part('Face','Steel',-.38,-.105,21.14,2.18,.21,36.8)
for x in [-1.56,.81,4.49]:
    part('Stile','Steel',x,-.15,21.17,.23,.38,36.86)
    part('Land','Rail',x,-.355,21.17,.09,.03,36.86)
def bolt(x,z,y=-.337):
    part('Stud','Rail',x,y,z,.177,.088,.177,0,True)
    part('Slot','Iron',x,y-.05,z,.104,.022,.028,.56)
for z in [3.58,38.75]:
    part('EndPlate','Iron',-.38,-.25,z,2.05,.08,1.5)
    for x in [-1.08,.32]:bolt(x,z)
part('SocketLight','Pit',-.38,-.26,12.12,2.1,.1,.76)
part('Diffuser','White',-.38,-.346,12.12,1.98,.072,.46)
part('Well','Pit',2.65,-.018,22.98,3.44,.036,33.2)
part('Pedestal','Cast',2.65,-.17,4.63,3.43,.34,3.78)
part('StripeBed','Iron',2.65,-.36,5.04,3.39,.04,1.17)
part('Stripe','Gold',2.65,-.397,5.04,3.32,.034,.94)
for i in range(4):
    z=10.4+7.82*i
    for s in [-1,1]:brace('Brace','Rail',2.65,-.17+s*.064,z,3.22,s*7.42,.116,.255)
    bolt(2.65,z,-.33)
    part('Gusset','Steel',2.65,-.18,z+3.89,3.44,.25,.5)
    for x in [1.32,3.98]:bolt(x,z+3.89,-.35)
part('Hood','Iron',2.65,-.21,38.55,3,.42,1.14)
part('Beacon','Amber',2.65,-.433,38.43,2.44,.026,.55)
(root/'joint.json').write_text(json.dumps(dict(colors=palette,parts=rows),indent=1))
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        from mathutils import Euler
        area.spaces.active.region_3d.view_location=(1.48,0,20)
        area.spaces.active.region_3d.view_distance=64
        area.spaces.active.region_3d.view_rotation=Euler((1.43,0,.4)).to_quaternion()
        area.spaces.active.shading.color_type='MATERIAL'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'Transition.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/'Transition.glb'),export_apply=True,export_animations=False)
