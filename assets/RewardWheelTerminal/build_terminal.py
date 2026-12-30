"""Original Foundation terminal. Blender X right, -Y front, Z up. Units: studs."""
import json
import math
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parent
CENTER = (0, -.46, 6.93)
ATLAS_SIZE = (2048, 1024)
ATLAS = {
    'plaque': (20, 468, 1002, 666),
    'status': (20, 724, 491, 858),
    'hub': (534, 710, 777, 953),
    'hazard': (899, 706, 1019, 829),
    'service': (12, 892, 499, 1011),
}
for i, key in enumerate(('graphite','shell','edge','void','steel','blue','brass','slate')):
    x = 1088+i%4*224
    y = 520+i//4*224
    ATLAS[key] = (x+45,y+45,x+145,y+145)
for i in range(8):
    x, y = i%4*256, i//4*216
    ATLAS[f'sector{i}'] = (x+4,y+4,x+252,y+212)

def material(name, color, roughness=.48, metal=.15):
    result = bpy.data.materials.new(name)
    result.diffuse_color = (*color, 1)
    result.use_nodes = True
    bsdf = result.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = (*color,1)
    bsdf.inputs['Roughness'].default_value = roughness
    bsdf.inputs['Metallic'].default_value = metal
    return result

def palette():
    atlas = material('Foundation Atlas', (.17,.23,.27), .45, .34)
    bsdf = atlas.node_tree.nodes.get('Principled BSDF')
    tex = atlas.node_tree.nodes.new('ShaderNodeTexImage')
    tex.image = bpy.data.images.load(str(ROOT/'textures/RewardWheel_Atlas.png'))
    tex.image.pack()
    atlas.node_tree.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    lights = material('Telemetry Teal', (.075,.68,.59), .31, .06)
    bsdf = lights.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Emission Color'].default_value = (.085,.75,.63,1)
    bsdf.inputs['Emission Strength'].default_value = .72
    for frame, strength in ((1,.54),(73,.82),(145,.54)):
        bsdf.inputs['Emission Strength'].default_value = strength
        bsdf.inputs['Emission Strength'].keyframe_insert('default_value', frame=frame)
    return atlas, lights

