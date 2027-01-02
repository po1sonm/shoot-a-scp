"""Film plates from production FBX or Catalog/Models primitive equivalents.
Only the transparent RGBA negative is packed. The game's emulsion supplies the ground."""
import bpy, math, os, sys, re
from pathlib import Path
from mathutils import Vector
D=Path(__file__).resolve().parent
R=D.parents[1]
W=Path(os.getenv("EXPOSURE_LAB",D.parents[2]/"ContinuityLab"))
W.mkdir(exist_ok=True)
spec={4:'999',5:'2295',6:'049',11:'682',13:'096'}
colors=re.findall(r'"([A-F0-9]{6})"',(R/'src/Catalog.luau').read_text('utf8').split('colors={')[1].split('}')[0])
def cast(k):
    code=spec[k]
    p=R/'assets'/('SCP-'+code)/('SCP-'+code+'.fbx')
    bpy.ops.import_scene.fbx(filepath=str(p),use_anim=False)
    ob=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    for slot in ob.material_slots:
        m=slot.material
        for x in m.node_tree.nodes:
            if x.type=='TEX_IMAGE':
                if not x.image.has_data:
                    path=next(p.parent.glob('*'+x.image.name.split('.')[0]+'*.png'),None)
                    if path:x.image=bpy.data.images.load(str(path))
                assert x.image.size[0], x.image.name
                x.interpolation='Closest'
            if x.type=='BSDF_PRINCIPLED':
                x.inputs['Roughness'].default_value=.46
    return ob
def model(i):
    k=(i-1)%8+1
    c=colors[i-1]
    h=(2.4,2.1,2.65,3.1,2,2.75,2.55,3)[k-1]
    w=(2.5,3.4,2.65,2,3.2,2.4,3.1,2.8)[k-1]
    def block(x,z,y,a,b,d,color,bank=0,ball=False):
        if ball:bpy.ops.mesh.primitive_uv_sphere_add(radius=.5,segments=32,ring_count=16)
        else:bpy.ops.mesh.primitive_cube_add(size=1)
        o=bpy.context.object;o.dimensions=(a,d,b);o.location=(x,y,z)
        bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        if not ball:
            bev=o.modifiers.new('Cast rim','BEVEL');bev.width=min(.055,b*.12);bev.segments=3;bev.harden_normals=True
        else:bpy.ops.object.shade_smooth()
        o.rotation_euler.y=bank
        m=bpy.data.materials.get(color) or bpy.data.materials.new(color)
        m.use_nodes=True
        sh=m.node_tree.nodes['Principled BSDF']
        sh.inputs['Base Color'].default_value=[(v/255)**2.2 for v in bytes.fromhex(color)]+[1]
        sh.inputs['Roughness'].default_value=.34
        o.data.materials.append(m)
    block(0,0,0,w,h,2.25,c,0,k in (2,5))
    for a in [-1,1]:
        block(a*.72,-h/2,0,.74,.58,1.4,"312A54")
        block(a*.46,.09,-1.1,.91,.85,.25,"231939")
        block(a*.46,.12,-1.24,.3,.46,.09,"E6FEFF")
        if k%2:block(a*w*.32,h/2+.26,0,.52,.95,.55,c if k==1 else "FFF3AA",a*.28)
        if k>=5:block(a*(w/2+.27),.1,0,.67,1.55,1.32,c,a*.52)
    if k%3==0 or k==8:
        block(0,h/2+.5,0,.24,1,.26,"33304C")
        block(0,h/2+1,0,.74,.74,.74,"FFDD35")
def photo(i):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    if i in spec:cast(i)
    else:model(i)
    bpy.context.view_layer.update()
    coords=[o.matrix_world@v.co for o in s.objects if o.type=='MESH' for v in o.data.vertices]
    v=Vector(({11:1.44,5:.31,4:.26,13:.33}.get(i,.39),-1,.31 if i==11 else .16))
    r=(-v).to_track_quat('-Z','Y')
    coords=[r.inverted()@p for p in coords]
    lo,hi=[Vector(fn(c) for c in zip(*coords)) for fn in [min,max]]
    span=max(hi.x-lo.x,hi.y-lo.y)*1.12
    center=r@((lo+hi)*.5)
    bpy.ops.object.camera_add(location=center+v.normalized()*span*4)
    cam=s.camera=bpy.context.object
    cam.rotation_euler=r.to_euler()
    cam.data.type='ORTHO';cam.data.ortho_scale=span
    for offset,color,size,strength in [((-1,-1.6,1.6),(1,.89,.75),1.65,78),((1,-.75,.6),(.58,.84,1),1.1,26),((.16,.85,.95),(.66,.83,1),.56,89)]:
        vec=Vector(offset)*span
        bpy.ops.object.light_add(type='AREA',location=center+vec)
        o=bpy.context.object;o.rotation_euler=(-vec).to_track_quat('-Z','Y').to_euler()
        o.data.energy=span**2*strength;o.data.color=color;o.data.size=size*span
    s.world=bpy.data.worlds.new('Softbox')
    s.world.color=(.265,.28,.36)
    s.render.engine='CYCLES'
    cp=bpy.context.preferences.addons['cycles'].preferences
    if any(d.type=='OPTIX' for d in cp.get_devices_for_type('OPTIX')):
        cp.compute_device_type='OPTIX';s.cycles.device='GPU'
    s.cycles.samples=12;s.cycles.use_denoising=True;s.cycles.max_bounces=2
    s.render.film_transparent=True;s.view_settings.view_transform='Khronos PBR Neutral'
    s.render.resolution_x=s.render.resolution_y=224;s.render.resolution_percentage=100
    s.render.image_settings.color_mode='RGBA';s.render.image_settings.file_format='PNG'
    s.render.filepath=str(W/f'plate{i:02}.png')
    bpy.ops.render.render(write_still=True)
if __name__=='__main__':
    for i in ([int(n) for n in sys.argv[1:]] or list(spec)+[j for j in range(1,17) if j not in spec]):photo(i)