class Mesh:
    def __init__(self):
        self.vertices = []
        self.faces = []
        self.tiles = []
        self.cards = {}

    def add(self, vertices, faces, tile):
        offset = len(self.vertices)
        self.vertices.extend(vertices)
        self.faces.extend(tuple(offset + i for i in face) for face in faces)
        self.tiles.extend([tile] * len(faces))

    def prism(self, profile, front, back, tile):
        n = len(profile)
        vertices = [(x,y,z) for y in (front,back) for x,z in profile]
        faces = [tuple(range(n)),tuple(reversed(range(n,2*n)))]
        faces.extend((i,n+i,n+(i+1)%n,(i+1)%n) for i in range(n))
        self.add(vertices, faces, tile)

    def panel(self, x, y, z, w, h, depth, cut, tile, angle=0):
        u,v=w/2,h/2
        corners=[(-u+cut,-v),(u-cut,-v),(u,-v+cut),(u,v-cut),
                 (u-cut,v),(-u+cut,v),(-u,v-cut),(-u,-v+cut)]
        s,c=math.sin(angle),math.cos(angle)
        profile=[(x+a*c+b*s,z-a*s+b*c) for a,b in corners]
        self.prism(profile,y-depth/2,y+depth/2,tile)

    def foot(self, width, depth, rings, tile):
        corners = [(-1,-1),(1,-1),(1,1),(-1,1)]
        vertices = []
        for z, inset in rings:
            w,d = width/2-inset,depth/2-inset
            q=.30
            vertices.extend([(-w+q,-d,z),(w-q,-d,z),(w,-d+q,z),(w,d-q,z),
                             (w-q,d,z),(-w+q,d,z),(-w,d-q,z),(-w,-d+q,z)])
        faces = [tuple(reversed(range(8))),tuple(range(len(vertices)-8,len(vertices)))]
        for row in range(len(rings)-1):
            a=8*row
            faces += [(a+i,a+(i+1)%8,a+8+(i+1)%8,a+8+i) for i in range(8)]
        self.add(vertices,faces,tile)

    def annulus(self, x, y, z, inner, outer, depth, tile, start=0, sweep=math.tau, n=48):
        closed = abs(sweep-math.tau)<1e-8
        count = n if closed else n+1
        verts = []
        for i in range(count):
            a=start+sweep*i/n
            verts.extend((x+r*math.sin(a), y+dy, z+r*math.cos(a))
                         for r,dy in ((inner,-depth/2),(outer,-depth/2),
                                      (outer,depth/2),(inner,depth/2)))
        faces = []
        for i in range(n):
            j=4*((i+1)%count)
            k=4*i
            faces.extend((k+t,j+t,j+(t+1)%4,k+(t+1)%4) for t in range(4))
        if not closed:
            faces += [(0,1,2,3),tuple(reversed(range(4*n,4*n+4)))]
        self.add(verts,faces,tile)

    def disk(self, x, y, z, radius, depth, tile, n=48):
        self.prism([(x+radius*math.cos(i*math.tau/n),z+radius*math.sin(i*math.tau/n))
                    for i in range(n)], y-depth/2, y+depth/2,tile)

    def cable(self, coords, radius, tile, sides=8):
        pts = [Vector(co) for co in coords]
        verts = []
        for i,p in enumerate(pts):
            direction=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
            a=direction.cross(Vector((1,0,0))).normalized()
            b=direction.cross(a).normalized()
            for k in range(sides):
                angle=math.tau*k/sides
                verts.append(tuple(p+radius*(a*math.cos(angle)+b*math.sin(angle))))
        faces=[tuple(reversed(range(sides))),tuple(range(len(verts)-sides,len(verts)))]
        for row in range(len(pts)-1):
            a=row*sides
            faces.extend((a+k,a+(k+1)%sides,a+sides+(k+1)%sides,a+sides+k) for k in range(sides))
        self.add(verts,faces,tile)

    def card(self,x,y,z,width,height,tile, reverse=False):
        a,b=width/2,height/2
        corners=[(x-a,y,z-b),(x+a,y,z-b),(x+a,y,z+b),(x-a,y,z+b)]
        if reverse:
            corners = [corners[1],corners[0],corners[3],corners[2]]
        self.cards[len(self.faces)] = len(self.vertices)
        self.add(corners,[(0,1,2,3)],tile)

    def object(self, name, collection, parent, pivot, mat):
        mesh = bpy.data.meshes.new(name+'Geometry')
        mesh.from_pydata([tuple(a-b for a,b in zip(v,pivot)) for v in self.vertices], [], self.faces)
        mesh.update()
        mesh.materials.append(mat)
        uv = mesh.uv_layers.new(name='Atlas')
        for face,tile in zip(mesh.polygons,self.tiles):
            rect=ATLAS[tile] if tile else (0,0,1024,1024)
            x0,y0,x1,y1=rect
            for index in face.loop_indices:
                if face.index in self.cards:
                    corner=mesh.loops[index].vertex_index-self.cards[face.index]
                    x = (x0,x1,x1,x0)[corner]
                    y = (y1,y1,y0,y0)[corner]
                else:
                    v=mesh.vertices[mesh.loops[index].vertex_index].co
                    # Repeated, padded trim cells on structural pieces.
                    x=x0+(x1-x0)*(.15+.7*((v.x+7.5)/15))
                    y=y0+(y1-y0)*(.15+.7*((v.z+7.5)/21))
                uv.data[index].uv=(x/ATLAS_SIZE[0],1-y/ATLAS_SIZE[1])
        bm=bmesh.new()
        bm.from_mesh(mesh)
        bm.faces.ensure_lookup_table()
        bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces if f.index not in self.cards])
        bm.to_mesh(mesh)
        bm.free()
        obj=bpy.data.objects.new(name,mesh)
        collection.objects.link(obj)
        obj.parent=parent
        obj.location=pivot
        return obj

def assembly(final):
    scene=bpy.context.scene
    asset=bpy.data.collections.new('ASSET')
    scene.collection.children.link(asset)
    root=bpy.data.objects.new('RewardWheelTerminal',None)
    root.empty_display_size=.6
    asset.objects.link(root)
    root['scale']='1 Blender unit = 1 stud'
    root['front']='Blender -Y'
    shell, lamp=palette()
    base,armour,rotor,pointer,lights=Mesh(),Mesh(),Mesh(),Mesh(),Mesh()
    base.foot(6.48,4.62,[(0,.13),(.15,0),(.48,0),(.67,.27)],'shell')
    base.foot(5.65,4.08,[(.67,0),(.83,0),(.99,.31)],'graphite')
    base.prism([(-2.10,.87),(2.10,.87),(1.67,3.54),(1.20,4.25),(-1.20,4.25),(-1.67,3.54)],-1.42,1.52,'graphite')
    armour.prism([(-1.39,3.05),(1.39,3.05),(1.36,8.17),(.84,9.23),(-.84,9.23),(-1.36,8.17)],.57,1.72,'shell')
    armour.disk(0,1.15,CENTER[2],2.96,1.05,'graphite',64)
    armour.annulus(0,.27,CENTER[2],3.05,3.57,1.43,'shell',n=64)
    armour.annulus(0,-.47,CENTER[2],3.30,3.57,.14,'edge',n=64)
    rotor.disk(0,CENTER[1],CENTER[2],3.06,.53,'void',64)
    rotor.disk(0,-.76,CENTER[2],.70,.31,'steel',48)
    pointer.prism([(-.46,10.48),(.46,10.48),(.39,10.08),(0,9.66),(-.39,10.08)],-.98,-.49,'brass')
    if final:
        base.panel(0,-1.47,2.50,3.78,1.68,.22,.21,'steel')
        base.panel(0,-1.62,2.66,3.55,1.33,.16,.17,'void')
        base.card(0,-1.711,2.82,3.20,.76,'plaque')
        base.panel(0,-1.65,1.85,2.9,.55,.18,.09,'blue')
        base.card(0,-1.751,1.87,2.55,.44,'status')
        for s in (-1,1):
            base.panel(s*2.35,-1.84,.58,1.20,.35,.27,.11,'void')
            base.card(s*2.35,-2.312,.36,.97,.18,'hazard')
            base.panel(s*1.72,-1.55,2.52,.43,1.75,.13,.14,'edge',angle=s*.16)
            for x in (s*1.49,s*2.69):
                base.disk(x,-2.14,.36,.10,.20,'steel',8)
            for z in (2.16,2.57,2.98):
                base.disk(s*1.60,-1.76,z,.085,.12,'steel',8)
            lights.panel(s*1.92,-1.55,1.66,.08,.42,.13,.028,None)
        for i in range(8):
            a=i*math.tau/8
            x,z=math.sin(a), math.cos(a)
            rotor.annulus(0,-.77,CENTER[2],.79,2.91,.094,
                          'blue' if i%2 else 'slate',a-math.pi/8+.024,math.pi/4-.048,8)
            rotor.card(1.95*x,-.827,CENTER[2]+1.95*z,1.15,.88,f'sector{i}')
            arm=a+math.pi/8
            armour.disk(3.43*math.sin(arm),-.57,CENTER[2]+3.43*math.cos(arm),.105,.13,'steel',8)
            for side_offset in (-.11,.11):
                aa=a+side_offset
                lights.annulus(0,-.576,CENTER[2],3.165,3.211,.045,None,aa,.072,3)
        lights.annulus(0,-.575,CENTER[2],3.205,3.25,.04,None,n=64)
        rotor.annulus(0,-.842,CENTER[2],.54,.67,.085,'edge',n=48)
        rotor.card(0,-.924,CENTER[2],.79,.79,'hub')
        pointer.prism([(-.24,10.36),(.24,10.36),(.19,10.1),(0,9.82),(-.19,10.1)],-1.006,-.969,'void')
        pointer.panel(0,-1.024,10.17,.085,.29,.04,.027,'brass')
        armour.annulus(0,1.72,CENTER[2],2.26,2.73,.19,'edge',n=48)
        armour.disk(0,1.76,CENTER[2],2.24,.23,'blue',48)
        armour.panel(0,1.895,7.36,3.30,2.19,.15,.23,'graphite')
        armour.card(0,1.98,7.81,2.54,.57,'service',reverse=True)
        for s in (-1,1):
            armour.prism([(s*1.12,3.09),(s*2.01,2.74),(s*2.70,5.04),
                          (s*2.55,6.52),(s*2.02,6.01)],.55,1.48,'edge')
            armour.cable([(s*.88,1.83,6.40),(s*1.25,2.08,6.08),
                          (s*1.51,2.13,5.56),(s*1.56,2.07,4.74),(s*1.36,1.80,3.29)],
                         .105,'void')
            armour.cable([(s*.59,1.81,6.29),(s*.91,1.99,5.95),
                          (s*1.10,2.10,5.52),(s*1.07,1.99,4.72),(s*.93,1.65,3.32)],
                         .066,'brass')
            for j in range(6):
                armour.panel(s*.83,1.99,7.36-j*.15,1.10,.066,.05,.024,'edge')
            for z in (6.51,8.26):
                armour.disk(s*1.48,2.00,z,.094,.1,'steel',8)
            lights.panel(s*2.66,.44,6.56,.094,.52,.11,.033,None)
            lights.panel(s*1.34,1.996,7.77,.075,.39,.07,.029,None)
    meshes = [base.object('Base',asset,root,(0,0,0),shell),
              armour.object('Housing',asset,root,(0,0,0),shell),
              rotor.object('Rotor',asset,root,CENTER,shell),
              pointer.object('Pointer',asset,root,(0,-.75,10.48),shell)]
    if final:
        meshes.append(lights.object('Lights',asset,root,(0,0,0),lamp))
    anchor=bpy.data.objects.new('InteractionAnchor',None)
    anchor.empty_display_type='SPHERE'
    anchor.empty_display_size=.12
    anchor.parent=root
    anchor.location=(0,-1.92,2.15)
    asset.objects.link(anchor)
    return root, meshes

def stage():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    s.unit_settings.system='NONE'
    s.render.engine='CYCLES'
    s.cycles.samples=20
    s.cycles.use_denoising=True
    s.render.resolution_x=720
    s.render.resolution_y=800
    s.render.resolution_percentage=100
    s.render.image_settings.file_format='PNG'
    s.frame_end=145
    s.frame_set(49)
    s.world=bpy.data.worlds.new('Studio World')
    s.world.use_nodes=True
    s.world.node_tree.nodes['Background'].inputs[0].default_value=(.105,.132,.155,1)
    s.world.node_tree.nodes['Background'].inputs[1].default_value=.5

def rig_camera():
    scene=bpy.context.scene
    def track(obj, target):
        obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()
    data=bpy.data.cameras.new('Review')
    camera=bpy.data.objects.new('Review',data)
    scene.collection.objects.link(camera)
    scene.camera=camera
    data.type='ORTHO'
    data.ortho_scale=12.4
    def area(name, pos, color, energy, size):
        lamp=bpy.data.lights.new(name,'AREA')
        lamp.color=color
        lamp.energy=energy
        lamp.shape='DISK'
        lamp.size=size
        obj=bpy.data.objects.new(name,lamp)
        scene.collection.objects.link(obj)
        obj.location=pos
        track(obj,(0,0,5))
    area('Softbox',(-7,-12,16),(1,.91,.80),2650,8)
    area('Fill',(7,-7,7),(.6,.81,1),1650,7)
    area('Rim',(4,7,12),(.75,1,1),3250,6)
    area('Rear fill',(-5,9,6),(.88,.94,1),1000,6)
    bpy.ops.mesh.primitive_plane_add(size=1000, location=(0,0,-.015))
    floor=bpy.context.object
    floor.name='Review Floor'
    floor.data.materials.append(material('Review Floor',(.08,.095,.117),.82,0))
    return camera, track

def report(meshes):
    evaluated = {}
    transforms = {}
    all_verts=[]
    for obj in meshes:
        mesh=obj.data
        mesh.calc_loop_triangles()
        assert len(mesh.uv_layers)==1 and all(p.area>1e-8 for p in mesh.polygons)
        assert tuple(obj.scale)==(1,1,1)
        assert not any(obj.rotation_euler)
        evaluated[obj.name]=len(mesh.loop_triangles)
        all_verts.extend([obj.matrix_world @ v.co for v in mesh.vertices])
        transforms[obj.name]=list(obj.location)
    bounds=[[round(min(v[i] for v in all_verts),4) for i in range(3)],
            [round(max(v[i] for v in all_verts),4) for i in range(3)]]
    assert 6<=bounds[1][0]-bounds[0][0]<=8
    assert 4<=bounds[1][1]-bounds[0][1]<=5
    assert 9<=bounds[1][2]<=12 and abs(bounds[0][2])<1e-6
    rotor=next(m for m in meshes if m.name=='Rotor')
    original=rotor.matrix_world.translation.copy()
    fixed={o.name:o.matrix_world.copy() for o in meshes if o!=rotor}
    rotor.rotation_euler.y=math.pi/2
    bpy.context.view_layer.update()
    assert (rotor.matrix_world.translation-original).length<1e-6
    assert all(o.matrix_world==fixed[o.name] for o in meshes if o!=rotor)
    rotor.rotation_euler.y=0
    bpy.context.view_layer.update()
    (ROOT/'validation.json').write_text(json.dumps({
        'axis':'Blender X right, Z up, -Y front; rotor local Y',
        'boundsStuds':bounds,'triangles':evaluated,'totalTriangles':sum(evaluated.values()),
        'origins':transforms,'checked':['UV layers','nondegenerate faces','applied transforms',
        'envelope','90 degree independent rotor pivot; neutral restored'],
    },indent=2)+'\n')

def main():
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    final='--blockout' not in args
    stage()
    root,meshes=assembly(final)
    camera,track=rig_camera()
    camera.location=(12,-21,12)
    track(camera,(0,0,5.3))
    scene=bpy.context.scene
    scene.render.filepath='//previews/'
    bpy.context.view_layer.update()
    if final:
        report(meshes)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/('RewardWheelTerminal.blend' if final else 'blockout.blend')))
    views={'front':(0,-24,5.75),'rear':(0,24,7.5),'three-quarter':(13,-22,12)}
    if not final:
        views={key:views[key] for key in ('front','three-quarter')}
        scene.render.resolution_percentage=60
        scene.cycles.samples=8
    for name,position in views.items():
        camera.location=position
        track(camera,(0,0,5.26))
        scene.render.filepath=str(ROOT/'previews'/f'{name if final else "blockout-"+name}.png')
        bpy.ops.render.render(write_still=True)
    if final:
        bpy.ops.object.select_all(action='DESELECT')
        for obj in [root,*meshes,*[o for o in root.children if o.type=='EMPTY']]:
            obj.select_set(True)
        bpy.context.view_layer.objects.active=root
        bpy.ops.export_scene.gltf(filepath=str(ROOT/'RewardWheelTerminal.glb'),
                                 use_selection=True, export_animations=False,
                                 export_yup=True)
        bpy.ops.export_scene.fbx(filepath=str(ROOT/'RewardWheelTerminal.fbx'),
                                use_selection=True, bake_anim=False,
                                path_mode='COPY', embed_textures=True,
                                axis_forward='-Z', axis_up='Y')

if __name__=='__main__':
    main()
